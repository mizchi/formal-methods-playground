# seat-limit variant (lib.rs, `members <= seats`): ledger

Lane: breeze, semantics: sequential (`wp`). Domain for every row:
`members`, `seats` ∈ [0, 2^32−1] (the `u32` type, `spec.pre`), both
functions called once each by the harness with the same inputs.

## Approximations

| source | encoding | class |
|---|---|---|
| `members: u32`, `seats: u32` | globals `members`, `seats`, unbounded `Int`, range fixed by `pre` | exact |
| `members <= seats` (variant guard in `reserve_seat`); `members < seats` in `seats_left` | `V "members" <=? V "seats"`, resp. `<?`, on the same values | exact |
| `Some(members + 1)` | `RETURN (members + 1)` after `ASSERT (members + 1 ≤ u32::MAX)` | exact (see overflow row) |
| `None` | `RETURN (-1)`; `Some n` has `n = members + 1 ≥ 1` on the domain, so `-1` is unambiguous and `0` never occurs | exact |
| `seats - members` | `RETURN (seats - members)` after `ASSERT (0 ≤ seats - members)` | exact (see overflow row) |
| `0` (full/overfull branch) | `RETURN 0` | exact |
| overflow of `members + 1` / underflow of `seats - members` | Rust panics with overflow checks on (debug default), wraps with them off (release default). The encoding faults via `ASSERT`, i.e. it models the checks-on build. In the variant the `reserve_seat` guard no longer excludes `members = seats = u32::MAX`, so the assertion fault is reachable there and matches the checks-on panic; with checks off the variant would wrap to `Some(0)` at that input instead, which the encoding does not model. The refutation witness (`members = seats = 1`) is away from the boundary and behaves identically in both build modes | exact for checks-on; divergent at the single checks-off wrap input `members = seats = u32::MAX`, which the witness does not use |
| no entry point | harness `main`: `r = reserve_seat(members, seats)`, `left = seats_left(members, seats)`, in that order; neither function has effects, so call order is unobservable | exact |
| panics in general | the only panic sources in the source are the two arithmetic operations above; both are the `ASSERT` faults | exact |
| termination | not encoded as a claim; both bodies are branch-only, `Holds` is partial correctness | not checked |

One divergent corner: checks-off wrapping at
`members = seats = u32::MAX` (variant returns `Some(0)`; encoding
faults). The witness and the difftest's checks-on pass do not depend
on it; the checks-off difftest is expected to disagree exactly there,
and REPORT.md records the counts.

## Spec

| conjunct | source |
|---|---|
| `pre`: both inputs in `[0, u32::MAX]` | the `u32` parameter types |
| fault-freedom (part of `Holds`) | doc property 1: never panics, no overflow at `u32::MAX` |
| `r = -1 ∨ 1 ≤ r ≤ u32::MAX` | `Option<u32>` with `Some n`, `n = members + 1 ≥ 1` |
| `r ≠ -1 → r = members + 1 ∧ r ≤ seats` | doc property 2 |
| `r = -1 → seats ≤ members` | doc property 3 |
| `left = max (seats - members) 0` | doc property 4: truncated difference |
| checks: the 11 source tests, combined pairwise | the `#[test]`s in `lib.rs` |

Interpretation choices: none beyond the `-1`/`n` encoding of `Option`
(recorded above). The spec does not fix behaviour outside the `u32`
domain, which the source type excludes.

## Frozen

Frozen before the refutation attempt, after the native difftest
(checks-on 56/56 agreed; checks-off 55/56, disagreeing only at
`members = seats = u32::MAX` as the ledger predicts):

frozen: 1ae5f35c17c454ce611728b65c1e047c468ada87295770f7b0d46220abc9fd39
