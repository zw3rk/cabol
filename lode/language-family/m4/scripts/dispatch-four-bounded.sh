#!/usr/bin/env bash
# Shared bounded owner for the three concurrent four-lane GLM launchers.
# Source this file, then call glm_four_run with lane / WORK ORDER pairs.
set -euo pipefail

ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
FE_CTRL="${CABOL_FE_CONTROLLER_ROOT:-$ROOT}"
GLM_LANE_SKILL_DIR="$ROOT/.grok/skills/glm-lane"
GLM_LANE_TIMEOUT_SECONDS="${GLM_LANE_TIMEOUT_SECONDS:-1800}"
CABOL_FE_GUARD="${CABOL_FE_GUARD:-$ROOT/lode/language-family/m3/scripts/fe-task-guard.sh}"
glm_dispatch="$GLM_LANE_SKILL_DIR/scripts/glm-dispatch.sh"
glm_bounded="$GLM_LANE_SKILL_DIR/scripts/glm-bounded-sync.sh"
export CABOL_FE_GUARD

test -x "$CABOL_FE_GUARD" || {
  echo "FE task guard missing: $CABOL_FE_GUARD" >&2
  exit 2
}
test -x "$glm_dispatch" || {
  echo "repository glm-lane dispatcher missing: $glm_dispatch" >&2
  exit 2
}
test -f "$glm_bounded" || {
  echo "repository glm-lane bounded owner missing: $glm_bounded" >&2
  exit 2
}
case "$GLM_LANE_TIMEOUT_SECONDS" in
  '' | *[!0-9]*)
    echo "GLM_LANE_TIMEOUT_SECONDS must be a positive integer" >&2
    exit 2
    ;;
  0)
    echo "GLM_LANE_TIMEOUT_SECONDS must be greater than zero" >&2
    exit 2
    ;;
esac

glm_four_manager_pids=()
glm_four_manager_lanes=()

glm_four_resolve_lane() {
  local pane="$1" upper root_var task_var branch_var base_var
  upper="$(printf '%s' "$pane" | tr '[:lower:]' '[:upper:]')"
  root_var="CABOL_${upper}_ROOT"
  task_var="CABOL_${upper}_TASK"
  branch_var="CABOL_${upper}_BRANCH"
  base_var="CABOL_${upper}_BASE"
  glm_four_cwd="${!root_var:-}"
  glm_four_task="${!task_var:-}"
  glm_four_branch="${!branch_var:-}"
  glm_four_base="${!base_var:-}"
  test -n "$glm_four_cwd" || { echo "$root_var is required" >&2; return 2; }
  test -n "$glm_four_task" || { echo "$task_var is required" >&2; return 2; }
  test -n "$glm_four_branch" || { echo "$branch_var is required" >&2; return 2; }
  test -n "$glm_four_base" || { echo "$base_var is required" >&2; return 2; }
}

glm_four_validate_lane() {
  local pane="$1" wo="$2"
  glm_four_resolve_lane "$pane"
  test -f "$wo" || { echo "work order missing: $wo" >&2; return 2; }
  if grep -Eq \
    'cabol-(pascard|adabasic|karda|cardalog)([^a-zA-Z0-9_-]|$)|family/(pascard|adabasic|karda|cardalog)-dev' \
    "$wo"; then
    echo "work order contains a retired shared lane identity: $wo" >&2
    return 2
  fi
  "$CABOL_FE_GUARD" check --lane "$pane" --task "$glm_four_task" \
    --path "$glm_four_cwd" --branch "$glm_four_branch" \
    --base "$glm_four_base" --controller-root "$FE_CTRL"
}

glm_four_write_result() {
  local pane="$1" ec="$2" result="$LOGDIR/$pane.result.env"
  {
    echo "LANE=$pane"
    echo "EXIT=$ec"
    echo "FINISHED_AT=$(date -u +%Y-%m-%dT%H:%MZ)"
  } >"$result.tmp"
  mv -- "$result.tmp" "$result"
}

glm_four_recover_timed_out_acquisition() {
  local pane="$1" cwd="$2" task="$3" branch="$4" base="$5"
  local lock state=""
  lock="$(git -C "$cwd" rev-parse --git-path cabol-fe-writer.lock)" \
    || return 1
  test -e "$lock" || return 0
  if test -f "$lock/owner.env"; then
    state="$(awk -F= '$1 == "state" { print $2; exit }' \
      "$lock/owner.env")"
  fi
  if test "$state" != acquiring; then
    echo "timed-out $pane left a non-acquiring writer lock: $lock" >&2
    return 1
  fi
  timeout --kill-after=2s 8 "$CABOL_FE_GUARD" recover \
    --recover-stale-lock --lane "$pane" --task "$task" --path "$cwd" \
    --branch "$branch" --base "$base" --controller-root "$FE_CTRL"
  test ! -e "$lock"
}

glm_four_start_lane() {
  local pane="$1" wo="$2" cwd task branch base manager_pid
  local dispatch_args=()
  glm_four_resolve_lane "$pane"
  cwd="$glm_four_cwd"
  task="$glm_four_task"
  branch="$glm_four_branch"
  base="$glm_four_base"
  dispatch_args=(--cwd "$cwd" --lane "$pane" --task "$task" \
    --branch "$branch" --base "$base" --controller-root "$FE_CTRL" \
    --wo "$wo" --logdir "$LOGDIR" --sync)
  test "${CABOL_FE_RECOVER_STALE_LOCK:-0}" = 1 \
    && dispatch_args+=(--recover-stale-lock)

  echo "dispatch $pane -> $cwd wo=$(basename "$wo")" \
    | tee -a "$LOGDIR/dispatch.log"
  (
    local start_ec=0 dispatch_ec=0
    # shellcheck disable=SC1090
    source "$glm_bounded"
    glm_four_abort_lane() {
      local cleanup_ec=0 result_ec=143
      trap - HUP INT TERM
      glm_bounded_stop_and_wait TERM || cleanup_ec=$?
      test "$cleanup_ec" -eq 0 || result_ec=125
      glm_four_write_result "$pane" "$result_ec"
      exit "$result_ec"
    }
    trap glm_four_abort_lane HUP INT TERM
    GLM_BOUNDED_LOG="$LOGDIR/$pane.manager.log"
    export GLM_BOUNDED_LOG
    set +e
    glm_bounded_start "$GLM_LANE_TIMEOUT_SECONDS" "$glm_dispatch" \
      "${dispatch_args[@]}"
    start_ec=$?
    if test "$start_ec" -ne 0; then
      glm_bounded_stop_and_wait TERM || true
      glm_four_write_result "$pane" "$start_ec"
      exit "$start_ec"
    fi
    glm_bounded_wait
    dispatch_ec=$?
    if glm_bounded_exit_is_timeout "$dispatch_ec" \
      && ! glm_four_recover_timed_out_acquisition \
        "$pane" "$cwd" "$task" "$branch" "$base"; then
      dispatch_ec=125
    fi
    set -e
    trap - HUP INT TERM
    glm_four_write_result "$pane" "$dispatch_ec"
    exit "$dispatch_ec"
  ) &
  manager_pid=$!
  glm_four_manager_pids+=("$manager_pid")
  glm_four_manager_lanes+=("$pane")
  echo "$manager_pid" >"$LOGDIR/$pane.manager.pid"
}

glm_four_stop_managers() {
  local pid
  test "${#glm_four_manager_pids[@]}" -gt 0 || return 0
  for pid in "${glm_four_manager_pids[@]}"; do
    kill -TERM "$pid" 2>/dev/null || true
  done
  for pid in "${glm_four_manager_pids[@]}"; do
    wait "$pid" 2>/dev/null || true
  done
}

glm_four_wait_all() {
  local index pid lane ec first_ec=0
  for ((index = 0; index < ${#glm_four_manager_pids[@]}; index++)); do
    pid="${glm_four_manager_pids[$index]}"
    lane="${glm_four_manager_lanes[$index]}"
    set +e
    wait "$pid"
    ec=$?
    set -e
    echo "finished $lane exit=$ec result=$LOGDIR/$lane.result.env"
    if test "$ec" -ne 0 && test "$first_ec" -eq 0; then
      first_ec="$ec"
    fi
  done
  return "$first_ec"
}

glm_four_run() {
  local specs=("$@") index pane wo ec
  test "$(( ${#specs[@]} % 2 ))" -eq 0 || {
    echo "glm_four_run requires lane / WORK ORDER pairs" >&2
    return 2
  }
  mkdir -p "$LOGDIR"

  # Validate all identities before any writer starts.
  for ((index = 0; index < ${#specs[@]}; index += 2)); do
    pane="${specs[$index]}"
    wo="${specs[$((index + 1))]}"
    glm_four_validate_lane "$pane" "$wo"
  done

  trap 'glm_four_stop_managers; exit 129' HUP
  trap 'glm_four_stop_managers; exit 130' INT
  trap 'glm_four_stop_managers; exit 143' TERM
  for ((index = 0; index < ${#specs[@]}; index += 2)); do
    pane="${specs[$index]}"
    wo="${specs[$((index + 1))]}"
    glm_four_start_lane "$pane" "$wo"
  done
  set +e
  glm_four_wait_all
  ec=$?
  set -e
  trap - HUP INT TERM
  return "$ec"
}
