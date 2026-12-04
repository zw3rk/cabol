#!/usr/bin/env bash
# R0 process-containment qualification. This test intentionally uses no Lean,
# Lake, compiler, or generated-code command.
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
WRAP=${WRAP:-"$SCRIPT_DIR/run_descendant_rss_timeout.py"}
PYTHON3=${PYTHON3:-$(command -v python3)}
test -x "$PYTHON3"
test -f "$WRAP"

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/cabol-w10r-resource.XXXXXX")

cleanup() {
  "$PYTHON3" - "$SCRIPT_DIR/fixture_descendant_tree.py" "$tmpdir" <<'PY' || true
import json
import importlib.util
import os
import pathlib
import signal
import subprocess
import sys

root = pathlib.Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("fixture", sys.argv[1])
fixture = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fixture)
root = pathlib.Path(sys.argv[2])
for event_path in root.glob("*.events"):
    for line in event_path.read_text(encoding="utf-8").splitlines():
        try:
            item = json.loads(line)
            pid = int(item["pid"])
            expected = item["identity"]
            alive = fixture.identity(pid) == expected
            if alive and pid != os.getpid():
                try:
                    os.kill(pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
        except (KeyError, ValueError, OSError):
            pass
PY
  rm -rf "$tmpdir"
}
trap cleanup EXIT HUP INT TERM

run_bounded() {
  local seconds=$1
  shift
  "$PYTHON3" -c '
import subprocess, sys
seconds = float(sys.argv[1])
command = sys.argv[2:]
proc = subprocess.Popen(command)
try:
    proc.wait(timeout=seconds)
except subprocess.TimeoutExpired:
    proc.kill()
    proc.wait()
    raise SystemExit(124)
raise SystemExit(proc.returncode)
' "$seconds" "$@"
}

assert_events_gone() {
  local event_path=$1
  shift
  "$PYTHON3" - "$SCRIPT_DIR/fixture_descendant_tree.py" "$event_path" "$@" <<'PY'
import json
import importlib.util
import pathlib
import sys

spec = importlib.util.spec_from_file_location("fixture", sys.argv[1])
fixture = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fixture)
events = {}
event_path = pathlib.Path(sys.argv[2])
for line in event_path.read_text(encoding="utf-8").splitlines():
    item = json.loads(line)
    events[item["role"]] = item
required = set(sys.argv[3:]) or {"root", "escaped-child", "escaped-grandchild"}
assert required <= set(events), events
for role, item in sorted(events.items()):
    alive = fixture.identity(int(item["pid"])) == item["identity"]
    assert not alive, (role, item)
print("independent liveness: all fixture identities gone")
PY
}

assert_schema() {
  "$PYTHON3" - "$1" "$2" <<'PY'
import json
import pathlib
import sys

evidence = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
required = {
    "command", "command_text", "wall_seconds", "rss_bytes", "elapsed_seconds",
    "peak_rss_bytes", "crossing_rss_bytes", "root_pid", "root_identity", "root_pgid",
    "observed_processes", "observed_pgids", "current_in_group_pids", "current_descendant_pids",
    "tracked_live_pids", "escaped_pids", "cleanup_actions", "survivors", "final_liveness",
    "raw_child_status", "outcome", "wrapper_status", "status",
}
assert required <= set(evidence), sorted(required - set(evidence))
assert evidence["outcome"] == sys.argv[2], evidence
assert evidence["wrapper_status"] == sys.argv[2], evidence
print("schema: complete")
PY
}

run_fixture() {
  local mode=$1
  local event="$tmpdir/${mode}.events"
  local evidence="$tmpdir/${mode}.json"
  shift
  run_bounded 8 "$PYTHON3" "$WRAP" --wall-seconds 2 --rss-bytes $((256 * 1024 * 1024)) \
    --evidence "$evidence" --ledger "$tmpdir/${mode}.ledger" -- "$PYTHON3" \
    "$SCRIPT_DIR/fixture_descendant_tree.py" --event "$event" --mode "$mode" --seconds 20 "$@"
  echo "$event $evidence"
}

# Success: a complete schema and no remaining fixture identity.
read success_events success_evidence < <(run_fixture success --seconds 0.15)
assert_schema "$success_evidence" success
assert_events_gone "$success_events" root worker
"$PYTHON3" - "$success_evidence" <<'PY'
import json, pathlib, sys
e = json.loads(pathlib.Path(sys.argv[1]).read_text())
assert e["status"] == 0 and e["raw_child_status"] == 0, e
assert e["observed_processes"] and e["root_pid"] is not None, e
PY

# Command failure preserves the raw child return code and remains distinct.
failure_events="$tmpdir/failure.events"
failure_evidence="$tmpdir/failure.json"
set +e
run_bounded 8 "$PYTHON3" "$WRAP" --wall-seconds 2 --rss-bytes $((256 * 1024 * 1024)) \
  --evidence "$failure_evidence" --ledger "$tmpdir/failure.ledger" -- "$PYTHON3" \
  "$SCRIPT_DIR/fixture_descendant_tree.py" --event "$failure_events" --mode failure --seconds 0.15
failure_rc=$?
set -e
[ "$failure_rc" -eq 1 ]
assert_schema "$failure_evidence" command_failure
assert_events_gone "$failure_events" root worker
"$PYTHON3" - "$failure_evidence" <<'PY'
import json, pathlib, sys
e = json.loads(pathlib.Path(sys.argv[1]).read_text())
assert e["raw_child_status"] == 23, e
PY

# Escaped process group: classify and independently verify root/child/grandchild cleanup.
for repeat in 1 2; do
  escaped_events="$tmpdir/escaped-$repeat.events"
  escaped_evidence="$tmpdir/escaped-$repeat.json"
  set +e
  run_bounded 8 "$PYTHON3" "$WRAP" --wall-seconds 2 --rss-bytes $((256 * 1024 * 1024)) \
    --evidence "$escaped_evidence" --ledger "$tmpdir/escaped-$repeat.ledger" -- "$PYTHON3" \
    "$SCRIPT_DIR/fixture_descendant_tree.py" --event "$escaped_events" --mode escaped --seconds 20
  escaped_rc=$?
  set -e
  [ "$escaped_rc" -eq 124 ]
  assert_schema "$escaped_evidence" timeout
  assert_events_gone "$escaped_events"
  "$PYTHON3" - "$escaped_evidence" "$escaped_events" <<'PY'
import json, pathlib, sys
e = json.loads(pathlib.Path(sys.argv[1]).read_text())
events = {}
for line in pathlib.Path(sys.argv[2]).read_text().splitlines():
    item = json.loads(line)
    events[item["role"]] = item
assert set(events) >= {"root", "escaped-child", "escaped-grandchild"}, events
assert {events["escaped-child"]["pid"], events["escaped-grandchild"]["pid"]} <= set(e["escaped_pids"]), e
assert events["root"]["pgid"] != events["escaped-child"]["pgid"], events
assert events["root"]["pgid"] != events["escaped-grandchild"]["pgid"], events
assert e["root_pid"] == events["root"]["pid"] and e["root_pgid"] == events["root"]["pgid"], e
assert e["observed_pgids"], e
assert e["cleanup_actions"] and not e["survivors"], e
PY
done

# Injected post-launch monitor failure must clean the complete tree in finally.
for repeat in 1 2; do
  inject_events="$tmpdir/inject-$repeat.events"
  inject_evidence="$tmpdir/inject-$repeat.json"
  set +e
  RUN_DESCENDANT_RSS_TIMEOUT_INJECT=after_tree_alive run_bounded 8 "$PYTHON3" "$WRAP" \
    --wall-seconds 2 --rss-bytes $((256 * 1024 * 1024)) --evidence "$inject_evidence" \
    --ledger "$tmpdir/inject-$repeat.ledger" -- "$PYTHON3" "$SCRIPT_DIR/fixture_descendant_tree.py" \
    --event "$inject_events" --mode inject --seconds 20
  inject_rc=$?
  set -e
  [ "$inject_rc" -eq 126 ]
  assert_schema "$inject_evidence" wrapper_supervision_failure
  assert_events_gone "$inject_events"
  "$PYTHON3" - "$inject_evidence" <<'PY'
import json, pathlib, sys
e = json.loads(pathlib.Path(sys.argv[1]).read_text())
assert e["survivors"] == [], e
assert any("injected" in action for action in e["cleanup_actions"]), e
assert len(e["escaped_pids"]) >= 2, e
PY
done

# Aggregate RSS counts parent plus child rather than only the root.
rss_events="$tmpdir/rss.events"
rss_evidence="$tmpdir/rss.json"
set +e
run_bounded 8 "$PYTHON3" "$WRAP" --wall-seconds 2 --rss-bytes $((50 * 1024 * 1024)) \
  --evidence "$rss_evidence" --ledger "$tmpdir/rss.ledger" -- "$PYTHON3" \
  "$SCRIPT_DIR/fixture_descendant_tree.py" --event "$rss_events" --mode rss --seconds 20 --megabytes 8
rss_rc=$?
set -e
[ "$rss_rc" -eq 125 ]
assert_schema "$rss_evidence" rss_breach
assert_events_gone "$rss_events" root worker
"$PYTHON3" - "$rss_evidence" <<'PY'
import json, pathlib, sys
e = json.loads(pathlib.Path(sys.argv[1]).read_text())
assert e["peak_process_count"] >= 2, e
assert e["peak_rss_bytes"] > e["rss_bytes"], e
assert not e["survivors"], e
PY

# Malformed executable records atomically before launch and has no phantom PID.
bad_evidence="$tmpdir/bad.json"
bad_ledger="$tmpdir/bad.ledger"
set +e
run_bounded 8 "$PYTHON3" "$WRAP" --wall-seconds 2 --rss-bytes $((256 * 1024 * 1024)) \
  --evidence "$bad_evidence" --ledger "$bad_ledger" -- "$tmpdir/no-such-executable"
bad_rc=$?
set -e
[ "$bad_rc" -eq 126 ]
assert_schema "$bad_evidence" pre_launch_failure
"$PYTHON3" - "$bad_evidence" "$bad_ledger" <<'PY'
import json, pathlib, sys
e = json.loads(pathlib.Path(sys.argv[1]).read_text())
ledger = json.loads(pathlib.Path(sys.argv[2]).read_text().splitlines()[0])
assert e["root_pid"] is None and e["raw_child_status"] is None, e
assert ledger["recorded_before_launch"] is True, ledger
PY

# Ledger failure prevents launch and still emits a distinct evidence record.
ledger_blocker="$tmpdir/not-a-directory"
printf blocker > "$ledger_blocker"
ledger_fail_evidence="$tmpdir/ledger-failure.json"
ledger_fail_events="$tmpdir/ledger-failure.events"
set +e
run_bounded 8 "$PYTHON3" "$WRAP" --wall-seconds 2 --rss-bytes $((256 * 1024 * 1024)) \
  --evidence "$ledger_fail_evidence" --ledger "$ledger_blocker/ledger.jsonl" -- "$PYTHON3" \
  "$SCRIPT_DIR/fixture_descendant_tree.py" --event "$ledger_fail_events" --mode escaped --seconds 20
ledger_fail_rc=$?
set -e
[ "$ledger_fail_rc" -eq 126 ]
assert_schema "$ledger_fail_evidence" ledger_failure
[ ! -e "$ledger_fail_events" ]

# Classification must reject a PID reused with a different identity.
"$PYTHON3" - "$WRAP" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("wrapper", sys.argv[1])
wrapper = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = wrapper
spec.loader.exec_module(wrapper)
old = wrapper.Proc(91, 1, 91, 10, "old", "old")
new = wrapper.Proc(91, 1, 91, 10, "new", "new")
assert wrapper.tracked_live_processes({91: new}, {91: "old"}) == {}
assert wrapper.classify_processes({91: new}, {91: "old"}, 91) == (set(), set(), set(), set())
root = wrapper.Proc(10, 1, 10, 10, "root", "root")
child = wrapper.Proc(11, 10, 10, 10, "child", "child")
escapee = wrapper.Proc(12, 10, 12, 10, "escape", "escape")
classified = wrapper.classify_processes(
    {10: root, 11: child, 12: escapee},
    {10: "root", 11: "child", 12: "escape"},
    10,
)
assert classified == ({10, 11}, {11, 12}, {10, 11, 12}, {12}), classified
print("identity mismatch: reused PID rejected")
PY

echo "✓ run_descendant_rss_timeout R0 qualification complete"
