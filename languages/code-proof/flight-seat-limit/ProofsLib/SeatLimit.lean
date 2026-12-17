import Props.SeatLimit

/-! Flight proofs for the seat-limit probe: function = model for both
translated functions, model properties, and the pinned statements composing
them. The JavaScript slice ships no symbolic-execution lemma set (unlike
Python's `Py.Sym`), so the interpreter and the ExceptT/StateM monad are
unfolded directly with simp; that friction is part of the probe record. -/

namespace SeatLimitFlight

private theorem isSafe_of_pre_add {m s : Int} (h : Pre m s) :
    Js.isSafe (m + 1) = true := by
  obtain ⟨hm0, hm1, -, -⟩ := h
  unfold Js.isSafe Js.maxSafe
  simp
  omega

private theorem isSafe_of_pre_sub {m s : Int} (h : Pre m s) :
    Js.isSafe (s - m) = true := by
  obtain ⟨hm0, hm1, hs0, hs1⟩ := h
  unfold Js.isSafe Js.maxSafe
  simp
  omega

/-- `reserveSeat` computes its model, for every sufficient fuel. The `.ok`
result is also the safety companion: no stuck, range, exception, or
out-of-fuel outcome on Pre inputs. -/
theorem reserveSeat_eq_model (m s : Int) (h : Pre m s) (fuel : Nat)
    (hf : 100 ≤ fuel) :
    Js.run Translated.SeatLimit.program fuel "reserveSeat" [.num m, .num s]
      = .ok (.num (reserveModel m s)) := by
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 100 := ⟨fuel - 100, by omega⟩
  have hsig : Js.sigOk Translated.SeatLimit.f0 [.num m, .num s] = true := rfl
  unfold Js.run
  rw [Translated.SeatLimit.lookup_f0]
  simp only [hsig, ite_true]
  unfold Js.run.runUnchecked
  by_cases hlt : m < s
  · have hdec : decide (m < s) = true := decide_eq_true hlt
    have hsafe := isSafe_of_pre_add h
    simp [reserveModel, hlt, hdec, hsafe, Translated.SeatLimit.lookup_f0,
      Js.callFunc, Js.exec, Js.execList, Js.eval, Js.evalBin, Js.evalUn, Js.mkNum,
      Js.getLocal, Js.clearLocals, Js.truthy, Js.Obj.toVals, Js.Obj.toVal,
      Js.throwExn, Translated.SeatLimit.f0, List.lookup, Js.num?,
      bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, ExceptT.run, StateT.bind,
      StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
      liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
      Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
      ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
      StateT.modifyGet]
    simp [throw, MonadExceptOf.throw, throwThe, StateT.pure, ExceptT.pure,
      StateT.bind, ExceptT.bind, ExceptT.bindCont, StateT.map, Js.deref]
    rfl
  · have hdec : decide (m < s) = false := decide_eq_false hlt
    have hsafe : Js.isSafe (-1 : Int) = true := by decide +kernel
    simp [reserveModel, hlt, hdec, hsafe, Translated.SeatLimit.lookup_f0,
      Js.callFunc, Js.exec, Js.execList, Js.eval, Js.evalBin, Js.evalUn, Js.mkNum,
      Js.getLocal, Js.clearLocals, Js.truthy, Js.Obj.toVals, Js.Obj.toVal,
      Js.throwExn, Translated.SeatLimit.f0, List.lookup, Js.num?,
      bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, ExceptT.run, StateT.bind,
      StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
      liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
      Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
      ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
      StateT.modifyGet]
    simp [throw, MonadExceptOf.throw, throwThe, StateT.pure, ExceptT.pure,
      StateT.bind, ExceptT.bind, ExceptT.bindCont, StateT.map, Js.deref]
    rfl

/-- `seatsLeft` computes its model, for every sufficient fuel (safety
companion included as above). -/
theorem seatsLeft_eq_model (m s : Int) (h : Pre m s) (fuel : Nat)
    (hf : 100 ≤ fuel) :
    Js.run Translated.SeatLimit.program fuel "seatsLeft" [.num m, .num s]
      = .ok (.num (seatsLeftModel m s)) := by
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 100 := ⟨fuel - 100, by omega⟩
  have hsig : Js.sigOk Translated.SeatLimit.f1 [.num m, .num s] = true := rfl
  unfold Js.run
  rw [Translated.SeatLimit.lookup_f1]
  simp only [hsig, ite_true]
  unfold Js.run.runUnchecked
  by_cases hlt : m < s
  · have hdec : decide (m < s) = true := decide_eq_true hlt
    have hsafe := isSafe_of_pre_sub h
    simp [seatsLeftModel, hlt, hdec, hsafe, Translated.SeatLimit.lookup_f1,
      Js.callFunc, Js.exec, Js.execList, Js.eval, Js.evalBin, Js.evalUn, Js.mkNum,
      Js.getLocal, Js.clearLocals, Js.truthy, Js.Obj.toVals, Js.Obj.toVal,
      Js.throwExn, Translated.SeatLimit.f1, List.lookup, Js.num?,
      bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, ExceptT.run, StateT.bind,
      StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
      liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
      Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
      ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
      StateT.modifyGet]
    simp [throw, MonadExceptOf.throw, throwThe, StateT.pure, ExceptT.pure,
      StateT.bind, ExceptT.bind, ExceptT.bindCont, StateT.map, Js.deref]
    rfl
  · have hdec : decide (m < s) = false := decide_eq_false hlt
    simp [seatsLeftModel, hlt, hdec, Translated.SeatLimit.lookup_f1,
      Js.callFunc, Js.exec, Js.execList, Js.eval, Js.evalBin, Js.evalUn, Js.mkNum,
      Js.getLocal, Js.clearLocals, Js.truthy, Js.Obj.toVals, Js.Obj.toVal,
      Js.throwExn, Translated.SeatLimit.f1, List.lookup, Js.num?,
      bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, ExceptT.run, StateT.bind,
      StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
      liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
      Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
      ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
      StateT.modifyGet]
    simp [throw, MonadExceptOf.throw, throwThe, StateT.pure, ExceptT.pure,
      StateT.bind, ExceptT.bind, ExceptT.bindCont, StateT.map, Js.deref]
    rfl

theorem reserveModel_props (m s : Int) (h : Pre m s) :
    (reserveModel m s = -1 ↔ s ≤ m) ∧
    (m < s → reserveModel m s = m + 1 ∧ reserveModel m s ≤ s) := by
  obtain ⟨hm0, -, -, -⟩ := h
  unfold reserveModel
  by_cases hlt : m < s
  · rw [ite_eq_left hlt]
    constructor
    · constructor <;> intro h <;> omega
    · intro _; exact ⟨rfl, by omega⟩
  · rw [ite_eq_right hlt]
    constructor
    · constructor <;> intro _ <;> omega
    · intro h; omega

theorem seatsLeftModel_props (m s : Int) :
    (m < s → seatsLeftModel m s = s - m) ∧
    (s ≤ m → seatsLeftModel m s = 0) ∧
    0 ≤ seatsLeftModel m s := by
  unfold seatsLeftModel
  by_cases hlt : m < s
  · rw [ite_eq_left hlt]
    exact ⟨fun _ => rfl, fun h => by omega, by omega⟩
  · rw [ite_eq_right hlt]
    exact ⟨fun h => by omega, fun _ => rfl, by omega⟩

/-- Pinned statement (owner ruling D1): on Pre inputs the translated
`reserveSeat` returns the model value, admitted exactly when a seat is
free. -/
theorem reserveSeat_correct (m s : Int) (h : Pre m s) (fuel : Nat)
    (hf : 100 ≤ fuel) :
    Js.run Translated.SeatLimit.program fuel "reserveSeat" [.num m, .num s]
        = .ok (.num (reserveModel m s)) ∧
      (reserveModel m s = -1 ↔ s ≤ m) ∧
      (m < s → reserveModel m s = m + 1 ∧ reserveModel m s ≤ s) :=
  ⟨reserveSeat_eq_model m s h fuel hf, reserveModel_props m s h⟩

/-- Pinned statement (owner ruling D1): on Pre inputs the translated
`seatsLeft` returns truncated subtraction. -/
theorem seatsLeft_correct (m s : Int) (h : Pre m s) (fuel : Nat)
    (hf : 100 ≤ fuel) :
    Js.run Translated.SeatLimit.program fuel "seatsLeft" [.num m, .num s]
        = .ok (.num (seatsLeftModel m s)) ∧
      (m < s → seatsLeftModel m s = s - m) ∧
      (s ≤ m → seatsLeftModel m s = 0) ∧
      0 ≤ seatsLeftModel m s :=
  ⟨seatsLeft_eq_model m s h fuel hf, seatsLeftModel_props m s⟩

/-- Non-vacuity witnesses: Pre is inhabited on both branches, kernel-checked
against the translation itself. -/
theorem witness_admitted :
    Js.run Translated.SeatLimit.program 100 "reserveSeat" [.num 1, .num 2]
      = .ok (.num 2) := rfl

theorem witness_refused :
    Js.run Translated.SeatLimit.program 100 "reserveSeat" [.num 2, .num 2]
      = .ok (.num (-1)) := rfl

theorem witness_seats_left :
    Js.run Translated.SeatLimit.program 100 "seatsLeft" [.num 1, .num 2]
      = .ok (.num 1) ∧
    Js.run Translated.SeatLimit.program 100 "seatsLeft" [.num 3, .num 2]
      = .ok (.num 0) := ⟨rfl, rfl⟩

end SeatLimitFlight
