# Flight probe report: seat-limit.ts (Phase 3 option B)

Lane: **flight** (mechanical translation into the skill's tested
TypeScript/JavaScript semantics, model equality proofs, pinned
statements). Target: `seat-limit.ts` in this directory (sha256
`9a539fecfd4ac7b9367de125837282477c3d57e9c2fa0dbc744fa538c90566b2`),
authored for this probe inside the TypeScript first slice: two
top-level `number`-only functions, `+`/`-`/comparisons, `Option`
encoded as the `-1` sentinel. No production code is involved.

## Outcome

**No bug found in the translation, under assumptions** (semantics
`421fcfbb04e8` per the skill's `PINS.toml`; skill checkout
`cfc4616`). The qualifier is for the assumptions below, not for an
open proof obligation: STATUS is 8/8 obligations proved
(`STATUS.md`), audit passes, and the comparator accepts the pinned
statements.

Assumptions the outcome rests on:

- **Pre is a hypothesis, not enforced by the TS code.** Callers must
  supply safe integers with `0 <= members <= 9007199254740990` and
  `0 <= seats <= 9007199254740991`. Negative inputs and values past
  the safe-integer bound are outside the claim. This diverges from
  the u32 domain of Phases 0-2: no wrap, no panic; past the bound
  the model outcome is RANGE and real JavaScript would round.
- **The semantics is tested, not proved.** The theorem is about the
  translation under the skill's JS/TS interpreter model. That model
  is validated by conformance corpora and difftest against the
  pinned reference (tsc 7.0.2 emit + Node 24.21.0), not by a proof
  about TypeScript or V8.
- **Two environment deviations** (below): the memory guard and the
  comparator sandbox could not run as shipped on this VM.

## Pinned statements

Owner ruling D1 (2026-12-17): mizchi approved Phase 3 option B with
the Phase 0-2 property set carried over; `DECISIONS.md` records the
basis. No weakening was needed. `pinned/Pinned/Challenge.lean`
states, for `Pre m s` and `100 <= fuel`:

- `Pinned.reserveSeat_correct`: `Js.run` of the translation on
  `[.num m, .num s]` equals `.ok (.num (reserveModel m s))`, the
  model value is `-1` exactly when `s <= m`, and when `m < s` it is
  `m + 1 <= s`. The `.ok` equality is also the safety companion: no
  stuck, range, exception, or out-of-fuel outcome on Pre inputs at
  sufficient fuel.
- `Pinned.seatsLeft_correct`: same shape; the model is truncated
  subtraction (`s - m` when `m < s`, else `0`, always `>= 0`).

`fuel` is the interpreter's step bound; the statement quantifies
over every `fuel >= 100` rather than fixing one value. Termination
of the real program is not a separate claim (the functions are
straight-line; the fuel bound is generous).

Proof structure: `reserveSeat_eq_model` / `seatsLeft_eq_model`
(function = model, both branches), `reserveModel_props` /
`seatsLeftModel_props`, composed into the pinned theorems.
Witnesses `witness_admitted` / `witness_refused` /
`witness_seats_left` are kernel-checked against the translation
itself (`rfl`), so Pre and both branches are inhabited.

## Translation and model equality

`Translated/SeatLimit.lean` is the mechanical output of
`ts2lhl.py` (24 lines, unedited; `check.sh` re-translates and
diffs). No semantics extension was needed: the target stays inside
the first slice. The model definitions in `Props/SeatLimit.lean`
are hand-written; the eq-model theorems are what connect them to
the translation.

One friction worth recording: the JavaScript/TypeScript slice
ships **no symbolic-execution lemma set** (no `Proofs/` directory;
Python has `Py.Sym`). The eq-model proofs unfold the interpreter
and the `ExceptT`/`StateM` monad with `simp` directly — a large,
brittle simp set per branch, found by experiment (~15 scratch
compiles). For a target with loops or calls this gap, not the
translation, would dominate proof cost.

## Evidence

- `scripts/audit.sh`: **AUDIT OK** for both pinned theorems, both
  eq-model theorems, and the variant refutation (standard axioms
  only: `propext`, `Classical.choice`, `Quot.sound`).
- Comparator: `lake comparator` over `pinned/Pinned/Challenge.lean`
  — "Your solution is okay!", kernel replay accepted. Deviation:
  `pin-check.sh`'s sandboxed run fails on this VM (`bwrap` cannot
  mount proc), so the comparator ran with
  `--inadvisably-no-sandbox` on this project's own code. Statement
  equality, axiom restriction, and kernel replay are unaffected;
  the sandbox protects against a hostile project, which this is
  not. Go/landrun were not needed (Lean 4.35 ships the comparator)
  and were not installed.
- Difftest vs pinned Node: `langdriver.py --lang TypeScript` on
  `difftest/seat-limit-cases.ts` (source copy + 14 `lhl-case`
  lines, including `9007199254740990/91` boundaries):
  `{"verdict": "agree", "cases": 14}`. Oracle is exactly the
  semantics' pin: tsc 7.0.2, Node 24.21.0 (binary sha256
  `7fde7b8a...246df4c`, matching `oracle.toml`); host node
  v24.22.1 was not used as oracle. Acorn 8.19.0.
- Negative control (variant only): guard weakened to
  `members <= seats` in `variant/seat-limit-variant.ts`.
  `variant_not_correct` refutes the pinned statement for the
  variant translation at `members = seats = 1`, and
  `variant/replay.sh` reproduces natively under pinned tsc+Node:
  `reserveSeat(1,1) = 2 (spec: -1)`, exit 42. This says the spec
  distinguishes the two guards; it is not evidence about the
  original beyond that.
- `check.sh` gate: **all applicable steps passed** (56 s warm;
  first run in the committed artifact directory took 2m22 s and
  exposed that the comparator inputs are git-ignored build
  products the gate must generate, as `pin-check.sh` does — fixed
  in the gate). Steps with no shipped tool for this slice
  (used-subset coverage, trusted suite) report N/A with reasons in
  the script and in `TRUST.md`; they are gaps, not passes.

## Trust boundary

`TRUST.md` is the row-by-row record. Summary: pinned statements,
frontend/parser, reference pin, and checkers are agent-reviewed
against the approval and the pins; no library models or
environment contracts are used. Unreviewed rows: used-subset
coverage (no rule-coverage data for TS/JS; reached rules listed by
hand), trusted suite (none shipped for the first slices;
test262/TS conformance are pinned upstream but were not run here),
and input enforcement (Pre). No row is human-reviewed; mizchi
approved the property set and the plan, not these rows.

## Deviations from the shipped process

1. **Memory guard.** Preflight STOP: `memguard.sh`'s systemd user
   scope is unavailable on this VM (`Failed to connect to bus`).
   Heavy commands ran under a systemd system scope with
   `MemoryMax=4G`/`MemorySwapMax=0` instead, with
   `MEMGUARD_HELD=1` for nested skill scripts. Same cap, different
   mechanism; `check.sh` encodes it.
2. **Comparator sandbox** (above): `--inadvisably-no-sandbox`.
3. **Challenge authorship.** The challenge file was authored by the
   agent under ruling D1 rather than committed by the owner first;
   the approval basis is recorded in the file header and
   `DECISIONS.md`.

## Cost (this VM, 1.5 CPU)

| Stage | Wall |
|---|---|
| npm deps (typescript@7.0.2, acorn@8.19.0) | 4.2 s |
| pinned Node 24.21.0 download + sha256 verify | placed under `~/.cache/code-proof-flight-deps`; tarball and binary hashes verified |
| preflight `--lane flight` | 62 s, 1 STOP (memguard) |
| project init | 0.3 s |
| translation (`ts2lhl.py`) | 5.6 s (variant 5.2 s) |
| `lake update` (Mathlib/FloatLib fetch + cache) | 6m02 s, `.lake` 7.4 GB |
| TypeScript semantics build | 52 s |
| Translated + Props build | 21 s |
| eq-model proof search | ~15 scratch compiles at 4-8 s each, plus one 104 s dead end (importing `Mathlib.Tactic`) |
| ProofsLib build | ~9 s |
| audit (5 theorems) | 19 s |
| comparator (no-sandbox) | 21 s |
| difftest | first attempt 92 s and failed (Harness not built); building the whole `Harness` library pulls every language and was killed after 304 s; `lake build Harness.TypeScript` 5.3 s, then langdriver 5.4 s, agree |
| status probe | 4.7 s |

Where flight's cost sits for a trivial target: not translation
(6 s) and not the proof statements. It sits in (a) dependency
weight — a 6-minute, 7.4 GB `lake update` for Mathlib/FloatLib
that the proved closure never imports, because the semantics
package requires them; (b) oracle pinning — placing exact
tsc/Node/Acorn versions and keeping the host node out of the
oracle role; (c) missing proof infrastructure for JS/TS (no Sym
lemmas); and (d) the pinning/audit/status machinery, each step
individually cheap but numerous, with two VM-environment
deviations to work around. The days-to-weeks flight cost the
skill warns about would come from semantics extension and
statement negotiation on a real target; none of that was needed
here, and this probe does not measure it.

## Rebuilding

Prerequisites: elan Lean v4.35.0, a code-proof checkout at
`cfc4616` (the `lakefile.toml` semantics path and `check.sh`'s
`skill=` path are absolute and must be edited to point at it),
and the pinned oracle deps (`LEANSEM_TS`, `LEANSEM_NODE_DEPS`,
`LEANSEM_NODE`; `check.sh` defaults them to
`~/.cache/code-proof-flight-deps`). Then `./check.sh` in this
directory. `.lake/`, `pinned/Pinned/Solution.lean`, and
`pinned/comparator.json` are generated and git-ignored.
