#!/usr/bin/env bash
# EXPERIMENTAL — full 5-pane layout (controller + A B C D).
#
# *** GATE WARNING ***
# Full layout is for smoke prototypes only. Do NOT treat A/C/D as product
# peers of B (PasCard). Gate 3 is advanced but not fully “boring”; Gate 4
# packages exist as smokes; Gate 5 role policy is not operational.
# Prefer: ./tmux-controller-pascard.sh  (controller + B only)
# See: ../TMUX-CONTROLLER-LAYOUT.md
set -euo pipefail

echo "============================================================"
echo " EXPERIMENTAL: controller + four FE panes (A B C D)"
echo " Gate warning: smoke prototypes only — not full product layout."
echo " Prefer controller+B until Gate 3 is boring and Gate 5 is live."
echo "============================================================"
echo

SESSION="${FAMILY_TMUX_SESSION:-cabol-family}"
ROOT_CTRL="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
ROOT_PC="${CABOL_PASCARD_ROOT:?set CABOL_PASCARD_ROOT to a task worktree}"
ROOT_AB="${CABOL_ADABASIC_ROOT:?set CABOL_ADABASIC_ROOT to a task worktree}"
ROOT_KA="${CABOL_KARDA_ROOT:?set CABOL_KARDA_ROOT to a task worktree}"
ROOT_CL="${CABOL_CARDALOG_ROOT:?set CABOL_CARDALOG_ROOT to a task worktree}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GUARD="$SCRIPT_DIR/fe-task-guard.sh"

check_lane() {
  local lane="$1" path="$2" task="$3" branch="$4" base="$5"
  "$GUARD" check --lane "$lane" --task "$task" --path "$path" \
    --branch "$branch" --base "$base" --controller-root "$ROOT_CTRL"
}

: "${CABOL_PASCARD_TASK:?set CABOL_PASCARD_TASK}"
: "${CABOL_PASCARD_BRANCH:?set CABOL_PASCARD_BRANCH}"
: "${CABOL_PASCARD_BASE:?set CABOL_PASCARD_BASE}"
: "${CABOL_ADABASIC_TASK:?set CABOL_ADABASIC_TASK}"
: "${CABOL_ADABASIC_BRANCH:?set CABOL_ADABASIC_BRANCH}"
: "${CABOL_ADABASIC_BASE:?set CABOL_ADABASIC_BASE}"
: "${CABOL_KARDA_TASK:?set CABOL_KARDA_TASK}"
: "${CABOL_KARDA_BRANCH:?set CABOL_KARDA_BRANCH}"
: "${CABOL_KARDA_BASE:?set CABOL_KARDA_BASE}"
: "${CABOL_CARDALOG_TASK:?set CABOL_CARDALOG_TASK}"
: "${CABOL_CARDALOG_BRANCH:?set CABOL_CARDALOG_BRANCH}"
: "${CABOL_CARDALOG_BASE:?set CABOL_CARDALOG_BASE}"

check_lane pascard "$ROOT_PC" "$CABOL_PASCARD_TASK" \
  "$CABOL_PASCARD_BRANCH" "$CABOL_PASCARD_BASE"
check_lane adabasic "$ROOT_AB" "$CABOL_ADABASIC_TASK" \
  "$CABOL_ADABASIC_BRANCH" "$CABOL_ADABASIC_BASE"
check_lane karda "$ROOT_KA" "$CABOL_KARDA_TASK" \
  "$CABOL_KARDA_BRANCH" "$CABOL_KARDA_BASE"
check_lane cardalog "$ROOT_CL" "$CABOL_CARDALOG_TASK" \
  "$CABOL_CARDALOG_BRANCH" "$CABOL_CARDALOG_BASE"

export CABOL_PASCARD_ROOT CABOL_PASCARD_TASK CABOL_PASCARD_BRANCH CABOL_PASCARD_BASE
export CABOL_ADABASIC_ROOT CABOL_ADABASIC_TASK CABOL_ADABASIC_BRANCH CABOL_ADABASIC_BASE
export CABOL_KARDA_ROOT CABOL_KARDA_TASK CABOL_KARDA_BRANCH CABOL_KARDA_BASE
export CABOL_CARDALOG_ROOT CABOL_CARDALOG_TASK CABOL_CARDALOG_BRANCH CABOL_CARDALOG_BASE
echo "cwd map: A=$ROOT_AB B=$ROOT_PC C=$ROOT_KA D=$ROOT_CL"

if tmux has-session -t "$SESSION" 2>/dev/null; then
  echo "session $SESSION exists; attach: tmux attach -t $SESSION"
  exit 0
fi

# Top: controller
tmux new-session -d -s "$SESSION" -n controller -c "$ROOT_CTRL"

# Bottom FE strip: A | B | C | D (left → right)
tmux split-window -v -t "$SESSION:controller" -c "$ROOT_AB"
tmux select-pane -t "$SESSION:controller.1"
tmux split-window -h -t "$SESSION:controller.1" -c "$ROOT_PC"
tmux select-pane -t "$SESSION:controller.2"
tmux split-window -h -t "$SESSION:controller.2" -c "$ROOT_KA"
tmux select-pane -t "$SESSION:controller.3"
tmux split-window -h -t "$SESSION:controller.3" -c "$ROOT_CL"

# After sequential right-splits: .0 top, .1 A, .2 B, .3 C, .4 D
tmux send-keys -t "$SESSION:controller.1" "bash '$SCRIPT_DIR/zcode-adabasic-tui.sh'" C-m
tmux send-keys -t "$SESSION:controller.2" "bash '$SCRIPT_DIR/zcode-pascard-tui.sh'" C-m
tmux send-keys -t "$SESSION:controller.3" "bash '$SCRIPT_DIR/zcode-karda-tui.sh'" C-m
tmux send-keys -t "$SESSION:controller.4" "bash '$SCRIPT_DIR/zcode-cardalog-tui.sh'" C-m

tmux select-pane -t "$SESSION:controller.0"
tmux attach -t "$SESSION"
