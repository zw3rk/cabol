#!/usr/bin/env bash
# Regression tests for serialized, interruption-safe glm-lane installation.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
installer="$repo_root/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh"
repo_skill="$repo_root/.grok/skills/glm-lane"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-lane-installer.XXXXXX")"
test_pids=()

cleanup() {
  local pid
  for pid in "${test_pids[@]}"; do
    test "$pid" != 57540 || continue
    kill -TERM "$pid" 2>/dev/null || true
    kill -KILL "$pid" 2>/dev/null || true
  done
  rm -rf -- "$workdir"
}
trap cleanup EXIT

test -x "$installer"
real_mv="$(command -v mv)"
real_diff="$(command -v diff)"
real_cp="$(command -v cp)"

seed_old_target() {
  local target="$1"
  mkdir -p "$target"
  printf 'old-valid\n' >"$target/old-valid"
}

target_is_valid() {
  local target="$1"
  test -f "$target/old-valid" || test -f "$target/SKILL.md"
}

make_interrupt_shims() {
  local bindir="$1"
  mkdir -p "$bindir"
  printf '%s\n' \
    '#!/bin/sh' \
    'source_path=""' \
    'if test "${1:-}" = --; then source_path="${2:-}"; fi' \
    '"$GLM_TEST_REAL_MV" "$@"' \
    'ec=$?' \
    'if test "$ec" -eq 0 && test "$source_path" = "$GLM_TEST_TARGET"; then' \
    '  : >"$GLM_TEST_PAUSED"' \
    '  sleep 30' \
    'fi' \
    'exit "$ec"' \
    >"$bindir/mv"
  printf '%s\n' \
    '#!/bin/sh' \
    'last=""' \
    'for arg in "$@"; do last="$arg"; done' \
    '"$GLM_TEST_REAL_DIFF" "$@"' \
    'ec=$?' \
    'if test "$ec" -eq 0 && test "$last" = "$GLM_TEST_TARGET"; then' \
    '  : >"$GLM_TEST_PAUSED"' \
    '  sleep 30' \
    'fi' \
    'exit "$ec"' \
    >"$bindir/diff"
  chmod +x "$bindir/mv" "$bindir/diff"
}

wait_for_file() {
  local file="$1" i
  for ((i = 0; i < 200; i++)); do
    test -f "$file" && return 0
    sleep 0.01
  done
  echo "installer test marker did not appear: $file" >&2
  return 1
}

# A signal at the activation boundary must never expose a missing target, and
# the interrupted transaction must restore the previous valid client.
interrupt_parent="$workdir/interrupt"
interrupt_target="$interrupt_parent/glm-lane"
interrupt_bin="$workdir/interrupt-bin"
interrupt_paused="$workdir/interrupt.paused"
mkdir -p "$interrupt_parent"
seed_old_target "$interrupt_target"
make_interrupt_shims "$interrupt_bin"
set -m
PATH="$interrupt_bin:$PATH" GLM_TEST_REAL_MV="$real_mv" \
  GLM_TEST_REAL_DIFF="$real_diff" GLM_TEST_TARGET="$interrupt_target" \
  GLM_TEST_PAUSED="$interrupt_paused" \
  "$installer" "$interrupt_target" >"$workdir/interrupt.out" 2>&1 &
interrupt_pid=$!
set +m
test_pids+=("$interrupt_pid")
wait_for_file "$interrupt_paused"
target_is_valid "$interrupt_target" || {
  echo "installer exposed an invalid target before interruption" >&2
  exit 1
}
kill -TERM "-$interrupt_pid"
set +e
wait "$interrupt_pid"
interrupt_ec=$?
set -e
test "$interrupt_ec" -eq 143
target_is_valid "$interrupt_target"
test -f "$interrupt_target/old-valid"
test ! -e "$interrupt_parent/.glm-lane.install.lock"

# Two installers must serialize. Poll throughout the overlap so any legacy
# target-away window is observable even if both commands later report success.
concurrent_parent="$workdir/concurrent"
concurrent_target="$concurrent_parent/glm-lane"
concurrent_bin="$workdir/concurrent-bin"
concurrent_invalid="$workdir/concurrent.invalid"
concurrent_stop="$workdir/concurrent.stop"
concurrent_pauses="$workdir/concurrent-pauses"
mkdir -p "$concurrent_parent" "$concurrent_bin"
mkdir -p "$concurrent_pauses"
seed_old_target "$concurrent_target"
printf '%s\n' \
  '#!/bin/sh' \
  'source_path=""' \
  'if test "${1:-}" = --; then source_path="${2:-}"; fi' \
  '"$GLM_TEST_REAL_MV" "$@"' \
  'ec=$?' \
  'if test "$ec" -eq 0 && test "$source_path" = "$GLM_TEST_TARGET"; then sleep 1; fi' \
  'exit "$ec"' \
  >"$concurrent_bin/mv"
printf '%s\n' \
  '#!/bin/sh' \
  ': >"$GLM_TEST_PAUSE_DIR/$$"' \
  'sleep 1' \
  'exec "$GLM_TEST_REAL_CP" "$@"' \
  >"$concurrent_bin/cp"
chmod +x "$concurrent_bin/mv" "$concurrent_bin/cp"
(
  while ! test -f "$concurrent_stop"; do
    if ! target_is_valid "$concurrent_target"; then
      : >"$concurrent_invalid"
      exit 0
    fi
    sleep 0.01
  done
) &
monitor_pid=$!
test_pids+=("$monitor_pid")
PATH="$concurrent_bin:$PATH" GLM_TEST_REAL_MV="$real_mv" \
  GLM_TEST_REAL_CP="$real_cp" GLM_TEST_PAUSE_DIR="$concurrent_pauses" \
  GLM_TEST_TARGET="$concurrent_target" \
  "$installer" "$concurrent_target" >"$workdir/concurrent-1.out" 2>&1 &
first_pid=$!
for _ in {1..200}; do
  test "$(find "$concurrent_pauses" -type f | wc -l | tr -d ' ')" = 1 && break
  sleep 0.01
done
test "$(find "$concurrent_pauses" -type f | wc -l | tr -d ' ')" = 1
PATH="$concurrent_bin:$PATH" GLM_TEST_REAL_MV="$real_mv" \
  GLM_TEST_REAL_CP="$real_cp" GLM_TEST_PAUSE_DIR="$concurrent_pauses" \
  GLM_TEST_TARGET="$concurrent_target" \
  "$installer" "$concurrent_target" >"$workdir/concurrent-2.out" 2>&1 &
second_pid=$!
test_pids+=("$first_pid" "$second_pid")
sleep 0.2
test "$(find "$concurrent_pauses" -type f | wc -l | tr -d ' ')" = 1 || {
  echo "concurrent installers entered the copy phase together" >&2
  exit 1
}
set +e
wait "$first_pid"
first_ec=$?
wait "$second_pid"
second_ec=$?
set -e
: >"$concurrent_stop"
wait "$monitor_pid"
test "$first_ec" -eq 0
test "$second_ec" -eq 0
test ! -e "$concurrent_invalid"
target_is_valid "$concurrent_target"
diff -qr "$repo_skill" "$concurrent_target"
test ! -e "$concurrent_parent/.glm-lane.install.lock"

# A contender must not retire the lock in the short interval between atomic
# mkdir and owner.env publication. Pause the first owner in that exact gap.
publication_parent="$workdir/publication"
publication_target="$publication_parent/glm-lane"
publication_bin="$workdir/publication-bin"
publication_pauses="$workdir/publication-pauses"
publication_lock="$publication_parent/.glm-lane.install.lock"
mkdir -p "$publication_parent" "$publication_bin" "$publication_pauses"
seed_old_target "$publication_target"
real_mkdir="$(command -v mkdir)"
printf '%s\n' \
  '#!/bin/sh' \
  'last=""' \
  'for arg in "$@"; do last="$arg"; done' \
  '"$GLM_TEST_REAL_MKDIR" "$@"' \
  'ec=$?' \
  'if test "$ec" -eq 0 && test "$last" = "$GLM_TEST_LOCK"; then' \
  '  : >"$GLM_TEST_PAUSE_DIR/$$"' \
  '  sleep 1' \
  'fi' \
  'exit "$ec"' \
  >"$publication_bin/mkdir"
chmod +x "$publication_bin/mkdir"
PATH="$publication_bin:$PATH" GLM_TEST_REAL_MKDIR="$real_mkdir" \
  GLM_TEST_LOCK="$publication_lock" GLM_TEST_PAUSE_DIR="$publication_pauses" \
  "$installer" "$publication_target" >"$workdir/publication-1.out" 2>&1 &
publication_first=$!
test_pids+=("$publication_first")
for _ in {1..200}; do
  test "$(find "$publication_pauses" -type f | wc -l | tr -d ' ')" = 1 && break
  sleep 0.01
done
test "$(find "$publication_pauses" -type f | wc -l | tr -d ' ')" = 1
PATH="$publication_bin:$PATH" GLM_TEST_REAL_MKDIR="$real_mkdir" \
  GLM_TEST_LOCK="$publication_lock" GLM_TEST_PAUSE_DIR="$publication_pauses" \
  "$installer" "$publication_target" >"$workdir/publication-2.out" 2>&1 &
publication_second=$!
test_pids+=("$publication_second")
sleep 0.2
test "$(find "$publication_pauses" -type f | wc -l | tr -d ' ')" = 1 || {
  echo "contender retired an install lock before owner publication" >&2
  exit 1
}
wait "$publication_first"
wait "$publication_second"
diff -qr "$repo_skill" "$publication_target"
test ! -e "$publication_lock"

echo "glm-lane installer transaction: PASS"
