/-
Breeze run: the write-skew seat-limit protocol, racy form
(`invite_racy.c`, see INPUT.md), concurrent semantics (`sc`).

Two invites each read the member count into a private snapshot,
check it against the 1-seat limit, and insert. Nothing serialises
read-check-insert, so both can pass the check on the same stale
snapshot: the in-process form of the TLA+ model's `"SI"`
configuration in `languages/tla/SeatLimitWriteSkew.tla`.
-/
import LHLConc.Notation
import LHLConc.WfCheck
import LHLConc.Refute

namespace Breeze.WriteSkewRacy

open LHL LHL.Conc

/-! ## Encoding

The shared member count is the global `x`; each invite's snapshot
`snap` is a local (a `par` branch runs on its own copy of the
locals). The read, the test on the snapshot, and the insert
(`x := x + 1`, one step: the commit always lands) are three
separate steps other threads can interleave between. `sched_yield`
has no step. The harness stores the result of `two_invites` in
the local `r` of `main`, which the postcondition reads. -/

/-- `int snap = members; if (snap < 1) members += 1;` -/
def invite : CCmd :=
  CMD ("snap" ::= G "x") ;;; CWHEN (V "snap" <? 1) (CMD (G "x" ::= G "x" + 1))

/-- `members = 0; invite ∥ invite; r = members;` -/
def main : CCmd := CMD (G "x" ::= 0) ;;; (invite ∥ invite) ;;; CMD ("r" ::= G "x")

def prog : CProgram :=
  { ints := ["x"], arrays := [], procs := [], locals := ["snap", "r"], main }

example : WfCProgram prog := by decide

/-! ## Specification

`two_invites` resets the count itself, so nothing is assumed at
entry; "never more than the seat limit (1)": `r ≤ 1`, the
usecase's `SeatsWithinLimit` at `SeatLimit = 1` observed at the
join. -/

def spec : CSpec := { pre := fun _ => True, post := fun _ σ => σ.lv "r" ≤ 1 }

/-! ## Checks

`post` accepts the expected final counts and rejects the
over-admitted one. -/

example : spec.post (mkCEntry prog (fun _ => 0) (fun _ => []))
    ((mkCEntry prog (fun _ => 0) (fun _ => [])).updLocal "r" 1) := by
  unfold spec; decide

example : ¬ spec.post (mkCEntry prog (fun _ => 0) (fun _ => []))
    ((mkCEntry prog (fun _ => 0) (fun _ => [])).updLocal "r" 2) := by
  unfold spec; decide

/-! ## Refutation

Both invites read the snapshot `snap = 0` before either inserts, so
both pass the check `snap < 1` and both insert; `two_invites`
returns `2` on a 1-seat plan. This is the TLA+ model's `"SI"` trace
(both read `count = 0`, both insert, both commit) as an explicit
`Reach` derivation. Each `(v := …)` names the value a step
computes, so the final state is concrete and the postcondition's
failure is decided. -/

theorem two_invites_not_ok : ¬ CHolds spec prog :=
  not_cholds_of_post_mkCEntry (gv := fun _ => 0) (contents := fun _ => []) rfl trivial (by
    -- main: x := 0
    refine Reach.step .seq ?_
    refine Reach.step (.seqStep (.gassign_ok (v := 0) rfl)) ?_
    refine Reach.step .seqDone ?_
    -- main: fork
    refine Reach.step .seq ?_
    refine Reach.step (.seqStep .par) ?_
    -- left: snap := x   reads x = 0
    refine Reach.step (.seqStep (.parLeft .seq)) ?_
    refine Reach.step (.seqStep (.parLeft (.seqStep (.lassign_ok (v := 0) rfl)))) ?_
    refine Reach.step (.seqStep (.parLeft .seqDone)) ?_
    -- right: snap := x   reads x = 0 still (the stale snapshot)
    refine Reach.step (.seqStep (.parRight .seq)) ?_
    refine Reach.step (.seqStep (.parRight (.seqStep (.lassign_ok (v := 0) rfl)))) ?_
    refine Reach.step (.seqStep (.parRight .seqDone)) ?_
    -- left: if (snap < 1) taken; insert: x := x + 1   writes x = 1
    refine Reach.step (.seqStep (.parLeft (.ite_true rfl))) ?_
    refine Reach.step (.seqStep (.parLeft (.gassign_ok (v := 1) rfl))) ?_
    -- right: if (snap < 1) taken on the stale snapshot; insert writes x = 2
    refine Reach.step (.seqStep (.parRight (.ite_true rfl))) ?_
    refine Reach.step (.seqStep (.parRight (.gassign_ok (v := 2) rfl))) ?_
    -- main: join
    refine Reach.step (.seqStep (.parDone rfl rfl)) ?_
    refine Reach.step .seqDone ?_
    -- main: r := x   reads x = 2; every thread has ended
    refine Reach.step (.lassign_ok (v := 2) rfl) ?_
    exact .done rfl)
    (by unfold spec; decide)

end Breeze.WriteSkewRacy
