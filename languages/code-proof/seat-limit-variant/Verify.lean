/-
Breeze negative-control run: the `members <= seats` variant of
`reserve_seat`, with `seats_left` unchanged, from the seat-limit Rust from the seat-limit Rust
crate (see INPUT.md), sequential semantics (`wp`).

`Option<u32>` is encoded as a single integer return: `-1` for `None`,
`n` for `Some n`. On the lawful domain `Some n` always has `n ≥ 1`, so
the encoding is injective where it is used; see LEDGER.md.
-/
import LHL.Notation
import LHL.WfCheck
import LHL.WP.WPHelpers
import LHL.WP.WPSoundAndComplete
import LHL.Interp.Entry

namespace Breeze.SeatLimitVariant

open LHL LHL.WP LHL.Interp

/-! ## Encoding

Inputs are the globals `members` and `seats`, restricted to the `u32`
range by `spec.pre`. The `ASSERT`s model Rust's overflow panic: with
overflow checks on, `members + 1` at `u32::MAX` and `seats - members`
below zero panic; the guards are claimed to make both unreachable, and
the proof must discharge the assertions. With overflow checks off the
same operations would wrap instead, but on the guarded paths the
assertions hold, so no wrapping value is ever produced either way.
The harness `main` calls both functions and stores the encoded
`reserve_seat` result in `r` and `seats_left` in `left`. -/

def reserve_seat : Proc where
  params := ["members", "seats"]
  locals := []
  body :=
    IF (V "members" <=? V "seats")
      (ASSERT (V "members" + 1 <=? 4294967295) ;;
        RETURN (V "members" + 1))
      (RETURN (0 - 1))

def seats_left : Proc where
  params := ["members", "seats"]
  locals := []
  body :=
    IF (V "members" <? V "seats")
      (ASSERT (0 <=? V "seats" - V "members") ;;
        RETURN (V "seats" - V "members"))
      (RETURN 0)

def main : Proc where
  params := []
  locals := ["t"]
  body :=
    "t" ::= CALL "reserve_seat" [G "members", G "seats"] ;;
    G "r" ::= V "t" ;;
    "t" ::= CALL "seats_left" [G "members", G "seats"] ;;
    G "left" ::= V "t"

def prog : Program where
  ints := ["members", "seats", "r", "left"]
  arrays := []
  procs := [("main", main), ("reserve_seat", reserve_seat),
    ("seats_left", seats_left)]
  main := "main"

example : checkProgram prog = true := by decide

/-! ## Specification

The four properties from the module doc comment. `pre` is the `u32`
type of both inputs. In `post`, `r = -1` reads as `None` and any other
`r` as `Some r`: `Some` values lie in `[1, u32::MAX]`, equal
`members + 1` and do not exceed `seats`; `None` happens only when
`seats ≤ members`; `left` is the truncated difference. Fault-freedom
(no overflow panic) is part of `Holds` itself. -/

def spec : Spec where
  pre := fun σ =>
    0 ≤ σ.gv "members" ∧ σ.gv "members" ≤ 4294967295 ∧
    0 ≤ σ.gv "seats" ∧ σ.gv "seats" ≤ 4294967295
  post := fun σ e =>
    (e.state.gv "r" = -1 ∨
      (1 ≤ e.state.gv "r" ∧ e.state.gv "r" ≤ 4294967295)) ∧
    (e.state.gv "r" ≠ -1 →
      e.state.gv "r" = σ.gv "members" + 1 ∧
      e.state.gv "r" ≤ σ.gv "seats") ∧
    (e.state.gv "r" = -1 → σ.gv "seats" ≤ σ.gv "members") ∧
    e.state.gv "left" = max (σ.gv "seats" - σ.gv "members") 0

/-! ## Checks against the tests

The reference interpreter reproduces the source's answers (both
functions at once, `Option` in the `-1`/`n` encoding), and `post`
accepts the expected outputs while rejecting plausible wrong ones. -/

def input (members seats : Int) : State :=
  mkEntry prog (vals [("members", members), ("seats", seats)]) (arrs [])

/-- `(r, left)` after running `main`, or `none` on a fault. -/
def result (members seats : Int) : Option (Int × Int) :=
  match runMain prog 100 (input members seats) [] with
  | .done (.ok e, _) => some (e.state.gv "r", e.state.gv "left")
  | _ => none

example : result 0 1 = some (1, 1) := by decide
example : result 2 5 = some (3, 3) := by decide
example : result 1 1 = some (2, 0) := by decide
example : result 5 5 = some (6, 0) := by decide
example : result 6 5 = some (-1, 0) := by decide
example : result 4294967295 4294967295 = none := by decide
example : result 4294967294 4294967295 = some (4294967295, 1) := by decide
example : result 0 5 = some (1, 5) := by decide
example : result 9 5 = some (-1, 0) := by decide

example : spec.post (input 1 1)
    (.ok (((input 1 1).updGVar "r" (-1)).updGVar "left" 0)) := by
  simp only [spec]; decide
example : ¬ spec.post (input 1 1)
    (.ok (((input 1 1).updGVar "r" 2).updGVar "left" 0)) := by
  simp only [spec]; decide
example : spec.post (input 0 5)
    (.ok (((input 0 5).updGVar "r" 1).updGVar "left" 5)) := by
  simp only [spec]; decide
example : ¬ spec.post (input 0 5)
    (.ok (((input 0 5).updGVar "r" 1).updGVar "left" 4)) := by
  simp only [spec]; decide
example : ¬ spec.post (input 0 5)
    (.ok (((input 0 5).updGVar "r" (-1)).updGVar "left" 5)) := by
  simp only [spec]; decide

/-! ## Refutation

Witness `members = seats = 1`: the variant admits into a full plan,
`r = 2 = seats + 1`, which `post` rejects (`r ≤ seats` fails). -/

theorem seat_limit_variant_not_ok : ¬ Holds spec prog :=
  not_holds_of_runMain (n := 100) (hs := [])
    (gv := vals [("members", 1), ("seats", 1)]) (contents := arrs [])
    (bad := fun e => decide (e.state.gv "r" = 2)) rfl
    (by simp only [spec]; decide)
    (by
      intro e h
      simp only [spec]
      simp only [decide_eq_true_eq] at h
      intro hpost
      obtain ⟨-, hsome, -, -⟩ := hpost
      have hle := (hsome (by omega)).2
      have hseats : (mkEntry prog
          (vals [("members", 1), ("seats", 1)]) (arrs [])).gv "seats" = 1 := rfl
      omega)
    (by decide)

end Breeze.SeatLimitVariant
