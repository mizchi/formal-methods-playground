# NOTES

## Brief

Flight-lane probe Phase 3 option A: kernel extracted from monet's
`quantiles` (`src/ci/contracts.ts:107`, HEAD `37b12a3`; callers in
`src/ci/plan.ts:65`, `src/ci/analyze.ts:111-148`, CI duration samples).
Original: throws on empty, ascending sorted copy,
`p50 = sorted[ceil(n*0.5)-1]`, `p90 = sorted[ceil(n*0.9)-1]`.
Kernel `quantiles-kernel.ts` (sha256
984208c0e2f42ab4393163ed2da9a553715f897da43b56c36cdd7027080b16cd):
selection over pre-sorted input, index loops with integer
addition/comparison only. Sorting is outside the TS first slice
(sort/closure/multiplication/float literals/object return/non-null
assertion all rejected; element assignment also rejected, so no
in-place insertion sort either).

Domain (Pre): nonempty, nondecreasing, safe-integer elements,
length <= 100000. Float elements (original accepts) and empty input
(original throws) are outside the claim.

Reference pin: tsc 7.0.2 + Node 24.21.0, exactly the semantics'
oracle.toml; deps reused from Phase 3B cache. Preflight: TypeScript
ready, 1 STOP (memguard user scope unavailable; system-scope cap
deviation as Phase 3B).

## Owner rulings

- 2026-12-17, D1: mizchi approved Phase 3 option A with the extraction
  design and property set. Applied in Props/Quantiles.lean and
  pinned/Pinned/Challenge.lean. Any weakening would be a new STOP.

## Properties

- quantilesKernel_correct: pinned. Pre + fuel >= length + 300 =>
  run = .ok [p50Model, p90Model], p50 <= p90, membership, index
  bounds/order. Witness: [10,20,30,40] -> [20,40] kernel-checked.
- p50Index_eq_model / p90Index_eq_model / p50_callFunc / p90_callFunc /
  quantilesKernel_eq_model: function = model obligations.
- quantilesModel_props: model-level property.

## TODO

- Semantics extension (sort/multiplication/element assignment) to
  prove shipped quantiles as-is: separate decision, unmeasured cost.
- Push of Phase 3B+A commits to PR #6: owner's call.

## Findings

- No semantics extension needed for the selection kernel; translation
  47 lines, ~2.3 s.
- JS/TS slice has no symbolic-execution lemmas; plain simp on Js.exec
  recurses into while per fuel successor (89 s + kernel deep recursion
  measured). A minimal one-step lemma set (~330 lines) makes loop
  proofs ordinary induction.
- Equivalence vs original: 270/270 agreed; index formula vs float
  ceil agreed lengths 1-2000; empty diverges by design (Pre).
- Negative control: p90 off-by-one variant refuted in Lean and
  replayed natively (exit 42). Variant-only.
- Comparator rejects statement stated via local abbrev P; spell
  Translated.Quantiles.program as in the challenge.
