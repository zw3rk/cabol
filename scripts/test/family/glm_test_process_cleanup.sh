#!/usr/bin/env bash
# Shared cleanup for lifecycle tests. Source this file; do not execute it.

glm_test_cleanup_init() {
  GLM_TEST_CLEANUP_PIDS=()
  GLM_TEST_CLEANUP_PGIDS=()
  GLM_TEST_CLEANUP_STARTED=()
  GLM_TEST_CLEANUP_LEADER_STARTED=()
}

glm_test_cleanup_group_alive() {
  local pgid="$1"
  ps -ax -o pgid=,stat= | awk -v wanted="$pgid" '
    $1 == wanted && $2 !~ /^Z/ { found=1 }
    END { exit !found }
  '
}

glm_test_cleanup_register_pid() {
  local pid="$1" pgid self_pgid started leader_started i
  [[ "$pid" =~ ^[0-9]+$ ]] || {
    echo "refusing to register invalid test pid: $pid" >&2
    return 1
  }
  kill -0 "$pid" 2>/dev/null || return 0
  # The owned process can exit after kill -0 and before ps. Handle the
  # missing read explicitly under errexit/pipefail; never register an identity
  # we could not capture, or hide an unreadable identity for a live process.
  pgid="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ' || true)"
  [[ "$pgid" =~ ^[0-9]+$ ]] || {
    kill -0 "$pid" 2>/dev/null || return 0
    echo "cannot identify process group for owned test pid: $pid" >&2
    return 1
  }
  self_pgid="$(ps -o pgid= -p "$$" 2>/dev/null | tr -d ' ')"
  if test "$pgid" = "$self_pgid"; then
    echo "refusing to register the lifecycle test's own process group: $pgid" >&2
    return 1
  fi
  started="$(ps -o lstart= -p "$pid" 2>/dev/null | sed 's/^[[:space:]]*//')"
  test -n "$started" || {
    echo "cannot identify start time for owned test pid: $pid" >&2
    return 1
  }
  leader_started="$(ps -o lstart= -p "$pgid" 2>/dev/null \
    | sed 's/^[[:space:]]*//')"
  test -n "$leader_started" || {
    echo "refusing late registration without a live group leader: pid=$pid pgid=$pgid" >&2
    return 1
  }
  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
    if test "${GLM_TEST_CLEANUP_PGIDS[$i]}" = "$pgid" \
      && test "${GLM_TEST_CLEANUP_PIDS[$i]}" = "$pid" \
      && test "${GLM_TEST_CLEANUP_STARTED[$i]}" = "$started" \
      && test "${GLM_TEST_CLEANUP_LEADER_STARTED[$i]}" = "$leader_started"; then
      return 0
    fi
  done
  GLM_TEST_CLEANUP_PIDS+=("$pid")
  GLM_TEST_CLEANUP_PGIDS+=("$pgid")
  GLM_TEST_CLEANUP_STARTED+=("$started")
  GLM_TEST_CLEANUP_LEADER_STARTED+=("$leader_started")
}

glm_test_cleanup_register_pidfile() {
  local pidfile="$1" pid
  test -s "$pidfile" || return 0
  pid="$(cat "$pidfile" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || {
    echo "invalid owned-test pidfile: $pidfile" >&2
    return 1
  }
  glm_test_cleanup_register_pid "$pid"
}

glm_test_cleanup_group_is_owned() {
  local i="$1" pid pgid started leader_started current_started current_pgid
  pid="${GLM_TEST_CLEANUP_PIDS[$i]}"
  pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
  started="${GLM_TEST_CLEANUP_STARTED[$i]}"
  leader_started="${GLM_TEST_CLEANUP_LEADER_STARTED[$i]}"
  current_started="$(ps -o lstart= -p "$pgid" 2>/dev/null \
    | sed 's/^[[:space:]]*//')"
  if test "$current_started" = "$leader_started"; then
    current_pgid="$(ps -o pgid= -p "$pgid" 2>/dev/null | tr -d ' ')"
    test "$current_pgid" = "$pgid"
    return
  fi
  current_started="$(ps -o lstart= -p "$pid" 2>/dev/null \
    | sed 's/^[[:space:]]*//')"
  current_pgid="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')"
  test "$current_started" = "$started" && test "$current_pgid" = "$pgid"
}

glm_test_cleanup_assert_pidfile_dead() {
  local pidfile="$1" pid stat
  test -s "$pidfile" || return 0
  pid="$(cat "$pidfile" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || {
    echo "invalid owned-test pidfile: $pidfile" >&2
    return 1
  }
  stat="$(ps -o stat= -p "$pid" 2>/dev/null | tr -d ' ')"
  if test -n "$stat" && [[ "$stat" != Z* ]]; then
    echo "pidfile has live unregistered process; refusing unsafe kill: $pidfile pid=$pid" >&2
    return 1
  fi
}

glm_test_cleanup_drain() {
  local i pgid pid poll drain_failed=0

  # Each entry is a process group captured immediately after this test started
  # its leader. Signalling that group reaches descendants even if the leader
  # has exited or a child has been reparented.
  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
    pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
    if glm_test_cleanup_group_alive "$pgid"; then
      if glm_test_cleanup_group_is_owned "$i"; then
        kill -TERM -- "-$pgid" 2>/dev/null || true
      else
        echo "refusing to signal process group without matching generation identity: $pgid" >&2
      fi
    fi
  done
  for poll in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    drain_failed=0
    for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
      pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
      glm_test_cleanup_group_alive "$pgid" && drain_failed=1
    done
    test "$drain_failed" -eq 0 && break
    sleep 0.05
  done
  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
    pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
    if glm_test_cleanup_group_alive "$pgid"; then
      if glm_test_cleanup_group_is_owned "$i"; then
        kill -KILL -- "-$pgid" 2>/dev/null || true
      fi
    fi
  done
  for poll in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    drain_failed=0
    for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
      pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
      glm_test_cleanup_group_alive "$pgid" && drain_failed=1
    done
    test "$drain_failed" -eq 0 && break
    sleep 0.05
  done

  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PIDS[@]}; i++)); do
    pid="${GLM_TEST_CLEANUP_PIDS[$i]}"
    pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
    if ! glm_test_cleanup_group_alive "$pgid"; then
      wait "$pid" 2>/dev/null || true
    fi
  done
  drain_failed=0
  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
    pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
    if glm_test_cleanup_group_alive "$pgid"; then
      echo "owned lifecycle-test process group survived cleanup: $pgid" >&2
      drain_failed=1
    fi
  done
  return "$drain_failed"
}
