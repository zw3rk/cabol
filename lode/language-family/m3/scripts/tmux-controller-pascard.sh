#!/usr/bin/env bash
# Experimental layout after Gate 3 smoke: [controller][B PasCard]
# Full A/B/C/D still requires Gate 4+ packages and policy.
set -euo pipefail
SESSION="${FAMILY_TMUX_SESSION:-cabol-family}"
ROOT_CTRL="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
ROOT_PC="${CABOL_PASCARD_ROOT:-/Users/angerman/Projects/zw3rk/cabol-pascard}"
ZCODE="${ZCODE_BIN:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if tmux has-session -t "$SESSION" 2>/dev/null; then
  echo "session $SESSION exists; attach: tmux attach -t $SESSION"
  exit 0
fi

tmux new-session -d -s "$SESSION" -n controller -c "$ROOT_CTRL"
# bottom pane for PasCard
tmux split-window -v -t "$SESSION:controller" -c "$ROOT_PC"
tmux send-keys -t "$SESSION:controller.1" "bash '$SCRIPT_DIR/zcode-pascard-tui.sh'" C-m
tmux select-pane -t "$SESSION:controller.0"
tmux attach -t "$SESSION"
