# reserve_seat (variant `members <= seats`) — breeze lane: bug confirmed

Negative control. The variant of `reserve_seat` with the guard
weakened to `members <= seats` admits into a full plan:
`reserve_seat(1, 1)` returns `Some(2)`, i.e. `Some(seats + 1)`,
violating the original specification. This is evidence about the
deliberately broken variant only; the original code returns `None`
there (see the seat-limit run).

## Witness

- Call: `reserve_seat(1, 1)` on the variant source in this run
  directory (`lib.rs`, sha256 `0f2d9cce…1b21a`; single guard change
  from the original at `0b291db`).
- Claimed violation: returns `Some(2)` where the spec requires `None`
  (admission only into a free seat; `2 ≤ seats = 1` fails). A second,
  boundary symptom: at `members = seats = u32::MAX` the variant
  panics with overflow checks on (and wraps to `Some(0)` with them
  off), where the original returns `None`.
- Legality: `members = seats = 1` is an ordinary lawful `u32` input;
  both functions are public.
- Replay: `breeze_replay.py <run dir>` → `REPRODUCED` (exit 0);
  `replay.rs` asserts `reserve_seat(1, 1) == None` against the variant
  and fails with `left: Some(2), right: None`. The variant's own
  copied tests `refuses_when_full` and `never_overflows` also fail,
  as expected.
- Execution boundary: own code, local rustc test harness, no network
  or shared state; approved as part of this trial.
- Remaining uncertainty: none for the witness. The checks-off wrap at
  `u32::MAX` is a documented divergent corner of the encoding
  (LEDGER.md) and is not used by the witness.

## What was checked

- **Property**: the original four doc-comment properties, unchanged.
- **Inputs**: all `(members, seats)` in `[0, u32::MAX]²`; the
  refutation needs only the witness above.
- **Not checked**: termination; the original code (separate run).
- **Native-run check** (`difftest/run.sh`, same 56 inputs as the main
  run, against the variant source): overflow checks on: 56 agreed,
  0 disagreed, 0 failed to run — the encoding faithfully tracks the
  variant, including the `u32::MAX` panic as an encoding fault.
  Overflow checks off: 55 agreed, 1 disagreed, 0 failed to run —
  exactly the predicted wrap corner (`[4294967295 4294967295]`:
  native `0 0`, encoding `FAULT`). The encoding satisfied
  `spec.post` on only 49 of 56 inputs; the 7 failures are the
  `members = seats` cases.
- **Approximations**: exact except the one divergent checks-off wrap
  input recorded in `LEDGER.md`.

## Evidence

`Verify.lean`, theorem
`seat_limit_variant_not_ok : ¬ Holds spec prog`, refuted by running
the encoding at the witness (`not_holds_of_runMain`);
`breeze_check.py`: `PASS seat_limit_variant_not_ok (wp refutation)`;
axioms: `propext`, `Quot.sound`. Specification frozen before the
refutation attempt (hash in `LEDGER.md`). Lean compiles used: 6 of
the 25 budget.

## Trust

| what | basis |
|---|---|
| the encoding | agent-written; correspondence in `LEDGER.md`, difftest agreement above |
| the variant source | one-guard change from the original copy; sha256 in INPUT.md |
| the checker | `breeze_check.py` at code-proof `cfc4616`, Lean v4.35.0 |
