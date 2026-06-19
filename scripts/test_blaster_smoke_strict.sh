#!/usr/bin/env bash
# Strict Blaster smoke proof: generate a small validator-backed
# predicate theorem project and require Lake to prove it through the
# repository flake.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

BLASTER_SMOKE_CASES=${BLASTER_SMOKE_CASES:-all}
LIST_SMOKE_CASES=0
if [ "$BLASTER_SMOKE_CASES" = "list" ]; then
  LIST_SMOKE_CASES=1
fi

if [ "$LIST_SMOKE_CASES" -eq 0 ]; then
  if [ -n "${CABOL:-}" ]; then
    :
  elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
    CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
  elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
    CABOL="$REPO_ROOT/_build/install/default/bin/cabol"
  else
    echo -e "${RED}cabol exe not found; run 'dune build' first${NC}" >&2
    exit 1
  fi

  if [ ! -x "$CABOL" ]; then
    echo -e "${RED}cabol exe not executable at $CABOL${NC}" >&2
    exit 1
  fi

  BLASTER_MANIFEST_RUNNER="$REPO_ROOT/scripts/run_blaster_manifest.sh"

  if [ ! -x "$BLASTER_MANIFEST_RUNNER" ]; then
    echo -e "${RED}Blaster manifest runner not executable:${NC} $BLASTER_MANIFEST_RUNNER" >&2
    exit 1
  fi
fi

case_requested() {
  local label=$1
  local requested
  local requested_case

  if [ "$BLASTER_SMOKE_CASES" = "all" ]; then
    return 0
  fi

  IFS=',' read -r -a requested <<< "$BLASTER_SMOKE_CASES"
  for requested_case in "${requested[@]}"; do
    if [ "$requested_case" = "$label" ]; then
      return 0
    fi
  done

  return 1
}

ran_case=0
known_cases=()

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

build_smoke() {
  local label=$1
  local src=$2
  local artifact=$3
  local project=$4

  known_cases+=("$label")

  if [ "$LIST_SMOKE_CASES" -eq 1 ]; then
    return 0
  fi

  if ! case_requested "$label"; then
    return 0
  fi
  ran_case=1

  "$CABOL" compile "$src" -o "$TMPDIR/$artifact.uplc" \
    --blaster "$project" \
    --blaster-prep-fuel 10000 \
    --blaster-solver-timeout 3 >/dev/null

  "$BLASTER_MANIFEST_RUNNER" "$project" \
    CabolBlaster.Prepared \
    CabolBlaster.Obligations \
    CabolBlaster.Theorems \
    CabolBlaster.Diagnostics
}

build_smoke \
  "true-theorem" \
  "$REPO_ROOT/test/contracts/blaster_true_theorem_test.cabol" \
  "blaster_true_theorem_test" \
  "$TMPDIR/blaster-true-smoke"

build_smoke \
  "deadline-accepts" \
  "$REPO_ROOT/test/contracts/blaster_deadline_accepts_theorem_test.cabol" \
  "blaster_deadline_accepts_theorem_test" \
  "$TMPDIR/blaster-deadline-smoke"

build_smoke \
  "range-accepts" \
  "$REPO_ROOT/test/contracts/blaster_range_accepts_theorem_test.cabol" \
  "blaster_range_accepts_theorem_test" \
  "$TMPDIR/blaster-range-accepts-smoke"

build_smoke \
  "range-end-after-accepts" \
  "$REPO_ROOT/test/contracts/blaster_range_end_after_accepts_theorem_test.cabol" \
  "blaster_range_end_after_accepts_theorem_test" \
  "$TMPDIR/blaster-range-end-after-accepts-smoke"

build_smoke \
  "tx-valid-endpoint-function" \
  "$REPO_ROOT/test/contracts/blaster_tx_valid_endpoint_function_theorem_test.cabol" \
  "blaster_tx_valid_endpoint_function_theorem_test" \
  "$TMPDIR/blaster-tx-valid-endpoint-function-smoke"

build_smoke \
  "external-parameters" \
  "$REPO_ROOT/test/contracts/blaster_external_parameters_theorem_test.cabol" \
  "blaster_external_parameters_theorem_test" \
  "$TMPDIR/blaster-external-parameters-smoke"

build_smoke \
  "signature-accepts" \
  "$REPO_ROOT/test/contracts/blaster_signature_accepts_theorem_test.cabol" \
  "blaster_signature_accepts_theorem_test" \
  "$TMPDIR/blaster-signature-accepts-smoke"

build_smoke \
  "signature-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_signature_predicate_accepts_theorem_test.cabol" \
  "blaster_signature_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-signature-predicate-accepts-smoke"

build_smoke \
  "signature-bool-function-predicate" \
  "$REPO_ROOT/test/contracts/blaster_signature_bool_function_predicate_theorem_test.cabol" \
  "blaster_signature_bool_function_predicate_theorem_test" \
  "$TMPDIR/blaster-signature-bool-function-predicate-smoke"

build_smoke \
  "bls-bool-function-predicate" \
  "$REPO_ROOT/test/contracts/blaster_bls_bool_function_predicate_theorem_test.cabol" \
  "blaster_bls_bool_function_predicate_theorem_test" \
  "$TMPDIR/blaster-bls-bool-function-predicate-smoke"

build_smoke \
  "data-bool-function-predicate" \
  "$REPO_ROOT/test/contracts/blaster_data_bool_function_predicate_theorem_test.cabol" \
  "blaster_data_bool_function_predicate_theorem_test" \
  "$TMPDIR/blaster-data-bool-function-predicate-smoke"

build_smoke \
  "bit-bool-function-predicate" \
  "$REPO_ROOT/test/contracts/blaster_bool_function_predicate_theorem_test.cabol" \
  "blaster_bool_function_predicate_theorem_test" \
  "$TMPDIR/blaster-bit-bool-function-predicate-smoke"

build_smoke \
  "bytestring-bool-function-predicate" \
  "$REPO_ROOT/test/contracts/blaster_bytestring_bool_function_predicate_theorem_test.cabol" \
  "blaster_bytestring_bool_function_predicate_theorem_test" \
  "$TMPDIR/blaster-bytestring-bool-function-predicate-smoke"

build_smoke \
  "data-wrapper-function-accepts" \
  "$REPO_ROOT/test/contracts/blaster_data_wrapper_function_accepts_theorem_test.cabol" \
  "blaster_data_wrapper_function_accepts_theorem_test" \
  "$TMPDIR/blaster-data-wrapper-function-accepts-smoke"

build_smoke \
  "list-data-function" \
  "$REPO_ROOT/test/contracts/blaster_list_data_function_theorem_test.cabol" \
  "blaster_list_data_function_theorem_test" \
  "$TMPDIR/blaster-list-data-function-smoke"

build_smoke \
  "constr-data-function" \
  "$REPO_ROOT/test/contracts/blaster_constr_data_function_theorem_test.cabol" \
  "blaster_constr_data_function_theorem_test" \
  "$TMPDIR/blaster-constr-data-function-smoke"

build_smoke \
  "list-accessor-function" \
  "$REPO_ROOT/test/contracts/blaster_list_accessor_function_theorem_test.cabol" \
  "blaster_list_accessor_function_theorem_test" \
  "$TMPDIR/blaster-list-accessor-function-smoke"

build_smoke \
  "integer-bool-function-predicate" \
  "$REPO_ROOT/test/contracts/blaster_integer_bool_function_predicate_theorem_test.cabol" \
  "blaster_integer_bool_function_predicate_theorem_test" \
  "$TMPDIR/blaster-integer-bool-function-predicate-smoke"

build_smoke \
  "bytes-alias-function" \
  "$REPO_ROOT/test/contracts/blaster_bytes_alias_function_theorem_test.cabol" \
  "blaster_bytes_alias_function_theorem_test" \
  "$TMPDIR/blaster-bytes-alias-function-smoke"

build_smoke \
  "append-bytestring-function" \
  "$REPO_ROOT/test/contracts/blaster_append_bytestring_function_theorem_test.cabol" \
  "blaster_append_bytestring_function_theorem_test" \
  "$TMPDIR/blaster-append-bytestring-function-smoke"

build_smoke \
  "construct-bytes-function" \
  "$REPO_ROOT/test/contracts/blaster_construct_bytes_function_theorem_test.cabol" \
  "blaster_construct_bytes_function_theorem_test" \
  "$TMPDIR/blaster-construct-bytes-function-smoke"

build_smoke \
  "slice-bytestring-function" \
  "$REPO_ROOT/test/contracts/blaster_slice_bytestring_function_theorem_test.cabol" \
  "blaster_slice_bytestring_function_theorem_test" \
  "$TMPDIR/blaster-slice-bytestring-function-smoke"

build_smoke \
  "bitwise-bytestring-function" \
  "$REPO_ROOT/test/contracts/blaster_bitwise_bytestring_function_theorem_test.cabol" \
  "blaster_bitwise_bytestring_function_theorem_test" \
  "$TMPDIR/blaster-bitwise-bytestring-function-smoke"

build_smoke \
  "function-datum-hash" \
  "$REPO_ROOT/test/contracts/blaster_function_datum_hash_theorem_test.cabol" \
  "blaster_function_datum_hash_theorem_test" \
  "$TMPDIR/blaster-function-datum-hash-smoke"

build_smoke \
  "length-bytestring-function" \
  "$REPO_ROOT/test/contracts/blaster_length_bytestring_function_theorem_test.cabol" \
  "blaster_length_bytestring_function_theorem_test" \
  "$TMPDIR/blaster-length-bytestring-function-smoke"

build_smoke \
  "index-bytestring-function" \
  "$REPO_ROOT/test/contracts/blaster_index_bytestring_function_theorem_test.cabol" \
  "blaster_index_bytestring_function_theorem_test" \
  "$TMPDIR/blaster-index-bytestring-function-smoke"

build_smoke \
  "bytestring-to-integer-function" \
  "$REPO_ROOT/test/contracts/blaster_bytestring_to_integer_function_theorem_test.cabol" \
  "blaster_bytestring_to_integer_function_theorem_test" \
  "$TMPDIR/blaster-bytestring-to-integer-function-smoke"

build_smoke \
  "integer-arithmetic-function-accepts" \
  "$REPO_ROOT/test/contracts/blaster_integer_arithmetic_function_accepts_theorem_test.cabol" \
  "blaster_integer_arithmetic_function_accepts_theorem_test" \
  "$TMPDIR/blaster-integer-arithmetic-function-accepts-smoke"

build_smoke \
  "integer-to-bytestring-function" \
  "$REPO_ROOT/test/contracts/blaster_integer_to_bytestring_function_theorem_test.cabol" \
  "blaster_integer_to_bytestring_function_theorem_test" \
  "$TMPDIR/blaster-integer-to-bytestring-function-smoke"

build_smoke \
  "byte-field-function" \
  "$REPO_ROOT/test/contracts/blaster_byte_field_function_theorem_test.cabol" \
  "blaster_byte_field_function_theorem_test" \
  "$TMPDIR/blaster-byte-field-function-smoke"

build_smoke \
  "data-field-function" \
  "$REPO_ROOT/test/contracts/blaster_data_field_function_theorem_test.cabol" \
  "blaster_data_field_function_theorem_test" \
  "$TMPDIR/blaster-data-field-function-smoke"

build_smoke \
  "function-integer" \
  "$REPO_ROOT/test/contracts/blaster_function_integer_theorem_test.cabol" \
  "blaster_function_integer_theorem_test" \
  "$TMPDIR/blaster-function-integer-smoke"

build_smoke \
  "function-token-name" \
  "$REPO_ROOT/test/contracts/blaster_function_token_name_theorem_test.cabol" \
  "blaster_function_token_name_theorem_test" \
  "$TMPDIR/blaster-function-token-name-smoke"

build_smoke \
  "value-of-mint-asset-function" \
  "$REPO_ROOT/test/contracts/blaster_value_of_mint_asset_function_theorem_test.cabol" \
  "blaster_value_of_mint_asset_function_theorem_test" \
  "$TMPDIR/blaster-value-of-mint-asset-function-smoke"

build_smoke \
  "value-of-output-asset-function" \
  "$REPO_ROOT/test/contracts/blaster_value_of_output_asset_function_theorem_test.cabol" \
  "blaster_value_of_output_asset_function_theorem_test" \
  "$TMPDIR/blaster-value-of-output-asset-function-smoke"

build_smoke \
  "function-pubkey-hash-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_function_pubkey_hash_theorem_test.cabol" \
  "blaster_function_pubkey_hash_theorem_test" \
  "$TMPDIR/blaster-function-pubkey-hash-predicate-accepts-smoke"

build_smoke \
  "output-count-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_count_predicate_accepts_theorem_test.cabol" \
  "blaster_output_count_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-count-predicate-accepts-smoke"

build_smoke \
  "output-count-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_count_accepts_theorem_test.cabol" \
  "blaster_output_count_accepts_theorem_test" \
  "$TMPDIR/blaster-output-count-accepts-smoke"

build_smoke \
  "script-hash-count-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_count_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_count_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-count-predicate-accepts-smoke"

build_smoke \
  "output-datum-field-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_datum_field_predicate_accepts_theorem_test.cabol" \
  "blaster_output_datum_field_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-datum-field-predicate-accepts-smoke"

build_smoke \
  "script-hash-datum-field-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_datum_field_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-datum-field-predicate-accepts-smoke"

build_smoke \
  "script-hash-datum-field-compare-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-datum-field-compare-predicate-accepts-smoke"

build_smoke \
  "output-datum-from-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_datum_from_predicate_accepts_theorem_test.cabol" \
  "blaster_output_datum_from_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-datum-from-predicate-accepts-smoke"

build_smoke \
  "script-hash-datum-from-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_datum_from_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-datum-from-predicate-accepts-smoke"

build_smoke \
  "output-datum-hash-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_datum_hash_predicate_accepts_theorem_test.cabol" \
  "blaster_output_datum_hash_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-datum-hash-predicate-accepts-smoke"

build_smoke \
  "script-hash-datum-hash-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_datum_hash_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-datum-hash-predicate-accepts-smoke"

build_smoke \
  "output-asset-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_asset_predicate_accepts_theorem_test.cabol" \
  "blaster_output_asset_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-asset-predicate-accepts-smoke"

build_smoke \
  "script-hash-asset-total-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_asset_total_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-asset-total-predicate-accepts-smoke"

build_smoke \
  "output-address-asset-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_address_asset_predicate_accepts_theorem_test.cabol" \
  "blaster_output_address_asset_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-address-asset-predicate-accepts-smoke"

build_smoke \
  "address-asset-total-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_address_asset_total_predicate_accepts_theorem_test.cabol" \
  "blaster_address_asset_total_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-address-asset-total-predicate-accepts-smoke"

build_smoke \
  "value-spent-of-asset-function-accepts" \
  "$REPO_ROOT/test/contracts/blaster_value_spent_of_asset_function_accepts_theorem_test.cabol" \
  "blaster_value_spent_of_asset_function_accepts_theorem_test" \
  "$TMPDIR/blaster-value-spent-of-asset-function-accepts-smoke"

build_smoke \
  "value-paid-to-pubkey-function-accepts" \
  "$REPO_ROOT/test/contracts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.cabol" \
  "blaster_value_paid_to_pubkey_function_accepts_theorem_test" \
  "$TMPDIR/blaster-value-paid-to-pubkey-function-accepts-smoke"

build_smoke \
  "address-value-function" \
  "$REPO_ROOT/test/contracts/blaster_address_value_function_theorem_test.cabol" \
  "blaster_address_value_function_theorem_test" \
  "$TMPDIR/blaster-address-value-function-smoke"

build_smoke \
  "sum-value-at-script-function" \
  "$REPO_ROOT/test/contracts/blaster_sum_value_at_script_function_theorem_test.cabol" \
  "blaster_sum_value_at_script_function_theorem_test" \
  "$TMPDIR/blaster-sum-value-at-script-function-smoke"

build_smoke \
  "count-tx-at-script-function" \
  "$REPO_ROOT/test/contracts/blaster_count_tx_at_script_function_theorem_test.cabol" \
  "blaster_count_tx_at_script_function_theorem_test" \
  "$TMPDIR/blaster-count-tx-at-script-function-smoke"

build_smoke \
  "address-datum-hash-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_address_datum_hash_predicate_accepts_theorem_test.cabol" \
  "blaster_address_datum_hash_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-address-datum-hash-predicate-accepts-smoke"

build_smoke \
  "address-datum-field-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_address_datum_field_predicate_accepts_theorem_test.cabol" \
  "blaster_address_datum_field_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-address-datum-field-predicate-accepts-smoke"

build_smoke \
  "address-datum-field-compare-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.cabol" \
  "blaster_address_datum_field_compare_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-address-datum-field-compare-predicate-accepts-smoke"

build_smoke \
  "address-datum-from-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_address_datum_from_predicate_accepts_theorem_test.cabol" \
  "blaster_address_datum_from_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-address-datum-from-predicate-accepts-smoke"

build_smoke \
  "output-address-lovelace-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_address_lovelace_predicate_accepts_theorem_test.cabol" \
  "blaster_output_address_lovelace_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-address-lovelace-predicate-accepts-smoke"

build_smoke \
  "output-address-count-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_address_count_predicate_accepts_theorem_test.cabol" \
  "blaster_output_address_count_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-address-count-predicate-accepts-smoke"

build_smoke \
  "output-address-count-at-least-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_address_count_at_least_predicate_accepts_theorem_test.cabol" \
  "blaster_output_address_count_at_least_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-address-count-at-least-predicate-accepts-smoke"

build_smoke \
  "output-address-lovelace-total-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.cabol" \
  "blaster_output_address_lovelace_total_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-output-address-lovelace-total-predicate-accepts-smoke"

build_smoke \
  "reference-input-utxo-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_reference_input_utxo_predicate_accepts_theorem_test.cabol" \
  "blaster_reference_input_utxo_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-reference-input-utxo-predicate-accepts-smoke"

build_smoke \
  "input-utxo-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_input_utxo_predicate_accepts_theorem_test.cabol" \
  "blaster_input_utxo_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-input-utxo-predicate-accepts-smoke"

build_smoke \
  "input-asset-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_input_asset_predicate_accepts_theorem_test.cabol" \
  "blaster_input_asset_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-input-asset-predicate-accepts-smoke"

build_smoke \
  "input-address-count-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_input_address_count_predicate_accepts_theorem_test.cabol" \
  "blaster_input_address_count_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-input-address-count-predicate-accepts-smoke"

build_smoke \
  "input-address-lovelace-total-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.cabol" \
  "blaster_input_address_lovelace_total_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-input-address-lovelace-total-predicate-accepts-smoke"

build_smoke \
  "input-address-asset-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_input_address_asset_predicate_accepts_theorem_test.cabol" \
  "blaster_input_address_asset_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-input-address-asset-predicate-accepts-smoke"

build_smoke \
  "input-address-lovelace-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_input_address_lovelace_predicate_accepts_theorem_test.cabol" \
  "blaster_input_address_lovelace_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-input-address-lovelace-predicate-accepts-smoke"

build_smoke \
  "reference-input-asset-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_reference_input_asset_predicate_accepts_theorem_test.cabol" \
  "blaster_reference_input_asset_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-reference-input-asset-predicate-accepts-smoke"

build_smoke \
  "reference-input-address-count-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_reference_input_address_count_predicate_accepts_theorem_test.cabol" \
  "blaster_reference_input_address_count_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-reference-input-address-count-predicate-accepts-smoke"

build_smoke \
  "reference-input-address-lovelace-total-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.cabol" \
  "blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-reference-input-address-lovelace-total-predicate-accepts-smoke"

build_smoke \
  "reference-input-address-asset-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.cabol" \
  "blaster_reference_input_address_asset_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-reference-input-address-asset-predicate-accepts-smoke"

build_smoke \
  "reference-input-address-lovelace-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.cabol" \
  "blaster_reference_input_address_lovelace_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-reference-input-address-lovelace-predicate-accepts-smoke"

build_smoke \
  "script-hash-lovelace-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.cabol" \
  "blaster_script_hash_lovelace_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-script-hash-lovelace-predicate-accepts-smoke"

build_smoke \
  "threshold-signatures-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_threshold_signatures_predicate_accepts_theorem_test.cabol" \
  "blaster_threshold_signatures_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-threshold-signatures-predicate-accepts-smoke"

build_smoke \
  "count-signatures-in-function" \
  "$REPO_ROOT/test/contracts/blaster_count_signatures_in_function_theorem_test.cabol" \
  "blaster_count_signatures_in_function_theorem_test" \
  "$TMPDIR/blaster-count-signatures-in-function-smoke"

build_smoke \
  "transaction-fee-accepts" \
  "$REPO_ROOT/test/contracts/blaster_transaction_fee_accepts_theorem_test.cabol" \
  "blaster_transaction_fee_accepts_theorem_test" \
  "$TMPDIR/blaster-transaction-fee-accepts-smoke"

build_smoke \
  "transaction-fee-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_transaction_fee_compare_accepts_theorem_test.cabol" \
  "blaster_transaction_fee_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-transaction-fee-compare-accepts-smoke"

build_smoke \
  "transaction-fee-upper-bound-accepts" \
  "$REPO_ROOT/test/contracts/blaster_transaction_fee_upper_bound_accepts_theorem_test.cabol" \
  "blaster_transaction_fee_upper_bound_accepts_theorem_test" \
  "$TMPDIR/blaster-transaction-fee-upper-bound-accepts-smoke"

build_smoke \
  "redeemer-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_tag_accepts_theorem_test.cabol" \
  "blaster_redeemer_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-tag-smoke"

build_smoke \
  "redeemer-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol" \
  "blaster_redeemer_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-field-tag-smoke"

build_smoke \
  "redeemer-field-equals-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_field_equals_accepts_theorem_test.cabol" \
  "blaster_redeemer_field_equals_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-field-equals-smoke"

build_smoke \
  "redeemer-field-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_field_compare_accepts_theorem_test.cabol" \
  "blaster_redeemer_field_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-field-compare-smoke"

build_smoke \
  "redeemer-field-upper-bound-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_field_upper_bound_accepts_theorem_test.cabol" \
  "blaster_redeemer_field_upper_bound_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-field-upper-bound-smoke"

build_smoke \
  "redeemer-equals-accepts" \
  "$REPO_ROOT/test/contracts/blaster_redeemer_equals_accepts_theorem_test.cabol" \
  "blaster_redeemer_equals_accepts_theorem_test" \
  "$TMPDIR/blaster-redeemer-equals-smoke"

build_smoke \
  "current-datum-accepts" \
  "$REPO_ROOT/test/contracts/blaster_current_datum_accepts_theorem_test.cabol" \
  "blaster_current_datum_accepts_theorem_test" \
  "$TMPDIR/blaster-current-datum-accepts-smoke"

build_smoke \
  "current-datum-fields-accepts" \
  "$REPO_ROOT/test/contracts/blaster_current_datum_fields_accepts_theorem_test.cabol" \
  "blaster_current_datum_fields_accepts_theorem_test" \
  "$TMPDIR/blaster-current-datum-fields-accepts-smoke"

build_smoke \
  "policy-id-accepts" \
  "$REPO_ROOT/test/contracts/blaster_policy_id_accepts_theorem_test.cabol" \
  "blaster_policy_id_accepts_theorem_test" \
  "$TMPDIR/blaster-policy-id-accepts-smoke"

build_smoke \
  "mint-selected-policy-asset-total-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.cabol" \
  "blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-mint-selected-policy-asset-total-predicate-accepts-smoke"

build_smoke \
  "mint-current-policy-predicate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_mint_current_policy_predicate_accepts_theorem_test.cabol" \
  "blaster_mint_current_policy_predicate_accepts_theorem_test" \
  "$TMPDIR/blaster-mint-current-policy-predicate-accepts-smoke"

build_smoke \
  "spending-utxo-accepts" \
  "$REPO_ROOT/test/contracts/blaster_spending_utxo_accepts_theorem_test.cabol" \
  "blaster_spending_utxo_accepts_theorem_test" \
  "$TMPDIR/blaster-spending-utxo-accepts-smoke"

build_smoke \
  "cert-index-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_index_accepts_theorem_test.cabol" \
  "blaster_cert_index_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-index-accepts-smoke"

build_smoke \
  "cert-index-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_index_compare_accepts_theorem_test.cabol" \
  "blaster_cert_index_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-index-compare-accepts-smoke"

build_smoke \
  "cert-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_tag_accepts_theorem_test.cabol" \
  "blaster_cert_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-tag-accepts-smoke"

build_smoke \
  "cert-data-field-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_data_field_accepts_theorem_test.cabol" \
  "blaster_cert_data_field_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-data-field-accepts-smoke"

build_smoke \
  "cert-data-field-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_data_field_compare_accepts_theorem_test.cabol" \
  "blaster_cert_data_field_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-data-field-compare-accepts-smoke"

build_smoke \
  "cert-data-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_data_field_tag_accepts_theorem_test.cabol" \
  "blaster_cert_data_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-data-field-tag-accepts-smoke"

build_smoke \
  "cert-current-certificate-accepts" \
  "$REPO_ROOT/test/contracts/blaster_cert_current_certificate_accepts_theorem_test.cabol" \
  "blaster_cert_current_certificate_accepts_theorem_test" \
  "$TMPDIR/blaster-cert-current-certificate-accepts-smoke"

build_smoke \
  "proposal-index-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_index_accepts_theorem_test.cabol" \
  "blaster_proposal_index_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-index-accepts-smoke"

build_smoke \
  "proposal-index-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_index_compare_accepts_theorem_test.cabol" \
  "blaster_proposal_index_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-index-compare-accepts-smoke"

build_smoke \
  "proposal-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_tag_accepts_theorem_test.cabol" \
  "blaster_proposal_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-tag-accepts-smoke"

build_smoke \
  "proposal-action-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_action_tag_accepts_theorem_test.cabol" \
  "blaster_proposal_action_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-action-tag-accepts-smoke"

build_smoke \
  "proposal-action-data-field-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_action_data_field_accepts_theorem_test.cabol" \
  "blaster_proposal_action_data_field_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-action-data-field-accepts-smoke"

build_smoke \
  "proposal-action-data-field-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_action_data_field_compare_accepts_theorem_test.cabol" \
  "blaster_proposal_action_data_field_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-action-data-field-compare-accepts-smoke"

build_smoke \
  "proposal-action-data-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_action_data_field_tag_accepts_theorem_test.cabol" \
  "blaster_proposal_action_data_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-action-data-field-tag-accepts-smoke"

build_smoke \
  "proposal-data-field-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_data_field_accepts_theorem_test.cabol" \
  "blaster_proposal_data_field_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-data-field-accepts-smoke"

build_smoke \
  "proposal-data-field-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_data_field_compare_accepts_theorem_test.cabol" \
  "blaster_proposal_data_field_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-data-field-compare-accepts-smoke"

build_smoke \
  "proposal-data-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_data_field_tag_accepts_theorem_test.cabol" \
  "blaster_proposal_data_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-data-field-tag-accepts-smoke"

build_smoke \
  "proposal-current-proposal-accepts" \
  "$REPO_ROOT/test/contracts/blaster_proposal_current_proposal_accepts_theorem_test.cabol" \
  "blaster_proposal_current_proposal_accepts_theorem_test" \
  "$TMPDIR/blaster-proposal-current-proposal-accepts-smoke"

build_smoke \
  "stake-credential-key-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_key_hash_accepts_theorem_test.cabol" \
  "blaster_stake_cred_key_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-key-hash-accepts-smoke"

build_smoke \
  "stake-credential-script-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_script_hash_accepts_theorem_test.cabol" \
  "blaster_stake_cred_script_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-script-hash-accepts-smoke"

build_smoke \
  "stake-credential-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_tag_accepts_theorem_test.cabol" \
  "blaster_stake_cred_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-tag-accepts-smoke"

build_smoke \
  "stake-credential-data-field-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_data_field_accepts_theorem_test.cabol" \
  "blaster_stake_cred_data_field_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-data-field-accepts-smoke"

build_smoke \
  "stake-credential-data-field-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_data_field_compare_accepts_theorem_test.cabol" \
  "blaster_stake_cred_data_field_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-data-field-compare-accepts-smoke"

build_smoke \
  "stake-credential-data-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_data_field_tag_accepts_theorem_test.cabol" \
  "blaster_stake_cred_data_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-data-field-tag-accepts-smoke"

build_smoke \
  "stake-credential-current-stake-accepts" \
  "$REPO_ROOT/test/contracts/blaster_stake_credential_current_stake_accepts_theorem_test.cabol" \
  "blaster_stake_cred_current_stake_accepts_theorem_test" \
  "$TMPDIR/blaster-stake-credential-current-stake-accepts-smoke"

build_smoke \
  "voter-committee-script-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_committee_script_hash_accepts_theorem_test.cabol" \
  "blaster_voter_committee_script_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-committee-script-hash-accepts-smoke"

build_smoke \
  "voter-committee-key-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_committee_key_hash_accepts_theorem_test.cabol" \
  "blaster_voter_committee_key_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-committee-key-hash-accepts-smoke"

build_smoke \
  "voter-drep-script-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_drep_script_hash_accepts_theorem_test.cabol" \
  "blaster_voter_drep_script_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-drep-script-hash-accepts-smoke"

build_smoke \
  "voter-drep-key-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_drep_key_hash_accepts_theorem_test.cabol" \
  "blaster_voter_drep_key_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-drep-key-hash-accepts-smoke"

build_smoke \
  "voter-stake-pool-key-hash-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_stake_pool_key_hash_accepts_theorem_test.cabol" \
  "blaster_voter_stake_pool_key_hash_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-stake-pool-key-hash-accepts-smoke"

build_smoke \
  "voter-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_tag_accepts_theorem_test.cabol" \
  "blaster_voter_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-tag-accepts-smoke"

build_smoke \
  "voter-data-field-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_data_field_accepts_theorem_test.cabol" \
  "blaster_voter_data_field_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-data-field-accepts-smoke"

build_smoke \
  "voter-data-field-compare-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_data_field_compare_accepts_theorem_test.cabol" \
  "blaster_voter_data_field_compare_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-data-field-compare-accepts-smoke"

build_smoke \
  "voter-data-field-tag-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_data_field_tag_accepts_theorem_test.cabol" \
  "blaster_voter_data_field_tag_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-data-field-tag-accepts-smoke"

build_smoke \
  "voter-current-voter-accepts" \
  "$REPO_ROOT/test/contracts/blaster_voter_current_voter_accepts_theorem_test.cabol" \
  "blaster_voter_current_voter_accepts_theorem_test" \
  "$TMPDIR/blaster-voter-current-voter-accepts-smoke"

if [ "$LIST_SMOKE_CASES" -eq 1 ]; then
  IFS=,
  echo "${known_cases[*]}"
  exit 0
fi

if [ "$ran_case" -eq 0 ]; then
  echo -e "${RED}no strict Blaster smoke cases matched:${NC} $BLASTER_SMOKE_CASES" >&2
  IFS=,
  echo "known cases: ${known_cases[*]}" >&2
  exit 1
fi

echo -e "${GREEN}✓ strict Blaster theorem proof builds${NC}"
