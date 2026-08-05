#!/usr/bin/env bash
# Run a lake (or any) command under a hard wall-clock timeout.
#
# Why: bare `lake build CabolBlaster.Theorems` can thrash Lean/SMT for hours
# with no log progress (bank-04 hang 2026-08-05). Product paths already use
# BLASTER_LAKE_TIMEOUT_SECONDS via run_blaster_manifest.sh; this wrapper is
# for ad-hoc SCRATCH workdir builds agents launch outside that runner.
#
# Usage:
#   scripts/run_lake_timeout.sh [SECONDS] -- lake build CabolBlaster.Theorems
#   scripts/run_lake_timeout.sh 600 -- lake env lean CabolBlaster/Foo.lean
#   CABOL_LAKE_TIMEOUT_SECONDS=900 scripts/run_lake_timeout.sh -- lake build …
#
# Defaults: 900s (15 min). Exit 124 on timeout (same as GNU timeout).
# Never use `| tail` as the only progress sink — it hides live output until exit.
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

# Prefer explicit CABOL_*; fall back to product BLASTER_LAKE_TIMEOUT_SECONDS; else 900.
secs="${CABOL_LAKE_TIMEOUT_SECONDS:-${BLASTER_LAKE_TIMEOUT_SECONDS:-900}}"
if [[ "${1:-}" =~ ^[0-9]+$ ]]; then
  secs=$1
  shift
fi
if [[ "${1:-}" == "--" ]]; then
  shift
fi
if [[ $# -lt 1 ]]; then
  echo "usage: $0 [SECONDS] -- <command> [args...]" >&2
  echo "  default SECONDS=$secs" >&2
  echo "  override: CABOL_LAKE_TIMEOUT_SECONDS or BLASTER_LAKE_TIMEOUT_SECONDS" >&2
  exit 2
fi

TIMEOUT_BIN=$(command -v timeout 2>/dev/null || true)
if [[ -z "$TIMEOUT_BIN" ]]; then
  echo "ERROR: timeout(1) not found; refusing unbounded lake/lean" >&2
  echo "Install coreutils timeout or set PATH (nix develop provides it)." >&2
  exit 1
fi

echo "[run_lake_timeout] wall=${secs}s cmd: $*" >&2
set +e
"$TIMEOUT_BIN" --signal=TERM --kill-after=30 "${secs}s" "$@"
rc=$?
set -e
if [[ $rc -eq 124 ]]; then
  echo "[run_lake_timeout] TIMED OUT after ${secs}s: $*" >&2
  exit 124
fi
if [[ $rc -eq 137 ]]; then
  echo "[run_lake_timeout] KILLED after grace (was hung past TERM): $*" >&2
  exit 124
fi
exit "$rc"
