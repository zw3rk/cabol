#!/usr/bin/env bash
# FE worker pane for controller-supervised glm-5.2 (headless).
# Full TUI is currently broken in app CLI bundle (@zcode/tui missing).
set -euo pipefail
PANE="${1:?usage: fe-worker-pane.sh <adabasic|pascard|karda|cardalog>}"
ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"

case "$PANE" in
  pascard)
    CWD="${CABOL_PASCARD_ROOT:-/Users/angerman/Projects/zw3rk/cabol-pascard}"
    ROLE=product
    ACL="src/pascard test/pascard lode/language-family/m3"
    ;;
  adabasic)
    CWD="$ROOT"; ROLE=prototype; ACL="src/adabasic test/adabasic"
    ;;
  karda)
    CWD="$ROOT"; ROLE=prototype; ACL="src/karda test/karda"
    ;;
  cardalog)
    CWD="$ROOT"; ROLE=prototype; ACL="src/cardalog test/cardalog"
    ;;
  *)
    echo "unknown pane: $PANE" >&2; exit 1
    ;;
esac

export CABOL_FE_PANE="$PANE"
export CABOL_FE_ROLE="$ROLE"
export CABOL_FE_ACL="$ACL"
cd "$CWD" 2>/dev/null || cd "$ROOT"

zrun() {
  # usage: zrun 'prompt text'
  local prompt="${1:?prompt required}"
  ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
    --cwd "$CWD" \
    --mode yolo \
    --prompt "$prompt"
}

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
