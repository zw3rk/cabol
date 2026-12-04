#!/usr/bin/env bash
# O3 optimization correctness tests.
#
# Compiles the source-backed contracts used by integration sections 1--30 at
# O3, then runs those sections against only the fresh O3 output. The full
# integration suite has a separate gate and also compiles later fixtures.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

# Contracts that have integration test scenarios in test_pluc_integration.sh
CONTRACTS=(
  always_accept
  test_simple_accept
  minimal
  vesting
  time_validation_test
  test_goto_def
  loop_test
  nft-mint
  array_assign_test
  array_assign_dynamic_test
  perform_thru_test
  move_corresponding_test
  inspect_all_test
  search_test
  search_all_test
  string_unstring_test
  bytestring_eq_test
  call_test
  inspect_replacing_test
  assert_test
  perform_backward_test
  assert_matches_test
  assert_has_value_test
  assert_minted_value_test
  builtin_extras_test
  wide_integer_test
  compute_reject_guard_test
  evaluate_fallthrough_test
  amm_demo
  value_of_asset_test
  assert_at_script_test
  amm_stage2
)

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

echo "Compiling contracts at O3..."
FAIL=0
for name in "${CONTRACTS[@]}"; do
  src="test/contracts/${name}.cabol"
  if [ ! -f "$src" ]; then
    echo "  SKIP $name (source not found)"
    continue
  fi
  if dune exec cabol -- compile --stdout -O 3 "$src" > "$TMPDIR/${name}.uplc" 2>/dev/null; then
    echo "  compiled $name"
  else
    echo "  FAIL  $name (compilation error)"
    FAIL=$((FAIL + 1))
  fi
done

if [ "$FAIL" -gt 0 ]; then
  echo ""
  echo "O3 compilation failed for $FAIL contract(s) — aborting."
  exit 1
fi

echo ""
echo "Running integration tests against O3 output..."
echo ""

export GOLDEN_DIR="$TMPDIR"
export PLUC_TEST_STOP_AFTER=30
exec "$(dirname "$0")/test_pluc_integration.sh"
