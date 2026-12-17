/-
Breeze run: `reserve_seat` and `seats_left` from the seat-limit Rust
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

namespace Breeze.SeatLimit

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
    IF (V "members" <? V "seats")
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
example : result 1 1 = some (-1, 0) := by decide
example : result 5 5 = some (-1, 0) := by decide
example : result 6 5 = some (-1, 0) := by decide
example : result 4294967295 4294967295 = some (-1, 0) := by decide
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

/-! ## Proof: contracts first, then a lemma for each body -/

/-- `reserve_seat` on `u32` inputs: `-1` (`None`) only when full,
otherwise `members + 1 ≤ seats`; globals unchanged. The `ASSERT`
discharge inside the body is the no-overflow claim. -/
def reserveSpec : Contract :=
  .returning
    (fun i => 0 ≤ i.2.headD 0 ∧ i.2.headD 0 ≤ 4294967295 ∧
      0 ≤ i.2.tail.headD 0 ∧ i.2.tail.headD 0 ≤ 4294967295)
    fun i v γ' => γ' = i.1 ∧
      ((v = -1 ∧ i.2.tail.headD 0 ≤ i.2.headD 0) ∨
        (i.2.headD 0 < i.2.tail.headD 0 ∧ v = i.2.headD 0 + 1 ∧
          v ≤ i.2.tail.headD 0))

/-- `seats_left` on `u32` inputs is the truncated difference. -/
def seatsLeftSpec : Contract :=
  .returning
    (fun i => 0 ≤ i.2.headD 0 ∧ i.2.headD 0 ≤ 4294967295 ∧
      0 ≤ i.2.tail.headD 0 ∧ i.2.tail.headD 0 ≤ 4294967295)
    fun i v γ' => γ' = i.1 ∧
      v = max (i.2.tail.headD 0 - i.2.headD 0) 0

def specs : List (PName × Contract) :=
  [("reserve_seat", reserveSpec), ("seats_left", seatsLeftSpec)]

theorem body_reserve_seat :
    ProcWp (specContracts prog.table specs) reserveSpec prog.table
      "reserve_seat" := by
  refine ⟨reserve_seat, rfl, fun ⟨γ, vs⟩ hlen hpre => ?_⟩
  match vs, hlen with
  | [m, s], _ =>
    obtain ⟨hm0, hm1, hs0, hs1⟩ := hpre
    have hm1' : m ≤ 4294967295 := hm1
    have hs1' : s ≤ 4294967295 := hs1
    simp only [reserve_seat, reserveSpec]
    wp_if h
    · have hle : m + 1 ≤ 4294967295 := by omega
      wp_steps [hle]; wp_arith
    · wp_steps; wp_arith

theorem body_seats_left :
    ProcWp (specContracts prog.table specs) seatsLeftSpec prog.table
      "seats_left" := by
  refine ⟨seats_left, rfl, fun ⟨γ, vs⟩ hlen hpre => ?_⟩
  match vs, hlen with
  | [m, s], _ =>
    obtain ⟨hm0, hm1, hs0, hs1⟩ := hpre
    simp only [seats_left, seatsLeftSpec]
    wp_if h
    · have hle : 0 ≤ s - m := by omega
      wp_steps [hle]; wp_arith
    · wp_steps; wp_arith

theorem bodies (p : PName) (s : Contract) (hs : specOf specs p = some s) :
    ProcWp (specContracts prog.table specs) s prog.table p := by
  simp only [specs, specOf] at hs
  split at hs
  · cases hs; subst_vars; exact body_reserve_seat
  split at hs
  · cases hs; subst_vars; exact body_seats_left
  · cases hs

/-! ## The theorem -/

theorem seat_limit_ok : Holds spec prog := by
  refine holds_of_specs (specs := specs) bodies ⟨_, rfl, fun σ₀ _ hpre => ?_⟩
  simp only [spec] at hpre
  simp only [main]
  wp_call
  case pre => wp_eval; exact hpre
  case post =>
    intro v γ' ⟨hγ, hv⟩
    subst hγ
    wp_steps
    wp_call
    case pre => wp_eval; exact hpre
    case post =>
      intro w γ'' ⟨hγ', hw⟩
      subst hγ'
      wp_steps
      simp only [spec]
      wp_eval at hv hw ⊢
      simp only [State.gv] at hpre
      obtain ⟨hm0, hm1, hs0, hs1⟩ := hpre
      constructor
      · rcases hv with ⟨rfl, -⟩ | ⟨-, rfl, hle⟩ <;> omega
      constructor
      · intro hr
        rcases hv with ⟨rfl, -⟩ | ⟨-, rfl, hle⟩
        · exact absurd rfl hr
        · exact ⟨rfl, hle⟩
      constructor
      · intro hr
        rcases hv with ⟨-, hle⟩ | ⟨-, rfl, -⟩
        · exact hle
        · omega
      · exact hw

end Breeze.SeatLimit
