-- `seat_limit::reserve_seat` and `seat_limit::seats_left`
-- (languages/keal/seat-limit/src/lib.rs in formal-methods-playground)
-- implement the admission rule of `SeatLimit.Spec.Admission` for every
-- `u32` input pair: no panic (in particular no overflow at
-- `members = u32::MAX`), admission exactly into a free seat, refusal
-- exactly when full.
import SeatLimit.Model.SeatLimit.Funs
import SeatLimit.Spec.Admission

open Aeneas Aeneas.Std Result

namespace SeatLimit.Proof

/-- Admission: `Some n` only into a free seat, with `n = members + 1`
    and `n ≤ seats`; `None` only when the plan is full. The `⦃ ⦄`
    postcondition also asserts the call returns at all — no panic,
    no overflow — for every input, including `members = seats =
    u32::MAX`. -/
theorem reserve_seat_spec (members seats : U32) :
    seat_limit.reserve_seat members seats ⦃ r =>
      match r with
      | some n => n.val = members.val + 1 ∧ n.val ≤ seats.val
      | none => seats.val ≤ members.val ⦄ := by
  rw [seat_limit.reserve_seat]
  step*

/-- The free-seat count is the spec's truncated difference. -/
theorem seats_left_spec (members seats : U32) :
    seat_limit.seats_left members seats ⦃ r =>
      r.val = Spec.seatsLeft members.val seats.val ⦄ := by
  rw [seat_limit.seats_left, Spec.seatsLeft]
  step*
  all_goals simp_all

-- The trusted surface, printed at build time: Lean's own axioms only.
#print axioms reserve_seat_spec
#print axioms seats_left_spec

end SeatLimit.Proof
