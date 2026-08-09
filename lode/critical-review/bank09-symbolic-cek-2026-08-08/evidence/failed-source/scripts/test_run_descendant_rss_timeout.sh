#!/usr/bin/env bash
# Synthetic process-group/RSS self-test. No Lake or Lean is used here.
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
WRAP="$SCRIPT_DIR/run_descendant_rss_timeout.py"
PYTHON3=${PYTHON3:-$(command -v python3)}
test -x "$WRAP"

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/cabol-w10-rss.XXXXXX")
cleanup() { rm -rf "$tmpdir"; }
trap cleanup EXIT

child_code='import time; payload = bytearray(8 * 1024 * 1024); time.sleep(0.45)'
parent_code='import subprocess, sys, time; c = subprocess.Popen([sys.executable, "-c", sys.argv[1]]); time.sleep(0.45); c.wait()'

high="$tmpdir/high.json"
ledger="$tmpdir/ledger.jsonl"
"$PYTHON3" "$WRAP" --wall-seconds 5 --rss-bytes $((256 * 1024 * 1024)) \
  --evidence "$high" --ledger "$ledger" -- "$PYTHON3" -c "$parent_code" "$child_code"

"$PYTHON3" - "$high" "$ledger" <<'PY'
import json
import pathlib
import sys

evidence = json.loads(pathlib.Path(sys.argv[1]).read_text())
ledger = json.loads(pathlib.Path(sys.argv[2]).read_text().splitlines()[0])
assert evidence["outcome"] == "success", evidence
assert evidence["max_live_processes"] >= 2, evidence
assert len(evidence["peak_pids"]) >= 2, evidence
assert ledger["recorded_before_launch"] is True, ledger
print("ok: parent and child counted under high cap")
PY

low="$tmpdir/low.json"
set +e
"$PYTHON3" "$WRAP" --wall-seconds 5 --rss-bytes $((1024 * 1024)) \
  --evidence "$low" -- "$PYTHON3" -c "$parent_code" "$child_code"
rc=$?
set -e
if [ "$rc" -ne 125 ]; then
  echo "FAIL: expected RSS breach 125, got $rc" >&2
  exit 1
fi

"$PYTHON3" - "$low" "$WRAP" <<'PY'
import json
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(sys.argv[2]).parent))
import run_descendant_rss_timeout as wrapper

evidence = json.loads(pathlib.Path(sys.argv[1]).read_text())
assert evidence["outcome"] == "rss_breach", evidence
assert evidence["crossing_rss_bytes"] > evidence["rss_bytes"], evidence
assert evidence["max_live_processes"] >= 2, evidence
assert len(evidence["peak_pids"]) >= 2, evidence
time.sleep(0.1)
live = wrapper.read_processes()
assert not (set(evidence["peak_pids"]) & set(live)), (evidence, live)
print("ok: low cap breached and private group descendants are gone")
PY

echo "✓ run_descendant_rss_timeout self-test complete"
