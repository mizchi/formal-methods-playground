#!/usr/bin/env bash
# Compile the kernel with the pinned tsc, append exports to the emitted JS
# (the kernel itself has no exports: modules are outside the TS slice),
# then run the equivalence difftest against monet's original quantiles.
set -euo pipefail
cd "$(dirname "$0")/.."
LEANSEM_TS="${LEANSEM_TS:-$HOME/.cache/code-proof-flight-deps}"
LEANSEM_NODE="${LEANSEM_NODE:-$HOME/.cache/code-proof-flight-deps/node-v24.21.0-linux-x64/bin/node}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$LEANSEM_NODE" "$LEANSEM_TS/node_modules/typescript/bin/tsc" quantiles-kernel.ts \
  --strict --target ES2022 --module commonjs --lib es2022 \
  --noUncheckedIndexedAccess --outDir "$tmp"
cat >> "$tmp/quantiles-kernel.js" <<'EOF'
module.exports = { p50Index, p90Index, p50, p90, quantilesKernel };
EOF
"$LEANSEM_NODE" difftest/equivalence.mjs "$tmp/quantiles-kernel.js"
