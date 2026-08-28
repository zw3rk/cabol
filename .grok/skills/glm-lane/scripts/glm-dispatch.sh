#!/usr/bin/env bash
# Dispatch one headless GLM (zcode) job in an isolated cwd.
# Usage:
#   glm-dispatch.sh --cwd DIR --lane NAME --wo PATH [--logdir DIR] [--sync]
#   glm-dispatch.sh --cwd DIR --lane NAME --prompt "..." [--logdir DIR]
#
# Env overrides:
#   ZCODE_ELECTRON  ZCODE_CJS  GLM_MODE (default yolo)
set -euo pipefail

CWD=""
LANE=""
WO=""
PROMPT=""
LOGDIR=""
SYNC=0
MODE="${GLM_MODE:-yolo}"
ZAPP="${ZCODE_ELECTRON:-/Applications/ZCode.app/Contents/MacOS/ZCode}"
ZJS="${ZCODE_CJS:-/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cwd) CWD="${2:?}"; shift 2 ;;
    --lane) LANE="${2:?}"; shift 2 ;;
    --wo) WO="${2:?}"; shift 2 ;;
    --prompt) PROMPT="${2:?}"; shift 2 ;;
    --logdir) LOGDIR="${2:?}"; shift 2 ;;
    --sync) SYNC=1; shift ;;
    --mode) MODE="${2:?}"; shift 2 ;;
    -h|--help)
      sed -n '2,12p' "$0"
      exit 0
      ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$CWD" && -d "$CWD" ]] || { echo "need --cwd existing dir" >&2; exit 2; }
[[ -n "$LANE" ]] || LANE="$(basename "$CWD")"
[[ -x "$ZAPP" && -f "$ZJS" ]] || {
  echo "ZCode missing: ZAPP=$ZAPP ZJS=$ZJS" >&2
  exit 1
}

if [[ -z "$LOGDIR" ]]; then
  LOGDIR="${TMPDIR:-/tmp}/glm-lane-$(id -u)/${LANE}-$(date +%Y%m%d-%H%M%S)"
fi
mkdir -p "$LOGDIR"
LOG="$LOGDIR/${LANE}.log"
PIDF="$LOGDIR/${LANE}.pid"
META="$LOGDIR/${LANE}.meta.env"

BASE_TIP=$(git -C "$CWD" rev-parse --short HEAD 2>/dev/null || echo "nogit")
ATTACH_ARGS=()
PROMPT_FINAL=""

if [[ -n "$WO" ]]; then
  [[ -f "$WO" ]] || { echo "WO not found: $WO" >&2; exit 2; }
  dest="$CWD/.glm-wo/$(basename "$WO")"
  mkdir -p "$(dirname "$dest")"
  if [[ "$(cd "$(dirname "$WO")" && pwd -P)/$(basename "$WO")" != \
        "$(cd "$(dirname "$dest")" && pwd -P)/$(basename "$dest")" ]]; then
    cp "$WO" "$dest"
  fi
  ATTACH_ARGS=(--attach "$dest")
  PROMPT_FINAL="${PROMPT:-GLM lane ${LANE}: execute the attached WORK ORDER completely. Respect ACL in the WO. Prefer small commits. Run the make test target named in the WO (or project default). Commit when green. Never mark a multi-session goal complete. Never edit outside ACL. No Co-authored-by trailers.}"
else
  [[ -n "$PROMPT" ]] || { echo "need --wo or --prompt" >&2; exit 2; }
  PROMPT_FINAL="$PROMPT"
fi

{
  echo "LANE=$LANE"
  echo "CWD=$CWD"
  echo "BASE_TIP=$BASE_TIP"
  echo "WO=${WO:-}"
  echo "LOG=$LOG"
  echo "PIDF=$PIDF"
  echo "DISPATCHED_AT=$(date -u +%Y-%m-%dT%H:%MZ)"
} >"$META"

run_glm() {
  # Line-buffer when available so supervisors see progress.
  if command -v stdbuf >/dev/null 2>&1; then
    stdbuf -oL -eL env ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
      --cwd "$CWD" \
      --mode "$MODE" \
      "${ATTACH_ARGS[@]}" \
      --prompt "$PROMPT_FINAL"
  else
    env ELECTRON_RUN_AS_NODE=1 "$ZAPP" "$ZJS" \
      --cwd "$CWD" \
      --mode "$MODE" \
      "${ATTACH_ARGS[@]}" \
      --prompt "$PROMPT_FINAL"
  fi
}

if [[ "$SYNC" -eq 1 ]]; then
  set +e
  run_glm >"$LOG" 2>&1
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
fi

run_glm >>"$LOG" 2>&1 &
echo $! >"$PIDF"
echo "PID=$(cat "$PIDF")" >>"$META"
echo "started lane=$LANE pid=$(cat "$PIDF") cwd=$CWD base=$BASE_TIP log=$LOG meta=$META"
