# Input

## Function under test

`invite_racy.c` (written for this probe as a model implementation of
the protocol in `usecases/write-skew-seat-limit/`, not production
code) defines `int two_invites(void)`. Two invite threads each read
the member count, check it against the 1-seat limit, and insert,
with nothing serialising the three steps:

```c
#define SEATS 1
atomic_int members;

static void* invite(void* arg) {
  int snap = atomic_load(&members); /* SELECT count(1) ... */
  sched_yield();                    /* the gap before the INSERT */
  if (snap < SEATS) {
    atomic_fetch_add(&members, 1);  /* INSERT; commit always lands */
  }
  return 0;
}

/* Start with 0 members on a 1-seat plan, let two invites race, and
   return the member count: never more than the seat limit (1). */
int two_invites(void) { /* members = 0; invite ∥ invite; return members; */ }
```

Provenance: the protocol and property come from
`usecases/write-skew-seat-limit/README.md` (sha256
`a2dd09ffa3e451e6861e855107aef58d34edcfd8c738bff8bbe133d6ebb8a8ca`)
and its TLA+ model `languages/tla/SeatLimitWriteSkew.tla` (sha256
`f21e530f00dec9638f8b68f8845b936df0e71436f0b67db8275e50d61fa131de`),
both at worktree HEAD `b82dea0`. The C is the agent's in-process
rendering of the TLA+ model's `"SI"` configuration: snapshot read,
guard on the snapshot, commit that always lands because the two
transactions write different rows. It is not the PostgreSQL handler
in `usecases/write-skew-seat-limit/repro/`.

## Informal specification, one sentence at a time

1. "Start with 0 members on a 1-seat plan" — `two_invites` resets
   `members` itself; nothing is assumed about its entry value.
2. "let two invites race" — describes the workers.
3. "return the member count: never more than the seat limit (1)" —
   the required result: `two_invites() <= 1`. This is the usecase's
   `SeatsWithinLimit` invariant (`members <= SeatLimit`) at
   `SeatLimit = 1`, observed at the join.

## Tests

No tests accompany the model implementation. The usecase's evidence
is the TLA+ model (SI config violates `SeatsWithinLimit` with
`members = 2`) and the PostgreSQL repro (REPEATABLE READ without
the lock admits 2 members).

## Inputs and outputs

- Input: the caller supplies nothing; `members` is reset to `0`.
- Output: the final member count as an `int`.

## Semantics

Modelling uses `sc`: two threads share `members` through SeqCst
atomics, so there is no data race and the executions are the SC
interleavings of the read / check / insert steps. The question is
atomicity of check-then-act, exactly the write-skew shape. Lane
(breeze), semantics (`sc`), and autonomous mode were fixed by the
trial plan and approved by mizchi.
