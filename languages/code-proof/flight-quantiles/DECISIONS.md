# DECISIONS

## D1 [ruled] Property statements and kernel design for quantiles
- **Blocks:** Props, pinned challenge
- **Why now:** flight step 5 requires owner-approved statements before pinning.
- **Options:** (a) selection kernel over pre-sorted input with the approved
  property set (p50 <= p90, membership, index bounds, exact index),
  sorting bridged by difftest; (b) extend the TS semantics (sort,
  multiplication, element assignment) to prove the shipped code as-is.
- **Provisional:** none.
- **Ruling:** 2026-12-17, mizchi approved Phase 3 option A ("A（monet
  quantiles 抽出）を実行して") with the extraction design in the target
  selection memo. Option (a) applied; semantics extension not attempted.
