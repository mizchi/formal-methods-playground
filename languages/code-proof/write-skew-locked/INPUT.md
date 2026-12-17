# Input

## Function under test

`invite_locked.c` (written for this probe as a model implementation
of the fixed protocol in `usecases/write-skew-seat-limit/`, not
production code) defines `int two_invites(void)`. Each invite holds
mutex `m` across the read, the check, and the insert:

```c
#define SEATS 1
int members;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;

static void* invite(void* arg) {
  pthread_mutex_lock(&m);
  if (members < SEATS) {
    members += 1;
  }
  pthread_mutex_unlock(&m);
  return 0;
}

/* Start with 0 members on a 1-seat plan, let two invites race, and
   return the member count: never more than the seat limit (1). */
int two_invites(void) { /* members = 0; invite ∥ invite; return members; */ }
```

Provenance: protocol and property from
`usecases/write-skew-seat-limit/README.md` (sha256
`a2dd09ffa3e451e6861e855107aef58d34edcfd8c738bff8bbe133d6ebb8a8ca`)
and `languages/tla/SeatLimitWriteSkew.tla` (sha256
`f21e530f00dec9638f8b68f8845b936df0e71436f0b67db8275e50d61fa131de`)
at worktree HEAD `b82dea0`. This is the in-process analogue of the
TLA+ `"SI_LOCK"` configuration: `SELECT ... FOR UPDATE` on the org
row, then the count read fresh after the lock is granted
(PostgreSQL READ COMMITTED + FOR UPDATE). It is explicitly not the
`"RR_LOCK"` configuration (REPEATABLE READ, snapshot taken before
the lock wait), where the same lock does not help; nothing in this
run speaks to that case.

## Informal specification, one sentence at a time

1. "Start with 0 members on a 1-seat plan" — `two_invites` resets
   `members` itself; `m` starts unlocked
   (`PTHREAD_MUTEX_INITIALIZER`).
2. "let two invites race" — describes the workers.
3. "return the member count: never more than the seat limit (1)" —
   the required result: `two_invites() <= 1`, the usecase's
   `SeatsWithinLimit` at `SeatLimit = 1` observed at the join.

## Tests

No tests accompany the model implementation. The usecase's evidence
is the TLA+ model (`SI_LOCK` config: no error, 11 states) and the
PostgreSQL repro (READ COMMITTED + FOR UPDATE keeps 1 member).

## Inputs and outputs

- Input: the caller supplies nothing; `members` is reset to `0`,
  `m` starts unlocked.
- Output: the final member count as an `int`.

## Semantics

Modelling uses `sc`: two threads share `members`, every access
serialised by the mutex, so there is no data race and the
executions are the SC interleavings of the critical sections. Lane
(breeze), semantics (`sc`), and autonomous mode were fixed by the
trial plan and approved by mizchi.
