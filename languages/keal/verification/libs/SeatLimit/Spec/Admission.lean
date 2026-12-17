-- The admission rule, stated over the naturals, independent of the
-- extracted model: a reservation is admitted exactly when a seat is
-- free, and the free-seat count is the truncated difference.
--
-- This is the sequential core of `usecases/write-skew-seat-limit/` in
-- formal-methods-playground: the TLA+ model there covers the
-- concurrency protocol, this spec covers the single-threaded
-- decision the implementation runs inside the lock / transaction.

namespace SeatLimit.Spec

/-- Admit one member iff `members < seats`; the result is the new
    member count. -/
def reserveSeat (members seats : Nat) : Option Nat :=
  if members < seats then some (members + 1) else none

/-- Free seats, truncated at 0 (overfull after a downgrade reads 0). -/
def seatsLeft (members seats : Nat) : Nat :=
  seats - members

end SeatLimit.Spec
