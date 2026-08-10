#!/usr/bin/env bash
# B-T0-R3 bounded source and fixture harness.

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
RUNTIME="$REPO_ROOT/.blaster-lake-cache/bank09-t0-r3-runtime"
WORKSPACE=${BLASTER_CEK_PREFIX_TEST_WORKSPACE:-$REPO_ROOT/.blaster-lake-cache/bank09-t0-r3-test-workspace-frozen}

usage() { echo "usage: $0 --charged SLOT [--barrier PATH]" >&2; }
slot=""
barrier=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --charged) slot=${2:-}; shift 2 ;;
    --barrier) barrier=${2:-}; shift 2 ;;
    *) usage; exit 2 ;;
  esac
done
[ -n "$slot" ] || { usage; exit 2; }

case "$slot" in
  s1-red|s1-green|s1-matrix|s1-repair|s2-overlay-red|s2-compile-red|s2-overlay-green|s2-compile-green|s3-red|s3-green|s3-negative-a|s3-negative-b|s3-concurrent-a|s3-concurrent-b) ;;
  *) echo "unlisted charged slot: $slot" >&2; exit 2 ;;
esac

mkdir -p "$RUNTIME/ledger" "$RUNTIME/$slot"
command_line=""
case "$slot" in
  s1-*) command_line="$SCRIPT_DIR/run_lake_timeout.sh 110 -- lake env lean $SCRIPT_DIR/cabol_prefix_obs.lean.fragment" ;;
  s2-overlay-red) command_line="/usr/bin/python3 $SCRIPT_DIR/blaster_cek_prefix_overlay.py --phase core-only" ;;
  s2-compile-red|s2-overlay-green|s2-compile-green|s3-*) command_line="$SCRIPT_DIR/run_lake_timeout.sh 110 -- lake env lean $RUNTIME/s2-green/PreProcess.lean" ;;
esac
printf 'expanded invocation: %s\n' "$command_line"

record="$RUNTIME/ledger/$slot.json"
if [ -e "$record" ]; then
  echo "duplicate charged slot: $slot" >&2
  exit 2
fi
tmp="$record.$$.tmp"
python3 - "$tmp" "$slot" "$command_line" "$WORKSPACE" <<'PY'
import json
import sys
from datetime import datetime, timezone

path, slot, command, workspace = sys.argv[1:]
with open(path, "x", encoding="utf-8") as handle:
    json.dump({"schema": "cabol-prefix-ledger-v1", "slot": slot,
               "command": command, "workspace": workspace,
               "chargeCount": 1, "launched": False,
               "prelaunchUtc": datetime.now(timezone.utc).isoformat()}, handle,
              sort_keys=True, separators=(",", ":"))
PY
mv "$tmp" "$record"

if [ "$slot" = "s2-overlay-red" ] || [ "$slot" = "s2-overlay-green" ]; then
  echo "overlay generation is not launched by this harness until the source red exists" >&2
  exit 3
fi

if [ "$slot" = "s1-green" ] || [ "$slot" = "s1-repair" ]; then
  python3 - "$record" <<'PY'
import json
import sys
path = sys.argv[1]
value = json.load(open(path, encoding="utf-8"))
value["launched"] = True
with open(path, "w", encoding="utf-8") as handle:
    json.dump(value, handle, sort_keys=True, separators=(",", ":"))
PY
  set +e
  (cd "$WORKSPACE" && "$SCRIPT_DIR/run_lake_timeout.sh" 110 -- lake env lean "$SCRIPT_DIR/cabol_prefix_obs.lean.fragment")
  status=$?
  set -e
  python3 - "$record" "$status" <<'PY'
import json
import sys
path, status = sys.argv[1:]
value = json.load(open(path, encoding="utf-8"))
value.update({"exit": int(status), "status": "passed" if status == "0" else "failed"})
with open(path, "w", encoding="utf-8") as handle:
    json.dump(value, handle, sort_keys=True, separators=(",", ":"))
PY
  exit "$status"
fi

echo "slot reserved: $slot"
