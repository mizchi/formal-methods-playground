// Equivalence bridge evidence: kernel(sorted(input)) vs monet's original
// quantiles(input), over boundary + seeded random integer inputs.
// This is difftest evidence, not proof: the sorting step and the
// float-ceil index formula of the original are bridged here, while the
// flight proof covers the kernel on already-sorted input.
//
// Usage: node equivalence.mjs <compiled-kernel.mjs>
import { quantiles } from "./original.mjs";

const kernel = await import(process.argv[2]);

let agreed = 0, disagreed = 0, failed = 0;
const failures = [];

function check(values, label) {
  let expected, got;
  try {
    expected = quantiles(values);
  } catch (e) {
    failed++; failures.push(`${label}: original threw ${e.message}`);
    return;
  }
  try {
    const sorted = [...values].sort((a, b) => a - b);
    const [p50, p90] = kernel.quantilesKernel(sorted);
    got = { p50, p90 };
  } catch (e) {
    failed++; failures.push(`${label}: kernel threw ${e.message}`);
    return;
  }
  if (got.p50 === expected.p50 && got.p90 === expected.p90) agreed++;
  else {
    disagreed++;
    failures.push(`${label}: len=${values.length} expected ${JSON.stringify(expected)} got ${JSON.stringify(got)}`);
  }
}

// mulberry32, fixed seed
let state = 0xC0FFEE;
function rand() {
  state |= 0; state = (state + 0x6D2B79F5) | 0;
  let t = Math.imul(state ^ (state >>> 15), 1 | state);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const ri = (lo, hi) => lo + Math.floor(rand() * (hi - lo + 1));

const lengths = [];
for (let n = 1; n <= 30; n++) lengths.push(n);
lengths.push(31, 50, 99, 100, 101, 200, 499, 500);

for (const n of lengths) {
  const asc = Array.from({ length: n }, (_, i) => i * 10);
  check(asc, `asc n=${n}`);
  check([...asc].reverse(), `desc n=${n}`);
  check(Array.from({ length: n }, () => 42), `const n=${n}`);
  check(Array.from({ length: n }, () => ri(0, 3)), `dup n=${n}`);
  check(Array.from({ length: n }, () => ri(-1000, 1000)), `rand n=${n}`);
  check(Array.from({ length: n }, () => ri(0, 100000)), `rand-pos n=${n}`);
  // shuffled ascending: same multiset, random order
  const sh = [...asc];
  for (let i = sh.length - 1; i > 0; i--) {
    const j = Math.floor(rand() * (i + 1));
    [sh[i], sh[j]] = [sh[j], sh[i]];
  }
  check(sh, `shuffle n=${n}`);
}
// large safe-integer values, negatives
check([9007199254740991, 0, -9007199254740991], "max-safe");
check([1099511627776, -1099511627776, 5, 5, -5], "large");
check([-1], "single-negative");
check([0], "single-zero");

// index formula vs float ceil, lengths 1..2000
let idxAgreed = 0, idxDisagreed = 0;
for (let n = 1; n <= 2000; n++) {
  const a = kernel.p50Index(n) === Math.ceil(n * 0.5) - 1;
  const b = kernel.p90Index(n) === Math.ceil(n * 0.9) - 1;
  if (a && b) idxAgreed++; else idxDisagreed++;
}

// empty: original throws (excluded by Pre); kernel selects undefined
let emptyOriginalThrows = false;
try { quantiles([]); } catch { emptyOriginalThrows = true; }
const emptyKernel = kernel.quantilesKernel([]);

console.log(JSON.stringify({
  agreed, disagreed, failed,
  indexFormula: { agreed: idxAgreed, disagreed: idxDisagreed, lengths: "1..2000" },
  empty: { originalThrows: emptyOriginalThrows, kernel: emptyKernel.map(String) },
  failures: failures.slice(0, 10),
}, null, 2));
process.exit(disagreed === 0 && failed === 0 && idxDisagreed === 0 ? 0 : 1);
