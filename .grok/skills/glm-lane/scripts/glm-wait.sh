#!/usr/bin/env bash
# Wait for a glm-dispatch background job; print exit-ish status + tip delta.
# Usage:
#   glm-wait.sh --meta PATH.meta.env [--timeout SEC] [--poll SEC]
#   glm-wait.sh --pidfile PATH --cwd DIR [--timeout SEC]
set -euo pipefail

META=""
PIDF=""
CWD=""
TIMEOUT=1800
POLL=15

while [[ $# -gt 0 ]]; do
  case "$1" in
    --meta) META="${2:?}"; shift 2 ;;
    --pidfile) PIDF="${2:?}"; shift 2 ;;
    --cwd) CWD="${2:?}"; shift 2 ;;
    --timeout) TIMEOUT="${2:?}"; shift 2 ;;
    --poll) POLL="${2:?}"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

if [[ -n "$META" && -f "$META" ]]; then
  # shellcheck disable=SC1090
  source "$META"
  # META sets: LANE CWD BASE_TIP WO LOG PIDF PID (after dispatch)
  PIDF="${PIDF:-}"
  [[ -z "$PIDF" && -n "${LANE:-}" && -n "$META" ]] && \
    PIDF="$(dirname "$META")/${LANE}.pid"
fi

[[ -n "$PIDF" && -f "$PIDF" ]] || { echo "need --meta or --pidfile" >&2; exit 2; }
PID=$(cat "$PIDF")
[[ -n "$PID" ]] || { echo "empty pidfile $PIDF" >&2; exit 2; }

start=$(date +%s)
while kill -0 "$PID" 2>/dev/null; do
  now=$(date +%s)
  if (( now - start > TIMEOUT )); then
    echo "TIMEOUT lane=${LANE:-?} pid=$PID after ${TIMEOUT}s"
    if [[ -n "${LOG:-}" && -f "$LOG" ]]; then
      echo "--- log tail ---"
      tail -40 "$LOG" || true
    fi
    exit 124
  fi
  sleep "$POLL"
done

wait_ec=0
# Process may already be reaped; best-effort.
if [[ -n "${LOG:-}" && -f "$LOG" ]]; then
  if grep -qiE 'HTTP 524|Origin Time-out|ECONNRESET|fatal' "$LOG" 2>/dev/null; then
    wait_ec=1
  fi
fi

END_TIP="nogit"
if [[ -n "${CWD:-}" && -d "${CWD:-}" ]]; then
  END_TIP=$(git -C "$CWD" rev-parse --short HEAD 2>/dev/null || echo "nogit")
fi

echo "DONE lane=${LANE:-?} pid=$PID base=${BASE_TIP:-?} end=$END_TIP"
if [[ -n "${CWD:-}" && -n "${BASE_TIP:-}" && "$BASE_TIP" != "nogit" && "$END_TIP" != "nogit" ]]; then
  echo "--- commits since base ---"
  git -C "$CWD" log --oneline "${BASE_TIP}..HEAD" 2>/dev/null | head -20 || true
  echo "--- dirty (src test examples) ---"
  git -C "$CWD" status --porcelain -- src test examples 2>/dev/null | head -30 || true
fi
if [[ -n "${LOG:-}" && -f "$LOG" ]]; then
  log_bytes=$(wc -c <"$LOG" | tr -d ' ')
  if [[ "$log_bytes" -eq 0 ]]; then
    echo "FAIL: zero-byte GLM log ($LOG)" >&2
    exit 2
  fi
  echo "--- log tail (80) ---"
  tail -80 "$LOG" || true
fi
exit "$wait_ec"
