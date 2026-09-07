#!/usr/bin/env bash
# Dispatch one headless GLM (zcode) job in an isolated cwd.
# Usage:
#   glm-dispatch.sh --cwd DIR --lane LANE --task TASK --branch BRANCH \
#     --base 40_HEX_SHA --controller-root DIR --wo PATH [--logdir DIR] --sync
#
# Env overrides:
#   ZCODE_ELECTRON  ZCODE_CJS  GLM_MODE (default yolo)
set -euo pipefail

CWD=""
LANE=""
TASK=""
BRANCH=""
BASE=""
CONTROLLER_ROOT=""
WO=""
PROMPT=""
LOGDIR=""
SYNC=0
RECOVER_STALE=0
MODE="${GLM_MODE:-yolo}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cwd) CWD="${2:?}"; shift 2 ;;
    --lane) LANE="${2:?}"; shift 2 ;;
    --task) TASK="${2:?}"; shift 2 ;;
    --branch) BRANCH="${2:?}"; shift 2 ;;
    --base) BASE="${2:?}"; shift 2 ;;
    --controller-root) CONTROLLER_ROOT="${2:?}"; shift 2 ;;
    --wo) WO="${2:?}"; shift 2 ;;
    --prompt) PROMPT="${2:?}"; shift 2 ;;
    --logdir) LOGDIR="${2:?}"; shift 2 ;;
    --sync) SYNC=1; shift ;;
    --recover-stale-lock) RECOVER_STALE=1; shift ;;
    --mode) MODE="${2:?}"; shift 2 ;;
    -h|--help)
      sed -n '2,12p' "$0"
      exit 0
      ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

if [[ "$SYNC" -ne 1 ]]; then
  echo "async mode retired: run --sync under glm-bounded-sync.sh" >&2
  exit 2
fi

[[ -n "$CWD" && -d "$CWD" ]] || { echo "need --cwd existing dir" >&2; exit 2; }
[[ -n "$LANE" ]] || { echo "need --lane" >&2; exit 2; }
[[ -n "$TASK" ]] || { echo "need --task" >&2; exit 2; }
[[ -n "$BRANCH" ]] || { echo "need --branch" >&2; exit 2; }
[[ -n "$BASE" ]] || { echo "need --base" >&2; exit 2; }
[[ -n "$CONTROLLER_ROOT" ]] || { echo "need --controller-root" >&2; exit 2; }
GUARD="${CABOL_FE_GUARD:-$CONTROLLER_ROOT/lode/language-family/m3/scripts/fe-task-guard.sh}"
[[ -x "$GUARD" ]] || { echo "FE task guard missing: $GUARD" >&2; exit 2; }
[[ -x "$ZAPP" && -f "$ZJS" ]] || {
  echo "ZCode missing: ZAPP=$ZAPP ZJS=$ZJS" >&2
  exit 1
}

if [[ -z "$LOGDIR" ]]; then
  LOGDIR="${TMPDIR:-/tmp}/glm-lane-$(id -u)/${LANE}-$(date +%Y%m%d-%H%M%S)"
fi
mkdir -p "$LOGDIR"
LOG="$LOGDIR/${LANE}.log"
META="$LOGDIR/${LANE}.meta.env"

BASE_TIP=$(git -C "$CWD" rev-parse --short HEAD 2>/dev/null || echo "nogit")
ATTACH_ARGS=()
PROMPT_FINAL=""

if [[ -n "$WO" ]]; then
  [[ -f "$WO" ]] || { echo "WO not found: $WO" >&2; exit 2; }
  ATTACH_ARGS=(--attach "$WO")
  PROMPT_FINAL="${PROMPT:-GLM lane ${LANE}: validated task path=${CWD} task=${TASK} branch=${BRANCH} base=${BASE}. Execute the attached WORK ORDER completely. Respect ACL in the WO. Prefer small commits. Run the make test target named in the WO (or project default). Commit when green. Never mark a multi-session goal complete. Never edit outside ACL. No Co-authored-by trailers.}"
else
  [[ -n "$PROMPT" ]] || { echo "need --wo or --prompt" >&2; exit 2; }
  PROMPT_FINAL="$PROMPT"
fi

{
  echo "LANE=$LANE"
  echo "TASK=$TASK"
  echo "CWD=$CWD"
  echo "BRANCH=$BRANCH"
  echo "TASK_BASE=$BASE"
  echo "CONTROLLER_ROOT=$CONTROLLER_ROOT"
  echo "BASE_TIP=$BASE_TIP"
  echo "WO=${WO:-}"
  echo "LOG=$LOG"
  echo "DISPATCHED_AT=$(date -u +%Y-%m-%dT%H:%MZ)"
} >"$META"

GLM_COMMAND=(env CABOL_FE_LANE="$LANE" CABOL_FE_ROOT="$CWD" \
  CABOL_FE_TASK="$TASK" CABOL_FE_BRANCH="$BRANCH" CABOL_FE_BASE="$BASE" \
  ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" --cwd "$CWD" --mode "$MODE" \
  "${ATTACH_ARGS[@]}" --prompt "$PROMPT_FINAL")
if command -v stdbuf >/dev/null 2>&1; then
  GLM_COMMAND=(stdbuf -oL -eL "${GLM_COMMAND[@]}")
fi
GUARD_ARGS=(run --lane "$LANE" --task "$TASK" --path "$CWD" \
  --branch "$BRANCH" --base "$BASE" --controller-root "$CONTROLLER_ROOT")
[[ "$RECOVER_STALE" -eq 1 ]] && GUARD_ARGS+=(--recover-stale-lock)
GUARD_ARGS+=(-- "${GLM_COMMAND[@]}")

set +e
CABOL_FE_SIGNAL_KILL_POLLS="${CABOL_FE_SIGNAL_KILL_POLLS:-100}" \
  "$GUARD" "${GUARD_ARGS[@]}" >"$LOG" 2>&1
ec=$?
set -e
echo "EXIT=$ec" >>"$META"
TIP=$(git -C "$CWD" rev-parse --short HEAD 2>/dev/null || echo "nogit")
echo "END_TIP=$TIP" >>"$META"
log_bytes=$(wc -c <"$LOG" | tr -d ' ')
if [[ "$log_bytes" -eq 0 ]]; then
  echo "sync fail lane=$LANE zero-byte log (GLM produced no output)" >&2
  exit 2
fi
echo "sync done lane=$LANE exit=$ec tip=$TIP log_bytes=$log_bytes log=$LOG"
exit "$ec"
