#!/usr/bin/env bash
# Start sync glm-dispatch under default GNU timeout PG semantics (no --foreground).
# Source from canary wrappers and regression tests; do not run directly.
set -euo pipefail

GLM_BOUNDED_PID=""
GLM_BOUNDED_PGID=""
GLM_BOUNDED_WRAPPER_PGID=""
GLM_BOUNDED_REAP_TERM_POLLS=200

glm_bounded_wrapper_pgid() {
  ps -o pgid= -p "$$" | tr -d ' '
}

# Env: GLM_BOUNDED_LOG — optional file to append timeout/dispatch stdout+stderr.
# glm_bounded_start TIMEOUT_SEC DISPATCH [dispatch args...]
glm_bounded_start() {
  local timeout_sec="$1"
  local dispatch="$2"
  local kill_after="${GLM_BOUNDED_KILL_AFTER_SECONDS:-10}"
  local guard_signal_polls=""
  local minimum_timeout_grace="" timeout_kill_after=""
  shift 2

  # The FE guard owns a nested, generation-anchored writer process group.
  # Give it time to forward TERM and reap that group, but make its KILL
  # escalation finish before GNU timeout kills the guard itself. Reserve only
  # one quarter of the requested grace for writer polling; the outer timeout
  # grace below is enlarged when needed to protect lock retirement.
  [[ "$kill_after" =~ ^[0-9]+$ && "$kill_after" -gt 0 ]] || {
    echo "glm-bounded-sync: GLM_BOUNDED_KILL_AFTER_SECONDS must be positive" >&2
    return 2
  }
  guard_signal_polls="$((kill_after * 5))"
  guard_signal_polls="${CABOL_FE_SIGNAL_KILL_POLLS:-$guard_signal_polls}"
  if [[ "$guard_signal_polls" =~ ^[0-9]+$ ]]; then
    # The outer owner must not return before the guard has completed its own
    # nested writer TERM/KILL sequence. Keep a ten-second lower bound for the
    # acquisition trap and atomic lock retirement under scheduler load.
    GLM_BOUNDED_REAP_TERM_POLLS="$((guard_signal_polls + 40))"
    if test "$GLM_BOUNDED_REAP_TERM_POLLS" -lt 200; then
      GLM_BOUNDED_REAP_TERM_POLLS=200
    fi
  else
    GLM_BOUNDED_REAP_TERM_POLLS=200
  fi
  # GNU timeout's KILL grace must outlive the guard's nested writer cleanup.
  # Round the 50ms poll budget up to seconds, then preserve at least ten seconds
  # for acquisition teardown and atomic lock retirement under scheduler load.
  minimum_timeout_grace="$(( (GLM_BOUNDED_REAP_TERM_POLLS + 19) / 20 ))"
  if test "$minimum_timeout_grace" -lt 10; then
    minimum_timeout_grace=10
  fi
  timeout_kill_after="$kill_after"
  if test "$timeout_kill_after" -lt "$minimum_timeout_grace"; then
    timeout_kill_after="$minimum_timeout_grace"
  fi

  GLM_BOUNDED_WRAPPER_PGID="$(glm_bounded_wrapper_pgid)"
  [[ -n "$GLM_BOUNDED_WRAPPER_PGID" ]] || {
    echo "glm-bounded-sync: empty wrapper pgid" >&2
    return 1
  }

  if [[ -n "${GLM_BOUNDED_LOG:-}" ]]; then
    CABOL_FE_SIGNAL_KILL_POLLS="$guard_signal_polls" \
      timeout --kill-after="${timeout_kill_after}s" "$timeout_sec" "$dispatch" "$@" \
        >>"$GLM_BOUNDED_LOG" 2>&1 &
  else
    CABOL_FE_SIGNAL_KILL_POLLS="$guard_signal_polls" \
      timeout --kill-after="${timeout_kill_after}s" "$timeout_sec" "$dispatch" "$@" &
  fi
  GLM_BOUNDED_PID=$!
  glm_bounded_refresh_pgid
  glm_bounded_assert_boundary "$timeout_sec"
}

glm_bounded_refresh_pgid() {
  GLM_BOUNDED_PGID="$(ps -o pgid= -p "$GLM_BOUNDED_PID" 2>/dev/null | tr -d ' ' || true)"
}

# Assert timeout owns an isolated process group distinct from the wrapper shell.
glm_bounded_assert_boundary() {
  local timeout_sec="${1:-?}"

  [[ -n "$GLM_BOUNDED_PID" ]] || {
    echo "glm-bounded-sync: missing bounded pid" >&2
    return 1
  }
  glm_bounded_refresh_pgid
  [[ -n "$GLM_BOUNDED_PGID" ]] || {
    echo "glm-bounded-sync: empty pipeline_pgid" >&2
    return 1
  }
  if [[ "$GLM_BOUNDED_PGID" == "$GLM_BOUNDED_WRAPPER_PGID" ]]; then
    echo "glm-bounded-sync: pipeline_pgid equals wrapper pgid ($GLM_BOUNDED_PGID)" >&2
    return 1
  fi
  if [[ "$GLM_BOUNDED_PID" != "$GLM_BOUNDED_PGID" ]]; then
    echo "glm-bounded-sync: timeout pid $GLM_BOUNDED_PID is not PG leader ($GLM_BOUNDED_PGID)" >&2
    return 1
  fi
  return 0
}

# Assert PID (e.g. mock GLM child) shares the timeout boundary PG while running.
glm_bounded_assert_descendant_pgid() {
  local pid="$1"
  local label="${2:-descendant}"
  local pgid

  [[ -n "$GLM_BOUNDED_PGID" ]] || {
    echo "glm-bounded-sync: no pipeline_pgid for $label" >&2
    return 1
  }
  pgid="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ' || true)"
  [[ -n "$pgid" ]] || {
    echo "glm-bounded-sync: $label pid $pid has no pgid" >&2
    return 1
  }
  if [[ "$pgid" != "$GLM_BOUNDED_PGID" ]]; then
    echo "glm-bounded-sync: $label pid $pid pgid=$pgid expected=$GLM_BOUNDED_PGID" >&2
    return 1
  fi
  return 0
}

glm_bounded_wait() {
  local ec=0 cleanup_ec=0
  wait "$GLM_BOUNDED_PID" || ec=$?
  glm_bounded_reap_group || cleanup_ec=$?
  if [[ "$cleanup_ec" -ne 0 ]]; then
    return 125
  fi
  return "$ec"
}

# True while any process remains in the timeout-owned process group. This is
# deliberately group-based: the timeout leader can exit before a descendant.
glm_bounded_group_alive() {
  [[ -n "$GLM_BOUNDED_PGID" ]] || return 1
  ps -ax -o pgid=,stat= | awk -v pg="$GLM_BOUNDED_PGID" '
    $1 == pg && $2 !~ /^Z/ { found=1 }
    END { exit !found }
  '
}

# Reap any descendant that survives timeout's own TERM/KILL policy.
glm_bounded_reap_group() {
  local i term_polls="${GLM_BOUNDED_REAP_TERM_POLLS:-200}"
  [[ "$term_polls" =~ ^[0-9]+$ ]] || term_polls=200
  if glm_bounded_group_alive; then
    glm_bounded_kill TERM
    for ((i = 0; i < term_polls; i++)); do
      glm_bounded_group_alive || return 0
      sleep 0.05
    done
    glm_bounded_kill KILL
    for ((i = 0; i < 20; i++)); do
      glm_bounded_group_alive || return 0
      sleep 0.05
    done
  fi
  if glm_bounded_group_alive; then
    echo "glm-bounded-sync: process group $GLM_BOUNDED_PGID survived cleanup" >&2
    return 1
  fi
  return 0
}

# Forward a cooperative stop, reap the timeout leader, then wait for every
# guard/helper in its process group. The guard remains alive while it drains
# its separately anchored writer group, so this is the synchronous signal
# boundary required by controller launchers.
glm_bounded_stop_and_wait() {
  local signal="${1:-TERM}" cleanup_ec=0
  glm_bounded_kill "$signal"
  glm_bounded_reap_group || cleanup_ec=$?
  return "$cleanup_ec"
}

glm_bounded_exit_is_timeout() {
  local ec="$1"
  [[ "$ec" -eq 124 || "$ec" -eq 137 ]]
}

glm_bounded_kill() {
  local sig="${1:-TERM}"
  if [[ -n "$GLM_BOUNDED_PGID" ]]; then
    kill -"$sig" "-${GLM_BOUNDED_PGID}" 2>/dev/null || true
  elif [[ -n "$GLM_BOUNDED_PID" ]]; then
    kill -"$sig" "$GLM_BOUNDED_PID" 2>/dev/null || true
  fi
  if [[ -n "$GLM_BOUNDED_PID" ]]; then
    wait "$GLM_BOUNDED_PID" 2>/dev/null || true
  fi
}
