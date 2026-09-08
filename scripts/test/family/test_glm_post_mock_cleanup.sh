#!/usr/bin/env bash
# Paired normal release / timeout during normal EXIT, with repository mocks only.
set -euo pipefail
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-post-mock.XXXXXX")"
source "$repo_root/scripts/test/family/glm_test_process_cleanup.sh"
source "$repo_root/scripts/test/family/glm_test_diagnostics.sh"
glm_test_diagnostics_init
cleanup() {
  ec=$?
  trap - EXIT ERR
  if test "$ec" -ne 0 || test "${GLM_TEST_KEEP_WORKDIR:-0}" = 1; then
    echo "kept post-mock test workdir: $workdir" >&2
  else
    rm -rf -- "$workdir"
  fi
  exit "$ec"
}
trap cleanup EXIT
# Force the chosen Bash for every env-bash child, including the actual guard.
mkdir "$workdir/bin"
printf '#!/bin/sh\nexec "%s" "$@"\n' "$BASH" >"$workdir/bin/bash"
chmod +x "$workdir/bin/bash"
export PATH="$workdir/bin:$PATH"
controller="$workdir/controller"
git init -q -b master "$controller"
git -C "$controller" config user.email glm-test@example.com
git -C "$controller" config user.name glm-test
git -C "$controller" commit --allow-empty -q -m baseline
base="$(git -C "$controller" rev-parse HEAD)"
export CABOL_CTRL_ROOT="$repo_root" CABOL_FE_CONTROLLER_ROOT="$controller"
export CABOL_FE_GUARD="$repo_root/lode/language-family/m3/scripts/fe-task-guard.sh"
export ZCODE_ELECTRON="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
export ZCODE_CJS="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"
export MOCK_GLM_MODE=ok
export BASH_ENV="$repo_root/scripts/test/family/fixtures/mock_post_guard_bookkeeping.sh"
lane_root="$workdir/cabol-pascard-post-mock-r1"
git -C "$controller" worktree add -q -b family/pascard-post-mock-r1 "$lane_root" "$base"
lock="$(git -C "$lane_root" rev-parse --git-path cabol-fe-writer.lock)"
for mode in released stalled; do
  glm_test_phase "$mode"
  export MOCK_POST_GUARD_DIR="$workdir/$mode"
  mkdir "$MOCK_POST_GUARD_DIR"
  export MOCK_GLM_PIDFILE="$MOCK_POST_GUARD_DIR/mock.pid"
  export MOCK_POST_GUARD_TIMEOUT=0
  expected=0
  if test "$mode" = stalled; then
    export MOCK_POST_GUARD_TIMEOUT=1
    expected=124
  fi
  set +e
  timeout --kill-after=10s 120 "$BASH" "$CABOL_FE_GUARD" run \
    --lane pascard --task post-mock-r1 --path "$lane_root" \
    --branch family/pascard-post-mock-r1 --base "$base" --controller-root "$controller" \
    -- "$ZCODE_ELECTRON" "$ZCODE_CJS" --cwd "$lane_root" \
    >"$workdir/$mode.out" 2>&1
  ec=$?
  set -e
  printf '%s exit=%s expected=%s\n' "$mode" "$ec" "$expected"
  printf 'EXIT=%s\n' "$ec" >"$MOCK_POST_GUARD_DIR/result.env"
  # Prove the exact timeout placement: the mock completed with 0 and the
  # generation-checked guard had entered normal retirement with a running lock.
  test -f "$MOCK_POST_GUARD_DIR/entered"
  grep -q '^status=0$' "$MOCK_POST_GUARD_DIR/command.env"
  grep -q '^state=running$' "$MOCK_POST_GUARD_DIR/owner.env"
  token="$(cat "$MOCK_POST_GUARD_DIR/token")"
  grep -q "^token=$token$" "$MOCK_POST_GUARD_DIR/owner.env"
  grep -q "^token=$token$" "$MOCK_POST_GUARD_DIR/child.env"
  grep -q "^token=$token$" "$MOCK_POST_GUARD_DIR/command.env"
  # Check live processes by observation only. Never signal stale pidfiles.
  test -s "$MOCK_GLM_PIDFILE"
  if ! glm_test_cleanup_assert_pidfile_dead "$MOCK_GLM_PIDFILE"; then
    exit 1
  fi
  pgid="$(awk -F= '$1 == "child_pgid" {print $2}' "$MOCK_POST_GUARD_DIR/child.env")"
  ps -ax -o pgid=,stat= >"$MOCK_POST_GUARD_DIR/processes.txt"
  if awk -v pg="$pgid" '$1 == pg && $2 !~ /^Z/ {live=1} END {exit !live}' "$MOCK_POST_GUARD_DIR/processes.txt"; then
    echo "$mode: attributable writer group remains: $pgid" >&2
    exit 1
  fi
  test "$ec" -eq "$expected"
  grep -q "^EXIT=$expected$" "$MOCK_POST_GUARD_DIR/result.env"
  test ! -e "$lock"
  test -f "$MOCK_POST_GUARD_DIR/completed"
done
echo 'post-mock normal EXIT cleanup: PASS'
