# TRUST

| Item | Where it lives | What a reviewer checks | Evidence besides review | Status |
|---|---|---|---|---|
| Pinned statements | pinned/Pinned/Challenge.lean | correspondence with the Phase 0-2 property set and the safe-integer Pre (ruling D1) | comparator replay (no-sandbox deviation, see REPORT), witnesses, safety companions inside the .ok equalities | agent-reviewed |
| Semantics rules used | skill semantics @ cfc4616 (PINS: semantics 421fcfbb04e8), Languages/JavaScript + TypeScript | the rules reached: bin lt/add/sub, un neg, ite, ret, callFunc, sigOk, mkNum/isSafe, deref | TS/JS conformance corpora shipped with the skill (not re-run in full here); difftest cases in difftest/ | agent-reviewed |
| Used-subset check | check.sh used-subset step | TS/JS slices have no rule-coverage data | step reports N/A with reason; reached rules listed above by hand | unreviewed |
| Library models | none used (Math.min not used) | n/a | n/a | agent-reviewed |
| Frontend and parser | Languages/TypeScript/Frontend/ts2lhl.py, tsc 7.0.2 sha256-checked, Acorn 8.19.0 | fail-closed classification (FEATURES.md), type erasure emit | translation lockfile diff in check.sh; difftest vs pinned Node | agent-reviewed |
| Trusted suite | none shipped for TS/JS first slices (test262/TS conformance pinned only) | selection would need owner approval | lang_gates skips by name upstream; not run here | unreviewed |
| Reference implementation pin | oracle/oracle.overlay.toml | tsc 7.0.2 + Node 24.21.0 exactly as oracle.toml; host node 24.22.1 not used | binary sha256 matches oracle.toml; frontend checks tsc hash per run | agent-reviewed |
| Environment contracts | none (no callees, no state, no I/O) | n/a | survey in NOTES.md | agent-reviewed |
| Checkers / enforced conditions | audit.sh, comparator, check.sh | sorry/axiom scan, statement equality | AUDIT OK; comparator "Your solution is okay!" (no-sandbox) | agent-reviewed |
| Input enforcement | Pre in Props/SeatLimit.lean | Pre is a hypothesis, not enforced by the TS code; callers must supply safe nonnegative integers with members+1 safe | witness theorems; difftest boundary cases incl. MAX_SAFE | unreviewed |
| Memory guard deviation | check.sh mg() | memguard user scope unavailable on this VM; heavy steps run under systemd system scope MemoryMax=4G with MEMGUARD_HELD=1 | preflight STOP recorded in NOTES.md/REPORT.md | agent-reviewed |
| Comparator sandbox deviation | check.sh comparator step | bwrap cannot mount proc in this VM; lake comparator run with --inadvisably-no-sandbox on own code | kernel replay + statement compare still performed | agent-reviewed |
