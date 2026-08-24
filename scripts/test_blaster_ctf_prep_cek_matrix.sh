#!/usr/bin/env bash
# Run the sealed 24-case prepared-CEK product matrix.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MATRIX="$REPO_ROOT/test/blaster_prep_cek/ctf-matrix.tsv"
EXECUTOR="$REPO_ROOT/test/blaster_prep_cek/run_ctf_matrix.sh"
STRICT_DRIVER="$REPO_ROOT/scripts/test_blaster_ctf_strict.sh"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

reject_override() {
  local name=$1
  if env | grep -q "^${name}="; then
    fail "official prepared-CEK matrix rejects inherited override: $name"
  fi
}

for name in \
  BLASTER_CTF_MATRIX_DRIVER \
  BLASTER_CTF_MATRIX_TIMEOUT_SECONDS \
  BLASTER_LAKE_TIMEOUT_SECONDS \
  BLASTER_LAKE_PREP_CEK_PATCH \
  CABOL \
  BLASTER_MANIFEST_RUNNER \
  BLASTER_CTF_CASES \
  BLASTER_CTF_TARGETS \
  BLASTER_CTF_OPTIMIZATION_LEVEL \
  BLASTER_CTF_PREP_FUEL \
  BLASTER_CTF_SOLVER_TIMEOUT \
  BLASTER_CTF_WORKDIR \
  BLASTER_CTF_KEEP_WORKDIR; do
  reject_override "$name"
done

[ -x "$EXECUTOR" ] || fail "sealed matrix executor is missing"
[ -x "$STRICT_DRIVER" ] || fail "committed strict driver is missing"
[ -r "$MATRIX" ] || fail "committed matrix TSV is missing"

"$EXECUTOR" "$MATRIX" "$STRICT_DRIVER" "$REPO_ROOT"
printf '✓ exact 24-case prepared-CEK product matrix complete\n'
