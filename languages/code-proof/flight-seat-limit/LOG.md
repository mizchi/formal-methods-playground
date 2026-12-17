# LOG

Add events through `scripts/log.sh . KIND TEXT`: entries look like `YYYY-MM-DD HH:MM [kind] text` and must carry the real time from the clock. The permitted kinds are exactly start, milestone, finding, divergence, checkpoint, decision, blocked, end. Cite the relevant revision, command, and outcome, and mark checks clearly as passed, failed, skipped, or pending. Describe timeouts and resource kills as incomplete checks rather than successful evidence. For status information covering scoped counts, jobs, and recent events, invoke `<skill>/scripts/status.sh .`.
2026-12-17 04:50 [start] project SeatLimitFlight created by init-project.sh
2026-12-17 05:11 [milestone] translation, eq-model proofs, pinned statements, audit OK, comparator accepted (no-sandbox deviation), difftest 14 cases agree, variant refuted+replayed; STATUS 8/8 obligations proved
2026-12-17 05:14 [milestone] check.sh gate in committed artifact dir: all applicable steps passed (56s warm), N/A steps recorded with reasons
