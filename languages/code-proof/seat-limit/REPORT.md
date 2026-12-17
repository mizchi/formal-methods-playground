# reserve_seat / seats_left — breeze lane: no bug found in the encoding

For every `u32` pair `(members, seats)`, the encoding of
`reserve_seat`/`seats_left` does not fault (no overflow/underflow),
admits only into a free seat (`Some n` ⇒ `n = members + 1 ≤ seats`),
refuses only when full (`None` ⇒ `seats ≤ members`), and
`seats_left` is the truncated difference.

The Lean proof concerns the hand-written while-language encoding in
`Verify.lean`, not the Rust source itself. Transfer to the source goes
through `LEDGER.md` (every entry exact on the `u32` domain) plus the
native difftest below; that transfer rests on argument, not on a Lean
theorem. This is the same four properties the Keal probe proved about
the Charon/Aeneas-extracted model; the difference is the trust
boundary, not the statement.

## What was checked

- **Property**: the four doc-comment properties (INPUT.md), with
  `Option<u32>` encoded as `-1` for `None`, `n` for `Some n`.
- **Inputs**: all `(members, seats)` with both in `[0, u32::MAX]`,
  called once each by the harness `main`.
- **Not checked**: termination (branch-only bodies; `Holds` is partial
  correctness); anything outside the `u32` domain; callers, locking,
  the write-skew protocol. Checks-off wrapping is not modelled; it is
  argued unreachable because the guards keep both arithmetic
  operations in range, and the proof discharges the encoding's
  `ASSERT`s (the checks-on panic model) for every input.
- **Native-run check** (`difftest/run.sh`, rustc 1.100.1, driver over
  the unchanged copied `lib.rs`, 56 inputs: boundary grid
  `{0,1,2,5,u32::MAX-1,u32::MAX}²` + 20 seeded random pairs):
  overflow checks on (`-C debug-assertions=on -C overflow-checks=on`):
  56 agreed, 0 disagreed, 0 failed to run; overflow checks off:
  56 agreed, 0 disagreed, 0 failed to run. Observable fault class:
  panics. The encoding side also satisfied `spec.post` on all 56.
- **Approximations**: none claimed beyond the ledger's exact rows;
  the one argument (rather than model) is checks-off wrap
  unreachability, supported by the checks-off difftest pass.

## Evidence

`Verify.lean`, theorem `seat_limit_ok : Holds spec prog`, proved by
weakest precondition with one contract per function;
`breeze_check.py`: `PASS seat_limit_ok (wp proof)`; axioms:
`propext`, `Classical.choice`, `Quot.sound`. Specification frozen
before the proof attempt (hash in `LEDGER.md`). Lean compiles used:
9 of the 25 budget (including difftest, checker, and an axioms probe).

## Trust

| what | basis |
|---|---|
| the encoding | agent-written; correspondence and informal-spec mapping in `LEDGER.md`, difftest agreement above |
| the source copy | `lib.rs` sha256 `1c17202a…1006`, from `languages/keal/seat-limit/src/lib.rs` at `0b291db` (keal-trial) |
| the checker | `breeze_check.py` at code-proof `cfc4616`, Lean v4.35.0 |
