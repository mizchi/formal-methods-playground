#!/usr/bin/env bash
# Native-run check for the seat-limit breeze run: the encoding
# (Run.lean) against the Rust functions (driver.rs over the copied
# lib.rs) on cases.txt. Two native builds: overflow checks on (the
# encoding's ASSERTs model this) and off (release wrapping; agreement
# shows the wrap path is not exercised on these inputs).
# Env: SKILL = path to skills/code-proof in the code-proof checkout.
# Exit 0: every input agreed in both builds; 1: some disagreed;
# 2: toolchain missing / build broke / failed to run.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
skill=${SKILL:?set SKILL to the code-proof skill directory}
command -v rustc >/dev/null || { echo "difftest seat-limit: NOT RUN (no rustc)"; exit 2; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
(cd "$skill/breeze/lean" && DIFFTEST_CASES="$here/cases.txt" lake env lean "$here/Run.lean") > "$tmp/lean" || exit 2
sed 's/ | spec:.*//' "$tmp/lean" > "$tmp/lean.cmp"
grep -c 'post hold' "$tmp/lean" | sed 's/^/lean spec post hold: /'
total=$(grep -vc '^#' "$here/cases.txt")
rc=0
for mode in on off; do
  rustc --edition 2021 -C debug-assertions=$mode -C overflow-checks=$mode \
    -o "$tmp/driver-$mode" "$here/driver.rs" 2>"$tmp/err" \
    || { cat "$tmp/err"; exit 2; }
  "$tmp/driver-$mode" "$here/cases.txt" > "$tmp/native-$mode" 2>/dev/null
  "$skill/breeze/bin/difftest-compare" "lib.rs overflow-checks=$mode" \
    "$tmp/native-$mode" "$tmp/lean.cmp" "$total" \
    "native faults observable: panics (overflow checks $mode)" || rc=$?
done
exit $rc
