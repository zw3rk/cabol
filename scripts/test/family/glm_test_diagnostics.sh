#!/usr/bin/env bash
# Local test diagnostics only; never sources or dispatches a model provider.
glm_test_report_failure() {
  local status="$1" line="$2" command="$3" source_file="$4"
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
