# Phase 2 report: cert lane pipeline smoke test (`seat_limit.c`)

Date: 2026-12-17. Skill: code-proof `cfc4616`, cert lane, bundled
proofcert (proofcert pin `3dff3fb728c3` per `PINS.toml`; Lean
`leanprover/lean4:v4.35.0`). Spec approval basis: mizchi approved the
trial plan and Phase 2 execution; the property set is the same four
properties as the Keal (Phase −1) and breeze (Phase 0) runs. No spec
weakening was needed or made.

## Target and encoding choice

`seat_limit.c` (sha256
`2a0eea060095e3001fa006565c29137d64c9b9209f06815c703be636671b237d`),
authored for this trial, no headers, no libc calls. `Option<u32>` is
encoded as `long long`: `-1` = refused, otherwise `members + 1`.
`main` calls both functions at `(1, 2)` so the reached-call witness
executes a real call. SafeC modifications: **none**
(`C_MODIFICATIONS.md`).

## Outcome (cert labels, exact)

- `reserve_seat`: **Post holds in Csem for calls meeting Pre (partial
  correctness)** and **no undefined behaviour in Csem for calls meeting
  Pre**.
- `seats_left`: **Post holds in Csem for calls meeting Pre (partial
  correctness)** and **no undefined behaviour in Csem for calls meeting
  Pre**.
- Whole program: **no undefined behaviour in Csem** (`CSem_safe`, from
  `main`).
- Negative control variant (`members <= seats` in `reserve_seat`):
  **bug confirmed** — by native replay only (see below); no cert
  refutation was attempted.

Fixed-program form, not any-client: the bundled proofcert has no
`libcMay_hides` lemma (see Friction), so statements are at the
external specification `LocalStore.noExt` (the program calls no
external functions). The body proofs are generic in `(S, hS :
ExtHides S)` (`*_gen` theorems in `Proof.lean`) and would instantiate
at the canonical `LibcSpecMay.libcMay` if that lemma were supplied;
that instantiation was **not** obtained and is not claimed. Any-client
form was not attempted: it needs client-generic bodies, a library
definition and a covered-client witness, which is a second project on
top of a pipeline smoke test whose external-spec instantiation is
already blocked by the missing lemma.

## Theorems of record (`SeatLimitCert/Statements.lean`)

Trusted spec vocabulary in `SeatLimitCert/Spec.lean` (definitions
only): `SeatVars`, `SeatPre` (args are exactly
`[Vint (repr 32 members), Vint (repr 32 seats)]`, both `< 2^32`,
memory unconstrained — Pre = all uint32 inputs), `ReservePost`
(trace `E0`, result `Vlong (repr 64 (if members < seats then
members + 1 else -1))`), `SeatsLeftPost` (trace `E0`, result
`Vint (repr 32 (seats - members))`, truncated subtraction),
`SeatDom`/`seatAbs` (all uint32 pairs).

- `reserve_seat_spec : CSem_fun_spec_holds noExt SeatLimit.p
  "reserve_seat" SeatPre ReservePost`
- `reserve_seat_fun_safe : CSem_fun_safe noExt SeatLimit.p
  "reserve_seat" SeatPre`
- `seats_left_spec`, `seats_left_fun_safe`: same shape for
  `"seats_left"` / `SeatsLeftPost`
- `seat_limit_safe : CSem_safe noExt SeatLimit.p`

The four properties read off `ReservePost`/`SeatsLeftPost` + the
safety companions: no UB in Csem at any uint32 input incl.
`UINT32_MAX`; admitted ⇒ result `members + 1 ≤ seats`; refused ⇒
`seats ≤ members` (result `-1`); `seats_left` exact.

## Non-vacuity triple

- Safety companions: `reserve_seat_fun_safe`, `seats_left_fun_safe`,
  plus whole-program `seat_limit_safe`. ✔
- Reached-call witnesses: `reserve_seat_pre_reached`,
  `seats_left_pre_reached` — kernel evaluation
  (`Exec.checkPreReachedId`, `decide +kernel`, fuel 200/200; no
  `native_decide`). ✔
- Domain coverage: `reserve_seat_pre_covers`,
  `seats_left_pre_covers : PreCovers SeatLimit.p f SeatPre SeatDom
  seatAbs` (covers / exact / determined). ✔

## Gate

`./check.sh` in this directory: **CERT GATE OK** (94.6 s wall,
including re-extraction and kernel replay of 9 modules).

1. `lake build` — includes the provenance instance
   (`SeatLimitCert/Provenance.lean`): MallocMayFail 0 violations,
   TrustedAxioms 0 violations (212 constants, 33 theorems), Returns
   0 violations, NamesCanonical 1/1, AsciiNames 8 modules.
2. `check_nosorry.py`: 9 files, 0 forbidden tokens.
3. `check_native_decide.py`: **missing from the bundled proofcert**;
   local equivalent `tools/check_native_decide.py` (documented
   semantics) reports 0 uses, no `axiom` token.
4. Axioms (`statements.txt`, 7 theorems): each depends only on
   `propext`, `Classical.choice`, `Quot.sound`.
5. Kernel replay: `leanchecker` on all 9 project modules. ✔
6. Re-extraction: `seat_limit.c` re-extracted
   (`--name-ids --first-unused 100000 --prog-module`) matches the
   committed `SeatLimitSrc.lean` byte-for-byte. ✔

Extraction provenance: `SeatLimitSrc.lean` sha256
`5e5c093897a1f28ed9b9c9ce0c98ec88d45de73c5462bdc13242877fd1f25e19`,
318 lines / 27,294 bytes; `SeatLimitProg.lean` 26 lines,
`SeatLimitNames.lean` 24 lines (368 lines total). Extractor: bundled
`csyntax2sexp-rs` (built with rustc 1.100.1) via
`proofcert/verifier/tools/csem-extract.sh`, gcc as preprocessor, no
headers/flags beyond the defaults. Concurrency: none in scope.

## Negative control

`variant/seat_limit_variant.c` weakens only the `reserve_seat` guard
to `members <= seats`. Native replay (`variant/replay.c`, gcc -O2):

```
variant reserve_seat(1,1) = 2 (spec: -1)
variant reserve_seat(UINT_MAX,UINT_MAX) = 0 (spec: -1)
```

**bug confirmed** for the variant, by replay. A cert-side refutation
(extract the variant, prove the negation of the spec statement) was
not attempted: it is a second extraction + proof project, and a
failed proof attempt alone would not have confirmed anything. Note
the `UINT_MAX` case wraps the unsigned `members + 1u` to 0 — defined
behaviour in C and in Csem, and exactly the corner the spec's
refused branch excludes.

## Timings (this VM, 1.5 CPU)

| Stage | Wall |
|---|---|
| preflight `--lane cert` (incl. Rust extractor build) | 40.2 s |
| extraction (`csem-extract.sh`) | 41.1 s |
| first `lake build` of spec module (verifier deps) | 117.7 s |
| first proof-module build (WP deps) | 243 s |
| subsequent proof builds | 2.5–10 s each, ~30 iterations |
| provenance first build | 47.9 s (incl. violation iteration) |
| `./check.sh` full gate | 94.6 s |

Proof authoring was the long pole in wall-clock terms (agent
iterations, not compute): 355 lines `Proof.lean`, 141 lines
`Witness.lean`, 81 lines `Spec.lean`. The two function bodies were
short; `main` (two calls, locals surviving calls, `&&` condition)
took most iterations.

## Friction

1. **Bundled proofcert is trimmed.** No `TOOLCHAIN.md` /
   `TRUSTED_BASE.md` / `WF_USER_GUIDE.md`, no `tests/calldag/`
   worked examples, no `gen_wp.py` / `gen_stmt.py`, and no
   `verifier/tests/check_native_decide.py` (gate step 3 fails out of
   the box; local equivalent supplied). Patterns had to be mined
   from `docs/proof-examples/calldag-karatsuba/` in the skill repo,
   whose referenced modules are not all present.
2. **`libcMay_hides` is absent**, so the canonical
   `LibcSpecMay.libcMay` instantiation cannot be formed from the
   bundle. Statements are at `noExt`; body proofs are generic in
   `(S, ExtHides S)` so the gap is exactly one lemma, but the
   headline claim is weaker than the lane's standard form. This is
   the single biggest claim-strength caveat of this run.
3. **Absolute paths baked in.** `lakefile.toml` requires the verifier
   by absolute path and `check.sh` defaults `PROOFCERT_DIR` to an
   absolute skill path (env-overridable). The committed project only
   rebuilds where that checkout exists; regeneration instructions
   are the extraction command above plus `init-cert-project.sh`.
4. **Locals across calls are manual.** After `csp_call`, the `Loc`
   hypothesis must be transported across the call's
   `UnchangedOn (protK K)` by hand (`WP.loc_modifies` with an
   explicit footprint and a proof that the declared locals are
   protected). No tactic does this; the karatsuba example avoids it
   via a `Modifies` postcondition, which our spec does not carry.
5. **Small elaboration traps**: doc comment before `namespace`
   rejected; `Nat.cast_sub` unknown in this Lean; `cond` from
   `csp_seqand` needs `simp only [hb]` (`rw` fails on motive);
   structure projections `{members, seats}.members` do not reduce
   for `omega` without `change`.
6. Signed-overflow wrap in Csem is **not** exercised here: the only
   arithmetic is unsigned (`members + 1u` under a guard that makes
   wrap unreachable, `seats - members` under `members < seats`) and
   one widening cast. The caveat would matter for a signed target.

## Trusted base

Lean kernel + standard axioms; CompCert `Csem` semantics as ported
(`CompCert.*`, stop modules in provenance); the C front end /
extractor (`csyntax2sexp-rs` + gcc preprocessing) — mitigated by
committed extraction + re-extraction gate, not eliminated;
`CsemTCB*` vocabulary modules listed in `Provenance.lean`;
`SeatLimitCert.Spec` + `SeatLimitCert.Statements` (read them: they
are the claim); `LocalStore.noExt` as the external specification
(no libc specs are trusted, because none are used — and none could
be, per friction 2). SafeC equivalence: not applicable (no SafeC
rewrites; the C file proved about is the C file committed).

## What is not claimed

- Partial correctness only: termination is not proved (the functions
  obviously terminate; Csem statements do not say so).
- Nothing about compiled binaries, the C compiler, or hardware:
  the claim is about Csem executions of the extracted program.
- No any-client claim, and no claim at `libcMay`: a client that
  calls these functions through a different external-spec setup is
  outside the statement. (The generic body proofs would cover it
  given `ExtHides libcMay`.)
- Signed overflow wraps in Csem; a future signed-arithmetic target
  would inherit that gap between Csem and C UB.
- Unbounded memory: Csem memories do not model allocation failure;
  this program allocates nothing beyond locals.
- Concurrency: none in scope; Csem here is sequential.
- Spec correctness: `SeatPre`/`ReservePost`/`SeatsLeftPost` are
  hand-written and were read against the same intent as Keal/breeze;
  nothing checks them against anything else.
