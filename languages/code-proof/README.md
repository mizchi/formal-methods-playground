# code-proof probe: breeze (wp/sc), cert, and flight lanes on the seat-limit core

[Meta's code-proof](https://github.com/facebookresearch/code-proof)
skill (HEAD `cfc4616`, 2026-12-15) packages three verification lanes
over Leanified Hoare Logic. This probe ran the cheapest one, **breeze**
(hand-written encoding in a small while language + approximation
ledger + native difftest/replay), on the same target and the same four
properties as the Keal probe (`languages/keal/`, on the `keal-trial`
branch): `reserve_seat` / `seats_left` over all `u32` inputs. Lane and
semantics were fixed up front (breeze, sequential `wp`, autonomous).

Note on provenance: the runs were executed on a branch based on
`467c126`, before the Keal probe reached `main`, so the source was
copied unchanged from `languages/keal/seat-limit/src/lib.rs` at
`0b291db` (sha256 in `seat-limit/INPUT.md`). The branch has since been
rebased onto `main` with the Keal probe merged (`34605ee`); the copy
is kept so the frozen run artifacts stay byte-identical to what was
checked, and it matches the original.

## Layout

| Path | What |
|---|---|
| [`seat-limit/`](seat-limit/) | main breeze run: INPUT / LEDGER / REPORT / Verify.lean / difftest, source copy `lib.rs` |
| [`seat-limit-variant/`](seat-limit-variant/) | negative control: guard weakened to `members <= seats`, refutation + native replay |
| [`write-skew-racy/`](write-skew-racy/) | Phase 1: concurrent `sc`, check-then-act invites refuted + native replay (`invite_racy.c`, model implementation) |
| [`write-skew-locked/`](write-skew-locked/) | Phase 1: same protocol with read-check-insert in one critical section, rely-guarantee proof + native stress |
| [`cert-seat-limit/`](cert-seat-limit/) | Phase 2: cert lane (CompCert `Csem`) on a C rendering of the seat-limit core; full project + `REPORT.md` |
| [`flight-seat-limit/`](flight-seat-limit/) | Phase 3B: flight lane on a TypeScript port; full project + `REPORT.md` + `STATUS.md` |
| [`flight-quantiles/`](flight-quantiles/) | Phase 3A: flight lane on a kernel extracted from monet's `quantiles`; full project + `REPORT.md` + equivalence difftest |

The runs were executed in `.code-proof/breeze/<name>/` per the skill's
convention and copied here so they are committable; the copies are
identical.

## Result (2026-12-17, this machine)

Main run — **no bug found in the encoding**:

```
breeze-check: PASS seat_limit_ok (wp proof)
'seat_limit_ok' depends on axioms: [propext, Classical.choice, Quot.sound]
difftest overflow-checks=on:  56 agreed, 0 disagreed, 0 failed to run
difftest overflow-checks=off: 56 agreed, 0 disagreed, 0 failed to run
```

Negative control — **bug confirmed** (on the variant, by design):

```
breeze-check: PASS seat_limit_variant_not_ok (wp refutation)
'seat_limit_variant_not_ok' depends on axioms: [propext, Quot.sound]
difftest overflow-checks=on:  56 agreed, 0 disagreed, 0 failed to run
difftest overflow-checks=off: 55 agreed, 1 disagreed, 0 failed to run
breeze-replay: REPRODUCED   (reserve_seat(1, 1) = Some(2), spec wants None)
```

The single checks-off disagreement is the ledger's one divergent
corner, predicted before running: at `members = seats = u32::MAX` the
variant wraps to `Some(0)` while the encoding's overflow `ASSERT`
faults. The witness (`1, 1`) is build-mode independent.

## Commands

Prerequisites: python3 ≥ 3.11, elan with Lean `leanprover/lean4:v4.35.0`,
rustc for the difftest/replay. A code-proof checkout provides the
skill; nothing is installed into this repo.

```sh
export PATH="$HOME/.elan/bin:$HOME/.cargo/bin:$PATH"   # if not already
SKILL=/path/to/code-proof/skills/code-proof
cd $SKILL && bash scripts/preflight.sh --lane breeze --semantics wp
# difftest (either run directory):
SKILL=$SKILL bash languages/code-proof/seat-limit/difftest/run.sh
# verdict (the only one that counts):
python3 $SKILL/breeze/bin/breeze_check.py \
  languages/code-proof/seat-limit/Verify.lean
python3 $SKILL/breeze/bin/breeze_check.py \
  languages/code-proof/seat-limit-variant/Verify.lean
# native replay of the negative-control witness:
python3 $SKILL/breeze/bin/breeze_replay.py \
  languages/code-proof/seat-limit-variant
```

Pass looks like the output above. Fail looks like: `breeze-check:
FAIL`, a difftest disagreement not predicted by the ledger, or
`NOT REPRODUCED` from the replay.

## Cost

Measured on the same throttled VM as the Keal probe (1.5 CPU).

| Stage | Wall |
|---|---|
| toolchain | already present from the Keal probe (elan/Lean v4.35.0, rustc 1.100.1) but not on `PATH`; no install needed |
| preflight (builds the LHL snapshot) | 47 s |
| main run: encoding+spec compile, difftest, proof, checker | ~1 min of compute; 9 Lean compiles of the 25 budget |
| variant run: encoding, difftest, refutation, checker, replay | ~40 s of compute; 6 Lean compiles |
| `breeze_check.py` alone | 36 s (proof) / 20 s (refutation) — most of each run's wall time |

Against Keal's first-project cost (~1.5 h of toolchain builds,
multi-GB), breeze is nearly free to start: one Lean toolchain, no
Mathlib, no OCaml. The proof itself was more work than Keal's
(`step*` on the extracted model): contracts per function, WP tactics,
and three compile iterations fixing atom mismatches
(`σ.gv` vs `σ.glob.vars`, contract-precondition `headD` atoms). Still
small — 228 lines of Lean including encoding, spec, and checks.

## Friction found

1. **difftest line format is only in the tool header.**
   `difftest-compare` requires `[input] => result` lines; BREEZE.md
   does not say so. First difftest run reported 56/56 "failed to run"
   for a pure format mismatch. Reading the shipped example
   (`argmax-rust`) is the intended path and would have avoided it.
2. **WP goal atoms need manual alignment.** `wp_eval` normalises
   hypotheses to `σ.glob.vars` form while `spec.post` reads `σ.gv`;
   `omega` then sees distinct atoms. One `simp only [State.gv]` fixes
   it, but the error message does not hint at it.
3. **Contract preconditions stay folded.** `hpre : reserveSpec.pre …`
   destructures fine, but the bounds are `headD` atoms until re-typed
   by hand (`have hm1' : m ≤ … := hm1`).
4. **`breeze_check.py` is slow relative to compiling** (36 s vs ~4 s):
   kernel replay/audit dominates. Fine for a verdict gate, worth
   knowing before putting it in a tight loop.
5. **The run directory convention fights committing.** Runs live in
   `.code-proof/breeze/` (git-excluded by instruction); keeping them
   as probe artifacts means copying, and the copies then duplicate
   the working dirs.

None of these blocked the probe; 1 cost one difftest rerun, 2–3 cost
three proof compiles.

## Trusted surface, vs Keal

- **Keal**: the model is machine-extracted (Charon/Aeneas trusted);
  the theorem is about that model; drift is engineered away by
  re-extraction on pin bumps. Cost: three toolchains.
- **Breeze**: the encoding is hand-written by the agent and the theorem
  is about the encoding. The link to the Rust is the ledger (here:
  every row exact on the `u32` domain, with checks-off wrapping argued
  unreachable rather than modelled) plus 56-input difftest agreement
  in both overflow modes. Nothing re-derives the encoding when the
  source changes — drift is a human/agent discipline problem, partly
  mitigated by the freeze hash (encoding+spec fixed before proving)
  and by difftest disagreement being loud.
- **Negative control asymmetry**: Keal's gap report stayed `clean`
  and the proof failed with goals naming both errors. Breeze went one
  step further for bug-hunting: a checked refutation theorem plus a
  native replay (`Some(2)` at `members = seats = 1`), and the
  difftest pinpointed the one build-mode corner where encoding and
  variant diverge. For "is this function wrong?" breeze's evidence
  package is stronger; for "this property holds of the shipped code"
  Keal's is.
- **Spec side**: identical discipline in both — hand-written spec,
  read against intent. Breeze adds spec accept/reject checks and the
  freeze; Keal adds the gap report. Neither checks the spec against
  anything but the doc comment and tests.

## Phase 1: breeze `sc` on the write-skew protocol

Same lane, concurrent semantics (`sc`), on
`usecases/write-skew-seat-limit/`: two invites race for the last
seat of a 1-seat plan. The native targets are model
implementations written for the probe (`invite_racy.c` /
`invite_locked.c`, in-process renderings of the TLA+ model's
`"SI"` and `"SI_LOCK"` configurations), not the PostgreSQL handler
in the usecase's `repro/`. Lane, semantics, and autonomous mode
fixed up front as in Phase 0.

```sh
cd $SKILL && bash scripts/preflight.sh --lane breeze --semantics sc
python3 $SKILL/breeze/bin/breeze_check.py \
  languages/code-proof/write-skew-racy/Verify_sc.lean
python3 $SKILL/breeze/bin/breeze_replay.py \
  languages/code-proof/write-skew-racy
python3 $SKILL/breeze/bin/breeze_check.py \
  languages/code-proof/write-skew-locked/Verify_sc.lean
# locked native stress (evidence, not proof):
gcc -g -O0 -pthread -o /tmp/stress \
  languages/code-proof/write-skew-locked/invite_locked.c \
  languages/code-proof/write-skew-locked/difftest/stress.c && /tmp/stress
```

Racy run — **bug confirmed** (on the model implementation):

```
breeze-check: PASS two_invites_not_ok (sc refutation)
'two_invites_not_ok' depends on axioms: [propext, Quot.sound]
breeze-replay: REPRODUCED   (members 2 on a 1-seat plan;
  first hit at iteration 1/447/62 of 200,000, 3/3 runs)
```

The witness is a 19-step explicit `Reach` derivation: both
invites read `snap = 0`, both pass `snap < 1`, both insert. The
source is race-free (SeqCst atomics; `sched_yield` models the
SELECT-to-INSERT gap), so this is the `withdraw-c` pattern —
atomicity violation, nothing for ThreadSanitizer to find. TSan
was in any case unavailable on this VM (gcc runtime dies with
`unexpected memory mapping`; clang 23 ships no TSan archive), so
the replay ran plainly and exit 42 is the replay's own check.

Locked run — **no bug found in the encoding, under assumptions**:

```
breeze-check: PASS two_invites_ok (sc proof)
'two_invites_ok' depends on axioms: [propext, Classical.choice, Quot.sound]
stress: 50000 iterations, no over-admission (all ended at exactly 1)
```

Rely-guarantee proof (`LHLConc.RG`, lock-holder ghost, invariant
`x ≤ 1`, `Triple.par_bool`), adapted from the skill's
`withdraw-locked-c` example; it compiled on the first attempt
after the encoding/spec compile. The qualifier is the ledger's
one `under` row: the database layer. The proof covers the
fresh-read-under-lock shape only.

Cost: preflight 14 s (LHLConc snapshot build); each run ~20 s of
compute, again dominated by `breeze_check.py` (17 s / 13 s vs
~1 s Lean compiles); 3 and 4 Lean compiles of the 25 budget.
Reading the `sc` references and the four concurrent examples was
the real time sink, and it paid off: both the `Reach` derivation
and the RG proof were near-transcriptions of `counter-c` /
`withdraw-locked-c` with the invariant changed.

### vs the TLA+ model

`languages/tla/SeatLimitWriteSkew.tla` and these runs prove
overlapping claims about different objects:

- **TLA+** models the store: snapshot reads, commit rules, and
  four isolation configurations (`SI` and `RR_LOCK` violate
  `SeatsWithinLimit`; `SERIALIZABLE` and `SI_LOCK` hold, for
  different reasons). TLC explores the whole state space
  (21 / 11 states) — no witness needs to be guessed, and the
  green configs are green for distinguishable reasons. It says
  nothing about any program text.
- **Breeze `sc`** models program steps under SC: one explicit
  interleaving refutes the racy encoding, rely-guarantee proves
  the locked one for all interleavings. It connects to native
  code through the ledger + replay/stress, which TLA+ does not
  attempt. But the database semantics is baked into the encoding
  choices (insert = unconditional increment; fresh read under
  lock), so two of the four TLA+ configurations have no breeze
  counterpart here: SSI abort-at-commit (`SERIALIZABLE`) is not
  a program-step property, and `RR_LOCK` would need the snapshot
  read moved before `LOCK` — encodable, but a different run,
  and the one most likely to be gotten wrong by analogy with the
  locked proof. The ledger's `under` row is where that boundary
  is recorded; whether a reader notices it is the same
  discipline problem as Phase 0's drift.
- **Claim boundaries**: SC interleavings only (exact here —
  SeqCst atomics and a mutex leave no weak-memory outcomes);
  termination/deadlock not established (`CHolds` owes nothing
  for executions that never finish); encoding-to-source
  correspondence rests on ledger + replay, not on a theorem.
  Neither tool checks the spec (`members ≤ seats`) against
  intent, and neither knows which isolation level production
  actually runs — the usecase README's own caveat.

Net: for protocol-shape questions across isolation levels, TLA+
remains the sharper instrument; breeze `sc` earns its keep when
the question is about concrete code steps and a native witness
is wanted. The two compose: TLA+ picks the configuration, breeze
checks the handler-shaped rendering of it.

## Phase 2: cert lane on `seat_limit.c`

Same four properties, third lane: a C rendering of the core
(`cert-seat-limit/seat_limit.c`, `Option` as a `long long` `-1`
sentinel, no libc) extracted mechanically into CompCert `Csem`
and proved with the WP verifier. Full detail, trusted base, and
claim boundaries in
[`cert-seat-limit/REPORT.md`](cert-seat-limit/REPORT.md).

Outcome, in the lane's labels: **Post holds in Csem for calls
meeting Pre (partial correctness)** and **no undefined behaviour
in Csem for calls meeting Pre** for both functions, plus
whole-program `CSem_safe`; non-vacuity triple complete (safety
companions, kernel-evaluated reached-call witnesses, `PreCovers`
domain coverage over all uint32 pairs); `./check.sh` gate OK
(build + provenance + no-sorry + native-decide gate + axioms +
kernel replay + re-extraction, 95 s). Negative control
(`members <= seats`): **bug confirmed** by native replay
(`reserve_seat(1,1) = 2`, `reserve_seat(UINT_MAX,UINT_MAX) = 0`);
no cert-side refutation attempted.

Two caveats define this run. First, the bundled proofcert is
trimmed (no worked examples, no `gen_wp.py`, gate script
`check_native_decide.py` missing — local equivalent supplied),
and it lacks `libcMay_hides`, so statements are at
`LocalStore.noExt` rather than the canonical `libcMay`; body
proofs are generic in `(S, ExtHides S)`, so the gap is one lemma,
but the headline claim is weaker than the lane's standard form
and there is no any-client claim. Second, cost: preflight 40 s,
extraction 41 s, first builds minutes, ~30 proof iterations —
the two function bodies were short, `main` (locals surviving
calls) was the grind. Against breeze's minutes and Keal's
toolchain hours, cert sits in between on setup and well above
both on proof-authoring discipline.

Claim strength, three ways: breeze's theorem is about a
hand-written encoding (ledger + difftest link it to the source);
Keal's is about a machine-extracted model of the Rust (Charon/
Aeneas trusted); cert's is about the extracted C program under
CompCert semantics — the strongest object of the three, with
re-extraction gated in `check.sh`, at the price of C-only,
partial correctness, Csem's signed-overflow wrap, and (here)
the `noExt` instantiation. For a small C core that must stay
proved, cert is the lane that says the most; for finding bugs
in code as written, breeze's refutation-plus-replay package
remains cheaper and, on the variant, more direct.

## Phase 3: flight lane on `seat-limit.ts`

Same decision, fourth rendering: a TypeScript port
(`flight-seat-limit/seat-limit.ts`, top-level `number`-only
functions inside the TS first slice) mechanically translated into
the skill's tested JS/TS semantics, proved equal to a hand-written
model, with the Phase 0-2 property set pinned as comparator
challenge statements. Full detail in
[`flight-seat-limit/REPORT.md`](flight-seat-limit/REPORT.md).

Outcome: **no bug found in the translation, under assumptions**
(semantics `421fcfbb04e8`). STATUS 8/8 obligations proved; audit
OK; comparator accepted the pinned statements; difftest 14 cases
agree with pinned Node 24.21.0 (tsc 7.0.2). Negative control
(`members <= seats`): refuted in Lean for the variant translation
and reproduced natively (`reserveSeat(1,1) = 2`, spec `-1`),
variant-only. The domain diverges from Phases 0-2: safe integers
with an explicit Pre (`members + 1` still safe), no wrap or panic,
negative inputs excluded by hypothesis rather than by type. The
qualifier also covers two VM deviations: memguard's user scope is
unavailable here (system-scope cap instead), and the comparator
ran `--inadvisably-no-sandbox` because bwrap cannot mount proc.

Cost shape is the finding. Translation was 6 s and needed no
semantics extension. The plumbing around it was not free:
`lake update` 6m02 s and 7.4 GB of `.lake` for Mathlib/FloatLib
the proved closure never imports; exact oracle pinning (tsc/Node/
Acorn placed and hash-checked, host node kept out of the oracle
role); no symbolic-execution lemma set for JS/TS, so the eq-model
proofs unfold the interpreter/monad with simp directly; and the
audit/comparator/status machinery at ~20 s a step. Flight's
advertised days-to-weeks cost (semantics extension, statement
negotiation) was not exercised by this target and is not measured
here.

## Phase 3A: flight lane on a monet `quantiles` kernel

First non-toy target: monet's `quantiles`
(`src/ci/contracts.ts:107` — sorted copy, `p50`/`p90` at
`ceil(n*0.5)-1` / `ceil(n*0.9)-1`, throws on empty). The shipped
function is outside the TS first slice (sort with closure,
multiplication, float literals, object return), and element
assignment is too, so the probe extracts a **selection kernel**
over pre-sorted input: index loops with integer addition/comparison
only, then select. Full detail in
[`flight-quantiles/REPORT.md`](flight-quantiles/REPORT.md).

Outcome: **no bug found in the translation, under assumptions**.
STATUS 12/12 obligations proved (5 function = model, model
property, pinned statement: exact `[p50Model, p90Model]` result,
`p50 <= p90`, membership, index bounds/order, safety companion in
the `.ok` equality); audit OK; comparator accepted; gate 32 s warm
with Phase 3B setup reused. Negative control (p90 index
off-by-one): refuted in Lean, replayed natively, variant-only.

The honest boundary moved. What is proved is the kernel on sorted
input; what shipped monet code does beyond that — sorting, float
`ceil`, empty-input throw, float elements — is bridged by
difftest (270/270 agreed vs the original over boundary/random
inputs, index formula agreed for lengths 1-2000), not proof. That
is the extraction bargain in one line: flight's claim is exactly
as strong as the kernel is faithful, and here faithfulness is
evidence, not theorem. Proving the shipped function as-is means
extending the semantics (sort, multiplication, element
assignment), whose cost remains unmeasured.

Cost vs Phase 3B: setup reuse removed the dependency fetch and
oracle pinning entirely. The new cost is proof authoring on loops
without JS/TS symbolic-execution lemmas: plain `simp` on `Js.exec`
recurses into `while` per fuel successor (89 s + kernel deep
recursion measured), so ~330 of the 891 proof lines are a minimal
one-step lemma set (`exec_while_true/false`, eval/call/run steps)
that a `Py.Sym`-equivalent would have supplied. With it, loop
proofs are ordinary induction and each compile is 4-8 s.

## Four lanes, claim strength vs cost

| Lane | Theorem is about | Link to source | Cost on this target | Main caveat |
|---|---|---|---|---|
| Keal | machine-extracted model of the Rust | Charon/Aeneas extraction, re-runnable | ~1.5 h toolchain builds | three toolchains trusted; Rust subset |
| breeze | hand-written encoding | ledger + difftest/replay | minutes; 9/25 compiles | encoding can drift from source |
| cert | extracted C program in CompCert `Csem` | mechanical extraction, gated re-extraction | preflight/extraction ~40 s each, ~30 proof iterations | C only, partial correctness, here `noExt` not `libcMay` |
| flight | mechanical translation under tested JS/TS semantics | frontend translation, lockfile-diffed; difftest vs pinned reference | translation 6 s; 6 min/7.4 GB deps; oracle pinning; no JS Sym lemmas | semantics is tested, not proved; TS first slice only; Pre unenforced |

Reading: cert says the most about its object; Keal's extraction
keeps the model honest for Rust; flight's translation is equally
mechanical but its semantics carries conformance evidence rather
than a compiler correctness proof, and its slice limits (no
strings/objects/closures/sort/multiplication) decide applicability
before cost does. Breeze remains the cheap first look and the
strongest bug-hunting package. None of the four checks the spec
against intent.

## Verdict

Breeze earns its place as the cheap first look: minutes, one
toolchain, and a report whose claim boundary is unusually honest
(outcome labels refuse to say "verified"). On a target this small the
encoding was exact and the ledger short. Phase 1 (above) ran the
concurrent `sc` semantics on the write-skew protocol: the ledger
grew exactly one `under` row (the database layer), the outcome
labels carried the qualifier honestly, and both runs were
near-transcriptions of the shipped examples. The remaining
interesting test is a function where the ledger grows `over`/
`under` rows in the encoding itself — iterator-heavy or
`std`-touching Rust. For code that must
stay proved as it changes, Keal's extraction still buys something
breeze cannot: the model cannot silently drift from the source.
Phase 3 adds the flight data point: mechanical translation is
cheap and the pinning discipline is real, but on a trivial target
the fixed costs (dependency weight, oracle pinning, missing JS
proof lemmas) dominate, and the claim is only as strong as the
tested semantics and the slice the target fits in.
