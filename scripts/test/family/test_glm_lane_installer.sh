#!/usr/bin/env bash
# Regression tests for serialized, interruption-safe glm-lane installation.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
installer="$repo_root/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh"
repo_skill="$repo_root/.grok/skills/glm-lane"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-lane-installer.XXXXXX")"
# shellcheck disable=SC1091
source "$repo_root/scripts/test/family/glm_test_process_cleanup.sh"
glm_test_cleanup_init

cleanup() {
  cleanup_ec=$?
  trap - EXIT
  set +e
  glm_test_cleanup_drain
  drain_ec=$?
  if test "$drain_ec" -eq 0; then
    rm -rf -- "$workdir"
  else
    echo "kept installer test workdir after cleanup residue: $workdir" >&2
  fi
  test "$cleanup_ec" -ne 0 && exit "$cleanup_ec"
  exit "$drain_ec"
}
trap cleanup EXIT

test -x "$installer"
real_mv="$(command -v mv)"
real_diff="$(command -v diff)"
real_cp="$(command -v cp)"
real_rm="$(command -v rm)"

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
  for ((i = 0; i < 500; i++)); do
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
glm_test_cleanup_register_pid "$interrupt_pid"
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
set -m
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
set +m
glm_test_cleanup_register_pid "$monitor_pid"
set -m
PATH="$concurrent_bin:$PATH" GLM_TEST_REAL_MV="$real_mv" \
  GLM_TEST_REAL_CP="$real_cp" GLM_TEST_PAUSE_DIR="$concurrent_pauses" \
  GLM_TEST_TARGET="$concurrent_target" \
  "$installer" "$concurrent_target" >"$workdir/concurrent-1.out" 2>&1 &
first_pid=$!
set +m
glm_test_cleanup_register_pid "$first_pid"
for _ in {1..200}; do
  test "$(find "$concurrent_pauses" -type f | wc -l | tr -d ' ')" = 1 && break
  sleep 0.01
done
test "$(find "$concurrent_pauses" -type f | wc -l | tr -d ' ')" = 1
set -m
PATH="$concurrent_bin:$PATH" GLM_TEST_REAL_MV="$real_mv" \
  GLM_TEST_REAL_CP="$real_cp" GLM_TEST_PAUSE_DIR="$concurrent_pauses" \
  GLM_TEST_TARGET="$concurrent_target" \
  "$installer" "$concurrent_target" >"$workdir/concurrent-2.out" 2>&1 &
second_pid=$!
set +m
glm_test_cleanup_register_pid "$second_pid"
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
set -m
PATH="$publication_bin:$PATH" GLM_TEST_REAL_MKDIR="$real_mkdir" \
  GLM_TEST_LOCK="$publication_lock" GLM_TEST_PAUSE_DIR="$publication_pauses" \
  "$installer" "$publication_target" >"$workdir/publication-1.out" 2>&1 &
publication_first=$!
set +m
glm_test_cleanup_register_pid "$publication_first"
for _ in {1..200}; do
  test "$(find "$publication_pauses" -type f | wc -l | tr -d ' ')" = 1 && break
  sleep 0.01
done
test "$(find "$publication_pauses" -type f | wc -l | tr -d ' ')" = 1
set -m
PATH="$publication_bin:$PATH" GLM_TEST_REAL_MKDIR="$real_mkdir" \
  GLM_TEST_LOCK="$publication_lock" GLM_TEST_PAUSE_DIR="$publication_pauses" \
  "$installer" "$publication_target" >"$workdir/publication-2.out" 2>&1 &
publication_second=$!
set +m
glm_test_cleanup_register_pid "$publication_second"
sleep 0.2
test "$(find "$publication_pauses" -type f | wc -l | tr -d ' ')" = 1 || {
  echo "contender retired an install lock before owner publication" >&2
  exit 1
}
wait "$publication_first"
wait "$publication_second"
diff -qr "$repo_skill" "$publication_target"
test ! -e "$publication_lock"

# A relative target must be rejected and must not leave a public path.
relative_root="$workdir/relative"
mkdir -p "$relative_root/client"
set +e
(
  cd "$relative_root"
  "$installer" "client/glm-lane"
) >"$workdir/relative.out" 2>&1
relative_ec=$?
set -e
test "$relative_ec" -ne 0
if test -e "$relative_root/client/glm-lane" \
  || test -L "$relative_root/client/glm-lane"; then
  echo "relative install left a public target" >&2
  exit 1
fi
if test -e "$relative_root/client/.glm-lane.versions"; then
  echo "relative install left a version root" >&2
  exit 1
fi

# A symlinked version root must not publish outside the target parent.
symlink_parent="$workdir/symlink-parent"
escaped_versions="$workdir/escaped-versions"
mkdir -p "$symlink_parent" "$escaped_versions"
seed_old_target "$symlink_parent/glm-lane"
ln -s "$escaped_versions" "$symlink_parent/.glm-lane.versions"
set +e
"$installer" "$symlink_parent/glm-lane" >"$workdir/versions-symlink.out" 2>&1
versions_symlink_ec=$?
set -e
test "$versions_symlink_ec" -ne 0
test -f "$symlink_parent/glm-lane/old-valid"
escaped_count="$(find "$escaped_versions" -mindepth 1 | wc -l | tr -d ' ')"
test "$escaped_count" = 0
test ! -e "$symlink_parent/.glm-lane.install.lock"

# The process-scoped serialization inode is persistent and must never be
# retired from owner metadata. Refuse a symlink instead of following it or
# trying to recover it as though its pathname represented lock ownership.
guard_parent="$workdir/guard-symlink"
guard_target="$guard_parent/glm-lane"
guard_external="$workdir/guard-external"
mkdir -p "$guard_parent"
seed_old_target "$guard_target"
printf 'guard-sentinel\n' >"$guard_external"
ln -s "$guard_external" "$guard_parent/.glm-lane.install.guard"
set +e
"$installer" "$guard_target" >"$workdir/guard-symlink.out" 2>&1
guard_symlink_ec=$?
set -e
test "$guard_symlink_ec" -ne 0
test -f "$guard_target/old-valid"
test "$(cat "$guard_external")" = guard-sentinel
test ! -e "$guard_parent/.glm-lane.install.lock"

# A stale decision is valid only for the exact generation and owner identity
# that it observed. Pause R1 after it validates stale generation A but before
# it mutates anything. R2 must be excluded until every R1 process that could
# mutate A is dead. Automatic OS-lock release then lets R2 retire A and publish
# live generation B. R1 must never claim, move, remove, hide, or change B.
stale_parent="$workdir/stale-race"
stale_target="$stale_parent/glm-lane"
stale_lock="$stale_parent/.glm-lane.install.lock"
stale_r1_bin="$workdir/stale-r1-bin"
stale_r2_bin="$workdir/stale-r2-bin"
stale_r1_pause_once="$workdir/stale-r1-pause-once"
stale_r1_validated="$workdir/stale-r1-validated"
stale_r1_mv_pid="$workdir/stale-r1-mv-pid"
stale_r1_release="$workdir/stale-r1-release"
stale_r1_mutated="$workdir/stale-r1-mutated"
stale_r1_claimed_b="$workdir/stale-r1-claimed-b"
stale_r1_moved_b="$workdir/stale-r1-moved-b"
stale_r1_removed_b="$workdir/stale-r1-removed-b"
stale_r1_hid_b="$workdir/stale-r1-hid-b"
stale_b_live="$workdir/stale-b-live"
stale_r2_retired_a="$workdir/stale-r2-retired-a"
stale_r2_paused="$workdir/stale-r2-paused"
stale_r2_release="$workdir/stale-r2-release"
stale_successor_owner="$workdir/stale-successor-owner.env"
stale_token_a=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
mkdir -p "$stale_parent" "$stale_r1_bin" "$stale_r2_bin"
seed_old_target "$stale_target"
mkdir -- "$stale_lock"
printf '%s\n' 'pid=999999' 'started=Mon Jan 1 00:00:00 2001' \
  "token=$stale_token_a" \
  >"$stale_lock/owner.env"
printf '%s\n' \
  '#!/bin/sh' \
  'src=""' \
  'dst=""' \
  'if test "${1:-}" = --; then src="${2:-}"; dst="${3:-}"; else src="${1:-}"; dst="${2:-}"; fi' \
  'case "$src:$dst" in' \
  '  "$GLM_TEST_LOCK/owner.env":"$GLM_TEST_LOCK/owner.env.retired."*)' \
  '    if mkdir "$GLM_TEST_PAUSE_ONCE" 2>/dev/null; then' \
  '      printf "%s\n" "$$" >"$GLM_TEST_MV_PID"' \
  '      : >"$GLM_TEST_VALIDATED"' \
  '      while ! test -f "$GLM_TEST_R1_RELEASE"; do sleep 0.01; done' \
  '    fi' \
  '    ;;' \
  'esac' \
  '"$GLM_TEST_REAL_MV" "$@"' \
  'ec=$?' \
  'if test "$ec" -eq 0 && test -f "$GLM_TEST_B_LIVE"; then' \
  '  case "$src:$dst" in' \
  '    "$GLM_TEST_LOCK/owner.env":"$GLM_TEST_LOCK/owner.env.retired."*)' \
  '      if cmp -s "$GLM_TEST_SUCCESSOR_OWNER" "$dst"; then' \
  '        : >"$GLM_TEST_CLAIMED_B"' \
  '        test -e "$src" || : >"$GLM_TEST_HID_B"' \
  '      fi' \
  '      : >"$GLM_TEST_MUTATED" ;;' \
  '    "$GLM_TEST_LOCK":"$GLM_TEST_LOCK.stale."*)' \
  '      : >"$GLM_TEST_MOVED_B" ;;' \
  '  esac' \
  'fi' \
  'exit "$ec"' \
  >"$stale_r1_bin/mv"
printf '%s\n' \
  '#!/bin/sh' \
  '"$GLM_TEST_REAL_RM" "$@"' \
  'ec=$?' \
  'if test "$ec" -eq 0 && test -f "$GLM_TEST_B_LIVE"; then' \
  '  : >"$GLM_TEST_REMOVED_B"' \
  'fi' \
  'exit "$ec"' \
  >"$stale_r1_bin/rm"
printf '%s\n' \
  '#!/bin/sh' \
  'src=""' \
  'dst=""' \
  'if test "${1:-}" = --; then src="${2:-}"; dst="${3:-}"; else src="${1:-}"; dst="${2:-}"; fi' \
  '"$GLM_TEST_REAL_MV" "$@"' \
  'ec=$?' \
  'if test "$ec" -eq 0; then' \
  '  case "$src:$dst" in' \
  '    "$GLM_TEST_LOCK/owner.env":"$GLM_TEST_LOCK/owner.env.retired."*)' \
  '      if grep -q "^token=$GLM_TEST_TOKEN_A$" "$dst"; then' \
  '        : >"$GLM_TEST_RETIRED_A"' \
  '      fi ;;' \
  '  esac' \
  'fi' \
  'exit "$ec"' \
  >"$stale_r2_bin/mv"
printf '%s\n' \
  '#!/bin/sh' \
  ': >"$GLM_TEST_R2_PAUSED"' \
  'while ! test -f "$GLM_TEST_R2_RELEASE"; do sleep 0.01; done' \
  'exec "$GLM_TEST_REAL_CP" "$@"' \
  >"$stale_r2_bin/cp"
chmod +x "$stale_r1_bin/mv" "$stale_r1_bin/rm" \
  "$stale_r2_bin/mv" "$stale_r2_bin/cp"
set -m
PATH="$stale_r1_bin:$PATH" \
  GLM_TEST_PAUSE_ONCE="$stale_r1_pause_once" \
  GLM_TEST_VALIDATED="$stale_r1_validated" \
  GLM_TEST_MV_PID="$stale_r1_mv_pid" \
  GLM_TEST_R1_RELEASE="$stale_r1_release" \
  GLM_TEST_MUTATED="$stale_r1_mutated" \
  GLM_TEST_CLAIMED_B="$stale_r1_claimed_b" \
  GLM_TEST_MOVED_B="$stale_r1_moved_b" \
  GLM_TEST_REMOVED_B="$stale_r1_removed_b" \
  GLM_TEST_HID_B="$stale_r1_hid_b" \
  GLM_TEST_B_LIVE="$stale_b_live" \
  GLM_TEST_SUCCESSOR_OWNER="$stale_successor_owner" \
  GLM_TEST_REAL_MV="$real_mv" GLM_TEST_REAL_RM="$real_rm" \
  GLM_TEST_LOCK="$stale_lock" \
  "$installer" "$stale_target" >"$workdir/stale-r1.out" 2>&1 &
stale_r1=$!
set +m
glm_test_cleanup_register_pid "$stale_r1"
wait_for_file "$stale_r1_validated"
stale_r1_mv_process="$(cat "$stale_r1_mv_pid")"
glm_test_cleanup_register_pid "$stale_r1_mv_process"
test "$(awk -F= '$1 == "token" { print $2; exit }' \
  "$stale_lock/owner.env")" = "$stale_token_a"
set -m
PATH="$stale_r2_bin:$PATH" GLM_TEST_REAL_CP="$real_cp" \
  GLM_TEST_REAL_MV="$real_mv" GLM_TEST_LOCK="$stale_lock" \
  GLM_TEST_TOKEN_A="$stale_token_a" \
  GLM_TEST_RETIRED_A="$stale_r2_retired_a" \
  GLM_TEST_R2_PAUSED="$stale_r2_paused" \
  GLM_TEST_R2_RELEASE="$stale_r2_release" \
  "$installer" "$stale_target" >"$workdir/stale-r2.out" 2>&1 &
stale_r2=$!
set +m
glm_test_cleanup_register_pid "$stale_r2"
stale_interleaved=0
for _ in {1..50}; do
  if test -f "$stale_r2_paused"; then
    stale_interleaved=1
    break
  fi
  sleep 0.01
done
if test "$stale_interleaved" -eq 0; then
  # R2 is blocked on the OS guard. Killing only the shell must not release the
  # inherited lock while its paused mv child can still mutate A.
  test "$(awk -F= '$1 == "token" { print $2; exit }' \
    "$stale_lock/owner.env")" = "$stale_token_a"
  kill -TERM "$stale_r1"
  sleep 0.1
  test ! -e "$stale_r2_paused" || {
    echo "serialization lock was released while R1 mutation child lived" >&2
    exit 1
  }
  kill -TERM "$stale_r1_mv_process" 2>/dev/null || true
fi
wait_for_file "$stale_r2_retired_a"
wait_for_file "$stale_r2_paused"
cp "$stale_lock/owner.env" "$stale_successor_owner"
successor_pid="$(awk -F= '$1 == "pid" { print $2; exit }' \
  "$stale_successor_owner")"
successor_token="$(awk -F= '$1 == "token" { print $2; exit }' \
  "$stale_successor_owner")"
test "$successor_token" != "$stale_token_a"
kill -0 "$successor_pid"
: >"$stale_b_live"
if test "$stale_interleaved" -eq 1; then
  : >"$stale_r1_release"
  wait_for_file "$stale_r1_mutated"
fi
stale_race_failed=0
if test -e "$stale_r1_claimed_b"; then
  echo "R1 claimed live successor generation B after validating A" >&2
  stale_race_failed=1
fi
if test -e "$stale_r1_moved_b"; then
  echo "R1 moved live successor generation B after validating A" >&2
  stale_race_failed=1
fi
if test -e "$stale_r1_removed_b"; then
  echo "R1 removed live successor generation B after validating A" >&2
  stale_race_failed=1
fi
if test -e "$stale_r1_hid_b"; then
  echo "R1 hid live successor generation B after validating A" >&2
  stale_race_failed=1
fi
if ! test -d "$stale_lock" || ! cmp -s "$stale_successor_owner" \
  "$stale_lock/owner.env"; then
  echo "R1 changed live successor generation B after validating A" >&2
  stale_race_failed=1
fi
test "$stale_race_failed" -eq 0
: >"$stale_r2_release"
set +e
wait "$stale_r1"
stale_r1_ec=$?
set -e
set +e
wait "$stale_r2"
stale_r2_ec=$?
set -e
if { test "$stale_interleaved" -eq 1 && test "$stale_r1_ec" -ne 0; } \
  || { test "$stale_interleaved" -eq 0 && test "$stale_r1_ec" -eq 0; } \
  || test "$stale_r2_ec" -ne 0; then
  echo "stale install recoverers failed r1=$stale_r1_ec r2=$stale_r2_ec" >&2
  sed -n '1,80p' "$workdir/stale-r1.out" >&2
  sed -n '1,80p' "$workdir/stale-r2.out" >&2
  exit 1
fi
diff -qr "$repo_skill" "$stale_target"
test ! -e "$stale_lock"

echo "glm-lane installer transaction: PASS"
