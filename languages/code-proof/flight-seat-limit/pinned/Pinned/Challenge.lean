-- Owner-approved statements (ruling D1, 2026-12-17: mizchi approved Phase 3
-- option B with the Phase 0-2 property set; authored by the agent under that
-- approval for this probe). Comparator confirms the proofs establish
-- precisely these statements.
-- proved-in: SeatLimitFlight
-- solution-imports: ProofsLib.SeatLimit
import Props.SeatLimit

namespace SeatLimitFlight

theorem Pinned.reserveSeat_correct (m s : Int) (h : Pre m s) (fuel : Nat)
    (hf : 100 ≤ fuel) :
    Js.run Translated.SeatLimit.program fuel "reserveSeat" [.num m, .num s]
        = .ok (.num (reserveModel m s)) ∧
      (reserveModel m s = -1 ↔ s ≤ m) ∧
      (m < s → reserveModel m s = m + 1 ∧ reserveModel m s ≤ s) := sorry

theorem Pinned.seatsLeft_correct (m s : Int) (h : Pre m s) (fuel : Nat)
    (hf : 100 ≤ fuel) :
    Js.run Translated.SeatLimit.program fuel "seatsLeft" [.num m, .num s]
        = .ok (.num (seatsLeftModel m s)) ∧
      (m < s → seatsLeftModel m s = s - m) ∧
      (s ≤ m → seatsLeftModel m s = 0) ∧
      0 ≤ seatsLeftModel m s := sorry

end SeatLimitFlight
