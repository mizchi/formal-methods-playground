#!/usr/bin/env bash
# Copyright (c) 2026 Meta Platforms, Inc. and affiliates.
# SPDX-License-Identifier: Apache-2.0
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Project-level gate for a standalone cert-lane verification project (outside proofcert's tree).
# Runs:
#   1. `lake build` (includes any Provenance module running ProvenanceCheck at build time)
#   2. `check_nosorry.py` on every .lean file in this project (no sorry/admit/sorryAx/stop)
#   3. `check_native_decide.py` on this project, with its `native_decide_allow.txt`: the tactic only
#      in the listed PreReached witness modules, exactly as often as listed, no axiom token anywhere
#   4. Axiom check on every theorem listed in statements.txt (only propext, Classical.choice, Quot.sound;
#      a native PreReached witness is not a statements.txt entry: its provenance instance, run by the
#      build in step 1, and step 3 are what check it)
#   5. Kernel replay (`lake env leanchecker`) on every module of this project
#   6. Re-extraction check when extract.conf is present: fails (does not skip) when the extractor,
#      the exporter or the preprocessor (CSYNTAX2SEXP_CPP, default gcc) is missing
set -euo pipefail

cd "$(dirname "$0")"
PROJECT="SeatLimitCert"
PROOFCERT="${PROOFCERT_DIR:-/home/hatch/workspace/research/code-proof-2026-12-17/repos/code-proof/skills/code-proof/proofcert}"

echo "== [1/6] lake build"
lake build

echo "== [2/6] check_nosorry"
nosorry=""
for cand in "$PROOFCERT/verifier/tests/licence/check_nosorry.py" "$PROOFCERT/tools/check_nosorry.py"; do
  [[ -f "$cand" ]] && { nosorry="$cand"; break; }
done
[[ -n "$nosorry" ]] || { echo "FAIL: check_nosorry.py not found under $PROOFCERT" >&2; exit 1; }
lean_files=()
while IFS= read -r f; do lean_files+=("$f"); done < <(find . -path './.lake' -prune -o -name '*.lean' -print | sort)
if [[ ${#lean_files[@]} -gt 0 ]]; then
  python3 -I "$nosorry" "${lean_files[@]}"
  echo "OK: ${#lean_files[@]} .lean file(s) free of sorry/admit"
fi

echo "== [3/6] check_native_decide"
native_gate="$PROOFCERT/verifier/tests/check_native_decide.py"
if [[ ! -f "$native_gate" ]]; then
  # The bundled proofcert (code-proof skill cfc4616) does not ship this script;
  # fall back to the local equivalent implementing the documented semantics.
  native_gate="$PWD/tools/check_native_decide.py"
  echo "NOTE: $PROOFCERT/verifier/tests/check_native_decide.py missing; using local equivalent tools/check_native_decide.py"
fi
[[ -f native_decide_allow.txt ]] || { echo "FAIL: native_decide_allow.txt is missing (an empty list, comments only, is the kernel-only case)" >&2; exit 1; }
python3 -I "$native_gate" "$PWD" --allow "$PWD/native_decide_allow.txt"

echo "== [4/6] axiom check (statements.txt)"
stmts=()
if [[ -f statements.txt ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="$(echo "$line" | xargs)"
    [[ -n "$line" ]] && stmts+=("$line")
  done <statements.txt
fi
if [[ ${#stmts[@]} -eq 0 ]]; then
  echo "NOTE: statements.txt lists no theorems yet"
else
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  {
    echo "import $PROJECT"
    for thm in "${stmts[@]}"; do
      echo "#print axioms $thm"
    done
  } >"$tmp/Axioms.lean"
  ax_out=$(lake env lean "$tmp/Axioms.lean" 2>&1) || {
    echo "$ax_out" >&2
    echo "FAIL: axiom check could not elaborate statements.txt" >&2
    exit 1
  }
  python3 - "$ax_out" "${stmts[@]}" <<'PY'
import re, sys
out = sys.argv[1]
allowed = {"propext", "Classical.choice", "Quot.sound"}
bad = 0
for line in out.splitlines():
    m = re.match(r"'([^']+)' depends on axioms: \[([^\]]*)\]", line.strip())
    if m:
        name, raw = m.group(1), m.group(2).strip()
        axs = {a.strip() for a in raw.split(",") if a.strip()}
        extra = sorted(axs - allowed)
        if extra:
            print(f"FAIL: {name} uses disallowed axioms: {', '.join(extra)}", file=sys.stderr)
            bad += 1
        else:
            print(f"OK: {name} axioms: {sorted(axs)}")
    elif "does not depend on any axioms" in line:
        print(f"OK: {line.strip()}")
if bad:
    sys.exit(1)
PY
fi

echo "== [5/6] kernel replay (leanchecker)"
mods=()
[[ -f "$PROJECT.lean" ]] && mods+=("$PROJECT")
if [[ -d "$PROJECT" ]]; then
  while IFS= read -r f; do
    m="${f#./}"
    m="${m%.lean}"
    mods+=("${m//\//.}")
  done < <(find "./$PROJECT" -name '*.lean' | sort)
fi
if [[ ${#mods[@]} -eq 0 ]]; then
  echo "FAIL: no project modules found for $PROJECT" >&2
  exit 1
fi
for m in "${mods[@]}"; do
  lake env leanchecker "$m"
done
echo "OK: kernel replayed ${#mods[@]} module(s)"

echo "== [6/6] re-extraction check"
if [[ -f extract.conf ]]; then
  # extract.conf present: the check is required; a missing tool fails the gate instead of skipping it.
  extractor="$PROOFCERT/verifier/tools/csem-extract.sh"
  rust_bin="$PROOFCERT/compcert-port/tools/csyntax2sexp-rs/target/release/csyntax2sexp-rs"
  [[ -x "$extractor" ]] || { echo "FAIL: extract.conf present but $extractor not found or not executable (set PROOFCERT_DIR)" >&2; exit 1; }
  if [[ -n "${CSYNTAX2SEXP_LGPL:-}" ]]; then
    # the OCaml exporter runs gcc itself (CSYNTAX2SEXP_CPP applies to the Rust exporter only)
    [[ -x "$CSYNTAX2SEXP_LGPL" ]] || { echo "FAIL: CSYNTAX2SEXP_LGPL=$CSYNTAX2SEXP_LGPL is not executable" >&2; exit 1; }
    cpp=gcc
  else
    cpp="${CSYNTAX2SEXP_CPP:-gcc}"
    [[ -x "$rust_bin" ]] || command -v cargo >/dev/null ||
      { echo "FAIL: extract.conf present but no C exporter: $rust_bin missing and cargo not found (or set CSYNTAX2SEXP_LGPL)" >&2; exit 1; }
  fi
  command -v "$cpp" >/dev/null ||
    { echo "FAIL: extract.conf present but the C preprocessor '$cpp' is not found (set CSYNTAX2SEXP_CPP)" >&2; exit 1; }
  etmp=$(mktemp -d)
  trap 'rm -rf "$etmp" ${tmp:+"$tmp"}' EXIT
  n=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    [[ -n "$(echo "$line" | xargs)" ]] || continue
    read -r cfile mod extra <<<"$line"
    # shellcheck disable=SC2086
    bash "$extractor" --ns "$PROJECT" --out-dir "$etmp" --no-build --prog-module --name-ids $extra "$cfile" "$mod" >/dev/null
    diff -u "$PROJECT/${mod}Src.lean" "$etmp/${mod}Src.lean"
    echo "OK: re-extraction matches $PROJECT/${mod}Src.lean"
    n=$((n + 1))
  done <extract.conf
  [[ $n -gt 0 ]] || echo "NOTE: extract.conf lists no C file"
else
  echo "NOTE: skipped (no extract.conf)"
fi

echo "CERT GATE OK"
