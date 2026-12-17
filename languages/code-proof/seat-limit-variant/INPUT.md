# Input (negative control — variant, not the original code)

This run checks a deliberately broken variant: `reserve_seat`'s guard
weakened from `members < seats` to `members <= seats` (the breaking
variant named in the source's own doc comment). `seats_left` is
unchanged. The specification is the original one; the expected outcome
is a refutation with a native replay on the variant. Nothing here is
evidence about the original code.

## Functions under test

`pub fn reserve_seat(members: u32, seats: u32) -> Option<u32>` and
`pub fn seats_left(members: u32, seats: u32) -> u32`, copied into `lib.rs` in this run directory with the single guard
change above (variant sha256:
`0f2d9cce4a6d44ea5fdc4671015c4b566af911b44837addb6345f0174271b21a`).

Provenance: `languages/keal/seat-limit/src/lib.rs` at commit
`0b291dbc7ccac1c4df427e830c4aaa516a90ac8b` (branch `keal-trial` of
mizchi/formal-methods-playground; the seat-limit crate is not on `main`
`467c126`, which this worktree's `code-proof-trial` branch is based on).
sha256 of the copy: `1c17202a731f1fa92b57072cc524682efcc467349fd9817ec104fdb5c1ef1006`.
Neither function calls anything; no state, no I/O, no allocation.

```rust
pub fn reserve_seat(members: u32, seats: u32) -> Option<u32> {
    if members <= seats {
        Some(members + 1)
    } else {
        None
    }
}

pub fn seats_left(members: u32, seats: u32) -> u32 {
    if members < seats {
        seats - members
    } else {
        0
    }
}
```

## Informal specification, one sentence at a time

From the module doc comment (the same four properties the Keal probe
proved about the Charon/Aeneas-extracted model), for every `u32` pair:

1. "`reserve_seat` never panics (no overflow, even at
   `members == u32::MAX`)" — and likewise `seats_left` (no underflow).
2. "`Some(n)` implies `n == members + 1` and `n <= seats` (a
   reservation is admitted only into a free seat)".
3. "`None` implies `seats <= members` (refusal only when full)".
4. "`seats_left` is exactly `seats - members`, truncated at 0."

Function docs add: the guard is strict (at `members == seats` the plan
is full); at `members == u32::MAX` the `+ 1` is unreachable; overfull
(`members > seats`, after a plan downgrade) is a lawful input and
`seats_left` returns 0 there.

## Tests (the `#[test]`s in the source)

| call | expected |
|---|---|
| `reserve_seat(0, 1)` | `Some(1)` |
| `reserve_seat(2, 5)` | `Some(3)` |
| `reserve_seat(1, 1)` | `None` |
| `reserve_seat(5, 5)` | `None` |
| `reserve_seat(6, 5)` | `None` |
| `reserve_seat(u32::MAX, u32::MAX)` | `None` |
| `reserve_seat(u32::MAX - 1, u32::MAX)` | `Some(u32::MAX)` |
| `seats_left(0, 5)` | `5` |
| `seats_left(3, 5)` | `2` |
| `seats_left(5, 5)` | `0` |
| `seats_left(9, 5)` | `0` |

## Inputs and outputs

- Inputs: `members`, `seats`, both `u32` (full range lawful, including
  `members > seats`).
- Outputs: `Option<u32>` from `reserve_seat`; `u32` from `seats_left`.

## What the source leaves unspecified

- Overflow behaviour of `members + 1` / `seats - members` in the
  abstract: Rust panics with overflow checks on (debug default) and
  wraps with them off (release default). The doc comment's claim is
  that both operations are unreachable at overflowing values because
  of the guard, so the distinction should not be observable on any
  input. The ledger records how the encoding treats this.
- Termination: both functions are branch-only; no loops.
- Anything about callers, locking, or the write-skew protocol: out of
  scope (that is the TLA+ usecase's half).
