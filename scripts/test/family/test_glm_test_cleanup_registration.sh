#!/usr/bin/env bash
# Deterministic ps/exit registration race; all workers are bounded local mocks.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-registration.XXXXXX")"
cleanup() {
  ec=$?
  if test "$ec" -ne 0 || test "${GLM_TEST_KEEP_WORKDIR:-0}" = 1; then
    echo "kept registration test workdir: $workdir" >&2
  else
    rm -rf -- "$workdir"
  fi
  exit "$ec"
}
trap cleanup EXIT
cat >"$workdir/probe.sh" <<'SH'
set -euo pipefail
source "$1"
case_dir="$2"
mode="$3"
glm_test_cleanup_init
set -m
timeout --kill-after=1s 8 "$BASH" -c 'while ! test -e "$1/release"; do sleep 0.01; done' mock-registration "$case_dir" &
worker=$!
set +m
cleanup_probe() {
  ec=$?
  trap - EXIT
  : >"$case_dir/release"
  wait "$worker" || :
  exit "$ec"
}
trap cleanup_probe EXIT
# The first ps read follows successful kill -0. Let the actual owned process
# exit at exactly that read, then delegate to real ps (which returns 1).
ps() {
  if test "$mode" = race && test "$*" = "-o pgid= -p $worker"; then
    : >"$case_dir/release"
    for ((i=0; i<200; i++)); do
      kill -0 "$worker" 2>/dev/null || break
      sleep 0.01
    done
    kill -0 "$worker" 2>/dev/null && return 2
    echo 'owned worker exited between kill -0 and ps' >>"$case_dir/evidence"
  elif test "$mode" = unreadable && test "$*" = "-o pgid= -p $worker"; then
    kill -0 "$worker"
    echo 'owned worker still live; injected ps read failure' >>"$case_dir/evidence"
    return 1
  fi
  command ps "$@"
}
glm_test_cleanup_register_pid "$worker"
if test "$mode" = race; then
  test "${#GLM_TEST_CLEANUP_PIDS[@]}" -eq 0
else
  test "${#GLM_TEST_CLEANUP_PIDS[@]}" -eq 1
  glm_test_cleanup_group_is_owned 0
fi
: >"$case_dir/completed"
SH
failures=0
for mode in race live unreadable; do
  mkdir "$workdir/$mode"
  set +e
  timeout --kill-after=1s 12 "$BASH" "$workdir/probe.sh" \
    "$root/scripts/test/family/glm_test_process_cleanup.sh" "$workdir/$mode" "$mode" \
    >"$workdir/$mode.out" 2>&1
  ec=$?
  set -e
  echo "registration $mode exit=$ec"
  if test "$mode" = race; then
    grep -q '^owned worker exited between kill -0 and ps$' "$workdir/$mode/evidence"
  fi
  if test "$mode" = unreadable; then
    if test "$ec" -ne 1 || ! grep -q 'cannot identify process group' "$workdir/$mode.out"; then
      failures=$((failures + 1))
    fi
    test ! -e "$workdir/$mode/completed"
  elif test "$ec" -ne 0 || ! test -f "$workdir/$mode/completed"; then
    failures=$((failures + 1))
  fi
done
test "$failures" -eq 0
echo 'test cleanup registration: PASS'
