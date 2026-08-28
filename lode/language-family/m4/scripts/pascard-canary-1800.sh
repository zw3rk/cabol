#!/usr/bin/env bash
# PasCard Step 4 canary: sync glm-dispatch/ZCode under default timeout PG boundary.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../../.." && pwd -P)"
skill_dir="$repo_root/.grok/skills/glm-lane"
dispatch="$skill_dir/scripts/glm-dispatch.sh"
bounded="$skill_dir/scripts/glm-bounded-sync.sh"
review="$skill_dir/scripts/glm-review-prep.sh"
lane_cwd="/Users/angerman/Projects/zw3rk/cabol-pascard"
wo="$repo_root/lode/critical-review/four-language-post-l4-audit-2026-08-28/work-orders/WO-STEP4-PASCARD-SEMANTIC-ABI.md"
outer_timeout="${GLM_CANARY_OUTER_TIMEOUT_SECONDS:-1800}"
poll="${GLM_CANARY_POLL_SECONDS:-30}"

# shellcheck disable=SC1090
source "$bounded"

stamp="$(date +%Y%m%d-%H%M%S)"
logdir="${GLM_CANARY_LOGDIR:-${TMPDIR:-/tmp}/glm-pascard-canary-$stamp}"
coord_log="$logdir/coordinator.log"
status_log="$logdir/status.log"
proc_log="$logdir/process-tree.log"

mkdir -p "$logdir"
chmod +x "$skill_dir/scripts/"*.sh

status_pid=""

record_process_tree() {
  local label="$1"
  {
    echo "=== process tree $label $(date -u +%Y-%m-%dT%H:%MZ) ==="
    echo "wrapper_pgid=${GLM_BOUNDED_WRAPPER_PGID:-?} timeout_pid=${GLM_BOUNDED_PID:-?} timeout_pgid=${GLM_BOUNDED_PGID:-?}"
    ps -ax -o pid=,ppid=,pgid=,command= | awk '
      /glm-dispatch|mock_zcode|ZCode|zcode\.cjs|timeout/ { print }
    ' || true
    if [[ -n "${GLM_BOUNDED_PID:-}" ]]; then
      ps -p "$GLM_BOUNDED_PID" -o pid=,ppid=,pgid=,command= 2>/dev/null || echo "timeout exited"
    fi
  } | tee -a "$proc_log"
}

kill_pipeline() {
  glm_bounded_kill "${1:-TERM}"
}

on_signal() {
  echo "signal received; reaping timeout process group ${GLM_BOUNDED_PGID:-?}" | tee -a "$coord_log"
  kill_pipeline TERM
  sleep 1
  kill_pipeline KILL
}

on_exit() {
  kill "$status_pid" 2>/dev/null || true
  wait "$status_pid" 2>/dev/null || true
  if kill -0 "${GLM_BOUNDED_PID:-}" 2>/dev/null; then
    kill_pipeline TERM 2>/dev/null || true
  fi
}

trap on_signal INT TERM
trap on_exit EXIT

{
  echo "=== PasCard canary start $(date -u +%Y-%m-%dT%H:%MZ) ==="
  echo "repo=$repo_root lane=$lane_cwd wo=$wo logdir=$logdir outer=${outer_timeout}s mode=sync-default-timeout-pg"
} | tee "$coord_log"

base_tip="$(git -C "$lane_cwd" rev-parse --short HEAD 2>/dev/null || echo nogit)"
echo "BASE_TIP=$base_tip" | tee -a "$coord_log"

export GLM_BOUNDED_LOG="$coord_log"
glm_bounded_start "$outer_timeout" "$dispatch" \
  --cwd "$lane_cwd" --lane pascard --wo "$wo" --logdir "$logdir" --sync

echo "timeout_pid=$GLM_BOUNDED_PID timeout_pgid=$GLM_BOUNDED_PGID wrapper_pgid=$GLM_BOUNDED_WRAPPER_PGID" \
  | tee -a "$coord_log"
record_process_tree "dispatch-start"

(
  while kill -0 "$GLM_BOUNDED_PID" 2>/dev/null; do
    {
      echo "--- status $(date -u +%Y-%m-%dT%H:%MZ) ---"
      if [[ -f "$logdir/pascard.log" ]]; then
        bytes="$(wc -c <"$logdir/pascard.log" | tr -d ' ')"
        echo "log_bytes=$bytes"
        tail -5 "$logdir/pascard.log" 2>/dev/null || true
      else
        echo "log_bytes=0 (missing)"
      fi
      cur_tip="$(git -C "$lane_cwd" rev-parse --short HEAD 2>/dev/null || echo nogit)"
      echo "tip=$cur_tip (base=$base_tip)"
      echo "timeout_pid=$GLM_BOUNDED_PID timeout_pgid=$GLM_BOUNDED_PGID wrapper_pgid=$GLM_BOUNDED_WRAPPER_PGID"
      ps -ax -o pid=,ppid=,pgid=,command= | awk '
        /glm-dispatch|ZCode|zcode\.cjs|timeout/ { print }
      ' || true
    } | tee -a "$status_log"
    sleep "$poll"
  done
) &
status_pid=$!

set +e
glm_bounded_wait
dispatch_ec=$?
set -e

record_process_tree "dispatch-end"

end_tip="$(git -C "$lane_cwd" rev-parse --short HEAD 2>/dev/null || echo nogit)"
log_bytes=0
[[ -f "$logdir/pascard.log" ]] && log_bytes="$(wc -c <"$logdir/pascard.log" | tr -d ' ')"

meta="$logdir/pascard.meta.env"
exit_code=""
if [[ -f "$meta" ]]; then
  # shellcheck disable=SC1090
  source "$meta"
  exit_code="${EXIT:-}"
fi

verdict="FAIL"
if [[ "$dispatch_ec" -eq 124 ]]; then
  reason="outer timeout ${outer_timeout}s (timeout PG ${GLM_BOUNDED_PGID})"
elif [[ "$log_bytes" -eq 0 ]]; then
  reason="zero-byte log"
elif [[ "$base_tip" == "$end_tip" ]]; then
  reason="unchanged tip"
elif [[ "$dispatch_ec" -ne 0 ]]; then
  reason="dispatch exit $dispatch_ec"
else
  verdict="PASS-CANDIDATE"
  reason="nonzero log and tip delta; review required"
fi

{
  echo "=== PasCard canary end $(date -u +%Y-%m-%dT%H:%MZ) ==="
  echo "VERDICT=$verdict reason=$reason dispatch_ec=$dispatch_ec exit_meta=${exit_code:-?}"
  echo "BASE_TIP=$base_tip END_TIP=$end_tip LOG_BYTES=$log_bytes"
  echo "timeout_pgid=$GLM_BOUNDED_PGID wrapper_pgid=$GLM_BOUNDED_WRAPPER_PGID"
  echo "logdir=$logdir meta=$meta proc_log=$proc_log"
} | tee -a "$coord_log"

if [[ "$verdict" == "PASS-CANDIDATE" ]]; then
  "$review" --meta "$meta" --out "$logdir/pascard-review" \
    --test "make -C $repo_root test-pascard" 2>&1 | tee -a "$coord_log" || true
fi

if [[ "$verdict" == "FAIL" ]]; then
  exit 2
fi
exit 0
