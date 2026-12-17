import SeatLimitCert.Spec
import SeatLimitCert.Proof
import SafeCompCert.CsemDirect.WP.Ints
import SafeCompCert.CsemDirect.Exec.Run

/-!
# Non-vacuity witnesses for `seat_limit.c`

Reached-call witnesses by kernel evaluation of the executable Cstrategy
check (`Exec.checkPreReachedId`, `decide +kernel`; no `native_decide`),
and domain-coverage (`PreCovers`) proofs.
-/

namespace SeatLimitCert.Witness

open CompCert SafeCompCert SafeCompCert.CsemDirect

set_option maxRecDepth 100000

/-- Boolean check: the call passes two `Vint` arguments. -/
def seatChk (_m : Mem) (args : List Val) : Bool :=
  match args with
  | [.Vint _, .Vint _] => true
  | _ => false

theorem seatChk_sound (m : Mem) (args : List Val) (h : seatChk m args = true) :
    ∃ x, SeatPre m args x := by
  unfold seatChk at h
  split at h
  · rename_i a b
    refine ⟨⟨a.toNat, b.toNat⟩, ?_, a.isLt, b.isLt⟩
    have key : ∀ v : I32, v = Wrd.repr 32 (v.toNat : Int) := by
      intro v
      apply BitVec.eq_of_toNat_eq
      simp only [Wrd.repr, BitVec.ofInt, BitVec.toNat_ofNat]
      have hlt : (v.toNat : Int) < 4294967296 := by
        have h := v.isLt
        omega
      have h : ((v.toNat : Int) % 4294967296) = (v.toNat : Int) :=
        Int.emod_eq_of_lt (Int.natCast_nonneg _) hlt
      change v.toNat = ((v.toNat : Int) % 4294967296).toNat
      rw [h]
      exact (Int.toNat_natCast _).symm
    rw [← key a, ← key b]
  · cases h

theorem reserve_seat_pre_reached :
    CsemTCB.CSem_fun_pre_reached CsemDirect.LocalStore.noExt SeatLimit.p
      "reserve_seat" SeatPre :=
  Exec.preReached_of_check (Exec.noExt_sound _) seatChk_sound
    (by decide +kernel :
      Exec.checkPreReachedId Exec.noExt SeatLimit.p
        (NameIdent.ofString "reserve_seat") seatChk 200 200 = true)

theorem seats_left_pre_reached :
    CsemTCB.CSem_fun_pre_reached CsemDirect.LocalStore.noExt SeatLimit.p
      "seats_left" SeatPre :=
  Exec.preReached_of_check (Exec.noExt_sound _) seatChk_sound
    (by decide +kernel :
      Exec.checkPreReachedId Exec.noExt SeatLimit.p
        (NameIdent.ofString "seats_left") seatChk 200 200 = true)

open SeatLimitCert.Proof in
theorem reserve_seat_pre_covers :
    CsemTCB.PreCovers SeatLimit.p "reserve_seat" SeatPre SeatDom seatAbs where
  covers := by
    intro m0 _ d hd
    refine ⟨m0, [.Vint (Wrd.repr 32 d.1), .Vint (Wrd.repr 32 d.2)], ⟨d.1, d.2⟩,
      .refl, ?_, ?_, ⟨rfl, hd.1, hd.2⟩, rfl⟩
    · intro v hv
      simp at hv
      rcases hv with rfl | rfl <;> exact ⟨by simp, trivial⟩
    · exact ⟨57, fdC_reserve_seat, [SeatLimitSrc.T2, SeatLimitSrc.T2], SeatLimitSrc.T5,
        ccDefault, find_reserve_seat, findFunct_reserve_seat, rfl, rfl, by
        intro vt hvt
        simp at hvt
        rcases hvt with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;>
          exact CsemTCB.ValCasted.int _ _ _ _ rfl⟩
  exact := by
    intro m args x hx
    exact ⟨hx.members_lt, hx.seats_lt⟩
  determined := by
    intro m args x x' hx hx'
    have hargs := hx.args_eq.symm.trans hx'.args_eq
    simp only [List.cons.injEq, Val.Vint.injEq, List.nil_eq, and_true] at hargs
    obtain ⟨h1, h2⟩ := hargs
    have e1 : x.members = x'.members := by
      have h := SafeCompCert.CsemDirect.WP.repr_inj_u
        (x := (x.members : Int)) (y := (x'.members : Int))
        ⟨by omega, by have := hx.members_lt; omega⟩
        ⟨by omega, by have := hx'.members_lt; omega⟩ h1
      omega
    have e2 : x.seats = x'.seats := by
      have h := SafeCompCert.CsemDirect.WP.repr_inj_u
        (x := (x.seats : Int)) (y := (x'.seats : Int))
        ⟨by omega, by have := hx.seats_lt; omega⟩
        ⟨by omega, by have := hx'.seats_lt; omega⟩ h2
      omega
    show (x.members, x.seats) = (x'.members, x'.seats)
    rw [e1, e2]

open SeatLimitCert.Proof in
theorem seats_left_pre_covers :
    CsemTCB.PreCovers SeatLimit.p "seats_left" SeatPre SeatDom seatAbs where
  covers := by
    intro m0 _ d hd
    refine ⟨m0, [.Vint (Wrd.repr 32 d.1), .Vint (Wrd.repr 32 d.2)], ⟨d.1, d.2⟩,
      .refl, ?_, ?_, ⟨rfl, hd.1, hd.2⟩, rfl⟩
    · intro v hv
      simp at hv
      rcases hv with rfl | rfl <;> exact ⟨by simp, trivial⟩
    · exact ⟨58, fdC_seats_left, [SeatLimitSrc.T2, SeatLimitSrc.T2], SeatLimitSrc.T2,
        ccDefault, find_seats_left, findFunct_seats_left, rfl, rfl, by
        intro vt hvt
        simp at hvt
        rcases hvt with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;>
          exact CsemTCB.ValCasted.int _ _ _ _ rfl⟩
  exact := by
    intro m args x hx
    exact ⟨hx.members_lt, hx.seats_lt⟩
  determined := by
    intro m args x x' hx hx'
    have hargs := hx.args_eq.symm.trans hx'.args_eq
    simp only [List.cons.injEq, Val.Vint.injEq, List.nil_eq, and_true] at hargs
    obtain ⟨h1, h2⟩ := hargs
    have e1 : x.members = x'.members := by
      have h := SafeCompCert.CsemDirect.WP.repr_inj_u
        (x := (x.members : Int)) (y := (x'.members : Int))
        ⟨by omega, by have := hx.members_lt; omega⟩
        ⟨by omega, by have := hx'.members_lt; omega⟩ h1
      omega
    have e2 : x.seats = x'.seats := by
      have h := SafeCompCert.CsemDirect.WP.repr_inj_u
        (x := (x.seats : Int)) (y := (x'.seats : Int))
        ⟨by omega, by have := hx.seats_lt; omega⟩
        ⟨by omega, by have := hx'.seats_lt; omega⟩ h2
      omega
    show (x.members, x.seats) = (x'.members, x'.seats)
    rw [e1, e2]

end SeatLimitCert.Witness
