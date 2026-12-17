import SeatLimitCert.Witness

/-!
# Statements of record for `seat_limit.c` (trusted module)

The five cert statements and the four non-vacuity witnesses, restated here so
that the provenance check traverses exactly these types. Proofs live in
`SeatLimitCert.Proof` / `SeatLimitCert.Witness` (not trusted); theorem bodies
are not followed by the provenance traversal.
-/

namespace SeatLimitCert.Statements

theorem reserve_seat_spec : Held.reserve_seat_spec := Proof.reserve_seat_spec

theorem reserve_seat_fun_safe : Held.reserve_seat_fun_safe :=
  Proof.reserve_seat_fun_safe

theorem seats_left_spec : Held.seats_left_spec := Proof.seats_left_spec

theorem seats_left_fun_safe : Held.seats_left_fun_safe := Proof.seats_left_fun_safe

theorem seat_limit_safe : Held.seat_limit_safe := Proof.seat_limit_safe

theorem reserve_seat_pre_reached :
    SafeCompCert.CsemTCB.CSem_fun_pre_reached
      SafeCompCert.CsemDirect.LocalStore.noExt SeatLimit.p "reserve_seat" SeatPre :=
  Witness.reserve_seat_pre_reached

theorem seats_left_pre_reached :
    SafeCompCert.CsemTCB.CSem_fun_pre_reached
      SafeCompCert.CsemDirect.LocalStore.noExt SeatLimit.p "seats_left" SeatPre :=
  Witness.seats_left_pre_reached

theorem reserve_seat_pre_covers :
    SafeCompCert.CsemTCB.PreCovers SeatLimit.p "reserve_seat" SeatPre SeatDom seatAbs :=
  Witness.reserve_seat_pre_covers

theorem seats_left_pre_covers :
    SafeCompCert.CsemTCB.PreCovers SeatLimit.p "seats_left" SeatPre SeatDom seatAbs :=
  Witness.seats_left_pre_covers

end SeatLimitCert.Statements
