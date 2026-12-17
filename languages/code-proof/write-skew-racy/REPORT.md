# two_invites (racy) — breeze lane: bug confirmed

| semantics | outcome | evidence |
|---|---|---|
| sc | bug confirmed | `Verify_sc.lean` / `two_invites_not_ok`, with `replay_sc.c` reproducing the failure |

A return value of `2` from `two_invites()` is possible on a 1-seat
plan: both invites read the snapshot `snap = 0` before either
inserts, both pass the check `snap < 1`, and both inserts land.
This is the write-skew shape from `usecases/write-skew-seat-limit/`:
the check runs against a stale snapshot and the insert commits
unconditionally because the two transactions write different rows.
The program has no data race (every access is a SeqCst atomic);
the bug is check-then-act atomicity.

Scope of "confirmed": the source under test is `invite_racy.c`, a
model implementation of the usecase protocol written for this
probe, not a production handler and not the PostgreSQL repro. The
confirmation is that this protocol shape, as rendered, over-admits
natively — the same claim the TLA+ model's `"SI"` configuration
makes about the abstract protocol.

## Witness

- Call: `two_invites()` — no arguments; `members` reset to 0,
  `SEATS = 1`, two invite threads.
- Claimed violation: final count `2 > 1`. Interleaving (the
  19-step explicit `Reach` derivation in `Verify_sc.lean`):
  1. invite 0: reads `snap = 0`;
  2. invite 1: reads `snap = 0` (the stale snapshot);
  3. invite 0: check `0 < 1` passes, inserts, `members = 1`;
  4. invite 1: check `0 < 1` passes on the stale snapshot,
     inserts, `members = 2`;
  and `two_invites` returns `2`.
- Legality: the entry point is the model implementation's public
  function; the witness needs no special input, only the schedule.
- Replay: `python3 $SKILL/breeze/bin/breeze_replay.py
  .code-proof/breeze/write-skew-racy` → `REPRODUCED`, 3/3 runs,
  first over-admission at iterations 1, 447, 62 of the stress loop
  (bound 200,000). A plain `gcc -g -O0 -pthread` build reproduced
  5/5 at iterations 117, 485, 870, 116, 297 before the freeze.
  Detector: ThreadSanitizer is unavailable on this VM (gcc build
  dies with `FATAL: ThreadSanitizer: unexpected memory mapping`,
  exit 66; clang 23 lacks the TSan runtime archive), so
  `breeze_replay.py` ran plainly. That costs nothing here: every
  access is a SeqCst atomic, so there is no data race for TSan to
  find; exit 42 comes from the replay's own count check, exactly
  as in the skill's `withdraw-c` example.
- Execution boundary: local model code written for this probe,
  scratch process, no network/filesystem/credential effects;
  approved as part of the Phase 1 trial.
- Remaining uncertainty: the schedule is nondeterministic, but
  `sched_yield` (modelling the SELECT-to-INSERT gap) makes it
  common — worst observed first hit was iteration 870 of 200,000.
  Without the yield the window would be far narrower; the encoding
  admits the interleaving either way.

## What was checked

- **Property**: under sequential consistency, every interleaving
  of the two invites should return `members ≤ 1`
  (`SeatsWithinLimit` at `SeatLimit = 1`, observed at the join).
- **Inputs**: no caller input; `members` reset to 0, two invites,
  one seat. `pre` is true.
- **Not checked**: termination and deadlock freedom (`CHolds`
  owes nothing for executions that never finish); weak-memory
  outcomes (none exist for this source — all accesses are SeqCst
  atomics — but the encoding is SC-only by construction); the
  database layer (snapshot isolation mechanics, SSI aborts,
  `FOR UPDATE` under either isolation level, retries) — see the
  ledger's `under` row. More than two invites, more seats, and
  invites that arrive after others commit are outside the domain.
- **Native-run check**: no paired difftest (concurrent run); the
  native evidence is the replay above. Source-only sanity stress
  before the freeze is recorded in `LEDGER_sc.md`.
- **Approximations**: exact for the C source; one `under` row for
  the database layer the C stands for. The insert step
  (`x := x + 1`) encodes "commit always lands", which is the
  TLA+ `"SI"` commit rule, not a property of any real store this
  run observed.

## Fix

Serialise read-check-insert: hold a lock across all three steps
and read the count fresh under it — the sibling run
`write-skew-locked` proves that form for every SC interleaving.
In database terms that is `SELECT ... FOR UPDATE` + fresh count
under READ COMMITTED, or SERIALIZABLE with retry; the usecase
README and TLA+ model cover why the same lock under REPEATABLE
READ (`"RR_LOCK"`) does not fix it, which this run does not model.
The fix is not applied to `invite_racy.c` and is not covered by
this run's theorem.

## Evidence

`Verify_sc.lean`, theorem `two_invites_not_ok : ¬ CHolds spec
prog` concerning the encoding; `breeze_check.py`:
`breeze-check: PASS two_invites_not_ok (sc refutation)` (16.7 s);
axioms: `propext`, `Quot.sound`. Freeze hash
`80ca4c38b814782d68f7ca35edf30da17d07d213816b61fc1bca4f5ef2b4d2c5`,
fixed before the refutation attempt. Lean compiles: 3 of the
25 budget (encoding/spec, refutation, axioms print).

## Trust

| what | basis |
|---|---|
| the encoding | agent-written; correspondence, restrictions and informal-spec mapping in `LEDGER_sc.md` |
| the source | agent-written model implementation of the usecase protocol (`INPUT.md` provenance); not production code, not the PostgreSQL handler |
| the schedule | explicit `Reach` witness in Lean + native stress replay on the unchanged source; TSan unavailable on this host, and unnecessary for this race-free source |
