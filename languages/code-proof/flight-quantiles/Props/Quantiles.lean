import Translated.Quantiles

/-! Approved specification for the flight quantiles probe (owner ruling D1,
2026-12-17: mizchi approved Phase 3 option A, the kernel extracted from
monet's `quantiles` at `src/ci/contracts.ts:107`, HEAD `37b12a3`).

Original semantics: `need(values.length > 0)`, ascending sorted copy,
`p50 = sorted[ceil(n * 0.5) - 1]`, `p90 = sorted[ceil(n * 0.9) - 1]`.
The kernel takes the already-sorted array (sorting is outside the
TypeScript first slice: no sort/closure/multiplication, no element
assignment) and computes the indices with integer loops:
`ceil(n/2) - 1 = (n - 1) / 2` and `ceil(9n/10) - 1 = (9n + 9) / 10 - 1`
(natural division). Definitions only; proofs live in ProofsLib. -/

namespace QuantilesFlight

/-- Domain: nonempty sorted (nondecreasing) safe-integer array, length
bounded so index arithmetic stays far inside the safe integers and the
fuel bound in the pinned statements is concrete. The length bound is
generous for the callers (CI sample arrays); empty input is excluded
because the original throws there. -/
def Pre (xs : List Int) : Prop :=
  1 ≤ xs.length ∧ xs.length ≤ 100000 ∧ xs.Pairwise (· ≤ ·) ∧
    ∀ x ∈ xs, -9007199254740991 ≤ x ∧ x ≤ 9007199254740991

/-- p50 index model: `ceil(n * 0.5) - 1`. -/
def p50Idx (n : Nat) : Nat := (n - 1) / 2

/-- p90 index model: `ceil(n * 0.9) - 1`, integer form. -/
def p90Idx (n : Nat) : Nat := (9 * n + 9) / 10 - 1

/-- Model of `p50` on a sorted array. `getD` default is unreachable
under `Pre` (the index is in bounds, proved in ProofsLib). -/
def p50Model (xs : List Int) : Int := xs.getD (p50Idx xs.length) 0

/-- Model of `p90` on a sorted array. -/
def p90Model (xs : List Int) : Int := xs.getD (p90Idx xs.length) 0

end QuantilesFlight
