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
solo_pid=""
cleanup() {
  if [ -n "$fake_pgid" ]; then
    kill -TERM -- "-$fake_pgid" 2>/dev/null || true
  elif [ -n "$signal_pid" ]; then
    kill -TERM -- "-$signal_pid" 2>/dev/null || true
  fi
  [ -z "$signal_pid" ] || wait "$signal_pid" 2>/dev/null || true
  if [ -n "$solo_pid" ]; then
    kill -TERM -- "-$solo_pid" 2>/dev/null || true
    wait "$solo_pid" 2>/dev/null || true
  fi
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
if [ "${FAKE_LAKE_CHECK_IMPORT_CACHE:-0}" = "1" ]; then
  test ! -e .lake/build/lib/lean/CabolBlaster/Prepared.olean
  test ! -e .lake/build/lib/lean/CabolBlaster/Prepared.ilean
  test -f .lake/packages/PlutusCore/.lake/build/lib/lean/Unchanged.olean
  test "$(cat artifacts/import.single-cbor.hex)" = "new-cbor"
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

# Import text stays unchanged when only its referenced CBOR changes. A warm
# workspace must discard that generated import, while keeping package objects.
mkdir -p "$project/artifacts" \
  "$workspace/.lake/build/lib/lean/CabolBlaster" \
  "$workspace/.lake/packages/PlutusCore/.lake/build/lib/lean"
printf '%s\n' 'new-cbor' > "$project/artifacts/import.single-cbor.hex"
printf '%s\n' 'stale-script' > "$workspace/.lake/build/lib/lean/CabolBlaster/Prepared.olean"
printf '%s\n' 'stale-script' > "$workspace/.lake/build/lib/lean/CabolBlaster/Prepared.ilean"
printf '%s\n' 'dependency' > "$workspace/.lake/packages/PlutusCore/.lake/build/lib/lean/Unchanged.olean"
timeout 10 env \
  FAKE_LAKE_CHECK_IMPORT_CACHE=1 \
  BLASTER_LAKE_WORKSPACE_CACHE="$cache" \
  BLASTER_LAKE_TIMEOUT_SECONDS=30 \
  LAKE="$fake_lake" \
  "$RUNNER" "$project" CabolBlaster.Spec \
  >"$tmpdir/import-cache.out" 2>&1 || {
    cat "$tmpdir/import-cache.out" >&2
    fail "warm workspace reused a stale script import or removed dependency objects"
  }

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

# DEF-G-10: a signal delivered to the RUNNER PID ALONE (not its process
# group) must be forwarded to the shared-workspace build subshell and the
# subshell reaped BEFORE the lock is released. Pre-fix, the parent's traps
# released the lock immediately while the orphaned subshell kept building
# (its Lake grandchild stayed alive), so a second runner could wipe the
# workspace mid-build.
solo_cache="$tmpdir/solo-cache"
solo_ready="$tmpdir/fake-lake-solo.ready"
BLASTER_LAKE_WORKSPACE_CACHE="$solo_cache" \
BLASTER_LAKE_TIMEOUT_SECONDS=30 \
FAKE_LAKE_BLOCK=1 \
FAKE_LAKE_READY="$solo_ready" \
LAKE="$fake_lake" \
python3 -c \
  'import os, sys; os.setsid(); os.execv(sys.argv[1], sys.argv[1:])' \
  "$RUNNER" "$project" CabolBlaster.Spec \
  >"$tmpdir/solo.out" 2>&1 &
solo_pid=$!

for _ in $(seq 1 100); do
  [ -s "$solo_ready" ] && break
  kill -0 "$solo_pid" 2>/dev/null || break
  sleep 0.1
done
[ -s "$solo_ready" ] || fail "parent-only-kill scenario: blocking fake Lake did not start"
read -r _ solo_fake_pgid solo_child_pid < "$solo_ready"

solo_lock=$(find "$solo_cache" -mindepth 1 -maxdepth 1 -type d \
  -name 'ws-*.lock' -print)
[ -n "$solo_lock" ] || fail "parent-only-kill scenario: runner did not hold the shared-workspace lock"

kill -TERM "$solo_pid"
# The runner must react PROMPTLY: forward the signal to the build subshell
# (own process group), reap it, release the lock, and exit — not sit
# unresponsive until the Lake wall-clock watchdog ends the build.
solo_exited=""
for _ in $(seq 1 100); do
  kill -0 "$solo_pid" 2>/dev/null || { solo_exited=1; break; }
  sleep 0.1
done
[ -n "$solo_exited" ] || {
  kill -TERM -- "-$solo_pid" 2>/dev/null || true
  fail "parent-only SIGTERM: runner stayed unresponsive for the whole build (traps deferred until the subshell finished) instead of forwarding the signal and tearing down promptly"
}
solo_status=0
wait "$solo_pid" || solo_status=$?
solo_pid=""
case "$solo_status" in
  130|143) ;;
  *) fail "parent-only-kill scenario: runner returned unexpected status $solo_status" ;;
esac

# The build subshell's Lake grandchild must have died via the forwarded
# signal; pre-fix it survived as an orphan of the still-running subshell.
for _ in $(seq 1 50); do
  kill -0 "$solo_child_pid" 2>/dev/null || break
  sleep 0.1
done
if kill -0 "$solo_child_pid" 2>/dev/null; then
  fail "parent-only SIGTERM left the build subshell's Lake grandchild alive"
fi
[ ! -e "$solo_lock" ] || fail "parent-only-kill scenario: workspace lock remained after runner exit"

echo "Blaster shared-workspace lock recovery and signal cleanup passed."
