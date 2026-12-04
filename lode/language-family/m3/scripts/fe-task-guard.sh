#!/usr/bin/env bash
# Exact FE task-worktree preflight and one-writer lock.
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage:
  fe-task-guard.sh check --lane LANE --task TASK --path PATH \
    --branch BRANCH --base 40_HEX_SHA [--controller-root PATH]
  fe-task-guard.sh recover --recover-stale-lock --lane LANE --task TASK \
    --path PATH --branch BRANCH --base 40_HEX_SHA \
    [--controller-root PATH]
  fe-task-guard.sh run [--recover-stale-lock] --lane LANE --task TASK \
    --path PATH --branch BRANCH --base 40_HEX_SHA \
    [--controller-root PATH] -- COMMAND [ARG...]
EOF
  exit 2
}

die() {
  printf 'FE worktree guard: %s\n' "$*" >&2
  exit 2
}

canonical_dir() {
  test -d "$1" || die "directory does not exist: $1"
  (cd -- "$1" && pwd -P)
}

git_common_dir() {
  local root="$1" common
  common="$(git -C "$root" rev-parse --git-common-dir 2>/dev/null)" \
    || die "cannot resolve git common directory for $root"
  case "$common" in
    /*) canonical_dir "$common" ;;
    *) canonical_dir "$root/$common" ;;
  esac
}

absolute_git_path() {
  local worktree="$1" path
  path="$(git -C "$worktree" rev-parse --git-path "$2")" || return 1
  case "$path" in
    /*) printf '%s\n' "$path" ;;
    *) printf '%s/%s\n' "$worktree" "$path" ;;
  esac
}

lane=""
task=""
worktree=""
branch=""
base=""
controller_root=""
recover_stale=0
command_args=()
writer_lock_path=""
writer_lock_token=""
writer_owner_started=""
writer_child_pid=""
writer_child_started=""
writer_child_pgid=""
writer_child_group_isolated=0
writer_child_reaped=0
writer_child_detached=0
writer_child_pid_file=""
writer_launch_file=""
writer_command_status_file=""
writer_decision_file=""
writer_decision_ready_file=""
writer_decision_fd_open=0
writer_decision_sent=0

parse_args() {
  while test "$#" -gt 0; do
    case "$1" in
      --lane | --task | --path | --branch | --base | --controller-root)
        test "$#" -ge 2 || usage
        case "$1" in
          --lane) lane="$2" ;;
          --task) task="$2" ;;
          --path) worktree="$2" ;;
          --branch) branch="$2" ;;
          --base) base="$2" ;;
          --controller-root) controller_root="$2" ;;
        esac
        shift 2
        ;;
      --recover-stale-lock)
        recover_stale=1
        shift
        ;;
      --)
        shift
        command_args=("$@")
        return 0
        ;;
      *) usage ;;
    esac
  done
}

preflight() {
  local report="${1:-1}"
  local path_real controller_real top controller_top branch_actual
  local expected_branch expected_name resolved_base path_common controller_common

  case "$lane" in
    pascard | adabasic | karda | cardalog) ;;
    *) die "invalid lane: $lane" ;;
  esac
  [[ "$task" =~ ^[a-z0-9][a-z0-9._-]*$ ]] \
    || die "invalid task identifier: $task"
  test "$task" != dev \
    || die "retired shared lane branch is not a task worktree: family/$lane-dev"
  test -n "$worktree" || die "--path is required"
  test -n "$branch" || die "--branch is required"
  test -n "$base" || die "--base is required"
  test -n "$controller_root" || die "--controller-root is required"
  [[ "$base" =~ ^[0-9a-f]{40}$ ]] \
    || die "base must be an exact lowercase 40-hex commit: $base"

  expected_branch="family/$lane-$task"
  test "$branch" = "$expected_branch" \
    || die "branch must be $expected_branch, got $branch"

  path_real="$(canonical_dir "$worktree")"
  expected_name="cabol-$lane-$task"
  test "${path_real##*/}" = "$expected_name" \
    || die "worktree basename must be $expected_name, got ${path_real##*/}"

  controller_real="$(canonical_dir "$controller_root")"
  test "$path_real" != "$controller_real" \
    || die "frontend task path is the controller root"
  test -f "$path_real/.git" \
    || die "path is not a linked git worktree: $path_real"

  top="$(git -C "$path_real" rev-parse --show-toplevel 2>/dev/null)" \
    || die "path is not a git worktree: $path_real"
  test "$(canonical_dir "$top")" = "$path_real" \
    || die "path is not the exact worktree root: $path_real"
  controller_top="$(git -C "$controller_real" rev-parse --show-toplevel 2>/dev/null)" \
    || die "controller root is not a git worktree: $controller_real"
  test "$(canonical_dir "$controller_top")" = "$controller_real" \
    || die "controller root is not exact: $controller_real"
  path_common="$(git_common_dir "$path_real")"
  controller_common="$(git_common_dir "$controller_real")"
  test "$path_common" = "$controller_common" \
    || die "task worktree does not belong to controller repository"

  branch_actual="$(git -C "$path_real" symbolic-ref --quiet --short HEAD 2>/dev/null)" \
    || die "detached frontend worktree: $path_real"
  test "$branch_actual" = "$branch" \
    || die "wrong branch in $path_real: expected $branch, got $branch_actual"

  resolved_base="$(git -C "$path_real" rev-parse --verify "$base^{commit}" 2>/dev/null)" \
    || die "base commit is not available in worktree: $base"
  test "$resolved_base" = "$base" || die "base did not resolve exactly: $base"
  git -C "$path_real" merge-base --is-ancestor "$base" HEAD \
    || die "base $base is not an ancestor of $branch"

  if test -n "$(git -C "$path_real" status --porcelain --untracked-files=all)"; then
    die "worktree is dirty: $path_real"
  fi

  if test "$report" -eq 1; then
    printf 'FE worktree guard: ok lane=%s task=%s path=%s branch=%s base=%s\n' \
      "$lane" "$task" "$path_real" "$branch" "$base"
  fi
}

metadata_value() {
  local file="$1" key="$2"
  test -f "$file" || return 1
  awk -F= -v key="$key" '$1 == key {
    sub(/^[^=]*=/, "")
    print
    exit
  }' "$file"
}

process_started() {
  local pid="$1"
  ps -o lstart= -p "$pid" 2>/dev/null \
    | awk '{$1=$1; print; exit}'
}

process_identity_alive() {
  local pid="$1" started="$2" actual state
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  test -n "$started" || return 1
  kill -0 "$pid" 2>/dev/null || return 1
  state="$(ps -o stat= -p "$pid" 2>/dev/null | awk '{$1=$1; print; exit}')"
  test -n "$state" || return 1
  case "$state" in Z*) return 1 ;; esac
  actual="$(process_started "$pid")"
  test -n "$actual" && test "$actual" = "$started"
}

process_group_alive() {
  local pgid="$1"
  [[ "$pgid" =~ ^[0-9]+$ ]] || return 1
  ps -axo pgid=,stat= 2>/dev/null \
    | awk -v wanted="$pgid" '
        $1 == wanted && $2 !~ /^Z/ { found = 1 }
        END { exit(found ? 0 : 1) }
      '
}

process_group_has_other_member() {
  local pgid="$1" excluded_pid="$2"
  [[ "$pgid" =~ ^[0-9]+$ ]] || return 1
  [[ "$excluded_pid" =~ ^[0-9]+$ ]] || return 1
  ps -axo pid=,pgid=,stat= 2>/dev/null \
    | awk -v wanted="$pgid" -v excluded="$excluded_pid" '
        $2 == wanted && $1 != excluded && $3 !~ /^Z/ { found = 1 }
        END { exit(found ? 0 : 1) }
      '
}

lock_generation_is_current() {
  local expected="$1" current=""
  test -f "$writer_lock_path/owner.env" || return 1
  current="$(metadata_value "$writer_lock_path/owner.env" token || true)"
  test -n "$expected" && test "$current" = "$expected"
}

token_file_matches() {
  local file="$1" expected="$2" current=""
  test -f "$file" || return 1
  current="$(metadata_value "$file" token || true)"
  test -n "$expected" && test "$current" = "$expected"
}

new_lock_token() {
  local token
  token="$(LC_ALL=C od -An -N16 -tx1 /dev/urandom 2>/dev/null \
    | tr -d ' \n')"
  [[ "$token" =~ ^[0-9a-f]{32}$ ]] \
    || die "cannot create writer lock generation token"
  printf '%s\n' "$token"
}

write_owner_metadata() {
  local state="$1" path_real="$2"
  local temporary="$writer_lock_path/owner.env.tmp.$$"
  printf '%s\n' \
    'format=3' \
    "state=$state" \
    "owner_pid=$$" \
    "owner_started=$writer_owner_started" \
    "token=$writer_lock_token" \
    "lane=$lane" \
    "task=$task" \
    "branch=$branch" \
    "path=$path_real" \
    >"$temporary"
  mv -f -- "$temporary" "$writer_lock_path/owner.env"
}

lock_has_live_child() {
  local expected_token="${1:-}" child="$writer_lock_path/child.env"
  local format token pid started pgid isolated
  test -f "$child" || return 1
  format="$(metadata_value "$child" format || true)"
  token="$(metadata_value "$child" token || true)"
  case "$format" in
    2) test -z "$expected_token" || return 1 ;;
    3) test -n "$expected_token" && test "$token" = "$expected_token" \
         || return 1 ;;
    *) return 1 ;;
  esac
  pid="$(metadata_value "$child" child_pid || true)"
  started="$(metadata_value "$child" child_started || true)"
  pgid="$(metadata_value "$child" child_pgid || true)"
  isolated="$(metadata_value "$child" child_group_isolated || true)"
  process_identity_alive "$pid" "$started" && return 0
  # A format-3 writer keeps its direct supervisor alive as the process-group
  # generation anchor until every ordinary descendant has exited. If that
  # anchor is gone, a numeric PGID alone is not identity evidence and must
  # never authorize signalling an unrelated, reused process group.
  test "$format" = 2 && test "$isolated" = 1 && process_group_alive "$pgid"
}

claim_lock_generation() {
  local lock="$1" expected_token="${2:-}"
  local owner="$lock/owner.env" claim format current claimed
  test -f "$owner" || return 1
  format="$(metadata_value "$owner" format || true)"
  current="$(metadata_value "$owner" token || true)"
  if test -n "$expected_token"; then
    test "$current" = "$expected_token" || return 1
    claim="$lock/owner.env.retired.$expected_token.$$"
    mv -- "$owner" "$claim" || return 1
    claimed="$(metadata_value "$claim" token || true)"
    if test "$claimed" != "$expected_token"; then
      mv -- "$claim" "$owner" 2>/dev/null || true
      return 1
    fi
  else
    test -z "$format" && test -z "$current" || return 1
    claim="$lock/owner.env.retired.legacy.$$"
    mv -- "$owner" "$claim" || return 1
    format="$(metadata_value "$claim" format || true)"
    current="$(metadata_value "$claim" token || true)"
    if test -n "$format" || test -n "$current"; then
      mv -- "$claim" "$owner" 2>/dev/null || true
      return 1
    fi
  fi
}

restore_claimed_owner_env() {
  local lock="$1" entry
  for entry in "$lock"/owner.env.retired.*; do
    test -f "$entry" || continue
    mv -- "$entry" "$lock/owner.env" 2>/dev/null || true
    return 0
  done
}

retire_writer_lock() {
  local lock="$1" expected_token="${2:-}" tomb entry name
  for entry in "$lock"/* "$lock"/.[!.]* "$lock"/..?*; do
    test -e "$entry" || continue
    name="${entry##*/}"
    case "$name" in
      owner.env | child.env | child.pid.* | launch.* | command.status.* \
        | drain.* | decision.* | decision.ready.*) ;;
      *) return 1 ;;
    esac
  done
  claim_lock_generation "$lock" "$expected_token" || return 1
  tomb="$lock.retired.$$.$RANDOM"
  if ! mv -- "$lock" "$tomb"; then
    restore_claimed_owner_env "$lock"
    return 1
  fi
  for entry in "$tomb"/* "$tomb"/.[!.]* "$tomb"/..?*; do
    test -e "$entry" || continue
    rm -f -- "$entry"
  done
  rmdir -- "$tomb"
}

recover_existing_lock() {
  local path_real="$1" owner="$writer_lock_path/owner.env"
  local format state owner_pid owner_started token child child_format child_token
  local child_pid child_started child_pgid child_isolated

  test -d "$writer_lock_path" \
    || die "writer lock path is not a directory: $writer_lock_path"
  test -f "$owner" \
    || die "incomplete writer lock for $path_real; inspect it before recovery"
  format="$(metadata_value "$owner" format || true)"

  # The first guard format recorded only a PID. Permit explicit recovery of a
  # dead legacy owner, but never infer that a live PID is stale.
  if test -z "$format"; then
    owner_pid="$(metadata_value "$owner" pid || true)"
    [[ "$owner_pid" =~ ^[0-9]+$ ]] \
      || die "invalid legacy writer lock for $path_real"
    kill -0 "$owner_pid" 2>/dev/null \
      && die "live writer lock for $path_real (pid=$owner_pid)"
    test "$recover_stale" -eq 1 \
      || die "stale writer lock for $path_real; retry with --recover-stale-lock"
    retire_writer_lock "$writer_lock_path" \
      || die "could not retire stale writer lock: $writer_lock_path"
    return
  fi

  case "$format" in
    2 | 3) ;;
    *) die "unsupported writer lock format: $format" ;;
  esac
  state="$(metadata_value "$owner" state || true)"
  owner_pid="$(metadata_value "$owner" owner_pid || true)"
  owner_started="$(metadata_value "$owner" owner_started || true)"
  token="$(metadata_value "$owner" token || true)"
  [[ "$owner_pid" =~ ^[0-9]+$ ]] && test -n "$owner_started" \
    && test -n "$token" \
    || die "incomplete owner metadata for $path_real; inspect it before recovery"
  case "$state" in
    acquiring | running) ;;
    *) die "invalid writer lock state for $path_real: $state" ;;
  esac
  process_identity_alive "$owner_pid" "$owner_started" \
    && die "live writer lock for $path_real (pid=$owner_pid)"

  child="$writer_lock_path/child.env"
  test -f "$child" \
    || die "missing child metadata for $path_real; inspect it before recovery"
  if test "$format" = 3; then
    child_format="$(metadata_value "$child" format || true)"
    child_token="$(metadata_value "$child" token || true)"
    child_pid="$(metadata_value "$child" child_pid || true)"
    child_started="$(metadata_value "$child" child_started || true)"
    child_pgid="$(metadata_value "$child" child_pgid || true)"
    child_isolated="$(metadata_value "$child" child_group_isolated || true)"
    test "$child_format" = 3 && test "$child_token" = "$token" \
      && [[ "$child_pid" =~ ^[0-9]+$ ]] && test -n "$child_started" \
      && test "$child_pgid" = "$child_pid" && test "$child_isolated" = 1 \
      || die "invalid writer child generation for $path_real"
    lock_has_live_child "$token" \
      && die "live writer child or process group for $path_real"
    if process_group_alive "$child_pgid"; then
      die "unverifiable writer process group for $path_real; inspect it before recovery"
    fi
  else
    test "$state" = running \
      || die "incomplete writer lock for $path_real; inspect it before recovery"
    lock_has_live_child \
      && die "live writer child or process group for $path_real"
  fi
  test "$recover_stale" -eq 1 \
    || die "stale writer lock for $path_real; retry with --recover-stale-lock"
  retire_writer_lock "$writer_lock_path" "$token" \
    || die "could not retire stale writer lock: $writer_lock_path"
}

recover_lock() {
  local path_real
  test "$recover_stale" -eq 1 || usage
  test "${#command_args[@]}" -eq 0 || usage
  preflight 0
  path_real="$(canonical_dir "$worktree")"
  writer_lock_path="$(absolute_git_path "$path_real" cabol-fe-writer.lock)" \
    || die "cannot resolve writer lock path"
  test -e "$writer_lock_path" || return 0
  recover_existing_lock "$path_real"
}

run_locked() {
  local path_real owner_status child_metadata child_metadata_tmp owner_pgid
  local child_pid_tmp signal_polls i child_token child_format actual_pgid
  local writer_lock_acquired=0 writer_pending_signal="" writer_pending_status=0
  test "${#command_args[@]}" -gt 0 || die "run requires a command after --"
  signal_polls="${CABOL_FE_SIGNAL_KILL_POLLS:-100}"
  [[ "$signal_polls" =~ ^[0-9]+$ ]] \
    || die "CABOL_FE_SIGNAL_KILL_POLLS must be a nonnegative integer"
  preflight 0
  path_real="$(canonical_dir "$worktree")"
  writer_lock_path="$(absolute_git_path "$path_real" cabol-fe-writer.lock)" \
    || die "cannot resolve writer lock path"

  if test -e "$writer_lock_path"; then
    recover_existing_lock "$path_real"
  fi

  # A bounded owner can signal this guard at any point. Record signals while
  # the lock is being published, before a writer child exists, so Bash cannot
  # die in the small interval between mkdir and installing the full drain
  # handler. The pending signal is handled synchronously below.
  record_acquisition_signal() {
    if test -z "$writer_pending_signal"; then
      writer_pending_signal="$1"
      writer_pending_status="$2"
    fi
    return 0
  }

  cleanup_acquisition_lock() {
    test "$writer_lock_acquired" -eq 1 || return 0
    if test "$writer_decision_fd_open" -eq 1; then
      exec 9>&-
      writer_decision_fd_open=0
    fi
    rm -f -- "$writer_lock_path/owner.env.tmp.$$"
    if test -n "$writer_lock_token"; then
      rm -f -- "$writer_lock_path/decision.$writer_lock_token"
    fi
    rm -f -- "$writer_lock_path/owner.env"
    rmdir -- "$writer_lock_path" 2>/dev/null || true
  }

  trap cleanup_acquisition_lock EXIT
  trap 'record_acquisition_signal HUP 129' HUP
  trap 'record_acquisition_signal INT 130' INT
  trap 'record_acquisition_signal TERM 143' TERM
  if ! mkdir -- "$writer_lock_path" 2>/dev/null; then
    die "writer lock raced for $path_real"
  fi
  writer_lock_acquired=1
  writer_owner_started="$(process_started "$$")"
  test -n "$writer_owner_started" || die "cannot identify guard process $$"
  writer_lock_token="$(new_lock_token)"
  writer_child_pid_file="$writer_lock_path/child.pid.$writer_lock_token"
  writer_launch_file="$writer_lock_path/launch.$writer_lock_token"
  writer_command_status_file="$writer_lock_path/command.status.$writer_lock_token"
  writer_decision_file="$writer_lock_path/decision.$writer_lock_token"
  writer_decision_ready_file="$writer_lock_path/decision.ready.$writer_lock_token"
  write_owner_metadata acquiring "$path_real"
  mkfifo -- "$writer_decision_file" \
    || die "cannot create writer supervisor decision channel"
  # A read/write parent descriptor lets the child open its read side without
  # an acquisition race. The child closes the inherited copy before waiting,
  # so an abruptly dead owner still produces EOF.
  exec 9<>"$writer_decision_file"
  writer_decision_fd_open=1

  direct_child_running() {
    local state
    test -n "${writer_child_pid:-}" || return 1
    test "$writer_child_reaped" -eq 0 || return 1
    kill -0 "$writer_child_pid" 2>/dev/null || return 1
    state="$(ps -o stat= -p "$writer_child_pid" 2>/dev/null \
      | awk '{$1=$1; print; exit}')"
    test -n "$state" || return 1
    case "$state" in Z*) return 1 ;; esac
    return 0
  }

  write_generation_gate() {
    local file="$1" temporary="$1.tmp.$$"
    lock_generation_is_current "$writer_lock_token" || return 1
    printf 'token=%s\n' "$writer_lock_token" >"$temporary"
    lock_generation_is_current "$writer_lock_token" || {
      rm -f -- "$temporary"
      return 1
    }
    mv -f -- "$temporary" "$file"
  }

  release_supervisor_if_drained() {
    token_file_matches "$writer_command_status_file" "$writer_lock_token" \
      || return 0
    token_file_matches "$writer_decision_ready_file" "$writer_lock_token" \
      || return 0
    test "$writer_decision_sent" -eq 0 || return 0
    test "$writer_decision_fd_open" -eq 1 || return 0
    test "$writer_child_group_isolated" = 1 || return 0
    process_identity_alive "$writer_child_pid" "$writer_child_started" \
      || return 0
    if ! process_group_has_other_member "$writer_child_pgid" "$writer_child_pid"; then
      if printf 'drain\n' >&9; then
        writer_decision_sent=1
      fi
    fi
  }

  # Stop the unreaped direct child before signalling its process group. A
  # stopped, identity-checked group leader pins the numeric PGID generation,
  # so the negative-PGID signal cannot race with reuse by an unrelated group.
  signal_known_child() {
    local signal="$1" anchored=0
    direct_child_running || return 0
    if test "$writer_child_group_isolated" = 1 \
      && test "$writer_child_pgid" = "$writer_child_pid" \
      && process_identity_alive "$writer_child_pid" "$writer_child_started"; then
      kill -STOP "$writer_child_pid" 2>/dev/null || true
      actual_pgid="$(ps -o pgid= -p "$writer_child_pid" 2>/dev/null \
        | awk '{$1=$1; print; exit}')"
      if process_identity_alive "$writer_child_pid" "$writer_child_started" \
        && test "$actual_pgid" = "$writer_child_pid"; then
        anchored=1
        kill -s "$signal" -- "-$writer_child_pgid" 2>/dev/null || true
      fi
      if test "$signal" != KILL \
        && process_identity_alive "$writer_child_pid" "$writer_child_started"; then
        kill -CONT "$writer_child_pid" 2>/dev/null || true
      fi
    fi
    if test "$anchored" -eq 0 && direct_child_running; then
      # Before child.env exists, `$!` is still a safe generation identity: an
      # unreaped direct child's PID cannot be reused. No writer command has
      # crossed the launch gate in this state.
      kill -s "$signal" "$writer_child_pid" 2>/dev/null || true
    fi
  }

  reap_known_child() {
    if test -n "${writer_child_pid:-}" && test "$writer_child_reaped" -eq 0; then
      set +e
      wait "$writer_child_pid" 2>/dev/null
      writer_child_status=$?
      set -e
      writer_child_reaped=1
    fi
  }

  # Keep the unreaped supervisor PID as the process-group generation anchor
  # until every ordinary descendant has observed the already-sent KILL. A
  # descendant can remain runnable for a short scheduler interval after the
  # supervisor exits; reaping the anchor first would let the guard return
  # while that old writer group is still visible.
  wait_for_known_group_drain() {
    local drain_polls="$signal_polls"
    test "$writer_child_group_isolated" = 1 || return 0
    test "$writer_child_pgid" = "$writer_child_pid" || return 0
    if test "$drain_polls" -lt 40; then
      drain_polls=40
    fi
    for ((i = 0; i < drain_polls; i++)); do
      process_group_has_other_member \
        "$writer_child_pgid" "$writer_child_pid" || return 0
      sleep 0.05
    done
    return 1
  }

  terminate_and_reap_known() {
    local signal="$1" drain_ec=0
    test -n "${writer_child_pid:-}" || return 0
    test "$writer_child_reaped" -eq 0 || return 0
    signal_known_child "$signal"
    for ((i = 0; i < signal_polls; i++)); do
      release_supervisor_if_drained
      direct_child_running || break
      sleep 0.05
    done
    if direct_child_running; then
      signal_known_child KILL
    fi
    wait_for_known_group_drain || drain_ec=$?
    reap_known_child
    return "$drain_ec"
  }

  cleanup_writer_lock() {
    # Normal completion enters EXIT without the signal handler's mask. A
    # timeout here must not recursively exit from this sole lock retirement.
    # Keep the existing token/child checks and finish within the owner's KILL
    # grace, just as signal-driven cleanup does.
    trap '' HUP INT TERM
    local current=""
    if test -n "${writer_lock_path:-}" \
      && test -f "$writer_lock_path/owner.env"; then
      current="$(metadata_value "$writer_lock_path/owner.env" token || true)"
    fi
    if test -n "${writer_lock_token:-}" \
      && test "$current" = "$writer_lock_token"; then
      if test -n "${writer_child_pid:-}" \
        && test "$writer_child_reaped" -eq 0 \
        && test "$writer_child_detached" -eq 0; then
        terminate_and_reap_known TERM
      fi
      if test "$writer_child_detached" -eq 0 \
        && ! lock_has_live_child "$writer_lock_token"; then
        retire_writer_lock "$writer_lock_path" "$writer_lock_token" \
          2>/dev/null || true
      fi
    fi
    if test "$writer_decision_fd_open" -eq 1; then
      exec 9>&-
      writer_decision_fd_open=0
    fi
  }
  trap cleanup_writer_lock EXIT

  forward_and_wait() {
    local signal="$1" status="$2"
    # timeout and the manager can both send TERM to the same bounded group.
    # Ignore repeats while the first handler drains the generation-anchored
    # writer; a recursive trap can otherwise race two lock retirements.
    trap '' HUP INT TERM
    terminate_and_reap_known "$signal"
    exit "$status"
  }
  trap 'forward_and_wait HUP 129' HUP
  trap 'forward_and_wait INT 130' INT
  trap 'forward_and_wait TERM 143' TERM
  if test -n "$writer_pending_signal"; then
    forward_and_wait "$writer_pending_signal" "$writer_pending_status"
  fi

  child_metadata="$writer_lock_path/child.env"
  owner_pgid="$(ps -o pgid= -p "$$" | awk '{$1=$1; print; exit}')"
  set -m
  (
    local_child_pid=""
    local_child_started=""
    local_child_pgid=""
    local_child_group_isolated=0
    local_command_pid=""
    local_command_status=125
    local_decision=""

    local_group_has_other_member() {
      local result
      # With monitor mode enabled for this probe, ps/awk run in a separate
      # process group and therefore do not count themselves as writer
      # descendants. The supervisor remains the original group leader.
      set +e
      ps -axo pid=,pgid=,stat= 2>/dev/null \
        | awk -v wanted="$local_child_pgid" -v excluded="$local_child_pid" '
            $2 == wanted && $1 != excluded && $3 !~ /^Z/ { found = 1 }
            END { exit(found ? 0 : 1) }
          '
      result=$?
      set -e
      return "$result"
    }

    while ! token_file_matches "$writer_child_pid_file" "$writer_lock_token"; do
      lock_generation_is_current "$writer_lock_token" || exit 125
      process_identity_alive "$$" "$writer_owner_started" || exit 125
      sleep 0.01
    done
    local_child_pid="$(metadata_value "$writer_child_pid_file" child_pid || true)"
    [[ "$local_child_pid" =~ ^[0-9]+$ ]] || exit 125
    local_child_started="$(process_started "$local_child_pid")"
    test -n "$local_child_started" || exit 125
    local_child_pgid="$(ps -o pgid= -p "$local_child_pid" 2>/dev/null \
      | awk '{$1=$1; print; exit}')"
    test "$local_child_pgid" = "$local_child_pid" \
      && test "$local_child_pgid" != "$owner_pgid" \
      && local_child_group_isolated=1
    test "$local_child_group_isolated" -eq 1 || exit 125

    child_metadata_tmp="$writer_lock_path/child.env.tmp.$local_child_pid"
    printf '%s\n' \
      'format=3' \
      "token=$writer_lock_token" \
      "child_pid=$local_child_pid" \
      "child_started=$local_child_started" \
      "child_pgid=$local_child_pgid" \
      "child_group_isolated=$local_child_group_isolated" \
      >"$child_metadata_tmp"
    lock_generation_is_current "$writer_lock_token" || exit 125
    mv -f -- "$child_metadata_tmp" "$child_metadata"

    while ! token_file_matches "$writer_launch_file" "$writer_lock_token"; do
      lock_generation_is_current "$writer_lock_token" || exit 125
      process_identity_alive "$$" "$writer_owner_started" || exit 125
      sleep 0.01
    done

    # Keep this shell as the process-group generation anchor. Commands run in
    # the same group with default signal dispositions; the supervisor catches
    # cooperative signals, records the command status, and remains until the
    # owner proves no ordinary descendant remains.
    trap ':' HUP INT TERM
    set +m
    /bin/sh -c 'trap - HUP INT TERM 2>/dev/null || trap 1 2 15; exec "$@"' \
      cabol-fe-writer "${command_args[@]}" 9>&- &
    local_command_pid=$!
    while :; do
      set +e
      wait "$local_command_pid" 2>/dev/null
      local_command_status=$?
      set -e
      kill -0 "$local_command_pid" 2>/dev/null || break
    done

    local_status_tmp="$writer_command_status_file.tmp.$local_child_pid"
    printf '%s\n' \
      'format=3' \
      "token=$writer_lock_token" \
      "status=$local_command_status" \
      >"$local_status_tmp"
    lock_generation_is_current "$writer_lock_token" || exit 125
    mv -f -- "$local_status_tmp" "$writer_command_status_file"

    # Open and announce the decision wait using shell builtins only. Once the
    # ready token is visible, the process group contains the supervisor plus
    # only real surviving writer descendants; no supervisor ps/awk/sleep
    # helper can be mistaken for one of them.
    # Keep the inherited read/write descriptor only long enough to make this
    # read-side open nonblocking if the owner died before the command ended.
    # Writer commands never inherit it. Closing it after opening fd 8 makes a
    # dead owner observable as EOF.
    exec 8<"$writer_decision_file"
    exec 9>&-
    printf 'token=%s\n' "$writer_lock_token" >"$writer_decision_ready_file"
    # Do not rely on FIFO EOF alone. A leaked write descriptor must not keep
    # this generation anchor alive forever after an untrappable owner death.
    # Monitor mode puts the identity probe in a different process group, so
    # the live owner cannot mistake it for a surviving writer descendant.
    set -m
    while :; do
      if IFS= read -r -t 1 local_decision <&8; then
        break
      fi
      if ! process_identity_alive "$$" "$writer_owner_started"; then
        local_decision=owner-gone
        break
      fi
      sleep 0.01
    done
    exec 8<&-
    case "$local_decision" in
      drain) exit "$local_command_status" ;;
      detach | owner-gone)
        # A deliberate detach or an untrappable owner death leaves this
        # generation anchor alive until every ordinary descendant drains.
        while local_group_has_other_member; do sleep 0.05; done
        exit "$local_command_status"
        ;;
      *) exit 125 ;;
    esac
  ) &
  writer_child_pid=$!

  # The parent, not the child, publishes `$!`. This works on Bash 3.2 and
  # closes the interval in which a child existed but child.env did not.
  child_pid_tmp="$writer_child_pid_file.tmp.$$"
  printf '%s\n' \
    'format=3' \
    "token=$writer_lock_token" \
    "child_pid=$writer_child_pid" \
    >"$child_pid_tmp"
  lock_generation_is_current "$writer_lock_token" \
    && mv -f -- "$child_pid_tmp" "$writer_child_pid_file"
  set +m

  for ((i = 0; i < 200; i++)); do
    token_file_matches "$child_metadata" "$writer_lock_token" && break
    direct_child_running || break
    sleep 0.01
  done
  if ! token_file_matches "$child_metadata" "$writer_lock_token"; then
    terminate_and_reap_known TERM
    die "writer child failed during lock acquisition"
  fi
  child_format="$(metadata_value "$child_metadata" format || true)"
  child_token="$(metadata_value "$child_metadata" token || true)"
  writer_child_started="$(metadata_value "$child_metadata" child_started || true)"
  writer_child_pgid="$(metadata_value "$child_metadata" child_pgid || true)"
  writer_child_group_isolated="$(
    metadata_value "$child_metadata" child_group_isolated || true
  )"
  test "$child_format" = 3 && test "$child_token" = "$writer_lock_token" \
    || die "writer child generation was not recorded"
  process_identity_alive "$writer_child_pid" "$writer_child_started" \
    || die "writer child identity changed during lock acquisition"
  test "$writer_child_pgid" = "$writer_child_pid" \
    || die "writer child process group is not generation anchored"
  test "$writer_child_group_isolated" = 1 \
    || die "writer child process group was not isolated"
  write_owner_metadata running "$path_real"
  write_generation_gate "$writer_launch_file" \
    || die "writer child launch generation changed"

  while process_identity_alive "$writer_child_pid" "$writer_child_started"; do
    if token_file_matches "$writer_command_status_file" "$writer_lock_token"; then
      owner_status="$(metadata_value "$writer_command_status_file" status || true)"
      [[ "$owner_status" =~ ^[0-9]+$ ]] && test "$owner_status" -le 255 \
        || die "writer command status was not recorded"
      if test "$writer_decision_sent" -eq 0; then
        for ((i = 0; i < 200; i++)); do
          token_file_matches "$writer_decision_ready_file" "$writer_lock_token" \
            && break
          direct_child_running || break
          sleep 0.01
        done
        token_file_matches "$writer_decision_ready_file" "$writer_lock_token" \
          || die "writer supervisor did not enter its decision wait"
        if process_group_has_other_member \
          "$writer_child_pgid" "$writer_child_pid"; then
          # Normal return must drain ordinary descendants and the lock.
          # Do not detach: terminate the isolated group, reap, then let
          # EXIT retire this generation.
          terminate_and_reap_known TERM
          return "$owner_status"
        fi
        printf 'drain\n' >&9 || die "cannot drain writer supervisor"
        writer_decision_sent=1
      fi
    fi
    sleep 0.01
  done
  reap_known_child
  owner_status="$writer_child_status"
  return "$owner_status"
}

test "$#" -gt 0 || usage
action="$1"
shift
parse_args "$@"

case "$action" in
  check)
    test "$recover_stale" -eq 0 || usage
    test "${#command_args[@]}" -eq 0 || usage
    preflight 1
    ;;
  recover) recover_lock ;;
  run) run_locked ;;
  *) usage ;;
esac
