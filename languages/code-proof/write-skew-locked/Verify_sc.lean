/-
Breeze run: the write-skew seat-limit protocol, locked form
(`invite_locked.c`, see INPUT.md), concurrent semantics (`sc`).

Each invite holds the mutex across the read, the check, and the
insert, reading the count fresh under the lock: the in-process
form of the TLA+ model's `"SI_LOCK"` configuration (READ COMMITTED
+ `FOR UPDATE`) in `languages/tla/SeatLimitWriteSkew.tla`. The racy
form is refuted in the sibling run `write-skew-racy`.
-/
import LHLConc.Notation
import LHLConc.WfCheck
import LHLConc.Refute
import LHLConc.RG

namespace Breeze.WriteSkewLocked

open LHL LHL.Conc

/-! ## Encoding

The shared member count is the global `x`, the mutex `m` a global
flag (`LOCK "m"` waits for `m = 0` and sets it to `1` in one step,
`UNLOCK "m"` resets it). There is no snapshot local: the test reads
`x` itself inside the critical section. The harness stores the
result of `two_invites` in the local `r` of `main`, which the
postcondition reads. -/

/-- `lock(m); if (members < 1) members += 1; unlock(m);` -/
def invite : CCmd :=
  LOCK "m" ;;; CMD (WHEN (G "x" <? 1) (G "x" ::= G "x" + 1)) ;;; UNLOCK "m"

/-- `members = 0; invite ∥ invite; r = members;` -/
def main : CCmd := CMD (G "x" ::= 0) ;;; (invite ∥ invite) ;;; CMD ("r" ::= G "x")

def prog : CProgram := { ints := ["x", "m"], arrays := [], procs := [], locals := ["r"], main }

example : WfCProgram prog := by decide

/-! ## Specification

The mutex begins unlocked (`PTHREAD_MUTEX_INITIALIZER`: `m = 0`);
`two_invites` resets the count itself. "Never more than the seat
limit (1)": `r ≤ 1`, the usecase's `SeatsWithinLimit` at
`SeatLimit = 1` observed at the join. -/

def spec : CSpec := { pre := fun σ => σ.gv "m" = 0, post := fun _ σ => σ.lv "r" ≤ 1 }

/-! ## Checks

`post` accepts the expected final count and rejects the
over-admitted one. -/

example : spec.post (mkCEntry prog (fun _ => 0) (fun _ => []))
    ((mkCEntry prog (fun _ => 0) (fun _ => [])).updLocal "r" 1) := by
  unfold spec; decide

example : ¬ spec.post (mkCEntry prog (fun _ => 0) (fun _ => []))
    ((mkCEntry prog (fun _ => 0) (fun _ => [])).updLocal "r" 2) := by
  unfold spec; decide

/-! ## Proof

Rely-guarantee with a ghost: which invite holds `m`, if any.
Thread `b` relies on the other's guarantee `Gc (!b)`: it never
makes or unmakes `b` the holder, writes `x` only while holding
`m`, and keeps the invariant `I`, `x ≤ 1`. Inside its critical
section thread `b` tests `x < 1`, which stays true until it
inserts, since nobody else writes `x`. -/

open LHL.Conc.RG

/-- The invite holding `m`, if any. -/
abbrev Gh := Option Bool

/-- `x` never exceeds the seat limit; `m` is set exactly when
someone holds it. -/
def I (g : Gh) (γ : GlobalState) : Prop :=
  γ.gv "x" ≤ 1 ∧ (γ.gv "m" = 0 ∧ g = none ∨ γ.gv "m" = 1 ∧ g ≠ none)

/-- What thread `b` may do to the ghost and the shared state. -/
def Gc (b : Bool) : Act Gh := fun g γ g' γ' =>
  (g' = some (!b) ↔ g = some (!b)) ∧ (g ≠ some b → γ'.gv "x" = γ.gv "x") ∧
    (I g γ → I g' γ')

/-- Thread `b` holds `m` iff `held`, and `I` holds. -/
def At (b : Bool) (held : Prop) : GAssn Gh := fun g σ => (g = some b ↔ held) ∧ I g σ.glob

/-- Inside the lock, past the test: a seat is free. -/
def Free (b : Bool) : GAssn Gh := fun g σ => At b True g σ ∧ σ.gv "x" < 1

/-- The other thread's step, from thread `b`'s side. -/
theorem rely {b : Bool} {g g' : Gh} {γ γ' : GlobalState} (h : Gc (!b) g γ g' γ') :
    (g' = some b ↔ g = some b) ∧ (g = some b → γ'.gv "x" = γ.gv "x") ∧
      (I g γ → I g' γ') := by
  obtain ⟨hh, hx, hI⟩ := h
  simp only [Bool.not_not] at hh
  exact ⟨hh, fun e => hx (by cases b <;> simp [e]), hI⟩

theorem stable_At {b : Bool} {held : Prop} : Stable (Gc (!b)) (At b held) :=
  fun _ _ _ _ ⟨hh, hI⟩ hr =>
    let ⟨hh', _, hI'⟩ := rely hr
    ⟨hh'.trans hh, hI' hI⟩

theorem stable_Free {b : Bool} : Stable (Gc (!b)) (Free b) :=
  fun _ _ _ _ ⟨ha, hx⟩ hr =>
    ⟨stable_At _ _ _ _ ha hr, by
      have e := (rely hr).2.1 (ha.1.2 ⟨⟩)
      rg_simp at e hx ⊢
      omega⟩

/-- `lock(m); if (members < 1) members += 1; unlock(m);`, as thread `b`. -/
theorem invite_rg (b : Bool) :
    Triple prog.table RGTable.empty (Gc (!b)) (Gc b) (At b False) invite (At b False)
      (fun _ => At b False) := by
  rg_seq [At b True, At b True]
  · -- lock(m): `m` was free, so nobody held it; now `b` does
    refine Triple.await stable_At nofun fun g σ ⟨_, hx, hm⟩ => ⟨_, rfl, fun hb => ?_⟩
    have hm0 : σ.gv "m" = 0 := by simpa [IntCmpOp.apply] using hb
    have hfree : g = none := by rcases hm with ⟨_, h⟩ | ⟨h, _⟩ <;> simp_all
    refine AtomicPost.gassign (v := 1) (g' := some b) rfl
      (.of_gu ⟨?_, fun h => ?_, fun _ => ?_⟩) ⟨by simp, ?_⟩
    all_goals rg_simp [I, hx, hfree] <;> cases b <;> simp_all
  · -- if (members < 1): the true branch knows `x < 1`
    rg_if (Free b) (At b True)
    · exact stable_At
    · intro g σ hp
      exact ⟨_, rfl, fun h => ⟨hp, by simpa [evalBExpr, evalExpr, IntCmpOp.apply] using h⟩,
        fun _ => hp⟩
    · -- members += 1: `b` holds `m`, and `x + 1 ≤ 1`
      refine Triple.gassign stable_Free fun g σ ⟨⟨hh, hx, hm⟩, hfree⟩ => ?_
      have hb : g = some b := hh.2 ⟨⟩
      refine ⟨_, rfl, g, .of_gu ⟨Iff.rfl, fun h => (h hb).elim, fun _ => ?_⟩, ⟨hh, ?_⟩⟩
      all_goals rg_simp [I, IntBinOp.apply, hb] at hm hfree ⊢ <;> omega
    · exact Triple.skip stable_At fun _ _ h => h
  · -- unlock(m): nobody holds `m`
    refine Triple.gassign stable_At fun g σ ⟨hh, hx, hm⟩ => ?_
    have hb : g = some b := hh.2 ⟨⟩
    refine ⟨_, rfl, none, .of_gu ⟨?_, fun h => (h hb).elim, fun _ => ?_⟩, ⟨?_, ?_⟩⟩
    all_goals rg_simp [I, hx, hb] <;> cases b <;> simp_all

/-- `members = 0`, both invites in parallel, each relying on the
other's guarantee, then `r = members`, which `I` keeps within the
seat limit. -/
theorem two_invites_ok : CHolds spec prog :=
  Triple.cholds (Rl := ⊥) (Gu := ⊤) Valid.empty (fun _ g σ => g = none ∧ σ.gv "m" = 0)
    (fun _ _ hm => ⟨none, rfl, hm⟩) fun _ _ _ => by
      rg_seq [fun g σ => ∀ b, At b False g σ, fun _ σ => σ.gv "x" ≤ 1]
      · -- members = 0
        refine Triple.gassign Stable.bot fun g σ ⟨hg, hm⟩ =>
          ⟨_, rfl, g, .of_gu trivial, fun b => ⟨?_, ?_⟩⟩
        all_goals rg_simp [I, hg, hm]
      · -- invite ∥ invite
        exact Triple.par_bool (T := fun _ => invite) (Rs := (Gc !·)) (Gs := Gc)
          invite_rg (fun _ => stable_At) (fun _ => Act.bot_le _) (fun _ => Act.le_refl _)
          (fun _ => Act.le_top _) Stable.bot (fun _ _ h => h)
          fun _ σ _ ⟨_, hx, _⟩ _ => hx
      · -- r = members
        refine Triple.lassign Stable.bot fun g σ hx => ⟨_, rfl, g, .updLocal, ?_⟩
        rg_simp [spec] at hx ⊢
        exact hx

end Breeze.WriteSkewLocked
