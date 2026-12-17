import SeatLimitCert.Statements
import SeatLimitCert.SeatLimitNames
import SafeCompCert.CsemTCBMem
import SafeCompCert.CallRun
import SafeCompCert.Testing.ProvenanceCheck

/-!
# Provenance instance for the `seat_limit.c` cert statements

Trusted modules: the Csem vocabulary (`baseTrusted`), the non-vacuity and
pre-cover vocabulary, and `SeatLimitCert.Spec` (definitions only: `SeatVars`,
`SeatPre`, `ReservePost`, `SeatsLeftPost`, `SeatDom`, `seatAbs`, and the held
statement abbreviations). Allowed constants: the extracted program
`SeatLimit.p` / `SeatLimit.mk_ok`. Extra roots: the five statements of record
and the four non-vacuity witnesses. Identifiers were extracted with
`--name-ids` and are checked canonical.
-/

open SafeCompCert.Testing

run_cmd ProvenanceCheck.check {
  trustedModules := ProvenanceCheck.baseTrusted ++
    [`SafeCompCert.CsemTCBNonVacuity, `SafeCompCert.CsemTCBPreCover,
     `SeatLimitCert.Spec, `SeatLimitCert.Statements]
  allowedModule := fun m => m == `SeatLimitCert.SeatLimitSrc
  allowedConsts := ProvenanceCheck.baseAllowedConsts ++
    [(`SeatLimitCert.SeatLimitProg, `SeatLimitCert.SeatLimit.p),
     (`SeatLimitCert.SeatLimitProg, `SeatLimitCert.SeatLimit.mk_ok),
     (`SeatLimitCert.SeatLimitSrc, `SeatLimitCert.SeatLimitSrc.types),
     (`SeatLimitCert.SeatLimitSrc, `SeatLimitCert.SeatLimitSrc.defs),
     (`SeatLimitCert.SeatLimitSrc, `SeatLimitCert.SeatLimitSrc.pub),
     (`SeatLimitCert.SeatLimitSrc, `SeatLimitCert.SeatLimitSrc.mainId),
     (`SafeCompCert.CsemDirect.LocalStore.Step,
      `SafeCompCert.CsemDirect.LocalStore.noExt)]
  namesCanonical := [`SeatLimitCert.SeatLimit]
  asciiTrusted := true
}
