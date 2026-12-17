/* Model implementation of the write-skew seat-limit protocol
   (usecases/write-skew-seat-limit/), NOT production code.

   Each invite is the handler's three steps with nothing serialising
   them: read the member count (the snapshot SELECT), check it against
   the limit, then insert (the INSERT, modelled as an atomic increment
   of the committed count: the two transactions write different rows,
   so the store detects no write-write conflict and both commits land).
   `sched_yield` stands for the real gap between the SELECT and the
   INSERT (ORM, network, transaction round-trips); it has no state
   effect, it only makes the bad schedule likely enough to observe.

   Start with 0 members on a 1-seat plan, let two invites race, and
   return the member count: never more than the seat limit (1). */
#include <pthread.h>
#include <sched.h>
#include <stdatomic.h>

#define SEATS 1

atomic_int members;

static void* invite(void* arg) {
  (void)arg;
  int snap = atomic_load(&members); /* SELECT count(1) ... */
  sched_yield();                    /* the gap before the INSERT */
  if (snap < SEATS) {
    atomic_fetch_add(&members, 1);  /* INSERT; commit always lands */
  }
  return 0;
}

int two_invites(void) {
  pthread_t a, b;
  atomic_store(&members, 0);
  pthread_create(&a, 0, invite, 0);
  pthread_create(&b, 0, invite, 0);
  pthread_join(a, 0);
  pthread_join(b, 0);
  return atomic_load(&members);
}
