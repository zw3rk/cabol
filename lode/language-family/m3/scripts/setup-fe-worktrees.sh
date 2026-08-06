#!/usr/bin/env bash
# Create per-FE git worktrees so parallel GLM panes do not share one cwd.
# See: ../GOAL-FULL-M3-FE.md
set -euo pipefail

BASE="${CABOL_WORKTREE_BASE:-/Users/angerman/Projects/zw3rk}"
CTRL="${CABOL_CTRL_ROOT:-$BASE/cabol}"

cd "$CTRL"

ensure_branch() {
  local b="$1"
  if git rev-parse --verify "$b" >/dev/null 2>&1; then
    echo "branch exists: $b"
  else
    git branch "$b"
    echo "created branch: $b @ $(git rev-parse --short HEAD)"
  fi
}

ensure_worktree() {
  local path="$1" branch="$2"
  if [[ -d "$path" ]]; then
    echo "worktree exists: $path"
    return 0
  fi
  git worktree add "$path" "$branch"
  echo "added worktree: $path ($branch)"
}

ensure_branch family/adabasic-dev
ensure_branch family/karda-dev
ensure_branch family/cardalog-dev
# pascard branch often already present
if ! git rev-parse --verify family/pascard-dev >/dev/null 2>&1; then
  git branch family/pascard-dev
fi

ensure_worktree "$BASE/cabol-adabasic" family/adabasic-dev
ensure_worktree "$BASE/cabol-karda" family/karda-dev
ensure_worktree "$BASE/cabol-cardalog" family/cardalog-dev
ensure_worktree "$BASE/cabol-pascard" family/pascard-dev

cat <<EOF

Export for this shell / tmux:
  export CABOL_CTRL_ROOT=$CTRL
  export CABOL_ADABASIC_ROOT=$BASE/cabol-adabasic
  export CABOL_PASCARD_ROOT=$BASE/cabol-pascard
  export CABOL_KARDA_ROOT=$BASE/cabol-karda
  export CABOL_CARDALOG_ROOT=$BASE/cabol-cardalog

Then restart FE panes with fe-worker-pane.sh (see GOAL-FULL-M3-FE.md).
EOF
