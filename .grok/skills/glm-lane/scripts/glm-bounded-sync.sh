#!/usr/bin/env bash
# Start sync glm-dispatch under default GNU timeout PG semantics (no --foreground).
# Source from canary wrappers and regression tests; do not run directly.
set -euo pipefail

GLM_BOUNDED_PID=""
GLM_BOUNDED_PGID=""
GLM_BOUNDED_WRAPPER_PGID=""

glm_bounded_wrapper_pgid() {
  ps -o pgid= -p "$$" | tr -d ' '
}

# Env: GLM_BOUNDED_LOG — optional file to append timeout/dispatch stdout+stderr.
# glm_bounded_start TIMEOUT_SEC DISPATCH [dispatch args...]
glm_bounded_start() {
  local timeout_sec="$1"
  local dispatch="$2"
  shift 2

  GLM_BOUNDED_WRAPPER_PGID="$(glm_bounded_wrapper_pgid)"
  [[ -n "$GLM_BOUNDED_WRAPPER_PGID" ]] || {
    echo "glm-bounded-sync: empty wrapper pgid" >&2
    return 1
  }

  if [[ -n "${GLM_BOUNDED_LOG:-}" ]]; then
    timeout "$timeout_sec" "$dispatch" "$@" >>"$GLM_BOUNDED_LOG" 2>&1 &
  else
    timeout "$timeout_sec" "$dispatch" "$@" &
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
  local ec=0
  wait "$GLM_BOUNDED_PID" || ec=$?
  return "$ec"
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
