#!/usr/bin/env bash
# Short-slice concurrent GLM dispatch (bounded turns, small prompts).
set -euo pipefail
ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
BASE="${CABOL_WORKTREE_BASE:-/Users/angerman/Projects/zw3rk}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
LOGDIR="${1:-$ROOT/.scratch/glm-four-short}"
mkdir -p "$LOGDIR"

dispatch() {
  local pane="$1" cwd="$2" wo="$3"
  local log="$LOGDIR/${pane}.log"
  local dest="$cwd/lode/language-family/m4/$(basename "$wo")"
  mkdir -p "$(dirname "$dest")"
  cp "$wo" "$dest"
  local prompt
  prompt="You are GLM FE pane ${pane}. Execute this SHORT work order fully.
Work only under the ACL in the WO. Prefer small edits + make test.
Commit when green. Do not mark multi-language goal complete.

$(cat "$wo")"
  echo "dispatch $pane → $cwd" | tee -a "$LOGDIR/dispatch.log"
  (
    # Option order matters for Electron wrapper; avoid unsupported flags.
    # Attach WO file so the prompt body stays short (fewer timeouts).
    stdbuf -oL -eL env ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
      --cwd "$cwd" \
      --mode yolo \
      --attach "$dest" \
      --prompt "GLM FE pane ${pane}: execute the attached WORK ORDER file completely. ACL as in the WO. make test green, commit, exit. No goal-complete."
  ) >"$log" 2>&1 &
  echo $! >"$LOGDIR/${pane}.pid"
  echo "started $pane pid=$(cat "$LOGDIR/${pane}.pid")"
}

dispatch pascard  "$BASE/cabol-pascard"  "$ROOT/lode/language-family/m4/WO-PASCARD-SLICE.md"
dispatch adabasic "$BASE/cabol-adabasic" "$ROOT/lode/language-family/m4/WO-ADABASIC-SLICE.md"
dispatch karda    "$BASE/cabol-karda"    "$ROOT/lode/language-family/m4/WO-KARDA-SLICE.md"
dispatch cardalog "$BASE/cabol-cardalog" "$ROOT/lode/language-family/m4/WO-CARDALOG-SLICE.md"
ls -la "$LOGDIR"
