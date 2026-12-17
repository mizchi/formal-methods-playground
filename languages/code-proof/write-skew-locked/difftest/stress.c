/* Native sanity stress for the locked run (evidence, not proof):
   two_invites() from ../invite_locked.c, unchanged, in a loop.
   Exit 42 if the count ever exceeds the limit, 0 otherwise. */
#include <stdio.h>

int two_invites(void);

int main(void) {
  int i, r = 0, ones = 0;
  for (i = 1; i <= 50000; i++) {
    r = two_invites();
    if (r > 1) {
      printf("iteration %d: members %d (limit 1)\n", i, r);
      return 42;
    }
    if (r == 1) ones++;
  }
  printf("50000 iterations: no over-admission (%d ended at exactly 1)\n", ones);
  return 0;
}
