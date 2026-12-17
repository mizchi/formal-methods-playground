# invite_locked.c: ledger (sc)

Lane: breeze, semantics: concurrent (`sc`, sequentially consistent
interleavings). Domain: `members` starts at 0 (reset by
`two_invites`), `SEATS = 1`, `m` unlocked at entry, exactly two
invite threads, each inviting once.

## Approximations

| source | encoding | class |
|---|---|---|
| the global `int members` | a shared global `x` | exact |
| `m` of type `pthread_mutex_t` with its lock/unlock | global flag `m` driven by `LOCK "m"` / `UNLOCK "m"` (`⟨await m = 0 then m := 1⟩` / `m := 0`) | exact for a properly used non-recursive mutex |
| `if (members < SEATS) members += 1;` with `SEATS = 1` | `WHEN (G "x" <? 1) (G "x" ::= G "x" + 1)`, a test step and an assignment step, both inside the critical section | exact: the count is read fresh under the lock (no snapshot local), every read and write holds `m` |
| `members = 0` reset and `return members` | `G "x" ::= 0` before the fork, `"r" ::= G "x"` after the join | exact: both run on the calling thread while no invite is live |
| paired `pthread_create` / `pthread_join` | a single `invite ∥ invite` | exact |
| missing entry point | harness `main` storing the result in local `r`, which the postcondition reads | exact |
| the database layer this stands for (`FOR UPDATE` row lock, isolation level, snapshot timing) | not modelled; the mutex + fresh read is the `"SI_LOCK"` / READ COMMITTED shape only | under: the `"RR_LOCK"` case (snapshot taken before the lock wait, stale count read under the lock) is a different program — snapshot local read before `LOCK` — and is not covered by this proof; neither are SSI aborts/retries or lock ordering across multiple orgs |

No data race: every access to `members` while both invites are live
holds `m`, so SC interleaving of the critical sections is exact
and weak-memory outcomes add nothing beyond SC for the guarded
accesses.

## Spec

| conjunct | source |
|---|---|
| `pre`: `m = 0` | `PTHREAD_MUTEX_INITIALIZER`; `two_invites` resets `members` itself |
| `post`: `r ≤ 1` | comment "never more than the seat limit (1)"; usecase invariant `SeatsWithinLimit` at `SeatLimit = 1`, observed at the join |

Interpretation choices: as in the racy run, the property is
observed at the join; increments only, so join-time and always
coincide for this program.

## Frozen

Frozen with `breeze-freeze Verify_sc.lean` after the encoding/spec
compile (with post accept/reject checks; one compile was spent on
a missing `LHLConc.Refute` import for the check states) and a
native sanity stress of the unchanged source (50,000 calls, all
ending at exactly 1, plain gcc build), before the proof attempt:

frozen: 1c3ee65bbc93f2fddec0b8435f8532793ca585283fcece7f410b1cb987e57e96
