-- Owner-approved statements (ruling D1, 2026-12-17: mizchi approved Phase 3
-- option A, the kernel extracted from monet's quantiles, with the property
-- set p50 <= p90 / membership / index bounds / exact index; authored by
-- the agent under that approval for this probe). Comparator confirms the
-- proofs establish precisely these statements.
-- proved-in: QuantilesFlight
-- solution-imports: ProofsLib.Quantiles
import Props.Quantiles

namespace QuantilesFlight

theorem Pinned.quantilesKernel_correct (xs : List Int) (h : Pre xs) (fuel : Nat)
    (hf : xs.length + 300 ≤ fuel) :
    Js.run Translated.Quantiles.program fuel "quantilesKernel"
        [.arr (xs.map Js.Obj.num)]
        = .ok (.arr [.num (p50Model xs), .num (p90Model xs)]) ∧
      p50Model xs ≤ p90Model xs ∧ p50Model xs ∈ xs ∧ p90Model xs ∈ xs ∧
      p50Idx xs.length < xs.length ∧ p90Idx xs.length < xs.length ∧
      p50Idx xs.length ≤ p90Idx xs.length := sorry

end QuantilesFlight
