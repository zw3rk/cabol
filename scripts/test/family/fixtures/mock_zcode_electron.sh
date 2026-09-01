#!/usr/bin/env bash
# Mock ZCode electron entry for glm-dispatch regression tests.
# Set MOCK_GLM_MODE: ok | zero | fail | slow | hang | stubborn | orphan | commit
set -euo pipefail

if [[ -n "${MOCK_GLM_PIDFILE:-}" ]]; then
  echo $$ >"$MOCK_GLM_PIDFILE"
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

case "${MOCK_GLM_MODE:-ok}" in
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
      echo "$BASHPID" >"$MOCK_GLM_ORPHAN_PIDFILE"
      exec sleep "${MOCK_GLM_HANG_SECONDS:-120}"
    ) &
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
