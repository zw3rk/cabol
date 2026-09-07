#!/usr/bin/env bash
# Experimental layout after Gate 3 smoke: [controller][B PasCard]
# Full A/B/C/D still requires Gate 4+ packages and policy.
set -euo pipefail
SESSION="${FAMILY_TMUX_SESSION:-cabol-family}"
ROOT_CTRL="${CABOL_CTRL_ROOT:?set CABOL_CTRL_ROOT explicitly}"
ROOT_PC="${CABOL_PASCARD_ROOT:?set CABOL_PASCARD_ROOT to a task worktree}"
TASK="${CABOL_PASCARD_TASK:?set CABOL_PASCARD_TASK}"
BRANCH="${CABOL_PASCARD_BRANCH:?set CABOL_PASCARD_BRANCH}"
BASE="${CABOL_PASCARD_BASE:?set CABOL_PASCARD_BASE to an exact 40-hex commit}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GUARD="$SCRIPT_DIR/fe-task-guard.sh"

"$GUARD" check --lane pascard --task "$TASK" --path "$ROOT_PC" \
  --branch "$BRANCH" --base "$BASE" --controller-root "$ROOT_CTRL"

if tmux has-session -t "$SESSION" 2>/dev/null; then
  echo "session $SESSION exists; attach: tmux attach -t $SESSION"
  exit 0
fi

tmux new-session -d -s "$SESSION" -n controller -c "$ROOT_CTRL"
# bottom pane for PasCard
tmux split-window -v -t "$SESSION:controller" -c "$ROOT_PC"
printf -v launch 'env CABOL_CTRL_ROOT=%q CABOL_PASCARD_ROOT=%q CABOL_PASCARD_TASK=%q CABOL_PASCARD_BRANCH=%q CABOL_PASCARD_BASE=%q bash %q' \
  "$ROOT_CTRL" "$ROOT_PC" "$TASK" "$BRANCH" "$BASE" \
  "$SCRIPT_DIR/zcode-pascard-tui.sh"
tmux send-keys -t "$SESSION:controller.1" "$launch" C-m
tmux select-pane -t "$SESSION:controller.0"
tmux attach -t "$SESSION"
