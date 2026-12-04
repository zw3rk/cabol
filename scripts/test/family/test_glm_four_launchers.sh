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
# shellcheck disable=SC1091
source "$repo_root/scripts/test/family/glm_test_process_cleanup.sh"
glm_test_cleanup_init
source "$repo_root/scripts/test/family/glm_test_diagnostics.sh"
glm_test_diagnostics_init

cleanup() {
  cleanup_ec=$?
  trap - EXIT ERR
  set +e
  glm_test_cleanup_drain
  drain_ec=$?
  while IFS= read -r pidfile; do
    glm_test_cleanup_assert_pidfile_dead "$pidfile" || cleanup_pidfile_ec=1
  done < <(find "$mock_piddir" -type f -name '*.pid' -print 2>/dev/null)
  test "${cleanup_pidfile_ec:-0}" -eq 0 || drain_ec=1
  if test "${GLM_TEST_KEEP_WORKDIR:-0}" = 1 || test "$drain_ec" -ne 0 \
    || test "$cleanup_ec" -ne 0; then
    echo "kept launcher test workdir: $workdir" >&2
  else
    rm -rf -- "$workdir"
  fi
  test "$cleanup_ec" -ne 0 && exit "$cleanup_ec"
  exit "$drain_ec"
}
trap cleanup EXIT

# Every env-bash launcher/guard must use the requested test interpreter.
# Running only this driver with Bash 3 would otherwise leave its children on 5.
mkdir "$workdir/bin"
printf '#!/bin/sh\nexec "%s" "$@"\n' "$BASH" >"$workdir/bin/bash"
chmod +x "$workdir/bin/bash"
export PATH="$workdir/bin:$PATH"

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
# Bash 3.2 needs more than one second to publish four generation-anchored
# writer groups under load. Keep the case bounded, but time the stubborn mock
# after acquisition instead of interrupting owner metadata publication.
export GLM_LANE_TIMEOUT_SECONDS=5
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
  local launcher="$1" label="$2" logdir ec lane launcher_pid
  glm_test_phase "$label:start"
  logdir="$workdir/$label"
  rm -rf -- "$mock_piddir"
  mkdir -p "$mock_piddir" "$logdir"
  export MOCK_GLM_MODE=stubborn
  set -m
  timeout --kill-after=2s 15 "$launcher" "$logdir" \
    >"$workdir/$label.out" 2>&1 &
  launcher_pid=$!
  set +m
  glm_test_cleanup_register_pid "$launcher_pid"
  for _ in {1..1000}; do
    test "$(find "$mock_piddir" -type f -name '*.pid' | wc -l | tr -d ' ')" = 4 \
      && break
    sleep 0.01
  done
  test "$(find "$mock_piddir" -type f -name '*.pid' | wc -l | tr -d ' ')" = 4
  for lane in "${lanes[@]}"; do
    glm_test_cleanup_register_pidfile "$mock_piddir/$lane.pid"
  done
  glm_test_phase "$label:workers-registered"
  set +e
  wait "$launcher_pid"
  ec=$?
  set -e
  case "$ec" in
    124 | 137) ;;
    *) echo "$label: expected aggregated timeout, got $ec" >&2; return 1 ;;
  esac
  glm_test_phase "$label:launcher-returned-$ec"
  for lane in "${lanes[@]}"; do
    test -f "$logdir/$lane.result.env" || {
      echo "$label: missing aggregated result for $lane" >&2
      return 1
    }
    grep -Eq '^EXIT=(124|137)$' "$logdir/$lane.result.env" || {
      echo "$label: wrong timeout result for $lane" >&2
      cat "$logdir/$lane.result.env" >&2
      return 1
    }
  done
  assert_no_residue "$label"
  glm_test_phase "$label:done"
}

process_group_alive() {
  local pgid="$1"
  ps -ax -o pgid=,stat= | awk -v wanted="$pgid" '
    $1 == wanted && $2 !~ /^Z/ { found=1 }
    END { exit !found }
  '
}

run_signal_case() {
  local launcher="$1" label="$2" signal="$3" expected_ec="$4"
  local logdir lane pid manager_pid timeout_pid writer_pgid timeout_pgid
  local launcher_pid launcher_pgid ec
  local manager_pids=() writer_pgids=() timeout_pgids=()
  glm_test_phase "$label:start"
  logdir="$workdir/$label"
  rm -rf -- "$mock_piddir"
  mkdir -p "$mock_piddir" "$logdir"
  export MOCK_GLM_MODE=stubborn
  export GLM_LANE_TIMEOUT_SECONDS=30
  export GLM_BOUNDED_KILL_AFTER_SECONDS=1

  # A noninteractive shell starts background jobs with SIGINT ignored. Reset it
  # in a dedicated process group before exec so the launcher receives every
  # signal exactly as a foreground controller would.
  set -m
  /bin/bash -c 'trap - INT; exec "$@"' glm-signal-launcher \
    "$launcher" "$logdir" >"$workdir/$label.out" 2>&1 &
  launcher_pid=$!
  set +m
  glm_test_cleanup_register_pid "$launcher_pid"
  launcher_pgid="$(ps -o pgid= -p "$launcher_pid" | tr -d ' ')"
  test "$launcher_pgid" = "$launcher_pid" || {
    echo "$label: launcher did not receive a dedicated process group" >&2
    return 1
  }

  for _ in {1..1000}; do
    test "$(find "$mock_piddir" -type f -name '*.pid' | wc -l | tr -d ' ')" = 4 \
      && break
    sleep 0.01
  done
  test "$(find "$mock_piddir" -type f -name '*.pid' | wc -l | tr -d ' ')" = 4 \
    || { echo "$label: four stubborn children did not start" >&2; return 1; }

  for lane in "${lanes[@]}"; do
    pid="$(cat "$mock_piddir/$lane.pid")"
    glm_test_cleanup_register_pid "$pid"
    writer_pgid="$(ps -o pgid= -p "$pid" | tr -d ' ')"
    manager_pid="$(cat "$logdir/$lane.manager.pid")"
    timeout_pid="$(ps -ax -o ppid=,pid= | awk -v parent="$manager_pid" \
      '$1 == parent { print $2; exit }')"
    test -n "$writer_pgid" || { echo "$label: no writer pgid for $lane" >&2; return 1; }
    test -n "$timeout_pid" || { echo "$label: no timeout pid for $lane" >&2; return 1; }
    timeout_pgid="$(ps -o pgid= -p "$timeout_pid" | tr -d ' ')"
    test -n "$timeout_pgid" || { echo "$label: no timeout pgid for $lane" >&2; return 1; }
    manager_pids+=("$manager_pid")
    writer_pgids+=("$writer_pgid")
    timeout_pgids+=("$timeout_pgid")
  done

  kill -"$signal" "$launcher_pid"
  set +e
  wait "$launcher_pid"
  ec=$?
  set -e
  test "$ec" -eq "$expected_ec" || {
    echo "$label: expected parent exit $expected_ec, got $ec" >&2
    return 1
  }

  for manager_pid in "${manager_pids[@]}"; do
    if kill -0 "$manager_pid" 2>/dev/null; then
      echo "$label: manager remains after parent return: $manager_pid" >&2
      return 1
    fi
  done
  for writer_pgid in "${writer_pgids[@]}"; do
    if process_group_alive "$writer_pgid"; then
      echo "$label: writer process group remains after parent return: $writer_pgid" >&2
      return 1
    fi
  done
  for timeout_pgid in "${timeout_pgids[@]}"; do
    if process_group_alive "$timeout_pgid"; then
      echo "$label: timeout process group remains after parent return: $timeout_pgid" >&2
      return 1
    fi
  done
  for lane in "${lanes[@]}"; do
    grep -q '^EXIT=143$' "$logdir/$lane.result.env"
  done
  assert_no_residue "$label"
}

run_success_case() {
  local launcher="$1" label="$2" logdir lane ec launcher_pid
  glm_test_phase "$label:start"
  logdir="$workdir/$label"
  rm -rf -- "$mock_piddir"
  mkdir -p "$mock_piddir" "$logdir"
  export MOCK_GLM_MODE=ok
  export GLM_LANE_TIMEOUT_SECONDS=15
  set -m
  timeout --kill-after=2s 45 "$launcher" "$logdir" \
    >"$workdir/$label.out" 2>&1 &
  launcher_pid=$!
  set +m
  glm_test_cleanup_register_pid "$launcher_pid"
  set +e
  wait "$launcher_pid"
  ec=$?
  set -e
  glm_test_phase "$label:launcher-returned-$ec"
  glm_test_trace_lane_artifacts "$logdir" "$ec"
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

signals=(HUP INT TERM)
signal_exits=(129 130 143)
index=0
for launcher in "${launchers[@]}"; do
  for signal_index in 0 1 2; do
    index=$((index + 1))
    run_signal_case "$launcher" "signal-$index" \
      "${signals[$signal_index]}" "${signal_exits[$signal_index]}"
  done
done

run_success_case "${launchers[0]}" success

# One lane failure must not prevent the parent from harvesting the other three.
glm_test_phase aggregate:start
rm -rf -- "$mock_piddir"
mkdir -p "$mock_piddir"
export MOCK_GLM_MODE=ok MOCK_GLM_MODE_ADABASIC=fail
export GLM_LANE_TIMEOUT_SECONDS=15
aggregate_log="$workdir/aggregate"
set -m
timeout --kill-after=2s 45 "${launchers[1]}" "$aggregate_log" \
  >"$workdir/aggregate.out" 2>&1 &
aggregate_pid=$!
set +m
glm_test_cleanup_register_pid "$aggregate_pid"
set +e
wait "$aggregate_pid"
aggregate_ec=$?
set -e
glm_test_phase "aggregate:launcher-returned-$aggregate_ec"
glm_test_trace_lane_artifacts "$aggregate_log" "$aggregate_ec"
if test "$aggregate_ec" -ne 1; then
  echo "aggregate: expected 1, got $aggregate_ec" >&2
  cat "$workdir/aggregate.out" >&2
  exit 1
fi
for lane in "${lanes[@]}"; do
  test -f "$aggregate_log/$lane.result.env"
done
grep -q '^EXIT=1$' "$aggregate_log/adabasic.result.env"
grep -q '^EXIT=0$' "$aggregate_log/pascard.result.env"
grep -q '^EXIT=0$' "$aggregate_log/karda.result.env"
grep -q '^EXIT=0$' "$aggregate_log/cardalog.result.env"
assert_no_residue aggregate

echo "four-lane bounded launchers: PASS"
