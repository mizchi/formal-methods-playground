import SeatLimitCert.Spec
import SafeCompCert.CsemDirect.WP.Tactics
import SafeCompCert.CsemDirect.Transport.Theorems
import SafeCompCert.VerifierWF
import SafeCompCert.CsemDirect.EntryInv.Theorems

/-!
# WP proofs for `seat_limit.c` (cert lane)

Body proofs are generic in the external-call specification `(S, hS)`;
the statements of record instantiate `S := LocalStore.noExt` (the bundled
proofcert ships no `libcMay_hides`, so `LibcSpecMay.libcMay` cannot be
instantiated here; the program calls no external function).
-/

namespace SeatLimitCert.Proof

open CompCert SafeCompCert SafeCompCert.CsemDirect

set_option maxRecDepth 100000

theorem check_p : LocalStore.checkProgram SeatLimit.p = true := by decide +kernel

theorem wf_p : VerifierWF.Wf SeatLimitSrc.firstUnused SeatLimit.p := by decide +kernel

/-- Proof context: no callee hypotheses (the two functions call nothing;
`main` uses their proved `SpecOK` judgements through `csp_call`). -/
def ctx (S : ExtSpec) (hS : LocalStore.ExtHides S) : WP.Ctx :=
  { S := S, p := SeatLimit.p, hS := hS,
    hge := LocalStore.genvOk_of_check check_p,
    E := fun _ => True, E_mono := fun _ h => h }

def fdC_reserve_seat : CFundefC := .Internal SeatLimitSrc.fn_reserve_seat
def fdC_seats_left : CFundefC := .Internal SeatLimitSrc.fn_seats_left
def fdC_main : CFundefC := .Internal SeatLimitSrc.fn_main

theorem entry_reserve_seat :
    WP.entryCheck (globalenvC SeatLimit.p).genvCenv SeatLimitSrc.fn_reserve_seat = true := by
  decide +kernel
theorem frame_reserve_seat :
    WP.frameCheck (globalenvC SeatLimit.p).genvCenv SeatLimitSrc.fn_reserve_seat = true := by
  decide +kernel
theorem entry_seats_left :
    WP.entryCheck (globalenvC SeatLimit.p).genvCenv SeatLimitSrc.fn_seats_left = true := by
  decide +kernel
theorem frame_seats_left :
    WP.frameCheck (globalenvC SeatLimit.p).genvCenv SeatLimitSrc.fn_seats_left = true := by
  decide +kernel
theorem entry_main :
    WP.entryCheck (globalenvC SeatLimit.p).genvCenv SeatLimitSrc.fn_main = true := by
  decide +kernel
theorem frame_main :
    WP.frameCheck (globalenvC SeatLimit.p).genvCenv SeatLimitSrc.fn_main = true := by
  decide +kernel

def reserveSpec : WP.Spec where
  X := SeatVars
  Pre := SeatPre
  Post := ReservePost

def seatsLeftSpec : WP.Spec where
  X := SeatVars
  Pre := SeatPre
  Post := SeatsLeftPost

theorem reserve_seat_body (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    ∀ m args x, reserveSpec.Pre m args x → WP.Flat (globalenvC SeatLimit.p) fdC_reserve_seat m args →
      ∀ n, WP.Wp (ctx S hS) (reserveSpec.Post x args m) n E0
        (.Callstate fdC_reserve_seat args .Kstop m) := by
  rintro m args ⟨members, seats⟩ ⟨hargs, hm, hs⟩ hflat n
  change members < 2 ^ 32 at hm
  change seats < 2 ^ 32 at hs
  subst hargs
  unfold fdC_reserve_seat
  refine WP.wp_entry_loc entry_reserve_seat frame_reserve_seat rfl hflat.1 fun e m₂ hL => ?_
  unfold SeatLimitSrc.fn_reserve_seat
  csp_steps
  csp_simple
  csp_steps
  · intro hb
    have hlt : members < seats := by
      have h := WP.ltu_repr (w := 32) (x := (members : Int)) (y := (seats : Int))
        ⟨by omega, by exact_mod_cast hm⟩ ⟨by omega, by exact_mod_cast hs⟩
      rw [hb] at h
      have : (members : Int) < seats := of_decide_eq_true h.symm
      exact_mod_cast this
    csp_steps
    csp_ret
    intro m' _ _
    refine ⟨rfl, congrArg Val.Vlong ?_⟩
    rw [if_pos hlt]
    exact WP.castIntLong_u ⟨by omega, by
      have : members + 1 < 2 ^ 32 := by omega
      exact_mod_cast this⟩
  · intro hb
    have hge : ¬ members < seats := by
      have h := WP.ltu_repr (w := 32) (x := (members : Int)) (y := (seats : Int))
        ⟨by omega, by exact_mod_cast hm⟩ ⟨by omega, by exact_mod_cast hs⟩
      rw [hb] at h
      have : ¬ (members : Int) < seats := by
        intro hlt; rw [decide_eq_true hlt] at h; cases h
      exact fun hlt => this (by exact_mod_cast hlt)
    csp_steps
    csp_ret
    intro m' _ _
    refine ⟨rfl, congrArg Val.Vlong ?_⟩
    rw [if_neg hge]
    exact WP.castIntLong_s ⟨by decide, by decide⟩


theorem seats_left_body (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    ∀ m args x, seatsLeftSpec.Pre m args x → WP.Flat (globalenvC SeatLimit.p) fdC_seats_left m args →
      ∀ n, WP.Wp (ctx S hS) (seatsLeftSpec.Post x args m) n E0
        (.Callstate fdC_seats_left args .Kstop m) := by
  rintro m args ⟨members, seats⟩ ⟨hargs, hm, hs⟩ hflat n
  change members < 2 ^ 32 at hm
  change seats < 2 ^ 32 at hs
  subst hargs
  unfold fdC_seats_left
  refine WP.wp_entry_loc entry_seats_left frame_seats_left rfl hflat.1 fun e m₂ hL => ?_
  unfold SeatLimitSrc.fn_seats_left
  csp_steps
  csp_simple
  csp_steps
  · intro hb
    have hlt : members < seats := by
      have h := WP.ltu_repr (w := 32) (x := (members : Int)) (y := (seats : Int))
        ⟨by omega, by exact_mod_cast hm⟩ ⟨by omega, by exact_mod_cast hs⟩
      rw [hb] at h
      have : (members : Int) < seats := of_decide_eq_true h.symm
      exact_mod_cast this
    csp_steps
    csp_ret
    intro m' _ _
    refine ⟨rfl, congrArg Val.Vint ?_⟩
    show Wrd.repr 32 ((seats : Int) - members) = Wrd.repr 32 ((seats - members : Nat) : Int)
    congr 1
    omega
  · intro hb
    have hge : ¬ members < seats := by
      have h := WP.ltu_repr (w := 32) (x := (members : Int)) (y := (seats : Int))
        ⟨by omega, by exact_mod_cast hm⟩ ⟨by omega, by exact_mod_cast hs⟩
      rw [hb] at h
      have : ¬ (members : Int) < seats := by
        intro hlt; rw [decide_eq_true hlt] at h; cases h
      exact fun hlt => this (by exact_mod_cast hlt)
    csp_steps
    csp_ret
    intro m' _ _
    refine ⟨rfl, congrArg Val.Vint ?_⟩
    show Wrd.repr 32 0 = Wrd.repr 32 ((seats - members : Nat) : Int)
    congr 1
    simp [Nat.sub_eq_zero_of_le (Nat.le_of_not_lt hge)]

theorem reserve_seat_ok (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.SpecOK S SeatLimit.p fdC_reserve_seat
      (reserveSpec.full (globalenvC SeatLimit.p) fdC_reserve_seat) :=
  WP.specOK_of_wp (c := ctx S hS) (fun _ => trivial) (reserve_seat_body S hS)

theorem seats_left_ok (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.SpecOK S SeatLimit.p fdC_seats_left
      (seatsLeftSpec.full (globalenvC SeatLimit.p) fdC_seats_left) :=
  WP.specOK_of_wp (c := ctx S hS) (fun _ => trivial) (seats_left_body S hS)

/-- Flat entry facts hold at every reachable call (entry invariant). -/
theorem reach_flat (S : ExtSpec) (hS : LocalStore.ExtHides S) (fd : CFundefC) :
    Transport.ReachCallInv S SeatLimit.p fd
      (fun m args => WP.Flat (globalenvC SeatLimit.p) fd m args) :=
  fun s₀ t₀ k m args h₀ hreach =>
    WP.flat_of_inv (EntryInv.reachCallInv_kstop check_p hS fd s₀ t₀ k m args h₀ hreach)

theorem find_reserve_seat :
    Genv.findSymbol (globalenvC SeatLimit.p).genvGenv (NameIdent.ofString "reserve_seat")
      = some 57 := by decide +kernel
theorem findFunct_reserve_seat :
    Genv.findFunctPtr (globalenvC SeatLimit.p).genvGenv 57 = some fdC_reserve_seat := by
  with_unfolding_all rfl
theorem find_seats_left :
    Genv.findSymbol (globalenvC SeatLimit.p).genvGenv (NameIdent.ofString "seats_left")
      = some 58 := by decide +kernel
theorem findFunct_seats_left :
    Genv.findFunctPtr (globalenvC SeatLimit.p).genvGenv 58 = some fdC_seats_left := by
  with_unfolding_all rfl

/-- Generic transport: the two statements of record at any `(S, hS)`. -/
theorem reserve_seat_spec_gen (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.TCB.CSem_fun_spec_holds S SeatLimit.p "reserve_seat" SeatPre ReservePost :=
  Transport.fun_spec_holds_of_callSpecS_inv wf_p (fun b fd hb hfd => by
    rw [find_reserve_seat] at hb
    injection hb with hb; subst hb
    rw [findFunct_reserve_seat] at hfd
    injection hfd with hfd; subst hfd
    exact ⟨reach_flat S hS _, (reserve_seat_ok S hS).2⟩)

theorem reserve_seat_fun_safe_gen (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.TCB.CSem_fun_safe S SeatLimit.p "reserve_seat" SeatPre :=
  Transport.fun_safe_of_callSafeS_inv wf_p (fun b fd hb hfd => by
    rw [find_reserve_seat] at hb
    injection hb with hb; subst hb
    rw [findFunct_reserve_seat] at hfd
    injection hfd with hfd; subst hfd
    exact ⟨reach_flat S hS _, (reserve_seat_ok S hS).1⟩)

theorem seats_left_spec_gen (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.TCB.CSem_fun_spec_holds S SeatLimit.p "seats_left" SeatPre SeatsLeftPost :=
  Transport.fun_spec_holds_of_callSpecS_inv wf_p (fun b fd hb hfd => by
    rw [find_seats_left] at hb
    injection hb with hb; subst hb
    rw [findFunct_seats_left] at hfd
    injection hfd with hfd; subst hfd
    exact ⟨reach_flat S hS _, (seats_left_ok S hS).2⟩)

theorem seats_left_fun_safe_gen (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.TCB.CSem_fun_safe S SeatLimit.p "seats_left" SeatPre :=
  Transport.fun_safe_of_callSafeS_inv wf_p (fun b fd hb hfd => by
    rw [find_seats_left] at hb
    injection hb with hb; subst hb
    rw [findFunct_seats_left] at hfd
    injection hfd with hfd; subst hfd
    exact ⟨reach_flat S hS _, (seats_left_ok S hS).1⟩)

def mainSpec : WP.Spec where
  X := Unit
  Pre := fun _ args _ => args = []
  Post := fun _ _ _ t v _ => t = E0 ∧ ∃ r : I32, v = .Vint r

theorem main_body (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    ∀ m args x, mainSpec.Pre m args x → WP.Flat (globalenvC SeatLimit.p) fdC_main m args →
      ∀ n, WP.Wp (ctx S hS) (mainSpec.Post x args m) n E0
        (.Callstate fdC_main args .Kstop m) := by
  rintro m args x hargs hflat n
  subst hargs
  unfold fdC_main
  refine WP.wp_entry_loc entry_main frame_main rfl hflat.1 fun e m₂ hL => ?_
  unfold SeatLimitSrc.fn_main
  have symb_reserve : Genv.findSymbol (globalenvC SeatLimit.p).genvGenv
      6873978367019201446811 = some 57 := by decide +kernel
  have fptr_reserve : Genv.findFunct (globalenvC SeatLimit.p).genvGenv
      (.Vptr 57 Ptrofs.zero) = some fdC_reserve_seat := by with_unfolding_all rfl
  have symb_left : Genv.findSymbol (globalenvC SeatLimit.p).genvGenv
      1679624268842050460 = some 58 := by decide +kernel
  have fptr_left : Genv.findFunct (globalenvC SeatLimit.p).genvGenv
      (.Vptr 58 Ptrofs.zero) = some fdC_seats_left := by with_unfolding_all rfl
  csp_steps
  csp_call (reserve_seat_ok S hS)
  refine ⟨⟨1, 2⟩, ⟨rfl, by decide, by decide⟩, ?_⟩
  intro t₁ v m' hpost hun
  obtain ⟨ht, hv⟩ := hpost
  subst ht
  simp only [ReservePost] at hv
  rw [if_pos (by decide : 1 < 2)] at hv
  subst hv
  have hL' := WP.loc_modifies (fp := fun b _ => ¬ LocalStore.protK
      (Cont.Kcall SeatLimitSrc.fn_main e
        (fun a => Expr.Eassign (Expr.Evar 91 SeatLimitSrc.T5) a SeatLimitSrc.T5)
        SeatLimitSrc.T5 .Kstop) b) hL
    (Mem.unchangedOn_mono hun (fun b o h _ => Classical.byContradiction h)) (by
    intro i hi o hfp
    apply hfp
    obtain ⟨args', m₂', hent⟩ := hL.ent
    left
    have hi2 : i < 2 := hi
    rcases (by omega : i = 0 ∨ i = 1) with rfl | rfl
    · exact ⟨91, SeatLimitSrc.T5, by decide, hent.env 0 hi⟩
    · exact ⟨92, SeatLimitSrc.T2, by decide, hent.env 1 hi⟩)
  csp_set
  intro m₃ hL₃
  csp_steps
  csp_call (seats_left_ok S hS)
  refine ⟨⟨1, 2⟩, ⟨rfl, by decide, by decide⟩, ?_⟩
  intro t₂ v₂ m₄ hpost₂ hun₂
  obtain ⟨ht₂, hv₂⟩ := hpost₂
  subst ht₂
  have hL₄ := WP.loc_modifies (fp := fun b _ => ¬ LocalStore.protK
      (Cont.Kcall SeatLimitSrc.fn_main e
        (fun a => Expr.Eassign (Expr.Evar 92 SeatLimitSrc.T2) a SeatLimitSrc.T2)
        SeatLimitSrc.T2 .Kstop) b) hL₃
    (Mem.unchangedOn_mono hun₂ (fun b o h _ => Classical.byContradiction h)) (by
    intro i hi o hfp
    apply hfp
    obtain ⟨args', m₂', hent⟩ := hL₃.ent
    left
    have hi2 : i < 2 := hi
    rcases (by omega : i = 0 ∨ i = 1) with rfl | rfl
    · exact ⟨91, SeatLimitSrc.T5, by decide, hent.env 0 hi⟩
    · exact ⟨92, SeatLimitSrc.T2, by decide, hent.env 1 hi⟩)
  subst hv₂
  csp_set
  intro m₅ hL₅
  csp_steps
  csp_seqand
  by_cases hb : (Wrd.repr 64 (((1 : Nat) : Int) + 1)).eq
      (castIntLong Signedness.Signed (Wrd.repr 32 2)) = true
  · simp only [hb]
    csp_paren
    csp_steps
    case h1 =>
      intro _
      csp_steps
      csp_ret
      intro _ _ _
      refine ⟨rfl, ?_⟩
      exact ⟨_, rfl⟩
    case h2 =>
      intro h
      exact absurd h (by decide)
  · exact absurd hb (by decide)

theorem main_ok (S : ExtSpec) (hS : LocalStore.ExtHides S) :
    Transport.SpecOK S SeatLimit.p fdC_main
      (mainSpec.full (globalenvC SeatLimit.p) fdC_main) :=
  WP.specOK_of_wp (c := ctx S hS) (fun _ => trivial) (main_body S hS)

theorem find_main :
    Genv.findSymbol (globalenvC SeatLimit.p).genvGenv SeatLimit.p.progMain = some 59 := by
  decide +kernel

theorem findFunctPtr_main :
    Genv.findFunctPtr (globalenvC SeatLimit.p).genvGenv 59 = some fdC_main := by
  with_unfolding_all rfl

/-! ## Statements of record (at `noExt`; see Spec.lean for why not `libcMay`) -/

theorem reserve_seat_spec : Held.reserve_seat_spec :=
  reserve_seat_spec_gen LocalStore.noExt LocalStore.noExt_hides

theorem reserve_seat_fun_safe : Held.reserve_seat_fun_safe :=
  reserve_seat_fun_safe_gen LocalStore.noExt LocalStore.noExt_hides

theorem seats_left_spec : Held.seats_left_spec :=
  seats_left_spec_gen LocalStore.noExt LocalStore.noExt_hides

theorem seats_left_fun_safe : Held.seats_left_fun_safe :=
  seats_left_fun_safe_gen LocalStore.noExt LocalStore.noExt_hides

theorem seat_limit_safe : Held.seat_limit_safe :=
  Transport.safe_of_main (S := LocalStore.noExt)
    (Pre := (mainSpec.full (globalenvC SeatLimit.p) fdC_main).Pre)
    (Post := (mainSpec.full (globalenvC SeatLimit.p) fdC_main).Post)
    wf_p (fun b fd m0 hm hb hf => by
    have hb' := hb
    rw [find_main] at hb'
    injection hb' with hb'
    subst hb'
    have hf' := hf
    rw [findFunctPtr_main] at hf'
    injection hf' with hf'
    subst hf'
    have hinit : CompCert.InitialState SeatLimit.p
        (.Callstate fdC_main [] .Kstop m0) :=
      .initial_state_intro 59 fdC_main m0 hm hb hf rfl
    exact ⟨⟨(), rfl, WP.flat_initial check_p hinit⟩,
      (main_ok LocalStore.noExt LocalStore.noExt_hides).1,
      (main_ok LocalStore.noExt LocalStore.noExt_hides).2⟩)
    (fun x args m t v m' h => h.2)
