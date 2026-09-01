#!/usr/bin/env bash
# Regression tests for the three concurrent, bounded four-lane launchers.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
mock_electron="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
mock_zcode="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-four-launchers.XXXXXX")"
controller="$workdir/controller"
mock_piddir="$workdir/mock-pids"
mkdir -p "$mock_piddir"
touch "$mock_zcode"

cleanup() {
  local pidfile pid command poll processes_alive
  while IFS= read -r pidfile; do
    pid="$(cat "$pidfile" 2>/dev/null || true)"
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    test "$pid" != 57540 || continue
    command="$(ps -o command= -p "$pid" 2>/dev/null || true)"
    case "$command" in
      *"$workdir"* | *"$mock_electron"*)
        kill -TERM "$pid" 2>/dev/null || true
        ;;
    esac
  done < <(find "$workdir" -type f -name '*.pid' -print 2>/dev/null)
  for poll in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    processes_alive=0
    while IFS= read -r pidfile; do
      pid="$(cat "$pidfile" 2>/dev/null || true)"
      [[ "$pid" =~ ^[0-9]+$ ]] || continue
      test "$pid" != 57540 || continue
      kill -0 "$pid" 2>/dev/null && processes_alive=1
    done < <(find "$workdir" -type f -name '*.pid' -print 2>/dev/null)
    test "$processes_alive" -eq 0 && break
    sleep 0.1
  done
  while IFS= read -r pidfile; do
    pid="$(cat "$pidfile" 2>/dev/null || true)"
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    test "$pid" != 57540 || continue
    command="$(ps -o command= -p "$pid" 2>/dev/null || true)"
    case "$command" in
      *"$workdir"* | *"$mock_electron"*)
        kill -KILL "$pid" 2>/dev/null || true
        ;;
    esac
  done < <(find "$workdir" -type f -name '*.pid' -print 2>/dev/null)
  if test "${GLM_TEST_KEEP_WORKDIR:-0}" = 1; then
    echo "kept launcher test workdir: $workdir" >&2
  else
    rm -rf -- "$workdir"
  fi
}
trap cleanup EXIT

git -C "$workdir" init -q controller
git -C "$controller" config user.email glm-four-test@example.com
git -C "$controller" config user.name glm-four-test
git -C "$controller" commit --allow-empty -q -m baseline
base="$(git -C "$controller" rev-parse HEAD)"

lanes=(pascard adabasic karda cardalog)
for lane in "${lanes[@]}"; do
  lane_root="$workdir/cabol-$lane-launch-r1"
  git -C "$controller" worktree add -q -b "family/$lane-launch-r1" \
    "$lane_root" "$base"
  upper="$(printf '%s' "$lane" | tr '[:lower:]' '[:upper:]')"
  eval "CABOL_${upper}_ROOT=\$lane_root"
  eval "CABOL_${upper}_TASK=launch-r1"
  eval "CABOL_${upper}_BRANCH=family/$lane-launch-r1"
  eval "CABOL_${upper}_BASE=\$base"
  export "CABOL_${upper}_ROOT" "CABOL_${upper}_TASK" \
    "CABOL_${upper}_BRANCH" "CABOL_${upper}_BASE"
done

export CABOL_CTRL_ROOT="$repo_root"
export CABOL_FE_CONTROLLER_ROOT="$controller"
export ZCODE_ELECTRON="$mock_electron"
export ZCODE_CJS="$mock_zcode"
export MOCK_GLM_PIDDIR="$mock_piddir"
export GLM_LANE_TIMEOUT_SECONDS=1
export GLM_BOUNDED_KILL_AFTER_SECONDS=1

assert_no_residue() {
  local label="$1" lane lane_root pid
  for lane in "${lanes[@]}"; do
    pid="$(cat "$mock_piddir/$lane.pid" 2>/dev/null || true)"
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
      echo "$label: stubborn child remains for $lane (pid=$pid)" >&2
      return 1
    fi
    lane_root="$workdir/cabol-$lane-launch-r1"
    if test -e "$(git -C "$lane_root" rev-parse --git-path cabol-fe-writer.lock)"; then
      echo "$label: writer lock remains for $lane" >&2
      return 1
    fi
  done
}

run_stubborn_case() {
  local launcher="$1" label="$2" logdir ec lane
  logdir="$workdir/$label"
  rm -rf -- "$mock_piddir"
  mkdir -p "$mock_piddir" "$logdir"
  export MOCK_GLM_MODE=stubborn
  set +e
  timeout --kill-after=2s 15 "$launcher" "$logdir" \
    >"$workdir/$label.out" 2>&1
  ec=$?
  set -e
  case "$ec" in
    124 | 137) ;;
    *) echo "$label: expected aggregated timeout, got $ec" >&2; return 1 ;;
  esac
  for lane in "${lanes[@]}"; do
    test -f "$logdir/$lane.result.env" || {
      echo "$label: missing aggregated result for $lane" >&2
      return 1
    }
    grep -Eq '^EXIT=(124|137)$' "$logdir/$lane.result.env" || {
      echo "$label: wrong timeout result for $lane" >&2
      return 1
    }
  done
  assert_no_residue "$label"
}

run_success_case() {
  local launcher="$1" label="$2" logdir lane ec
  logdir="$workdir/$label"
  rm -rf -- "$mock_piddir"
  mkdir -p "$mock_piddir" "$logdir"
  export MOCK_GLM_MODE=ok
  export GLM_LANE_TIMEOUT_SECONDS=5
  set +e
  timeout --kill-after=2s 15 "$launcher" "$logdir" \
    >"$workdir/$label.out" 2>&1
  ec=$?
  set -e
  if test "$ec" -ne 0; then
    echo "$label: expected success, got $ec" >&2
    sed -n '1,240p' "$workdir/$label.out" >&2
    return 1
  fi
  for lane in "${lanes[@]}"; do
    grep -q '^EXIT=0$' "$logdir/$lane.result.env"
    # shellcheck disable=SC1090
    source "$logdir/$lane.meta.env"
    test "$LANE" = "$lane"
    test "$TASK" = launch-r1
    test "$BRANCH" = "family/$lane-launch-r1"
    test "$TASK_BASE" = "$base"
    test "$CONTROLLER_ROOT" = "$controller"
  done
  assert_no_residue "$label"
}

launchers=(
  "$repo_root/lode/language-family/m4/scripts/dispatch-four-glm.sh"
  "$repo_root/lode/language-family/m4/scripts/dispatch-four-glm-short.sh"
  "$repo_root/lode/language-family/m4/scripts/dispatch-programme-glm.sh"
)

index=0
for launcher in "${launchers[@]}"; do
  index=$((index + 1))
  run_stubborn_case "$launcher" "stubborn-$index"
done
run_success_case "${launchers[0]}" success

# One lane failure must not prevent the parent from harvesting the other three.
rm -rf -- "$mock_piddir"
mkdir -p "$mock_piddir"
export MOCK_GLM_MODE=ok MOCK_GLM_MODE_ADABASIC=fail
export GLM_LANE_TIMEOUT_SECONDS=5
aggregate_log="$workdir/aggregate"
set +e
timeout --kill-after=2s 15 "${launchers[1]}" "$aggregate_log" \
  >"$workdir/aggregate.out" 2>&1
aggregate_ec=$?
set -e
test "$aggregate_ec" -eq 1
for lane in "${lanes[@]}"; do
  test -f "$aggregate_log/$lane.result.env"
done
grep -q '^EXIT=1$' "$aggregate_log/adabasic.result.env"
grep -q '^EXIT=0$' "$aggregate_log/pascard.result.env"
grep -q '^EXIT=0$' "$aggregate_log/karda.result.env"
grep -q '^EXIT=0$' "$aggregate_log/cardalog.result.env"
assert_no_residue aggregate

echo "four-lane bounded launchers: PASS"
