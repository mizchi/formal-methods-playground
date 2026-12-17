#include <stdio.h>
long long reserve_seat(unsigned int, unsigned int);
int main(void) {
    long long r = reserve_seat(1u, 1u);
    long long rmax = reserve_seat(4294967295u, 4294967295u);
    printf("variant reserve_seat(1,1) = %lld (spec: -1)\n", r);
    printf("variant reserve_seat(UINT_MAX,UINT_MAX) = %lld (spec: -1)\n", rmax);
    return (r == 2 && rmax == 0) ? 0 : 1;
}
