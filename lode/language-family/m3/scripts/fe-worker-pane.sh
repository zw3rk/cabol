#!/usr/bin/env bash
# FE worker pane for controller-supervised glm-5.2 (headless).
# Full TUI is currently broken in app CLI bundle (@zcode/tui missing).
set -euo pipefail
PANE="${1:?usage: fe-worker-pane.sh <adabasic|pascard|karda|cardalog>}"
ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
GUARD="$SCRIPT_DIR/fe-task-guard.sh"

# Prefer dedicated worktrees so parallel GLM panes never share one cwd.
# Setup: see GOAL-FULL-M3-FE.md (family/*-dev branches under cabol-*).
case "$PANE" in
  pascard)
    CWD="${CABOL_PASCARD_ROOT:?set CABOL_PASCARD_ROOT to a task worktree}"
    TASK="${CABOL_PASCARD_TASK:-${CABOL_FE_TASK:-}}"
    BRANCH="${CABOL_PASCARD_BRANCH:-${CABOL_FE_BRANCH:-}}"
    BASE="${CABOL_PASCARD_BASE:-${CABOL_FE_BASE:-}}"
    ROLE=product
    ACL="src/pascard test/pascard examples/pascard"
    ;;
  adabasic)
    CWD="${CABOL_ADABASIC_ROOT:?set CABOL_ADABASIC_ROOT to a task worktree}"
    TASK="${CABOL_ADABASIC_TASK:-${CABOL_FE_TASK:-}}"
    BRANCH="${CABOL_ADABASIC_BRANCH:-${CABOL_FE_BRANCH:-}}"
    BASE="${CABOL_ADABASIC_BASE:-${CABOL_FE_BASE:-}}"
    ROLE=prototype
    ACL="src/adabasic test/adabasic"
    ;;
  karda)
    CWD="${CABOL_KARDA_ROOT:?set CABOL_KARDA_ROOT to a task worktree}"
    TASK="${CABOL_KARDA_TASK:-${CABOL_FE_TASK:-}}"
    BRANCH="${CABOL_KARDA_BRANCH:-${CABOL_FE_BRANCH:-}}"
    BASE="${CABOL_KARDA_BASE:-${CABOL_FE_BASE:-}}"
    ROLE=prototype
    ACL="src/karda test/karda"
    ;;
  cardalog)
    CWD="${CABOL_CARDALOG_ROOT:?set CABOL_CARDALOG_ROOT to a task worktree}"
    TASK="${CABOL_CARDALOG_TASK:-${CABOL_FE_TASK:-}}"
    BRANCH="${CABOL_CARDALOG_BRANCH:-${CABOL_FE_BRANCH:-}}"
    BASE="${CABOL_CARDALOG_BASE:-${CABOL_FE_BASE:-}}"
    ROLE=prototype
    ACL="src/cardalog test/cardalog"
    ;;
  *)
    echo "unknown pane: $PANE" >&2; exit 1
    ;;
esac

: "${TASK:?set the lane TASK or CABOL_FE_TASK}"
: "${BRANCH:?set the lane BRANCH or CABOL_FE_BRANCH}"
: "${BASE:?set the lane BASE or CABOL_FE_BASE}"
"$GUARD" check --lane "$PANE" --task "$TASK" --path "$CWD" \
  --branch "$BRANCH" --base "$BASE" --controller-root "$ROOT"

export CABOL_FE_PANE="$PANE"
export CABOL_FE_ROLE="$ROLE"
export CABOL_FE_ACL="$ACL"
cd "$CWD"

zrun() {
  # usage: zrun 'prompt text'
  local prompt="${1:?prompt required}"
  local guard_args=(run --lane "$PANE" --task "$TASK" --path "$CWD" \
    --branch "$BRANCH" --base "$BASE" --controller-root "$ROOT")
  test "${CABOL_FE_RECOVER_STALE_LOCK:-0}" = 1 \
    && guard_args+=(--recover-stale-lock)
  guard_args+=(-- env ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
    --cwd "$CWD" --mode yolo --prompt "$prompt")
  "$GUARD" "${guard_args[@]}"
}
export CWD TASK BRANCH BASE ROOT PANE ZAPP ZJS GUARD
export -f zrun

cat <<BANNER
══════════════════════════════════════════════════════════
 FE PANE: $PANE   role=$ROLE
 cwd:     $CWD
 ACL:     write only → $ACL
 model:   glm-5.2 via headless zcode (TUI unavailable: @zcode/tui missing)
 controller: Grok pane above — will send work / monitor
══════════════════════════════════════════════════════════
Helpers:
  zrun 'your prompt'     # one-shot headless glm-5.2 in this FE cwd
  make test-$PANE        # if target exists (pascard|adabasic|karda|cardalog)
BANNER

# stay interactive
exec bash -i
