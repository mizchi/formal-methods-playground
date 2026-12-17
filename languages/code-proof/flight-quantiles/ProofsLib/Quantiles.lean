import Props.Quantiles

set_option maxRecDepth 100000
set_option linter.unusedSimpArgs false

/-! Flight proofs for the quantiles kernel probe: function = model for the
translated index/selection functions, model properties, and the pinned
statements composing them.

The JavaScript/TypeScript slice ships no symbolic-execution lemma set
(unlike Python's `Py.Sym`), and seat-limit (Phase 3B) was straight-line,
so this probe first builds the minimal one-step lemmas it needs
(`exec_while_false/true`, block/decl/assign/ret, eval of var/const/bin/
length/index/call/mkArr, `callFunc` return) by unfolding one equation
lemma at a time. Unfolding `Js.exec` with plain `simp` instead recurses
into the while loop once per fuel successor (measured: 89 s and kernel
deep recursion on the p50 loop's base case), which is why every lemma
here rewrites with a single `eq_def`. -/

namespace QuantilesFlight

abbrev P := Translated.Quantiles.program

theorem isSafe_of_bound {z : Int} (h : -10000000 ≤ z ∧ z ≤ 10000000) :
    Js.isSafe z = true := by
  unfold Js.isSafe Js.maxSafe
  simp
  omega

/-! ## One-step interpreter lemmas -/

theorem exec_while_false {f : Nat} {c : Js.Expr} {b st : Js.Stmt}
    {s s' : Js.St} {v : Js.Val}
    (h : Js.eval P f c s = (.ok v, s')) (hv : Js.truthy v = false) :
    Js.exec P (f + 1) (.while c b st) s = (.ok (), s') := by
  rw [Js.exec.eq_def]
  simp only []
  simp [h, hv,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem exec_while_true {f : Nat} {c : Js.Expr} {b st : Js.Stmt}
    {s s1 s2 s3 s4 : Js.St} {v : Js.Val}
    (hc : Js.eval P f c s = (.ok v, s1)) (hv : Js.truthy v = true)
    (hb : Js.exec P f b s1 = (.ok (), s2))
    (hs : Js.exec P f st s2 = (.ok (), s3))
    (hr : Js.exec P f (.while c b st) s3 = (.ok (), s4)) :
    Js.exec P (f + 1) (.while c b st) s = (.ok (), s4) := by
  rw [Js.exec.eq_def]
  simp only []
  simp [hc, hv, hb, hs, hr,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem exec_block {f : Nat} {clear : List Nat} {ss : List Js.Stmt} {s : Js.St} :
    Js.exec P (f + 1) (.block clear ss) s
      = Js.execList P f ss ⟨s.locals.filter (fun p => !clear.contains p.1), s.heap⟩ := by
  rw [Js.exec.eq_def]
  simp only []
  simp [Js.clearLocals,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem execList_nil {f : Nat} {s : Js.St} :
    Js.execList P (f + 1) [] s = (.ok (), s) := by
  rw [Js.execList.eq_def]
  simp only []
  rfl

theorem execList_cons {f : Nat} {x : Js.Stmt} {ss : List Js.Stmt}
    {s s' : Js.St}
    (h : Js.exec P f x s = (.ok (), s')) :
    Js.execList P (f + 1) (x :: ss) s = Js.execList P f ss s' := by
  rw [Js.execList.eq_def]
  simp only []
  simp [h,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem exec_decl {f : Nat} {x : Nat} {e : Js.Expr} {s s' : Js.St} {v : Js.Val}
    (h : Js.eval P f e s = (.ok v, s')) :
    Js.exec P (f + 1) (.decl x e) s
      = (.ok (), ⟨(x, v) :: s'.locals.filter (·.1 != x), s'.heap⟩) := by
  rw [Js.exec.eq_def]
  simp only []
  simp [h, Js.initLocal,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem exec_assign {f : Nat} {x : Nat} {e : Js.Expr} {s s' : Js.St} {v w : Js.Val}
    (h : Js.eval P f e s = (.ok v, s'))
    (hx : s'.locals.lookup x = some w) :
    Js.exec P (f + 1) (.assign x e) s
      = (.ok (), ⟨(x, v) :: s'.locals.filter (·.1 != x), s'.heap⟩) := by
  rw [Js.exec.eq_def]
  simp only []
  simp [h, hx, Js.setLocal, Js.getLocal, Js.initLocal, Js.throwExn,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem exec_ret {f : Nat} {e : Js.Expr} {s s' : Js.St} {v : Js.Val}
    (h : Js.eval P f e s = (.ok v, s')) :
    Js.exec P (f + 1) (.ret (some e)) s = (.error (.ret v), s') := by
  rw [Js.exec.eq_def]
  simp only []
  simp [h,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet,
    throw, MonadExceptOf.throw, throwThe]

theorem exec_skip {f : Nat} {s : Js.St} :
    Js.exec P (f + 1) .skip s = (.ok (), s) := by
  rw [Js.exec.eq_def]
  simp only []
  rfl

theorem eval_const {f : Nat} {v : Js.Val} {s : Js.St} :
    Js.eval P (f + 1) (.const v) s = (.ok v, s) := by
  rw [Js.eval.eq_def]
  simp only []
  rfl

theorem eval_var {f : Nat} {x : Nat} {s : Js.St} {v : Js.Val}
    (h : s.locals.lookup x = some v) :
    Js.eval P (f + 1) (.var x) s = (.ok v, s) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [h, Js.getLocal, Js.throwExn,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem eval_add {f : Nat} {a b : Js.Expr} {s s1 s2 : Js.St} {x y : Int}
    (ha : Js.eval P f a s = (.ok (.num x), s1))
    (hb : Js.eval P f b s1 = (.ok (.num y), s2))
    (hsafe : Js.isSafe (x + y) = true) :
    Js.eval P (f + 1) (.bin .add a b) s = (.ok (.num (x + y)), s2) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [ha, hb, hsafe, Js.evalBin, Js.mkNum, Js.num?,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem eval_lt {f : Nat} {a b : Js.Expr} {s s1 s2 : Js.St} {x y : Int}
    (ha : Js.eval P f a s = (.ok (.num x), s1))
    (hb : Js.eval P f b s1 = (.ok (.num y), s2)) :
    Js.eval P (f + 1) (.bin .lt a b) s = (.ok (.bool (decide (x < y))), s2) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [ha, hb, Js.evalBin, Js.num?,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem eval_length {f : Nat} {e : Js.Expr} {s s1 : Js.St} {a : Nat} {vs : List Js.Val}
    (h : Js.eval P f e s = (.ok (.arr a), s1))
    (hheap : s1.heap[a]? = some vs) :
    Js.eval P (f + 1) (.length e) s = (.ok (.num vs.length), s1) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [h, hheap, Js.length, Js.load, Js.throwExn,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem eval_index {f : Nat} {e i : Js.Expr} {s s1 s2 : Js.St} {a : Nat}
    {vs : List Js.Val} {z : Int}
    (he : Js.eval P f e s = (.ok (.arr a), s1))
    (hi : Js.eval P f i s1 = (.ok (.num z), s2))
    (hheap : s2.heap[a]? = some vs)
    (hz : 0 ≤ z ∧ z.toNat < vs.length) :
    Js.eval P (f + 1) (.index e i) s = (.ok vs[z.toNat], s2) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [he, hi, hheap, hz, Js.index, Js.load, Js.throwExn,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem evalList_nil {f : Nat} {s : Js.St} :
    Js.evalList P (f + 1) [] s = (.ok [], s) := by
  rw [Js.evalList.eq_def]
  simp only []
  rfl

theorem evalList_cons {f : Nat} {e : Js.Expr} {es : List Js.Expr}
    {s s1 s2 : Js.St} {v : Js.Val} {vs : List Js.Val}
    (h : Js.eval P f e s = (.ok v, s1))
    (hs : Js.evalList P f es s1 = (.ok vs, s2)) :
    Js.evalList P (f + 1) (e :: es) s = (.ok (v :: vs), s2) := by
  rw [Js.evalList.eq_def]
  simp only []
  simp [h, hs,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem eval_mkArr {f : Nat} {es : List Js.Expr} {s s1 : Js.St} {vs : List Js.Val}
    (h : Js.evalList P f es s = (.ok vs, s1)) :
    Js.eval P (f + 1) (.mkArr es) s
      = (.ok (.arr s1.heap.length), ⟨s1.locals, s1.heap ++ [vs]⟩) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [h, Js.alloc, set, StateT.set, MonadStateOf.set,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem callFunc_ret {f : Nat} {name : String} {fn : Js.Func} {vs : List Js.Val}
    {s : Js.St} {v : Js.Val} {locals' : List (Nat × Js.Val)} {heap' : Js.Heap}
    (hlookup : P.lookup name = some fn)
    (hbody : Js.exec P f fn.body
        ⟨fn.params.mapIdx (fun i x => (x, vs[i]?.getD .undef)), s.heap⟩
      = (.error (.ret v), ⟨locals', heap'⟩)) :
    Js.callFunc P (f + 1) name vs s = (.ok v, ⟨s.locals, heap'⟩) := by
  rw [Js.callFunc.eq_def]
  simp only []
  simp [hlookup, hbody,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet,
    throw, MonadExceptOf.throw, throwThe]

theorem eval_call {f : Nat} {name : String} {args : List Js.Expr}
    {s s1 s2 : Js.St} {vs : List Js.Val} {v : Js.Val}
    (hargs : Js.evalList P f args s = (.ok vs, s1))
    (hcall : Js.callFunc P f name vs s1 = (.ok v, s2)) :
    Js.eval P (f + 1) (.call name args) s = (.ok v, s2) := by
  rw [Js.eval.eq_def]
  simp only []
  simp [hargs, hcall,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem run_of_callFunc {fuel : Nat} {name : String} {fn : Js.Func}
    {args : List Js.Obj} {vs : List Js.Val} {s1 : Js.St} {v : Js.Val}
    {heap' : Js.Heap} {o : Js.Obj}
    (hlookup : P.lookup name = some fn)
    (hsig : Js.sigOk fn args = true)
    (hargs : Js.Obj.toVals args ⟨[], []⟩ = (.ok vs, s1))
    (hcall : Js.callFunc P fuel name vs s1 = (.ok v, ⟨s1.locals, heap'⟩))
    (hderef : Js.deref heap' fuel v = some o) :
    Js.run P fuel name args = .ok o := by
  unfold Js.run
  rw [hlookup]
  simp only [hsig, ite_true]
  unfold Js.run.runUnchecked
  simp [hargs, hcall, hderef,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, ExceptT.run, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

/-! ## Index loops -/

abbrev p50Loop : Js.Stmt :=
  .while (.bin .lt (.bin .add (.bin .add (.var 1) (.var 1)) (.const (.num 2))) (.var 0))
    (.block [] [.assign 1 (.bin .add (.var 1) (.const (.num 1)))]) .skip

theorem p50Loop_exec : ∀ (r fuel i n : Nat) (heap : Js.Heap),
    i + r = p50Idx n → n ≤ 100000 → r + 10 ≤ fuel →
    Js.exec P fuel p50Loop ⟨[(1, .num i), (0, .num n)], heap⟩
      = (.ok (), ⟨[(1, .num (p50Idx n)), (0, .num n)], heap⟩) := by
  intro r
  induction r with
  | zero =>
    intro fuel i n heap hi hn hf
    simp only [Nat.add_zero] at hi
    subst hi
    obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 10 := ⟨fuel - 10, by omega⟩
    have hcondlt : ¬ ((p50Idx n : Int) + p50Idx n + 2 < n) := by
      unfold p50Idx; omega
    have hcond : Js.eval P (k + 9)
        (.bin .lt (.bin .add (.bin .add (.var 1) (.var 1)) (.const (.num 2))) (.var 0))
        ⟨[(1, .num (p50Idx n)), (0, .num n)], heap⟩
        = (.ok (.bool false), ⟨[(1, .num (p50Idx n)), (0, .num n)], heap⟩) := by
      have h : Js.eval P (k + 9)
          (.bin .lt (.bin .add (.bin .add (.var 1) (.var 1)) (.const (.num 2))) (.var 0))
          ⟨[(1, .num (p50Idx n)), (0, .num n)], heap⟩
          = (.ok (.bool (decide ((p50Idx n : Int) + p50Idx n + 2 < n))),
             ⟨[(1, .num (p50Idx n)), (0, .num n)], heap⟩) :=
        eval_lt (f := k + 8)
        (eval_add (eval_add (eval_var rfl) (eval_var rfl)
            (isSafe_of_bound (by unfold p50Idx; omega)))
          eval_const (isSafe_of_bound (by unfold p50Idx; omega)))
        (eval_var rfl)
      rw [decide_eq_false hcondlt] at h; exact h
    exact exec_while_false hcond rfl
  | succ r ih =>
    intro fuel i n heap hi hn hf
    obtain ⟨k, rfl⟩ : ∃ k, fuel = k + (r + 11) := ⟨fuel - (r + 11), by omega⟩
    have hcondlt : (i : Int) + i + 2 < n := by
      have : i + 1 ≤ p50Idx n := by omega
      unfold p50Idx at this; omega
    have hcond : Js.eval P (k + (r + 10))
        (.bin .lt (.bin .add (.bin .add (.var 1) (.var 1)) (.const (.num 2))) (.var 0))
        ⟨[(1, .num i), (0, .num n)], heap⟩
        = (.ok (.bool true), ⟨[(1, .num i), (0, .num n)], heap⟩) := by
      have h : Js.eval P (k + (r + 10))
          (.bin .lt (.bin .add (.bin .add (.var 1) (.var 1)) (.const (.num 2))) (.var 0))
          ⟨[(1, .num i), (0, .num n)], heap⟩
          = (.ok (.bool (decide ((i : Int) + i + 2 < n))),
             ⟨[(1, .num i), (0, .num n)], heap⟩) :=
        eval_lt (f := k + (r + 9))
        (eval_add (eval_add (eval_var rfl) (eval_var rfl)
            (isSafe_of_bound (by omega)))
          eval_const (isSafe_of_bound (by omega)))
        (eval_var rfl)
      rw [decide_eq_true hcondlt] at h; exact h
    have hbody : Js.exec P (k + (r + 10))
        (.block [] [.assign 1 (.bin .add (.var 1) (.const (.num 1)))])
        ⟨[(1, .num i), (0, .num n)], heap⟩
        = (.ok (), ⟨[(1, .num (i + 1)), (0, .num n)], heap⟩) := by
      show Js.exec P ((k + (r + 9)) + 1)
          (.block [] [.assign 1 (.bin .add (.var 1) (.const (.num 1)))])
          ⟨[(1, .num i), (0, .num n)], heap⟩ = _
      rw [exec_block]
      show Js.execList P ((k + (r + 8)) + 1)
          [.assign 1 (.bin .add (.var 1) (.const (.num 1)))]
          ⟨[(1, .num i), (0, .num n)], heap⟩ = _
      have hassign : Js.exec P (k + (r + 8))
          (.assign 1 (.bin .add (.var 1) (.const (.num 1))))
          ⟨[(1, .num i), (0, .num n)], heap⟩
          = (.ok (), ⟨[(1, .num (i + 1)), (0, .num n)], heap⟩) :=
        exec_assign
          (eval_add (eval_var rfl) eval_const (isSafe_of_bound (by omega))) rfl
      rw [execList_cons hassign]
      exact execList_nil
    have hstep : Js.exec P (k + (r + 10)) .skip
        ⟨[(1, .num (i + 1)), (0, .num n)], heap⟩
        = (.ok (), ⟨[(1, .num (i + 1)), (0, .num n)], heap⟩) := exec_skip
    have hrec := ih (k + (r + 10)) (i + 1) n heap (by omega) hn (by omega)
    exact exec_while_true hcond rfl hbody hstep hrec

abbrev p90Loop : Js.Stmt :=
  .while (.bin .lt (.var 3) (.var 1))
    (.block [] [.assign 2 (.bin .add (.var 2) (.const (.num 1))),
      .assign 3 (.bin .add (.var 3) (.const (.num 10)))]) .skip

theorem p90Loop_exec : ∀ (r fuel i n left right : Nat) (heap : Js.Heap),
    i + r = p90Idx n → left = 10 * (i + 1) → right = 9 * n →
    n ≤ 100000 → r + 10 ≤ fuel →
    Js.exec P fuel p90Loop
        ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩
      = (.ok (), ⟨[(3, .num ((10 * (p90Idx n + 1) : Nat))), (2, .num (p90Idx n)),
          (1, .num right), (0, .num n)], heap⟩) := by
  intro r
  induction r with
  | zero =>
    intro fuel i n left right heap hi hleft hright hn hf
    simp only [Nat.add_zero] at hi
    subst hi
    obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 10 := ⟨fuel - 10, by omega⟩
    have hcondlt : ¬ ((left : Int) < right) := by
      unfold p90Idx at *; omega
    have hcond : Js.eval P (k + 9) (.bin .lt (.var 3) (.var 1))
        ⟨[(3, .num left), (2, .num (p90Idx n)), (1, .num right), (0, .num n)], heap⟩
        = (.ok (.bool false),
           ⟨[(3, .num left), (2, .num (p90Idx n)), (1, .num right), (0, .num n)], heap⟩) := by
      have h : Js.eval P (k + 9) (.bin .lt (.var 3) (.var 1))
          ⟨[(3, .num left), (2, .num (p90Idx n)), (1, .num right), (0, .num n)], heap⟩
          = (.ok (.bool (decide ((left : Int) < right))),
             ⟨[(3, .num left), (2, .num (p90Idx n)), (1, .num right), (0, .num n)], heap⟩) :=
        eval_lt (eval_var rfl) (eval_var rfl)
      rw [decide_eq_false hcondlt] at h; exact h
    have h : Js.exec P (k + 10) p90Loop
        ⟨[(3, .num left), (2, .num (p90Idx n)), (1, .num right), (0, .num n)], heap⟩
        = (.ok (), ⟨[(3, .num left), (2, .num (p90Idx n)),
            (1, .num right), (0, .num n)], heap⟩) :=
      exec_while_false hcond rfl
    rw [show 10 * (p90Idx n + 1) = left from hleft.symm]
    exact h
  | succ r ih =>
    intro fuel i n left right heap hi hleft hright hn hf
    obtain ⟨k, rfl⟩ : ∃ k, fuel = k + (r + 11) := ⟨fuel - (r + 11), by omega⟩
    have hcondlt : (left : Int) < right := by
      unfold p90Idx at *; omega
    have hcond : Js.eval P (k + (r + 10)) (.bin .lt (.var 3) (.var 1))
        ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩
        = (.ok (.bool true),
           ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩) := by
      have h : Js.eval P (k + (r + 10)) (.bin .lt (.var 3) (.var 1))
          ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩
          = (.ok (.bool (decide ((left : Int) < right))),
             ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩) :=
        eval_lt (eval_var rfl) (eval_var rfl)
      rw [decide_eq_true hcondlt] at h; exact h
    have hbody : Js.exec P (k + (r + 10))
        (.block [] [.assign 2 (.bin .add (.var 2) (.const (.num 1))),
          .assign 3 (.bin .add (.var 3) (.const (.num 10)))])
        ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩
        = (.ok (), ⟨[(3, .num (left + 10)), (2, .num (i + 1)),
            (1, .num right), (0, .num n)], heap⟩) := by
      show Js.exec P ((k + (r + 9)) + 1)
          (.block [] [.assign 2 (.bin .add (.var 2) (.const (.num 1))),
            .assign 3 (.bin .add (.var 3) (.const (.num 10)))])
          ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩ = _
      rw [exec_block]
      show Js.execList P ((k + (r + 8)) + 1)
          [.assign 2 (.bin .add (.var 2) (.const (.num 1))),
           .assign 3 (.bin .add (.var 3) (.const (.num 10)))]
          ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩ = _
      have hassign2 : Js.exec P (k + (r + 8))
          (.assign 2 (.bin .add (.var 2) (.const (.num 1))))
          ⟨[(3, .num left), (2, .num i), (1, .num right), (0, .num n)], heap⟩
          = (.ok (), ⟨[(2, .num (i + 1)), (3, .num left),
              (1, .num right), (0, .num n)], heap⟩) :=
        exec_assign
          (eval_add (eval_var rfl) eval_const (isSafe_of_bound (by omega))) rfl
      rw [execList_cons hassign2]
      show Js.execList P ((k + (r + 7)) + 1)
          [.assign 3 (.bin .add (.var 3) (.const (.num 10)))]
          ⟨[(2, .num (i + 1)), (3, .num left), (1, .num right), (0, .num n)], heap⟩ = _
      have hassign3 : Js.exec P (k + (r + 7))
          (.assign 3 (.bin .add (.var 3) (.const (.num 10))))
          ⟨[(2, .num (i + 1)), (3, .num left), (1, .num right), (0, .num n)], heap⟩
          = (.ok (), ⟨[(3, .num (left + 10)), (2, .num (i + 1)),
              (1, .num right), (0, .num n)], heap⟩) :=
        exec_assign
          (eval_add (eval_var rfl) eval_const (isSafe_of_bound (by omega))) rfl
      rw [execList_cons hassign3]
      exact execList_nil
    have hstep : Js.exec P (k + (r + 10)) .skip
        ⟨[(3, .num (left + 10)), (2, .num (i + 1)), (1, .num right), (0, .num n)], heap⟩
        = (.ok (), ⟨[(3, .num (left + 10)), (2, .num (i + 1)),
            (1, .num right), (0, .num n)], heap⟩) := exec_skip
    have hleft' : left + 10 = 10 * (i + 1 + 1) := by omega
    have hrec := ih (k + (r + 10)) (i + 1) n (left + 10) right heap
      (by omega) hleft' hright hn (by omega)
    exact exec_while_true hcond rfl hbody hstep hrec

theorem execList_cons_error {f : Nat} {x : Js.Stmt} {ss : List Js.Stmt}
    {s s' : Js.St} {e : Js.Abrupt}
    (h : Js.exec P f x s = (.error e, s')) :
    Js.execList P (f + 1) (x :: ss) s = (.error e, s') := by
  rw [Js.execList.eq_def]
  simp only []
  simp [h,
    bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
    StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
    liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
    Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
    ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
    StateT.modifyGet]

theorem toVals_map_num (xs : List Int) (s : Js.St) :
    Js.Obj.toVals (xs.map Js.Obj.num) s = (.ok (xs.map Js.Val.num), s) := by
  induction xs generalizing s with
  | nil => rfl
  | cons x xs ih =>
    simp only [List.map_cons]
    rw [Js.Obj.toVals]
    simp [Js.Obj.toVal, ih,
      bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
      StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
      liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
      Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
      ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
      StateT.modifyGet]

/-! ## Function = model: index functions -/

theorem p50Index_callFunc (n fuel : Nat) (locals : List (Nat × Js.Val))
    (heap : Js.Heap) (hn : n ≤ 100000) (hf : n + 100 ≤ fuel) :
    Js.callFunc P fuel "p50Index" [.num n] ⟨locals, heap⟩
      = (.ok (.num (p50Idx n)), ⟨locals, heap⟩) := by
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + n + 100 := ⟨fuel - (n + 100), by omega⟩
  apply callFunc_ret Translated.Quantiles.lookup_f0
  show Js.exec P (k + n + 99) Translated.Quantiles.f0.body
      ⟨[(0, .num n)], heap⟩ = _
  unfold Translated.Quantiles.f0
  show Js.exec P ((k + n + 98) + 1)
      (.block [1] [.decl 1 (.const (.num 0)), p50Loop, .ret (some (.var 1))])
      ⟨[(0, .num n)], heap⟩ = _
  rw [exec_block]
  show Js.execList P ((k + n + 97) + 1)
      [.decl 1 (.const (.num 0)), p50Loop, .ret (some (.var 1))]
      ⟨[(0, .num n)], heap⟩ = _
  rw [execList_cons (exec_decl eval_const)]
  show Js.execList P ((k + n + 96) + 1) [p50Loop, .ret (some (.var 1))]
      ⟨[(1, .num ((0 : Nat) : Int)), (0, .num n)], heap⟩ = _
  rw [execList_cons (p50Loop_exec (p50Idx n) (k + n + 96) 0 n heap
    (by simp) hn (by unfold p50Idx; omega))]
  show Js.execList P ((k + n + 95) + 1) [.ret (some (.var 1))]
      ⟨[(1, .num (p50Idx n)), (0, .num n)], heap⟩ = _
  rw [execList_cons_error (exec_ret (eval_var rfl))]

theorem p50Index_eq_model (n fuel : Nat) (hn : n ≤ 100000)
    (hf : n + 100 ≤ fuel) :
    Js.run P fuel "p50Index" [.num n] = .ok (.num (p50Idx n)) := by
  apply run_of_callFunc Translated.Quantiles.lookup_f0 rfl rfl
    (p50Index_callFunc n fuel [] [] hn hf)
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 1 := ⟨fuel - 1, by omega⟩
  rfl

theorem p90Index_callFunc (n fuel : Nat) (locals : List (Nat × Js.Val))
    (heap : Js.Heap) (hn : n ≤ 100000) (hf : n + 100 ≤ fuel) :
    Js.callFunc P fuel "p90Index" [.num n] ⟨locals, heap⟩
      = (.ok (.num (p90Idx n)), ⟨locals, heap⟩) := by
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + n + 100 := ⟨fuel - (n + 100), by omega⟩
  apply callFunc_ret Translated.Quantiles.lookup_f1
  show Js.exec P (k + n + 99) Translated.Quantiles.f1.body
      ⟨[(0, .num n)], heap⟩ = _
  unfold Translated.Quantiles.f1
  show Js.exec P ((k + n + 98) + 1)
      (.block [1, 2, 3]
        [.decl 1 (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add
            (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0))
            (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)),
         .decl 2 (.const (.num 0)), .decl 3 (.const (.num 10)),
         p90Loop, .ret (some (.var 2))])
      ⟨[(0, .num n)], heap⟩ = _
  rw [exec_block]
  show Js.execList P ((k + n + 97) + 1)
      [.decl 1 (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add
            (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0))
            (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)),
       .decl 2 (.const (.num 0)), .decl 3 (.const (.num 10)),
       p90Loop, .ret (some (.var 2))]
      ⟨[(0, .num n)], heap⟩ = _
  have hright : Js.eval P (k + n + 96)
      (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add
        (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0))
        (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0))
      ⟨[(0, .num n)], heap⟩
      = (.ok (.num ((9 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
    have h2 : Js.eval P (k + n + 89) (.bin .add (.var 0) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((2 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h : Js.eval P (k + n + 89) (.bin .add (.var 0) (.var 0))
          ⟨[(0, .num n)], heap⟩
          = (.ok (.num ((n : Int) + n)), ⟨[(0, .num n)], heap⟩) :=
        eval_add (eval_var (x := 0) rfl) (eval_var (x := 0) rfl)
          (isSafe_of_bound (by omega))
      rw [show ((2 * n : Nat) : Int) = (n : Int) + n by omega]
      exact h
    have h3 : Js.eval P (k + n + 90) (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((3 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h2 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((2 * n : Nat) : Int) + n ∧
          ((2 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((3 * n : Nat) : Int) = ((2 * n : Nat) : Int) + n by omega]
      exact h
    have h4 : Js.eval P (k + n + 91) (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((4 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h3 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((3 * n : Nat) : Int) + n ∧
          ((3 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((4 * n : Nat) : Int) = ((3 * n : Nat) : Int) + n by omega]
      exact h
    have h5 : Js.eval P (k + n + 92) (.bin .add (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((5 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h4 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((4 * n : Nat) : Int) + n ∧
          ((4 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((5 * n : Nat) : Int) = ((4 * n : Nat) : Int) + n by omega]
      exact h
    have h6 : Js.eval P (k + n + 93) (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((6 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h5 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((5 * n : Nat) : Int) + n ∧
          ((5 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((6 * n : Nat) : Int) = ((5 * n : Nat) : Int) + n by omega]
      exact h
    have h7 : Js.eval P (k + n + 94) (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((7 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h6 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((6 * n : Nat) : Int) + n ∧
          ((6 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((7 * n : Nat) : Int) = ((6 * n : Nat) : Int) + n by omega]
      exact h
    have h8 : Js.eval P (k + n + 95) (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((8 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h7 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((7 * n : Nat) : Int) + n ∧
          ((7 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((8 * n : Nat) : Int) = ((7 * n : Nat) : Int) + n by omega]
      exact h
    have h9 : Js.eval P (k + n + 96) (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.bin .add (.var 0) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0)) (.var 0))
        ⟨[(0, .num n)], heap⟩
        = (.ok (.num ((9 * n : Nat) : Int)), ⟨[(0, .num n)], heap⟩) := by
      have h := eval_add h8 (eval_var (x := 0) rfl)
        (isSafe_of_bound (show -10000000 ≤ ((8 * n : Nat) : Int) + n ∧
          ((8 * n : Nat) : Int) + n ≤ 10000000 by omega))
      rw [show ((9 * n : Nat) : Int) = ((8 * n : Nat) : Int) + n by omega]
      exact h
    exact h9
  rw [execList_cons (exec_decl hright)]
  show Js.execList P ((k + n + 96) + 1)
      [.decl 2 (.const (.num 0)), .decl 3 (.const (.num 10)),
       p90Loop, .ret (some (.var 2))]
      ⟨[(1, .num ((9 * n : Nat) : Int)), (0, .num n)], heap⟩ = _
  rw [execList_cons (exec_decl eval_const)]
  show Js.execList P ((k + n + 95) + 1)
      [.decl 3 (.const (.num 10)), p90Loop, .ret (some (.var 2))]
      ⟨[(2, .num 0), (1, .num ((9 * n : Nat) : Int)), (0, .num n)], heap⟩ = _
  rw [execList_cons (exec_decl eval_const)]
  show Js.execList P ((k + n + 94) + 1) [p90Loop, .ret (some (.var 2))]
      ⟨[(3, .num ((10 * (0 + 1) : Nat) : Int)), (2, .num ((0 : Nat) : Int)),
        (1, .num ((9 * n : Nat) : Int)), (0, .num n)], heap⟩ = _
  rw [execList_cons (p90Loop_exec (p90Idx n) (k + n + 94) 0 n (10 * (0 + 1))
    (9 * n) heap (by simp) rfl rfl hn (by unfold p90Idx; omega))]
  show Js.execList P ((k + n + 93) + 1) [.ret (some (.var 2))]
      ⟨[(3, .num ((10 * (p90Idx n + 1) : Nat) : Int)), (2, .num (p90Idx n)),
        (1, .num ((9 * n : Nat) : Int)), (0, .num n)], heap⟩ = _
  rw [execList_cons_error (exec_ret (eval_var rfl))]

theorem p90Index_eq_model (n fuel : Nat) (hn : n ≤ 100000)
    (hf : n + 100 ≤ fuel) :
    Js.run P fuel "p90Index" [.num n] = .ok (.num (p90Idx n)) := by
  apply run_of_callFunc Translated.Quantiles.lookup_f1 rfl rfl
    (p90Index_callFunc n fuel [] [] hn hf)
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 1 := ⟨fuel - 1, by omega⟩
  rfl

/-! ## Function = model: selection and kernel -/

theorem p50Idx_lt {n : Nat} (h : 1 ≤ n) : p50Idx n < n := by
  unfold p50Idx; omega

theorem p90Idx_lt {n : Nat} (h : 1 ≤ n) : p90Idx n < n := by
  unfold p90Idx; omega

theorem select_callFunc {name idxName : String} {fn : Js.Func} {idx : Nat}
    (xs : List Int) (a fuel : Nat) (locals : List (Nat × Js.Val)) (heap : Js.Heap)
    (hlookup : P.lookup name = some fn)
    (hparams : fn.params = [0])
    (hbody : fn.body = .block []
      [.ret (some (.index (.var 0) (.call idxName [.length (.var 0)])))])
    (hheap : heap[a]? = some (xs.map Js.Val.num))
    (hidx : idx < xs.length)
    (hcall : ∀ (f : Nat) (l : List (Nat × Js.Val)) (h : Js.Heap),
      xs.length + 100 ≤ f →
      Js.callFunc P f idxName [.num xs.length] ⟨l, h⟩
        = (.ok (.num idx), ⟨l, h⟩))
    (hf : xs.length + 200 ≤ fuel) :
    Js.callFunc P fuel name [.arr a] ⟨locals, heap⟩
      = (.ok (.num (xs.getD idx 0)), ⟨locals, heap⟩) := by
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + xs.length + 200 :=
    ⟨fuel - (xs.length + 200), by omega⟩
  apply callFunc_ret hlookup
  rw [hbody, hparams]
  simp only [List.mapIdx_cons, List.mapIdx_nil, List.getElem?_cons_zero,
    Option.getD_some]
  show Js.exec P (k + xs.length + 199)
      (.block [] [.ret (some (.index (.var 0) (.call idxName [.length (.var 0)])))])
      ⟨[(0, .arr a)], heap⟩ = _
  show Js.exec P ((k + xs.length + 198) + 1)
      (.block [] [.ret (some (.index (.var 0) (.call idxName [.length (.var 0)])))])
      ⟨[(0, .arr a)], heap⟩ = _
  rw [exec_block]
  show Js.execList P ((k + xs.length + 197) + 1)
      [.ret (some (.index (.var 0) (.call idxName [.length (.var 0)])))]
      ⟨[(0, .arr a)], heap⟩ = _
  have hlen : Js.eval P (k + xs.length + 194) (.length (.var 0))
      ⟨[(0, .arr a)], heap⟩
      = (.ok (.num xs.length), ⟨[(0, .arr a)], heap⟩) := by
    have h : Js.eval P (k + xs.length + 194) (.length (.var 0))
        ⟨[(0, .arr a)], heap⟩
        = (.ok (.num (xs.map Js.Val.num).length), ⟨[(0, .arr a)], heap⟩) :=
      eval_length (eval_var (x := 0) rfl) hheap
    simpa using h
  have hcall' : Js.eval P (k + xs.length + 195)
      (.call idxName [.length (.var 0)]) ⟨[(0, .arr a)], heap⟩
      = (.ok (.num idx), ⟨[(0, .arr a)], heap⟩) :=
    eval_call (evalList_cons hlen evalList_nil)
      (hcall (k + xs.length + 194) [(0, .arr a)] heap (by omega))
  have hindex : Js.eval P (k + xs.length + 196)
      (.index (.var 0) (.call idxName [.length (.var 0)]))
      ⟨[(0, .arr a)], heap⟩
      = (.ok (.num (xs.getD idx 0)), ⟨[(0, .arr a)], heap⟩) := by
    have h := eval_index (f := k + xs.length + 195)
      (eval_var (x := 0) rfl) hcall' hheap
      (show (0 : Int) ≤ idx ∧ (idx : Int).toNat < (xs.map Js.Val.num).length by
        simp; omega)
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hidx]
    simpa using h
  rw [execList_cons_error (exec_ret hindex)]

theorem p50_callFunc (xs : List Int) (a fuel : Nat)
    (locals : List (Nat × Js.Val)) (heap : Js.Heap)
    (hheap : heap[a]? = some (xs.map Js.Val.num))
    (hlen : 1 ≤ xs.length ∧ xs.length ≤ 100000)
    (hf : xs.length + 200 ≤ fuel) :
    Js.callFunc P fuel "p50" [.arr a] ⟨locals, heap⟩
      = (.ok (.num (p50Model xs)), ⟨locals, heap⟩) :=
  select_callFunc xs a fuel locals heap Translated.Quantiles.lookup_f2 rfl rfl
    hheap (p50Idx_lt hlen.1)
    (fun f l h hf' => p50Index_callFunc xs.length f l h hlen.2 hf') hf

theorem p90_callFunc (xs : List Int) (a fuel : Nat)
    (locals : List (Nat × Js.Val)) (heap : Js.Heap)
    (hheap : heap[a]? = some (xs.map Js.Val.num))
    (hlen : 1 ≤ xs.length ∧ xs.length ≤ 100000)
    (hf : xs.length + 200 ≤ fuel) :
    Js.callFunc P fuel "p90" [.arr a] ⟨locals, heap⟩
      = (.ok (.num (p90Model xs)), ⟨locals, heap⟩) :=
  select_callFunc xs a fuel locals heap Translated.Quantiles.lookup_f3 rfl rfl
    hheap (p90Idx_lt hlen.1)
    (fun f l h hf' => p90Index_callFunc xs.length f l h hlen.2 hf') hf

theorem quantilesKernel_callFunc (xs : List Int) (a fuel : Nat)
    (locals : List (Nat × Js.Val)) (heap : Js.Heap)
    (hheap : heap[a]? = some (xs.map Js.Val.num))
    (hlen : 1 ≤ xs.length ∧ xs.length ≤ 100000)
    (hf : xs.length + 300 ≤ fuel) :
    Js.callFunc P fuel "quantilesKernel" [.arr a] ⟨locals, heap⟩
      = (.ok (.arr heap.length),
         ⟨locals, heap ++ [[.num (p50Model xs), .num (p90Model xs)]]⟩) := by
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + xs.length + 300 :=
    ⟨fuel - (xs.length + 300), by omega⟩
  apply callFunc_ret Translated.Quantiles.lookup_f4
  show Js.exec P (k + xs.length + 299) Translated.Quantiles.f4.body
      ⟨[(0, .arr a)], heap⟩ = _
  unfold Translated.Quantiles.f4
  show Js.exec P ((k + xs.length + 298) + 1)
      (.block [] [.ret (some (.mkArr
        [.call "p50" [.var 0], .call "p90" [.var 0]]))])
      ⟨[(0, .arr a)], heap⟩ = _
  rw [exec_block]
  show Js.execList P ((k + xs.length + 297) + 1)
      [.ret (some (.mkArr [.call "p50" [.var 0], .call "p90" [.var 0]]))]
      ⟨[(0, .arr a)], heap⟩ = _
  have hp50 : Js.eval P (k + xs.length + 294) (.call "p50" [.var 0])
      ⟨[(0, .arr a)], heap⟩
      = (.ok (.num (p50Model xs)), ⟨[(0, .arr a)], heap⟩) :=
    eval_call (evalList_cons (eval_var (x := 0) rfl) evalList_nil)
      (p50_callFunc xs a (k + xs.length + 293) [(0, .arr a)] heap hheap hlen
        (by omega))
  have hp90 : Js.eval P (k + xs.length + 293) (.call "p90" [.var 0])
      ⟨[(0, .arr a)], heap⟩
      = (.ok (.num (p90Model xs)), ⟨[(0, .arr a)], heap⟩) :=
    eval_call (evalList_cons (eval_var (x := 0) rfl) evalList_nil)
      (p90_callFunc xs a (k + xs.length + 292) [(0, .arr a)] heap hheap hlen
        (by omega))
  have hmk : Js.eval P (k + xs.length + 296)
      (.mkArr [.call "p50" [.var 0], .call "p90" [.var 0]])
      ⟨[(0, .arr a)], heap⟩
      = (.ok (.arr heap.length),
         ⟨[(0, .arr a)], heap ++ [[.num (p50Model xs), .num (p90Model xs)]]⟩) :=
    eval_mkArr (evalList_cons hp50 (evalList_cons hp90 evalList_nil))
  rw [execList_cons_error (exec_ret hmk)]

theorem quantilesKernel_eq_model (xs : List Int) (fuel : Nat)
    (hlen : 1 ≤ xs.length ∧ xs.length ≤ 100000)
    (hf : xs.length + 300 ≤ fuel) :
    Js.run P fuel "quantilesKernel" [.arr (xs.map Js.Obj.num)]
      = .ok (.arr [.num (p50Model xs), .num (p90Model xs)]) := by
  have hargs : Js.Obj.toVals [.arr (xs.map Js.Obj.num)] ⟨[], []⟩
      = (.ok [.arr 0], ⟨[], [xs.map Js.Val.num]⟩) := by
    simp [Js.Obj.toVals, Js.Obj.toVal, toVals_map_num, Js.alloc,
      bind, ExceptT.bind, ExceptT.mk, ExceptT.bindCont, StateT.bind,
      StateT.run, pure, ExceptT.pure, StateT.pure, get, getThe, MonadStateOf.get,
      liftM, monadLift, MonadLift.monadLift, ExceptT.lift, StateT.get,
      Functor.map, StateT.map, tryCatch, tryCatchThe, MonadExceptOf.tryCatch,
      ExceptT.tryCatch, modify, modifyGet, MonadStateOf.modifyGet,
      StateT.modifyGet, set, StateT.set, MonadStateOf.set]
  apply run_of_callFunc Translated.Quantiles.lookup_f4 rfl hargs
    (quantilesKernel_callFunc xs 0 fuel [] [xs.map Js.Val.num] rfl hlen hf)
  obtain ⟨k, rfl⟩ : ∃ k, fuel = k + 10 := ⟨fuel - 10, by omega⟩
  rfl

/-! ## Model properties and pinned statement -/

theorem getD_mem_of_lt {xs : List Int} {i : Nat} (h : i < xs.length) :
    xs.getD i 0 ∈ xs := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h]
  simp only [Option.getD_some]
  exact List.getElem_mem h

theorem getD_le_of_sorted : ∀ (xs : List Int), xs.Pairwise (· ≤ ·) →
    ∀ i j : Nat, i ≤ j → j < xs.length → xs.getD i 0 ≤ xs.getD j 0
  | [], _, _, _, _, hj => by simp at hj
  | _ :: _, _, 0, 0, _, _ => by omega
  | x :: xs, h, 0, j + 1, _, hj => by
      rw [List.pairwise_cons] at h
      have hmem : (x :: xs).getD (j + 1) 0 ∈ xs :=
        getD_mem_of_lt (xs := xs) (i := j) (by simpa using hj)
      have hx : (x :: xs).getD 0 0 = x := rfl
      rw [hx]
      exact h.1 _ hmem
  | _ :: xs, h, i + 1, j + 1, hij, hj => by
      rw [List.pairwise_cons] at h
      have := getD_le_of_sorted xs h.2 i j (by omega) (by simpa using hj)
      simpa using this

theorem quantilesModel_props (xs : List Int) (h : Pre xs) :
    p50Model xs ≤ p90Model xs ∧ p50Model xs ∈ xs ∧ p90Model xs ∈ xs ∧
      p50Idx xs.length < xs.length ∧ p90Idx xs.length < xs.length ∧
      p50Idx xs.length ≤ p90Idx xs.length := by
  obtain ⟨hlen1, -, hsorted, -⟩ := h
  have h50 := p50Idx_lt hlen1
  have h90 := p90Idx_lt hlen1
  have hle : p50Idx xs.length ≤ p90Idx xs.length := by
    unfold p50Idx p90Idx; omega
  exact ⟨getD_le_of_sorted xs hsorted _ _ hle h90,
    getD_mem_of_lt h50, getD_mem_of_lt h90, h50, h90, hle⟩

/-- Pinned statement (owner ruling D1): on Pre inputs (nonempty sorted
safe-integer array, length ≤ 100000) the translated kernel returns
exactly `[p50Model xs, p90Model xs]` — the `.ok` equality is the safety
companion — with `p50 ≤ p90`, both results elements of the input, and
both indices in bounds and ordered. Exact-index correctness is the
model definition itself: `p50Model xs = xs.getD ((len - 1) / 2) 0` and
`p90Model xs = xs.getD ((9 * len + 9) / 10 - 1) 0`, i.e. the original's
`ceil(len * 0.5) - 1` / `ceil(len * 0.9) - 1` in integer form. -/
theorem quantilesKernel_correct (xs : List Int) (h : Pre xs) (fuel : Nat)
    (hf : xs.length + 300 ≤ fuel) :
    Js.run Translated.Quantiles.program fuel "quantilesKernel"
        [.arr (xs.map Js.Obj.num)]
        = .ok (.arr [.num (p50Model xs), .num (p90Model xs)]) ∧
      p50Model xs ≤ p90Model xs ∧ p50Model xs ∈ xs ∧ p90Model xs ∈ xs ∧
      p50Idx xs.length < xs.length ∧ p90Idx xs.length < xs.length ∧
      p50Idx xs.length ≤ p90Idx xs.length :=
  ⟨quantilesKernel_eq_model xs fuel ⟨h.1, h.2.1⟩ hf, quantilesModel_props xs h⟩

/-- Non-vacuity witnesses, kernel-checked against the translation. -/
theorem witness_kernel :
    Js.run P 400 "quantilesKernel"
        [.arr [.num 10, .num 20, .num 30, .num 40]]
      = .ok (.arr [.num 20, .num 40]) := rfl

theorem witness_indices :
    Js.run P 400 "p50Index" [.num 10] = .ok (.num 4) ∧
    Js.run P 400 "p90Index" [.num 10] = .ok (.num 8) := ⟨rfl, rfl⟩

end QuantilesFlight
