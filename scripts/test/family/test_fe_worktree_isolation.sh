#!/usr/bin/env bash
# OX-C03: controller launchers accept only exact, clean task worktrees and
# serialize writers without copying controller work orders into FE trees.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
setup="$repo_root/lode/language-family/m3/scripts/setup-fe-worktrees.sh"
mock_writer="$repo_root/scripts/test/family/fixtures/mock_fe_writer.cjs"
mock_electron="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
mock_zcode="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/cabol-fe-isolation.XXXXXX")"
failures=0
first_writer=""
first_mock_pid=""
extra_writer_pids=()
extra_mock_pids=()

cleanup() {
  if test -n "$first_mock_pid" && kill -0 "$first_mock_pid" 2>/dev/null; then
    kill "$first_mock_pid" 2>/dev/null || true
  fi
  if test -n "$first_writer"; then
    kill "$first_writer" 2>/dev/null || true
    wait "$first_writer" 2>/dev/null || true
  fi
  local pid
  for pid in "${extra_mock_pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  for pid in "${extra_writer_pids[@]}"; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  rm -rf -- "$workdir"
}
trap cleanup EXIT

fail_case() {
  local label="$1" detail="$2"
  printf 'FAIL %s: %s\n' "$label" "$detail" >&2
  failures=$((failures + 1))
}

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
for _ in 1 2 3 4 5 6 7 8 9 10; do
  test -f "$live_marker" && break
  sleep 0.1
done
if ! test -f "$live_marker"; then
  fail_case duplicate_live_writer "first writer did not start"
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
for _ in 1 2 3 4 5 6 7 8 9 10; do
  test -f "$term_marker" && break
  sleep 0.1
done
if ! test -f "$term_marker"; then
  fail_case term_forward "mock writer did not start"
else
  term_child="$(cat "$term_marker")"
  extra_mock_pids+=("$term_child")
  kill -TERM "$term_guard" 2>/dev/null || true
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    kill -0 "$term_child" 2>/dev/null || break
    sleep 0.05
  done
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
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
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
for _ in 1 2 3 4 5 6 7 8 9 10; do
  test -f "$kill_marker" && break
  sleep 0.1
done
if ! test -f "$kill_marker"; then
  fail_case killed_guard_live_child "mock writer did not start"
else
  kill_child="$(cat "$kill_marker")"
  extra_mock_pids+=("$kill_child")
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
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    kill -0 "$kill_child" 2>/dev/null || break
    sleep 0.05
  done
  if kill -0 "$kill_child" 2>/dev/null; then
    fail_case killed_guard_live_child "orphan mock writer did not exit"
    kill -KILL "$kill_child" 2>/dev/null || true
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
  pidfile="$dispatch_log/$lane.pid"
  if ! test -f "$pidfile"; then
    fail_case dispatch_four "missing dispatcher PID for $lane"
    continue
  fi
  dispatch_pid="$(cat "$pidfile")"
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    kill -0 "$dispatch_pid" 2>/dev/null || break
    sleep 0.1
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
  lode/language-family/m4/scripts/dispatch-four-glm.sh
  lode/language-family/m4/scripts/dispatch-four-glm-short.sh
  lode/language-family/m4/scripts/dispatch-programme-glm.sh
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

for relative in \
  lode/language-family/m4/scripts/dispatch-four-glm.sh \
  lode/language-family/m4/scripts/dispatch-four-glm-short.sh \
  lode/language-family/m4/scripts/dispatch-programme-glm.sh
do
  if ! rg -q 'CABOL_FE_ROOT="\$cwd".*CABOL_FE_TASK="\$task"' \
    "$repo_root/$relative"; then
    fail_case work_order_identity \
      "launcher does not pass validated task identity to worker: $relative"
  fi
done

for pid in "${extra_mock_pids[@]}" "${extra_writer_pids[@]}"; do
  if test -n "$pid" && kill -0 "$pid" 2>/dev/null; then
    fail_case process_residue "test process remains alive: pid=$pid"
  fi
done
if find "$workdir" -name 'cabol-fe-writer.lock*' -print -quit \
  | grep -q .; then
  fail_case lock_residue "writer lock or retired lock remains in scratch repositories"
fi

if test "$failures" -ne 0; then
  printf 'FE worktree isolation: %d failure(s)\n' "$failures" >&2
  exit 1
fi

echo "FE worktree isolation: PASS"
