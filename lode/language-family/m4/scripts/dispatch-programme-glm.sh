#!/usr/bin/env bash
# Concurrent four-lane GLM dispatch for programme residual (one cwd each).
set -euo pipefail
ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
LOGDIR="${1:-$ROOT/.scratch/glm-programme}"
GUARD="$ROOT/lode/language-family/m3/scripts/fe-task-guard.sh"
FE_CTRL="${CABOL_FE_CONTROLLER_ROOT:-$ROOT}"
mkdir -p "$LOGDIR"

if [[ ! -x "$ZAPP" || ! -f "$ZJS" ]]; then
  echo "ZCode bundle missing: $ZAPP / $ZJS" >&2
  exit 1
fi

dispatch() {
  local pane="$1" wo="$2" upper root_var task_var branch_var base_var
  local cwd task branch base
  upper="$(printf '%s' "$pane" | tr '[:lower:]' '[:upper:]')"
  root_var="CABOL_${upper}_ROOT"
  task_var="CABOL_${upper}_TASK"
  branch_var="CABOL_${upper}_BRANCH"
  base_var="CABOL_${upper}_BASE"
  cwd="${!root_var:-}"
  task="${!task_var:-}"
  branch="${!branch_var:-}"
  base="${!base_var:-}"
  test -n "$cwd" || { echo "$root_var is required" >&2; return 2; }
  test -n "$task" || { echo "$task_var is required" >&2; return 2; }
  test -n "$branch" || { echo "$branch_var is required" >&2; return 2; }
  test -n "$base" || { echo "$base_var is required" >&2; return 2; }
  test -f "$wo" || { echo "work order missing: $wo" >&2; return 2; }
  if grep -Eq 'cabol-(pascard|adabasic|karda|cardalog)([^a-zA-Z0-9_-]|$)|family/(pascard|adabasic|karda|cardalog)-dev' "$wo"; then
    echo "work order contains a retired shared lane identity: $wo" >&2
    return 2
  fi
  "$GUARD" check --lane "$pane" --task "$task" --path "$cwd" \
    --branch "$branch" --base "$base" --controller-root "$FE_CTRL"
  local log="$LOGDIR/${pane}.log"
  echo "=== dispatch $pane → $cwd wo=$(basename "$wo") ===" | tee -a "$LOGDIR/dispatch.log"
  (
    guard_args=(run --lane "$pane" --task "$task" --path "$cwd" \
      --branch "$branch" --base "$base" --controller-root "$FE_CTRL")
    test "${CABOL_FE_RECOVER_STALE_LOCK:-0}" = 1 \
      && guard_args+=(--recover-stale-lock)
    guard_args+=(-- stdbuf -oL -eL env \
      CABOL_FE_LANE="$pane" CABOL_FE_ROOT="$cwd" CABOL_FE_TASK="$task" \
      CABOL_FE_BRANCH="$branch" CABOL_FE_BASE="$base" ELECTRON_RUN_AS_NODE=1 \
      "$ZAPP" "$ZJS" --cwd "$cwd" --mode yolo --attach "$wo" \
      --prompt "GLM FE pane ${pane}: validated task path=${cwd} task=${task} branch=${branch} base=${base}. Execute the attached WORK ORDER completely. ACL as in the WO. Prefer small commits. make test green then commit. Never mark programme goal complete. Never edit outside ACL.")
    "$GUARD" "${guard_args[@]}"
  ) >"$log" 2>&1 &
  echo $! >"$LOGDIR/${pane}.pid"
  echo "started $pane pid=$(cat "$LOGDIR/${pane}.pid") log=$log"
}

dispatch pascard  "$ROOT/lode/language-family/m4/WO-PROGRAMME-PASCARD.md"
dispatch adabasic "$ROOT/lode/language-family/m4/WO-PROGRAMME-ADABASIC.md"
dispatch karda    "$ROOT/lode/language-family/m4/WO-PROGRAMME-KARDA.md"
dispatch cardalog "$ROOT/lode/language-family/m4/WO-PROGRAMME-CARDALOG.md"

echo "=== four lanes dispatched; logs under $LOGDIR ==="
ls -la "$LOGDIR"
date -u +%Y-%m-%dT%H:%MZ | tee "$LOGDIR/dispatched-at.txt"
