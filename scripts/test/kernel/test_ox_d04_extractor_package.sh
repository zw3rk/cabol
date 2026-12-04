#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
package="$repo_root/lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/official-ledger-extractor"

if ! command -v cabal >/dev/null 2>&1; then
  echo "cabal is required to check the OX-D04 extractor package" >&2
  exit 127
fi

cd -- "$package"
cabal check
