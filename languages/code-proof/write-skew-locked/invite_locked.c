/* Model implementation of the write-skew seat-limit protocol with the
   fix (usecases/write-skew-seat-limit/), NOT production code.

   The read, the check, and the insert sit in one critical section:
   the in-process analogue of SELECT ... FOR UPDATE on the org row
   followed by a fresh count read (PostgreSQL READ COMMITTED +
   FOR UPDATE in the usecase's terms). It is NOT the REPEATABLE READ
   variant, where the snapshot predates the lock wait and the lock
   does not help; here the count is read after the lock is granted.

   Start with 0 members on a 1-seat plan, let two invites race, and
   return the member count: never more than the seat limit (1). */
#include <pthread.h>

#define SEATS 1

int members;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;

static void* invite(void* arg) {
  (void)arg;
  pthread_mutex_lock(&m);
  if (members < SEATS) {
    members += 1;
  }
  pthread_mutex_unlock(&m);
  return 0;
}

int two_invites(void) {
  pthread_t a, b;
  members = 0;
  pthread_create(&a, 0, invite, 0);
  pthread_create(&b, 0, invite, 0);
  pthread_join(a, 0);
  pthread_join(b, 0);
  return members;
}
