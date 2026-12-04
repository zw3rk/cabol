#!/usr/bin/env bash
# OX-C03: controller launchers accept only exact, clean task worktrees and
# serialize writers without copying controller work orders into FE trees.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
setup="$repo_root/lode/language-family/m3/scripts/setup-fe-worktrees.sh"
guard="$repo_root/lode/language-family/m3/scripts/fe-task-guard.sh"
mock_writer="$repo_root/scripts/test/family/fixtures/mock_fe_writer.cjs"
mock_electron="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
mock_zcode="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-fe-isolation.XXXXXX")"
failures=0
first_writer=""
first_mock_pid=""
extra_writer_pids=()
extra_mock_pids=()
extra_supervisor_pids=()
kill_fifo_fd_open=0
forced_env_bash_log=""

cleanup() {
  if test "$kill_fifo_fd_open" -eq 1; then
    exec 7>&-
    kill_fifo_fd_open=0
  fi
  if test -n "$first_mock_pid" && kill -0 "$first_mock_pid" 2>/dev/null; then
    kill "$first_mock_pid" 2>/dev/null || true
  fi
  if test -n "$first_writer"; then
    kill "$first_writer" 2>/dev/null || true
    wait "$first_writer" 2>/dev/null || true
  fi
  local pid
  if test "${#extra_mock_pids[@]}" -gt 0; then
    for pid in "${extra_mock_pids[@]}"; do
      kill "$pid" 2>/dev/null || true
    done
  fi
  if test "${#extra_writer_pids[@]}" -gt 0; then
    for pid in "${extra_writer_pids[@]}"; do
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
    done
  fi
  if test "${#extra_supervisor_pids[@]}" -gt 0; then
    for pid in "${extra_supervisor_pids[@]}"; do
      kill "$pid" 2>/dev/null || true
    done
  fi
  rm -rf -- "$workdir"
}
trap cleanup EXIT

fail_case() {
  local label="$1" detail="$2"
  printf 'FAIL %s: %s\n' "$label" "$detail" >&2
  failures=$((failures + 1))
}

# When Make starts this driver with macOS Bash 3.2, force every
# /usr/bin/env bash child (including the production guard) through the same
# interpreter. Record the resolved script arguments so the gate proves the
# guard itself crossed this boundary.
if test "${BASH_VERSINFO[0]}" -eq 3; then
  env_bash_dir="$workdir/bash3-env"
  forced_env_bash_log="$workdir/bash3-env.log"
  mkdir -p "$env_bash_dir"
  printf '%s\n' \
    '#!/bin/sh' \
    'printf "%s\n" "${1:-}" >>"$CABOL_FE_ENV_BASH_LOG"' \
    'exec "$CABOL_FE_REAL_ENV_BASH" "$@"' \
    >"$env_bash_dir/bash"
  chmod +x "$env_bash_dir/bash"
  CABOL_FE_ENV_BASH_LOG="$forced_env_bash_log"
  CABOL_FE_REAL_ENV_BASH=/bin/bash
  export CABOL_FE_ENV_BASH_LOG CABOL_FE_REAL_ENV_BASH
  PATH="$env_bash_dir:$PATH"
  export PATH
fi

expect_accept() {
  local label="$1"
  shift
  if ! "$@" >"$workdir/${label}.out" 2>&1; then
    fail_case "$label" "safe invocation was rejected"
    sed -n '1,80p' "$workdir/${label}.out" >&2
  fi
}

expect_reject() {
  local label="$1"
  shift
  if "$@" >"$workdir/${label}.out" 2>&1; then
    fail_case "$label" "unsafe invocation was accepted"
  fi
}

wait_for_file() {
  local path="$1" polls="${2:-100}" i
  for ((i = 0; i < polls; i++)); do
    test -f "$path" && return 0
    sleep 0.05
  done
  return 1
}

wait_for_exit() {
  local pid="$1" polls="${2:-100}" i
  for ((i = 0; i < polls; i++)); do
    kill -0 "$pid" 2>/dev/null || return 0
    sleep 0.05
  done
  return 1
}

remove_test_lock() {
  local lock="$1"
  test -d "$lock" || return 0
  find "$lock" -mindepth 1 -maxdepth 1 -type f -delete
  rmdir -- "$lock" 2>/dev/null || true
}

# Delay exactly the first child process-start lookup. The production guard
# sees an ordinary ps executable; this exported test wrapper makes the narrow
# post-$! / pre-child.env acquisition window deterministic without adding a
# production-only test hook.
CABOL_FE_TEST_REAL_PS="$(command -v ps)"
export CABOL_FE_TEST_REAL_PS
ps() {
  local target=""
  if test "${CABOL_FE_TEST_DELAY_CHILD_LSTART:-0}" = 1 \
    && test "${1:-}" = -o && test "${2:-}" = 'lstart=' \
    && test "${3:-}" = -p; then
    target="${4:-}"
    if test -n "$target" && test "$target" != "$$" \
      && mkdir "${CABOL_FE_TEST_DELAY_MARKER}.claim" 2>/dev/null; then
      printf '%s\n' "$target" >"$CABOL_FE_TEST_DELAY_MARKER"
      if test -n "${CABOL_FE_TEST_DELAY_RELEASE:-}"; then
        while ! test -f "$CABOL_FE_TEST_DELAY_RELEASE"; do sleep 0.05; done
      else
        sleep "${CABOL_FE_TEST_DELAY_SECONDS:-3}"
      fi
    fi
  fi
  "$CABOL_FE_TEST_REAL_PS" "$@"
}
export -f ps

init_repo() {
  local path="$1"
  mkdir -p "$path"
  git -C "$path" init -q -b master
  git -C "$path" config user.email "fe-isolation@example.com"
  git -C "$path" config user.name "FE isolation test"
  printf 'baseline\n' >"$path/tracked.txt"
  git -C "$path" add tracked.txt
  git -C "$path" commit -q -m baseline
}

controller="$workdir/controller"
lane_base="$workdir/lanes"
plain_base="$workdir/plain"
init_repo "$controller"
base_sha="$(git -C "$controller" rev-parse HEAD)"
mkdir -p "$lane_base" "$plain_base"

for lane in pascard adabasic karda cardalog; do
  task_path="$lane_base/cabol-$lane-guard-r1"
  git -C "$controller" worktree add -q -b "family/$lane-guard-r1" \
    "$task_path" "$base_sha"
done

git -C "$controller" commit -q --allow-empty -m "controller moved"
newer_sha="$(git -C "$controller" rev-parse HEAD)"

for lane in pascard adabasic karda cardalog; do
  mkdir -p "$plain_base/cabol-$lane"
done
plain_task="$plain_base/cabol-adabasic-plain-r1"
mkdir -p "$plain_task"
expect_reject plain_dir env \
  CABOL_CTRL_ROOT="$controller" CABOL_WORKTREE_BASE="$plain_base" \
  "$setup" --lane adabasic --task plain-r1 --path "$plain_task" \
  --branch family/adabasic-plain-r1 --base "$base_sha"

# The old setup script ignores the explicit task arguments. Let it create its
# legacy default worktrees in this disposable repository so later dispatch
# probes can prove the controller-to-FE work-order copy.
expect_accept exact_setup env \
  CABOL_CTRL_ROOT="$controller" CABOL_WORKTREE_BASE="$lane_base" \
  "$setup" --lane adabasic --task guard-r1 \
  --path "$lane_base/cabol-adabasic-guard-r1" \
  --branch family/adabasic-guard-r1 --base "$base_sha"

shared_task_path="$lane_base/cabol-cardalog-dev"
expect_reject default_shared_task env \
  CABOL_CTRL_ROOT="$controller" CABOL_WORKTREE_BASE="$lane_base" \
  "$setup" --lane cardalog --task dev --path "$shared_task_path" \
  --branch family/cardalog-dev --base "$base_sha"
if test -e "$shared_task_path" \
  || git -C "$controller" show-ref --verify --quiet refs/heads/family/cardalog-dev; then
  fail_case default_shared_task "setup left a retired shared branch or path"
fi

adabasic="$lane_base/cabol-adabasic-guard-r1"
pascard="$lane_base/cabol-pascard-guard-r1"
karda="$lane_base/cabol-karda-guard-r1"
cardalog="$lane_base/cabol-cardalog-guard-r1"
adabasic_tui="$repo_root/lode/language-family/m3/scripts/zcode-adabasic-tui.sh"
pascard_tui="$repo_root/lode/language-family/m3/scripts/zcode-pascard-tui.sh"
karda_tui="$repo_root/lode/language-family/m3/scripts/zcode-karda-tui.sh"

expect_reject controller_fallback env -u CABOL_ADABASIC_ROOT \
  CABOL_CTRL_ROOT="$controller" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/adabasic-guard-r1 CABOL_FE_BASE="$base_sha" \
  ZCODE_BIN="$mock_writer" "$adabasic_tui"

expect_reject wrong_ref env CABOL_CTRL_ROOT="$controller" \
  CABOL_ADABASIC_ROOT="$adabasic" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/adabasic-wrong-r1 CABOL_FE_BASE="$base_sha" \
  ZCODE_BIN="$mock_writer" "$adabasic_tui"

expect_reject stale_base env CABOL_CTRL_ROOT="$controller" \
  CABOL_ADABASIC_ROOT="$adabasic" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/adabasic-guard-r1 CABOL_FE_BASE="$newer_sha" \
  ZCODE_BIN="$mock_writer" "$adabasic_tui"

foreign_controller="$workdir/foreign-controller"
foreign_parent="$workdir/foreign-lanes"
foreign_adabasic="$foreign_parent/cabol-adabasic-foreign-r1"
init_repo "$foreign_controller"
foreign_base="$(git -C "$foreign_controller" rev-parse HEAD)"
mkdir -p "$foreign_parent"
git -C "$foreign_controller" worktree add -q \
  -b family/adabasic-foreign-r1 "$foreign_adabasic" "$foreign_base"
expect_reject foreign_repository env CABOL_CTRL_ROOT="$controller" \
  CABOL_ADABASIC_ROOT="$foreign_adabasic" CABOL_FE_TASK=foreign-r1 \
  CABOL_FE_BRANCH=family/adabasic-foreign-r1 CABOL_FE_BASE="$foreign_base" \
  ZCODE_BIN="$mock_writer" "$adabasic_tui"

printf 'dirty\n' >>"$adabasic/tracked.txt"
expect_reject dirty_worktree env CABOL_CTRL_ROOT="$controller" \
  CABOL_ADABASIC_ROOT="$adabasic" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/adabasic-guard-r1 CABOL_FE_BASE="$base_sha" \
  ZCODE_BIN="$mock_writer" "$adabasic_tui"
git -C "$adabasic" restore -- tracked.txt

live_marker="$workdir/live-writer.marker"
env CABOL_CTRL_ROOT="$controller" CABOL_PASCARD_ROOT="$pascard" \
  CABOL_FE_TASK=guard-r1 CABOL_FE_BRANCH=family/pascard-guard-r1 \
  CABOL_FE_BASE="$base_sha" ZCODE_BIN="$mock_writer" \
  MOCK_FE_WRITER_MODE=hold MOCK_FE_WRITER_MARKER="$live_marker" \
  "$pascard_tui" >"$workdir/live-first.out" 2>&1 &
first_writer=$!
if ! wait_for_file "$live_marker" 200; then
  fail_case duplicate_live_writer "first writer did not start"
  kill -TERM "$first_writer" 2>/dev/null || true
else
  expect_reject duplicate_live_writer env CABOL_CTRL_ROOT="$controller" \
    CABOL_PASCARD_ROOT="$pascard" CABOL_FE_TASK=guard-r1 \
    CABOL_FE_BRANCH=family/pascard-guard-r1 CABOL_FE_BASE="$base_sha" \
    ZCODE_BIN="$mock_writer" MOCK_FE_WRITER_MODE=ok "$pascard_tui"
fi
if test -f "$live_marker"; then
  first_mock_pid="$(cat "$live_marker")"
  kill "$first_mock_pid" 2>/dev/null || true
fi
wait "$first_writer" 2>/dev/null || true
if test -n "$first_mock_pid" && kill -0 "$first_mock_pid" 2>/dev/null; then
  fail_case duplicate_live_writer "mock writer survived kill/wait"
fi
if test -n "$first_writer" && kill -0 "$first_writer" 2>/dev/null; then
  fail_case duplicate_live_writer "guard process survived wait"
fi
live_lock="$(git -C "$pascard" rev-parse --git-path cabol-fe-writer.lock)"
if test -e "$live_lock"; then
  fail_case duplicate_live_writer "writer lock remained after child exit"
fi
first_writer=""
first_mock_pid=""

# A cooperative guard termination must reach the writer and wait for it
# before releasing the one-writer lock.
term_marker="$workdir/term-writer.marker"
term_seen="$workdir/term-forwarded.marker"
env CABOL_CTRL_ROOT="$controller" CABOL_PASCARD_ROOT="$pascard" \
  CABOL_FE_TASK=guard-r1 CABOL_FE_BRANCH=family/pascard-guard-r1 \
  CABOL_FE_BASE="$base_sha" ZCODE_BIN="$mock_writer" \
  MOCK_FE_WRITER_MODE=hold MOCK_FE_WRITER_MARKER="$term_marker" \
  MOCK_FE_WRITER_TERM_MARKER="$term_seen" \
  "$pascard_tui" >"$workdir/term-writer.out" 2>&1 &
term_guard=$!
extra_writer_pids+=("$term_guard")
if ! wait_for_file "$term_marker" 200; then
  fail_case term_forward "mock writer did not start"
  kill -TERM "$term_guard" 2>/dev/null || true
else
  term_child="$(cat "$term_marker")"
  extra_mock_pids+=("$term_child")
  kill -TERM "$term_guard" 2>/dev/null || true
  wait_for_exit "$term_child" 100 || true
  if ! test -f "$term_seen"; then
    fail_case term_forward "guard did not forward TERM to mock writer"
  fi
  if kill -0 "$term_child" 2>/dev/null; then
    fail_case term_forward "guard released control before mock writer exited"
    kill -TERM "$term_child" 2>/dev/null || true
  fi
fi
wait "$term_guard" 2>/dev/null || true
term_lock="$(git -C "$pascard" rev-parse --git-path cabol-fe-writer.lock)"
if test -e "$term_lock"; then
  fail_case term_forward "writer lock remained after forwarded TERM and wait"
fi

for forwarded_signal in HUP INT; do
  signal_name="$(printf '%s' "$forwarded_signal" | tr '[:upper:]' '[:lower:]')"
  signal_marker="$workdir/$signal_name-writer.marker"
  signal_seen="$workdir/$signal_name-forwarded.marker"
  (
    for ((signal_poll = 0; signal_poll < 200; signal_poll++)); do
      if test -f "$term_lock/owner.env" && test -f "$signal_marker"; then
        signal_guard="$(awk -F= '$1 == "owner_pid" { print $2; exit }' \
          "$term_lock/owner.env")"
        kill -"$forwarded_signal" "$signal_guard"
        exit
      fi
      sleep 0.05
    done
    exit 1
  ) &
  signal_sender=$!
  extra_writer_pids+=("$signal_sender")
  set +e
  env CABOL_CTRL_ROOT="$controller" CABOL_PASCARD_ROOT="$pascard" \
    CABOL_FE_TASK=guard-r1 CABOL_FE_BRANCH=family/pascard-guard-r1 \
    CABOL_FE_BASE="$base_sha" ZCODE_BIN="$mock_writer" \
    MOCK_FE_WRITER_MODE=hold MOCK_FE_WRITER_MARKER="$signal_marker" \
    MOCK_FE_WRITER_TERM_MARKER="$signal_seen" \
    "$pascard_tui" >"$workdir/$signal_name-writer.out" 2>&1
  signal_status=$?
  set -e
  wait "$signal_sender" || \
    fail_case "${signal_name}_forward" "signal sender did not find the guard"
  signal_child="$(cat "$signal_marker" 2>/dev/null || true)"
  test -n "$signal_child" && extra_mock_pids+=("$signal_child")
  if ! grep -q "^SIG${forwarded_signal}:$signal_child$" "$signal_seen" 2>/dev/null; then
    fail_case "${signal_name}_forward" \
      "guard did not forward $forwarded_signal to mock writer"
  fi
  if kill -0 "$signal_child" 2>/dev/null; then
    fail_case "${signal_name}_forward" \
      "guard did not wait for mock writer after $forwarded_signal"
    kill -TERM "$signal_child" 2>/dev/null || true
  fi
  case "$forwarded_signal:$signal_status" in
    HUP:129 | INT:130) ;;
    *) fail_case "${signal_name}_forward" "unexpected guard status $signal_status" ;;
  esac
  if test -e "$term_lock"; then
    fail_case "${signal_name}_forward" \
      "writer lock remained after forwarded $forwarded_signal"
  fi
done

# The guard knows the direct child as soon as `$!` is assigned. If metadata
# publication times out, it must terminate and reap that known child before
# retiring the lock. Otherwise the old child can write through a replacement
# lock pathname and execute through the successor's launch gate.
acquire_delay_marker="$workdir/acquire-delay-child.pid"
acquire_delay_release="$workdir/acquire-delay-release"
acquire_runs="$workdir/acquire-generation-runs"
acquire_lock="$(git -C "$pascard" rev-parse --git-path cabol-fe-writer.lock)"
env CABOL_FE_TEST_DELAY_CHILD_LSTART=1 \
  CABOL_FE_TEST_DELAY_MARKER="$acquire_delay_marker" \
  CABOL_FE_TEST_DELAY_RELEASE="$acquire_delay_release" \
  "$guard" run --lane pascard --task guard-r1 --path "$pascard" \
  --branch family/pascard-guard-r1 --base "$base_sha" \
  --controller-root "$controller" -- \
  /bin/sh -c 'printf "first-start\n" >>"$1"; sleep 30' sh "$acquire_runs" \
  >"$workdir/acquire-timeout.out" 2>&1 &
acquire_guard=$!
extra_writer_pids+=("$acquire_guard")
if ! wait_for_file "$acquire_delay_marker" 200; then
  fail_case acquisition_timeout_reap "delayed acquisition child was not observed"
fi
acquire_child="$(cat "$acquire_delay_marker" 2>/dev/null || true)"
test -n "$acquire_child" && extra_mock_pids+=("$acquire_child")
set +e
wait "$acquire_guard" 2>/dev/null
acquire_status=$?
set -e
test "$acquire_status" -eq 2 \
  || fail_case acquisition_timeout_reap "unexpected acquisition status $acquire_status"
if test -n "$acquire_child" && kill -0 "$acquire_child" 2>/dev/null; then
  fail_case acquisition_timeout_reap "known acquisition child survived owner exit"
fi
if test -e "$acquire_lock"; then
  fail_case acquisition_timeout_reap "lock remained after acquisition child was reaped"
fi

# Keep a successor generation alive across the old child's delayed wake-up.
# A correct guard has already reaped the old child, so only `second-start`
# can appear. The rejected implementation runs both commands here.
second_started="$workdir/acquire-second.started"
env "$guard" run --lane pascard --task guard-r1 --path "$pascard" \
  --branch family/pascard-guard-r1 --base "$base_sha" \
  --controller-root "$controller" -- \
  /bin/sh -c 'printf "second-start\n" >>"$1"; : >"$2"; sleep 15' \
  sh "$acquire_runs" "$second_started" \
  >"$workdir/acquire-successor.out" 2>&1 &
successor_guard=$!
extra_writer_pids+=("$successor_guard")
if ! wait_for_file "$second_started" 40; then
  fail_case acquisition_generation "successor generation did not launch"
else
  sleep 11
fi
if grep -q '^first-start$' "$acquire_runs" 2>/dev/null; then
  fail_case acquisition_generation "old acquisition child used successor launch gate"
fi
test "$(grep -c '^second-start$' "$acquire_runs" 2>/dev/null || true)" -eq 1 \
  || fail_case acquisition_generation "successor did not run exactly once"
kill -TERM "$successor_guard" 2>/dev/null || true
wait "$successor_guard" 2>/dev/null || true
if test -n "$acquire_child" && kill -0 "$acquire_child" 2>/dev/null; then
  kill -KILL "$acquire_child" 2>/dev/null || true
  wait_for_exit "$acquire_child" 40 || true
fi
remove_test_lock "$acquire_lock"

# Signals in the same acquisition window must not block in wait(2). They must
# produce the conventional status, reap the known child, and leave no lock.
for acquisition_signal_case in HUP:129 INT:130 TERM:143; do
  acquisition_signal="${acquisition_signal_case%%:*}"
  acquisition_expected="${acquisition_signal_case##*:}"
  acquisition_name="$(printf '%s' "$acquisition_signal" | tr '[:upper:]' '[:lower:]')"
  acquisition_marker="$workdir/acquire-$acquisition_name-child.pid"
  acquisition_signal_lock="$(git -C "$karda" rev-parse --git-path cabol-fe-writer.lock)"
  (
    if wait_for_file "$acquisition_marker" 80 \
      && wait_for_file "$acquisition_signal_lock/owner.env" 20; then
      acquisition_owner="$(awk -F= '$1 == "owner_pid" { print $2; exit }' \
        "$acquisition_signal_lock/owner.env")"
      kill -"$acquisition_signal" "$acquisition_owner"
    else
      exit 1
    fi
  ) &
  acquisition_sender=$!
  extra_writer_pids+=("$acquisition_sender")
  set +e
  timeout -k 2 8 env CABOL_FE_TEST_DELAY_CHILD_LSTART=1 \
    CABOL_FE_TEST_DELAY_MARKER="$acquisition_marker" \
    CABOL_FE_TEST_DELAY_SECONDS=5 \
    "$guard" run --lane karda --task guard-r1 --path "$karda" \
    --branch family/karda-guard-r1 --base "$base_sha" \
    --controller-root "$controller" -- /bin/sh -c 'sleep 30' \
    >"$workdir/acquire-$acquisition_name.out" 2>&1
  acquisition_status=$?
  set -e
  wait "$acquisition_sender" 2>/dev/null \
    || fail_case "acquisition_${acquisition_name}" "signal sender failed"
  test "$acquisition_status" -eq "$acquisition_expected" \
    || fail_case "acquisition_${acquisition_name}" \
      "expected $acquisition_expected, got $acquisition_status"
  acquisition_child="$(cat "$acquisition_marker" 2>/dev/null || true)"
  test -n "$acquisition_child" && extra_mock_pids+=("$acquisition_child")
  if test -n "$acquisition_child" \
    && kill -0 "$acquisition_child" 2>/dev/null; then
    fail_case "acquisition_${acquisition_name}" \
      "known acquisition child survived $acquisition_signal"
    kill -KILL "$acquisition_child" 2>/dev/null || true
    wait_for_exit "$acquisition_child" 40 || true
  fi
  if test -e "$acquisition_signal_lock"; then
    fail_case "acquisition_${acquisition_name}" \
      "writer lock remained after $acquisition_signal"
    remove_test_lock "$acquisition_signal_lock"
  fi
done

# SIGKILL cannot be forwarded. The durable lock metadata must therefore keep
# both normal launch and explicit recovery closed while the orphan is alive.
kill_marker="$workdir/kill-writer.marker"
env CABOL_CTRL_ROOT="$controller" CABOL_PASCARD_ROOT="$pascard" \
  CABOL_FE_TASK=guard-r1 CABOL_FE_BRANCH=family/pascard-guard-r1 \
  CABOL_FE_BASE="$base_sha" ZCODE_BIN="$mock_writer" \
  MOCK_FE_WRITER_MODE=hold MOCK_FE_WRITER_MARKER="$kill_marker" \
  "$pascard_tui" >"$workdir/kill-writer.out" 2>&1 &
kill_guard=$!
extra_writer_pids+=("$kill_guard")
if ! wait_for_file "$kill_marker" 200; then
  fail_case killed_guard_live_child "mock writer did not start"
  kill -TERM "$kill_guard" 2>/dev/null || true
  wait "$kill_guard" 2>/dev/null || true
else
  kill_child="$(cat "$kill_marker")"
  extra_mock_pids+=("$kill_child")
  kill_supervisor="$(awk -F= '$1 == "child_pid" { print $2; exit }' \
    "$term_lock/child.env")"
  if ! [[ "$kill_supervisor" =~ ^[0-9]+$ ]]; then
    fail_case killed_guard_supervisor_reap \
      "writer supervisor identity was not recorded before owner SIGKILL"
  else
    extra_supervisor_pids+=("$kill_supervisor")
  fi
  kill_token="$(awk -F= '$1 == "token" { print $2; exit }' \
    "$term_lock/owner.env")"
  kill_decision_fifo="$term_lock/decision.$kill_token"
  if ! test -p "$kill_decision_fifo"; then
    fail_case killed_guard_supervisor_reap \
      "writer supervisor decision FIFO was not published"
  else
    # Hold an independent write descriptor after the owner dies. The old
    # supervisor relied only on FIFO EOF and leaked forever after its writer
    # group drained. The bounded owner-identity probe must release it.
    exec 7<>"$kill_decision_fifo"
    kill_fifo_fd_open=1
  fi
  kill -KILL "$kill_guard" 2>/dev/null || true
  wait "$kill_guard" 2>/dev/null || true
  if ! kill -0 "$kill_child" 2>/dev/null; then
    fail_case killed_guard_live_child "SIGKILL did not leave the test child alive"
  fi
  expect_reject killed_guard_normal_reject env CABOL_CTRL_ROOT="$controller" \
    CABOL_PASCARD_ROOT="$pascard" CABOL_FE_TASK=guard-r1 \
    CABOL_FE_BRANCH=family/pascard-guard-r1 CABOL_FE_BASE="$base_sha" \
    ZCODE_BIN="$mock_writer" MOCK_FE_WRITER_MODE=ok "$pascard_tui"
  expect_reject killed_guard_recovery_reject env CABOL_CTRL_ROOT="$controller" \
    CABOL_PASCARD_ROOT="$pascard" CABOL_FE_TASK=guard-r1 \
    CABOL_FE_BRANCH=family/pascard-guard-r1 CABOL_FE_BASE="$base_sha" \
    CABOL_FE_RECOVER_STALE_LOCK=1 ZCODE_BIN="$mock_writer" \
    MOCK_FE_WRITER_MODE=ok "$pascard_tui"
  if ! test -d "$term_lock"; then
    fail_case killed_guard_live_child "lock disappeared while recorded writer child was alive"
  fi
  kill -TERM "$kill_child" 2>/dev/null || true
  wait_for_exit "$kill_child" 100 || true
  if kill -0 "$kill_child" 2>/dev/null; then
    fail_case killed_guard_live_child "orphan mock writer did not exit"
    kill -KILL "$kill_child" 2>/dev/null || true
  fi
  if test -n "${kill_supervisor:-}" \
    && ! wait_for_exit "$kill_supervisor" 40; then
    fail_case killed_guard_supervisor_reap \
      "orphan writer supervisor survived after its process group drained"
    kill -KILL "$kill_supervisor" 2>/dev/null || true
  fi
  if test "$kill_fifo_fd_open" -eq 1; then
    exec 7>&-
    kill_fifo_fd_open=0
  fi
  expect_accept killed_guard_recovery_after_exit env \
    CABOL_CTRL_ROOT="$controller" CABOL_PASCARD_ROOT="$pascard" \
    CABOL_FE_TASK=guard-r1 CABOL_FE_BRANCH=family/pascard-guard-r1 \
    CABOL_FE_BASE="$base_sha" CABOL_FE_RECOVER_STALE_LOCK=1 \
    ZCODE_BIN="$mock_writer" MOCK_FE_WRITER_MODE=ok "$pascard_tui"
  if test -e "$term_lock"; then
    fail_case killed_guard_recovery_after_exit "lock remained after orphan exited and recovery completed"
  fi
fi

lock_path="$(git -C "$karda" rev-parse --git-path cabol-fe-writer.lock)"
mkdir -p "$lock_path"
expect_reject acquisition_window_normal env CABOL_CTRL_ROOT="$controller" \
  CABOL_KARDA_ROOT="$karda" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/karda-guard-r1 CABOL_FE_BASE="$base_sha" \
  ZCODE_BIN="$mock_writer" "$karda_tui"
expect_reject acquisition_window_recovery env CABOL_CTRL_ROOT="$controller" \
  CABOL_KARDA_ROOT="$karda" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/karda-guard-r1 CABOL_FE_BASE="$base_sha" \
  CABOL_FE_RECOVER_STALE_LOCK=1 ZCODE_BIN="$mock_writer" "$karda_tui"
if ! test -d "$lock_path"; then
  fail_case acquisition_window_recovery \
    "explicit recovery removed a lock with incomplete owner metadata"
else
  rmdir -- "$lock_path"
fi

mkdir -p "$lock_path"
printf '%s\n' 'format=2' 'state=acquiring' 'owner_pid=999999' \
  'owner_started=Mon Jan 1 00:00:00 2001' 'token=dead-acquirer' \
  >"$lock_path/owner.env"
expect_reject killed_acquirer_recovery env CABOL_CTRL_ROOT="$controller" \
  CABOL_KARDA_ROOT="$karda" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/karda-guard-r1 CABOL_FE_BASE="$base_sha" \
  CABOL_FE_RECOVER_STALE_LOCK=1 ZCODE_BIN="$mock_writer" "$karda_tui"
if ! test -d "$lock_path"; then
  fail_case killed_acquirer_recovery \
    "explicit recovery removed a dead acquiring-state lock"
else
  rm -f -- "$lock_path/owner.env"
  rmdir -- "$lock_path"
fi

# Format 3 records the isolated child generation before the launch gate. Once
# both exact identities and the recorded group are dead, bounded-launcher
# cleanup can safely retire this acquisition-only lock.
mkdir -p "$lock_path"
printf '%s\n' 'format=3' 'state=acquiring' 'owner_pid=999999' \
  'owner_started=Mon Jan 1 00:00:00 2001' 'token=dead-v3-acquirer' \
  >"$lock_path/owner.env"
printf '%s\n' 'format=3' 'token=dead-v3-acquirer' 'child_pid=999998' \
  'child_started=Mon Jan 1 00:00:00 2001' 'child_pgid=999998' \
  'child_group_isolated=1' >"$lock_path/child.env"
expect_accept killed_v3_acquirer_recovery "$guard" recover \
  --recover-stale-lock --lane karda --task guard-r1 --path "$karda" \
  --branch family/karda-guard-r1 --base "$base_sha" \
  --controller-root "$controller"
if test -e "$lock_path"; then
  fail_case killed_v3_acquirer_recovery \
    "verified dead format-3 acquisition lock remained after recovery"
  remove_test_lock "$lock_path"
fi

# A dead recorded child plus a live process that happens to own the numeric
# PGID is not proof that the live process belongs to this lock generation.
# Recovery must fail closed and must never signal that unrelated group.
reused_group_signal="$workdir/reused-group.signal"
set -m
(
  trap 'printf "signalled\n" >"$reused_group_signal"; exit 0' HUP INT TERM
  while :; do sleep 1; done
) &
reused_group_pid=$!
set +m
extra_mock_pids+=("$reused_group_pid")
reused_group_pgid="$(ps -o pgid= -p "$reused_group_pid" \
  | awk '{$1=$1; print; exit}')"
if test "$reused_group_pgid" != "$reused_group_pid"; then
  fail_case reused_group_recovery "sentinel did not receive an isolated group"
else
  mkdir -p "$lock_path"
  printf '%s\n' 'format=3' 'state=running' 'owner_pid=999999' \
    'owner_started=Mon Jan 1 00:00:00 2001' 'token=reused-group' \
    >"$lock_path/owner.env"
  printf '%s\n' 'format=3' 'token=reused-group' 'child_pid=999998' \
    'child_started=Mon Jan 1 00:00:00 2001' \
    "child_pgid=$reused_group_pgid" 'child_group_isolated=1' \
    >"$lock_path/child.env"
  expect_reject reused_group_recovery env CABOL_CTRL_ROOT="$controller" \
    CABOL_KARDA_ROOT="$karda" CABOL_FE_TASK=guard-r1 \
    CABOL_FE_BRANCH=family/karda-guard-r1 CABOL_FE_BASE="$base_sha" \
    CABOL_FE_RECOVER_STALE_LOCK=1 ZCODE_BIN="$mock_writer" "$karda_tui"
  if ! kill -0 "$reused_group_pid" 2>/dev/null \
    || test -f "$reused_group_signal"; then
    fail_case reused_group_recovery \
      "recovery signalled an unrelated reused process group"
  fi
  rm -f -- "$lock_path/child.env" "$lock_path/owner.env"
  rmdir -- "$lock_path"
fi
kill -TERM "$reused_group_pid" 2>/dev/null || true
wait "$reused_group_pid" 2>/dev/null || true

mkdir -p "$lock_path"
printf 'pid=999999\n' >"$lock_path/owner.env"
expect_reject stale_lock env CABOL_CTRL_ROOT="$controller" \
  CABOL_KARDA_ROOT="$karda" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/karda-guard-r1 CABOL_FE_BASE="$base_sha" \
  ZCODE_BIN="$mock_writer" "$karda_tui"
expect_accept stale_lock_recovery env CABOL_CTRL_ROOT="$controller" \
  CABOL_KARDA_ROOT="$karda" CABOL_FE_TASK=guard-r1 \
  CABOL_FE_BRANCH=family/karda-guard-r1 CABOL_FE_BASE="$base_sha" \
  CABOL_FE_RECOVER_STALE_LOCK=1 ZCODE_BIN="$mock_writer" "$karda_tui"
if test -e "$lock_path"; then
  fail_case stale_lock_recovery "writer lock remained after explicit recovery"
fi

# Two recoverers must not retire a successor generation. Pause only the first
# directory move of this lock path; a live writer started in that window must
# still own the lock after the delayed recoverer resumes.
race_bin="$workdir/race-mv-bin"
race_paused="$workdir/race-r1.paused"
race_claim="$workdir/race-r1.claim"
race_b_marker="$workdir/race-successor.marker"
mkdir -p "$race_bin"
printf '%s\n' \
  '#!/bin/sh' \
  'src=""' \
  'dst=""' \
  'if test "${1:-}" = --; then src="${2:-}"; dst="${3:-}"; else src="${1:-}"; dst="${2:-}"; fi' \
  'if test "$src" = "$GLM_TEST_LOCK"; then' \
  '  case "$dst" in' \
  '    *.retired.*|*.stale.*)' \
  '      if mkdir "$GLM_TEST_CLAIM" 2>/dev/null; then' \
  '        : >"$GLM_TEST_PAUSED"' \
  '        sleep 2' \
  '      fi' \
  '      ;;' \
  '  esac' \
  'fi' \
  'exec /bin/mv "$@"' \
  >"$race_bin/mv"
chmod +x "$race_bin/mv"
mkdir -p "$lock_path"
printf '%s\n' 'format=3' 'state=running' 'owner_pid=999999' \
  'owner_started=Mon Jan 1 00:00:00 2001' 'token=race-gen-a' \
  >"$lock_path/owner.env"
printf '%s\n' 'format=3' 'token=race-gen-a' 'child_pid=999998' \
  'child_started=Mon Jan 1 00:00:00 2001' 'child_pgid=999998' \
  'child_group_isolated=1' >"$lock_path/child.env"
PATH="$race_bin:$PATH" GLM_TEST_LOCK="$lock_path" \
  GLM_TEST_PAUSED="$race_paused" GLM_TEST_CLAIM="$race_claim" \
  "$guard" recover --recover-stale-lock --lane karda --task guard-r1 \
  --path "$karda" --branch family/karda-guard-r1 --base "$base_sha" \
  --controller-root "$controller" \
  >"$workdir/race-r1.out" 2>&1 &
race_r1=$!
extra_writer_pids+=("$race_r1")
if ! wait_for_file "$race_paused" 80; then
  fail_case successor_generation_race "delayed recoverer did not pause at lock retirement"
  kill -TERM "$race_r1" 2>/dev/null || true
else
  set +e
  "$guard" recover --recover-stale-lock --lane karda --task guard-r1 \
    --path "$karda" --branch family/karda-guard-r1 --base "$base_sha" \
    --controller-root "$controller" \
    >"$workdir/race-r2.out" 2>&1
  set -e
  env CABOL_CTRL_ROOT="$controller" CABOL_KARDA_ROOT="$karda" \
    CABOL_FE_TASK=guard-r1 CABOL_FE_BRANCH=family/karda-guard-r1 \
    CABOL_FE_BASE="$base_sha" ZCODE_BIN="$mock_writer" \
    MOCK_FE_WRITER_MODE=hold MOCK_FE_WRITER_MARKER="$race_b_marker" \
    "$karda_tui" >"$workdir/race-successor.out" 2>&1 &
  race_b=$!
  extra_writer_pids+=("$race_b")
  wait_for_file "$race_b_marker" 200 || true
  race_successor_pid=""
  if test -f "$race_b_marker"; then
    race_successor_pid="$(cat "$race_b_marker")"
    extra_mock_pids+=("$race_successor_pid")
  fi
  wait "$race_r1" 2>/dev/null || true
  if test -n "$race_successor_pid" \
    && kill -0 "$race_successor_pid" 2>/dev/null; then
    if ! test -d "$lock_path"; then
      fail_case successor_generation_race \
        "stale recoverer retired a live successor lock generation"
    else
      race_token="$(awk -F= '$1 == "token" { print $2; exit }' \
        "$lock_path/owner.env" 2>/dev/null || true)"
      if test "$race_token" = race-gen-a; then
        fail_case successor_generation_race \
          "successor writer is live under the retired generation token"
      fi
    fi
    kill -TERM "$race_successor_pid" 2>/dev/null || true
    wait_for_exit "$race_successor_pid" 40 || true
  fi
  kill -TERM "$race_b" 2>/dev/null || true
  wait "$race_b" 2>/dev/null || true
  if test -n "$race_successor_pid" && kill -0 "$race_successor_pid" 2>/dev/null; then
    kill -KILL "$race_successor_pid" 2>/dev/null || true
  fi
  remove_test_lock "$lock_path"
  find "$workdir" -name 'cabol-fe-writer.lock.retired.*' -prune -exec rm -rf {} + \
    2>/dev/null || true
fi

dispatch_log="$workdir/dispatch-log"
mkdir -p "$dispatch_log"
expect_accept dispatch_four env CABOL_CTRL_ROOT="$repo_root" \
  CABOL_FE_CONTROLLER_ROOT="$controller" \
  CABOL_WORKTREE_BASE="$lane_base" \
  CABOL_PASCARD_ROOT="$pascard" CABOL_PASCARD_TASK=guard-r1 \
  CABOL_PASCARD_BRANCH=family/pascard-guard-r1 CABOL_PASCARD_BASE="$base_sha" \
  CABOL_ADABASIC_ROOT="$adabasic" CABOL_ADABASIC_TASK=guard-r1 \
  CABOL_ADABASIC_BRANCH=family/adabasic-guard-r1 CABOL_ADABASIC_BASE="$base_sha" \
  CABOL_KARDA_ROOT="$karda" CABOL_KARDA_TASK=guard-r1 \
  CABOL_KARDA_BRANCH=family/karda-guard-r1 CABOL_KARDA_BASE="$base_sha" \
  CABOL_CARDALOG_ROOT="$cardalog" CABOL_CARDALOG_TASK=guard-r1 \
  CABOL_CARDALOG_BRANCH=family/cardalog-guard-r1 CABOL_CARDALOG_BASE="$base_sha" \
  ZCODE_ELECTRON="$mock_electron" ZCODE_CJS="$mock_zcode" MOCK_GLM_MODE=ok \
  "$repo_root/lode/language-family/m4/scripts/dispatch-four-glm.sh" \
  "$dispatch_log"

for lane in pascard adabasic karda cardalog; do
  pidfile="$dispatch_log/$lane.manager.pid"
  if ! test -f "$pidfile"; then
    fail_case dispatch_four "missing dispatcher PID for $lane"
    continue
  fi
  dispatch_pid="$(cat "$pidfile")"
  for ((dispatch_poll = 0; dispatch_poll < 60; dispatch_poll++)); do
    kill -0 "$dispatch_pid" 2>/dev/null || break
    sleep 0.05
  done
  if kill -0 "$dispatch_pid" 2>/dev/null; then
    kill "$dispatch_pid" 2>/dev/null || true
    fail_case dispatch_four "mock dispatcher survived for $lane"
  fi
  case "$lane" in
    pascard) lane_path="$pascard" ;;
    adabasic) lane_path="$adabasic" ;;
    karda) lane_path="$karda" ;;
    cardalog) lane_path="$cardalog" ;;
  esac
  lane_lock="$(git -C "$lane_path" rev-parse --git-path cabol-fe-writer.lock)"
  if test -e "$lane_lock"; then
    fail_case dispatch_four "writer lock remained for $lane"
  fi
done

copied_wo="$lane_base/cabol-pascard/lode/language-family/m4/WO-PASCARD-PASC03.md"
if test -e "$copied_wo"; then
  fail_case work_order_copy "controller work order was copied into FE worktree"
fi

guarded_scripts=(
  .grok/skills/glm-lane/scripts/glm-dispatch.sh
  lode/language-family/m3/scripts/setup-fe-worktrees.sh
  lode/language-family/m3/scripts/fe-worker-pane.sh
  lode/language-family/m3/scripts/tmux-controller-pascard.sh
  lode/language-family/m3/scripts/zcode-pascard-tui.sh
  lode/language-family/m3/scripts/zcode-adabasic-tui.sh
  lode/language-family/m3/scripts/zcode-karda-tui.sh
  lode/language-family/m3/scripts/zcode-cardalog-tui.sh
  lode/language-family/m3/scripts/tmux-controller-four-fe.sh
  lode/language-family/m4/scripts/dispatch-four-bounded.sh
  lode/language-family/m4/scripts/pascard-canary-1800.sh
  lode/language-family/adabasic/run-work-order.sh
)
for relative in "${guarded_scripts[@]}"; do
  if ! rg -q -F 'fe-task-guard.sh' "$repo_root/$relative"; then
    fail_case guard_wiring "missing central guard reference in $relative"
  fi
done

expect_reject retired_pascard_canary \
  "$repo_root/lode/language-family/m4/scripts/pascard-canary-1800.sh"
expect_reject retired_adabasic_work_order \
  "$repo_root/lode/language-family/adabasic/run-work-order.sh"
for label in retired_pascard_canary retired_adabasic_work_order; do
  if ! rg -q 'is retired' "$workdir/$label.out"; then
    fail_case "$label" "retired launcher did not give migration guidance"
  fi
done

# Keep the inventory derived from executable content, so a new live ZCode/GLM
# entry point cannot bypass the central guard by being absent from this list.
while IFS= read -r relative; do
  relative="${relative#./}"
  case "$relative" in
    .grok/skills/glm-lane/scripts/glm-canary-env.sh \
      | .grok/skills/glm-lane/scripts/glm-wait.sh)
      continue
      ;;
  esac
  if ! rg -q -F 'fe-task-guard.sh' "$repo_root/$relative"; then
    fail_case launcher_census "unguarded discovered launcher: $relative"
  fi
done < <(
  cd "$repo_root"
  rg --hidden -l --glob '*.sh' --glob '!.git/**' \
    --glob '!scripts/test/**' --glob '!lode/critical-review/**' \
    --glob '!lode/archive/**' \
    '(zcode\.cjs|ZCode\.app|glm-dispatch\.sh|zrun|--mode yolo)' . | sort
)
for relative in \
  lode/language-family/m4/scripts/dispatch-four-glm.sh \
  lode/language-family/m4/scripts/dispatch-four-glm-short.sh \
  lode/language-family/m4/scripts/dispatch-programme-glm.sh
do
  if ! rg -q -F 'dispatch-four-bounded.sh' "$repo_root/$relative"; then
    fail_case launcher_census "launcher does not source bounded owner: $relative"
  fi
  if rg -q 'cp[[:space:]]+.*\$wo' "$repo_root/$relative"; then
    fail_case work_order_copy "work-order copy remains in $relative"
  fi
done

dispatch_work_orders=(
  lode/language-family/m4/WO-PASCARD-PASC03.md
  lode/language-family/m4/WO-ADABASIC-ABAS.md
  lode/language-family/m4/WO-KARDA-KARD.md
  lode/language-family/m4/WO-CARDALOG-CLOG.md
  lode/language-family/m4/WO-PASCARD-SLICE.md
  lode/language-family/m4/WO-ADABASIC-SLICE.md
  lode/language-family/m4/WO-KARDA-SLICE.md
  lode/language-family/m4/WO-CARDALOG-SLICE.md
  lode/language-family/m4/WO-PROGRAMME-PASCARD.md
  lode/language-family/m4/WO-PROGRAMME-ADABASIC.md
  lode/language-family/m4/WO-PROGRAMME-KARDA.md
  lode/language-family/m4/WO-PROGRAMME-CARDALOG.md
)
for relative in "${dispatch_work_orders[@]}"; do
  if rg -q \
    'cabol-(pascard|adabasic|karda|cardalog)([^a-zA-Z0-9_-]|$)|family/(pascard|adabasic|karda|cardalog)-dev' \
    "$repo_root/$relative"; then
    fail_case work_order_identity "retired shared lane identity remains in $relative"
  fi
done

active_identity_docs=(
  lode/language-family/PROGRAMME-STATUS.md
  lode/language-family/GOAL-NEXT-BACKLOG.md
  lode/language-family/GOAL-TIER12-RESIDUAL-COMPLETE.md
)
dispatchable_work_orders=(
  lode/language-family/m8/WO-OX-ADABASIC-CPS-SPANS.md
  lode/language-family/m8/WO-OX-ADABASIC-NONGOAL-NEGATIVES.md
  lode/language-family/m8/WO-OX-CARDALOG-AUDIT-EVIDENCE.md
  lode/language-family/m8/WO-OX-CARDALOG-BOUNDED-SPECIALIZATION.md
  lode/language-family/m8/WO-OX-CARDALOG-COMPARISONS.md
  lode/language-family/m8/WO-OX-CARDALOG-CPS-SPANS.md
  lode/language-family/m8/WO-OX-CARDALOG-REAL-VALUE-WALK.md
  lode/language-family/m8/WO-OX-KARDA-CPS-SPANS.md
  lode/language-family/m8/WO-OX-KARDA-G07A-PROCESS.md
  lode/language-family/m8/WO-OX-KARDA-G07B-PUBLICATION.md
  lode/language-family/m8/WO-OX-KARDA-MIGRATION-REGRESSIONS.md
  lode/language-family/m8/WO-OX-PASCARD-AUDIT-PACK.md
  lode/language-family/m8/WO-OX-PASCARD-CPS-SPANS.md
  lode/language-family/m8/WO-OX-PASCARD-FC01-CEILINGS.md
  lode/language-family/m8/WO-OX-PASCARD-MENHIR-CONFLICT.md
  lode/language-family/m8/WO-OX-PASCARD-NONGOAL-NEGATIVES.md
  lode/language-family/m8/WO-OX-PASCARD-PROPERTY-FUZZ.md
  lode/language-family/m8/WO-OX-PASCARD-REAL-VALUE-WALK.md
)
for relative in "${active_identity_docs[@]}" "${dispatchable_work_orders[@]}"; do
  if rg -q \
    'cabol-(pascard|adabasic|karda|cardalog)([^a-zA-Z0-9_-]|$)|family/(pascard|adabasic|karda|cardalog)-dev' \
    "$repo_root/$relative"; then
    fail_case instruction_identity \
      "active instruction retains retired shared identity: $relative"
  fi
done
if rg -q -F 'GOAL-FULL-M3-FE.md' \
  "$repo_root/lode/language-family/m3/scripts/fe-worker-pane.sh"; then
  fail_case instruction_identity \
    "fe-worker-pane still links the retired shared-lane setup"
fi

historical_dispatch_files=(
  lode/language-family/adabasic/WORK-ORDER-M3.md
  lode/language-family/m3/GOAL-FULL-M3-FE.md
  lode/language-family/m4/WO-FULL-ADABASIC-W1.md
  lode/language-family/m4/WO-FULL-CARDALOG-W1.md
  lode/language-family/m4/WO-FULL-KARDA-W1.md
  lode/language-family/m4/WO-FULL-PASCARD-W1.md
  lode/language-family/m6/ASSURANCE-PREVIEW.md
  lode/language-family/m6/WO-CARDALOG-LC3D-PROPERTY-CLOSURE-LUNA.md
  lode/language-family/m6/WO-KARDA-K2C-LIVE-EVAL-COST-LUNA.md
  lode/language-family/m9/WO-SURFACE-RETIREMENT-ADABASIC.md
  lode/language-family/m9/WO-SURFACE-RETIREMENT-CARDALOG.md
  lode/language-family/m9/WO-SURFACE-RETIREMENT-KARDA.md
  lode/language-family/m9/WO-SURFACE-RETIREMENT-PASCARD.md
)
for relative in "${historical_dispatch_files[@]}"; do
  if ! rg -q -F \
    '**Dispatch status:** Historical record only; not dispatchable.' \
    "$repo_root/$relative"; then
    fail_case instruction_identity \
      "historical shared-lane instruction is not frozen: $relative"
  fi
done

# Cover the complete live documentation tree, not only the launchers and WOs
# known when this regression was written. Package snapshots are immutable
# archival payloads. The one AdaBasic match is a product-binary name, not a
# worktree identity. Every other retained shared identity must be explicitly
# frozen as history; a new operational instruction therefore fails closed.
while IFS= read -r relative; do
  relative="${relative#./}"
  case "$relative" in
    lode/language-family/adabasic/AUDIT-PREVIEW.md) continue ;;
  esac
  if ! rg -q -F \
    '**Dispatch status:** Historical record only; not dispatchable.' \
    "$repo_root/$relative"; then
    fail_case instruction_census \
      "unclassified shared-lane identity remains in $relative"
  fi
done < <(
  cd "$repo_root"
  rg --hidden -l --glob '*.md' --glob '!lode/archive/**' \
    --glob '!lode/critical-review/**' \
    --glob '!lode/language-family/packages/**' \
    'cabol-(pascard|adabasic|karda|cardalog)([^a-zA-Z0-9_-]|$)|family/(pascard|adabasic|karda|cardalog)-dev' \
    lode .grok | sort
)

# The standalone census owns the complete git-derived live Markdown inventory,
# root files, CommonMark shell fences, command-local identity, and one matching
# wait for every bounded start. Run the same production gate under Bash 3 and 5.
dispatch_census_out="$workdir/dispatch-census.out"
if ! python3 "$repo_root/scripts/test/family/check_glm_dispatch_docs.py" \
  --repo "$repo_root" >"$dispatch_census_out" 2>&1; then
  fail_case dispatch_instruction_census "$(cat "$dispatch_census_out")"
fi

while IFS= read -r relative; do
  if ! rg -q -F '**Dispatch status:** Historical record only; not dispatchable.' \
    "$repo_root/$relative"; then
    fail_case work_order_location_census \
      "live FE instruction permits a lane-local work order: $relative"
  fi
done < <(
  cd "$repo_root"
  rg --hidden -l --glob '*.md' --glob '!lode/archive/**' \
    --glob '!lode/critical-review/**' \
    --glob '!lode/language-family/packages/**' \
    'or (lane|worktree) `?\.glm-wo/' lode/language-family .grok | sort
)

for relative in \
  lode/language-family/m4/scripts/dispatch-four-glm.sh \
  lode/language-family/m4/scripts/dispatch-four-glm-short.sh \
  lode/language-family/m4/scripts/dispatch-programme-glm.sh
do
  if ! rg -q -F 'dispatch-four-bounded.sh' "$repo_root/$relative"; then
    fail_case work_order_identity \
      "launcher does not use the shared exact-identity owner: $relative"
  fi
done
for required in glm_bounded_start glm_bounded_wait --task --branch --base --controller-root; do
  if ! rg -q -F -- "$required" \
    "$repo_root/lode/language-family/m4/scripts/dispatch-four-bounded.sh"; then
    fail_case work_order_identity \
      "shared bounded launcher is missing $required"
  fi
done

if test "${#extra_mock_pids[@]}" -gt 0; then
  for pid in "${extra_mock_pids[@]}"; do
    if test -n "$pid" && kill -0 "$pid" 2>/dev/null; then
      fail_case process_residue "test process remains alive: pid=$pid"
    fi
  done
fi
if test "${#extra_writer_pids[@]}" -gt 0; then
  for pid in "${extra_writer_pids[@]}"; do
    if test -n "$pid" && kill -0 "$pid" 2>/dev/null; then
      fail_case process_residue "test process remains alive: pid=$pid"
    fi
  done
fi
if find "$workdir" -name 'cabol-fe-writer.lock*' -print -quit \
  | grep -q .; then
  fail_case lock_residue "writer lock or retired lock remains in scratch repositories"
fi
if test -n "$forced_env_bash_log" \
  && ! rg -q -F 'fe-task-guard.sh' "$forced_env_bash_log"; then
  fail_case bash3_guard_boundary \
    "Bash 3.2 gate did not execute the production guard through /bin/bash"
fi

if test "$failures" -ne 0; then
  printf 'FE worktree isolation: %d failure(s)\n' "$failures" >&2
  exit 1
fi

echo "FE worktree isolation: PASS"
