#!/usr/bin/env bash
# Review-only characterization. No processes are launched or signalled.
set -euo pipefail
source "$1/scripts/test/family/glm_test_process_cleanup.sh"
evidence_dir="$2"
glm_test_cleanup_init
GLM_TEST_CLEANUP_PIDS=(99999991)
GLM_TEST_CLEANUP_PGIDS=(99999991)
GLM_TEST_CLEANUP_STARTED=("synthetic fixture identity")
GLM_TEST_CLEANUP_LEADER_STARTED=("synthetic fixture identity")
printf '%s\n' 99999991 >"$evidence_dir/observation.pid.fixture"
kill() { printf 'unexpected signal attempt\n' >&2; return 99; }
wait() { :; }
ps() {
  case "$mode" in
    empty)
      # A missing selected PID conventionally returns 1. The complete
      # process-table control succeeds and contains no matching group.
      test "$*" != '-o stat= -p 99999991' || return 1
      return 0
      ;;
    unreadable1) return 1 ;;
    unreadable2) return 2 ;;
  esac
}
failures=0
printf 'BASH_VERSION=%s\n' "$BASH_VERSION"
for mode in empty unreadable1 unreadable2; do
  expected=1
  test "$mode" != empty || expected=0
  set +e
  glm_test_cleanup_drain
  observed=$?
  set -e
  printf 'mode=%s operation=drain observed=%s expected=%s\n' "$mode" "$observed" "$expected"
  test "$observed" -eq "$expected" || failures=$((failures + 1))
  # Match the production callers' conditional context, which suppresses errexit.
  if glm_test_cleanup_assert_pidfile_dead "$evidence_dir/observation.pid.fixture"; then
    observed=0
  else
    observed=$?
  fi
  printf 'mode=%s operation=pidfile observed=%s expected=%s\n' "$mode" "$observed" "$expected"
  test "$observed" -eq "$expected" || failures=$((failures + 1))
done
printf 'failed negative assertions=%s; external signals sent=0\n' "$failures"
test "$failures" -eq 0
