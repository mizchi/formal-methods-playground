/-
The native-run check's encoding side for the seat-limit run: `prog`
and `spec` repeated from `../Verify.lean`, run over `cases.txt` (the
file named by `DIFFTEST_CASES`) with the compiled interpreter
(`Program.exec`). Not the checked file: `#eval` is allowed here.
-/
import LHL.Notation
import LHL.WfCheck
import LHL.Interp.Program
import LHL.Interp.Entry

namespace Breeze.SeatLimitVariant

open LHL LHL.Interp

/-! ## Encoding -/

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

/-! ## Specification -/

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

instance (σ : State) : Decidable (spec.pre σ) := by unfold spec; exact inferInstance
instance (σ : State) (e : Exit) : Decidable (spec.post σ e) := by
  unfold spec; exact inferInstance

def runCase (members seats : Int) : String :=
  let gvals : List (GVar × Int) := [("members", members), ("seats", seats)]
  let σ := (entryState prog gvals []).toState
  match prog.exec 1000 gvals [] with
  | .done (.ok e, _) =>
      let e := e.toExit
      let sp := if decide (spec.pre σ) then
          (if decide (spec.post σ e) then "pre, post hold" else "post FAILS")
        else "pre fails"
      s!"[{members} {seats}] => {e.state.gv "r"} {e.state.gv "left"} | spec: {sp}"
  | .done (.error _, _) => s!"[{members} {seats}] => FAULT | spec: no final state"
  | _ => s!"[{members} {seats}] => NOFUEL | spec: no final state"

def runAll : IO Unit := do
  let path ← IO.getEnv "DIFFTEST_CASES"
  let s ← IO.FS.readFile (path.getD "cases.txt")
  for l in (s.splitOn "\n").dropLast do
    unless l.startsWith "#" do
      match (l.splitOn " ").filterMap String.toInt? with
      | [m, s] => IO.println (runCase m s)
      | _ => IO.println s!"BAD CASE: {l}"

#eval runAll

end Breeze.SeatLimitVariant
