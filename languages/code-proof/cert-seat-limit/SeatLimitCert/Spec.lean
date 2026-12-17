import SeatLimitCert.SeatLimitProg
import SafeCompCert.CsemTCB
import SafeCompCert.CsemTCBNonVacuity
import SafeCompCert.CsemTCBPreCover
import SafeCompCert.CsemDirect.LocalStore.Step

/-!
# Trusted specification of `seat_limit.c` (cert lane, Phase 2 smoke test)

Definitions only. The property set is the one approved for Phases 0-1
(Keal / breeze): for all `unsigned int` inputs, no undefined behaviour;
`reserve_seat` admits (`members + 1`, at most `seats`) exactly when a seat
is free and refuses (`-1`) exactly when full; `seats_left` is the exact
truncated subtraction.

The external-call specification is `LocalStore.noExt`: the program calls
no external function. The bundled proofcert does not ship the
`libcMay_hides` lemma the guide's record step uses, so the canonical
`LibcSpecMay.libcMay` instantiation is not obtained here; the body proofs
are generic in `(S, hS : ExtHides S)` (see `SeatLimitCert.Proof`).
-/

namespace SeatLimitCert

open CompCert SafeCompCert

/-- Logical variables: the two `unsigned int` inputs as naturals. -/
structure SeatVars where
  members : Nat
  seats : Nat

/-- Precondition: both arguments are `unsigned int` values of the logical
variables. Every `uint32` pair is admitted. -/
structure SeatPre (_m : Mem) (args : List Val) (x : SeatVars) : Prop where
  args_eq : args = [.Vint (Wrd.repr 32 x.members), .Vint (Wrd.repr 32 x.seats)]
  members_lt : x.members < 2 ^ 32
  seats_lt : x.seats < 2 ^ 32

/-- Postcondition of `reserve_seat`: no trace, and the exact result:
`members + 1` (hence `≤ seats`) when a seat is free, `-1` (hence
`seats ≤ members`) when full. -/
def ReservePost (x : SeatVars) (_args : List Val) (_m : Mem) (t : Trace) (v : Val)
    (_m' : Mem) : Prop :=
  t = E0 ∧ v = .Vlong (Wrd.repr 64 (if x.members < x.seats then (x.members + 1 : Int) else -1))

/-- Postcondition of `seats_left`: no trace, exact truncated subtraction. -/
def SeatsLeftPost (x : SeatVars) (_args : List Val) (_m : Mem) (t : Trace) (v : Val)
    (_m' : Mem) : Prop :=
  t = E0 ∧ v = .Vint (Wrd.repr 32 (x.seats - x.members : Nat))

/-- The input domain in plain mathematics: all `uint32` pairs. -/
def SeatDom (d : Nat × Nat) : Prop := d.1 < 2 ^ 32 ∧ d.2 < 2 ^ 32

/-- Abstraction of the logical variables. -/
def seatAbs (x : SeatVars) : Nat × Nat := (x.members, x.seats)

/- Held statements of record (proved in `SeatLimitCert.Proof`). -/
namespace Held

abbrev reserve_seat_spec : Prop :=
  CsemTCB.CSem_fun_spec_holds CsemDirect.LocalStore.noExt SeatLimit.p
    "reserve_seat" SeatPre ReservePost

abbrev reserve_seat_fun_safe : Prop :=
  CsemTCB.CSem_fun_safe CsemDirect.LocalStore.noExt SeatLimit.p
    "reserve_seat" SeatPre

abbrev seats_left_spec : Prop :=
  CsemTCB.CSem_fun_spec_holds CsemDirect.LocalStore.noExt SeatLimit.p
    "seats_left" SeatPre SeatsLeftPost

abbrev seats_left_fun_safe : Prop :=
  CsemTCB.CSem_fun_safe CsemDirect.LocalStore.noExt SeatLimit.p
    "seats_left" SeatPre

abbrev seat_limit_safe : Prop :=
  CsemTCB.CSem_safe CsemDirect.LocalStore.noExt SeatLimit.p

end Held

end SeatLimitCert
