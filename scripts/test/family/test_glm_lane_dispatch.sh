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

init_repo "$workdir/lane"
LANE_CWD="$workdir/lane"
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

# 1) Same-file WO: create at lane .glm-wo destination and pass that exact path.
export MOCK_GLM_MODE=commit
mkdir -p "$LANE_CWD/.glm-wo"
same_wo="$LANE_CWD/.glm-wo/in-place-wo.md"
printf 'ACL: src/test\n' >"$same_wo"
LOGDIR="$workdir/same-file"
mkdir -p "$LOGDIR"
base_tip="$(git -C "$LANE_CWD" rev-parse --short HEAD)"
out="$(
  "$dispatch" --cwd "$LANE_CWD" --lane same --wo "$same_wo" --logdir "$LOGDIR" --sync 2>&1
)"
assert_contains "$out" "sync done lane=same" "same-file WO"
meta="$LOGDIR/same.meta.env"
test -f "$meta"
# shellcheck disable=SC1090
source "$meta"
test "${EXIT:-}" = "0"
test "$BASE_TIP" = "$base_tip"
test "$END_TIP" != "$BASE_TIP"
test -f "$LOGDIR/same.log"
test "$(wc -c <"$LOGDIR/same.log" | tr -d ' ')" -gt 0
test "$(realpath "$same_wo")" = "$(realpath "$LANE_CWD/.glm-wo/in-place-wo.md")"

# 2) Different-file WO copies into lane .glm-wo/.
export MOCK_GLM_MODE=ok
diff_wo="$workdir/other/sibling-wo.md"
mkdir -p "$(dirname "$diff_wo")"
printf 'ACL: src/test\n' >"$diff_wo"
LOGDIR="$workdir/different-file"
mkdir -p "$LOGDIR"
out="$(
  "$dispatch" --cwd "$LANE_CWD" --lane copy --wo "$diff_wo" --logdir "$LOGDIR" --sync 2>&1
)"
assert_contains "$out" "sync done lane=copy" "different-file WO"
dest="$LANE_CWD/.glm-wo/$(basename "$diff_wo")"
test -f "$dest"
cmp -s "$diff_wo" "$dest"
test "$(realpath "$diff_wo")" != "$(realpath "$dest")"

# 3) Sync zero-byte log fails.
export MOCK_GLM_MODE=zero
unset MOCK_GLM_PIDFILE
LOGDIR="$workdir/sync-zero"
mkdir -p "$LOGDIR"
set +e
out="$(
  "$dispatch" --cwd "$LANE_CWD" --lane synczero --prompt "probe" --logdir "$LOGDIR" --sync 2>&1
)"
ec=$?
set -e
test "$ec" -eq 2
assert_contains "$out" "zero-byte log" "sync zero-byte"

# 4) Unsafe asynchronous dispatch is retired.
export MOCK_GLM_MODE=zero
LOGDIR="$workdir/async-zero"
mkdir -p "$LOGDIR"
set +e
out="$("$dispatch" --cwd "$LANE_CWD" --lane asynczero --prompt "probe" \
  --logdir "$LOGDIR" 2>&1)"
ec=$?
set -e
test "$ec" -eq 2
assert_contains "$out" "async mode retired" "async retirement"
test ! -e "$LOGDIR/asynczero.pid"

# 5) Nonzero-log success preserves exit=0 and tip metadata.
export MOCK_GLM_MODE=commit
LOGDIR="$workdir/success"
mkdir -p "$LOGDIR"
base_tip="$(git -C "$LANE_CWD" rev-parse --short HEAD)"
out="$(
  "$dispatch" --cwd "$LANE_CWD" --lane success --prompt "commit probe" --logdir "$LOGDIR" --sync 2>&1
)"
assert_contains "$out" "sync done lane=success" "nonzero success"
meta="$LOGDIR/success.meta.env"
test -f "$meta"
# shellcheck disable=SC1090
source "$meta"
test "${EXIT:-}" = "0"
test -n "${BASE_TIP:-}"
test -n "${END_TIP:-}"
test "$BASE_TIP" = "$base_tip"
test "$END_TIP" != "$BASE_TIP"
test "$(wc -c <"$LOG" | tr -d ' ')" -gt 0

# 6) Review preparation consumes dispatch metadata and runs tests in the lane.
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

# 7) Slow-timeout cleanup via glm-bounded-sync (same PG semantics as canary).
export MOCK_GLM_MODE=hang
export MOCK_GLM_HANG_SECONDS=120
mock_pidfile="$workdir/mock-hang.pid"
export MOCK_GLM_PIDFILE="$mock_pidfile"
LOGDIR="$workdir/slow-timeout"
mkdir -p "$LOGDIR"
glm_bounded_start 2 "$dispatch" --cwd "$LANE_CWD" --lane hang --prompt "hang probe" \
  --logdir "$LOGDIR" --sync
mock_pid="$(wait_for_mock_pid "$mock_pidfile")"
glm_bounded_assert_descendant_pgid "$mock_pid" "mock GLM"
set +e
glm_bounded_wait
ec=$?
set -e
test "$ec" -eq 124
sleep 0.5
assert_mock_dead "$mock_pidfile" "slow-timeout cleanup"
unset MOCK_GLM_PIDFILE MOCK_GLM_HANG_SECONDS

# 8) A TERM-resistant CLI is force-killed within the bounded grace period.
export MOCK_GLM_MODE=stubborn
export GLM_BOUNDED_KILL_AFTER_SECONDS=1
mock_pidfile="$workdir/mock-stubborn.pid"
export MOCK_GLM_PIDFILE="$mock_pidfile"
LOGDIR="$workdir/stubborn-timeout"
mkdir -p "$LOGDIR"
started_at="$(date +%s)"
glm_bounded_start 1 "$dispatch" --cwd "$LANE_CWD" --lane stubborn \
  --prompt "stubborn probe" --logdir "$LOGDIR" --sync
mock_pid="$(wait_for_mock_pid "$mock_pidfile")"
glm_bounded_assert_descendant_pgid "$mock_pid" "stubborn mock GLM"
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
unset MOCK_GLM_PIDFILE GLM_BOUNDED_KILL_AFTER_SECONDS

echo "glm lane dispatch regression: PASS"
