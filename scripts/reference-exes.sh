#!/bin/sh
# Build pinned reference compilers into the stable reference cache.
#
# Usage: make reference-exes  (or bash scripts/reference-exes.sh)
#   CABOL_REF_DIR overrides the cache root
#     (default ${XDG_CACHE_HOME:-$HOME/.cache}/cabol-ref).
#
# Single source of truth for the pin list: the info_of_pin table in
# test/ref_exe.ml, one line per pin of the exact form
#   | Pin -> ("pin-name", "ENV_VAR", "commit")
# This script parses exactly those lines and refuses to run when the
# parse yields nothing (so a reformatted table fails loudly here,
# not silently).
#
# For each pin this script creates a detached worktree at
# $CACHE/<commit> (idempotent: an existing built exe is reused) and
# builds src/cabol.exe there bounded (-j 1, DUNE_CACHE=disabled,
# timeout 3600 per exe). Run it from the repo under direnv so the
# OCaml toolchain is on PATH.
set -u

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "reference-exes: not inside a git checkout" >&2
  exit 2
}
REF_ROOT=${CABOL_REF_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/cabol-ref}
TABLE="$ROOT/test/ref_exe.ml"

PINS=$(grep -E '^[[:space:]]*\|[[:space:]]*[A-Za-z0-9_'"'"']+[[:space:]]*->[[:space:]]*\("[a-z0-9-]+", "[A-Za-z0-9_]+", "[0-9a-f]+"\)' "$TABLE" \
  | sed -E 's/^[^"]*"([a-z0-9-]+)", "([A-Za-z0-9_]+)", "([0-9a-f]+)".*/\3 \2 \1/')

if [ -z "$PINS" ]; then
  echo "reference-exes: no pins parsed from $TABLE (table format changed?)" >&2
  exit 2
fi

mkdir -p "$REF_ROOT" || exit 2

# NOTE: heredoc (not a pipe) so a build failure exits this script, not a subshell.
while read -r commit env name; do
  [ -n "$commit" ] || continue
  case "$commit" in *[!0-9a-f]*) echo "reference-exes: bad commit '$commit'" >&2; exit 2;; esac
  dir="$REF_ROOT/$commit"
  case "$dir" in
    "$REF_ROOT"/*) ;;
    *) echo "reference-exes: refusing to touch $dir (outside $REF_ROOT)" >&2; exit 2;;
  esac
  exe="$dir/_build/default/src/cabol.exe"
  if [ -x "$exe" ]; then
    echo "reference-exes: up to date: $name $commit"
    continue
  fi
  if git -C "$ROOT" worktree list --porcelain 2>/dev/null | grep -qx "worktree $dir"; then
    git -C "$ROOT" worktree remove --force "$dir" || exit 2
  fi
  if [ -e "$dir" ]; then
    rm -rf "$dir" || exit 2
  fi
  git -C "$ROOT" worktree add --detach "$dir" "$commit" || exit 2
  (cd "$dir" && DUNE_CACHE=disabled timeout 3600 dune build -j 1 src/cabol.exe) || {
    echo "reference-exes: build failed for $name $commit (worktree kept at $dir)" >&2
    exit 1
  }
  [ -x "$exe" ] || {
    echo "reference-exes: build produced no exe for $name $commit" >&2
    exit 1
  }
  echo "reference-exes: built $name $commit"
done <<PINS_EOF
$PINS
PINS_EOF
