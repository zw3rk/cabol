#!/usr/bin/env bash
# Self-test for scripts/run_lake_timeout.sh (no Lake required).
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
WRAP="$SCRIPT_DIR/run_lake_timeout.sh"
test -x "$WRAP"

# Timeout path
set +e
"$WRAP" 1 -- sleep 30
rc=$?
set -e
if [ "$rc" -ne 124 ]; then
  echo "FAIL: expected exit 124 on timeout, got $rc" >&2
  exit 1
fi
echo "ok: timeout → 124"

# Success path
"$WRAP" 5 -- true
echo "ok: success → 0"

# BLASTER_LAKE_TIMEOUT_SECONDS alias
set +e
BLASTER_LAKE_TIMEOUT_SECONDS=1 "$WRAP" -- sleep 30
rc=$?
set -e
if [ "$rc" -ne 124 ]; then
  echo "FAIL: BLASTER_LAKE_TIMEOUT_SECONDS not honored, rc=$rc" >&2
  exit 1
fi
echo "ok: BLASTER_LAKE_TIMEOUT_SECONDS alias"

# Refuse empty command
set +e
"$WRAP" 1 2>/dev/null
rc=$?
set -e
if [ "$rc" -eq 0 ]; then
  echo "FAIL: empty command should fail" >&2
  exit 1
fi
echo "ok: empty command rejected"

echo "✓ run_lake_timeout self-test complete"
