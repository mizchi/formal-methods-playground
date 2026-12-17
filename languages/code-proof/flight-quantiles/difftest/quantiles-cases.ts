// Quantiles kernel extracted from monet's quantiles (src/ci/contracts.ts:107
// at 37b12a3) for the code-proof flight-lane probe, Phase 3 option A.
//
// Original: need(values.length > 0); sorted ascending copy;
// p50 = sorted[ceil(n * 0.5) - 1], p90 = sorted[ceil(n * 0.9) - 1].
// The original is outside the TypeScript first slice (sort with a closure,
// multiplication, float literals, object return), and element assignment
// is also outside the slice, so this kernel does NOT sort: it takes the
// already-sorted array and computes the two indices with integer
// addition/comparison loops only, then selects. Sorting equivalence is
// bridged by difftest against the original, not proved (see REPORT.md).
//
// Domain (Pre): sorted ascending, 1 <= length <= 100000, safe-integer
// elements. Empty input is excluded (the original throws); here it would
// select undefined.

function p50Index(n: number): number {
  let i = 0;
  while (i + i + 2 < n) {
    i = i + 1;
  }
  return i;
}

function p90Index(n: number): number {
  const right = n + n + n + n + n + n + n + n + n;
  let i = 0;
  let left = 10;
  while (left < right) {
    i = i + 1;
    left = left + 10;
  }
  return i;
}

function p50(sorted: number[]): number | undefined {
  return sorted[p50Index(sorted.length)];
}

function p90(sorted: number[]): number | undefined {
  return sorted[p90Index(sorted.length)];
}

function quantilesKernel(sorted: number[]): (number | undefined)[] {
  return [p50(sorted), p90(sorted)];
}

// lhl-case: p50Index [1]
// lhl-case: p50Index [2]
// lhl-case: p50Index [10]
// lhl-case: p50Index [11]
// lhl-case: p50Index [100]
// lhl-case: p90Index [1]
// lhl-case: p90Index [10]
// lhl-case: p90Index [11]
// lhl-case: p90Index [19]
// lhl-case: p90Index [20]
// lhl-case: p90Index [100]
// lhl-case: quantilesKernel [[10, 20, 30, 40]]
// lhl-case: quantilesKernel [[0, 10, 20, 30, 40, 50, 60, 70, 80, 90]]
// lhl-case: quantilesKernel [[5]]
// lhl-case: quantilesKernel [[-5, 0, 5]]
// lhl-case: p50 [[10, 20, 30, 40]]
// lhl-case: p90 [[10, 20, 30, 40]]
