#!/usr/bin/env bash
# Pane C: Karda zcode TUI in an exact task worktree.
set -euo pipefail
ROOT="${CABOL_KARDA_ROOT:?set CABOL_KARDA_ROOT to a task worktree}"
TASK="${CABOL_KARDA_TASK:-${CABOL_FE_TASK:-}}"
BRANCH="${CABOL_KARDA_BRANCH:-${CABOL_FE_BRANCH:-}}"
BASE="${CABOL_KARDA_BASE:-${CABOL_FE_BASE:-}}"
CTRL="${CABOL_CTRL_ROOT:-}"
ZCODE="${ZCODE_BIN:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
GUARD="$SCRIPT_DIR/fe-task-guard.sh"
: "${TASK:?set CABOL_KARDA_TASK or CABOL_FE_TASK}"
: "${BRANCH:?set CABOL_KARDA_BRANCH or CABOL_FE_BRANCH}"
: "${BASE:?set CABOL_KARDA_BASE or CABOL_FE_BASE}"
export CABOL_FE_PANE=karda
echo "Karda zcode TUI cwd=$ROOT"
echo "ACL: write only src/karda test/karda lode/language-family (and related docs)"
echo "ROLE: prototype (not product track)"
guard_args=(run --lane karda --task "$TASK" --path "$ROOT" \
  --branch "$BRANCH" --base "$BASE")
test -z "$CTRL" || guard_args+=(--controller-root "$CTRL")
test "${CABOL_FE_RECOVER_STALE_LOCK:-0}" = 1 \
  && guard_args+=(--recover-stale-lock)
guard_args+=(-- node "$ZCODE" tui --cwd "$ROOT" "$@")
exec "$GUARD" "${guard_args[@]}"
