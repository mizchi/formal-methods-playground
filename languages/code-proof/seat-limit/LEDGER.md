# seat-limit (lib.rs): ledger

Lane: breeze, semantics: sequential (`wp`). Domain for every row:
`members`, `seats` ∈ [0, 2^32−1] (the `u32` type, `spec.pre`), both
functions called once each by the harness with the same inputs.

## Approximations

| source | encoding | class |
|---|---|---|
| `members: u32`, `seats: u32` | globals `members`, `seats`, unbounded `Int`, range fixed by `pre` | exact |
| `members < seats` | `V "members" <? V "seats"` on the same values | exact |
| `Some(members + 1)` | `RETURN (members + 1)` after `ASSERT (members + 1 ≤ u32::MAX)` | exact (see overflow row) |
| `None` | `RETURN (-1)`; `Some n` has `n = members + 1 ≥ 1` on the domain, so `-1` is unambiguous and `0` never occurs | exact |
| `seats - members` | `RETURN (seats - members)` after `ASSERT (0 ≤ seats - members)` | exact (see overflow row) |
| `0` (full/overfull branch) | `RETURN 0` | exact |
| overflow of `members + 1` / underflow of `seats - members` | Rust panics with overflow checks on (debug default), wraps with them off (release default). The encoding faults via `ASSERT`, i.e. it models the checks-on build. On the guarded paths (`members < seats ≤ u32::MAX`, resp. `seats > members`) the asserted bounds always hold, so neither panic nor wrap is reachable in either build mode; the proof discharges the assertions for every input in the domain. Relative to a checks-off build the encoding is exact on this domain because the diverging behaviour (wrap) is unreachable, not because wrap is modelled | exact on the stated domain; the checks-off wrap path itself is not modelled (unreachable) |
| no entry point | harness `main`: `r = reserve_seat(members, seats)`, `left = seats_left(members, seats)`, in that order; neither function has effects, so call order is unobservable | exact |
| panics in general | the only panic sources in the source are the two arithmetic operations above; both are the `ASSERT` faults | exact |
| termination | not encoded as a claim; both bodies are branch-only, `Holds` is partial correctness | not checked |

No `over`, `under`, or `divergent` entries: the encoding is claimed
exact on the `u32` domain, with the single caveat that checks-off
wrapping is argued unreachable rather than modelled. That argument is
exactly what the `ASSERT` discharge in the proof checks; the native
difftest runs the checks-on build (`-C debug-assertions=on
-C overflow-checks=on`), and a checks-off difftest pass is recorded in
REPORT.md as supporting evidence.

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

Frozen before the proof attempt, after the native difftest (56/56 agreed,
overflow checks on and off):

frozen: 6ad7cf8d30875341ea74c5afb0f53d109ad7d2c84dab1631a32d9673a3a359c7
