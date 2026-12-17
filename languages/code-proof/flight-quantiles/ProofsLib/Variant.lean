import Props.Quantiles
import Translated.QuantilesVariant

set_option maxRecDepth 100000

/-! Negative control: `p90Index` with `left` starting at 0 instead of 10,
so the p90 index is one too large (off-by-one). Variant-only evidence;
says nothing about the original beyond the spec distinguishing the two. -/

namespace QuantilesFlight

theorem variant_kernel_witness :
    Js.run Translated.QuantilesVariant.program 400 "quantilesKernel"
        [.arr [.num 0, .num 10, .num 20, .num 30, .num 40,
               .num 50, .num 60, .num 70, .num 80, .num 90]]
      = .ok (.arr [.num 40, .num 90]) := rfl

/-- The pinned statement is false for the variant translation: on
`[0, 10, ..., 90]` (Pre holds) it returns p90 = 90 where the model
(`ceil(10 * 0.9) - 1 = 8`) gives 80. -/
theorem variant_not_correct :
    ¬ (Js.run Translated.QuantilesVariant.program 400 "quantilesKernel"
        [.arr [.num 0, .num 10, .num 20, .num 30, .num 40,
               .num 50, .num 60, .num 70, .num 80, .num 90]]
      = .ok (.arr [.num (p50Model [0, 10, 20, 30, 40, 50, 60, 70, 80, 90]),
                   .num (p90Model [0, 10, 20, 30, 40, 50, 60, 70, 80, 90])])) := by
  rw [variant_kernel_witness]
  intro h
  have hm : p90Model [0, 10, 20, 30, 40, 50, 60, 70, 80, 90] = 80 := rfl
  rw [hm] at h
  injection h with h1
  injection h1 with h2
  injection h2 with _ h3
  injection h3 with h4 _
  injection h4 with h5
  omega

end QuantilesFlight
