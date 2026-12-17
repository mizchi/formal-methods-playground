#!/usr/bin/env bash
# Native replay of the <= variant witness under the pinned oracle:
# tsc 7.0.2 emit + Node 24.21.0, both from $LEANSEM_TS / $LEANSEM_NODE
# (defaults match check.sh). Exit 42 = bug reproduced (variant only).
set -euo pipefail
cd "$(dirname "$0")"
deps="${LEANSEM_TS:-$HOME/.cache/code-proof-flight-deps}"
node="${LEANSEM_NODE:-$deps/node-v24.21.0-linux-x64/bin/node}"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
"$node" "$deps/node_modules/typescript/bin/tsc" seat-limit-variant.ts \
  --strict --target ES2022 --module commonjs --lib es2022 --outDir "$out"
cat >> "$out/seat-limit-variant.js" <<'JS'
const got = reserveSeat(1, 1);
console.log("reserveSeat(1,1) =", got, "(spec: -1)");
process.exit(got === 2 ? 42 : 0);
JS
set +e
"$node" "$out/seat-limit-variant.js"
rc=$?
set -e
echo "replay exit: $rc (42 = reproduced)"
exit "$rc"
