#!/usr/bin/env bash
# Local test diagnostics only; never sources or dispatches a model provider.
glm_test_report_failure() {
  local status="$1" line="$2" command="$3" source_file="$4"
  # set +e surrounds expected nonzero waits. Preserve only exits that would
  # stop the test, not the timeout/signal results the test intends to inspect.
  case "$-" in *e*) ;; *) return 0 ;; esac
  printf 'CASE=%s\nEXIT=%s\nFILE=%s\nLINE=%s\nCOMMAND=%s\n' \
    "${GLM_TEST_CASE:-setup}" "$status" "$source_file" "$line" "$command" \
    >>"$workdir/failure.txt" || :
  printf 'lifecycle failure: case=%s exit=%s file=%s line=%s command=%s\n' \
    "${GLM_TEST_CASE:-setup}" "$status" "$source_file" "$line" "$command" >&2 || :
}

glm_test_diagnostics_init() {
  set -E
  trap 'glm_test_report_failure "$?" "$LINENO" "$BASH_COMMAND" "${BASH_SOURCE[0]}"' ERR
}

glm_test_phase() {
  GLM_TEST_CASE="$1"
  if test "${GLM_TEST_TRACE_PHASES:-0}" = 1; then
    printf 'SECONDS=%s CASE=%s\n' "$SECONDS" "$GLM_TEST_CASE" \
      >>"$workdir/phases.txt"
  fi
}

# Keep raw nanosecond filesystem times and exact results, including failures.
# This is opt-in measurement, never a timeout decision or a result substitute.
glm_test_trace_lane_artifacts() {
  test "${GLM_TEST_TRACE_PHASES:-0}" = 1 || return 0
  python3 - "$1" "$2" >>"$workdir/lane-artifacts.txt" <<'PYTRACE'
import pathlib
import sys
import time
root = pathlib.Path(sys.argv[1])
print(f"observed_ns={time.time_ns()} case={root.name} launcher_exit={sys.argv[2]}")
for lane in ("pascard", "adabasic", "karda", "cardalog"):
    for suffix in ("manager.pid", "manager.log", "log", "meta.env", "result.env"):
        path = root / f"{lane}.{suffix}"
        if path.exists():
            print(f"{path.name} mtime_ns={path.stat().st_mtime_ns}")
            if suffix.endswith(".env"):
                for line in path.read_text().splitlines():
                    if line.startswith("EXIT="):
                        print(f"{path.name} {line}")
PYTRACE
}
