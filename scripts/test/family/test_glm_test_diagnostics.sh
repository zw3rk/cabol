#!/usr/bin/env bash
set -euo pipefail
# This paired unit controls tracing itself, regardless of the parent gate.
unset GLM_TEST_TRACE_PHASES
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
helper="$root/scripts/test/family/glm_test_diagnostics.sh"
test -f "$helper" || { echo "missing diagnostic helper: $helper" >&2; exit 1; }
tmp="$(mktemp -d "${TMPDIR:-/tmp}/glm-diagnostics.XXXXXX")"
cleanup() {
  ec=$?
  if test "$ec" -ne 0 || test "${GLM_TEST_KEEP_WORKDIR:-0}" = 1; then
    echo "kept diagnostic test workdir: $tmp" >&2
  else
    rm -rf -- "$tmp"
  fi
  exit "$ec"
}
trap cleanup EXIT
cat >"$tmp/probe.sh" <<'SH'
set -euo pipefail
workdir="$1"
source "$2"
glm_test_diagnostics_init
glm_test_phase paired-probe
fail_nested() { return 7; }
if test "$3" = fail; then
  fail_nested
fi
if test "$3" = handled; then
  set +e
  fail_nested
  status=$?
  set -e
  test "$status" -eq 7
fi
echo completed >"$workdir/completed"
SH
mkdir "$tmp/fail" "$tmp/pass" "$tmp/handled"
set +e
GLM_TEST_TRACE_PHASES=1 "$BASH" "$tmp/probe.sh" "$tmp/fail" "$helper" fail >"$tmp/fail.log" 2>&1
ec=$?
set -e
test "$ec" -eq 7
test ! -e "$tmp/fail/completed"
grep -q '^CASE=paired-probe$' "$tmp/fail/failure.txt"
grep -q '^EXIT=7$' "$tmp/fail/failure.txt"
grep -Eq '^LINE=[1-9][0-9]*$' "$tmp/fail/failure.txt"
grep -Eq '^COMMAND=(return 7|fail_nested)$' "$tmp/fail/failure.txt"
grep -q 'paired-probe' "$tmp/fail/phases.txt"
"$BASH" "$tmp/probe.sh" "$tmp/pass" "$helper" pass
test -f "$tmp/pass/completed"
test ! -e "$tmp/pass/failure.txt"
test ! -e "$tmp/pass/phases.txt"
"$BASH" "$tmp/probe.sh" "$tmp/handled" "$helper" handled
test -f "$tmp/handled/completed"
test ! -e "$tmp/handled/failure.txt"
echo 'lifecycle test diagnostics: PASS'
