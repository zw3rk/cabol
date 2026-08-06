#!/usr/bin/env bash
# Dispatch four concurrent GLM FE workers (isolated worktrees).
# Controller use only — never share one cwd.
set -euo pipefail

ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
BASE="${CABOL_WORKTREE_BASE:-/Users/angerman/Projects/zw3rk}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
LOGDIR="${1:-$ROOT/.scratch/glm-four}"
mkdir -p "$LOGDIR"

if [[ ! -x "$ZAPP" || ! -f "$ZJS" ]]; then
  echo "ZCode bundle missing: $ZAPP / $ZJS" >&2
  exit 1
fi

dispatch() {
  local pane="$1" cwd="$2" wo="$3"
  local log="$LOGDIR/${pane}.log"
  local pidf="$LOGDIR/${pane}.pid"
  mkdir -p "$(dirname "$wo")"
  # Ensure WO visible in worktree
  local dest="$cwd/lode/language-family/m4/$(basename "$wo")"
  mkdir -p "$(dirname "$dest")"
  cp "$wo" "$dest"
  local prompt
  prompt=$(cat "$wo")
  prompt="You are GLM FE pane ${pane}. Read and execute the WORK ORDER below.
Work ONLY under ACL in the WO. Commit often. Run the make test target named in the WO.
Do not mark the ambitious multi-language goal complete.

${prompt}"
  echo "=== dispatch $pane → $cwd ===" | tee -a "$LOGDIR/dispatch.log"
  # Line-buffer so supervisors see progress (zcode often fully buffers otherwise).
  (
    stdbuf -oL -eL env ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
      --cwd "$cwd" \
      --mode yolo \
      --prompt "$prompt"
  ) >"$log" 2>&1 &
  echo $! >"$pidf"
  echo "started $pane pid=$(cat "$pidf") log=$log"
}

dispatch pascard  "$BASE/cabol-pascard"  "$ROOT/lode/language-family/m4/WO-PASCARD-PASC03.md"
dispatch adabasic "$BASE/cabol-adabasic" "$ROOT/lode/language-family/m4/WO-ADABASIC-ABAS.md"
dispatch karda    "$BASE/cabol-karda"    "$ROOT/lode/language-family/m4/WO-KARDA-KARD.md"
dispatch cardalog "$BASE/cabol-cardalog" "$ROOT/lode/language-family/m4/WO-CARDALOG-CLOG.md"

echo "=== all four dispatched; logs under $LOGDIR ==="
ls -la "$LOGDIR"
