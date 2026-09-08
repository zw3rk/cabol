#!/usr/bin/env bash
# Regression test for generation-scoped test-process cleanup.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
helper="$repo_root/scripts/test/family/glm_test_process_cleanup.sh"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-test-cleanup.XXXXXX")"
unrelated_dir="$(mktemp -d "${TMPDIR:-/tmp}/glm-test-unrelated.XXXXXX")"
unrelated_pid=""
unrelated_pgid=""

cleanup_regression() {
  cleanup_ec=$?
  trap - EXIT
  if test -n "$unrelated_pgid"; then
    kill -KILL -- "-$unrelated_pgid" 2>/dev/null || true
  elif test -n "$unrelated_pid"; then
    kill -KILL "$unrelated_pid" 2>/dev/null || true
  fi
  test -z "$unrelated_pid" || wait "$unrelated_pid" 2>/dev/null || true
  rm -rf -- "$workdir" "$unrelated_dir"
  exit "$cleanup_ec"
}
trap cleanup_regression EXIT

# shellcheck disable=SC1090
if ! test -f "$helper"; then
  echo "missing cleanup helper: $helper" >&2
  exit 1
fi
source "$helper"
glm_test_cleanup_init

cat >"$workdir/worker.sh" <<'EOF'
#!/bin/sh
release=$1
terminated=$2
pidfile=$3
printf '%s\n' "$$" >"$pidfile"
trap 'test -f "$release" && : >"$terminated"; exit 0' HUP INT TERM
while :; do sleep 1; done
EOF
cat >"$workdir/owner.sh" <<'EOF'
#!/bin/sh
"$1" "$2" "$3" "$4" &
wait
EOF
chmod +x "$workdir/worker.sh" "$workdir/owner.sh"

# Use the same mock executable for an unrelated generation. Cleanup must leave
# it alone even though its command text resembles the owned process.
: >"$unrelated_dir/release"
set -m
"$workdir/owner.sh" "$workdir/worker.sh" "$unrelated_dir/release" \
  "$unrelated_dir/terminated" "$unrelated_dir/child.pid" &
unrelated_pid=$!
set +m
unrelated_pgid="$(ps -o pgid= -p "$unrelated_pid" | tr -d ' ')"

: >"$workdir/release"
set -m
"$workdir/owner.sh" "$workdir/worker.sh" "$workdir/release" \
  "$workdir/terminated" "$workdir/child.pid" &
owned_pid=$!
set +m
glm_test_cleanup_register_pid "$owned_pid"

for _ in {1..200}; do
  test -s "$workdir/child.pid" && test -s "$unrelated_dir/child.pid" && break
  sleep 0.01
done
test -s "$workdir/child.pid"
test -s "$unrelated_dir/child.pid"

glm_test_cleanup_drain

# Positive: TERM reached the owned descendant while its release marker still
# existed, and no non-zombie member of that exact process group remains.
test -f "$workdir/terminated"
if glm_test_cleanup_group_alive "$owned_pid"; then
  echo "owned process group survived cleanup: $owned_pid" >&2
  exit 1
else
  observation_ec=$?
  test "$observation_ec" -eq 1 || exit 1
fi

# Negative: a separate generation using the same executable remains alive.
kill -0 "$unrelated_pid"
test ! -e "$unrelated_dir/terminated"

# Identity-reuse negative: even an exact PID/PGID match is insufficient when
# the captured leader start time differs. This models a stale generation record
# after both numeric identifiers have been reused.
glm_test_cleanup_init
GLM_TEST_CLEANUP_PIDS=("$unrelated_pid")
GLM_TEST_CLEANUP_PGIDS=("$unrelated_pgid")
GLM_TEST_CLEANUP_STARTED=('Mon Jan 1 00:00:00 2001')
GLM_TEST_CLEANUP_LEADER_STARTED=('Mon Jan 1 00:00:00 2001')
set +e
glm_test_cleanup_drain >"$workdir/reuse.out" 2>&1
reuse_ec=$?
set -e
test "$reuse_ec" -eq 1
grep -q 'refusing to signal process group without matching generation identity' \
  "$workdir/reuse.out"
kill -0 "$unrelated_pid"
test ! -e "$unrelated_dir/terminated"

echo "GLM test process cleanup: PASS"
