import Translated.SeatLimit

/-! Approved specification for the flight seat-limit probe (owner ruling D1,
2026-12-17: Phase 0-2 property set carried over, safe-integer domain stated
explicitly). Definitions only; proofs live in ProofsLib. -/

namespace SeatLimitFlight

/-- Domain: safe integers, nonnegative, `members + 1` still safe.
`9007199254740991 = 2^53 - 1 = Number.MAX_SAFE_INTEGER`. -/
def Pre (members seats : Int) : Prop :=
  0 ≤ members ∧ members ≤ 9007199254740990 ∧
  0 ≤ seats ∧ seats ≤ 9007199254740991

/-- Model of `reserveSeat`: new member count, or the -1 sentinel when full. -/
def reserveModel (members seats : Int) : Int :=
  if members < seats then members + 1 else -1

/-- Model of `seatsLeft`: truncated subtraction. -/
def seatsLeftModel (members seats : Int) : Int :=
  if members < seats then seats - members else 0

end SeatLimitFlight
