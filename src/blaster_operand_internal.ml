include Blaster_model_internal
open Cabol_common.Ast

let lean_hash_function_name name =
  match String.uppercase_ascii name with
  | "SHA-256" | "SHA2-256" | "SHA_256" | "SHA2_256" | "SHA256" ->
      Some "sha2_256"
  | "SHA3-256" | "SHA3_256" -> Some "sha3_256"
  | "BLAKE2B-224" | "BLAKE2B_224" -> Some "blake2b_224"
  | "BLAKE2B-256" | "BLAKE2B_256" -> Some "blake2b_256"
  | "KECCAK-256" | "KECCAK_256" -> Some "keccak_256"
  | _ -> None

let is_serialise_data_function_name name =
  match String.uppercase_ascii name with
  | "SERIALISE-DATA" | "SERIALISE_DATA" | "SERIALIZE-DATA"
  | "SERIALIZE_DATA" ->
      true
  | _ -> false

let is_append_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "APPEND-BYTESTRING" | "APPEND_BYTESTRING" | "APPEND-BYTES"
  | "APPEND_BYTES" ->
      true
  | _ -> false

let is_slice_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "SLICE-BYTESTRING" | "SLICE_BYTESTRING" | "SLICE-BYTES"
  | "SLICE_BYTES" ->
      true
  | _ -> false

let is_cons_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "CONS-BYTESTRING" | "CONS_BYTESTRING" | "CONS-BYTES"
  | "CONS_BYTES" ->
      true
  | _ -> false

let is_length_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "LENGTH-BYTESTRING" | "LENGTH_BYTESTRING" | "LENGTH-BYTES"
  | "LENGTH_BYTES" ->
      true
  | _ -> false

let is_index_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "INDEX-BYTESTRING" | "INDEX_BYTESTRING" | "INDEX-BYTES"
  | "INDEX_BYTES" ->
      true
  | _ -> false

let is_tx_valid_from_function_name name =
  match String.uppercase_ascii name with
  | "TX-VALID-FROM" | "TX_VALID_FROM" -> true
  | _ -> false

let is_tx_valid_to_function_name name =
  match String.uppercase_ascii name with
  | "TX-VALID-TO" | "TX_VALID_TO" -> true
  | _ -> false

let lean_binary_integer_function_name name =
  match String.uppercase_ascii name with
  | "ADD-INTEGER" | "ADD_INTEGER" -> Some "addInteger"
  | "SUBTRACT-INTEGER" | "SUBTRACT_INTEGER" -> Some "subtractInteger"
  | "MULTIPLY-INTEGER" | "MULTIPLY_INTEGER" -> Some "multiplyInteger"
  | "DIVIDE-INTEGER" | "DIVIDE_INTEGER" -> Some "divideInteger"
  | "QUOTIENT-INTEGER" | "QUOTIENT_INTEGER" -> Some "quotientInteger"
  | "REMAINDER-INTEGER" | "REMAINDER_INTEGER" -> Some "remainderInteger"
  | "MOD-INTEGER" | "MOD_INTEGER" -> Some "modInteger"
  | _ -> None

let binary_integer_function_returns_except name =
  match String.uppercase_ascii name with
  | "DIVIDE-INTEGER" | "DIVIDE_INTEGER"
  | "QUOTIENT-INTEGER" | "QUOTIENT_INTEGER"
  | "REMAINDER-INTEGER" | "REMAINDER_INTEGER"
  | "MOD-INTEGER" | "MOD_INTEGER" ->
      true
  | _ -> false

let is_i_data_function_name name =
  match String.uppercase_ascii name with
  | "I-DATA" | "I_DATA" -> true
  | _ -> false

let is_b_data_function_name name =
  match String.uppercase_ascii name with
  | "B-DATA" | "B_DATA" -> true
  | _ -> false

let is_list_data_function_name name =
  match String.uppercase_ascii name with
  | "LIST-DATA" | "LIST_DATA" -> true
  | _ -> false

let is_constr_data_function_name name =
  match String.uppercase_ascii name with
  | "CONSTR-DATA" | "CONSTR_DATA" -> true
  | _ -> false

let is_head_list_function_name name =
  match String.uppercase_ascii name with
  | "HEAD-LIST" | "HEAD_LIST" -> true
  | _ -> false

let is_tail_list_function_name name =
  match String.uppercase_ascii name with
  | "TAIL-LIST" | "TAIL_LIST" -> true
  | _ -> false

let is_null_list_function_name name =
  match String.uppercase_ascii name with
  | "NULL-LIST" | "NULL_LIST" -> true
  | _ -> false

let is_un_i_data_function_name name =
  match String.uppercase_ascii name with
  | "UN-I-DATA" | "UN_I_DATA" -> true
  | _ -> false

let is_un_b_data_function_name name =
  match String.uppercase_ascii name with
  | "UN-B-DATA" | "UN_B_DATA" -> true
  | _ -> false

let is_value_of_mint_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-OF-MINT-ASSET" | "VALUE_OF_MINT_ASSET" -> true
  | _ -> false

let is_value_of_output_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET" -> true
  | _ -> false

let is_value_of_input_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET" -> true
  | _ -> false

let is_indexed_value_asset_function_name name =
  is_value_of_output_asset_function_name name
  || is_value_of_input_asset_function_name name

let indexed_value_asset_label name =
  if is_value_of_input_asset_function_name name then "input" else "output"

let is_value_spent_of_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-SPENT-OF-ASSET" | "VALUE_SPENT_OF_ASSET" -> true
  | _ -> false

let is_value_paid_to_pubkey_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-PAID-TO-PUBKEY" | "VALUE_PAID_TO_PUBKEY" -> true
  | _ -> false

let is_count_signatures_in_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-SIGNATURES-IN" | "COUNT_SIGNATURES_IN" -> true
  | _ -> false

let rec count_signature_pairs_of_args = function
  | [] -> Some []
  | present :: signer :: rest ->
      Option.map
        (fun pairs -> (present, signer) :: pairs)
        (count_signature_pairs_of_args rest)
  | _ -> None

let is_value_asset_function_name name =
  is_value_of_mint_asset_function_name name
  || is_value_of_output_asset_function_name name
  || is_value_of_input_asset_function_name name
  || is_value_spent_of_asset_function_name name

let is_sum_input_value_at_script_function_name name =
  match String.uppercase_ascii name with
  | "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM_INPUT_VALUE_AT_SCRIPT" -> true
  | _ -> false

let is_sum_output_value_at_script_function_name name =
  match String.uppercase_ascii name with
  | "SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM_OUTPUT_VALUE_AT_SCRIPT" -> true
  | _ -> false

let is_sum_value_at_script_function_name name =
  is_sum_input_value_at_script_function_name name
  || is_sum_output_value_at_script_function_name name

let is_sum_output_value_at_address_function_name name =
  match String.uppercase_ascii name with
  | "SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM_OUTPUT_VALUE_AT_ADDRESS" ->
      true
  | _ -> false

let is_sum_input_value_at_address_function_name name =
  match String.uppercase_ascii name with
  | "SUM-INPUT-VALUE-AT-ADDRESS" | "SUM_INPUT_VALUE_AT_ADDRESS" ->
      true
  | _ -> false

let is_count_tx_inputs_at_script_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-INPUTS-AT-SCRIPT" | "COUNT_TX_INPUTS_AT_SCRIPT" -> true
  | _ -> false

let is_count_tx_outputs_at_script_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-OUTPUTS-AT-SCRIPT" | "COUNT_TX_OUTPUTS_AT_SCRIPT" -> true
  | _ -> false

let is_count_tx_at_script_function_name name =
  is_count_tx_inputs_at_script_function_name name
  || is_count_tx_outputs_at_script_function_name name

let is_count_tx_outputs_at_address_lovelace_at_least_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
  | "COUNT_TX_OUTPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST" ->
      true
  | _ -> false

let is_count_tx_inputs_at_address_lovelace_at_least_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
  | "COUNT_TX_INPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST" ->
      true
  | _ -> false

let is_bytestring_to_integer_function_name name =
  match String.uppercase_ascii name with
  | "BYTESTRING-TO-INTEGER" | "BYTESTRING_TO_INTEGER"
  | "BYTES-TO-INTEGER" | "BYTES_TO_INTEGER" ->
      true
  | _ -> false

let is_integer_to_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "INTEGER-TO-BYTESTRING" | "INTEGER_TO_BYTESTRING"
  | "INTEGER-TO-BYTES" | "INTEGER_TO_BYTES" ->
      true
  | _ -> false

let is_replicate_byte_function_name name =
  match String.uppercase_ascii name with
  | "REPLICATE-BYTE" | "REPLICATE_BYTE" -> true
  | _ -> false

let lean_binary_bitwise_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "AND-BYTESTRING" | "AND_BYTESTRING" | "AND-BYTES" | "AND_BYTES" ->
      Some "andByteString"
  | "OR-BYTESTRING" | "OR_BYTESTRING" | "OR-BYTES" | "OR_BYTES" ->
      Some "orByteString"
  | "XOR-BYTESTRING" | "XOR_BYTESTRING" | "XOR-BYTES" | "XOR_BYTES" ->
      Some "xorByteString"
  | _ -> None

let is_complement_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "COMPLEMENT-BYTESTRING" | "COMPLEMENT_BYTESTRING"
  | "COMPLEMENT-BYTES" | "COMPLEMENT_BYTES" ->
      true
  | _ -> false

let lean_integer_shift_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "SHIFT-BYTESTRING" | "SHIFT_BYTESTRING"
  | "SHIFT-BYTES" | "SHIFT_BYTES" ->
      Some "shiftByteString"
  | "ROTATE-BYTESTRING" | "ROTATE_BYTESTRING"
  | "ROTATE-BYTES" | "ROTATE_BYTES" ->
      Some "rotateByteString"
  | _ -> None

let is_write_bit_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "WRITE-BIT-BYTESTRING" | "WRITE_BIT_BYTESTRING"
  | "WRITE-BIT-BYTES" | "WRITE_BIT_BYTES" ->
      true
  | _ -> false

let is_test_bit_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "TEST-BIT-BYTESTRING" | "TEST_BIT_BYTESTRING"
  | "TEST-BIT-BYTES" | "TEST_BIT_BYTES" ->
      true
  | _ -> false

let lean_bool_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "EQ-BYTESTRING" | "EQ_BYTESTRING"
  | "EQUALS-BYTESTRING" | "EQUALS_BYTESTRING"
  | "EQ-BYTES" | "EQ_BYTES"
  | "EQUALS-BYTES" | "EQUALS_BYTES" ->
      Some "equalsByteString"
  | "LT-BYTESTRING" | "LT_BYTESTRING"
  | "LESS-THAN-BYTESTRING" | "LESS_THAN_BYTESTRING"
  | "LT-BYTES" | "LT_BYTES"
  | "LESS-THAN-BYTES" | "LESS_THAN_BYTES" ->
      Some "lessThanByteString"
  | "LE-BYTESTRING" | "LE_BYTESTRING"
  | "LESS-THAN-EQUALS-BYTESTRING"
  | "LESS_THAN_EQUALS_BYTESTRING"
  | "LESS-THAN-OR-EQUAL-BYTESTRING"
  | "LESS_THAN_OR_EQUAL_BYTESTRING"
  | "LESS-THAN-EQUAL-BYTESTRING"
  | "LESS_THAN_EQUAL_BYTESTRING"
  | "LE-BYTES" | "LE_BYTES"
  | "LESS-THAN-EQUALS-BYTES"
  | "LESS_THAN_EQUALS_BYTES"
  | "LESS-THAN-OR-EQUAL-BYTES"
  | "LESS_THAN_OR_EQUAL_BYTES"
  | "LESS-THAN-EQUAL-BYTES"
  | "LESS_THAN_EQUAL_BYTES" ->
      Some "lessThanEqualsByteString"
  | _ -> None

let lean_bool_integer_function_name name =
  match String.uppercase_ascii name with
  | "EQ-INTEGER" | "EQ_INTEGER"
  | "EQUALS-INTEGER" | "EQUALS_INTEGER" ->
      Some `Equals
  | "LT-INTEGER" | "LT_INTEGER"
  | "LESS-THAN-INTEGER" | "LESS_THAN_INTEGER" ->
      Some `LessThan
  | "LE-INTEGER" | "LE_INTEGER"
  | "LESS-THAN-EQUALS-INTEGER"
  | "LESS_THAN_EQUALS_INTEGER"
  | "LESS-THAN-OR-EQUAL-INTEGER"
  | "LESS_THAN_OR_EQUAL_INTEGER"
  | "LESS-THAN-EQUAL-INTEGER"
  | "LESS_THAN_EQUAL_INTEGER" ->
      Some `LessThanEquals
  | _ -> None

let lean_bool_data_function_name name =
  match String.uppercase_ascii name with
  | "EQ-DATA" | "EQ_DATA"
  | "EQUALS-DATA" | "EQUALS_DATA"
  | "DATA-EQUALS" | "DATA_EQUALS" ->
      Some "equalsData"
  | _ -> None

let lean_signature_bool_function_name name =
  match String.uppercase_ascii name with
  | "VERIFY-ED25519" | "VERIFY_ED25519"
  | "VERIFY-ED25519-SIGNATURE" | "VERIFY_ED25519_SIGNATURE" ->
      Some "PlutusCore.Crypto.Ed25519.verifyEd25519Signature"
  | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
  | "VERIFY_ECDSA_SECP256K1_SIGNATURE" ->
      Some "PlutusCore.Crypto.Secp256k1.verifyEcdsaSecp256k1Signature"
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE"
  | "VERIFY_SCHNORR_SECP256K1_SIGNATURE" ->
      Some "PlutusCore.Crypto.Secp256k1.verifySchnorrSecp256k1Signature"
  | _ -> None

let is_bls_g1_uncompress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-UNCOMPRESS" | "BLS12_381_G1_UNCOMPRESS" -> true
  | _ -> false

let is_bls_g1_compress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-COMPRESS" | "BLS12_381_G1_COMPRESS" -> true
  | _ -> false

let is_bls_g1_hash_to_group_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-HASHTOGROUP" | "BLS12_381_G1_HASHTOGROUP" -> true
  | _ -> false

let is_bls_g1_add_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-ADD" | "BLS12_381_G1_ADD" -> true
  | _ -> false

let is_bls_g1_neg_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-NEG" | "BLS12_381_G1_NEG" -> true
  | _ -> false

let is_bls_g1_scalar_mul_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-SCALARMUL" | "BLS12_381_G1_SCALARMUL" -> true
  | _ -> false

let is_bls_g1_equal_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-EQUAL" | "BLS12_381_G1_EQUAL" -> true
  | _ -> false

let is_bls_g2_uncompress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-UNCOMPRESS" | "BLS12_381_G2_UNCOMPRESS" -> true
  | _ -> false

let is_bls_g2_compress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-COMPRESS" | "BLS12_381_G2_COMPRESS" -> true
  | _ -> false

let is_bls_g2_hash_to_group_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-HASHTOGROUP" | "BLS12_381_G2_HASHTOGROUP" -> true
  | _ -> false

let is_bls_g2_add_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-ADD" | "BLS12_381_G2_ADD" -> true
  | _ -> false

let is_bls_g2_neg_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-NEG" | "BLS12_381_G2_NEG" -> true
  | _ -> false

let is_bls_g2_scalar_mul_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-SCALARMUL" | "BLS12_381_G2_SCALARMUL" -> true
  | _ -> false

let is_bls_g2_equal_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-EQUAL" | "BLS12_381_G2_EQUAL" -> true
  | _ -> false

let is_bls_miller_loop_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-MILLERLOOP" | "BLS12_381_MILLERLOOP" -> true
  | _ -> false

let is_bls_mul_ml_result_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-MULMLRESULT" | "BLS12_381_MULMLRESULT" -> true
  | _ -> false

let is_bls_final_verify_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-FINALVERIFY" | "BLS12_381_FINALVERIFY" -> true
  | _ -> false

let is_bls_bool_function_name name =
  is_bls_g1_equal_function_name name
  || is_bls_g2_equal_function_name name
  || is_bls_final_verify_function_name name

let is_data_constr_tag_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-TAG" | "DATA_CONSTR_TAG" -> true
  | _ -> false

let is_data_constr_field_data_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-FIELD-DATA" | "DATA_CONSTR_FIELD_DATA" -> true
  | _ -> false

let is_data_constr_field_int_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-FIELD-INT" | "DATA_CONSTR_FIELD_INT" -> true
  | _ -> false

let is_data_constr_field_bytes_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-FIELD-BYTES" | "DATA_CONSTR_FIELD_BYTES" -> true
  | _ -> false

let show_blaster_parameter_kind = function
  | BlasterParameterPubKeyHash -> "PUBKEY-HASH"
  | BlasterParameterBytes -> "BYTESTRING"
  | BlasterParameterTokenName -> "TOKEN-NAME"
  | BlasterParameterInteger -> "INTEGER"
  | BlasterParameterData -> "DATA"
  | BlasterParameterAddress -> "ADDRESS"
  | BlasterParameterScriptHash -> "SCRIPT-HASH"
  | BlasterParameterDatumHash -> "DATUM-HASH"
  | BlasterParameterTxOutRef -> "UTXO-REFERENCE"

let lean_type_of_blaster_parameter_kind = function
  | BlasterParameterPubKeyHash -> "PubKeyHash"
  | BlasterParameterBytes -> "CurrencySymbol"
  | BlasterParameterTokenName -> "TokenName"
  | BlasterParameterInteger -> "Integer"
  | BlasterParameterData -> "Data"
  | BlasterParameterAddress -> "Data"
  | BlasterParameterScriptHash -> "ScriptHash"
  | BlasterParameterDatumHash -> "DatumHash"
  | BlasterParameterTxOutRef -> "TxOutRef"

let external_parameter_placeholder_name parameter =
  let operand = OpIdentifier parameter.blaster_parameter_name in
  match parameter.blaster_parameter_kind with
  | BlasterParameterPubKeyHash -> placeholder_pubkey_operand_name operand
  | BlasterParameterBytes -> placeholder_bytes_operand_name operand
  | BlasterParameterTokenName -> placeholder_token_name_operand_name operand
  | BlasterParameterInteger -> placeholder_integer_operand_name operand
  | BlasterParameterData -> placeholder_data_operand_name operand
  | BlasterParameterAddress -> placeholder_data_operand_name operand
  | BlasterParameterScriptHash -> placeholder_script_hash_operand_name operand
  | BlasterParameterDatumHash -> placeholder_datum_hash_operand_name operand
  | BlasterParameterTxOutRef -> placeholder_utxo_operand_name operand

let blaster_theorem_parameters program =
  program.verification.node.blaster_theorems
  |> List.concat_map (fun theorem -> theorem.node.theorem_parameters)

let external_parameter_kind_of_operand program = function
  | OpIdentifier id ->
      blaster_theorem_parameters program
      |> List.find_map (fun parameter ->
           if String.uppercase_ascii parameter.blaster_parameter_name =
              String.uppercase_ascii id then
             Some parameter.blaster_parameter_kind
           else
             None)
  | _ -> None

let external_parameter_kind_of_theorem theorem = function
  | OpIdentifier id ->
      theorem.theorem_parameters
      |> List.find_map (fun parameter ->
           if String.uppercase_ascii parameter.blaster_parameter_name =
              String.uppercase_ascii id then
             Some parameter.blaster_parameter_kind
           else
             None)
  | _ -> None

let fail_external_parameter_type ~operand ~expected actual =
  failwith
    (Printf.sprintf
       "Blaster theorem parameter %s is declared USAGE %s, but is used as %s"
       (show_operand operand)
       (show_blaster_parameter_kind actual)
       expected)

let lean_integer_operand operand =
  match operand with
  | OpInteger n -> string_of_int n
  | _ -> placeholder_integer_operand_name operand ^ " ctx"

let lean_bytes_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpIdentifier _ when current_policy_id_operand operand ->
      Printf.sprintf
        "(match ownCurrencySymbol ctx with | some cs => cs | none => %s)"
        (lean_string "")
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | _ -> placeholder_bytes_operand_name operand ^ " ctx"

let lean_raw_bytes_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | _ -> Printf.sprintf "(%s ctx).data" (placeholder_bytes_operand_name operand)

let lean_token_name_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as TokenName, but integer literals are not token names"
           (show_operand operand))
  | _ -> placeholder_token_name_operand_name operand ^ " ctx"

let is_empty_literal_operand = function
  | OpLiteral "" -> true
  | _ -> false

let lean_data_operand operand =
  match operand with
  | OpLiteral s -> "Data.B " ^ lean_string s
  | OpInteger n -> "Data.I " ^ string_of_int n
  | _ -> placeholder_data_operand_name operand ^ " ctx"

let lean_contextual_function_body expr =
  if string_contains ~needle:"ctx" expr then expr
  else "let _ctx := ctx\n  " ^ expr

let lean_data_constr_field_data_expr name args =
  match is_data_constr_field_data_function_name name, args with
  | true, [data_arg; OpInteger index] when index >= 0 ->
      (* WO-D2b: cabolDataConstrFieldData is Option-totalled (no
         Constr-0/[] default); the typed Data position carries an explicit
         some/none channel with the historical typed guard arm. *)
      Printf.sprintf
        "(match cabolDataConstrFieldData (%s) %d with\n   | some value => value\n   | none => Data.Constr 0 [])"
        (lean_data_operand data_arg)
        index
  | true, [_; OpInteger _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be non-negative when used as a Data theorem operand"
           name)
  | true, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as a Data theorem operand"
           name)
  | true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a Data theorem operand"
           name)
  | false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

let lean_data_constr_field_bytes_expr name args =
  match is_data_constr_field_bytes_function_name name, args with
  | true, [data_arg; OpInteger index] when index >= 0 ->
      (* WO-D2b: cabolDataConstrFieldBytes is Option-totalled (no ""
         default); the typed CurrencySymbol position carries an explicit
         some/none channel with the historical typed guard arm. *)
      Printf.sprintf
        "(match cabolDataConstrFieldBytes (%s) %d with\n   | some value => value\n   | none => \"\")"
        (lean_data_operand data_arg)
        index
  | true, [_; OpInteger _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be non-negative when used as a byte-string theorem operand"
           name)
  | true, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as a byte-string theorem operand"
           name)
  | true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

let lean_bls_bind2 left_expr right_expr result_expr =
  Printf.sprintf
    "(match %s with\n   | Except.ok left =>\n     match %s with\n     | Except.ok right => Except.ok (%s)\n     | Except.error err => Except.error err\n   | Except.error err => Except.error err)"
    left_expr
    right_expr
    result_expr

let rec lean_byte_function_expr name args =
  if is_bls_g1_compress_function_name name then begin
    match args with
    | [arg] ->
        Printf.sprintf
          "(match %s with\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_compress value\n   | Except.error _ => \"\")"
          (lean_bls_g1_except_expr arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
             name)
  end else if is_bls_g2_compress_function_name name then begin
    match args with
    | [arg] ->
        Printf.sprintf
          "(match %s with\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_compress value\n   | Except.error _ => \"\")"
          (lean_bls_g2_except_expr arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
             name)
  end else
    match (lean_hash_function_name name,
           is_serialise_data_function_name name,
           is_append_bytestring_function_name name,
           is_slice_bytestring_function_name name,
           is_data_constr_field_bytes_function_name name,
           is_integer_to_bytestring_function_name name,
           is_cons_bytestring_function_name name,
           is_replicate_byte_function_name name,
           lean_binary_bitwise_bytestring_function_name name,
           is_complement_bytestring_function_name name,
           lean_integer_shift_bytestring_function_name name,
           is_write_bit_bytestring_function_name name,
           is_un_b_data_function_name name,
           args) with
  | Some lean_name, _, _, _, _, _, _, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "%s (%s)" lean_name (lean_bytes_operand arg)
  | Some _, _, _, _, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, true, _, _, _, _, _, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "cabolSerialiseData (%s)" (lean_data_operand arg)
  | None, true, _, _, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, false, true, _, _, _, _, _, _, _, _, _, _, [left; right] ->
      Printf.sprintf "appendByteString (%s) (%s)"
        (lean_bytes_operand left)
        (lean_bytes_operand right)
  | None, false, true, _, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, true, _, _, _, _, _, _, _, _,
    _, [start; length; bytes_arg] ->
      Printf.sprintf "sliceByteString (%s) (%s) (%s)"
        (lean_integer_operand start)
        (lean_integer_operand length)
        (lean_bytes_operand bytes_arg)
  | None, false, false, true, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, true, _, _, _, _, _, _, _, _, _ ->
      lean_data_constr_field_bytes_expr name args
  | None, false, false, false, false, true, _, _, _, _, _, _,
    _, [OpBool endian; size; value] ->
      Printf.sprintf
        "(match integerToByteString %s (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
        (if endian then "true" else "false")
        (lean_integer_operand size)
        (lean_integer_operand value)
  | None, false, false, false, false, true, _, _, _, _, _, _, _, [_; _; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s endianness argument must be TRUE or FALSE when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, true, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, true, _, _, _, _, _,
    _, [byte; bytes_arg] ->
      Printf.sprintf
        "(match consByteStringV2 (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
        (lean_integer_operand byte)
        (lean_bytes_operand bytes_arg)
  | None, false, false, false, false, false, true, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, true, _, _, _, _,
    _, [length; byte] ->
      Printf.sprintf
        "(match replicateByte (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
        (lean_integer_operand length)
        (lean_integer_operand byte)
  | None, false, false, false, false, false, false, true, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    Some lean_name, _, _, _, _, [OpBool extend; left; right] ->
      Printf.sprintf "%s %s (%s) (%s)"
        lean_name
        (if extend then "true" else "false")
        (lean_raw_bytes_operand left)
        (lean_raw_bytes_operand right)
  | None, false, false, false, false, false, false, false,
    Some _, _, _, _, _, [_; _; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s extension argument must be TRUE or FALSE when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    Some _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, true, _, _, _, [bytes_arg] ->
      Printf.sprintf "complementByteString (%s)"
        (lean_raw_bytes_operand bytes_arg)
  | None, false, false, false, false, false, false, false,
    None, true, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, Some lean_name, _, _, [bytes_arg; amount] ->
      Printf.sprintf "%s (%s) (%s)"
        lean_name
        (lean_raw_bytes_operand bytes_arg)
        (lean_integer_operand amount)
  | None, false, false, false, false, false, false, false,
    None, false, Some _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, true, _, [bytes_arg; index; OpBool value] ->
      Printf.sprintf
        "(match writeBits (%s) [%s] %s with\n   | .ok value => value\n   | .error _ => \"\")"
        (lean_raw_bytes_operand bytes_arg)
        (lean_integer_operand index)
        (if value then "true" else "false")
  | None, false, false, false, false, false, false, false,
    None, false, None, true, _, [_; _; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s value argument must be TRUE or FALSE when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, true, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, false, true, [arg] ->
      (* WO-D2b: cabolUnBData is Option-totalled (no "" default); the
         typed CurrencySymbol position carries an explicit some/none
         channel with the historical typed guard arm. *)
      Printf.sprintf
        "(match cabolUnBData (%s) with\n   | some value => value\n   | none => \"\")"
        (lean_data_operand arg)
  | None, false, false, false, false, false, false, false,
    None, false, None, false, true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, false, false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

and lean_bls_g1_except_expr operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g1_uncompress_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_uncompress (%s)"
        (lean_bytes_operand bytes_arg)
  | OpFunctionCall (name, [message; dst])
    when is_bls_g1_hash_to_group_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_hashToGroup (%s) (%s)"
        (lean_bytes_operand message)
        (lean_bytes_operand dst)
  | OpFunctionCall (name, [left; right])
    when is_bls_g1_add_function_name name ->
      lean_bls_bind2
        (lean_bls_g1_except_expr left)
        (lean_bls_g1_except_expr right)
        "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_add left right"
  | OpFunctionCall (name, [arg])
    when is_bls_g1_neg_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_neg value)\n   | Except.error err => Except.error err)"
        (lean_bls_g1_except_expr arg)
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g1_scalar_mul_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_scalarMul (%s) value)\n   | Except.error err => Except.error err)"
        (lean_bls_g1_except_expr point)
        (lean_integer_operand scalar)
  | OpFunctionCall (name, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not supported as a BLS12-381 G1 theorem operand"
           name)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a BLS12-381 G1 theorem operand, but only BLS12-381 G1 FUNCTION calls are supported"
           (show_operand operand))

and lean_bls_g2_except_expr operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g2_uncompress_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_uncompress (%s)"
        (lean_bytes_operand bytes_arg)
  | OpFunctionCall (name, [message; dst])
    when is_bls_g2_hash_to_group_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_hashToGroup (%s) (%s)"
        (lean_bytes_operand message)
        (lean_bytes_operand dst)
  | OpFunctionCall (name, [left; right])
    when is_bls_g2_add_function_name name ->
      lean_bls_bind2
        (lean_bls_g2_except_expr left)
        (lean_bls_g2_except_expr right)
        "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_add left right"
  | OpFunctionCall (name, [arg])
    when is_bls_g2_neg_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_neg value)\n   | Except.error err => Except.error err)"
        (lean_bls_g2_except_expr arg)
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g2_scalar_mul_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_scalarMul (%s) value)\n   | Except.error err => Except.error err)"
        (lean_bls_g2_except_expr point)
        (lean_integer_operand scalar)
  | OpFunctionCall (name, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not supported as a BLS12-381 G2 theorem operand"
           name)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a BLS12-381 G2 theorem operand, but only BLS12-381 G2 FUNCTION calls are supported"
           (show_operand operand))

and lean_bls_ml_except_expr operand =
  match operand with
  | OpFunctionCall (name, [g1; g2])
    when is_bls_miller_loop_function_name name ->
      lean_bls_bind2
        (lean_bls_g1_except_expr g1)
        (lean_bls_g2_except_expr g2)
        "PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_millerLoop left right"
  | OpFunctionCall (name, [left; right])
    when is_bls_mul_ml_result_function_name name ->
      lean_bls_bind2
        (lean_bls_ml_except_expr left)
        (lean_bls_ml_except_expr right)
        "PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_mulMlResult left right"
  | OpFunctionCall (name, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not supported as a BLS12-381 Miller-loop theorem operand"
           name)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a BLS12-381 Miller-loop theorem operand, but only BLS12-381 pairing FUNCTION calls are supported"
           (show_operand operand))

let lean_bls_bool_except_expr name args =
  if is_bls_g1_equal_function_name name then begin
    match args with
    | [left; right] ->
        lean_bls_bind2
          (lean_bls_g1_except_expr left)
          (lean_bls_g1_except_expr right)
          "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_equal left right"
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
             name)
  end else if is_bls_g2_equal_function_name name then begin
    match args with
    | [left; right] ->
        lean_bls_bind2
          (lean_bls_g2_except_expr left)
          (lean_bls_g2_except_expr right)
          "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_equal left right"
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
             name)
  end else if is_bls_final_verify_function_name name then begin
    match args with
    | [left; right] ->
        lean_bls_bind2
          (lean_bls_ml_except_expr left)
          (lean_bls_ml_except_expr right)
          "PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_finalVerify left right"
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
             name)
  end else
    failwith
      (Printf.sprintf
         "Blaster theorem FUNCTION %s is not yet supported as a boolean theorem predicate"
         name)

let lean_bool_function_prop_expr name args expected =
  if is_null_list_function_name name then
    match args with
    | [arg] ->
        let bool_expr =
          Printf.sprintf "cabolDataListNull (%s)" (lean_data_operand arg)
        in
        if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
        else Printf.sprintf "if %s then False else True" bool_expr
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a boolean theorem predicate"
             name)
  else
  match (is_test_bit_bytestring_function_name name,
         lean_bool_bytestring_function_name name,
         lean_bool_integer_function_name name,
         lean_bool_data_function_name name,
         lean_signature_bool_function_name name,
         is_bls_bool_function_name name,
         args) with
  | true, _, _, _, _, _, [bytes_arg; index] ->
      let bit_expr =
        Printf.sprintf "PlutusCore.Bitwise.readBit (%s) (%s)"
        (lean_raw_bytes_operand bytes_arg)
        (lean_integer_operand index)
      in
      if expected then
        Printf.sprintf
          "(match %s with\n   | .ok value => cabolBoolHolds value\n   | .error _ => False)"
          bit_expr
      else
        Printf.sprintf
          "(match %s with\n   | .ok value => if value then False else True\n   | .error _ => False)"
          bit_expr
  | true, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, Some lean_name, _, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "%s (%s) (%s)"
          lean_name
          (lean_bytes_operand left)
          (lean_bytes_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, Some _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, None, Some `Equals, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "cabolIntegerEquals (%s) (%s)"
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if expected then bool_expr else Printf.sprintf "Not (%s)" bool_expr
  | false, None, Some `LessThan, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "PlutusCore.Integer.lessThanInteger (%s) (%s)"
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, None, Some `LessThanEquals, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "PlutusCore.Integer.lessThanEqualsInteger (%s) (%s)"
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, None, Some _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, None, None, Some lean_name, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "%s (%s) (%s)"
          lean_name
          (lean_data_operand left)
          (lean_data_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, None, None, Some _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, None, None, None, Some lean_name, _, [public_key; message; signature] ->
      let signature_expr =
        Printf.sprintf "%s (%s) (%s) (%s)"
          lean_name
          (lean_bytes_operand public_key)
          (lean_bytes_operand message)
          (lean_bytes_operand signature)
      in
      if expected then
        Printf.sprintf
          "(match %s with\n   | .ok value => cabolBoolHolds value\n   | .error _ => False)"
          signature_expr
      else
        Printf.sprintf
          "(match %s with\n   | .ok value => if value then False else True\n   | .error _ => False)"
          signature_expr
  | false, None, None, None, Some _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a boolean theorem predicate"
           name)
  | false, None, None, None, None, true, _ ->
      let bls_expr = lean_bls_bool_except_expr name args in
      if expected then
        Printf.sprintf
          "(match %s with\n   | Except.ok value => cabolBoolHolds value\n   | Except.error _ => False)"
          bls_expr
      else
        Printf.sprintf
          "(match %s with\n   | Except.ok value => if value then False else True\n   | Except.error _ => False)"
          bls_expr
  | false, None, None, None, None, false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported as a boolean theorem predicate"
           name)

let lean_selected_address_data kind hash =
  let credential_tag =
    match kind with
    | SelectKeyAddress -> 0
    | SelectScriptAddress -> 1
  in
  Printf.sprintf
    "Data.Constr 0 [Data.Constr %d [Data.B %s], Data.Constr 1 []]"
    credential_tag
    (lean_bytes_from_hex hash)

let selected_utxo_operand_name program = function
  | OpIdentifier id when Option.is_some (find_selected_utxo program id) ->
      Some ("cabolUtxoRef_" ^ lower_lean_name id)
  | _ -> None

let selected_script_hash_operand_name program = function
  | OpIdentifier id when Option.is_some (find_selected_script_hash program id) ->
      Some ("cabolScriptHash_" ^ lower_lean_name id)
  | _ -> None

let selected_key_hash_operand_name program = function
  | OpIdentifier id when Option.is_some (find_selected_key_hash program id) ->
      Some (placeholder_pubkey_name id)
  | _ -> None

let selected_byte_constant_operand_name program = function
  | OpIdentifier id
    when Option.is_some (find_selected_byte_constant program id) ->
      Some ("cabolBytes_" ^ lower_lean_name id)
  | _ -> None

let selected_asset_name_operand_name program = function
  | OpIdentifier id ->
      (match find_selected_byte_constant program id with
       | Some (_, SelectAssetName, _) ->
           Some ("cabolTokenName_" ^ lower_lean_name id)
       | _ -> None)
  | _ -> None

let selected_datum_hash_operand_name program = function
  | OpIdentifier id ->
      (match find_selected_byte_constant program id with
       | Some (_, SelectDatumHash, _) ->
           Some ("cabolDatumHash_" ^ lower_lean_name id)
       | _ -> None)
  | _ -> None

let lean_pubkey_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as PubKeyHash, but integer literals are not public key hashes"
           (show_operand operand))
  | _ -> placeholder_pubkey_operand_name operand ^ " ctx"

let lean_script_hash_operand program operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as ScriptHash, but integer literals are not bytes"
           (show_operand operand))
  | _ ->
      (match selected_script_hash_operand_name program operand with
       | Some name -> name
       | None -> "(" ^ placeholder_script_hash_operand_name operand ^ " ctx)")

let lean_datum_hash_operand program operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as DatumHash, but integer literals are not datum hashes"
           (show_operand operand))
  | _ ->
      (match selected_datum_hash_operand_name program operand with
       | Some name -> name
       | None -> placeholder_datum_hash_operand_name operand ^ " ctx")

let lean_utxo_operand program operand =
  match selected_utxo_operand_name program operand with
  | Some name -> name
  | None -> "(" ^ placeholder_utxo_operand_name operand ^ " ctx)"

let lean_integer_function_expr program name args =
  if is_indexed_value_asset_function_name name then begin
    match args with
    | [OpInteger index; policy_id; asset_name] when index >= 0 ->
        let policy_expr = lean_bytes_operand policy_id in
        let name_expr = lean_token_name_operand asset_name in
        if is_value_of_input_asset_function_name name then
          Printf.sprintf
            "(match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n   | some input => cabolAssetQuantityInValue (%s) (%s) input.txInInfoResolved.txOutValue\n   | none => 0)"
            index policy_expr name_expr
        else
          Printf.sprintf
            "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some output => cabolAssetQuantityInValue (%s) (%s) output.txOutValue\n   | none => 0)"
            index policy_expr name_expr
    | [OpInteger _; _; _] ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s %s index must be non-negative when used as an integer theorem operand"
             name (indexed_value_asset_label name))
    | [_; _; _] ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s %s index must be a non-negative integer literal when used as an integer theorem operand"
             name (indexed_value_asset_label name))
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_value_of_mint_asset_function_name name then begin
    match args with
    | [policy_id; asset_name] ->
        Printf.sprintf
          "cabolAssetQuantityInValue (%s) (%s) ctx.scriptContextTxInfo.txInfoMint"
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else if is_value_spent_of_asset_function_name name then begin
    match args with
    | [policy_id; asset_name] ->
        Printf.sprintf
          "cabolInputsAssetTotalQuantity (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else if is_value_paid_to_pubkey_function_name name then begin
    match args with
    | [pubkey_hash; policy_id; asset_name] ->
        Printf.sprintf
          "cabolOutputsAtPubKeyAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
          (lean_pubkey_operand pubkey_hash)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_count_signatures_in_function_name name then begin
    match count_signature_pairs_of_args args with
    | Some (_ :: _ as pairs) ->
        let pair_exprs =
          pairs
          |> List.map (fun (present, signer) ->
               Printf.sprintf "(%s, %s)"
                 (lean_integer_operand present)
                 (lean_pubkey_operand signer))
          |> String.concat ", "
        in
        Printf.sprintf
          "cabolCountSignaturesIn [%s] ctx.scriptContextTxInfo"
          pair_exprs
    | Some [] ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects at least one present-flag/signer pair when used as an integer theorem operand"
             name)
    | None ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects an even number of arguments when used as an integer theorem operand"
             name)
  end else if is_count_tx_at_script_function_name name then begin
    match args with
    | [script_hash] ->
        let helper, list_expr =
          if is_count_tx_inputs_at_script_function_name name then
            match inputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf "cabolInputsAtScriptHashCountBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoInputs")
            | None ->
                ("cabolInputsAtScriptHashCount",
                 "ctx.scriptContextTxInfo.txInfoInputs")
          else
            match outputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf "cabolOutputsAtScriptHashCountBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoOutputs")
            | None ->
                ("cabolOutputsAtScriptHashCount",
                 "ctx.scriptContextTxInfo.txInfoOutputs")
        in
        Printf.sprintf "%s %s %s"
          helper
          (lean_script_hash_operand program script_hash)
          list_expr
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
             name)
  end else if is_sum_value_at_script_function_name name then begin
    match args with
    | [script_hash; policy_id; asset_name] ->
        let helper, list_expr =
          if is_sum_input_value_at_script_function_name name then
            match inputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf
                   "cabolInputsAtScriptHashAssetTotalQuantityBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoInputs")
            | None ->
                ("cabolInputsAtScriptHashAssetTotalQuantity",
                 "ctx.scriptContextTxInfo.txInfoInputs")
          else
            match outputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf
                   "cabolOutputsAtScriptHashAssetTotalQuantityBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoOutputs")
            | None ->
                ("cabolOutputsAtScriptHashAssetTotalQuantity",
                 "ctx.scriptContextTxInfo.txInfoOutputs")
        in
        Printf.sprintf "%s %s (%s) (%s) %s"
          helper
          (lean_script_hash_operand program script_hash)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
          list_expr
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_sum_output_value_at_address_function_name name then begin
    match args with
    | [address; policy_id; asset_name] ->
        Printf.sprintf
          "cabolOutputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
          (lean_data_operand address)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_sum_input_value_at_address_function_name name then begin
    match args with
    | [address; policy_id; asset_name] ->
        Printf.sprintf
          "cabolInputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
          (lean_data_operand address)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_count_tx_outputs_at_address_lovelace_at_least_function_name name then begin
    match args with
    | [address; minimum] ->
        (match outputs_occurs_bound program with
         | Some limit ->
             Printf.sprintf
               "cabolOutputsAtAddressLovelaceAtLeastCountBounded %d (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
               limit
               (lean_data_operand address)
               (lean_integer_operand minimum)
         | None ->
             Printf.sprintf
               "cabolOutputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
               (lean_data_operand address)
               (lean_integer_operand minimum))
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else if is_count_tx_inputs_at_address_lovelace_at_least_function_name name then begin
    match args with
    | [address; minimum] ->
        (match inputs_occurs_bound program with
         | Some limit ->
             Printf.sprintf
               "cabolInputsAtAddressLovelaceAtLeastCountBounded %d (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
               limit
               (lean_data_operand address)
               (lean_integer_operand minimum)
         | None ->
             Printf.sprintf
               "cabolInputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
               (lean_data_operand address)
               (lean_integer_operand minimum))
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else
  match (is_data_constr_tag_function_name name,
         is_data_constr_field_int_function_name name,
         is_length_bytestring_function_name name,
         is_bytestring_to_integer_function_name name,
         is_index_bytestring_function_name name,
         is_tx_valid_from_function_name name,
         is_tx_valid_to_function_name name,
         lean_binary_integer_function_name name,
         is_un_i_data_function_name name,
         args) with
  | true, _, _, _, _, _, _, _, _, [arg] ->
      (* WO-D2b: cabolDataConstrTag is Option-totalled (no 0 default); the
         typed Integer position carries an explicit some/none channel with
         the historical typed guard arm. *)
      Printf.sprintf
        "(match cabolDataConstrTag (%s) with\n   | some value => value\n   | none => 0)"
        (lean_data_operand arg)
  | true, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
           name)
  | false, true, _, _, _, _, _, _, _, [data_arg; OpInteger index]
    when index >= 0 ->
      (* WO-D2b: cabolDataConstrFieldInteger is Option-totalled (no 0
         default); the typed Integer position carries an explicit
         some/none channel with the historical typed guard arm. *)
      Printf.sprintf
        "(match cabolDataConstrFieldInteger (%s) %d with\n   | some value => value\n   | none => 0)"
        (lean_data_operand data_arg)
        index
  | false, true, _, _, _, _, _, _, _, [_; OpInteger _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be non-negative when used as an integer theorem operand"
           name)
  | false, true, _, _, _, _, _, _, _, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as an integer theorem operand"
           name)
  | false, true, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, true, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "lengthOfByteString (%s)" (lean_bytes_operand arg)
  | false, false, true, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
           name)
  | false, false, false, true, _, _, _, _, _, [OpBool endian; bytes_arg] ->
      Printf.sprintf "byteStringToInteger %s (%s)"
        (if endian then "true" else "false")
        (lean_raw_bytes_operand bytes_arg)
  | false, false, false, true, _, _, _, _, _, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s endianness argument must be TRUE or FALSE when used as an integer theorem operand"
           name)
  | false, false, false, true, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, true, _, _, _, _, [bytes_arg; index] ->
      (* WO-D2b: the out-of-range byte-index failure is preserved as
         `none` (no `.error _ => 0` substitution); the typed Integer
         position unwraps through an explicit some/none channel. *)
      Printf.sprintf
        "(match (match indexByteString (%s) (%s) with\n        | .ok value => some value\n        | .error _ => none) with\n   | some value => value\n   | none => 0)"
        (lean_bytes_operand bytes_arg)
        (lean_integer_operand index)
  | false, false, false, false, true, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, true, _, _, _, [] ->
      "(match cabolFiniteLowerBoundStartFromData ctx.scriptContextTxInfo.txInfoValidRange with\n   | some start => start\n   | none => 0)"
  | false, false, false, false, false, true, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 0 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, true, _, _, [] ->
      "(match cabolFiniteUpperBoundEndFromData ctx.scriptContextTxInfo.txInfoValidRange with\n   | some finish => finish\n   | none => 0)"
  | false, false, false, false, false, false, true, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 0 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, false, Some lean_name,
    _, [left; right] ->
      let expr =
        Printf.sprintf "%s (%s) (%s)"
          lean_name
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if binary_integer_function_returns_except name then
        (* WO-D2b: the divide-family failure (e.g. division by zero) is
           preserved as `none` (no `.error _ => 0` substitution); the
           typed Integer position unwraps through an explicit some/none
           channel. *)
        Printf.sprintf
          "(match (match %s with\n        | .ok value => some value\n        | .error _ => none) with\n   | some value => value\n   | none => 0)"
          expr
      else expr
  | false, false, false, false, false, false, false, Some _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, false, None, true, [arg] ->
      (* WO-D2b: cabolUnIData is Option-totalled (no 0 default); the typed
         Integer position carries an explicit some/none channel with the
         historical typed guard arm. *)
      Printf.sprintf
        "(match cabolUnIData (%s) with\n   | some value => value\n   | none => 0)"
        (lean_data_operand arg)
  | false, false, false, false, false, false, false, None, true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, false, None, false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

let is_byte_theorem_operand_function_name name =
  Option.is_some (lean_hash_function_name name)
  || is_serialise_data_function_name name
  || is_append_bytestring_function_name name
  || is_slice_bytestring_function_name name
  || is_data_constr_field_bytes_function_name name
  || is_integer_to_bytestring_function_name name
  || is_cons_bytestring_function_name name
  || is_replicate_byte_function_name name
  || Option.is_some (lean_binary_bitwise_bytestring_function_name name)
  || is_complement_bytestring_function_name name
  || Option.is_some (lean_integer_shift_bytestring_function_name name)
  || is_write_bit_bytestring_function_name name
  || is_bls_g1_compress_function_name name
  || is_bls_g2_compress_function_name name
  || is_un_b_data_function_name name

let is_integer_theorem_operand_function_name name =
  is_indexed_value_asset_function_name name
  || is_value_of_mint_asset_function_name name
  || is_value_spent_of_asset_function_name name
  || is_value_paid_to_pubkey_function_name name
  || is_count_signatures_in_function_name name
  || is_count_tx_at_script_function_name name
  || is_sum_value_at_script_function_name name
  || is_sum_output_value_at_address_function_name name
  || is_sum_input_value_at_address_function_name name
  || is_count_tx_outputs_at_address_lovelace_at_least_function_name name
  || is_count_tx_inputs_at_address_lovelace_at_least_function_name name
  || is_data_constr_tag_function_name name
  || is_data_constr_field_int_function_name name
  || is_length_bytestring_function_name name
  || is_bytestring_to_integer_function_name name
  || is_index_bytestring_function_name name
  || is_tx_valid_from_function_name name
  || is_tx_valid_to_function_name name
  || Option.is_some (lean_binary_integer_function_name name)
  || is_un_i_data_function_name name

let is_contextual_integer_function_name name =
  is_indexed_value_asset_function_name name
  || is_value_of_mint_asset_function_name name
  || is_value_spent_of_asset_function_name name
  || is_value_paid_to_pubkey_function_name name
  || is_count_signatures_in_function_name name
  || is_count_tx_at_script_function_name name
  || is_sum_value_at_script_function_name name
  || is_sum_output_value_at_address_function_name name
  || is_sum_input_value_at_address_function_name name
  || is_count_tx_outputs_at_address_lovelace_at_least_function_name name
  || is_count_tx_inputs_at_address_lovelace_at_least_function_name name

let rec is_late_integer_operand = function
  | OpFunctionCall (name, args) ->
      is_contextual_integer_function_name name
      || List.exists is_late_integer_operand args
  | _ -> false

let rec is_integer_dependent_byte_operand = function
  | OpFunctionCall (name, args) ->
      is_integer_to_bytestring_function_name name
      || is_slice_bytestring_function_name name
      || is_cons_bytestring_function_name name
      || is_replicate_byte_function_name name
      || Option.is_some (lean_integer_shift_bytestring_function_name name)
      || is_write_bit_bytestring_function_name name
      || is_bls_g1_scalar_mul_function_name name
      || is_bls_g2_scalar_mul_function_name name
      || List.exists is_integer_dependent_operand args
  | _ -> false

and is_integer_dependent_operand = function
  | OpFunctionCall (name, _) when is_integer_theorem_operand_function_name name ->
      true
  | OpFunctionCall (name, _) as operand
    when is_byte_theorem_operand_function_name name ->
      is_integer_dependent_byte_operand operand
  | OpFunctionCall (name, args)
    when is_data_constr_field_data_function_name name
      || is_bls_g1_uncompress_function_name name
      || is_bls_g1_hash_to_group_function_name name
      || is_bls_g1_add_function_name name
      || is_bls_g1_neg_function_name name
      || is_bls_g1_scalar_mul_function_name name
      || is_bls_g2_uncompress_function_name name
      || is_bls_g2_hash_to_group_function_name name
      || is_bls_g2_add_function_name name
      || is_bls_g2_neg_function_name name
      || is_bls_g2_scalar_mul_function_name name
      || is_bls_miller_loop_function_name name
      || is_bls_mul_ml_result_function_name name ->
      List.exists is_integer_dependent_operand args
  | _ -> false

let lean_data_function_expr program name args =
  if is_i_data_function_name name then
    match args with
    | [arg] -> Printf.sprintf "Data.I (%s)" (lean_integer_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_b_data_function_name name then
    match args with
    | [arg] -> Printf.sprintf "Data.B (%s)" (lean_bytes_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_list_data_function_name name then
    Printf.sprintf "Data.List [%s]"
      (String.concat ", " (List.map lean_data_operand args))
  else if is_constr_data_function_name name then
    match args with
    | [tag; fields] ->
        (* WO-D2b: cabolDataListFields is Option-totalled (no empty-list
           default); the typed List Data position carries an explicit
           some/none channel with the historical typed guard arm. *)
        Printf.sprintf
          "Data.Constr (%s) (match cabolDataListFields (%s) with\n   | some fields => fields\n   | none => [])"
          (lean_integer_operand tag)
          (lean_data_operand fields)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a Data theorem operand"
             name)
  else if is_head_list_function_name name then
    match args with
    | [arg] ->
        (* WO-D2b: cabolDataListHead is Option-totalled (no Constr-0
           default); the typed Data position carries an explicit some/none
           channel with the historical typed guard arm. *)
        Printf.sprintf
          "(match cabolDataListHead (%s) with\n   | some value => value\n   | none => Data.Constr 0 [])"
          (lean_data_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_tail_list_function_name name then
    match args with
    | [arg] ->
        (* WO-D2b (Muse G3 P2-1): cabolDataListTail is Option-totalled on
           non-empty lists only — tail of an empty list is none, matching
           the CEK `tailList []` failure; the typed Data position carries
           an explicit some/none channel with the historical typed guard
           arm. *)
        Printf.sprintf
          "(match cabolDataListTail (%s) with\n   | some value => value\n   | none => Data.Constr 0 [])"
          (lean_data_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_data_constr_field_data_function_name name then
    lean_data_constr_field_data_expr name args
  else if is_byte_theorem_operand_function_name name then
    Printf.sprintf "Data.B (%s)" (lean_byte_function_expr name args)
  else if is_integer_theorem_operand_function_name name then
    Printf.sprintf "Data.I (%s)"
      (lean_contextual_function_body
         (lean_integer_function_expr program name args))
  else
    failwith
      (Printf.sprintf
         "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
         name)

let integer_placeholders_of_operand operand =
  match operand with
  | OpInteger _ -> []
  | _ -> [operand]

let count_expectation_operand = function
  | BlasterCountExactly expected
  | BlasterCountAtLeast expected -> expected

let integer_placeholders_of_count_expectation expectation =
  integer_placeholders_of_operand (count_expectation_operand expectation)

let bytes_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpIdentifier _ when current_policy_id_operand operand -> [operand]
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | OpFunctionCall _ -> [operand]
  | _ -> [operand]
let pubkey_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as PubKeyHash, but integer literals are not public key hashes"
           (show_operand operand))
  | _ -> [operand]

let token_name_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as TokenName, but integer literals are not token names"
           (show_operand operand))
  | _ -> [operand]

let rec data_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ | OpInteger _ -> []
  | OpFunctionCall (name, [data_arg; OpInteger _])
    when is_data_constr_field_data_function_name name ->
      data_placeholders_of_operand data_arg @ [operand]
  | OpFunctionCall (name, [_])
    when is_i_data_function_name name || is_b_data_function_name name ->
      [operand]
  | _ -> [operand]

let rec bls_g1_placeholders_of_operand operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g1_uncompress_function_name name ->
      (bytes_placeholders_of_operand bytes_arg, [])
  | OpFunctionCall (name, [message; dst])
    when is_bls_g1_hash_to_group_function_name name ->
      (bytes_placeholders_of_operand message
       @ bytes_placeholders_of_operand dst,
       [])
  | OpFunctionCall (name, [left; right])
    when is_bls_g1_add_function_name name ->
      let left_bytes, left_ints = bls_g1_placeholders_of_operand left in
      let right_bytes, right_ints = bls_g1_placeholders_of_operand right in
      (left_bytes @ right_bytes, left_ints @ right_ints)
  | OpFunctionCall (name, [arg])
    when is_bls_g1_neg_function_name name ->
      bls_g1_placeholders_of_operand arg
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g1_scalar_mul_function_name name ->
      let bytes, ints = bls_g1_placeholders_of_operand point in
      (bytes, integer_placeholders_of_operand scalar @ ints)
  | _ -> ([], [])

and bls_g2_placeholders_of_operand operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g2_uncompress_function_name name ->
      (bytes_placeholders_of_operand bytes_arg, [])
  | OpFunctionCall (name, [message; dst])
    when is_bls_g2_hash_to_group_function_name name ->
      (bytes_placeholders_of_operand message
       @ bytes_placeholders_of_operand dst,
       [])
  | OpFunctionCall (name, [left; right])
    when is_bls_g2_add_function_name name ->
      let left_bytes, left_ints = bls_g2_placeholders_of_operand left in
      let right_bytes, right_ints = bls_g2_placeholders_of_operand right in
      (left_bytes @ right_bytes, left_ints @ right_ints)
  | OpFunctionCall (name, [arg])
    when is_bls_g2_neg_function_name name ->
      bls_g2_placeholders_of_operand arg
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g2_scalar_mul_function_name name ->
      let bytes, ints = bls_g2_placeholders_of_operand point in
      (bytes, integer_placeholders_of_operand scalar @ ints)
  | _ -> ([], [])

and bls_ml_placeholders_of_operand operand =
  match operand with
  | OpFunctionCall (name, [g1; g2])
    when is_bls_miller_loop_function_name name ->
      let g1_bytes, g1_ints = bls_g1_placeholders_of_operand g1 in
      let g2_bytes, g2_ints = bls_g2_placeholders_of_operand g2 in
      (g1_bytes @ g2_bytes, g1_ints @ g2_ints)
  | OpFunctionCall (name, [left; right])
    when is_bls_mul_ml_result_function_name name ->
      let left_bytes, left_ints = bls_ml_placeholders_of_operand left in
      let right_bytes, right_ints = bls_ml_placeholders_of_operand right in
      (left_bytes @ right_bytes, left_ints @ right_ints)
  | _ -> ([], [])

let bls_bool_placeholders_of_function name args =
  if is_bls_g1_equal_function_name name then begin
    match args with
    | [left; right] ->
        let left_bytes, left_ints = bls_g1_placeholders_of_operand left in
        let right_bytes, right_ints = bls_g1_placeholders_of_operand right in
        (left_bytes @ right_bytes, left_ints @ right_ints)
    | _ -> ([], [])
  end else if is_bls_g2_equal_function_name name then begin
    match args with
    | [left; right] ->
        let left_bytes, left_ints = bls_g2_placeholders_of_operand left in
        let right_bytes, right_ints = bls_g2_placeholders_of_operand right in
        (left_bytes @ right_bytes, left_ints @ right_ints)
    | _ -> ([], [])
  end else if is_bls_final_verify_function_name name then begin
    match args with
    | [left; right] ->
        let left_bytes, left_ints = bls_ml_placeholders_of_operand left in
        let right_bytes, right_ints = bls_ml_placeholders_of_operand right in
        (left_bytes @ right_bytes, left_ints @ right_ints)
    | _ -> ([], [])
  end else
    ([], [])

let script_hash_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as ScriptHash, but integer literals are not bytes"
           (show_operand operand))
  | OpFunctionCall _ -> [operand]
  | _ -> [operand]

let datum_hash_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as DatumHash, but integer literals are not datum hashes"
           (show_operand operand))
  | OpFunctionCall _ -> [operand]
  | _ -> [operand]
