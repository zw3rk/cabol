#!/usr/bin/env bash
# Dispatch four concurrent GLM FE workers (isolated worktrees).
# Controller use only — never share one cwd.
set -euo pipefail

ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"
LOGDIR="${1:-$ROOT/.scratch/glm-four}"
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
  local pidf="$LOGDIR/${pane}.pid"
  local prompt
  prompt=$(cat "$wo")
  prompt="You are GLM FE pane ${pane}.
Validated task identity: path=${cwd} task=${task} branch=${branch} base=${base}.
Read and execute the WORK ORDER below.
Work ONLY under ACL in the WO. Commit often. Run the make test target named in the WO.
Do not mark the ambitious multi-language goal complete.

${prompt}"
  echo "=== dispatch $pane → $cwd ===" | tee -a "$LOGDIR/dispatch.log"
  # Line-buffer so supervisors see progress (zcode often fully buffers otherwise).
  (
    guard_args=(run --lane "$pane" --task "$task" --path "$cwd" \
      --branch "$branch" --base "$base" --controller-root "$FE_CTRL")
    test "${CABOL_FE_RECOVER_STALE_LOCK:-0}" = 1 \
      && guard_args+=(--recover-stale-lock)
    guard_args+=(-- stdbuf -oL -eL env \
      CABOL_FE_LANE="$pane" CABOL_FE_ROOT="$cwd" CABOL_FE_TASK="$task" \
      CABOL_FE_BRANCH="$branch" CABOL_FE_BASE="$base" ELECTRON_RUN_AS_NODE=1 \
      "$ZAPP" "$ZJS" --cwd "$cwd" --mode yolo --prompt "$prompt")
    "$GUARD" "${guard_args[@]}"
  ) >"$log" 2>&1 &
  echo $! >"$pidf"
  echo "started $pane pid=$(cat "$pidf") log=$log"
}

dispatch pascard  "$ROOT/lode/language-family/m4/WO-PASCARD-PASC03.md"
dispatch adabasic "$ROOT/lode/language-family/m4/WO-ADABASIC-ABAS.md"
dispatch karda    "$ROOT/lode/language-family/m4/WO-KARDA-KARD.md"
dispatch cardalog "$ROOT/lode/language-family/m4/WO-CARDALOG-CLOG.md"

echo "=== all four dispatched; logs under $LOGDIR ==="
ls -la "$LOGDIR"
