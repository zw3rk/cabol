#!/usr/bin/env bash
# Exact FE task-worktree preflight and one-writer lock.
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage:
  fe-task-guard.sh check --lane LANE --task TASK --path PATH \
    --branch BRANCH --base 40_HEX_SHA [--controller-root PATH]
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
  local pid="$1" started="$2" actual
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  test -n "$started" || return 1
  kill -0 "$pid" 2>/dev/null || return 1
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

write_owner_metadata() {
  local state="$1" path_real="$2"
  local temporary="$writer_lock_path/owner.env.tmp.$$"
  printf '%s\n' \
    'format=2' \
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
  local child="$writer_lock_path/child.env" pid started pgid isolated
  test -f "$child" || return 1
  pid="$(metadata_value "$child" child_pid || true)"
  started="$(metadata_value "$child" child_started || true)"
  pgid="$(metadata_value "$child" child_pgid || true)"
  isolated="$(metadata_value "$child" child_group_isolated || true)"
  process_identity_alive "$pid" "$started" && return 0
  test "$isolated" = 1 && process_group_alive "$pgid"
}

retire_writer_lock() {
  local lock="$1" tomb entry name
  for entry in "$lock"/* "$lock"/.[!.]* "$lock"/..?*; do
    test -e "$entry" || continue
    name="${entry##*/}"
    case "$name" in
      owner.env | child.env | launch) ;;
      *) return 1 ;;
    esac
  done
  tomb="$lock.retired.$$.$RANDOM"
  mv -- "$lock" "$tomb" || return 1
  rm -f -- "$tomb/launch" "$tomb/child.env" "$tomb/owner.env"
  rmdir -- "$tomb"
}

recover_existing_lock() {
  local path_real="$1" owner="$writer_lock_path/owner.env"
  local format state owner_pid owner_started token child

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

  test "$format" = 2 || die "unsupported writer lock format: $format"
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

  # During acquisition there may be an unrecorded child that has not reached
  # its launch gate. A dead owner is not enough evidence to delete this lock.
  test "$state" = running \
    || die "incomplete writer lock for $path_real; inspect it before recovery"
  child="$writer_lock_path/child.env"
  test -f "$child" \
    || die "missing child metadata for $path_real; inspect it before recovery"
  if lock_has_live_child; then
    die "live writer child or process group for $path_real"
  fi
  test "$recover_stale" -eq 1 \
    || die "stale writer lock for $path_real; retry with --recover-stale-lock"
  retire_writer_lock "$writer_lock_path" \
    || die "could not retire stale writer lock: $writer_lock_path"
}

run_locked() {
  local path_real owner_status child_metadata child_metadata_tmp
  local owner_pgid signal_status=0
  test "${#command_args[@]}" -gt 0 || die "run requires a command after --"
  preflight 0
  path_real="$(canonical_dir "$worktree")"
  writer_lock_path="$(absolute_git_path "$path_real" cabol-fe-writer.lock)" \
    || die "cannot resolve writer lock path"

  if test -e "$writer_lock_path"; then
    recover_existing_lock "$path_real"
  fi

  if ! mkdir -- "$writer_lock_path" 2>/dev/null; then
    die "writer lock raced for $path_real"
  fi
  writer_owner_started="$(process_started "$$")"
  test -n "$writer_owner_started" || die "cannot identify guard process $$"
  writer_lock_token="$$-$(date +%s)-$RANDOM"
  write_owner_metadata acquiring "$path_real"

  cleanup_writer_lock() {
    local current=""
    if test -n "${writer_lock_path:-}" \
      && test -f "$writer_lock_path/owner.env"; then
      current="$(metadata_value "$writer_lock_path/owner.env" token || true)"
    fi
    if test -n "${writer_lock_token:-}" \
      && test "$current" = "$writer_lock_token"; then
      if ! lock_has_live_child; then
        retire_writer_lock "$writer_lock_path" 2>/dev/null || true
      fi
    fi
  }
  trap cleanup_writer_lock EXIT

  forward_and_wait() {
    local signal="$1" status="$2" polls i
    signal_status="$status"
    if test -n "${writer_child_pid:-}"; then
      if test "$writer_child_group_isolated" -eq 1 \
        && process_group_alive "$writer_child_pgid"; then
        kill -s "$signal" -- "-$writer_child_pgid" 2>/dev/null || true
      elif process_identity_alive "$writer_child_pid" "$writer_child_started"; then
        kill -s "$signal" "$writer_child_pid" 2>/dev/null || true
      fi
      polls="${CABOL_FE_SIGNAL_KILL_POLLS:-100}"
      [[ "$polls" =~ ^[0-9]+$ ]] \
        || die "CABOL_FE_SIGNAL_KILL_POLLS must be a nonnegative integer"
      for ((i = 0; i < polls; i++)); do
        if test "$writer_child_group_isolated" -eq 1; then
          process_group_alive "$writer_child_pgid" || break
        else
          process_identity_alive "$writer_child_pid" "$writer_child_started" \
            || break
        fi
        sleep 0.05
      done
      if test "$writer_child_group_isolated" -eq 1 \
        && process_group_alive "$writer_child_pgid"; then
        kill -KILL -- "-$writer_child_pgid" 2>/dev/null || true
      elif process_identity_alive "$writer_child_pid" "$writer_child_started"; then
        kill -KILL "$writer_child_pid" 2>/dev/null || true
      fi
      set +e
      wait "$writer_child_pid" 2>/dev/null
      set -e
    fi
    exit "$signal_status"
  }
  trap 'forward_and_wait HUP 129' HUP
  trap 'forward_and_wait INT 130' INT
  trap 'forward_and_wait TERM 143' TERM

  child_metadata="$writer_lock_path/child.env"
  owner_pgid="$(ps -o pgid= -p "$$" | awk '{$1=$1; print; exit}')"
  set -m
  (
    child_pid="$BASHPID"
    child_started="$(process_started "$child_pid")"
    child_pgid="$(ps -o pgid= -p "$child_pid" | awk '{$1=$1; print; exit}')"
    child_group_isolated=0
    test -n "$child_pgid" && test "$child_pgid" != "$owner_pgid" \
      && child_group_isolated=1
    child_metadata_tmp="$writer_lock_path/child.env.tmp.$child_pid"
    printf '%s\n' \
      'format=2' \
      "child_pid=$child_pid" \
      "child_started=$child_started" \
      "child_pgid=$child_pgid" \
      "child_group_isolated=$child_group_isolated" \
      >"$child_metadata_tmp"
    mv -f -- "$child_metadata_tmp" "$child_metadata"
    while ! test -f "$writer_lock_path/launch"; do
      process_identity_alive "$$" "$writer_owner_started" || exit 125
      sleep 0.01
    done
    exec "${command_args[@]}"
  ) &
  writer_child_pid=$!
  set +m

  for _ in $(seq 1 200); do
    test -f "$child_metadata" && break
    kill -0 "$writer_child_pid" 2>/dev/null || break
    sleep 0.01
  done
  test -f "$child_metadata" || die "writer child failed during lock acquisition"
  writer_child_started="$(metadata_value "$child_metadata" child_started || true)"
  writer_child_pgid="$(metadata_value "$child_metadata" child_pgid || true)"
  writer_child_group_isolated="$(
    metadata_value "$child_metadata" child_group_isolated || true
  )"
  process_identity_alive "$writer_child_pid" "$writer_child_started" \
    || die "writer child identity changed during lock acquisition"
  [[ "$writer_child_pgid" =~ ^[0-9]+$ ]] \
    || die "writer child process group was not recorded"
  case "$writer_child_group_isolated" in 0 | 1) ;; *)
    die "writer child isolation state was not recorded"
  esac
  write_owner_metadata running "$path_real"
  : >"$writer_lock_path/launch"

  set +e
  wait "$writer_child_pid"
  owner_status=$?
  set -e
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
  run) run_locked ;;
  *) usage ;;
esac
