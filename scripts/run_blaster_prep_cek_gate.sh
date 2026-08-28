#!/usr/bin/env bash
# Run one official prepared-CEK gate without a recursive Make seam.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

[ "$#" -eq 1 ] || fail "usage: $0 semantics|mutation|census|product-matrix"
mode=$1
case "$mode" in
  semantics|mutation|census|product-matrix) ;;
  *) fail "unknown prepared-CEK gate: $mode" ;;
esac

cd "$REPO_ROOT"
dune build src/cabol.exe

if [ "$mode" = census ]; then
  exec "$SCRIPT_DIR/test_blaster_prep_cek_census.sh"
fi

deps=$(nix build .#blaster-lean-deps --no-link --print-out-paths)
tools=$(nix build .#blaster-proof-tools --no-link --print-out-paths)
[ -d "$deps/vendor" ] || fail "Nix prepared-CEK dependency tree is incomplete: $deps"
[ -x "$tools/bin/lake" ] || fail "Nix prepared-CEK proof tools are incomplete: $tools"

case "$mode" in
  semantics) gate="$SCRIPT_DIR/test_blaster_prep_cek_semantics.sh" ;;
  mutation) gate="$SCRIPT_DIR/test_blaster_prep_cek_mutation.sh" ;;
  product-matrix) gate="$SCRIPT_DIR/test_blaster_ctf_prep_cek_matrix.sh" ;;
esac

exec env \
  PATH="$tools/bin:$PATH" \
  BLASTER_NIX_DEPS="$deps" \
  BLASTER_NIX_PROOF_TOOLS="$tools" \
  LAKE="$tools/bin/lake" \
  "$gate"
