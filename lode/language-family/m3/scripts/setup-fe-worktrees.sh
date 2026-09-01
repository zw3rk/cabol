#!/usr/bin/env bash
# Create or verify one exact FE task worktree. Default shared lanes are retired.
set -euo pipefail

BASE="${CABOL_WORKTREE_BASE:-/Users/angerman/Projects/zw3rk}"
CTRL="${CABOL_CTRL_ROOT:-$BASE/cabol}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
GUARD="$SCRIPT_DIR/fe-task-guard.sh"

usage() {
  cat >&2 <<'EOF'
usage: setup-fe-worktrees.sh --lane LANE --task TASK --path PATH \
  --branch family/LANE-TASK --base 40_HEX_SHA
EOF
  exit 2
}

die() {
  printf 'FE worktree setup: %s\n' "$*" >&2
  exit 2
}

lane=""
task=""
path=""
branch=""
base=""
while test "$#" -gt 0; do
  test "$#" -ge 2 || usage
  case "$1" in
    --lane) lane="$2" ;;
    --task) task="$2" ;;
    --path) path="$2" ;;
    --branch) branch="$2" ;;
    --base) base="$2" ;;
    *) usage ;;
  esac
  shift 2
done

case "$lane" in
  pascard | adabasic | karda | cardalog) ;;
  *) die "invalid lane: $lane" ;;
esac
[[ "$task" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || die "invalid task: $task"
test "$task" != dev \
  || die "retired shared lane branch is not a task worktree: family/$lane-dev"
test -n "$path" || die "--path is required"
test "$branch" = "family/$lane-$task" \
  || die "branch must be family/$lane-$task"
[[ "$base" =~ ^[0-9a-f]{40}$ ]] \
  || die "base must be an exact lowercase 40-hex commit"
trimmed_path="${path%/}"
test "$trimmed_path" != "$BASE/cabol-$lane" \
  || die "default shared lane path is retired: $path"
test "${trimmed_path##*/}" = "cabol-$lane-$task" \
  || die "path basename must be cabol-$lane-$task"
test -x "$GUARD" || die "central guard is not executable: $GUARD"
test -d "$CTRL" || die "controller root does not exist: $CTRL"

resolved_base="$(git -C "$CTRL" rev-parse --verify "$base^{commit}" 2>/dev/null)" \
  || die "base commit is unavailable: $base"
test "$resolved_base" = "$base" || die "base did not resolve exactly: $base"

if test -e "$path"; then
  test -d "$path" || die "path exists and is not a directory: $path"
else
  if git -C "$CTRL" show-ref --verify --quiet "refs/heads/$branch"; then
    git -C "$CTRL" merge-base --is-ancestor "$base" "$branch" \
      || die "existing branch does not contain base: $branch"
    git -C "$CTRL" worktree add "$path" "$branch"
  else
    git -C "$CTRL" worktree add -b "$branch" "$path" "$base"
  fi
fi

"$GUARD" check --lane "$lane" --task "$task" --path "$path" \
  --branch "$branch" --base "$base" --controller-root "$CTRL"

upper_lane="$(printf '%s' "$lane" | tr '[:lower:]' '[:upper:]')"
cat <<EOF
Export for this task:
  export CABOL_CTRL_ROOT=$CTRL
  export CABOL_${upper_lane}_ROOT=$path
  export CABOL_${upper_lane}_TASK=$task
  export CABOL_${upper_lane}_BRANCH=$branch
  export CABOL_${upper_lane}_BASE=$base
EOF
