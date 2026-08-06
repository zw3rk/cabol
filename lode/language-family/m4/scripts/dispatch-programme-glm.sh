#!/usr/bin/env bash
# Concurrent four-lane GLM dispatch for programme residual (one cwd each).
set -euo pipefail
ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
BASE="${CABOL_WORKTREE_BASE:-/Users/angerman/Projects/zw3rk}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
LOGDIR="${1:-$ROOT/.scratch/glm-programme}"
mkdir -p "$LOGDIR"

if [[ ! -x "$ZAPP" || ! -f "$ZJS" ]]; then
  echo "ZCode bundle missing: $ZAPP / $ZJS" >&2
  exit 1
fi

dispatch() {
  local pane="$1" cwd="$2" wo="$3"
  local log="$LOGDIR/${pane}.log"
  local dest="$cwd/lode/language-family/m4/$(basename "$wo")"
  mkdir -p "$(dirname "$dest")"
  cp "$wo" "$dest"
  echo "=== dispatch $pane → $cwd wo=$(basename "$wo") ===" | tee -a "$LOGDIR/dispatch.log"
  (
    stdbuf -oL -eL env ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
      --cwd "$cwd" \
      --mode yolo \
      --attach "$dest" \
      --prompt "GLM FE pane ${pane}: execute the attached WORK ORDER completely. ACL as in the WO. Prefer small commits. make test green then commit. Never mark programme goal complete. Never edit outside ACL."
  ) >"$log" 2>&1 &
  echo $! >"$LOGDIR/${pane}.pid"
  echo "started $pane pid=$(cat "$LOGDIR/${pane}.pid") log=$log"
}

dispatch pascard  "$BASE/cabol-pascard"  "$ROOT/lode/language-family/m4/WO-PROGRAMME-PASCARD.md"
dispatch adabasic "$BASE/cabol-adabasic" "$ROOT/lode/language-family/m4/WO-PROGRAMME-ADABASIC.md"
dispatch karda    "$BASE/cabol-karda"    "$ROOT/lode/language-family/m4/WO-PROGRAMME-KARDA.md"
dispatch cardalog "$BASE/cabol-cardalog" "$ROOT/lode/language-family/m4/WO-PROGRAMME-CARDALOG.md"

echo "=== four lanes dispatched; logs under $LOGDIR ==="
ls -la "$LOGDIR"
date -u +%Y-%m-%dT%H:%MZ | tee "$LOGDIR/dispatched-at.txt"
