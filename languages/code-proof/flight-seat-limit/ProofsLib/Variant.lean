import Props.SeatLimit
import Translated.SeatLimitVariant

/-! Negative control: the guard weakened to `members <= seats` (both
functions). Variant-only evidence; says nothing about the original source
beyond the spec distinguishing the two. -/

namespace SeatLimitFlight

theorem variant_reserveSeat_witness :
    Js.run Translated.SeatLimitVariant.program 100 "reserveSeat" [.num 1, .num 1]
      = .ok (.num 2) := rfl

/-- The pinned statement is false for the variant translation: at
`members = seats = 1` (Pre holds) it admits into a full plan. -/
theorem variant_not_correct :
    ¬ (Js.run Translated.SeatLimitVariant.program 100 "reserveSeat" [.num 1, .num 1]
        = .ok (.num (reserveModel 1 1))) := by
  rw [variant_reserveSeat_witness]
  intro h
  have hm : reserveModel 1 1 = -1 := rfl
  rw [hm] at h
  injection h with h1
  injection h1 with h2
  omega

end SeatLimitFlight
