#!/usr/bin/env bash
# Run from the repository root; installed tests themselves use a temporary cwd.
set -euo pipefail
runtime_node=node
if [[ $# -eq 1 ]]; then
  runtime_root="$1/share/cabol/midnight"
  runtime_node="$runtime_root/node"
fi
"$runtime_node" --test test/midnight_product/installed/*.test.mjs
if [[ $# -eq 1 ]]; then
  "$1/bin/cabol-midnight-runtime" --new-operation-id >/dev/null
  "$runtime_node" test/midnight_product/installed/sdk-smoke.mjs "$runtime_root"
fi
