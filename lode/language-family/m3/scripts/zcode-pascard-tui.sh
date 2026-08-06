#!/usr/bin/env bash
# Pane B: PasCard-only zcode TUI (glm-5.2 via ZCode app bundle).
# Write ACL: prefer src/pascard/, test/pascard/, lode/language-family/m3/
set -euo pipefail
ROOT="${CABOL_PASCARD_ROOT:-/Users/angerman/Projects/zw3rk/cabol-pascard}"
ZCODE="${ZCODE_BIN:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
if [[ ! -d "$ROOT" ]]; then
  echo "PasCard worktree missing: $ROOT" >&2
  echo "Create with: git worktree add ... family/pascard-dev" >&2
  exit 1
fi
cd "$ROOT"
export CABOL_FE_PANE=pascard
echo "PasCard zcode TUI cwd=$ROOT"
echo "ACL: write only src/pascard test/pascard lode/language-family/m3 (and related docs)"
exec node "$ZCODE" tui --cwd "$ROOT" "$@"
