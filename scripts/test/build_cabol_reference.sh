#!/usr/bin/env bash
# Build an independent, pinned comparison executable outside the product
# tree. Normal compiler builds and installations never need Git history.
set -euo pipefail
cd "$(dirname "$0")/../.."
rev=9865d8420906d9e8f923c00c1cf6727188a0f41b
out=${1:?usage: build_cabol_reference.sh OUTPUT}
if ! git cat-file -e "$rev^{commit}" 2>/dev/null; then
  echo "Comparison requires $rev in Git history or CABOL_LEGACY_CLI pointing to an archived compiler." >&2
  exit 1
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/cabol-reference.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
git archive "$rev" dune dune-project cabol.opam src | tar -x -C "$tmp"
(cd "$tmp" && timeout 1200 dune build --root . --profile release -j 1 src/cabol.exe)
mkdir -p "$(dirname "$out")"
install -m 755 "$tmp/_build/default/src/cabol.exe" "$out"
