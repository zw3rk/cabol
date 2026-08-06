#!/usr/bin/env bash
set -euo pipefail
CWD="/Users/angerman/Projects/zw3rk/cabol-adabasic"
ZAPP="/Applications/ZCode.app/Contents/MacOS/ZCode"
ZJS="/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs"
PROMPT_FILE="/Users/angerman/Projects/zw3rk/cabol-adabasic/lode/language-family/adabasic/WORK-ORDER-M3.md"
cd "$CWD"
PROMPT=$(cat "$PROMPT_FILE")
echo "===== GLM WORK ORDER START $(date -Iseconds) lang=adabasic ====="
export ELECTRON_RUN_AS_NODE=1
# Long-running GLM agent
"$ZAPP" "$ZJS" --cwd "$CWD" --mode yolo --prompt "$PROMPT"
ec=$?
echo "===== GLM WORK ORDER END $(date -Iseconds) exit=$ec ====="
exit $ec
