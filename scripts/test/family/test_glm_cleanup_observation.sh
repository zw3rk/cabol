#!/usr/bin/env bash
# Exercise real cleanup helpers and the real launcher's EXIT cleanup with mocks.
set -euo pipefail
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-cleanup-observation.XXXXXX")"
cleanup_observation_test() {
  ec=$?
  trap - EXIT
  if test "$ec" -ne 0 || test "${GLM_TEST_KEEP_WORKDIR:-0}" = 1; then
    echo "kept cleanup observation workdir: $workdir" >&2
  else
    rm -rf -- "$workdir"
  fi
  exit "$ec"
}
trap cleanup_observation_test EXIT
"$BASH" "$repo_root/scripts/test/family/fixtures/mock_cleanup_observation.sh" \
  "$repo_root" "$workdir" >"$workdir/helpers.log" 2>&1
# Extract, rather than duplicate, the shipped test driver's cleanup action.
sed -n '/^cleanup() {/,/^}/p' \
  "$repo_root/scripts/test/family/test_glm_four_launchers.sh" >"$workdir/cleanup.sh"
test -s "$workdir/cleanup.sh"
cat >"$workdir/caller.sh" <<'SH'
set -euo pipefail
source "$1/scripts/test/family/glm_test_process_cleanup.sh"
source "$2"
mode="$3"
workdir="$4"
mock_piddir="$workdir/pids"
mkdir -p "$mock_piddir"
printf '%s\n' 99999991 >"$mock_piddir/fixture.pid"
glm_test_cleanup_init
GLM_TEST_CLEANUP_PIDS=(99999991)
GLM_TEST_CLEANUP_PGIDS=(99999991)
GLM_TEST_CLEANUP_STARTED=('synthetic identity')
GLM_TEST_CLEANUP_LEADER_STARTED=('synthetic identity')
kill() { echo 'unexpected signal attempt' >&2; return 99; }
wait() { :; }
sleep() { :; }
ps() {
  case "$mode" in
    empty) test "$*" != '-o stat= -p 99999991' || return 1; return 0 ;;
    unreadable1) return 1 ;;
    unreadable2) return 2 ;;
    transient)
      if test ! -e "$workdir/observed"; then
        : >"$workdir/observed"
        return 1
      fi
      return 0 ;;
  esac
}
GLM_TEST_KEEP_WORKDIR=0
trap cleanup EXIT
exit 0
SH
for mode in empty unreadable1 unreadable2 transient; do
  child="$workdir/caller-$mode"
  if "$BASH" "$workdir/caller.sh" "$repo_root" "$workdir/cleanup.sh" \
    "$mode" "$child" >"$workdir/caller-$mode.log" 2>&1; then
    observed=0
  else
    observed=$?
  fi
  expected=1
  test "$mode" != empty || expected=0
  echo "mode=$mode caller_exit=$observed expected=$expected"
  test "$observed" -eq "$expected"
  if test "$expected" -eq 0; then
    test ! -e "$child"
  else
    test -d "$child"
    grep -q 'cannot observe lifecycle-test process table' "$workdir/caller-$mode.log"
    grep -q 'kept launcher test workdir:' "$workdir/caller-$mode.log"
  fi
  if grep -q 'unexpected signal attempt' "$workdir/caller-$mode.log"; then
    echo 'cleanup signalled without a verified process identity' >&2
    exit 1
  fi
done
echo 'cleanup observation and workdir retention: PASS'
