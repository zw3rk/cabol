#!/usr/bin/env bash
# Generate and check exact product and semantic-fixture prepared-CEK coverage.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CABOL_LOCAL="$REPO_ROOT/_build/default/src/cabol.exe"
MAPPINGS="$SCRIPT_DIR/cardano_ctf_mappings.sh"
CHECKER="$SCRIPT_DIR/check_blaster_prep_cek_census.py"
FIXTURES="$REPO_ROOT/test/blaster_prep_cek/fixtures"
GOLDEN="$REPO_ROOT/test/blaster_prep_cek/census.expected"
COVERAGE="$REPO_ROOT/test/blaster_prep_cek/coverage.tsv"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

for name in CABOL BLASTER_CTF_MATRIX_TIMEOUT_SECONDS BLASTER_LAKE_TIMEOUT_SECONDS \
  BLASTER_CTF_OPTIMIZATION_LEVEL BLASTER_CTF_PREP_FUEL \
  BLASTER_CTF_SOLVER_TIMEOUT BLASTER_CTF_WORKDIR BLASTER_CTF_KEEP_WORKDIR; do
  if env | grep -q "^${name}="; then
    fail "official prepared-CEK census rejects inherited override: $name"
  fi
done

[ -x "$CABOL_LOCAL" ] || fail "local cabol executable is missing: $CABOL_LOCAL"
[ -r "$MAPPINGS" ] || fail "CTF mappings are missing"
[ -r "$CHECKER" ] || fail "prepared-CEK census checker is missing"
[ -d "$FIXTURES" ] || fail "semantic fixture directory is missing"
[ -r "$GOLDEN" ] || fail "census golden is missing"
[ -r "$COVERAGE" ] || fail "semantic coverage map is missing"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# shellcheck source=scripts/cardano_ctf_mappings.sh
. "$MAPPINGS"
sources=0
while IFS='|' read -r label _upstream file; do
  src="$REPO_ROOT/test/contracts/$file"
  [ -s "$src" ] || fail "missing mapped CTF source: $src"
  "$CABOL_LOCAL" compile -O 3 "$src" -o "$workdir/$label.uplc" \
    >"$workdir/$label.compile.log" 2>&1 || {
      sed -n '1,160p' "$workdir/$label.compile.log" >&2
      fail "failed to compile mapped CTF source: $label"
    }
  sources=$((sources + 1))
done < <(cardano_ctf_mappings)
[ "$sources" -eq 24 ] || fail "compiled $sources mapped sources, expected 24"

python3 "$CHECKER" "$workdir" "$FIXTURES" "$GOLDEN" "$COVERAGE"

printf '✓ exact product and per-fixture census: 24 sources, 29 builtins, 10 term forms, 51 exact rows\n'
