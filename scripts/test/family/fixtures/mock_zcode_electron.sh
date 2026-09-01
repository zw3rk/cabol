#!/usr/bin/env bash
# Mock ZCode electron entry for glm-dispatch regression tests.
# Set MOCK_GLM_MODE: ok | zero | fail | slow | hang | stubborn | orphan | commit
set -euo pipefail

mock_pidfile="${MOCK_GLM_PIDFILE:-}"
if [[ -z "$mock_pidfile" && -n "${MOCK_GLM_PIDDIR:-}" ]]; then
  mock_pidfile="$MOCK_GLM_PIDDIR/${CABOL_FE_LANE:-unknown}.pid"
fi
if [[ -n "$mock_pidfile" ]]; then
  mkdir -p "$(dirname "$mock_pidfile")"
  echo $$ >"$mock_pidfile"
fi

shift || true # zcode.cjs path (ignored)

CWD=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --cwd)
      CWD="${2:-}"
      shift 2
      ;;
    --prompt | --mode | --attach)
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

mock_mode_var="MOCK_GLM_MODE_$(printf '%s' "${CABOL_FE_LANE:-}" \
  | tr '[:lower:]' '[:upper:]')"
mock_mode="${!mock_mode_var:-${MOCK_GLM_MODE:-ok}}"

case "$mock_mode" in
  zero)
    ;;
  fail)
    echo "mock-zcode: fatal error" >&2
    exit 1
    ;;
  slow)
    sleep "${MOCK_GLM_SLOW_SECONDS:-2}"
    echo "mock-zcode: slow ok"
    ;;
  hang)
    sleep "${MOCK_GLM_HANG_SECONDS:-120}"
    echo "mock-zcode: hang finished"
    ;;
  stubborn)
    # Model a CLI that ignores timeout's TERM. The bounded wrapper must still
    # escalate to KILL and reap the complete process group.
    trap '' TERM
    while :; do
      sleep 1 || true
    done
    ;;
  orphan)
    [[ -n "${MOCK_GLM_ORPHAN_PIDFILE:-}" ]] || {
      echo "mock-zcode: MOCK_GLM_ORPHAN_PIDFILE is required" >&2
      exit 2
    }
    (
      trap '' HUP
      exec sleep "${MOCK_GLM_HANG_SECONDS:-120}"
    ) &
    echo "$!" >"$MOCK_GLM_ORPHAN_PIDFILE"
    echo "mock-zcode: direct child exited; descendant remains"
    ;;
  commit)
    if [[ -n "$CWD" ]] \
      && git -C "$CWD" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      git -C "$CWD" commit --allow-empty -m "mock glm lane commit" >/dev/null 2>&1 || true
    fi
    echo "mock-zcode: committed"
    ;;
  *)
    echo "mock-zcode: ok output"
    ;;
esac
exit 0
