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

  printf 'FE worktree guard: ok lane=%s task=%s path=%s branch=%s base=%s\n' \
    "$lane" "$task" "$path_real" "$branch" "$base"
}

lock_pid() {
  local owner="$1/owner.env"
  test -f "$owner" || return 1
  awk -F= '$1 == "pid" { print $2; exit }' "$owner"
}

run_locked() {
  local path_real pid owner_status
  test "${#command_args[@]}" -gt 0 || die "run requires a command after --"
  preflight
  path_real="$(canonical_dir "$worktree")"
  writer_lock_path="$(absolute_git_path "$path_real" cabol-fe-writer.lock)" \
    || die "cannot resolve writer lock path"

  if test -e "$writer_lock_path"; then
    test -d "$writer_lock_path" \
      || die "writer lock path is not a directory: $writer_lock_path"
    pid="$(lock_pid "$writer_lock_path" || true)"
    if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
      die "live writer lock for $path_real (pid=$pid)"
    fi
    test "$recover_stale" -eq 1 \
      || die "stale writer lock for $path_real; retry with --recover-stale-lock"
    rm -f -- "$writer_lock_path/owner.env"
    rmdir -- "$writer_lock_path" \
      || die "stale writer lock contains unexpected files: $writer_lock_path"
  fi

  if ! mkdir -- "$writer_lock_path" 2>/dev/null; then
    die "writer lock raced for $path_real"
  fi
  writer_lock_token="$$-$(date +%s)"
  printf 'pid=%s\ntoken=%s\nlane=%s\ntask=%s\nbranch=%s\npath=%s\n' \
    "$$" "$writer_lock_token" "$lane" "$task" "$branch" "$path_real" \
    >"$writer_lock_path/owner.env"

  cleanup_writer_lock() {
    local current=""
    if test -n "${writer_lock_path:-}" \
      && test -f "$writer_lock_path/owner.env"; then
      current="$(awk -F= '$1 == "token" { print $2; exit }' \
        "$writer_lock_path/owner.env")"
    fi
    if test -n "${writer_lock_token:-}" \
      && test "$current" = "$writer_lock_token"; then
      rm -f -- "$writer_lock_path/owner.env"
      rmdir -- "$writer_lock_path" 2>/dev/null || true
    fi
  }
  trap cleanup_writer_lock EXIT
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM

  set +e
  "${command_args[@]}"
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
    preflight
    ;;
  run) run_locked ;;
  *) usage ;;
esac
