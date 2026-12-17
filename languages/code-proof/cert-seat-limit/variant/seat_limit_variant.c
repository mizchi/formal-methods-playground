/* NEGATIVE CONTROL variant of seat_limit.c: guard weakened to <=
 * in reserve_seat only. Not part of the cert project above.
 *
 * cert-lane pipeline smoke test: C version of the seat-limit core
 * (languages/keal/seat-limit, re-verified by breeze in Phase 0).
 *
 * reserve_seat: Option<u32> encoded as long long, -1 = None,
 * otherwise the new member count (members + 1, only when a seat is free).
 * seats_left: free seats, truncated at 0.
 *
 * Properties to prove (same 4 as Keal/breeze): no UB for any
 * unsigned int inputs (incl. UINT_MAX); admitted => result = members+1
 * and result <= seats; refused => seats <= members; seats_left exact.
 */
long long reserve_seat(unsigned int members, unsigned int seats)
{
    if (members <= seats) {
        return (long long)(members + 1u);
    }
    return -1;
}

unsigned int seats_left(unsigned int members, unsigned int seats)
{
    if (members < seats) {
        return seats - members;
    }
    return 0u;
}

int main(void)
{
    long long r = reserve_seat(1u, 2u);
    unsigned int s = seats_left(1u, 2u);
    if (r == 2 && s == 1u) {
        return 0;
    }
    return 1;
}
