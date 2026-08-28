#!/usr/bin/env bash
# Check that public prepared-CEK gates cannot be bypassed through recursive Make.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

check_public_target() {
  local target=$1
  local mode=$2
  local expected_outer=$3
  local rendered

  rendered=$(MAKE=/usr/bin/true make -C "$REPO_ROOT" --no-print-directory -n "$target")
  if grep -Fq '/usr/bin/true' <<<"$rendered"; then
    fail "$target honored a spoofed MAKE command"
  fi
  grep -Fq "run_lake_timeout.sh $expected_outer -- ./scripts/run_blaster_prep_cek_gate.sh $mode" <<<"$rendered" ||
    fail "$target does not invoke the fixed direct gate runner with outer bound $expected_outer"
}

check_public_target test-blaster-prep-cek-semantics-nix semantics 6000
check_public_target test-blaster-prep-cek-mutation-nix mutation 7200
check_public_target test-blaster-prep-cek-census census 600
check_public_target test-blaster-ctf-prep-cek-matrix-nix product-matrix 43200

printf '✓ public prepared-CEK gates reject recursive-Make spoofing\n'
