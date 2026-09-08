#!/usr/bin/env bash
# Shared cleanup for lifecycle tests. Source this file; do not execute it.

glm_test_cleanup_init() {
  GLM_TEST_CLEANUP_PIDS=()
  GLM_TEST_CLEANUP_PGIDS=()
  GLM_TEST_CLEANUP_STARTED=()
  GLM_TEST_CLEANUP_LEADER_STARTED=()
}

glm_test_cleanup_group_alive() {
  local pgid="$1" snapshot
  # 0 means live, 1 means observed absent, 2 means observation failed.
  # Capture ps separately: an empty awk result cannot prove ps succeeded.
  if ! snapshot="$(ps -ax -o pgid=,stat=)"; then
    echo "cannot observe lifecycle-test process table for group: $pgid" >&2
    return 2
  fi
  printf '%s\n' "$snapshot" | awk -v wanted="$pgid" '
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
  local pidfile="$1" pid snapshot state
  test -s "$pidfile" || return 0
  pid="$(cat "$pidfile" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || {
    echo "invalid owned-test pidfile: $pidfile" >&2
    return 1
  }
  # A selected-pid ps exit of 1 can mean either absence or failure. Only a
  # successful full table establishes absence, including in if/|| callers.
  if ! snapshot="$(ps -ax -o pid=,stat=)"; then
    echo "cannot observe lifecycle-test process table for pidfile: $pidfile" >&2
    return 1
  fi
  if printf '%s\n' "$snapshot" | awk -v wanted="$pid" '
    $1 == wanted && $2 !~ /^Z/ { found=1 }
    END { exit !found }
  '; then
    echo "pidfile has live unregistered process; refusing unsafe kill: $pidfile pid=$pid" >&2
    return 1
  else
    state=$?
    if test "$state" -ne 1; then
      echo "cannot inspect lifecycle-test process table for pidfile: $pidfile" >&2
      return 1
    fi
  fi
  return 0
}

glm_test_cleanup_drain() {
  local i pgid pid poll state drain_failed=0 observation_failed=0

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
    else
      state=$?
      test "$state" -eq 1 || observation_failed=1
    fi
  done
  for poll in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    drain_failed=0
    for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
      pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
      if glm_test_cleanup_group_alive "$pgid"; then
        drain_failed=1
      else
        state=$?
        if test "$state" -ne 1; then
          observation_failed=1
          drain_failed=1
        fi
      fi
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
    else
      state=$?
      test "$state" -eq 1 || observation_failed=1
    fi
  done
  for poll in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    drain_failed=0
    for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
      pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
      if glm_test_cleanup_group_alive "$pgid"; then
        drain_failed=1
      else
        state=$?
        if test "$state" -ne 1; then
          observation_failed=1
          drain_failed=1
        fi
      fi
    done
    test "$drain_failed" -eq 0 && break
    sleep 0.05
  done

  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PIDS[@]}; i++)); do
    pid="${GLM_TEST_CLEANUP_PIDS[$i]}"
    pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
    if glm_test_cleanup_group_alive "$pgid"; then
      :
    else
      state=$?
      if test "$state" -eq 1; then
        wait "$pid" 2>/dev/null || true
      else
        observation_failed=1
      fi
    fi
  done
  drain_failed=$observation_failed
  for ((i = 0; i < ${#GLM_TEST_CLEANUP_PGIDS[@]}; i++)); do
    pgid="${GLM_TEST_CLEANUP_PGIDS[$i]}"
    if glm_test_cleanup_group_alive "$pgid"; then
      echo "owned lifecycle-test process group survived cleanup: $pgid" >&2
      drain_failed=1
    else
      state=$?
      test "$state" -eq 1 || drain_failed=1
    fi
  done
  return "$drain_failed"
}
