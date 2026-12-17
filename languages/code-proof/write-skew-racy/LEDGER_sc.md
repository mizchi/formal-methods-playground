# invite_racy.c: ledger (sc)

Lane: breeze, semantics: concurrent (`sc`, sequentially consistent
interleavings). Domain: `members` starts at 0 (reset by
`two_invites`), `SEATS = 1`, exactly two invite threads, each
inviting once.

## Approximations

| source | encoding | class |
|---|---|---|
| the shared `atomic_int members` | a shared global `x` | exact |
| `int snap = atomic_load(&members)` (SeqCst) | per-thread local `snap`, set by `"snap" ::= G "x"` as one step | exact: a SeqCst load is one SC step, `snap` is private |
| `sched_yield()` between read and insert | no step | exact: it has no state effect and only biases the schedule; the encoding admits every interleaving with or without it. It models the SELECT-to-INSERT gap of the usecase handler, which is where the other transaction's read fits |
| `if (snap < SEATS)` with `SEATS = 1` | `CWHEN (V "snap" <? 1) …`, test on the private snapshot | exact |
| `atomic_fetch_add(&members, 1)` (SeqCst) | `G "x" ::= G "x" + 1`, one step | exact as an SC RMW. In protocol terms this is the INSERT/commit: it always lands and increments the committed count, because the two transactions write different rows and the store sees no write-write conflict (the TLA+ `"SI"` commit rule) |
| `members = 0` reset and `return members` | `G "x" ::= 0` before the fork, `"r" ::= G "x"` after the join | exact: both run on the calling thread while no invite is live |
| paired `pthread_create` / `pthread_join` | a single `invite ∥ invite` | exact |
| missing entry point | harness `main` storing the result in local `r`, which the postcondition reads | exact |
| the database itself (snapshot isolation, commit rules, retries) | not modelled; only its `"SI"` consequence above (stale snapshot read + unconditional commit) | under: this run says nothing about SERIALIZABLE/SSI aborts, `FOR UPDATE` under either isolation level, or retry behaviour — those are the TLA+ model's other configurations, and the locked run covers only the fresh-read-under-lock case |

No data race: every access to `members` while both invites are live
is a SeqCst atomic, so SC interleaving is exact for this source and
weak-memory outcomes add nothing (there are no relaxed/acquire/
release accesses to under-approximate). What SC does not model is
the database layer listed in the last row.

## Spec

| conjunct | source |
|---|---|
| `pre`: true | `two_invites` resets `members` itself |
| `post`: `r ≤ 1` | comment "never more than the seat limit (1)"; usecase invariant `SeatsWithinLimit` at `SeatLimit = 1`, observed at the join |

Interpretation choices: the property is checked at the join (final
count), matching `two_invites`'s return and the TLA+ invariant's
violating state (`members = 2` after both commits). Intermediate
states cannot exceed the final count here (increments only), so
join-time and always are the same claim for this program.

## Frozen

Frozen with `breeze-freeze Verify_sc.lean` after the encoding/spec
compile (with post accept/reject checks) and a native sanity stress
of the unchanged source (over-admission at iterations 116–870 of
`replay_sc.c`, plain gcc build), before the refutation attempt:

frozen: 80ca4c38b814782d68f7ca35edf30da17d07d213816b61fc1bca4f5ef2b4d2c5
