# TRUST

| Item | Where it lives | What a reviewer checks | Evidence besides review | Status |
|---|---|---|---|---|
| Pinned statement | pinned/Pinned/Challenge.lean | correspondence with the approved property set (ruling D1) and Pre | comparator replay (no-sandbox deviation, see REPORT), witnesses, safety companion inside the .ok equality | agent-reviewed |
| Kernel extraction | quantiles-kernel.ts vs monet src/ci/contracts.ts:107 @ 37b12a3 | index formulas are the original's ceil forms; sorted-input assumption is explicit | equivalence difftest 270/270 + index formula lengths 1-2000 (difftest/run-equivalence.sh); empty-input divergence recorded | agent-reviewed |
| Sorting bridge | difftest/equivalence.mjs (harness sorts, kernel selects) | shipped code sorts with numeric comparator; kernel assumes sorted | difftest agreement incl. shuffled/duplicate/reverse inputs; not a proof of sort | agent-reviewed |
| Semantics rules used | skill semantics @ cfc4616 (PINS: semantics 421fcfbb04e8), Languages/JavaScript + TypeScript | rules reached: bin lt/add, decl/assign/block/while/ret, length, index, call, mkArr, callFunc, sigOk, mkNum/isSafe, deref | TS/JS conformance corpora shipped with the skill (not re-run in full); difftest 17 cases agree | agent-reviewed |
| Used-subset check | check.sh used-subset step | TS/JS slices have no rule-coverage data | step reports N/A with reason; reached rules listed above by hand | unreviewed |
| Library models | none used (Math.min not used) | n/a | n/a | agent-reviewed |
| Frontend and parser | Languages/TypeScript/Frontend/ts2lhl.py, tsc 7.0.2 sha256-checked, Acorn 8.19.0 | fail-closed classification (FEATURES.md), type erasure emit | translation lockfile diff in check.sh; difftest vs pinned Node | agent-reviewed |
| Trusted suite | none shipped for TS/JS first slices (test262/TS conformance pinned only) | selection would need owner approval | lang_gates skips by name upstream; not run here | unreviewed |
| Reference implementation pin | oracle/oracle.overlay.toml | tsc 7.0.2 + Node 24.21.0 exactly as oracle.toml; host node not used | binary sha256 matches oracle.toml; frontend checks tsc hash per run | agent-reviewed |
| Environment contracts | none (no callees outside kernel, no state, no I/O) | n/a | survey in NOTES.md | agent-reviewed |
| Checkers / enforced conditions | audit.sh, comparator, check.sh | sorry/axiom scan, statement equality | AUDIT OK; comparator "Your solution is okay!" (no-sandbox) | agent-reviewed |
| Input enforcement | Pre in Props/Quantiles.lean | Pre is a hypothesis: nonempty, sorted, safe integers, length <= 100000; float elements and empty input outside claim | witness theorems; equivalence difftest boundary cases; empty divergence recorded | unreviewed |
| Memory guard deviation | check.sh mg() | memguard user scope unavailable on this VM; heavy steps run under systemd system scope MemoryMax=4G with MEMGUARD_HELD=1 | preflight STOP recorded in NOTES.md/REPORT.md | agent-reviewed |
| Comparator sandbox deviation | check.sh comparator step | bwrap cannot mount proc in this VM; lake comparator run with --inadvisably-no-sandbox on own code | kernel replay + statement compare still performed | agent-reviewed |
