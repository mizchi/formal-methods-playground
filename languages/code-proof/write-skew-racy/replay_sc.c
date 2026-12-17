/* The witness of Verify_sc.lean, natively: two_invites(), unchanged, in
   a stress loop. Every access to members is a SeqCst atomic, so
   ThreadSanitizer has no data race to report; the over-admission shows
   only when both invites read snap = 0 before either inserts. The
   sched_yield in the source models the SELECT-to-INSERT gap and makes
   that schedule common. Exit 42 on the first count over the limit,
   0 if none shows within the bound. */
#include <stdio.h>

int two_invites(void);

int main(void) {
  int i, r = 0;
  for (i = 1; i <= 200000 && r <= 1; i++) {
    r = two_invites();
  }
  if (r > 1) {
    printf("iteration %d: members %d (limit 1)\n", i - 1, r);
    return 42;
  }
  printf("200000 iterations: no over-admission\n");
  return 0;
}
