#!/usr/bin/env bash
# BASH_ENV fixture: pause the real guard only at normal EXIT lock retirement.
# No production hook or model worker is installed by this fixture.
mock_post_guard_probe() {
  cp "$writer_lock_path/owner.env" "$MOCK_POST_GUARD_DIR/owner.env"
  cp "$writer_lock_path/child.env" "$MOCK_POST_GUARD_DIR/child.env"
  cp "$writer_command_status_file" "$MOCK_POST_GUARD_DIR/command.env"
  printf '%s\n' "$writer_lock_token" >"$MOCK_POST_GUARD_DIR/token"
  date +%s >"$MOCK_POST_GUARD_DIR/entered"
  # This guard is the direct child of GNU timeout, which waits for it.
  # Trigger that owner's alarm only after the exact normal EXIT seam. Its
  # normal 120s timer remains an independent bound on acquisition and release.
  if test "$MOCK_POST_GUARD_TIMEOUT" = 1; then
    kill -ALRM "$PPID"
    sleep 1
  fi
  date +%s >"$MOCK_POST_GUARD_DIR/completed"
}
# Replace only the retirement function at the top-level run boundary.
# Avoid tracing every guard command, which would distort acquisition timing.
mock_post_guard_arm() {
  # Bash 3 still exposes /bin/bash as $0 while reading BASH_ENV. Check
  # script identity here, once the script itself has started executing.
  test "${0##*/}" = fe-task-guard.sh || return 0
  test "$1" = run_locked || return 0
  trap - DEBUG
  printf 'BASH=%s\n' "$BASH_VERSION" >"$MOCK_POST_GUARD_DIR/armed"
  eval "$(declare -f retire_writer_lock | sed '1s/retire_writer_lock/mock_original_retire_writer_lock/')"
  retire_writer_lock() {
    printf '%s\n' "${FUNCNAME[*]}" >"$MOCK_POST_GUARD_DIR/retire-stack"
    if test "${FUNCNAME[1]:-}" = cleanup_writer_lock; then
      mock_post_guard_probe
    fi
    mock_original_retire_writer_lock "$@"
  }
}
trap 'mock_post_guard_arm "$BASH_COMMAND"' DEBUG
