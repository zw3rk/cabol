#!/usr/bin/env bash
# Regression tests for glm-dispatch.sh and glm-wait.sh (mock ZCode; no live API).
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
skill_dir="$repo_root/.grok/skills/glm-lane"
dispatch="$skill_dir/scripts/glm-dispatch.sh"
wait_sh="$skill_dir/scripts/glm-wait.sh"
bounded="$skill_dir/scripts/glm-bounded-sync.sh"
review_prep="$skill_dir/scripts/glm-review-prep.sh"
mock_electron="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
mock_zjs="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"

test -x "$dispatch"
test -x "$wait_sh"
test -x "$review_prep"
test -x "$mock_electron"
test -f "$bounded"
# shellcheck disable=SC1090
source "$bounded"
touch "$mock_zjs"

workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-lane-test.XXXXXX")"
cleanup() { rm -rf -- "$workdir"; }
trap cleanup EXIT

init_repo() {
  local dir="$1"
  mkdir -p "$dir"
  git -C "$dir" init -q
  git -C "$dir" config user.email "glm-test@example.com"
  git -C "$dir" config user.name "glm-test"
  git -C "$dir" commit --allow-empty -m "baseline" -q
}

init_repo "$workdir/controller"
CONTROLLER_ROOT="$workdir/controller"
base_sha="$(git -C "$CONTROLLER_ROOT" rev-parse HEAD)"
LANE_CWD="$workdir/cabol-pascard-dispatch-r1"
git -C "$CONTROLLER_ROOT" worktree add -q -b family/pascard-dispatch-r1 \
  "$LANE_CWD" "$base_sha"
TASK_ARGS=(--cwd "$LANE_CWD" --lane pascard --task dispatch-r1 \
  --branch family/pascard-dispatch-r1 --base "$base_sha" \
  --controller-root "$CONTROLLER_ROOT")
export CABOL_FE_GUARD="$repo_root/lode/language-family/m3/scripts/fe-task-guard.sh"
export ZCODE_ELECTRON="$mock_electron"
export ZCODE_CJS="$mock_zjs"

assert_contains() {
  local haystack="$1" needle="$2" label="$3"
  case "$haystack" in
    *"$needle"*) ;;
    *)
      echo "$label: expected to contain: $needle" >&2
      echo "$haystack" >&2
      return 1
      ;;
  esac
}

assert_mock_dead() {
  local pidfile="$1" label="$2"
  if [[ ! -f "$pidfile" ]]; then
    echo "$label: mock pidfile missing" >&2
    return 1
  fi
  local mock_pid
  mock_pid="$(cat "$pidfile")"
  if kill -0 "$mock_pid" 2>/dev/null; then
    echo "$label: mock GLM child still alive (pid=$mock_pid)" >&2
    kill -TERM "$mock_pid" 2>/dev/null || true
    return 1
  fi
}

wait_for_mock_pid() {
  local pidfile="$1" tries="${2:-50}"
  local i mock_pid=""
  for ((i = 1; i <= tries; i++)); do
    if [[ -f "$pidfile" ]]; then
      mock_pid="$(cat "$pidfile")"
      if kill -0 "$mock_pid" 2>/dev/null; then
        echo "$mock_pid"
        return 0
      fi
    fi
    sleep 0.05
  done
  echo "mock pid never appeared in $pidfile" >&2
  return 1
}

assert_guard_child_pgid() {
  local pid="$1" label="$2" lock child expected actual
  lock="$(git -C "$LANE_CWD" rev-parse --git-path cabol-fe-writer.lock)"
  child="$lock/child.env"
  [[ -f "$child" ]] || { echo "$label: child lock metadata missing" >&2; return 1; }
  expected="$(awk -F= '$1 == "child_pgid" { print $2; exit }' "$child")"
  actual="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')"
  [[ -n "$expected" && "$actual" == "$expected" ]] || {
    echo "$label: pid=$pid pgid=$actual recorded=$expected" >&2
    return 1
  }
  [[ "$expected" != "$GLM_BOUNDED_PGID" ]] || {
    echo "$label: writer group was not isolated from timeout group" >&2
    return 1
  }
}

# 1) A controller-owned WO is attached in place; no copy enters the FE tree.
export MOCK_GLM_MODE=commit
same_wo="$CONTROLLER_ROOT/in-place-wo.md"
printf 'ACL: src/test\n' >"$same_wo"
git -C "$CONTROLLER_ROOT" add in-place-wo.md
git -C "$CONTROLLER_ROOT" commit -q -m "add work order"
LOGDIR="$workdir/same-file"
mkdir -p "$LOGDIR"
base_tip="$(git -C "$LANE_CWD" rev-parse --short HEAD)"
out="$(
  "$dispatch" "${TASK_ARGS[@]}" --wo "$same_wo" --logdir "$LOGDIR" --sync 2>&1
)"
assert_contains "$out" "sync done lane=pascard" "controller-owned WO"
meta="$LOGDIR/pascard.meta.env"
test -f "$meta"
# shellcheck disable=SC1090
source "$meta"
test "${EXIT:-}" = "0"
test "$BASE_TIP" = "$base_tip"
test "$END_TIP" != "$BASE_TIP"
test -f "$LOGDIR/pascard.log"
test "$(wc -c <"$LOGDIR/pascard.log" | tr -d ' ')" -gt 0
test ! -e "$LANE_CWD/.glm-wo"

# 2) A second external WO is also attached without a worktree copy.
export MOCK_GLM_MODE=ok
diff_wo="$workdir/other/sibling-wo.md"
mkdir -p "$(dirname "$diff_wo")"
printf 'ACL: src/test\n' >"$diff_wo"
LOGDIR="$workdir/different-file"
mkdir -p "$LOGDIR"
out="$(
  "$dispatch" "${TASK_ARGS[@]}" --wo "$diff_wo" --logdir "$LOGDIR" --sync 2>&1
)"
assert_contains "$out" "sync done lane=pascard" "different-file WO"
dest="$LANE_CWD/.glm-wo/$(basename "$diff_wo")"
test ! -e "$dest"

# 3) Recovery remains closed when the guarded ZCode process exits but a
# descendant in its recorded process group is still alive.
export MOCK_GLM_MODE=orphan
orphan_pidfile="$workdir/mock-orphan.pid"
export MOCK_GLM_ORPHAN_PIDFILE="$orphan_pidfile"
LOGDIR="$workdir/orphan-descendant"
mkdir -p "$LOGDIR"
"$dispatch" "${TASK_ARGS[@]}" --prompt "orphan probe" \
  --logdir "$LOGDIR" --sync >/dev/null
orphan_pid="$(wait_for_mock_pid "$orphan_pidfile")"
writer_lock="$(git -C "$LANE_CWD" rev-parse --git-path cabol-fe-writer.lock)"
test -d "$writer_lock"
set +e
"$dispatch" "${TASK_ARGS[@]}" --prompt "must reject live descendant" \
  --logdir "$workdir/orphan-normal-reject" --sync >/dev/null 2>&1
normal_ec=$?
"$dispatch" "${TASK_ARGS[@]}" --recover-stale-lock \
  --prompt "must reject live descendant recovery" \
  --logdir "$workdir/orphan-recovery-reject" --sync >/dev/null 2>&1
recovery_ec=$?
set -e
test "$normal_ec" -ne 0
test "$recovery_ec" -ne 0
test -d "$writer_lock"
kill -TERM "$orphan_pid" 2>/dev/null || true
for _ in {1..20}; do
  kill -0 "$orphan_pid" 2>/dev/null || break
  sleep 0.05
done
kill -0 "$orphan_pid" 2>/dev/null \
  && { echo "orphan descendant did not exit" >&2; exit 1; }
export MOCK_GLM_MODE=ok
"$dispatch" "${TASK_ARGS[@]}" --recover-stale-lock \
  --prompt "recovery after descendant exit" \
  --logdir "$workdir/orphan-recovered" --sync >/dev/null
test ! -e "$writer_lock"
unset MOCK_GLM_ORPHAN_PIDFILE

# 4) Sync zero-byte log fails.
export MOCK_GLM_MODE=zero
unset MOCK_GLM_PIDFILE
LOGDIR="$workdir/sync-zero"
mkdir -p "$LOGDIR"
set +e
out="$(
  "$dispatch" "${TASK_ARGS[@]}" --prompt "probe" --logdir "$LOGDIR" --sync 2>&1
)"
ec=$?
set -e
test "$ec" -eq 2
assert_contains "$out" "zero-byte log" "sync zero-byte"

# 5) Unsafe asynchronous dispatch is retired.
export MOCK_GLM_MODE=zero
LOGDIR="$workdir/async-zero"
mkdir -p "$LOGDIR"
set +e
out="$("$dispatch" "${TASK_ARGS[@]}" --prompt "probe" \
  --logdir "$LOGDIR" 2>&1)"
ec=$?
set -e
test "$ec" -eq 2
assert_contains "$out" "async mode retired" "async retirement"
test ! -e "$LOGDIR/pascard.pid"

# 6) Nonzero-log success preserves exit=0 and tip metadata.
export MOCK_GLM_MODE=commit
LOGDIR="$workdir/success"
mkdir -p "$LOGDIR"
base_tip="$(git -C "$LANE_CWD" rev-parse --short HEAD)"
out="$(
  "$dispatch" "${TASK_ARGS[@]}" --prompt "commit probe" --logdir "$LOGDIR" --sync 2>&1
)"
assert_contains "$out" "sync done lane=pascard" "nonzero success"
meta="$LOGDIR/pascard.meta.env"
test -f "$meta"
# shellcheck disable=SC1090
source "$meta"
test "${EXIT:-}" = "0"
test -n "${BASE_TIP:-}"
test -n "${END_TIP:-}"
test "$BASE_TIP" = "$base_tip"
test "$END_TIP" != "$BASE_TIP"
test "$(wc -c <"$LOG" | tr -d ' ')" -gt 0

# 7) Review preparation consumes dispatch metadata and runs tests in the lane.
review_out="$workdir/success-review.md"
touch "$LANE_CWD/review-cwd-sentinel"
"$review_prep" --meta "$meta" --out "$review_out" \
  --test-cmd "test -f review-cwd-sentinel"
test -s "$review_out"
grep -F -- "- **cwd**: \`$LANE_CWD\`" "$review_out" >/dev/null
grep -F -- "- **base**: \`$BASE_TIP\`" "$review_out" >/dev/null
grep -F -- "exit=0" "$review_out" >/dev/null

review_fail_out="$workdir/failed-review.md"
set +e
"$review_prep" --meta "$meta" --out "$review_fail_out" --test-cmd "false"
ec=$?
set -e
test "$ec" -eq 1
grep -F -- "exit=1" "$review_fail_out" >/dev/null
rm -f -- "$LANE_CWD/review-cwd-sentinel"

# 8) Slow-timeout cleanup via glm-bounded-sync (same PG semantics as canary).
export MOCK_GLM_MODE=hang
export MOCK_GLM_HANG_SECONDS=120
mock_pidfile="$workdir/mock-hang.pid"
export MOCK_GLM_PIDFILE="$mock_pidfile"
LOGDIR="$workdir/slow-timeout"
mkdir -p "$LOGDIR"
glm_bounded_start 2 "$dispatch" "${TASK_ARGS[@]}" --prompt "hang probe" \
  --logdir "$LOGDIR" --sync
mock_pid="$(wait_for_mock_pid "$mock_pidfile")"
assert_guard_child_pgid "$mock_pid" "mock GLM"
set +e
glm_bounded_wait
ec=$?
set -e
test "$ec" -eq 124
sleep 0.5
assert_mock_dead "$mock_pidfile" "slow-timeout cleanup"
test ! -e "$writer_lock"
unset MOCK_GLM_PIDFILE MOCK_GLM_HANG_SECONDS

# 9) A TERM-resistant CLI is force-killed within the bounded grace period.
export MOCK_GLM_MODE=stubborn
export GLM_BOUNDED_KILL_AFTER_SECONDS=1
mock_pidfile="$workdir/mock-stubborn.pid"
export MOCK_GLM_PIDFILE="$mock_pidfile"
LOGDIR="$workdir/stubborn-timeout"
mkdir -p "$LOGDIR"
started_at="$(date +%s)"
glm_bounded_start 1 "$dispatch" "${TASK_ARGS[@]}" \
  --recover-stale-lock --prompt "stubborn probe" --logdir "$LOGDIR" --sync
mock_pid="$(wait_for_mock_pid "$mock_pidfile")"
assert_guard_child_pgid "$mock_pid" "stubborn mock GLM"
set +e
glm_bounded_wait
ec=$?
set -e
elapsed="$(( $(date +%s) - started_at ))"
case "$ec" in
  124 | 137) ;;
  *) echo "stubborn timeout: expected 124/137, got $ec" >&2; exit 1 ;;
esac
test "$elapsed" -lt 8
sleep 0.5
assert_mock_dead "$mock_pidfile" "stubborn-timeout cleanup"
if glm_bounded_group_alive; then
  echo "stubborn-timeout cleanup: process group $GLM_BOUNDED_PGID survived" >&2
  exit 1
fi
test ! -e "$writer_lock"
unset MOCK_GLM_PIDFILE GLM_BOUNDED_KILL_AFTER_SECONDS

echo "glm lane dispatch regression: PASS"
