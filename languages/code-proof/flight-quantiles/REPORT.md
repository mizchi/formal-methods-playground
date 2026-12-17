# Flight probe report: quantiles kernel (Phase 3 option A)

Lane: **flight** (mechanical translation into the skill's tested
TypeScript/JavaScript semantics, model equality proofs, pinned
statement). Target: `quantiles-kernel.ts` in this directory (sha256
`984208c0e2f42ab4393163ed2da9a553715f897da43b56c36cdd7027080b16cd`),
a kernel extracted from monet's `quantiles`
(`src/ci/contracts.ts:107`, HEAD `37b12a3`):

```ts
export function quantiles(values: number[]): Quantiles {
  need(values.length > 0); const sorted = [...values].sort((a,b) => a-b);
  return { p50: sorted[Math.ceil(sorted.length * 0.5)-1]!,
           p90: sorted[Math.ceil(sorted.length * 0.9)-1]! };
}
```

The original is outside the TypeScript first slice on several counts
(sort with a closure, multiplication, float literals, object return,
non-null assertion), and element assignment is also outside the slice,
so an in-place insertion sort cannot be written either. The kernel
therefore does **not sort**: it takes the already-sorted array and
computes the two indices with integer addition/comparison loops
(`p50Index`: `i + i + 2 < n`; `p90Index`: `left = 10, 20, ...` against
`right = 9n` by repeated addition), then selects. What flight proves
is about this kernel; the sorting step and the float-ceil formula of
the shipped code are bridged by difftest, not proof (below).

## Outcome

**No bug found in the translation, under assumptions** (semantics
`421fcfbb04e8` per the skill's `PINS.toml`; skill checkout `cfc4616`).
STATUS is 12/12 obligations proved (`STATUS.md`: 5/5 function = model,
1/1 model property, 1/1 pinned), audit passes, comparator accepts the
pinned statement. The qualifier is for the assumptions:

- **Pre is a hypothesis, not enforced by the TS code**: nonempty,
  nondecreasing, safe-integer elements, `length <= 100000`. The
  original throws on empty input; the kernel would select `undefined`
  there, which is outside the claim. Float inputs (the original
  accepts them; CI durations are numbers) are also outside Pre.
- **Sortedness is assumed, not established.** Nothing here proves the
  caller's array is sorted, and the kernel does not sort. For shipped
  monet code the sorting is `Array.prototype.sort` with a numeric
  comparator, bridged by the equivalence difftest.
- **The semantics is tested, not proved** (as Phase 3B): the theorem
  is about the translation under the skill's JS/TS interpreter model,
  validated against pinned tsc 7.0.2 + Node 24.21.0.
- **Two environment deviations** carried over from Phase 3B: memguard
  system-scope cap instead of the unavailable user scope, comparator
  `--inadvisably-no-sandbox` (bwrap cannot mount proc here).

## Pinned statement

Owner ruling D1 (2026-12-17): mizchi approved Phase 3 option A with
the property set p50 ≤ p90 / membership / index bounds / exact index;
`DECISIONS.md` records the basis. No weakening was needed.
`pinned/Pinned/Challenge.lean` states, for `Pre xs` and
`xs.length + 300 <= fuel`:

- `Pinned.quantilesKernel_correct`: `Js.run` of the translation on
  `[.arr (xs.map .num)]` equals
  `.ok (.arr [.num (p50Model xs), .num (p90Model xs)])` — the `.ok`
  equality is the safety companion (no stuck/range/exception/
  out-of-fuel on Pre inputs at sufficient fuel) — and
  `p50Model xs <= p90Model xs`, both models are elements of `xs`,
  both indices are `< xs.length`, and `p50Idx <= p90Idx`.
  Exact-index correctness is the model definition:
  `p50Model xs = xs.getD ((len - 1) / 2) 0`,
  `p90Model xs = xs.getD ((9 * len + 9) / 10 - 1) 0`, the integer
  forms of `ceil(len * 0.5) - 1` / `ceil(len * 0.9) - 1`.

Proof structure: `p50Index_eq_model` / `p90Index_eq_model` (loop
invariants by induction on remaining iterations), `p50_callFunc` /
`p90_callFunc` via a shared `select_callFunc`, `quantilesKernel_eq_model`,
`quantilesModel_props` (sortedness monotonicity proved by induction;
the core library has no `Pairwise.rel_get_of_le`), composed into the
pinned theorem. Witnesses `witness_kernel` / `witness_indices` are
kernel-checked against the translation (`rfl`).

## Translation and proof friction

Translation needed no semantics extension (47-line module, lockfile-
diffed in the gate). The proof is where this target differs from
seat-limit: it has loops, and the JS/TS slice ships **no
symbolic-execution lemma set**. Unfolding `Js.exec` with plain `simp`
recurses into the while loop once per fuel successor (measured: 89 s
and kernel deep recursion on the p50 loop's base case). The probe
therefore builds a minimal one-step lemma set first
(`ProofsLib/Quantiles.lean`, ~330 of its 891 lines: `exec_while_false/
true`, block/decl/assign/ret, eval of var/const/add/lt/length/index/
call/mkArr, `callFunc` return, `run_of_callFunc`), each proved by
rewriting with a single `eq_def`. With those, loop proofs are ordinary
induction; the remaining friction is fuel-layer bookkeeping
(`(k + n + 96) + 1` normal forms) and cast normal forms
(`.num ↑(9 * n)` vs `.num (↑n + ...)`), not the mathematics.

One comparator trap: the pinned theorem must spell
`Translated.Quantiles.program` exactly as the challenge does; stating
it through the local `abbrev P` made the comparator reject the
statement match.

## Evidence

- `scripts/audit.sh`: **AUDIT OK** (5 theorems, standard axioms only).
- Comparator: "Your solution is okay!", kernel replay accepted
  (no-sandbox deviation as above).
- Difftest vs pinned Node: `langdriver.py --lang TypeScript`,
  17 cases, verdict **agree**.
- **Equivalence bridge vs the original** (`difftest/run-equivalence.sh`,
  pinned tsc emit + Node 24.21.0): `kernel(sorted(input))` vs monet's
  `quantiles(input)` — **270 agreed / 0 disagreed / 0 failed** over
  lengths 1–30, 31, 50, 99, 100, 101, 200, 499, 500 ×
  asc/desc/const/duplicates/random/shuffled, plus max-safe-integer and
  negative cases. Index formulas vs float `Math.ceil` agree for all
  lengths 1–2000. Empty input: original throws, kernel returns
  `[undefined, undefined]` (excluded by Pre). This is evidence about
  the bridge (sorting + float ceil), not a proof of it; float-element
  inputs were not difftested because they are outside Pre.
- Negative control (variant only): `p90Index` with `left` starting at
  0 (index one too large). `variant_not_correct` refutes the pinned
  statement for the variant translation on `[0, 10, ..., 90]`
  (p90 = 90, model 80), and `variant/replay.sh` reproduces natively
  under pinned tsc+Node, exit 42.
- `check.sh` gate: **all applicable steps passed** on the committed
  tree (32 s warm, reusing Phase 3B's `.lake` via symlink and the
  cached oracle deps; no `lake update`), including the
  pinned-challenge-unchanged step. N/A steps (lint,
  used-subset, trusted suite, shared-state, pattern checkers) report
  reasons, as in Phase 3B.

## Trust boundary

`TRUST.md` is the row-by-row record. Beyond Phase 3B's rows, the new
trusted surface is the **extraction itself**: that the kernel's
index arithmetic is the original's, and that the input is sorted.
The first is difftest-backed (270 cases + index formula to length
2000); the second is a Pre hypothesis the shipped code discharges by
sorting, which this probe does not verify. No row is human-reviewed;
mizchi approved the property set and the extraction design, not
these rows.

## Cost (this VM, 1.5 CPU; Phase 3B setup reused)

| Stage | Wall |
|---|---|
| preflight `--lane flight` | 7.6 s, 1 STOP (memguard, known deviation) |
| translation (`ts2lhl.py`, kernel + variant) | ~2.3 s each |
| `lake update` / oracle pinning | 0 (reused: symlinked `.lake`, cached deps) |
| proof authoring | ~25 Lean compiles at 4–8 s; generic lemma set first, then loops, selection, kernel |
| equivalence difftest | 0.3 s |
| langdriver difftest | 8.4 s |
| audit + comparator + status (in gate) | gate total 32 s warm |

Against Phase 3B, setup reuse removed the 6-minute/7.4 GB dependency
fetch and oracle placement entirely. What remained is proof-authoring
cost, and on a loop target it is dominated by the missing JS/TS
symbolic-execution lemmas: roughly a third of the proof file is the
one-step lemma set that a `Py.Sym`-equivalent would have provided.
Semantics extension (sort, multiplication, element assignment) was
not attempted; its cost is still unmeasured, and it is what proving
the shipped `quantiles` as-is would require.

## Rebuilding

As Phase 3B: elan Lean v4.35.0, a code-proof checkout at `cfc4616`
(absolute paths in `lakefile.toml` / `check.sh` must point at it),
pinned oracle deps under `~/.cache/code-proof-flight-deps`, then
`./check.sh`. `.lake/` here is a symlink to `../flight-seat-limit/.lake`
(git-ignored); a fresh clone without it pays the `lake update` from
Phase 3B. `pinned/Pinned/Solution.lean` and `pinned/comparator.json`
are generated and git-ignored.
