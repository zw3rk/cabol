#!/usr/bin/env bash
# Pane C: Karda prototype zcode TUI (glm-5.2 via ZCode app bundle).
# Write ACL: prefer src/karda/, test/karda/, lode/language-family/m3/
# Cwd defaults to main cabol repo (no separate worktree required yet).
set -euo pipefail
ROOT="${CABOL_KARDA_ROOT:-${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}}"
ZCODE="${ZCODE_BIN:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
if [[ ! -d "$ROOT" ]]; then
  echo "Karda root missing: $ROOT" >&2
  exit 1
fi
cd "$ROOT"
export CABOL_FE_PANE=karda
echo "Karda zcode TUI cwd=$ROOT"
echo "ACL: write only src/karda test/karda lode/language-family (and related docs)"
echo "ROLE: prototype (not product track)"
exec node "$ZCODE" tui --cwd "$ROOT" "$@"
