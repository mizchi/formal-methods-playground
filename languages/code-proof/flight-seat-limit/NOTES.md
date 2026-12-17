# NOTES

## Brief

Flight-lane plumbing probe (Phase 3 option B of the code-proof trial):
`languages/code-proof/flight-seat-limit/seat-limit.ts` (sha256
9a539fecfd4ac7b9367de125837282477c3d57e9c2fa0dbc744fa538c90566b2), a
TypeScript port of the seat-limit core used in Phases 0-2 (Keal/breeze/cert).
Entry points: `reserveSeat(members, seats)`, `seatsLeft(members, seats)`,
top-level, number-only, inside the TypeScript first slice. No state, no
callees, no environment entries.

Domain (Pre): safe integers, `0 <= members <= 9007199254740990`,
`0 <= seats <= 9007199254740991`. Divergence from the u32 originals: no wrap
or panic; beyond the safe range the model outcome is RANGE and real
JavaScript rounds, so the bound is part of Pre, and negative inputs are
excluded by Pre rather than by the type.

Reference pin: tsc 7.0.2 + Node 24.21.0, exactly
`semantics/Languages/TypeScript/oracle.toml` (see oracle/oracle.overlay.toml).
Host node v24.22.1 is not the oracle; the pinned binary was placed under
~/.cache/code-proof-flight-deps and sha256-checked. There is no production
build; this is a probe target authored for the trial, so the pin is the
semantics' own.

Language status at preflight: TypeScript ready. Preflight STOP: memguard's
systemd user scope is unavailable on this VM; heavy commands run under a
systemd system scope with MemoryMax=4G instead (deviation, recorded in
REPORT). Pin tools: Lean 4.35 ships `lake comparator` and bwrap exists, so
no Go/landrun build is expected once preflight runs inside the project
(its first run probed the worktree's Lean 4.31 and warned accordingly).

## Owner rulings

- 2026-12-17, D1: mizchi approved Phase 3 option B ("B（seat-limit TS）で
  flight 配管確認から実行して") with the Phase 0-2 property set carried
  over. Applied as the approved statements in Props/SeatLimit.lean and
  pinned/Pinned/Challenge.lean. Any weakening would be a new STOP.

## Properties

- reserveSeat_correct: pinned. For Pre inputs and sufficient fuel,
  Ts.run of the translation returns .ok (.num (reserveModel m s)) — which
  is also the safety companion (no stuck/range/exn/outOfFuel) — and the
  model value is -1 exactly when seats <= members, else members+1 <= seats.
  Witness: (1, 2) admitted, (2, 2) refused (kernel-checked).
- seatsLeft_correct: pinned. Same shape; model is truncated subtraction.
  Witness: (1, 2) -> 1, (3, 2) -> 0.
- reserveSeat_eq_model / seatsLeft_eq_model: function = model obligations.

## TODO

- Phase 3 option A (monet quantiles kernel) is a separate decision.

## Findings

- Translation needed no semantics extension; both functions are inside the
  first slice. Generated modules are 24 lines each.
- The JavaScript/TypeScript slice ships no symbolic-execution lemma set
  (no Proofs/ directory, unlike Python's Py.Sym); the eq-model proofs
  unfold the interpreter and the ExceptT/StateM monad with simp directly.
- lake update fetched Mathlib/FloatLib (7.4G .lake, 6m02s) even though
  the proved closure imports neither: the semantics package requires them.
- Comparator: bwrap cannot mount proc on this VM; lake comparator ran
  with --inadvisably-no-sandbox (own code) and accepted the solution.
- Difftest: langdriver TypeScript, 14 cases, verdict agree vs pinned
  Node 24.21.0. Building the whole Harness library pulls every language
  (and Mathlib); `lake build Harness.TypeScript` is the module needed.
- Negative control: <= variant refuted in Lean (variant_not_correct)
  and replayed natively (reserveSeat(1,1) = 2, spec -1). Variant-only.
