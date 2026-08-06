#!/usr/bin/env bash
# Pane D: CardaLog prototype zcode TUI (glm-5.2 via ZCode app bundle).
# Write ACL: prefer src/cardalog/, test/cardalog/, lode/language-family/m3/
# Cwd defaults to main cabol repo (no separate worktree required yet).
set -euo pipefail
ROOT="${CABOL_CARDALOG_ROOT:-${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}}"
ZCODE="${ZCODE_BIN:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
if [[ ! -d "$ROOT" ]]; then
  echo "CardaLog root missing: $ROOT" >&2
  exit 1
fi
cd "$ROOT"
export CABOL_FE_PANE=cardalog
echo "CardaLog zcode TUI cwd=$ROOT"
echo "ACL: write only src/cardalog test/cardalog lode/language-family (and related docs)"
echo "ROLE: prototype (not product track)"
exec node "$ZCODE" tui --cwd "$ROOT" "$@"
