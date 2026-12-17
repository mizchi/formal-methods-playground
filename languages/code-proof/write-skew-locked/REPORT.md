# two_invites (locked) — breeze lane: no bug found in the encoding, under assumptions

| semantics | outcome | evidence |
|---|---|---|
| sc | no bug found in the encoding, under assumptions | `Verify_sc.lean` / `two_invites_ok`; assumptions are the ledger's database-layer `under` row |

Under sequential consistency, the `two_invites` encoding is
fault-free and returns `members ≤ 1` for every scheduling of its
two invites: the read, the check, and the insert sit in one
critical section and the count is read fresh under the lock, so
exactly one invite is admitted. This is the in-process form of
the TLA+ model's `"SI_LOCK"` configuration (READ COMMITTED +
`FOR UPDATE`); the racy sibling run `write-skew-racy` is refuted
with a final count of 2.

The qualifier is about what the C stands for, not about the
encoding of the C: every ledger row for the source itself is
exact, but the database layer (isolation level, snapshot timing)
is under-approximated. In particular this proof does **not**
cover the `"RR_LOCK"` case — REPEATABLE READ, where the snapshot
predates the lock wait and the count read under the lock is
stale. That is a different program (snapshot read before `LOCK`)
and remains refuted only by the TLA+ model and the PostgreSQL
repro, not by anything here.

## What was checked

- **Property**: with the mutex unlocked at entry, every SC
  interleaving finishes without a fault and with
  `two_invites() ≤ 1` (`SeatsWithinLimit` at `SeatLimit = 1`,
  observed at the join).
- **Inputs**: no caller input; `members` reset to 0, two invites,
  one seat, `pre`: `m = 0`.
- **Not checked**: termination and deadlock freedom (a deadlock
  without a fault does not breach `CHolds`; with one mutex taken
  in one order this program cannot deadlock, but the theorem
  does not establish that); weak-memory outcomes beyond SC (the
  mutex orders the accesses it protects, so SC is exact for this
  source); the database layer above; more than two invites, more
  seats, lock ordering across multiple orgs, SSI aborts/retries.
- **Native-run check**: no replay is owed for a proof. As sanity
  evidence, `difftest/stress.c` linked against the unchanged
  `invite_locked.c` (`gcc -g -O0 -pthread`) ran 50,000 calls, all
  ending at exactly 1, no over-admission (3.0 s). ThreadSanitizer
  is unavailable on this VM (gcc runtime fatal, clang runtime
  archive missing), so no detector evidence either way; the
  stress result is schedule sampling, not proof.
- **Approximations**: exact for the C source; one `under` row
  for the database layer. See `LEDGER_sc.md`.

## Evidence

`Verify_sc.lean`, theorem `two_invites_ok : CHolds spec prog`
concerning the encoding, proved in rely-guarantee style
(`LHLConc.RG`: a ghost recording which invite holds `m`,
invariant `x ≤ 1`, `Triple.par_bool` for the two invites,
concluded by `Triple.cholds`); `breeze_check.py`:
`breeze-check: PASS two_invites_ok (sc proof)` (12.7 s); axioms:
`propext`, `Classical.choice`, `Quot.sound`. Freeze hash
`1c3ee65bbc93f2fddec0b8435f8532793ca585283fcece7f410b1cb987e57e96`,
fixed before the proof attempt. Lean compiles: 4 of the 25
budget (one spent on a missing `LHLConc.Refute` import for the
spec check states, then encoding/spec, proof, axioms print).

## Trust

| what | basis |
|---|---|
| the encoding | agent-written; correspondence, restrictions and informal-spec mapping in `LEDGER_sc.md` |
| the source | agent-written model implementation of the usecase protocol (`INPUT.md` provenance); not production code, not the PostgreSQL handler |
| the database claim | not established here; the TLA+ model and PostgreSQL repro in `usecases/write-skew-seat-limit/` carry the isolation-level claims |
