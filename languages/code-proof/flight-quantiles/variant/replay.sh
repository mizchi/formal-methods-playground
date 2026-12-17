#!/usr/bin/env bash
# Native replay of the off-by-one variant witness under the pinned
# oracle: tsc 7.0.2 emit + Node 24.21.0. Exit 42 = bug reproduced
# (variant only): p90 of [0,10,...,90] is 90, spec 80.
set -euo pipefail
cd "$(dirname "$0")"
deps="${LEANSEM_TS:-$HOME/.cache/code-proof-flight-deps}"
node="${LEANSEM_NODE:-$deps/node-v24.21.0-linux-x64/bin/node}"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$node" "$deps/node_modules/typescript/bin/tsc" quantiles-kernel-variant.ts \
  --strict --target ES2022 --module commonjs --lib es2022 --outDir "$out"
cat >> "$out/quantiles-kernel-variant.js" <<'JS'
const got = quantilesKernel([0, 10, 20, 30, 40, 50, 60, 70, 80, 90]);
console.log("quantilesKernel([0,10,...,90]) =", JSON.stringify(got), "(spec: [40,80])");
process.exit(got[0] === 40 && got[1] === 90 ? 42 : 0);
JS
set +e
"$node" "$out/quantiles-kernel-variant.js"
rc=$?
set -e
echo "replay exit: $rc (42 = reproduced)"
exit "$rc"
