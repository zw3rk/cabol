#!/usr/bin/env bash
# Snapshot status of one or more glm-dispatch jobs.
# Usage:
#   glm-status.sh --logdir DIR
#   glm-status.sh --meta PATH.meta.env
set -euo pipefail

LOGDIR=""
META=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --logdir) LOGDIR="${2:?}"; shift 2 ;;
    --meta) META="${2:?}"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

print_one() {
  local meta="$1"
  # shellcheck disable=SC1090
  source "$meta"
  local st=dead
  if [[ -n "${PID:-}" ]] && kill -0 "$PID" 2>/dev/null; then st=run; fi
  local tip="nogit"
  if [[ -n "${CWD:-}" && -d "${CWD:-}" ]]; then
    tip=$(git -C "$CWD" rev-parse --short HEAD 2>/dev/null || echo "nogit")
  fi
  local dirty=0
  if [[ -n "${CWD:-}" && -d "${CWD:-}" ]]; then
    dirty=$(git -C "$CWD" status --porcelain -- src test examples 2>/dev/null | wc -l | tr -d ' ')
  fi
  local logb=0
  [[ -n "${LOG:-}" && -f "${LOG:-}" ]] && logb=$(wc -c <"$LOG" | tr -d ' ')
  printf 'lane=%s st=%s pid=%s base=%s tip=%s dirty=%s logbytes=%s cwd=%s\n' \
    "${LANE:-?}" "$st" "${PID:-}" "${BASE_TIP:-}" "$tip" "$dirty" "$logb" "${CWD:-}"
}

if [[ -n "$META" ]]; then
  print_one "$META"
  exit 0
fi

[[ -n "$LOGDIR" && -d "$LOGDIR" ]] || { echo "need --logdir or --meta" >&2; exit 2; }
shopt -s nullglob
for m in "$LOGDIR"/*.meta.env; do
  print_one "$m"
done
