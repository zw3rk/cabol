#!/usr/bin/env bash
# Prove that shared Blaster workspace locks recover and clean up safely.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
RUNNER="$REPO_ROOT/scripts/run_blaster_manifest.sh"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/cabol-blaster-lock.XXXXXX")
signal_pid=""
fake_pgid=""
cleanup() {
  if [ -n "$fake_pgid" ]; then
    kill -TERM -- "-$fake_pgid" 2>/dev/null || true
  elif [ -n "$signal_pid" ]; then
    kill -TERM -- "-$signal_pid" 2>/dev/null || true
  fi
  [ -z "$signal_pid" ] || wait "$signal_pid" 2>/dev/null || true
  rm -rf -- "$tmpdir"
}
trap cleanup EXIT

project="$tmpdir/project"
mkdir -p "$project/CabolBlaster"

cat > "$project/manifest.json" <<'JSON'
{
  "lean": {
    "rootTarget": "CabolBlaster",
    "buildTargets": ["CabolBlaster.Spec"]
  }
}
JSON

cat > "$project/lakefile.lean" <<'LEAN'
import Lake
open Lake DSL
package «cabol_blaster_lock_test» where
@[default_target] lean_lib «CabolBlaster» where
LEAN

cat > "$project/CabolBlaster/Spec.lean" <<'LEAN'
def lockTest : Bool := true
LEAN

fake_lake="$tmpdir/fake-lake"
cat > "$fake_lake" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [ "${1:-}" = "update" ]; then
  exit 0
fi
if [ "${FAKE_LAKE_BLOCK:-0}" = "1" ]; then
  pgid=$(ps -o pgid= -p $$ | tr -d '[:space:]')
  sleep 300 &
  child_pid=$!
  printf '%s %s %s\n' "$$" "$pgid" "$child_pid" > "$FAKE_LAKE_READY"
  trap 'exit 143' TERM
  trap 'exit 130' INT
  wait "$child_pid"
fi
exit 0
SH
chmod +x "$fake_lake"

cache="$tmpdir/cache"
env \
  BLASTER_LAKE_WORKSPACE_CACHE="$cache" \
  BLASTER_LAKE_TIMEOUT_SECONDS=30 \
  LAKE="$fake_lake" \
  "$RUNNER" "$project" CabolBlaster.Spec >/dev/null 2>&1

workspace=$(find "$cache" -mindepth 1 -maxdepth 1 -type d \
  -name 'ws-*' ! -name '*.lock' -print)
[ -n "$workspace" ] || fail "initial run did not create a shared workspace"
[ "$(printf '%s\n' "$workspace" | wc -l | tr -d '[:space:]')" = "1" ] ||
  fail "initial run created more than one shared workspace"

lockdir="$workspace.lock"
mkdir "$lockdir"
printf '%s\n' 2147483647 > "$lockdir/owner"

stale_status=0
timeout 5 env \
  BLASTER_LAKE_WORKSPACE_CACHE="$cache" \
  BLASTER_LAKE_TIMEOUT_SECONDS=30 \
  LAKE="$fake_lake" \
  "$RUNNER" "$project" CabolBlaster.Spec \
  >"$tmpdir/stale.out" 2>&1 || stale_status=$?
if [ "$stale_status" -ne 0 ]; then
  cat "$tmpdir/stale.out" >&2
  fail "runner did not recover a workspace lock owned by a dead process (exit $stale_status)"
fi
[ ! -e "$lockdir" ] || fail "recovered workspace lock remained after success"

mkdir "$lockdir"
touch -t 200001010000 "$lockdir"
ownerless_status=0
timeout 5 env \
  BLASTER_LAKE_WORKSPACE_CACHE="$cache" \
  BLASTER_LAKE_TIMEOUT_SECONDS=30 \
  LAKE="$fake_lake" \
  "$RUNNER" "$project" CabolBlaster.Spec \
  >"$tmpdir/ownerless.out" 2>&1 || ownerless_status=$?
if [ "$ownerless_status" -ne 0 ]; then
  cat "$tmpdir/ownerless.out" >&2
  fail "runner did not recover an old ownerless workspace lock (exit $ownerless_status)"
fi
[ ! -e "$lockdir" ] || fail "ownerless workspace lock remained after success"

timeout_cache="$tmpdir/timeout-cache"
timeout_ready="$tmpdir/fake-lake-timeout.ready"
timeout_status=0
BLASTER_LAKE_WORKSPACE_CACHE="$timeout_cache" \
BLASTER_LAKE_TIMEOUT_SECONDS=1 \
FAKE_LAKE_BLOCK=1 \
FAKE_LAKE_READY="$timeout_ready" \
LAKE="$fake_lake" \
python3 -c \
  'import os, sys; os.setsid(); os.execv(sys.argv[1], sys.argv[1:])' \
  "$RUNNER" "$project" CabolBlaster.Spec \
  >"$tmpdir/timeout.out" 2>&1 || timeout_status=$?
[ "$timeout_status" -eq 124 ] || {
  cat "$tmpdir/timeout.out" >&2
  fail "runner returned $timeout_status instead of 124 on Lake timeout"
}
[ -s "$timeout_ready" ] || fail "timed Lake command did not start"
read -r _ fake_pgid timeout_child_pid < "$timeout_ready"
for _ in $(seq 1 30); do
  kill -0 "$timeout_child_pid" 2>/dev/null || break
  sleep 0.1
done
if kill -0 "$timeout_child_pid" 2>/dev/null; then
  fail "Lake timeout left grandchild $timeout_child_pid alive"
fi
fake_pgid=""
timeout_lock=$(find "$timeout_cache" -mindepth 1 -maxdepth 1 -type d \
  -name 'ws-*.lock' -print)
[ -z "$timeout_lock" ] || fail "workspace lock remained after Lake timeout"

signal_cache="$tmpdir/signal-cache"
ready="$tmpdir/fake-lake.ready"
BLASTER_LAKE_WORKSPACE_CACHE="$signal_cache" \
BLASTER_LAKE_TIMEOUT_SECONDS=30 \
FAKE_LAKE_BLOCK=1 \
FAKE_LAKE_READY="$ready" \
LAKE="$fake_lake" \
python3 -c \
  'import os, sys; os.setsid(); os.execv(sys.argv[1], sys.argv[1:])' \
  "$RUNNER" "$project" CabolBlaster.Spec \
  >"$tmpdir/signal.out" 2>&1 &
signal_pid=$!

for _ in $(seq 1 100); do
  [ -s "$ready" ] && break
  kill -0 "$signal_pid" 2>/dev/null || break
  sleep 0.1
done
[ -s "$ready" ] || fail "blocking fake Lake command did not start"
read -r _ fake_pgid signal_child_pid < "$ready"

signal_lock=$(find "$signal_cache" -mindepth 1 -maxdepth 1 -type d \
  -name 'ws-*.lock' -print)
[ -n "$signal_lock" ] || fail "runner did not hold the shared-workspace lock"

kill -TERM -- "-$signal_pid"
for _ in $(seq 1 50); do
  kill -0 "$signal_pid" 2>/dev/null || break
  sleep 0.1
done
if kill -0 "$signal_pid" 2>/dev/null; then
  cat "$tmpdir/signal.out" >&2
  fail "runner did not terminate its bounded Lake child after SIGTERM"
fi

signal_status=0
wait "$signal_pid" || signal_status=$?
signal_pid=""
case "$signal_status" in
  130|143) ;;
  *) fail "runner returned unexpected signal status $signal_status" ;;
esac
for _ in $(seq 1 30); do
  kill -0 "$signal_child_pid" 2>/dev/null || break
  sleep 0.1
done
if kill -0 "$signal_child_pid" 2>/dev/null; then
  fail "outer SIGTERM left Lake grandchild $signal_child_pid alive"
fi
fake_pgid=""
[ ! -e "$signal_lock" ] || fail "workspace lock remained after SIGTERM"

echo "Blaster shared-workspace lock recovery and signal cleanup passed."
