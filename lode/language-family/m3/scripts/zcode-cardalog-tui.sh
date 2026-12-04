#!/usr/bin/env bash
# Pane D: CardaLog zcode TUI in an exact task worktree.
set -euo pipefail
ROOT="${CABOL_CARDALOG_ROOT:?set CABOL_CARDALOG_ROOT to a task worktree}"
TASK="${CABOL_CARDALOG_TASK:-${CABOL_FE_TASK:-}}"
BRANCH="${CABOL_CARDALOG_BRANCH:-${CABOL_FE_BRANCH:-}}"
BASE="${CABOL_CARDALOG_BASE:-${CABOL_FE_BASE:-}}"
CTRL="${CABOL_CTRL_ROOT:-}"
ZCODE="${ZCODE_BIN:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
GUARD="$SCRIPT_DIR/fe-task-guard.sh"
: "${TASK:?set CABOL_CARDALOG_TASK or CABOL_FE_TASK}"
: "${BRANCH:?set CABOL_CARDALOG_BRANCH or CABOL_FE_BRANCH}"
: "${BASE:?set CABOL_CARDALOG_BASE or CABOL_FE_BASE}"
export CABOL_FE_PANE=cardalog
echo "CardaLog zcode TUI cwd=$ROOT"
echo "ACL: write only src/cardalog test/cardalog lode/language-family (and related docs)"
echo "ROLE: prototype (not product track)"
guard_args=(run --lane cardalog --task "$TASK" --path "$ROOT" \
  --branch "$BRANCH" --base "$BASE")
test -z "$CTRL" || guard_args+=(--controller-root "$CTRL")
test "${CABOL_FE_RECOVER_STALE_LOCK:-0}" = 1 \
  && guard_args+=(--recover-stale-lock)
guard_args+=(-- node "$ZCODE" tui --cwd "$ROOT" "$@")
exec "$GUARD" "${guard_args[@]}"
