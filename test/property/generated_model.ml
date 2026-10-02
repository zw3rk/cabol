(* Typed generated-property model skeleton.
 *
 * This module deliberately does not render CABOL source. It captures the
 * target/backend/type/privacy/failure intent that future generators,
 * shrinkers, renderers, and replay files must preserve.
 *)

type model_id = string

type compiler_target =
  | Cardano_uplc_v3
  | Midnight_zkir_v1
  | Unsupported_target of { spelling : string; reason_code : string }

type backend_mode =
  | Compact_managed_zkir
  | Experimental_direct_handoff
  | Official_direct_zkir

type division_kind =
  | Identification_division
  | Environment_division
  | Data_division
  | Procedure_division
  | Verification_division

type section_kind =
  | Configuration_section
  | Working_storage_section
  | Ledger_storage_section
  | Witness_storage_section
  | Linkage_section
  | Property_testing_section

type source_spelling = {
  source_text : string;
  normalized_text : string;
}

type canonical_usage =
  | Usage_display
  | Usage_computational_x
  | Usage_octet_vector
  | Usage_zk_field_element
  | Usage_data

type semantic_domain =
  | Domain_integer
  | Domain_boolean
  | Domain_bytes
  | Domain_byte_vector
  | Domain_field
  | Domain_data
  | Domain_map
  | Domain_invalid_profile

type binary_operator =
  | Binary_add
  | Binary_subtract
  | Binary_multiply
  | Binary_divide

type privacy_role =
  | Source_only
  | Public_entry_input
  | Public_ledger_snapshot
  | Public_ledger_output
  | Private_witness_input
  | Local_scratch
  | Invalid_profile_fixture

type failure_phase =
  | Phase_source_only
  | Phase_compile
  | Phase_input_adapter
  | Phase_proof_setup
  | Phase_proof_output
  | Phase_contract_reject
  | Phase_verifier_reject
  | Phase_emitter_unsupported
  | Phase_artifact_lifecycle
  | Phase_external_tool

type expected_failure = {
  failure_id : model_id;
  phase : failure_phase;
  diagnostic_code : string;
  source_construct : string;
  private_data_must_be_redacted : bool;
}

type expected_outcome =
  | Expect_success of {
      outcome_id : model_id;
      return_value : string option;
      ledger_writes : string list;
    }
  | Expect_failure of expected_failure

type declaration = {
  declaration_id : model_id;
  source_name : string;
  compact_name : string;
  spelling : source_spelling;
  canonical_pic : string option;
  canonical_usage : canonical_usage;
  semantic_domain : semantic_domain;
  privacy_role : privacy_role;
  boundary_phase : failure_phase;
}

type expression =
  | Expr_integer of { expression_id : model_id; value : int }
  | Expr_boolean of { expression_id : model_id; value : bool }
  | Expr_bytes_hex of {
      expression_id : model_id;
      bytes_hex : string;
      semantic_domain : semantic_domain;
    }
  | Expr_variable of {
      expression_id : model_id;
      compact_name : string;
    }
  | Expr_length_of of {
      expression_id : model_id;
      receiver : expression;
      semantic_domain : semantic_domain;
    }
  | Expr_index_access of {
      expression_id : model_id;
      receiver : expression;
      index : expression;
      semantic_domain : semantic_domain;
    }
  | Expr_binary_operation of {
      expression_id : model_id;
      operator : binary_operator;
      left : expression;
      right : expression;
      semantic_domain : semantic_domain;
    }
  | Expr_intrinsic_call of {
      expression_id : model_id;
      spelling : source_spelling;
      intrinsic_name : string;
      arguments : expression list;
      semantic_domain : semantic_domain;
    }

type inspect_replacing_mode =
  | Inspect_replace_all
  | Inspect_replace_first
  | Inspect_replace_leading

type statement =
  | Stmt_assign of {
      statement_id : model_id;
      target : expression;
      source : expression;
      spelling : source_spelling;
    }
  | Stmt_string_delimited_by_size of {
      statement_id : model_id;
      target : expression;
      sources : expression list;
      spelling : source_spelling;
    }
  | Stmt_string_delimited_by_operand of {
      statement_id : model_id;
      target : expression;
      source : expression;
      delimiter : expression;
      pointer : expression option;
      spelling : source_spelling;
    }
  | Stmt_unstring_delimited_by_operand of {
      statement_id : model_id;
      source : expression;
      delimiter : expression;
      targets : expression list;
      pointer : expression option;
      spelling : source_spelling;
    }
  | Stmt_inspect_replacing of {
      statement_id : model_id;
      target : expression;
      mode : inspect_replacing_mode;
      search : expression;
      replacement : expression;
      spelling : source_spelling;
    }
  | Stmt_inspect_tallying of {
      statement_id : model_id;
      target : expression;
      counter : expression;
      search : expression;
      spelling : source_spelling;
    }
  | Stmt_call of {
      statement_id : model_id;
      target_name : string;
      arguments : expression list;
      returning : expression option;
      spelling : source_spelling;
    }
  | Stmt_disclose of {
      statement_id : model_id;
      source : expression;
      target : expression;
      spelling : source_spelling;
    }
  | Stmt_if of {
      statement_id : model_id;
      condition : expression;
      then_statements : statement list;
      else_statements : statement list;
      spelling : source_spelling;
    }
  | Stmt_reject of {
      statement_id : model_id;
      failure : expected_failure;
      spelling : source_spelling;
    }
  | Stmt_return of {
      statement_id : model_id;
      value : expression;
      spelling : source_spelling;
    }
  | Stmt_exit_circuit of { statement_id : model_id }
  | Stmt_goback of { statement_id : model_id }

type entry_point = {
  entry_id : model_id;
  source_name : string;
  compact_name : string;
  public_arguments : declaration list;
  statements : statement list;
  expected_outcome : expected_outcome;
}

type section = {
  section_id : model_id;
  section_kind : section_kind;
  declarations : declaration list;
  entries : entry_point list;
}

type division = {
  division_id : model_id;
  division_kind : division_kind;
  sections : section list;
}

type scenario_value =
  | Scenario_integer of { value_id : model_id; value : int }
  | Scenario_integer_text of {
      value_id : model_id;
      integer_text : string;
    }
  | Scenario_boolean of { value_id : model_id; value : bool }
  | Scenario_field_integer_text of {
      value_id : model_id;
      integer_text : string;
    }
  | Scenario_bytes_hex of {
      value_id : model_id;
      bytes_hex : string;
      semantic_domain : semantic_domain;
      private_payload : bool;
    }
  | Scenario_vector_elements of {
      value_id : model_id;
      elements : scenario_value list;
      element_semantic_domain : semantic_domain;
      private_payload : bool;
    }
  | Scenario_map_entries of {
      value_id : model_id;
      entries : scenario_map_entry list;
      private_payload : bool;
    }

and scenario_map_entry = {
  map_entry_id : model_id;
  key : scenario_value;
  value : scenario_value;
}

type map_boundary_replay_case = {
  replay_case_id : model_id;
  replay_contract_id : string;
  replay_map_declaration : string;
  replay_linkage_declarations : string;
  replay_entry_name : string;
  replay_entry_arguments : string;
  replay_return_expression : string;
  replay_map_source_name : string;
  replay_map_compact_name : string;
  replay_entries : scenario_map_entry list;
  expected_key_boundary_kind : string;
  expected_value_boundary_kind : string;
}

type map_write_proof_output_case = {
  case_model_id : model_id;
  case_id : string;
  contract_id : string;
  target : compiler_target;
  backend_mode : backend_mode;
  map_declaration : string;
  linkage_declarations : string;
  entry_name : string;
  entry_arguments : string;
  source_statement : string;
  expected_operation : string;
  expected_source_operation : string;
  expected_semantics : string;
  expected_read_modify : bool;
  expected_operator : string option;
  expected_output_semantics_status : string;
  expected_output_policy : string;
  expected_key_domain : semantic_domain;
  expected_key_boundary_kind : string;
  expected_key_payload_shape : string;
  expected_value_domain : semantic_domain;
  expected_value_boundary_kind : string;
  expected_value_payload_shape : string;
  private_data_must_be_redacted : bool;
}

type scenario_input = {
  input_id : model_id;
  compact_name : string;
  value : scenario_value;
  declaration : declaration;
}

type scenario_boundary =
  | Boundary_entry_arguments of {
      abi_fixture_name : string;
      entry_name : string;
    }
  | Boundary_ledger_snapshots of {
      abi_fixture_name : string;
      entry_name : string;
    }
  | Boundary_witness_return of {
      abi_fixture_name : string;
      callback_name : string;
    }

type scenario = {
  scenario_id : model_id;
  scenario_name : string;
  entry_point : string;
  boundary : scenario_boundary;
  inputs : scenario_input list;
  expected_outcome : expected_outcome;
}

type malformed_direct_emitter_case =
  | Malformed_duplicate_wire_id
  | Malformed_duplicate_instruction_id
  | Malformed_duplicate_output_wire
  | Malformed_unresolved_instruction_wire
  | Malformed_unbound_input_wire
  | Malformed_public_input_wire_unresolved
  | Malformed_public_input_role_mismatch
  | Malformed_ledger_read_wire_unresolved
  | Malformed_ledger_write_wire_unresolved
  | Malformed_witness_callback_argument_wire_unresolved
  | Malformed_witness_callback_return_wire_unresolved
  | Malformed_witness_storage_wire_unresolved
  | Malformed_return_wire_unresolved
  | Malformed_unknown_source_kind
  | Malformed_unknown_role
  | Malformed_unknown_opcode
  | Malformed_encoder_payload_missing
  | Malformed_payload_field_missing
  | Malformed_source_instruction_ref_missing
  | Malformed_private_return_wire

type malformed_direct_emitter_fixture = {
  malformed_fixture_id : model_id;
  case_name : string;
  contract_name : string;
  circuit_name : string;
  target : compiler_target;
  backend_mode : backend_mode;
  source_encoder_input : string;
  malformed_case : malformed_direct_emitter_case;
  expected_status : string;
  expected_validation_status : string;
  expected_issue_reasons : string list;
  expected_scope_blocked_circuits : string list;
  expected_phase_scope_candidate_count : int;
  expected_official_zkir : bool;
  expected_raw_zkir_emitted : bool;
  expected_failure : expected_failure;
}

type map_abi_contract_field =
  | Map_abi_snapshot_commitment
  | Map_abi_selected_entry_commitment
  | Map_abi_membership_proof
  | Map_abi_selected_value_membership_binding

type map_abi_contract_shape =
  | Map_abi_contract_missing
  | Map_abi_contract_malformed_non_object
  | Map_abi_contract_malformed_nested_field

type map_abi_contract_fixture = {
  map_abi_fixture_id : model_id;
  map_abi_field : map_abi_contract_field;
  map_abi_shape : map_abi_contract_shape;
  map_abi_case_name : string;
  abi_fixture_name : string;
  contract_name : string;
  circuit_name : string;
  map_name : string;
  target : compiler_target;
  backend_mode : backend_mode;
  contract_field : string;
  nested_field : string option;
  expected_redacted_status_field : string;
  expected_redacted_status : string;
  expected_failure : expected_failure;
}

type map_proof_spoof_case =
  | Map_spoof_derived_proof_inputs
  | Map_spoof_map_lookup_evidence_section
  | Map_spoof_membership_proof
  | Map_spoof_selected_value_membership_binding

type map_proof_spoof_fixture = {
  map_spoof_fixture_id : model_id;
  map_spoof_case : map_proof_spoof_case;
  map_spoof_case_name : string;
  abi_fixture_name : string;
  contract_name : string;
  circuit_name : string;
  map_name : string;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_section : string;
  expected_field : string option;
  expected_failure : expected_failure;
}

type map_lookup_fail_closed_case =
  | Map_lookup_missing_selected_key
  | Map_lookup_missing_selected_key_row
  | Map_lookup_missing_selected_key_boundary
  | Map_lookup_missing_map_boundary
  | Map_lookup_missing_snapshot
  | Map_lookup_duplicate_normalized_key
  | Map_lookup_selected_key_unfingerprintable
  | Map_lookup_missing_map_value
  | Map_lookup_missing_selected_value_boundary
  | Map_lookup_selected_value_boundary_mismatch
  | Map_lookup_selected_value_wrong_domain
  | Map_lookup_selected_entry_material_mismatch
  | Map_lookup_malformed_membership_proof_contract
  | Map_lookup_malformed_selected_value_membership_binding_contract

type map_lookup_fail_closed_fixture = {
  map_lookup_fixture_id : model_id;
  map_lookup_case : map_lookup_fail_closed_case;
  map_lookup_case_name : string;
  abi_fixture_name : string;
  contract_name : string;
  circuit_name : string;
  map_name : string;
  selected_key_compact_name : string;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_failure : expected_failure;
}

type map_proof_output_case =
  | Map_proof_output_missing_section
  | Map_proof_output_missing_event
  | Map_proof_output_missing_write_event_id
  | Map_proof_output_duplicate_write_event_id
  | Map_proof_output_missing_key
  | Map_proof_output_missing_value
  | Map_proof_output_numeric_value
  | Map_proof_output_duplicate_normalized_key

type map_proof_output_fixture = {
  map_proof_output_fixture_id : model_id;
  map_proof_output_case : map_proof_output_case;
  map_proof_output_case_name : string;
  abi_fixture_name : string;
  contract_name : string;
  circuit_name : string;
  map_name : string;
  duplicate_key_digest_algorithm : string;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_failure : expected_failure;
}

type unsupported_direct_function_call_fixture = {
  unsupported_function_fixture_id : model_id;
  contract_name : string;
  circuit_source_name : string;
  circuit_name : string;
  function_name : string;
  compact_expression : string;
  argument_expression_ids : string list;
  argument_input_wire_ids : string list;
  output_wire_id : string;
  expression_type : string;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_blocker : string;
  expected_diagnostic_code : string;
  expected_failure : expected_failure;
}

type unsupported_direct_compact_expression_fixture = {
  unsupported_compact_expression_fixture_id : model_id;
  contract_name : string;
  circuit_source_name : string;
  circuit_name : string;
  compact_expression : string;
  output_wire_id : string;
  expression_type : string;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_blocker : string;
  expected_diagnostic_code : string;
  expected_failure : expected_failure;
}

type structured_blocked_map_lookup_fixture = {
  structured_map_lookup_fixture_id : model_id;
  contract_name : string;
  circuit_source_name : string;
  circuit_name : string;
  source_expression : string;
  direct_source_expression : string;
  compact_expression : string;
  map_name : string;
  map_type : string;
  key_source_name : string;
  key_compact_name : string;
  key_type : string;
  value_type : string;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_plan_status : string;
  expected_encoder_status : string;
  expected_official_text_status : string;
  expected_raw_zkir_emitted : bool;
  expected_official_zkir : bool;
  expected_official_ir_source_ready : bool;
  expected_lowering_status : string;
  expected_read_only_lookup_evidence_status : string;
  expected_read_only_lookup_evidence_promotion_status : string;
  expected_membership_proof_status : string;
  expected_membership_proof_semantic_binding_status : string;
  expected_selected_value_membership_binding_status : string;
  expected_selected_value_membership_binding_semantic_binding_status : string;
  expected_ir_source_blockers : string list;
  forbidden_status_fragments : string list;
}

type program = {
  program_id : model_id;
  contract_name : string;
  target : compiler_target;
  backend_mode : backend_mode option;
  divisions : division list;
  declarations : declaration list;
  entry_points : entry_point list;
  scenarios : scenario list;
  expected_outcome : expected_outcome;
}

type source_syntax_family =
  | Source_syntax_assert_output_datum_replacing
  | Source_syntax_select_reference_input_asset
  | Source_syntax_theorem_arithmetic_grouping
  | Source_syntax_map_lookup_iteration
  | Source_syntax_constr_matching

type source_syntax_shape =
  | Source_assert_output_datum_replacing of {
      output_index : int;
      datum_name : string;
      replacements : (string * string) list;
    }
  | Source_select_reference_input_asset of {
      binding_name : string;
      script_binding : string;
      policy_operand : string;
      asset_operand : string;
      datum_field_index : int;
      datum_expected : string;
    }
  | Source_theorem_arithmetic_grouping of {
      theorem_name : string;
      left_operand : string;
      grouped_addend : int;
      divisor : int;
    }
  | Source_map_lookup_iteration of {
      map_name : string;
      lookup_key : string;
      lookup_target : string;
      key_var : string;
      value_var : string;
    }
  | Source_constr_matching of {
      scrutinee : string;
      arms : (int * string list) list;
      has_when_other : bool;
    }

type source_syntax_case = {
  source_syntax_id : model_id;
  source_syntax_family : source_syntax_family;
  source_syntax_contract_name : string;
  source_syntax_target : compiler_target;
  source_syntax_shape : source_syntax_shape;
}

type source_syntax_negative_kind =
  | Source_negative_assert_replacing_empty
  | Source_negative_reference_input_missing_equal_to
  | Source_negative_theorem_arithmetic_unclosed_group
  | Source_negative_map_iteration_missing_in
  | Source_negative_constr_matching_trailing_comma

type source_syntax_negative_case = {
  source_syntax_negative_id : model_id;
  source_syntax_negative_base : source_syntax_case;
  source_syntax_negative_kind : source_syntax_negative_kind;
  source_syntax_negative_expected_parse_code : string;
}

type invalid_profile_family =
  | Invalid_family_target
  | Invalid_family_old_midnight_syntax
  | Invalid_family_byte_scalar_type
  | Invalid_family_overwide_boundary
  | Invalid_family_duplicate_entry_point
  | Invalid_family_duplicate_entry_argument
  | Invalid_family_duplicate_boundary
  | Invalid_family_malformed_map_payload
  | Invalid_family_map_abi_contract
  | Invalid_family_map_proof_spoof
  | Invalid_family_map_lookup_fail_closed
  | Invalid_family_map_proof_output
  | Invalid_family_malformed_direct_emitter

type invalid_profile_payload =
  | Invalid_program_payload of program
  | Invalid_scenario_payload of scenario
  | Invalid_map_abi_contract_payload of map_abi_contract_fixture
  | Invalid_map_proof_spoof_payload of map_proof_spoof_fixture
  | Invalid_map_lookup_fail_closed_payload of map_lookup_fail_closed_fixture
  | Invalid_map_proof_output_payload of map_proof_output_fixture
  | Invalid_direct_emitter_payload of malformed_direct_emitter_fixture

type invalid_profile_case = {
  invalid_case_id : model_id;
  seed : int;
  iteration : int;
  family : invalid_profile_family;
  target : compiler_target;
  backend_mode : backend_mode;
  expected_failure : expected_failure;
  payload : invalid_profile_payload;
}

type invalid_profile_shrink_step = {
  shrink_step_id : model_id;
  action : string;
  preserved_family : invalid_profile_family;
  preserved_phase : failure_phase;
  preserved_code : string;
  preserved_source_construct : string;
}

type invalid_profile_shrink_result = {
  original_case : invalid_profile_case;
  minimized_case : invalid_profile_case;
  shrink_path : invalid_profile_shrink_step list;
}

type invariant_violation = {
  violation_id : model_id;
  model_id : model_id;
  diagnostic_code : string;
  message : string;
}

let spelling source_text =
  {
    source_text;
    normalized_text = String.uppercase_ascii (String.trim source_text);
  }

let target_name = function
  | Cardano_uplc_v3 -> "CARDANO-UPLC-V3"
  | Midnight_zkir_v1 -> "MIDNIGHT-ZKIR-V1"
  | Unsupported_target { spelling; _ } -> spelling

let backend_mode_name = function
  | Compact_managed_zkir -> "compact-managed-zkir"
  | Experimental_direct_handoff -> "experimental-direct-handoff"
  | Official_direct_zkir -> "official-direct-zkir"

let failure_phase_name = function
  | Phase_source_only -> "source-only"
  | Phase_compile -> "compile"
  | Phase_input_adapter -> "input-adapter"
  | Phase_proof_setup -> "proof-setup"
  | Phase_proof_output -> "proof-output"
  | Phase_contract_reject -> "contract-reject"
  | Phase_verifier_reject -> "verifier-reject"
  | Phase_emitter_unsupported -> "emitter-unsupported"
  | Phase_artifact_lifecycle -> "artifact-lifecycle"
  | Phase_external_tool -> "external-tool"

let semantic_domain_name = function
  | Domain_integer -> "integer"
  | Domain_boolean -> "boolean"
  | Domain_bytes -> "bytes"
  | Domain_byte_vector -> "byte-vector"
  | Domain_field -> "field"
  | Domain_data -> "data"
  | Domain_map -> "map"
  | Domain_invalid_profile -> "invalid-profile"

let binary_operator_source = function
  | Binary_add -> "+"
  | Binary_subtract -> "-"
  | Binary_multiply -> "*"
  | Binary_divide -> "/"

let invalid_profile_family_name = function
  | Invalid_family_target -> "target-errors"
  | Invalid_family_old_midnight_syntax -> "old-midnight-syntax"
  | Invalid_family_byte_scalar_type -> "byte-scalar-type"
  | Invalid_family_overwide_boundary -> "overwide-boundary"
  | Invalid_family_duplicate_entry_point -> "duplicate-entry-point"
  | Invalid_family_duplicate_entry_argument -> "duplicate-entry-argument"
  | Invalid_family_duplicate_boundary -> "duplicate-boundary"
  | Invalid_family_malformed_map_payload -> "malformed-map-payload"
  | Invalid_family_map_abi_contract -> "map-abi-contract"
  | Invalid_family_map_proof_spoof -> "map-proof-spoof"
  | Invalid_family_map_lookup_fail_closed -> "map-lookup-fail-closed"
  | Invalid_family_map_proof_output -> "map-proof-output"
  | Invalid_family_malformed_direct_emitter -> "malformed-direct-emitter"

let source_syntax_family_name = function
  | Source_syntax_assert_output_datum_replacing ->
      "assert-output-datum-replacing"
  | Source_syntax_select_reference_input_asset ->
      "select-reference-input-asset"
  | Source_syntax_theorem_arithmetic_grouping ->
      "theorem-arithmetic-grouping"
  | Source_syntax_map_lookup_iteration -> "map-lookup-iteration"
  | Source_syntax_constr_matching -> "constr-matching"

let source_syntax_family_of_shape = function
  | Source_assert_output_datum_replacing _ ->
      Source_syntax_assert_output_datum_replacing
  | Source_select_reference_input_asset _ ->
      Source_syntax_select_reference_input_asset
  | Source_theorem_arithmetic_grouping _ ->
      Source_syntax_theorem_arithmetic_grouping
  | Source_map_lookup_iteration _ -> Source_syntax_map_lookup_iteration
  | Source_constr_matching _ -> Source_syntax_constr_matching

let source_syntax_negative_kind_family = function
  | Source_negative_assert_replacing_empty ->
      Source_syntax_assert_output_datum_replacing
  | Source_negative_reference_input_missing_equal_to ->
      Source_syntax_select_reference_input_asset
  | Source_negative_theorem_arithmetic_unclosed_group ->
      Source_syntax_theorem_arithmetic_grouping
  | Source_negative_map_iteration_missing_in ->
      Source_syntax_map_lookup_iteration
  | Source_negative_constr_matching_trailing_comma ->
      Source_syntax_constr_matching

let scenario_boundary_kind_name = function
  | Boundary_entry_arguments _ -> "entry-arguments"
  | Boundary_ledger_snapshots _ -> "ledger-snapshots"
  | Boundary_witness_return _ -> "witness-return"

let scenario_boundary_abi_fixture_name = function
  | Boundary_entry_arguments { abi_fixture_name; _ }
  | Boundary_ledger_snapshots { abi_fixture_name; _ }
  | Boundary_witness_return { abi_fixture_name; _ } ->
      abi_fixture_name

let scenario_boundary_entry_name = function
  | Boundary_entry_arguments { entry_name; _ }
  | Boundary_ledger_snapshots { entry_name; _ } ->
      Some entry_name
  | Boundary_witness_return _ -> None

let scenario_boundary_callback_name = function
  | Boundary_witness_return { callback_name; _ } -> Some callback_name
  | Boundary_entry_arguments _ | Boundary_ledger_snapshots _ -> None

let scenario_boundary_phase = function
  | Boundary_entry_arguments _ | Boundary_ledger_snapshots _ ->
      Phase_input_adapter
  | Boundary_witness_return _ -> Phase_proof_setup

let canonical_usage_name = function
  | Usage_display -> "DISPLAY"
  | Usage_computational_x -> "COMPUTATIONAL-X"
  | Usage_octet_vector -> "OCTET-VECTOR"
  | Usage_zk_field_element -> "ZK-FIELD-ELEMENT"
  | Usage_data -> "DATA"

let has_prefix prefix text =
  let prefix_length = String.length prefix in
  String.length text >= prefix_length
  && String.sub text 0 prefix_length = prefix

let contains_text needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  if needle_length = 0 then true
  else
    let rec loop index =
      index + needle_length <= haystack_length
      && (String.sub haystack index needle_length = needle || loop (index + 1))
    in
    loop 0

let find_char_from text start character =
  let rec loop index =
    if index >= String.length text then None
    else if text.[index] = character then Some index
    else loop (index + 1)
  in
  loop start

let normalize_pic pic = String.uppercase_ascii (String.trim pic)

let parse_pic_x_width = function
  | None -> None
  | Some pic ->
      let normalized = normalize_pic pic in
      let prefix = "PIC X(" in
      let start = String.length prefix in
      if not (has_prefix prefix normalized) then None
      else
        match find_char_from normalized start ')' with
        | None -> None
        | Some stop ->
            let width_text = String.sub normalized start (stop - start) in
            (try Some (int_of_string width_text) with Failure _ -> None)

let pic_is_x pic = Option.is_some (parse_pic_x_width pic)

let pic_is_field_scalar = function
  | None -> false
  | Some pic -> String.equal (normalize_pic pic) "PIC 9(78)"

let violation ~owner ~code ~message =
  {
    violation_id = owner ^ ":" ^ code;
    model_id = owner;
    diagnostic_code = code;
    message;
  }

let expected_failure_opt = function
  | Expect_failure failure -> Some failure
  | Expect_success _ -> None

let expected_failure_has_code expected_outcome code =
  match expected_failure_opt expected_outcome with
  | Some failure -> String.equal failure.diagnostic_code code
  | None -> false

let invalid_profile_declaration declaration =
  declaration.semantic_domain = Domain_invalid_profile
  || declaration.privacy_role = Invalid_profile_fixture

let expected_failure_is_complete (failure : expected_failure option) =
  match failure with
  | Some failure ->
      String.trim failure.diagnostic_code <> ""
      && String.trim failure.source_construct <> ""
  | None -> false

let source_mentions declaration token =
  contains_text token declaration.spelling.normalized_text

let validate_source_spelling declaration =
  let expected = String.uppercase_ascii (String.trim declaration.spelling.source_text) in
  if String.equal declaration.spelling.normalized_text expected then []
  else
    [
      violation ~owner:declaration.declaration_id
        ~code:"CABOL-MODEL-SOURCE-SPELLING"
        ~message:"source spelling normalization is not canonical";
    ]

let validate_sugar_canonicalization declaration =
  if invalid_profile_declaration declaration then []
  else
    let mentions_octet = source_mentions declaration "OCTET-VECTOR" in
    let mentions_field = source_mentions declaration "ZK-FIELD-ELEMENT" in
    let mixed =
      if mentions_octet && mentions_field then
        [
          violation ~owner:declaration.declaration_id
            ~code:"CABOL-MODEL-MIXED-BYTE-SCALAR"
            ~message:
              "byte-vector sugar and scalar-field usage must not be combined";
        ]
      else []
    in
    let octet =
      if mentions_octet
         && (declaration.canonical_usage <> Usage_octet_vector
            || not (pic_is_x declaration.canonical_pic))
      then
        [
          violation ~owner:declaration.declaration_id
            ~code:"CABOL-MODEL-SUGAR-CANONICALIZATION"
            ~message:
              "OCTET-VECTOR spelling must canonicalize to PIC X(N) USAGE \
               OCTET-VECTOR";
        ]
      else []
    in
    let field =
      if mentions_field
         && (declaration.canonical_usage <> Usage_computational_x
            || not (pic_is_field_scalar declaration.canonical_pic))
      then
        [
          violation ~owner:declaration.declaration_id
            ~code:"CABOL-MODEL-SUGAR-CANONICALIZATION"
            ~message:
              "ZK-FIELD-ELEMENT spelling must canonicalize to PIC 9(78) \
               USAGE COMPUTATIONAL-X";
        ]
      else []
    in
    mixed @ octet @ field

let validate_usage_domain declaration =
  if invalid_profile_declaration declaration then []
  else
    let owner = declaration.declaration_id in
    match declaration.canonical_usage with
    | Usage_octet_vector ->
        let pic =
          if pic_is_x declaration.canonical_pic then []
          else
            [
              violation ~owner ~code:"CABOL-MODEL-PIC-USAGE"
                ~message:"OCTET-VECTOR usage requires canonical PIC X(N)";
            ]
        in
        let domain =
          if declaration.semantic_domain = Domain_byte_vector then []
          else
            [
              violation ~owner ~code:"CABOL-MODEL-DOMAIN-USAGE"
                ~message:
                  "OCTET-VECTOR usage must stay in the byte-vector domain";
            ]
        in
        pic @ domain
    | Usage_computational_x ->
        let pic =
          if pic_is_field_scalar declaration.canonical_pic then []
          else
            [
              violation ~owner ~code:"CABOL-MODEL-PIC-USAGE"
                ~message:
                  "COMPUTATIONAL-X scalar usage requires canonical PIC 9(78)";
            ]
        in
        let domain =
          if declaration.semantic_domain = Domain_field then []
          else
            [
              violation ~owner ~code:"CABOL-MODEL-DOMAIN-USAGE"
                ~message:"COMPUTATIONAL-X usage must stay in the field domain";
            ]
        in
        pic @ domain
    | Usage_zk_field_element ->
        [
          violation ~owner ~code:"CABOL-MODEL-USAGE-NOT-CANONICAL"
            ~message:
              "ZK-FIELD-ELEMENT is source sugar; canonical usage must be \
               COMPUTATIONAL-X";
        ]
    | Usage_display ->
        if declaration.semantic_domain = Domain_byte_vector
           || declaration.semantic_domain = Domain_field
        then
          [
            violation ~owner ~code:"CABOL-MODEL-DOMAIN-USAGE"
              ~message:
                "DISPLAY usage cannot carry byte-vector or field semantics";
          ]
        else []
    | Usage_data ->
        if declaration.semantic_domain = Domain_data
           || declaration.semantic_domain = Domain_map
        then []
        else
          [
            violation ~owner ~code:"CABOL-MODEL-DOMAIN-USAGE"
              ~message:"DATA usage must stay in the data or map domain";
          ]

let validate_midnight_boundary_phase target declaration =
  match target with
  | Midnight_zkir_v1 -> (
      let owner = declaration.declaration_id in
      match declaration.privacy_role with
      | Public_entry_input | Public_ledger_snapshot ->
          if declaration.boundary_phase = Phase_input_adapter then []
          else
            [
              violation ~owner ~code:"CABOL-MODEL-BOUNDARY-PHASE"
                ~message:
                  "Midnight public boundary values fail in input-adapter";
            ]
      | Private_witness_input ->
          if declaration.boundary_phase = Phase_proof_setup then []
          else
            [
              violation ~owner ~code:"CABOL-MODEL-BOUNDARY-PHASE"
                ~message:"Midnight witness values fail in proof-setup";
            ]
      | Source_only | Public_ledger_output | Local_scratch
      | Invalid_profile_fixture ->
          [])
  | Cardano_uplc_v3 | Unsupported_target _ -> []

let validate_declaration ~target declaration =
  validate_source_spelling declaration
  @ validate_sugar_canonicalization declaration
  @ validate_usage_domain declaration
  @ validate_midnight_boundary_phase target declaration

let validate_invalid_profile_expected_failure owner expected_outcome
    has_invalid_profile =
  if (not has_invalid_profile)
     || expected_failure_is_complete (expected_failure_opt expected_outcome)
  then []
  else
    [
      violation ~owner ~code:"CABOL-MODEL-INVALID-PROFILE-DIAGNOSTIC"
        ~message:"invalid-profile model nodes must carry an expected failure";
    ]

let validate_expected_failure_shape owner expected_outcome =
  match expected_failure_opt expected_outcome with
  | Some failure when not (expected_failure_is_complete (Some failure)) ->
      [
        violation ~owner ~code:"CABOL-MODEL-EXPECTED-FAILURE"
          ~message:
            "expected-failure models must carry a stable diagnostic code and \
             source construct";
      ]
  | Some _ | None -> []

let validate_target (program : program) =
  match program.target with
  | Cardano_uplc_v3 | Midnight_zkir_v1 -> []
  | Unsupported_target { spelling; reason_code } ->
      let reason =
        if String.trim reason_code <> "" then []
        else
          [
            violation ~owner:program.program_id
              ~code:"CABOL-MODEL-TARGET-DIAGNOSTIC"
              ~message:"unsupported targets must carry a reason code";
          ]
      in
      let expected =
        match expected_failure_opt program.expected_outcome with
        | Some failure
          when failure.phase = Phase_compile
               && String.equal failure.diagnostic_code reason_code ->
            []
        | Some failure ->
            [
              violation ~owner:program.program_id
                ~code:"CABOL-MODEL-TARGET-DIAGNOSTIC"
                ~message:
                  (Printf.sprintf
                     "unsupported target %s expected compile diagnostic %s, got \
                      %s/%s"
                     spelling reason_code (failure_phase_name failure.phase)
                     failure.diagnostic_code);
            ]
        | None ->
            [
              violation ~owner:program.program_id
                ~code:"CABOL-MODEL-TARGET-UNSUPPORTED"
                ~message:
                  (Printf.sprintf
                     "unsupported target %s must not be modeled as success"
                     spelling);
            ]
      in
      reason @ expected

let byte_length_of_hex bytes_hex =
  if String.length bytes_hex mod 2 = 0 then Some (String.length bytes_hex / 2)
  else None

let scenario_value_domain = function
  | Scenario_integer _ | Scenario_integer_text _ -> Domain_integer
  | Scenario_boolean _ -> Domain_boolean
  | Scenario_field_integer_text _ -> Domain_field
  | Scenario_bytes_hex { semantic_domain; _ } -> semantic_domain
  | Scenario_vector_elements { element_semantic_domain; _ } ->
      element_semantic_domain
  | Scenario_map_entries _ -> Domain_map

let scenario_value_private_payload = function
  | Scenario_integer _ | Scenario_integer_text _ | Scenario_boolean _
  | Scenario_field_integer_text _ ->
      false
  | Scenario_bytes_hex { private_payload; _ }
  | Scenario_vector_elements { private_payload; _ }
  | Scenario_map_entries { private_payload; _ } ->
      private_payload

let expected_boundary_phase declaration =
  match declaration.privacy_role with
  | Private_witness_input -> Phase_proof_setup
  | Public_entry_input | Public_ledger_snapshot -> Phase_input_adapter
  | Source_only | Public_ledger_output | Local_scratch
  | Invalid_profile_fixture ->
      declaration.boundary_phase

let scenario_boundary_accepts_privacy boundary privacy_role =
  match (boundary, privacy_role) with
  | Boundary_entry_arguments _, Public_entry_input -> true
  | Boundary_ledger_snapshots _, Public_ledger_snapshot -> true
  | Boundary_witness_return _, Private_witness_input -> true
  | _ -> false

let validate_scenario_boundary (scenario : scenario) =
  let owner = scenario.scenario_id in
  let abi_fixture_name = scenario_boundary_abi_fixture_name scenario.boundary in
  let names =
    let abi =
      if String.trim abi_fixture_name = "" then
        [
          violation ~owner ~code:"CABOL-MODEL-SCENARIO-ABI-FIXTURE"
            ~message:"scenario replay ABI fixture name must be explicit";
        ]
      else []
    in
    let boundary_name =
      match scenario.boundary with
      | Boundary_entry_arguments { entry_name; _ }
      | Boundary_ledger_snapshots { entry_name; _ } ->
          if String.trim entry_name = "" then
            [
              violation ~owner ~code:"CABOL-MODEL-SCENARIO-ABI-BOUNDARY"
                ~message:"entry-based scenario boundary must name an entry";
            ]
          else []
      | Boundary_witness_return { callback_name; _ } ->
          if String.trim callback_name = "" then
            [
              violation ~owner ~code:"CABOL-MODEL-SCENARIO-ABI-BOUNDARY"
                ~message:"witness scenario boundary must name a callback";
            ]
          else []
    in
    abi @ boundary_name
  in
  let phase =
    match expected_failure_opt scenario.expected_outcome with
    | Some failure
      when failure.phase = scenario_boundary_phase scenario.boundary ->
        []
    | Some failure ->
        [
          violation ~owner ~code:"CABOL-MODEL-SCENARIO-BOUNDARY-PHASE"
            ~message:
              (Printf.sprintf
                 "scenario boundary %s expects failure phase %s, got %s"
                 (scenario_boundary_kind_name scenario.boundary)
                 (failure_phase_name
                    (scenario_boundary_phase scenario.boundary))
                 (failure_phase_name failure.phase));
        ]
    | None -> []
  in
  names @ phase

let duplicate_scenario_input_names inputs =
  let seen = Hashtbl.create 16 in
  inputs
  |> List.filter_map (fun input ->
         let normalized = String.lowercase_ascii input.compact_name in
         match Hashtbl.find_opt seen normalized with
         | Some first -> Some (first, input.input_id)
         | None ->
             Hashtbl.add seen normalized input.input_id;
             None)

let scenario_integer_fingerprint = function
  | Scenario_integer { value; _ } -> string_of_int value
  | Scenario_integer_text { integer_text; _ } -> String.trim integer_text
  | _ -> invalid_arg "scenario_integer_fingerprint"

let scenario_field_fingerprint = function
  | Scenario_field_integer_text { integer_text; _ } -> String.trim integer_text
  | _ -> invalid_arg "scenario_field_fingerprint"

let valid_decimal_integer_text integer_text =
  let text = String.trim integer_text in
  let len = String.length text in
  if len = 0 then false
  else
    let start =
      match text.[0] with
      | '+' | '-' -> 1
      | _ -> 0
    in
    start < len
    &&
    let rec loop index =
      if index = len then true
      else
        match text.[index] with
        | '0' .. '9' -> loop (index + 1)
        | _ -> false
    in
    loop start

let duplicate_scenario_map_keys entries =
  let seen = Hashtbl.create 16 in
  entries
  |> List.filter_map (fun entry ->
         match entry.key with
         | Scenario_bytes_hex { bytes_hex; _ } ->
             let normalized = String.lowercase_ascii bytes_hex in
             (match Hashtbl.find_opt seen normalized with
             | Some first -> Some (first, entry.map_entry_id)
             | None ->
                 Hashtbl.add seen normalized entry.map_entry_id;
                 None)
         | Scenario_integer _ | Scenario_integer_text _ ->
             let normalized = scenario_integer_fingerprint entry.key in
             (match Hashtbl.find_opt seen normalized with
             | Some first -> Some (first, entry.map_entry_id)
             | None ->
                 Hashtbl.add seen normalized entry.map_entry_id;
                 None)
         | Scenario_field_integer_text _ ->
             let normalized = scenario_field_fingerprint entry.key in
             (match Hashtbl.find_opt seen normalized with
             | Some first -> Some (first, entry.map_entry_id)
             | None ->
                 Hashtbl.add seen normalized entry.map_entry_id;
                 None)
         | Scenario_boolean _ | Scenario_vector_elements _ | Scenario_map_entries _
           ->
             None)

let scenario_allows_boundary_domain_mismatch (scenario : scenario) declaration =
  match expected_failure_opt scenario.expected_outcome with
  | Some failure ->
      (String.equal failure.diagnostic_code "MIDNIGHT-INPUT-002"
      || String.equal failure.diagnostic_code
           "official-proof-runner-replay-missing-integer"
      || String.equal failure.diagnostic_code
           "official-proof-runner-replay-missing-boolean"
      || String.equal failure.diagnostic_code
           "official-proof-runner-replay-missing-bytes-hex")
      && failure.phase = expected_boundary_phase declaration
  | None -> false

let string_contains haystack needle =
  let needle_len = String.length needle in
  let haystack_len = String.length haystack in
  let rec loop index =
    index + needle_len <= haystack_len
    && (String.sub haystack index needle_len = needle || loop (index + 1))
  in
  needle_len > 0 && loop 0

let scenario_allows_vector_element_domain_mismatch (scenario : scenario)
    declaration =
  match expected_failure_opt scenario.expected_outcome with
  | Some failure ->
      failure.phase = expected_boundary_phase declaration
      && (String.equal failure.diagnostic_code
            "official-proof-runner-replay-missing-integer"
         || String.equal failure.diagnostic_code
              "official-proof-runner-replay-missing-boolean"
         || String.equal failure.diagnostic_code
              "official-proof-runner-replay-missing-bytes-hex")
      && string_contains failure.source_construct ".element"
  | None -> false

let validate_map_entry (scenario : scenario) entry =
  let key_domain = scenario_value_domain entry.key in
  let value_domain = scenario_value_domain entry.value in
  let map_component_domain_allowed = function
    | Domain_integer | Domain_bytes | Domain_byte_vector | Domain_field
    | Domain_data ->
        true
    | Domain_boolean | Domain_map | Domain_invalid_profile -> false
  in
  let key =
    if map_component_domain_allowed key_domain then []
    else
      [
        violation ~owner:entry.map_entry_id
          ~code:"CABOL-MODEL-MAP-KEY-DOMAIN"
          ~message:
            "generated Midnight map keys must be integer, bytes, byte-vector, \
             field, or data values";
      ]
  in
  let value =
    if map_component_domain_allowed value_domain then []
    else
      [
        violation ~owner:entry.map_entry_id
          ~code:"CABOL-MODEL-MAP-VALUE-DOMAIN"
          ~message:
            "generated Midnight map values must be integer, bytes, \
             byte-vector, field, or data values";
      ]
  in
  let nested =
    match (entry.key, entry.value) with
    | Scenario_map_entries _, _ | _, Scenario_map_entries _
    | Scenario_vector_elements _, _ | _, Scenario_vector_elements _ ->
        [
          violation ~owner:entry.map_entry_id
            ~code:"CABOL-MODEL-MAP-NESTING"
            ~message:
              "generated map payloads must not contain nested maps or vectors";
        ]
    | _ -> []
  in
  let private_payload =
    if
      scenario_value_private_payload entry.key
      || scenario_value_private_payload entry.value
    then
      match expected_failure_opt scenario.expected_outcome with
      | Some failure when failure.private_data_must_be_redacted -> []
      | _ ->
          [
            violation ~owner:entry.map_entry_id
              ~code:"CABOL-MODEL-MAP-PRIVATE-REDACTION"
              ~message:
                "private generated map payloads must carry a redaction \
                 failure policy";
          ]
    else []
  in
  key @ value @ nested @ private_payload

let validate_scenario_input (scenario : scenario) input =
  let declaration = input.declaration in
  let declaration_violations =
    validate_declaration ~target:Midnight_zkir_v1 declaration
  in
  let boundary_violations =
    if
      scenario_boundary_accepts_privacy scenario.boundary
        declaration.privacy_role
    then []
    else
      [
        violation ~owner:input.input_id
          ~code:"CABOL-MODEL-SCENARIO-BOUNDARY-PRIVACY"
          ~message:
            (Printf.sprintf
               "scenario boundary %s does not accept declaration privacy role"
               (scenario_boundary_kind_name scenario.boundary));
      ]
  in
  let domain_violations =
    match input.value with
    | Scenario_integer _ | Scenario_integer_text _ ->
        if declaration.semantic_domain = Domain_integer then []
        else if scenario_allows_boundary_domain_mismatch scenario declaration
        then []
        else
          [
            violation ~owner:input.input_id
              ~code:"CABOL-MODEL-SCENARIO-DOMAIN"
              ~message:"integer scenario value must target an integer field";
          ]
    | Scenario_boolean _ ->
        if declaration.semantic_domain = Domain_boolean then []
        else if scenario_allows_boundary_domain_mismatch scenario declaration
        then []
        else
          [
            violation ~owner:input.input_id
              ~code:"CABOL-MODEL-SCENARIO-DOMAIN"
              ~message:"Boolean scenario value must target a Boolean field";
          ]
    | Scenario_field_integer_text _ ->
        if declaration.semantic_domain = Domain_field then []
        else if scenario_allows_boundary_domain_mismatch scenario declaration
        then []
        else
          [
            violation ~owner:input.input_id
              ~code:"CABOL-MODEL-SCENARIO-DOMAIN"
              ~message:"Field scenario value must target a Field field";
          ]
    | Scenario_bytes_hex { bytes_hex; semantic_domain; _ } ->
        let kind =
          if
            semantic_domain = declaration.semantic_domain
            || scenario_allows_boundary_domain_mismatch scenario declaration
          then []
          else
            [
              violation ~owner:input.input_id
                ~code:"CABOL-MODEL-SCENARIO-DOMAIN"
                ~message:
                  (Printf.sprintf
                     "scenario value domain %s does not match declaration \
                      domain %s"
                     (semantic_domain_name semantic_domain)
                     (semantic_domain_name declaration.semantic_domain));
            ]
        in
        let width =
          match (parse_pic_x_width declaration.canonical_pic, byte_length_of_hex bytes_hex) with
          | Some width, Some byte_length when byte_length > width -> (
              match expected_failure_opt scenario.expected_outcome with
              | Some failure
                when String.equal failure.diagnostic_code "MIDNIGHT-SIZE-001"
                     && failure.phase = expected_boundary_phase declaration ->
                  []
              | Some failure ->
                  [
                    violation ~owner:input.input_id
                      ~code:"CABOL-MODEL-SIZE-DIAGNOSTIC"
                      ~message:
                        (Printf.sprintf
                           "overwide boundary value must expect \
                            MIDNIGHT-SIZE-001/%s, got %s/%s"
                           (failure_phase_name
                              (expected_boundary_phase declaration))
                           (failure_phase_name failure.phase)
                           failure.diagnostic_code);
                  ]
              | None ->
                  [
                    violation ~owner:input.input_id
                      ~code:"CABOL-MODEL-SIZE-DIAGNOSTIC"
                      ~message:
                        "overwide boundary value must be modeled as a local \
                         size diagnostic";
                  ])
          | _ -> []
        in
        kind @ width
    | Scenario_vector_elements { elements; element_semantic_domain; _ } ->
        let kind =
          if declaration.semantic_domain = element_semantic_domain then []
          else
            [
              violation ~owner:input.input_id
                ~code:"CABOL-MODEL-SCENARIO-DOMAIN"
                ~message:
                  (Printf.sprintf
                     "vector element domain %s does not match declaration \
                      domain %s"
                     (semantic_domain_name element_semantic_domain)
                     (semantic_domain_name declaration.semantic_domain));
            ]
        in
        let element_domains =
          elements
          |> List.concat_map (fun element ->
                 let actual = scenario_value_domain element in
                 let element_id =
                   match element with
                   | Scenario_integer { value_id; _ }
                   | Scenario_integer_text { value_id; _ }
                   | Scenario_boolean { value_id; _ }
                   | Scenario_field_integer_text { value_id; _ }
                   | Scenario_bytes_hex { value_id; _ }
                   | Scenario_vector_elements { value_id; _ }
                   | Scenario_map_entries { value_id; _ } ->
                       value_id
                 in
                 if
                   actual = element_semantic_domain
                   || scenario_allows_vector_element_domain_mismatch scenario
                        declaration
                 then []
                 else
                   [
                     violation ~owner:element_id
                       ~code:"CABOL-MODEL-SCENARIO-VECTOR-ELEMENT-DOMAIN"
                       ~message:
                         (Printf.sprintf
                            "vector element domain %s does not match modeled \
                             element domain %s"
                            (semantic_domain_name actual)
                            (semantic_domain_name element_semantic_domain));
                   ])
        in
        let nested =
          elements
          |> List.concat_map (function
               | Scenario_map_entries { value_id; _ }
               | Scenario_vector_elements { value_id; _ } ->
                   [
                     violation ~owner:value_id
                       ~code:"CABOL-MODEL-SCENARIO-VECTOR-NESTING"
                       ~message:
                         "generated vector payloads must not contain nested \
                          maps or vectors";
                   ]
               | Scenario_integer _ | Scenario_integer_text _
               | Scenario_boolean _ | Scenario_field_integer_text _
               | Scenario_bytes_hex _ ->
                   [])
        in
        kind @ element_domains @ nested
    | Scenario_map_entries { entries; _ } ->
        let kind =
          if declaration.semantic_domain = Domain_map then []
          else
            [
              violation ~owner:input.input_id
                ~code:"CABOL-MODEL-SCENARIO-DOMAIN"
                ~message:
                  "map scenario value must target a map declaration";
            ]
        in
        let duplicate =
          match duplicate_scenario_map_keys entries with
          | [] -> []
          | _ :: _ -> (
              match expected_failure_opt scenario.expected_outcome with
              | Some failure
                when String.equal failure.diagnostic_code "MIDNIGHT-INPUT-004"
                     && failure.phase = expected_boundary_phase declaration ->
                  []
              | Some failure ->
                  [
                    violation ~owner:input.input_id
                      ~code:"CABOL-MODEL-MAP-DUPLICATE-DIAGNOSTIC"
                      ~message:
                        (Printf.sprintf
                           "duplicate map keys must expect \
                            MIDNIGHT-INPUT-004/%s, got %s/%s"
                           (failure_phase_name
                              (expected_boundary_phase declaration))
                           (failure_phase_name failure.phase)
                           failure.diagnostic_code);
                  ]
              | None ->
                  [
                    violation ~owner:input.input_id
                      ~code:"CABOL-MODEL-MAP-DUPLICATE-DIAGNOSTIC"
                      ~message:
                        "duplicate map keys must be modeled as a local input \
                         diagnostic";
                  ])
        in
        kind @ duplicate
        @ List.concat_map (validate_map_entry scenario) entries
  in
  let integer_text_violations =
    match input.value with
    | ( Scenario_integer_text { integer_text; _ }
      | Scenario_field_integer_text { integer_text; _ } )
      when not (valid_decimal_integer_text integer_text) ->
        [
          violation ~owner:input.input_id
            ~code:"CABOL-MODEL-SCENARIO-INTEGER-TEXT"
            ~message:
              "decimal-text integer scenario values must contain a signed or \
               unsigned decimal integer";
        ]
    | _ -> []
  in
  declaration_violations @ boundary_violations @ domain_violations
  @ integer_text_violations

let validate_scenario (scenario : scenario) =
  let has_invalid_profile =
    List.exists
      (fun input -> invalid_profile_declaration input.declaration)
      scenario.inputs
  in
  validate_invalid_profile_expected_failure scenario.scenario_id
    scenario.expected_outcome has_invalid_profile
  @ validate_expected_failure_shape scenario.scenario_id scenario.expected_outcome
  @ validate_scenario_boundary scenario
  @ (match duplicate_scenario_input_names scenario.inputs with
    | [] -> []
    | _ :: _ -> (
        match expected_failure_opt scenario.expected_outcome with
        | Some failure
          when String.equal failure.diagnostic_code "MIDNIGHT-INPUT-004"
               && failure.phase = Phase_input_adapter ->
            []
        | Some failure ->
            [
              violation ~owner:scenario.scenario_id
                ~code:"CABOL-MODEL-DUPLICATE-BOUNDARY-DIAGNOSTIC"
                ~message:
                  (Printf.sprintf
                     "duplicate boundary inputs must expect \
                      MIDNIGHT-INPUT-004/input-adapter, got %s/%s"
                     (failure_phase_name failure.phase)
                     failure.diagnostic_code);
            ]
        | None ->
            [
              violation ~owner:scenario.scenario_id
                ~code:"CABOL-MODEL-DUPLICATE-BOUNDARY-DIAGNOSTIC"
                ~message:
                  "duplicate boundary inputs must be modeled as a local input \
                   diagnostic";
            ]))
  @ List.concat_map (validate_scenario_input scenario) scenario.inputs

let map_abi_contract_field = function
  | Map_abi_snapshot_commitment -> "mapSnapshotCommitment"
  | Map_abi_selected_entry_commitment -> "selectedEntryCommitment"
  | Map_abi_membership_proof -> "membershipProof"
  | Map_abi_selected_value_membership_binding ->
      "selectedValueMembershipBinding"

let map_abi_contract_field_name = function
  | Map_abi_snapshot_commitment -> "snapshot-commitment"
  | Map_abi_selected_entry_commitment -> "selected-entry-commitment"
  | Map_abi_membership_proof -> "membership-proof"
  | Map_abi_selected_value_membership_binding ->
      "selected-value-membership-binding"

let map_abi_contract_shape_name = function
  | Map_abi_contract_missing -> "missing"
  | Map_abi_contract_malformed_non_object -> "malformed-non-object"
  | Map_abi_contract_malformed_nested_field -> "malformed-nested-field"

let map_abi_contract_nested_field = function
  | Map_abi_snapshot_commitment -> "digestAlgorithm"
  | Map_abi_selected_entry_commitment -> "fieldByteWidths"
  | Map_abi_membership_proof -> "bindingKind"
  | Map_abi_selected_value_membership_binding -> "status"

let map_abi_contract_case_name field shape =
  map_abi_contract_shape_name shape ^ "-"
  ^ map_abi_contract_field_name field ^ "-contract"

let map_abi_contract_failure_code field shape =
  let suffix =
    match shape with
    | Map_abi_contract_malformed_nested_field -> "malformed"
    | Map_abi_contract_missing | Map_abi_contract_malformed_non_object ->
        "missing"
  in
  let base =
    match field with
    | Map_abi_snapshot_commitment ->
        "official-proof-runner-replay-map-lookup-snapshot-commitment-contract"
    | Map_abi_selected_entry_commitment ->
        "official-proof-runner-replay-map-lookup-selected-entry-commitment-contract"
    | Map_abi_membership_proof ->
        "official-proof-runner-replay-map-lookup-membership-proof-contract"
    | Map_abi_selected_value_membership_binding ->
        "official-proof-runner-replay-map-lookup-selected-value-membership-binding-contract"
  in
  base ^ "-" ^ suffix

let map_abi_contract_redacted_status = function
  | Map_abi_snapshot_commitment ->
      ( "mapSnapshotCommitmentStatus",
        "blocked-map-snapshot-commitment-contract-missing" )
  | Map_abi_selected_entry_commitment ->
      ( "selectedEntryCommitmentStatus",
        "blocked-selected-entry-commitment-contract-missing" )
  | Map_abi_membership_proof ->
      ("membershipProofStatus", "blocked-map-membership-proof-contract-missing")
  | Map_abi_selected_value_membership_binding ->
      ( "selectedValueMembershipBindingStatus",
        "blocked-map-selected-value-membership-contract-missing" )

let map_abi_contract_fixture field shape =
  let case_name = map_abi_contract_case_name field shape in
  let contract_field = map_abi_contract_field field in
  let nested_field =
    match shape with
    | Map_abi_contract_malformed_nested_field ->
        Some (map_abi_contract_nested_field field)
    | Map_abi_contract_missing | Map_abi_contract_malformed_non_object -> None
  in
  let source_construct =
    match nested_field with
    | Some nested -> "mapLookupEvidence." ^ contract_field ^ "." ^ nested
    | None -> "mapLookupEvidence." ^ contract_field
  in
  let expected_redacted_status_field, expected_redacted_status =
    map_abi_contract_redacted_status field
  in
  {
    map_abi_fixture_id =
      "model:artifact:midnight:map-abi-contract:" ^ case_name;
    map_abi_field = field;
    map_abi_shape = shape;
    map_abi_case_name = case_name;
    abi_fixture_name = "ledger-map-lookup";
    contract_name = "LEDGER-MAP-LOOKUP";
    circuit_name = "lookup_balance";
    map_name = "balances";
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    contract_field;
    nested_field;
    expected_redacted_status_field;
    expected_redacted_status;
    expected_failure =
      {
        failure_id = "model:failure:midnight:map-abi-contract:" ^ case_name;
        phase = Phase_input_adapter;
        diagnostic_code = map_abi_contract_failure_code field shape;
        source_construct;
        private_data_must_be_redacted = true;
      };
  }

let map_abi_contract_fixtures () =
  let fields =
    [
      Map_abi_snapshot_commitment;
      Map_abi_selected_entry_commitment;
      Map_abi_membership_proof;
      Map_abi_selected_value_membership_binding;
    ]
  in
  let shapes =
    [
      Map_abi_contract_missing;
      Map_abi_contract_malformed_non_object;
      Map_abi_contract_malformed_nested_field;
    ]
  in
  List.concat_map
    (fun field -> List.map (map_abi_contract_fixture field) shapes)
    fields

let map_proof_spoof_case_name = function
  | Map_spoof_derived_proof_inputs -> "derived-proof-inputs-section"
  | Map_spoof_map_lookup_evidence_section -> "map-lookup-evidence-section"
  | Map_spoof_membership_proof -> "membership-proof-field"
  | Map_spoof_selected_value_membership_binding ->
      "selected-value-membership-binding-field"

let map_proof_spoof_expected_section = function
  | Map_spoof_derived_proof_inputs -> "derivedProofInputs"
  | Map_spoof_map_lookup_evidence_section -> "mapLookupEvidence"
  | Map_spoof_membership_proof
  | Map_spoof_selected_value_membership_binding ->
      "mapLookupEvidence"

let map_proof_spoof_expected_field = function
  | Map_spoof_derived_proof_inputs
  | Map_spoof_map_lookup_evidence_section ->
      None
  | Map_spoof_membership_proof -> Some "membershipProof"
  | Map_spoof_selected_value_membership_binding ->
      Some "selectedValueMembershipBinding"

let map_proof_spoof_failure_code = function
  | Map_spoof_derived_proof_inputs
  | Map_spoof_map_lookup_evidence_section ->
      "official-proof-runner-replay-map-lookup-proof-semantic-section-not-allowed"
  | Map_spoof_membership_proof
  | Map_spoof_selected_value_membership_binding ->
      "official-proof-runner-replay-map-lookup-proof-semantic-field-not-allowed"

let map_proof_spoof_source_construct case =
  match map_proof_spoof_expected_field case with
  | Some field -> "mapLookupEvidence." ^ field
  | None -> map_proof_spoof_expected_section case

let map_proof_spoof_fixture case =
  let case_name = map_proof_spoof_case_name case in
  {
    map_spoof_fixture_id =
      "model:artifact:midnight:map-proof-spoof:" ^ case_name;
    map_spoof_case = case;
    map_spoof_case_name = case_name;
    abi_fixture_name = "ledger-map-lookup";
    contract_name = "LEDGER-MAP-LOOKUP";
    circuit_name = "lookup_balance";
    map_name = "balances";
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    expected_section = map_proof_spoof_expected_section case;
    expected_field = map_proof_spoof_expected_field case;
    expected_failure =
      {
        failure_id = "model:failure:midnight:map-proof-spoof:" ^ case_name;
        phase = Phase_input_adapter;
        diagnostic_code = map_proof_spoof_failure_code case;
        source_construct = map_proof_spoof_source_construct case;
        private_data_must_be_redacted = true;
      };
  }

let map_proof_spoof_fixtures () =
  [
    Map_spoof_derived_proof_inputs;
    Map_spoof_map_lookup_evidence_section;
    Map_spoof_membership_proof;
    Map_spoof_selected_value_membership_binding;
  ]
  |> List.map map_proof_spoof_fixture

let map_lookup_fail_closed_case_name = function
  | Map_lookup_missing_selected_key -> "missing-selected-key"
  | Map_lookup_missing_selected_key_row -> "missing-selected-key-row"
  | Map_lookup_missing_selected_key_boundary ->
      "missing-selected-key-boundary"
  | Map_lookup_missing_map_boundary -> "missing-map-boundary"
  | Map_lookup_missing_snapshot -> "missing-snapshot"
  | Map_lookup_duplicate_normalized_key -> "duplicate-normalized-key"
  | Map_lookup_selected_key_unfingerprintable ->
      "selected-key-unfingerprintable"
  | Map_lookup_missing_map_value -> "missing-map-value"
  | Map_lookup_missing_selected_value_boundary ->
      "missing-selected-value-boundary"
  | Map_lookup_selected_value_boundary_mismatch ->
      "selected-value-boundary-mismatch"
  | Map_lookup_selected_value_wrong_domain -> "selected-value-wrong-domain"
  | Map_lookup_selected_entry_material_mismatch ->
      "selected-entry-material-mismatch"
  | Map_lookup_malformed_membership_proof_contract ->
      "malformed-membership-proof-contract"
  | Map_lookup_malformed_selected_value_membership_binding_contract ->
      "malformed-selected-value-membership-binding-contract"

let map_lookup_fail_closed_failure_code = function
  | Map_lookup_missing_selected_key ->
      "official-proof-runner-replay-map-lookup-key-not-found"
  | Map_lookup_missing_selected_key_row ->
      "official-proof-runner-replay-map-lookup-selected-key-not-found"
  | Map_lookup_missing_selected_key_boundary ->
      "official-proof-runner-replay-map-lookup-selected-key-boundary-missing"
  | Map_lookup_missing_map_boundary ->
      "official-proof-runner-replay-map-lookup-boundary-not-found"
  | Map_lookup_missing_snapshot ->
      "official-proof-runner-replay-map-lookup-snapshot-not-found"
  | Map_lookup_duplicate_normalized_key ->
      "official-proof-runner-replay-duplicate-map-key"
  | Map_lookup_selected_key_unfingerprintable ->
      "official-proof-runner-replay-map-lookup-selected-key-unfingerprintable"
  | Map_lookup_missing_map_value ->
      "official-proof-runner-replay-missing-map-value"
  | Map_lookup_missing_selected_value_boundary ->
      "official-proof-runner-replay-map-lookup-selected-value-boundary-missing"
  | Map_lookup_selected_value_boundary_mismatch ->
      "official-proof-runner-replay-map-lookup-selected-value-boundary-mismatch"
  | Map_lookup_selected_value_wrong_domain ->
      "official-proof-runner-replay-missing-integer"
  | Map_lookup_selected_entry_material_mismatch ->
      "official-proof-runner-replay-map-lookup-selected-entry-material-mismatch"
  | Map_lookup_malformed_membership_proof_contract ->
      "official-proof-runner-replay-map-lookup-membership-proof-contract-malformed"
  | Map_lookup_malformed_selected_value_membership_binding_contract ->
      "official-proof-runner-replay-map-lookup-selected-value-membership-binding-contract-malformed"

let map_lookup_fail_closed_source_construct = function
  | Map_lookup_missing_selected_key -> "mapLookupEvidence.balances"
  | Map_lookup_missing_selected_key_row -> "mapLookupEvidence.account_key"
  | Map_lookup_missing_selected_key_boundary ->
      "mapLookupEvidence.balances.selectedKey"
  | Map_lookup_missing_map_boundary ->
      "inputAdapterContract.ledgerSnapshots.balances"
  | Map_lookup_missing_snapshot -> "ledgerSnapshots.balances"
  | Map_lookup_duplicate_normalized_key -> "ledgerSnapshots.balances"
  | Map_lookup_selected_key_unfingerprintable ->
      "mapLookupEvidence.balances.selectedKey.boundaryKind"
  | Map_lookup_missing_map_value -> "ledgerSnapshots.balances.entry1"
  | Map_lookup_missing_selected_value_boundary ->
      "mapLookupEvidence.balances.selectedValueBoundary"
  | Map_lookup_selected_value_boundary_mismatch ->
      "mapLookupEvidence.balances.selectedValueBoundary"
  | Map_lookup_selected_value_wrong_domain -> "ledgerSnapshots.balances.value1"
  | Map_lookup_selected_entry_material_mismatch ->
      "derivedProofInputs.map-lookup-selected-entry-commitment.selectedEntryCommitmentMaterialDigest"
  | Map_lookup_malformed_membership_proof_contract ->
      "mapLookupEvidence.balances.membershipProof"
  | Map_lookup_malformed_selected_value_membership_binding_contract ->
      "mapLookupEvidence.balances.selectedValueMembershipBinding"

let map_lookup_fail_closed_fixture case =
  let case_name = map_lookup_fail_closed_case_name case in
  {
    map_lookup_fixture_id =
      "model:artifact:midnight:map-lookup-fail-closed:" ^ case_name;
    map_lookup_case = case;
    map_lookup_case_name = case_name;
    abi_fixture_name = "ledger-map-lookup";
    contract_name = "LEDGER-MAP-LOOKUP";
    circuit_name = "lookup_balance";
    map_name = "balances";
    selected_key_compact_name = "account_key";
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    expected_failure =
      {
        failure_id = "model:failure:midnight:map-lookup-fail-closed:" ^ case_name;
        phase = Phase_input_adapter;
        diagnostic_code = map_lookup_fail_closed_failure_code case;
        source_construct = map_lookup_fail_closed_source_construct case;
        private_data_must_be_redacted = true;
      };
  }

let map_lookup_fail_closed_fixtures () =
  [
    Map_lookup_missing_selected_key;
    Map_lookup_missing_selected_key_row;
    Map_lookup_missing_selected_key_boundary;
    Map_lookup_missing_map_boundary;
    Map_lookup_missing_snapshot;
    Map_lookup_duplicate_normalized_key;
    Map_lookup_selected_key_unfingerprintable;
    Map_lookup_missing_map_value;
    Map_lookup_missing_selected_value_boundary;
    Map_lookup_selected_value_boundary_mismatch;
    Map_lookup_selected_value_wrong_domain;
    Map_lookup_selected_entry_material_mismatch;
    Map_lookup_malformed_membership_proof_contract;
    Map_lookup_malformed_selected_value_membership_binding_contract;
  ]
  |> List.map map_lookup_fail_closed_fixture

let map_proof_output_case_name = function
  | Map_proof_output_missing_section -> "missing-map-ledger-writes"
  | Map_proof_output_missing_event -> "missing-map-ledger-write"
  | Map_proof_output_missing_write_event_id -> "missing-write-event-id"
  | Map_proof_output_duplicate_write_event_id -> "duplicate-write-event-id"
  | Map_proof_output_missing_key -> "missing-key"
  | Map_proof_output_missing_value -> "missing-value"
  | Map_proof_output_numeric_value -> "numeric-value"
  | Map_proof_output_duplicate_normalized_key -> "duplicate-normalized-key"

let map_proof_output_failure_code = function
  | Map_proof_output_missing_section ->
      "official-proof-runner-output-map-ledger-writes-missing"
  | Map_proof_output_missing_event ->
      "official-proof-runner-output-missing-map-ledger-write"
  | Map_proof_output_missing_write_event_id ->
      "official-proof-runner-output-row-missing-write-event-id"
  | Map_proof_output_duplicate_write_event_id ->
      "official-proof-runner-output-duplicate-map-ledger-write"
  | Map_proof_output_missing_key ->
      "official-proof-runner-output-missing-map-key"
  | Map_proof_output_missing_value ->
      "official-proof-runner-output-missing-map-value"
  | Map_proof_output_numeric_value ->
      "official-proof-runner-output-integer-not-string"
  | Map_proof_output_duplicate_normalized_key ->
      "official-proof-runner-output-duplicate-map-key"

let map_proof_output_source_construct = function
  | Map_proof_output_missing_section -> "proofOutput.mapLedgerWrites"
  | Map_proof_output_missing_event ->
      "proofOutput.mapLedgerWrites.ledger-write-event:balances:2"
  | Map_proof_output_missing_write_event_id ->
      "proofOutput.mapLedgerWrites.writeEventId"
  | Map_proof_output_duplicate_write_event_id ->
      "proofOutput.mapLedgerWrites.writeEventId"
  | Map_proof_output_missing_key ->
      "proofOutput.mapLedgerWrites.ledger-write-event:balances:1.key"
  | Map_proof_output_missing_value ->
      "proofOutput.mapLedgerWrites.ledger-write-event:balances:1.value"
  | Map_proof_output_numeric_value ->
      "proofOutput.mapLedgerWrites.ledger-write-event:balances:1.value"
  | Map_proof_output_duplicate_normalized_key ->
      "proofOutput.mapLedgerWrites.balances"

let map_proof_output_fixture case =
  let case_name = map_proof_output_case_name case in
  {
    map_proof_output_fixture_id =
      "model:artifact:midnight:map-proof-output:" ^ case_name;
    map_proof_output_case = case;
    map_proof_output_case_name = case_name;
    abi_fixture_name = "ledger-map-proof-output";
    contract_name = "LEDGER-MAP-PROOF-OUTPUT";
    circuit_name = "set_balance";
    map_name = "balances";
    duplicate_key_digest_algorithm =
      "sha256-normalized-proof-output-value-fingerprint-v1";
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    expected_failure =
      {
        failure_id = "model:failure:midnight:map-proof-output:" ^ case_name;
        phase = Phase_proof_output;
        diagnostic_code = map_proof_output_failure_code case;
        source_construct = map_proof_output_source_construct case;
        private_data_must_be_redacted = true;
      };
  }

let map_proof_output_fixtures () =
  [
    Map_proof_output_missing_section;
    Map_proof_output_missing_event;
    Map_proof_output_missing_write_event_id;
    Map_proof_output_duplicate_write_event_id;
    Map_proof_output_missing_key;
    Map_proof_output_missing_value;
    Map_proof_output_numeric_value;
    Map_proof_output_duplicate_normalized_key;
  ]
  |> List.map map_proof_output_fixture

let unsupported_direct_function_call_fixture () =
  {
    unsupported_function_fixture_id =
      "model:artifact:midnight:direct-emitter:unsupported-function-call";
    contract_name = "GENERATED-UNSUPPORTED-FUNCTION-CALL";
    circuit_source_name = "HASH-ONCE";
    circuit_name = "hash_once";
    function_name = "poseidon_hash";
    compact_expression = "poseidon_hash(source_value)";
    argument_expression_ids = [ "expr-0003" ];
    argument_input_wire_ids = [ "wire-0005" ];
    output_wire_id = "wire-0003";
    expression_type = "Bytes<32>";
    target = Midnight_zkir_v1;
    backend_mode = Experimental_direct_handoff;
    expected_blocker = "unsupported-function-call";
    expected_diagnostic_code = "MIDNIGHT-DIRECT-UNSUPPORTED-FUNCTION-CALL";
    expected_failure =
      {
        failure_id =
          "model:failure:midnight:direct-emitter:unsupported-function-call";
        phase = Phase_emitter_unsupported;
        diagnostic_code = "MIDNIGHT-DIRECT-UNSUPPORTED-FUNCTION-CALL";
        source_construct = "wire.expr.function-call:poseidon_hash";
        private_data_must_be_redacted = false;
      };
  }

let unsupported_direct_compact_expression_fixture () =
  {
    unsupported_compact_expression_fixture_id =
      "model:artifact:midnight:direct-emitter:unsupported-compact-expression";
    contract_name = "GENERATED-UNSUPPORTED-COMPACT-EXPRESSION";
    circuit_source_name = "OPAQUE-EXPRESSION";
    circuit_name = "opaque_expression";
    compact_expression = "source_value::opaque";
    output_wire_id = "wire-0003";
    expression_type = "Bytes<32>";
    target = Midnight_zkir_v1;
    backend_mode = Experimental_direct_handoff;
    expected_blocker = "unsupported-compact-expression-shape";
    expected_diagnostic_code =
      "MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE";
    expected_failure =
      {
        failure_id =
          "model:failure:midnight:direct-emitter:unsupported-compact-expression";
        phase = Phase_emitter_unsupported;
        diagnostic_code =
          "MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE";
        source_construct = "wire.expr.compact-expression:source_value::opaque";
        private_data_must_be_redacted = false;
      };
  }

let structured_blocked_map_lookup_fixture () =
  {
    structured_map_lookup_fixture_id =
      "model:artifact:midnight:direct-emitter:structured-blocked-map-lookup";
    contract_name = "LEDGER-MAP-LOOKUP";
    circuit_source_name = "LOOKUP-BALANCE";
    circuit_name = "lookup_balance";
    source_expression = "BALANCES(ACCOUNT-KEY)";
    direct_source_expression = "balances(ACCOUNT-KEY)";
    compact_expression = "balances.lookup(account_key)";
    map_name = "balances";
    map_type = "Map<Bytes<32>, Uint<64>>";
    key_source_name = "ACCOUNT-KEY";
    key_compact_name = "account_key";
    key_type = "Bytes<32>";
    value_type = "Uint<64>";
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    expected_plan_status = "plan-only";
    expected_encoder_status = "encoder-input-ready";
    expected_official_text_status = "official-text-candidate-ready";
    expected_raw_zkir_emitted = false;
    expected_official_zkir = false;
    expected_official_ir_source_ready = false;
    expected_lowering_status = "blocked-map-proof-semantics-not-lowered";
    expected_read_only_lookup_evidence_status =
      "adapter-read-only-map-lookup-evidence-complete";
    expected_read_only_lookup_evidence_promotion_status =
      "blocked-official-map-membership-proof-not-lowered";
    expected_membership_proof_status =
      "adapter-membership-proof-witness-input-materialized";
    expected_membership_proof_semantic_binding_status =
      "blocked-official-map-membership-proof-constraints-not-lowered";
    expected_selected_value_membership_binding_status =
      "adapter-selected-value-membership-binding-witness-input-materialized";
    expected_selected_value_membership_binding_semantic_binding_status =
      "blocked-official-selected-value-membership-binding-constraints-not-lowered";
    expected_ir_source_blockers =
      [
        "official-irsource-map-lookup-membership-proof-constraints-not-lowered";
        "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered";
      ];
    forbidden_status_fragments =
      [ "pretend-promoted"; "release-ready"; "officialZkirPromoted\": true" ];
  }

let validate_malformed_direct_emitter_fixture
    (fixture : malformed_direct_emitter_fixture) =
  let failure = fixture.expected_failure in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner:fixture.malformed_fixture_id
          ~code:"CABOL-MODEL-ARTIFACT-TARGET"
          ~message:
            "malformed direct-emitter fixtures must target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner:fixture.malformed_fixture_id
          ~code:"CABOL-MODEL-ARTIFACT-BACKEND"
          ~message:
            "malformed direct-emitter fixtures must use official-direct-zkir";
      ]
  in
  let phase =
    if failure.phase = Phase_artifact_lifecycle then []
    else
      [
        violation ~owner:fixture.malformed_fixture_id
          ~code:"CABOL-MODEL-ARTIFACT-PHASE"
          ~message:
            "malformed direct-emitter rows are artifact-shape failures";
      ]
  in
  let status =
    if
      String.equal fixture.expected_status "blocked-by-malformed-typed-model"
      && String.equal fixture.expected_validation_status
           "blocked-by-malformed-typed-model"
    then []
    else
      [
        violation ~owner:fixture.malformed_fixture_id
          ~code:"CABOL-MODEL-ARTIFACT-STATUS"
          ~message:
            "malformed direct-emitter fixtures must fail closed before emission";
      ]
  in
  let issue =
    if
      List.exists
        (String.equal failure.diagnostic_code)
        fixture.expected_issue_reasons
    then []
    else
      [
        violation ~owner:fixture.malformed_fixture_id
          ~code:"CABOL-MODEL-ARTIFACT-DIAGNOSTIC"
          ~message:
            "expected failure diagnostic must be one of the typed-row issue \
             reasons";
      ]
  in
  let source =
    if
      String.trim fixture.source_encoder_input <> ""
      && String.trim fixture.contract_name <> ""
      && String.trim fixture.circuit_name <> ""
    then []
    else
      [
        violation ~owner:fixture.malformed_fixture_id
          ~code:"CABOL-MODEL-ARTIFACT-SOURCE"
          ~message:
            "malformed direct-emitter fixtures must name their source artifact, \
             contract, and circuit";
      ]
  in
  target @ backend @ phase @ status @ issue @ source

let validate_unsupported_direct_function_call_fixture
    (fixture : unsupported_direct_function_call_fixture) =
  let failure = fixture.expected_failure in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner:fixture.unsupported_function_fixture_id
          ~code:"CABOL-MODEL-UNSUPPORTED-FUNCTION-TARGET"
          ~message:"unsupported function-call fixtures target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Experimental_direct_handoff then []
    else
      [
        violation ~owner:fixture.unsupported_function_fixture_id
          ~code:"CABOL-MODEL-UNSUPPORTED-FUNCTION-BACKEND"
          ~message:
            "unsupported function-call fixtures exercise the experimental \
             direct handoff";
      ]
  in
  let phase =
    if failure.phase = Phase_emitter_unsupported then []
    else
      [
        violation ~owner:fixture.unsupported_function_fixture_id
          ~code:"CABOL-MODEL-UNSUPPORTED-FUNCTION-PHASE"
          ~message:
            "unsupported function-call fixtures must fail in emitter-unsupported";
      ]
  in
  let code =
    if String.equal failure.diagnostic_code fixture.expected_diagnostic_code then
      []
    else
      [
        violation ~owner:fixture.unsupported_function_fixture_id
          ~code:"CABOL-MODEL-UNSUPPORTED-FUNCTION-DIAGNOSTIC"
          ~message:
            "unsupported function-call fixture expected failure must use its \
             stable diagnostic code";
      ]
  in
  let structure =
    if
      String.trim fixture.function_name <> ""
      && String.trim fixture.compact_expression <> ""
      && fixture.argument_expression_ids <> []
      && fixture.argument_input_wire_ids <> []
      && String.trim fixture.output_wire_id <> ""
      && String.trim fixture.expression_type <> ""
      && String.trim fixture.expected_blocker <> ""
    then []
    else
      [
        violation ~owner:fixture.unsupported_function_fixture_id
          ~code:"CABOL-MODEL-UNSUPPORTED-FUNCTION-SHAPE"
          ~message:
            "unsupported function-call fixtures must preserve name, arguments, \
             output wire, type, and blocker metadata";
      ]
  in
  target @ backend @ phase @ code @ structure

let validate_unsupported_direct_compact_expression_fixture
    (fixture : unsupported_direct_compact_expression_fixture) =
  let failure = fixture.expected_failure in
  let owner = fixture.unsupported_compact_expression_fixture_id in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-UNSUPPORTED-EXPRESSION-TARGET"
          ~message:
            "unsupported compact-expression fixtures target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Experimental_direct_handoff then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-UNSUPPORTED-EXPRESSION-BACKEND"
          ~message:
            "unsupported compact-expression fixtures exercise the experimental \
             direct handoff";
      ]
  in
  let phase =
    if failure.phase = Phase_emitter_unsupported then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-UNSUPPORTED-EXPRESSION-PHASE"
          ~message:
            "unsupported compact-expression fixtures must fail in \
             emitter-unsupported";
      ]
  in
  let code =
    if String.equal failure.diagnostic_code fixture.expected_diagnostic_code then
      []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-UNSUPPORTED-EXPRESSION-DIAGNOSTIC"
          ~message:
            "unsupported compact-expression fixture expected failure must use \
             its stable diagnostic code";
      ]
  in
  let structure =
    if
      String.trim fixture.compact_expression <> ""
      && String.trim fixture.output_wire_id <> ""
      && String.trim fixture.expression_type <> ""
      && String.trim fixture.expected_blocker <> ""
      && not (contains_text "fallback" fixture.expected_blocker)
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-UNSUPPORTED-EXPRESSION-SHAPE"
          ~message:
            "unsupported compact-expression fixtures must preserve expression, \
             output wire, type, and non-fallback blocker metadata";
      ]
  in
  target @ backend @ phase @ code @ structure

let validate_structured_blocked_map_lookup_fixture
    (fixture : structured_blocked_map_lookup_fixture) =
  let owner = fixture.structured_map_lookup_fixture_id in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-TARGET"
          ~message:"structured map-lookup fixtures target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-BACKEND"
          ~message:
            "structured map-lookup fixtures exercise official-direct-zkir \
             evidence handoff";
      ]
  in
  let identity =
    if
      String.equal fixture.contract_name "LEDGER-MAP-LOOKUP"
      && String.equal fixture.circuit_name "lookup_balance"
      && String.equal fixture.map_name "balances"
      && String.equal fixture.key_compact_name "account_key"
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-IDENTITY"
          ~message:
            "structured map-lookup fixture must identify \
             LEDGER-MAP-LOOKUP.lookup_balance and BALANCES(ACCOUNT-KEY)";
      ]
  in
  let shape =
    if
      String.equal fixture.source_expression "BALANCES(ACCOUNT-KEY)"
      && String.equal fixture.direct_source_expression "balances(ACCOUNT-KEY)"
      && String.equal fixture.compact_expression "balances.lookup(account_key)"
      && String.equal fixture.map_type "Map<Bytes<32>, Uint<64>>"
      && String.equal fixture.key_type "Bytes<32>"
      && String.equal fixture.value_type "Uint<64>"
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-SHAPE"
          ~message:
            "structured map-lookup fixture must preserve source expression, \
             Compact expression, map type, key type, and value type";
      ]
  in
  let readiness =
    if
      String.equal fixture.expected_plan_status "plan-only"
      && String.equal fixture.expected_encoder_status "encoder-input-ready"
      && String.equal fixture.expected_official_text_status
           "official-text-candidate-ready"
      && not fixture.expected_raw_zkir_emitted
      && not fixture.expected_official_zkir
      && not fixture.expected_official_ir_source_ready
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-READINESS"
          ~message:
            "structured map-lookup fixture must keep plan/encoder structured \
             while official ZKIR and raw ZKIR remain blocked";
      ]
  in
  let evidence =
    if
      String.equal fixture.expected_lowering_status
        "blocked-map-proof-semantics-not-lowered"
      && String.equal fixture.expected_read_only_lookup_evidence_status
           "adapter-read-only-map-lookup-evidence-complete"
      && String.equal
           fixture.expected_read_only_lookup_evidence_promotion_status
           "blocked-official-map-membership-proof-not-lowered"
      && String.equal fixture.expected_membership_proof_status
           "adapter-membership-proof-witness-input-materialized"
      && String.equal fixture.expected_membership_proof_semantic_binding_status
           "blocked-official-map-membership-proof-constraints-not-lowered"
      && String.equal fixture.expected_selected_value_membership_binding_status
           "adapter-selected-value-membership-binding-witness-input-materialized"
      && String.equal
           fixture
             .expected_selected_value_membership_binding_semantic_binding_status
           "blocked-official-selected-value-membership-binding-constraints-not-lowered"
      && fixture.expected_ir_source_blockers
         = [
             "official-irsource-map-lookup-membership-proof-constraints-not-lowered";
             "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered";
           ]
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-EVIDENCE"
          ~message:
            "structured map-lookup fixture must model complete adapter \
             evidence and blocked official membership semantics";
      ]
  in
  let forbidden =
    if
      fixture.forbidden_status_fragments <> []
      && not
           (List.exists
              (fun fragment ->
                contains_text "promoted" fragment
                && not (contains_text "pretend-promoted" fragment)
                && not (contains_text "officialZkirPromoted" fragment))
              fixture.forbidden_status_fragments)
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-LOOKUP-FORBIDDEN-STATUS"
          ~message:
            "structured map-lookup fixture must forbid accidental promoted or \
             release-ready statuses";
      ]
  in
  target @ backend @ identity @ shape @ readiness @ evidence @ forbidden

let validate_map_abi_contract_fixture (fixture : map_abi_contract_fixture) =
  let failure = fixture.expected_failure in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-TARGET"
          ~message:"map ABI contract fixtures must target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-BACKEND"
          ~message:
            "map ABI contract fixtures must use official-direct-zkir";
      ]
  in
  let phase =
    if failure.phase = Phase_input_adapter then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-PHASE"
          ~message:"map ABI contract fixtures must fail in input-adapter";
      ]
  in
  let field =
    if
      String.equal fixture.contract_field
        (map_abi_contract_field fixture.map_abi_field)
    then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-FIELD"
          ~message:"map ABI contract fixture field does not match its case";
      ]
  in
  let expected_code =
    if
      String.equal failure.diagnostic_code
        (map_abi_contract_failure_code fixture.map_abi_field
           fixture.map_abi_shape)
    then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-DIAGNOSTIC"
          ~message:
            "map ABI contract fixture expected failure code does not match \
             its case";
      ]
  in
  let source_construct =
    let expected_source_construct =
      match fixture.nested_field with
      | Some nested -> "mapLookupEvidence." ^ fixture.contract_field ^ "." ^ nested
      | None -> "mapLookupEvidence." ^ fixture.contract_field
    in
    if
      String.equal failure.source_construct expected_source_construct
    then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-SOURCE"
          ~message:
            "map ABI contract fixture must identify the mutated evidence \
             field";
      ]
  in
  let redaction =
    if failure.private_data_must_be_redacted then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-REDACTION"
          ~message:
            "map ABI contract fixtures must require replay payload redaction";
      ]
  in
  let status_field, status_value =
    map_abi_contract_redacted_status fixture.map_abi_field
  in
  let status =
    if
      String.equal fixture.expected_redacted_status_field status_field
      && String.equal fixture.expected_redacted_status status_value
    then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-STATUS"
          ~message:
            "map ABI contract fixture redacted status does not match its case";
      ]
  in
  let case_name =
    if
      String.equal fixture.map_abi_case_name
        (map_abi_contract_case_name fixture.map_abi_field fixture.map_abi_shape)
    then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-CASE"
          ~message:
            "map ABI contract fixture case name does not match its field and \
             malformed shape";
      ]
  in
  let nested =
    match (fixture.map_abi_shape, fixture.nested_field) with
    | Map_abi_contract_malformed_nested_field, Some nested
      when String.equal nested
             (map_abi_contract_nested_field fixture.map_abi_field) ->
        []
    | Map_abi_contract_missing, None
    | Map_abi_contract_malformed_non_object, None ->
        []
    | _ ->
        [
          violation ~owner:fixture.map_abi_fixture_id
            ~code:"CABOL-MODEL-MAP-ABI-NESTED-FIELD"
            ~message:
              "map ABI nested malformed fixtures must identify the expected \
               nested field, while whole-contract fixtures must not";
        ]
  in
  let names =
    if
      String.trim fixture.map_abi_case_name <> ""
      && String.trim fixture.abi_fixture_name <> ""
      && String.trim fixture.contract_name <> ""
      && String.trim fixture.circuit_name <> ""
      && String.trim fixture.map_name <> ""
    then []
    else
      [
        violation ~owner:fixture.map_abi_fixture_id
          ~code:"CABOL-MODEL-MAP-ABI-NAMES"
          ~message:
            "map ABI contract fixtures must name their case, ABI, contract, \
             circuit, and map";
      ]
  in
  validate_expected_failure_shape fixture.map_abi_fixture_id
    (Expect_failure failure)
  @ target @ backend @ phase @ field @ expected_code @ source_construct
  @ redaction @ status @ case_name @ nested @ names

let validate_map_proof_spoof_fixture (fixture : map_proof_spoof_fixture) =
  let failure = fixture.expected_failure in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner:fixture.map_spoof_fixture_id
          ~code:"CABOL-MODEL-MAP-SPOOF-TARGET"
          ~message:"map proof spoof fixtures must target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner:fixture.map_spoof_fixture_id
          ~code:"CABOL-MODEL-MAP-SPOOF-BACKEND"
          ~message:"map proof spoof fixtures must use official-direct-zkir";
      ]
  in
  let phase =
    if failure.phase = Phase_input_adapter then []
    else
      [
        violation ~owner:fixture.map_spoof_fixture_id
          ~code:"CABOL-MODEL-MAP-SPOOF-PHASE"
          ~message:"map proof spoof fixtures must fail in input-adapter";
      ]
  in
  let expected =
    if
      String.equal fixture.map_spoof_case_name
        (map_proof_spoof_case_name fixture.map_spoof_case)
      && String.equal fixture.expected_section
           (map_proof_spoof_expected_section fixture.map_spoof_case)
      && fixture.expected_field
         = map_proof_spoof_expected_field fixture.map_spoof_case
      && String.equal failure.diagnostic_code
           (map_proof_spoof_failure_code fixture.map_spoof_case)
      && String.equal failure.source_construct
           (map_proof_spoof_source_construct fixture.map_spoof_case)
    then []
    else
      [
        violation ~owner:fixture.map_spoof_fixture_id
          ~code:"CABOL-MODEL-MAP-SPOOF-CASE"
          ~message:
            "map proof spoof fixture metadata must match its spoof case";
      ]
  in
  let redaction =
    if failure.private_data_must_be_redacted then []
    else
      [
        violation ~owner:fixture.map_spoof_fixture_id
          ~code:"CABOL-MODEL-MAP-SPOOF-REDACTION"
          ~message:"map proof spoof fixtures must require payload redaction";
      ]
  in
  let names =
    if
      String.trim fixture.map_spoof_case_name <> ""
      && String.trim fixture.abi_fixture_name <> ""
      && String.trim fixture.contract_name <> ""
      && String.trim fixture.circuit_name <> ""
      && String.trim fixture.map_name <> ""
    then []
    else
      [
        violation ~owner:fixture.map_spoof_fixture_id
          ~code:"CABOL-MODEL-MAP-SPOOF-NAMES"
          ~message:
            "map proof spoof fixtures must name their case, ABI, contract, \
             circuit, and map";
      ]
  in
  validate_expected_failure_shape fixture.map_spoof_fixture_id
    (Expect_failure failure)
  @ target @ backend @ phase @ expected @ redaction @ names

let validate_map_lookup_fail_closed_fixture
    (fixture : map_lookup_fail_closed_fixture) =
  let failure = fixture.expected_failure in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner:fixture.map_lookup_fixture_id
          ~code:"CABOL-MODEL-MAP-LOOKUP-FAIL-CLOSED-TARGET"
          ~message:
            "map lookup fail-closed fixtures must target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner:fixture.map_lookup_fixture_id
          ~code:"CABOL-MODEL-MAP-LOOKUP-FAIL-CLOSED-BACKEND"
          ~message:
            "map lookup fail-closed fixtures must use official-direct-zkir";
      ]
  in
  let phase =
    if failure.phase = Phase_input_adapter then []
    else
      [
        violation ~owner:fixture.map_lookup_fixture_id
          ~code:"CABOL-MODEL-MAP-LOOKUP-FAIL-CLOSED-PHASE"
          ~message:"map lookup fail-closed fixtures must fail in input-adapter";
      ]
  in
  let expected =
    if
      String.equal fixture.map_lookup_case_name
        (map_lookup_fail_closed_case_name fixture.map_lookup_case)
      && String.equal failure.diagnostic_code
           (map_lookup_fail_closed_failure_code fixture.map_lookup_case)
      && String.equal failure.source_construct
           (map_lookup_fail_closed_source_construct fixture.map_lookup_case)
    then []
    else
      [
        violation ~owner:fixture.map_lookup_fixture_id
          ~code:"CABOL-MODEL-MAP-LOOKUP-FAIL-CLOSED-CASE"
          ~message:
            "map lookup fail-closed fixture metadata must match its case";
      ]
  in
  let redaction =
    if failure.private_data_must_be_redacted then []
    else
      [
        violation ~owner:fixture.map_lookup_fixture_id
          ~code:"CABOL-MODEL-MAP-LOOKUP-FAIL-CLOSED-REDACTION"
          ~message:
            "map lookup fail-closed fixtures must require payload redaction";
      ]
  in
  let names =
    if
      String.trim fixture.map_lookup_case_name <> ""
      && String.trim fixture.abi_fixture_name <> ""
      && String.trim fixture.contract_name <> ""
      && String.trim fixture.circuit_name <> ""
      && String.trim fixture.map_name <> ""
      && String.trim fixture.selected_key_compact_name <> ""
    then []
    else
      [
        violation ~owner:fixture.map_lookup_fixture_id
          ~code:"CABOL-MODEL-MAP-LOOKUP-FAIL-CLOSED-NAMES"
          ~message:
            "map lookup fail-closed fixtures must name their case, ABI, \
             contract, circuit, map, and selected key";
      ]
  in
  validate_expected_failure_shape fixture.map_lookup_fixture_id
    (Expect_failure failure)
  @ target @ backend @ phase @ expected @ redaction @ names

let validate_map_proof_output_fixture (fixture : map_proof_output_fixture) =
  let failure = fixture.expected_failure in
  let target =
    if fixture.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner:fixture.map_proof_output_fixture_id
          ~code:"CABOL-MODEL-MAP-PROOF-OUTPUT-TARGET"
          ~message:"map proof-output fixtures must target MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if fixture.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner:fixture.map_proof_output_fixture_id
          ~code:"CABOL-MODEL-MAP-PROOF-OUTPUT-BACKEND"
          ~message:"map proof-output fixtures must use official-direct-zkir";
      ]
  in
  let phase =
    if failure.phase = Phase_proof_output then []
    else
      [
        violation ~owner:fixture.map_proof_output_fixture_id
          ~code:"CABOL-MODEL-MAP-PROOF-OUTPUT-PHASE"
          ~message:"map proof-output fixtures must fail in proof-output";
      ]
  in
  let expected =
    if
      String.equal fixture.map_proof_output_case_name
        (map_proof_output_case_name fixture.map_proof_output_case)
      && String.equal failure.diagnostic_code
           (map_proof_output_failure_code fixture.map_proof_output_case)
      && String.equal failure.source_construct
           (map_proof_output_source_construct fixture.map_proof_output_case)
    then []
    else
      [
        violation ~owner:fixture.map_proof_output_fixture_id
          ~code:"CABOL-MODEL-MAP-PROOF-OUTPUT-CASE"
          ~message:"map proof-output fixture metadata must match its case";
      ]
  in
  let redaction =
    if failure.private_data_must_be_redacted then []
    else
      [
        violation ~owner:fixture.map_proof_output_fixture_id
          ~code:"CABOL-MODEL-MAP-PROOF-OUTPUT-REDACTION"
          ~message:"map proof-output fixtures must require payload redaction";
      ]
  in
  let names =
    if
      String.trim fixture.map_proof_output_case_name <> ""
      && String.trim fixture.abi_fixture_name <> ""
      && String.trim fixture.contract_name <> ""
      && String.trim fixture.circuit_name <> ""
      && String.trim fixture.map_name <> ""
      && String.trim fixture.duplicate_key_digest_algorithm <> ""
    then []
    else
      [
        violation ~owner:fixture.map_proof_output_fixture_id
          ~code:"CABOL-MODEL-MAP-PROOF-OUTPUT-NAMES"
          ~message:
            "map proof-output fixtures must name their case, ABI, contract, \
             circuit, map, and duplicate-key digest algorithm";
      ]
  in
  validate_expected_failure_shape fixture.map_proof_output_fixture_id
    (Expect_failure failure)
  @ target @ backend @ phase @ expected @ redaction @ names

let division_declarations (division : division) =
  List.concat_map
    (fun (section : section) -> section.declarations)
    division.sections

let entry_declarations (program : program) =
  List.concat_map (fun entry -> entry.public_arguments) program.entry_points

let program_declarations (program : program) =
  program.declarations
  @ List.concat_map division_declarations program.divisions
  @ entry_declarations program

let validate_program (program : program) =
  let declarations = program_declarations program in
  let has_invalid_profile =
    List.exists invalid_profile_declaration declarations
  in
  validate_target program
  @ validate_invalid_profile_expected_failure program.program_id
      program.expected_outcome has_invalid_profile
  @ validate_expected_failure_shape program.program_id program.expected_outcome
  @ List.concat_map (validate_declaration ~target:program.target) declarations
  @ List.concat_map validate_scenario program.scenarios

let validate_source_syntax_case syntax_case =
  let owner = syntax_case.source_syntax_id in
  let nonempty field_name value =
    if String.trim value <> "" then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-FIELD"
          ~message:
            (Printf.sprintf "generated source-syntax case must set %s"
               field_name);
      ]
  in
  let target =
    if syntax_case.source_syntax_target = Cardano_uplc_v3 then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-TARGET"
          ~message:
            "generated source-syntax parser fixtures currently target \
             CARDANO-UPLC-V3";
      ]
  in
  let family =
    let actual_family =
      source_syntax_family_of_shape syntax_case.source_syntax_shape
    in
    if actual_family = syntax_case.source_syntax_family then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-FAMILY"
          ~message:
            "generated source-syntax case family must match its typed shape";
      ]
  in
  let prefixed_id =
    let expected_prefix =
      "model:source-syntax:"
      ^ source_syntax_family_name syntax_case.source_syntax_family
    in
    if has_prefix expected_prefix owner then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-ID"
          ~message:
            "generated source-syntax case ID must derive from the family name";
      ]
  in
  let shape =
    match syntax_case.source_syntax_shape with
    | Source_assert_output_datum_replacing
        { output_index; datum_name; replacements } ->
        (if output_index >= 0 then []
         else
           [
             violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-OUTPUT"
               ~message:"assert-output syntax case needs a non-negative index";
           ])
        @ nonempty "datum_name" datum_name
        @ (if replacements <> [] then []
           else
             [
               violation ~owner
                 ~code:"CABOL-MODEL-SOURCE-SYNTAX-REPLACEMENTS"
                 ~message:
                   "assert-output syntax case must carry at least one datum \
                    replacement";
             ])
        @ List.concat_map
            (fun (field, value) ->
              nonempty "replacement field" field
              @ nonempty "replacement value" value)
            replacements
    | Source_select_reference_input_asset
        {
          binding_name;
          script_binding;
          policy_operand;
          asset_operand;
          datum_field_index;
          datum_expected;
        } ->
        nonempty "binding_name" binding_name
        @ nonempty "script_binding" script_binding
        @ nonempty "policy_operand" policy_operand
        @ nonempty "asset_operand" asset_operand
        @ nonempty "datum_expected" datum_expected
        @
        if datum_field_index >= 0 then []
        else
          [
            violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-DATUM-FIELD"
              ~message:
                "reference-input syntax case needs a non-negative datum-field \
                 index";
          ]
    | Source_theorem_arithmetic_grouping
        { theorem_name; left_operand; grouped_addend; divisor } ->
        nonempty "theorem_name" theorem_name
        @ nonempty "left_operand" left_operand
        @
        if grouped_addend >= 0 && divisor > 0 then []
        else
          [
            violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-ARITHMETIC"
              ~message:
                "theorem arithmetic syntax case needs a non-negative addend and \
                 positive divisor";
          ]
    | Source_map_lookup_iteration
        { map_name; lookup_key; lookup_target; key_var; value_var } ->
        nonempty "map_name" map_name
        @ nonempty "lookup_key" lookup_key
        @ nonempty "lookup_target" lookup_target
        @ nonempty "key_var" key_var
        @ nonempty "value_var" value_var
    | Source_constr_matching { scrutinee; arms; has_when_other } ->
        nonempty "scrutinee" scrutinee
        @ (if arms <> [] then []
           else
             [
               violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-ARMS"
                 ~message:
                   "constr-matching syntax case must carry at least one arm";
             ])
        @ (if has_when_other then []
           else
             [
               violation ~owner
                 ~code:"CABOL-MODEL-SOURCE-SYNTAX-WHEN-OTHER"
                 ~message:
                   "constr-matching syntax case must keep a regression \
                    WHEN OTHER arm";
             ])
        @ List.concat_map
            (fun (tag, binds) ->
              (if tag >= 0 then []
               else
                 [
                   violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-TAG"
                     ~message:"constr-matching arm tags must be non-negative";
                 ])
              @ List.concat_map (nonempty "constr bind") binds)
            arms
  in
  nonempty "source_syntax_id" syntax_case.source_syntax_id
  @ nonempty "source_syntax_contract_name"
      syntax_case.source_syntax_contract_name
  @ target @ family @ prefixed_id @ shape

let validate_source_syntax_negative_case negative_case =
  let owner = negative_case.source_syntax_negative_id in
  let nonempty field_name value =
    if String.trim value <> "" then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-NEGATIVE-FIELD"
          ~message:
            (Printf.sprintf "generated source-syntax negative case must set %s"
               field_name);
      ]
  in
  let base = negative_case.source_syntax_negative_base in
  let expected_family =
    source_syntax_negative_kind_family
      negative_case.source_syntax_negative_kind
  in
  let family =
    if base.source_syntax_family = expected_family then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-NEGATIVE-FAMILY"
          ~message:
            "generated source-syntax negative case kind must match its base \
             family";
      ]
  in
  let prefixed_id =
    let expected_prefix =
      "model:source-syntax:"
      ^ source_syntax_family_name expected_family
      ^ ":negative"
    in
    if has_prefix expected_prefix owner then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-SOURCE-SYNTAX-NEGATIVE-ID"
          ~message:
            "generated source-syntax negative case ID must derive from the \
             family and negative seed kind";
      ]
  in
  nonempty "source_syntax_negative_id"
    negative_case.source_syntax_negative_id
  @ nonempty "source_syntax_negative_expected_parse_code"
      negative_case.source_syntax_negative_expected_parse_code
  @ validate_source_syntax_case base @ family @ prefixed_id

let invariant_violation_summary violation =
  Printf.sprintf "%s:%s:%s" violation.model_id violation.diagnostic_code
    violation.message

let format_invariant_violations violations =
  String.concat "; " (List.map invariant_violation_summary violations)

let id_of_expression = function
  | Expr_integer { expression_id; _ }
  | Expr_boolean { expression_id; _ }
  | Expr_bytes_hex { expression_id; _ }
  | Expr_variable { expression_id; _ }
  | Expr_length_of { expression_id; _ }
  | Expr_index_access { expression_id; _ }
  | Expr_binary_operation { expression_id; _ }
  | Expr_intrinsic_call { expression_id; _ } ->
      expression_id

let rec expression_ids expression =
  let self = [ id_of_expression expression ] in
  match expression with
  | Expr_length_of { receiver; _ } -> self @ expression_ids receiver
  | Expr_index_access { receiver; index; _ } ->
      self @ expression_ids receiver @ expression_ids index
  | Expr_binary_operation { left; right; _ } ->
      self @ expression_ids left @ expression_ids right
  | Expr_intrinsic_call { arguments; _ } ->
      self @ List.concat_map expression_ids arguments
  | Expr_integer _ | Expr_boolean _ | Expr_bytes_hex _ | Expr_variable _ ->
      self

let rec statement_ids = function
  | Stmt_assign { statement_id; target; source; _ }
  | Stmt_disclose { statement_id; source; target; _ } ->
      statement_id :: expression_ids target @ expression_ids source
  | Stmt_string_delimited_by_size { statement_id; target; sources; _ } ->
      statement_id :: expression_ids target @ List.concat_map expression_ids sources
  | Stmt_string_delimited_by_operand
      { statement_id; target; source; delimiter; pointer; _ } ->
      statement_id :: expression_ids target @ expression_ids source
      @ expression_ids delimiter
      @ Option.value (Option.map expression_ids pointer) ~default:[]
  | Stmt_unstring_delimited_by_operand
      { statement_id; source; delimiter; targets; pointer; _ } ->
      statement_id :: expression_ids source @ expression_ids delimiter
      @ List.concat_map expression_ids targets
      @ Option.value (Option.map expression_ids pointer) ~default:[]
  | Stmt_inspect_replacing
      { statement_id; target; search; replacement; _ } ->
      statement_id :: expression_ids target @ expression_ids search
      @ expression_ids replacement
  | Stmt_inspect_tallying { statement_id; target; counter; search; _ } ->
      statement_id :: expression_ids target @ expression_ids counter
      @ expression_ids search
  | Stmt_call { statement_id; arguments; returning; _ } ->
      statement_id
      :: List.concat_map expression_ids arguments
      @ Option.value (Option.map expression_ids returning) ~default:[]
  | Stmt_reject { statement_id; failure; _ } ->
      [ statement_id; failure.failure_id ]
  | Stmt_if
      {
        statement_id;
        condition;
        then_statements;
        else_statements;
        _;
      } ->
      statement_id :: expression_ids condition
      @ List.concat_map statement_ids then_statements
      @ List.concat_map statement_ids else_statements
  | Stmt_return { statement_id; value; _ } ->
      statement_id :: expression_ids value
  | Stmt_exit_circuit { statement_id } -> [ statement_id ]
  | Stmt_goback { statement_id } -> [ statement_id ]

let scenario_value_id = function
  | Scenario_integer { value_id; _ }
  | Scenario_integer_text { value_id; _ }
  | Scenario_boolean { value_id; _ }
  | Scenario_field_integer_text { value_id; _ }
  | Scenario_bytes_hex { value_id; _ }
  | Scenario_vector_elements { value_id; _ }
  | Scenario_map_entries { value_id; _ } ->
      value_id

let rec scenario_value_ids = function
  | Scenario_integer { value_id; _ }
  | Scenario_integer_text { value_id; _ }
  | Scenario_boolean { value_id; _ }
  | Scenario_field_integer_text { value_id; _ }
  | Scenario_bytes_hex { value_id; _ } ->
      [ value_id ]
  | Scenario_vector_elements { value_id; elements; _ } ->
      value_id :: List.concat_map scenario_value_ids elements
  | Scenario_map_entries { value_id; entries; _ } ->
      value_id
      :: List.concat_map
           (fun entry ->
             entry.map_entry_id
             :: scenario_value_ids entry.key
             @ scenario_value_ids entry.value)
           entries

let expected_outcome_ids = function
  | Expect_success { outcome_id; _ } -> [ outcome_id ]
  | Expect_failure failure -> [ failure.failure_id ]

let declaration_ids declaration = [ declaration.declaration_id ]

let entry_point_ids entry =
  entry.entry_id
  :: List.concat_map declaration_ids entry.public_arguments
  @ List.concat_map statement_ids entry.statements
  @ expected_outcome_ids entry.expected_outcome

let section_ids section =
  section.section_id
  :: List.concat_map declaration_ids section.declarations
  @ List.concat_map entry_point_ids section.entries

let division_ids division =
  division.division_id :: List.concat_map section_ids division.sections

let scenario_ids scenario =
  scenario.scenario_id
  :: List.concat_map
       (fun input ->
         [ input.input_id; input.declaration.declaration_id ]
         @ scenario_value_ids input.value)
       scenario.inputs
  @ expected_outcome_ids scenario.expected_outcome

let all_model_ids program =
  program.program_id
  :: List.concat_map division_ids program.divisions
  @ List.concat_map declaration_ids program.declarations
  @ List.concat_map entry_point_ids program.entry_points
  @ List.concat_map scenario_ids program.scenarios
  @ expected_outcome_ids program.expected_outcome

let duplicate_ids ids =
  let counts = Hashtbl.create 64 in
  List.iter
    (fun id ->
      let count = Option.value (Hashtbl.find_opt counts id) ~default:0 in
      Hashtbl.replace counts id (count + 1))
    ids;
  Hashtbl.fold
    (fun id count acc -> if count > 1 then id :: acc else acc)
    counts []
  |> List.sort String.compare

let model_has_unique_ids program =
  duplicate_ids (all_model_ids program) = []

let success id =
  Expect_success { outcome_id = id; return_value = None; ledger_writes = [] }

let generated_source_syntax_cases =
  [
    {
      source_syntax_id =
        "model:source-syntax:assert-output-datum-replacing:positive";
      source_syntax_family = Source_syntax_assert_output_datum_replacing;
      source_syntax_contract_name = "GENERATED-ASSERT-OUTPUT-REPLACING";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_assert_output_datum_replacing
          {
            output_index = 0;
            datum_name = "POOL-DATUM";
            replacements = [ ("RESERVE-A", "NEXT-RESERVE") ];
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:select-reference-input-asset:positive";
      source_syntax_family = Source_syntax_select_reference_input_asset;
      source_syntax_contract_name = "GENERATED-SELECT-REFERENCE-ASSET";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_select_reference_input_asset
          {
            binding_name = "PRICE-FEED";
            script_binding = "ORACLE-SCRIPT";
            policy_operand = "REF-POLICY";
            asset_operand = "REF-NAME";
            datum_field_index = 0;
            datum_expected = "ROUND-ID";
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:theorem-arithmetic-grouping:positive";
      source_syntax_family = Source_syntax_theorem_arithmetic_grouping;
      source_syntax_contract_name = "GENERATED-THEOREM-ARITHMETIC";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_theorem_arithmetic_grouping
          {
            theorem_name = "GENERATED-ARITHMETIC-GROUPING";
            left_operand = "DEADLINE-TIMESTAMP";
            grouped_addend = 1;
            divisor = 2;
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:map-lookup-iteration:positive";
      source_syntax_family = Source_syntax_map_lookup_iteration;
      source_syntax_contract_name = "GENERATED-MAP-LOOKUP-ITERATION";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_map_lookup_iteration
          {
            map_name = "BALANCES";
            lookup_key = "ACCOUNT-KEY";
            lookup_target = "BALANCE-VALUE";
            key_var = "ACCOUNT-KEY";
            value_var = "BALANCE-VALUE";
          };
    };
    {
      source_syntax_id = "model:source-syntax:constr-matching:positive";
      source_syntax_family = Source_syntax_constr_matching;
      source_syntax_contract_name = "GENERATED-CONSTR-MATCHING";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_constr_matching
          {
            scrutinee = "RAW-DATUM";
            arms = [ (0, [ "_"; "RAW-FIELD"; "WS-AMOUNT" ]) ];
            has_when_other = true;
          };
    };
  ]

let generated_source_syntax_regression_cases =
  [
    {
      source_syntax_id =
        "model:source-syntax:assert-output-datum-replacing:regression:multi-field";
      source_syntax_family = Source_syntax_assert_output_datum_replacing;
      source_syntax_contract_name =
        "GENERATED-ASSERT-OUTPUT-REPLACING-REGRESSION";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_assert_output_datum_replacing
          {
            output_index = 0;
            datum_name = "POOL-DATUM";
            replacements =
              [
                ("RESERVE-A", "NEXT-RESERVE");
                ("RESERVE-B", "NEXT-RESERVE");
              ];
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:select-reference-input-asset:regression:filters";
      source_syntax_family = Source_syntax_select_reference_input_asset;
      source_syntax_contract_name =
        "GENERATED-SELECT-REFERENCE-ASSET-REGRESSION";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_select_reference_input_asset
          {
            binding_name = "PRICE-FEED-ALT";
            script_binding = "ORACLE-SCRIPT";
            policy_operand = "REF-POLICY";
            asset_operand = "REF-NAME";
            datum_field_index = 1;
            datum_expected = "ROUND-ID";
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:theorem-arithmetic-grouping:regression:nested";
      source_syntax_family = Source_syntax_theorem_arithmetic_grouping;
      source_syntax_contract_name = "GENERATED-THEOREM-ARITHMETIC-REGRESSION";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_theorem_arithmetic_grouping
          {
            theorem_name = "GENERATED-ARITHMETIC-GROUPING-REGRESSION";
            left_operand = "DEADLINE-TIMESTAMP";
            grouped_addend = 5;
            divisor = 3;
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:map-lookup-iteration:regression:alternate-names";
      source_syntax_family = Source_syntax_map_lookup_iteration;
      source_syntax_contract_name =
        "GENERATED-MAP-LOOKUP-ITERATION-REGRESSION";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_map_lookup_iteration
          {
            map_name = "LEDGER-BALANCES";
            lookup_key = "LOOKUP-KEY";
            lookup_target = "LOOKUP-VALUE";
            key_var = "ITER-KEY";
            value_var = "ITER-VALUE";
          };
    };
    {
      source_syntax_id =
        "model:source-syntax:constr-matching:regression:multi-arm";
      source_syntax_family = Source_syntax_constr_matching;
      source_syntax_contract_name = "GENERATED-CONSTR-MATCHING-REGRESSION";
      source_syntax_target = Cardano_uplc_v3;
      source_syntax_shape =
        Source_constr_matching
          {
            scrutinee = "RAW-DATUM";
            arms = [ (0, [ "_"; "RAW-FIELD"; "WS-AMOUNT" ]); (1, []) ];
            has_when_other = true;
          };
    };
  ]

let generated_source_syntax_negative_cases =
  [
    {
      source_syntax_negative_id =
        "model:source-syntax:assert-output-datum-replacing:negative:empty";
      source_syntax_negative_base = List.nth generated_source_syntax_cases 0;
      source_syntax_negative_kind = Source_negative_assert_replacing_empty;
      source_syntax_negative_expected_parse_code = "CABOL-SYNTAX-ERROR";
    };
    {
      source_syntax_negative_id =
        "model:source-syntax:select-reference-input-asset:negative:missing-equal";
      source_syntax_negative_base = List.nth generated_source_syntax_cases 1;
      source_syntax_negative_kind =
        Source_negative_reference_input_missing_equal_to;
      source_syntax_negative_expected_parse_code = "CABOL-SYNTAX-ERROR";
    };
    {
      source_syntax_negative_id =
        "model:source-syntax:theorem-arithmetic-grouping:negative:unclosed-group";
      source_syntax_negative_base = List.nth generated_source_syntax_cases 2;
      source_syntax_negative_kind =
        Source_negative_theorem_arithmetic_unclosed_group;
      source_syntax_negative_expected_parse_code = "CABOL-SYNTAX-ERROR";
    };
    {
      source_syntax_negative_id =
        "model:source-syntax:map-lookup-iteration:negative:missing-in";
      source_syntax_negative_base = List.nth generated_source_syntax_cases 3;
      source_syntax_negative_kind = Source_negative_map_iteration_missing_in;
      source_syntax_negative_expected_parse_code = "CABOL-SYNTAX-ERROR";
    };
    {
      source_syntax_negative_id =
        "model:source-syntax:constr-matching:negative:trailing-comma";
      source_syntax_negative_base = List.nth generated_source_syntax_cases 4;
      source_syntax_negative_kind =
        Source_negative_constr_matching_trailing_comma;
      source_syntax_negative_expected_parse_code = "CABOL-SYNTAX-ERROR";
    };
  ]

let zero_input_success_scenario ~scenario_id ~scenario_name ~entry_point
    ~abi_fixture_name ~entry_name ~outcome_id ?return_value () =
  {
    scenario_id;
    scenario_name;
    entry_point;
    boundary = Boundary_entry_arguments { abi_fixture_name; entry_name };
    inputs = [];
    expected_outcome =
      Expect_success { outcome_id; return_value; ledger_writes = [] };
  }

let cardano_amount_declaration =
  {
    declaration_id = "model:decl:cardano:amount";
    source_name = "AMOUNT";
    compact_name = "amount";
    spelling = spelling "05 AMOUNT PIC 9(10).";
    canonical_pic = Some "PIC 9(10)";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_source_only;
  }

let cardano_scalar_program () =
  let exit = Stmt_exit_circuit { statement_id = "model:stmt:cardano:exit" } in
  let entry =
    {
      entry_id = "model:entry:cardano:validate";
      source_name = "VALIDATE";
      compact_name = "validate";
      public_arguments = [ cardano_amount_declaration ];
      statements = [ exit ];
      expected_outcome = success "model:outcome:cardano:success";
    }
  in
  {
    program_id = "model:program:cardano:scalar";
    contract_name = "CARDANO-SCALAR";
    target = Cardano_uplc_v3;
    backend_mode = None;
    divisions =
      [
        {
          division_id = "model:division:cardano:identification";
          division_kind = Identification_division;
          sections = [];
        };
        {
          division_id = "model:division:cardano:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id = "model:section:cardano:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:cardano:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:cardano:entries";
                section_kind = Linkage_section;
                declarations = [ cardano_amount_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ cardano_amount_declaration ];
    entry_points = [ entry ];
    scenarios = [];
    expected_outcome = success "model:outcome:cardano:program";
  }

let midnight_secret_declaration =
  {
    declaration_id = "model:decl:midnight:passing-secret";
    source_name = "PASSING-SECRET";
    compact_name = "passing_secret";
    spelling = spelling "05 PASSING-SECRET OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_commitment_declaration =
  {
    declaration_id = "model:decl:midnight:commitment";
    source_name = "COMMITMENT";
    compact_name = "commitment";
    spelling = spelling "05 COMMITMENT OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_passing_value_declaration =
  {
    declaration_id = "model:decl:midnight:passing-value";
    source_name = "PASSING-VALUE";
    compact_name = "passing_value";
    spelling = spelling "05 PASSING-VALUE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_current_value_declaration =
  {
    declaration_id = "model:decl:midnight:current-value";
    source_name = "CURRENT-VALUE";
    compact_name = "current_value";
    spelling = spelling "01 CURRENT-VALUE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_current_value_output_declaration =
  {
    declaration_id = "model:decl:midnight:current-value-output";
    source_name = "CURRENT-VALUE";
    compact_name = "current_value";
    spelling = spelling "01 CURRENT-VALUE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_ledger_key_declaration =
  {
    declaration_id = "model:decl:midnight:ledger-key";
    source_name = "LEDGER-KEY";
    compact_name = "ledger_key";
    spelling = spelling "01 LEDGER-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_ledger_keys_vector_declaration =
  {
    declaration_id = "model:decl:midnight:ledger-keys-vector";
    source_name = "LEDGER-KEYS";
    compact_name = "ledger_keys";
    spelling =
      spelling
        "01 LEDGER-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_account_nonce_declaration =
  {
    declaration_id = "model:decl:midnight:account-state:account-nonce";
    source_name = "ACCOUNT-NONCE";
    compact_name = "account_nonce";
    spelling = spelling "05 ACCOUNT-NONCE PIC 9 VALUE 0.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_account_key_declaration =
  {
    declaration_id = "model:decl:midnight:account-state:account-key";
    source_name = "ACCOUNT-KEY";
    compact_name = "account_key";
    spelling = spelling "05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_passing_key_declaration =
  {
    declaration_id = "model:decl:midnight:passing-key";
    source_name = "PASSING-KEY";
    compact_name = "passing_key";
    spelling = spelling "05 PASSING-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_ledger_key_output_declaration =
  {
    declaration_id = "model:decl:midnight:ledger-key-output";
    source_name = "LEDGER-KEY";
    compact_name = "ledger_key";
    spelling = spelling "01 LEDGER-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_passing_field_declaration =
  {
    declaration_id = "model:decl:midnight:passing-field";
    source_name = "PASSING-FIELD";
    compact_name = "passing_field";
    spelling =
      spelling "05 PASSING-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_current_field_output_declaration =
  {
    declaration_id = "model:decl:midnight:current-field-output";
    source_name = "CURRENT-FIELD";
    compact_name = "current_field";
    spelling =
      spelling "01 CURRENT-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_branch_current_field_output_declaration =
  {
    midnight_current_field_output_declaration with
    declaration_id = "model:decl:midnight:branch:current-field-output";
  }

let midnight_branch_selector_declaration =
  {
    declaration_id = "model:decl:midnight:branch:selector";
    source_name = "SELECTOR";
    compact_name = "selector";
    spelling = spelling "05 SELECTOR PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_then_field_declaration =
  {
    declaration_id = "model:decl:midnight:branch:then-field";
    source_name = "THEN-FIELD";
    compact_name = "then_field";
    spelling = spelling "05 THEN-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_else_field_declaration =
  {
    declaration_id = "model:decl:midnight:branch:else-field";
    source_name = "ELSE-FIELD";
    compact_name = "else_field";
    spelling = spelling "05 ELSE-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_current_boolean_output_declaration =
  {
    declaration_id = "model:decl:midnight:branch:boolean:current-flag-output";
    source_name = "CURRENT-FLAG";
    compact_name = "current_flag";
    spelling = spelling "01 CURRENT-FLAG PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_branch_then_boolean_declaration =
  {
    declaration_id = "model:decl:midnight:branch:boolean:then-flag";
    source_name = "THEN-FLAG";
    compact_name = "then_flag";
    spelling = spelling "05 THEN-FLAG PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_else_boolean_declaration =
  {
    declaration_id = "model:decl:midnight:branch:boolean:else-flag";
    source_name = "ELSE-FLAG";
    compact_name = "else_flag";
    spelling = spelling "05 ELSE-FLAG PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_current_bytes_output_declaration =
  {
    declaration_id = "model:decl:midnight:branch:bytes:current-key-output";
    source_name = "CURRENT-KEY";
    compact_name = "current_key";
    spelling = spelling "01 CURRENT-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_branch_then_bytes_declaration =
  {
    declaration_id = "model:decl:midnight:branch:bytes:then-key";
    source_name = "THEN-KEY";
    compact_name = "then_key";
    spelling = spelling "05 THEN-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_else_bytes_declaration =
  {
    declaration_id = "model:decl:midnight:branch:bytes:else-key";
    source_name = "ELSE-KEY";
    compact_name = "else_key";
    spelling = spelling "05 ELSE-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_branch_then_key_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let midnight_branch_else_key_hex =
  "f0e1d2c3b4a5968778695a4b3c2d1e0f102132435465768798a9bacbdcedfe0f"

let midnight_boolean_binary_input_declaration ~slug ~source_name ~compact_name =
  {
    declaration_id = "model:decl:midnight:boolean-binary:" ^ slug;
    source_name;
    compact_name;
    spelling = spelling (Printf.sprintf "05 %s PIC 9." source_name);
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_boolean_binary_left_value_declaration =
  midnight_boolean_binary_input_declaration ~slug:"left-value"
    ~source_name:"LEFT-VALUE" ~compact_name:"left_value"

let midnight_boolean_binary_right_value_declaration =
  midnight_boolean_binary_input_declaration ~slug:"right-value"
    ~source_name:"RIGHT-VALUE" ~compact_name:"right_value"

let midnight_boolean_binary_check_value_declaration =
  midnight_boolean_binary_input_declaration ~slug:"check-value"
    ~source_name:"CHECK-VALUE" ~compact_name:"check_value"

let midnight_boolean_binary_floor_value_declaration =
  midnight_boolean_binary_input_declaration ~slug:"floor-value"
    ~source_name:"FLOOR-VALUE" ~compact_name:"floor_value"

let midnight_boolean_binary_backup_value_declaration =
  midnight_boolean_binary_input_declaration ~slug:"backup-value"
    ~source_name:"BACKUP-VALUE" ~compact_name:"backup_value"

let midnight_boolean_binary_backup_match_declaration =
  midnight_boolean_binary_input_declaration ~slug:"backup-match"
    ~source_name:"BACKUP-MATCH" ~compact_name:"backup_match"

let midnight_field_equality_input_declaration ~slug ~source_name ~compact_name =
  {
    declaration_id = "model:decl:midnight:field-equality:" ^ slug;
    source_name;
    compact_name;
    spelling =
      spelling
        (Printf.sprintf "05 %s PIC 9(78) USAGE IS ZK-FIELD-ELEMENT."
           source_name);
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_field_equality_left_field_declaration =
  midnight_field_equality_input_declaration ~slug:"left-field"
    ~source_name:"LEFT-FIELD" ~compact_name:"left_field"

let midnight_field_equality_right_field_declaration =
  midnight_field_equality_input_declaration ~slug:"right-field"
    ~source_name:"RIGHT-FIELD" ~compact_name:"right_field"

let midnight_identity_source_field_declaration =
  {
    declaration_id = "model:decl:midnight:field-identity:source-field";
    source_name = "SOURCE-FIELD";
    compact_name = "source_field";
    spelling =
      spelling "05 SOURCE-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_identity_output_field_declaration =
  {
    declaration_id = "model:decl:midnight:field-identity:output-field";
    source_name = "OUTPUT-FIELD";
    compact_name = "output_field";
    spelling =
      spelling "01 OUTPUT-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_identity_source_boolean_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-identity:flag";
    source_name = "FLAG";
    compact_name = "flag";
    spelling = spelling "05 FLAG PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_identity_output_boolean_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-identity:out-flag";
    source_name = "OUT-FLAG";
    compact_name = "out_flag";
    spelling = spelling "01 OUT-FLAG PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_result_bytes_declaration =
  {
    declaration_id = "model:decl:midnight:result-bytes";
    source_name = "RESULT-BYTES";
    compact_name = "result_bytes";
    spelling = spelling "01 RESULT-BYTES OCTET-VECTOR LENGTH 5 VALUE \"HELLO\".";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_source_flag_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-value-constant:source-flag";
    source_name = "SOURCE-FLAG";
    compact_name = "source_flag";
    spelling = spelling "01 SOURCE-FLAG PIC BOOLEAN VALUE TRUE.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_result_field_declaration =
  {
    declaration_id = "model:decl:midnight:field-constant:result-field";
    source_name = "RESULT-FIELD";
    compact_name = "result_field";
    spelling =
      spelling
        "01 RESULT-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT VALUE 42.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_result_value_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-constant-arithmetic:result";
    source_name = "RESULT-VALUE";
    compact_name = "result_value";
    spelling = spelling "01 RESULT-VALUE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_guarded_increment_idx_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-guarded-increment:idx";
    source_name = "IDX";
    compact_name = "idx";
    spelling = spelling "05 IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_guarded_increment_next_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-guarded-increment:next-idx";
    source_name = "NEXT-IDX";
    compact_name = "next_idx";
    spelling = spelling "01 NEXT-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_guarded_decrement_idx_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-guarded-decrement:idx";
    source_name = "IDX";
    compact_name = "idx";
    spelling = spelling "05 IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_guarded_decrement_prev_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-guarded-decrement:prev-idx";
    source_name = "PREV-IDX";
    compact_name = "prev_idx";
    spelling = spelling "01 PREV-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_concat_part_a_declaration =
  {
    declaration_id = "model:decl:midnight:string-concat:part-a";
    source_name = "PART-A";
    compact_name = "part_a";
    spelling = spelling "05 PART-A OCTET-VECTOR LENGTH 2.";
    canonical_pic = Some "PIC X(2)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_concat_part_b_declaration =
  {
    declaration_id = "model:decl:midnight:string-concat:part-b";
    source_name = "PART-B";
    compact_name = "part_b";
    spelling = spelling "05 PART-B OCTET-VECTOR LENGTH 3.";
    canonical_pic = Some "PIC X(3)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_concat_joined_declaration =
  {
    declaration_id = "model:decl:midnight:string-concat:joined";
    source_name = "JOINED";
    compact_name = "joined";
    spelling = spelling "01 JOINED OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_constant_concat_part_a_declaration =
  {
    declaration_id = "model:decl:midnight:constant-concat:part-a";
    source_name = "PART-A";
    compact_name = "part_a";
    spelling = spelling "01 PART-A OCTET-VECTOR LENGTH 2 VALUE \"AB\".";
    canonical_pic = Some "PIC X(2)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_constant_concat_part_b_declaration =
  {
    declaration_id = "model:decl:midnight:constant-concat:part-b";
    source_name = "PART-B";
    compact_name = "part_b";
    spelling = spelling "01 PART-B OCTET-VECTOR LENGTH 3 VALUE \"CDE\".";
    canonical_pic = Some "PIC X(3)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_constant_concat_joined_declaration =
  {
    declaration_id = "model:decl:midnight:constant-concat:joined";
    source_name = "JOINED";
    compact_name = "joined";
    spelling = spelling "01 JOINED OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_string_source_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-string:source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling =
      spelling "01 SOURCE-VALUE OCTET-VECTOR LENGTH 5 VALUE \"AB-CD\".";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_string_delim_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-string:delim";
    source_name = "DELIM";
    compact_name = "delim";
    spelling = spelling "05 DELIM OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_runtime_string_joined_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-string:joined";
    source_name = "JOINED";
    compact_name = "joined";
    spelling = spelling "01 JOINED OCTET-VECTOR LENGTH 2.";
    canonical_pic = Some "PIC X(2)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_string_pointer_joined_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-string-pointer:joined";
    source_name = "JOINED";
    compact_name = "joined";
    spelling = spelling "01 JOINED OCTET-VECTOR LENGTH 5 VALUE \"WXYZQ\".";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_string_pointer_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-string-pointer:ptr";
    source_name = "PTR";
    compact_name = "ptr";
    spelling = spelling "01 PTR PIC 9 VALUE 1.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_string_input_pointer_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-string-pointer:input-ptr";
    source_name = "INPUT-PTR";
    compact_name = "input_ptr";
    spelling = spelling "05 INPUT-PTR PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_runtime_unstring_source_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring:source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling = spelling "05 SOURCE-VALUE OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_runtime_unstring_delim_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring:delim";
    source_name = "DELIM";
    compact_name = "delim";
    spelling = spelling "05 DELIM OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_runtime_unstring_left_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring:left-part";
    source_name = "LEFT-PART";
    compact_name = "left_part";
    spelling = spelling "01 LEFT-PART OCTET-VECTOR LENGTH 2.";
    canonical_pic = Some "PIC X(2)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_right_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring:right-part";
    source_name = "RIGHT-PART";
    compact_name = "right_part";
    spelling = spelling "01 RIGHT-PART OCTET-VECTOR LENGTH 2.";
    canonical_pic = Some "PIC X(2)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_joined_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring:joined";
    source_name = "JOINED";
    compact_name = "joined";
    spelling = spelling "01 JOINED OCTET-VECTOR LENGTH 4.";
    canonical_pic = Some "PIC X(4)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_pointer_source_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring-pointer:source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling =
      spelling "01 SOURCE-VALUE OCTET-VECTOR LENGTH 5 VALUE \"AB|CD\".";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_pointer_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring-pointer:scan-ptr";
    source_name = "SCAN-PTR";
    compact_name = "scan_ptr";
    spelling = spelling "01 SCAN-PTR PIC 9 VALUE 1.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_input_pointer_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring-pointer:input-ptr";
    source_name = "INPUT-PTR";
    compact_name = "input_ptr";
    spelling = spelling "05 INPUT-PTR PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_runtime_unstring_pointer_left_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring-pointer:left-part";
    source_name = "LEFT-PART";
    compact_name = "left_part";
    spelling = spelling "01 LEFT-PART OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_pointer_right_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring-pointer:right-part";
    source_name = "RIGHT-PART";
    compact_name = "right_part";
    spelling = spelling "01 RIGHT-PART OCTET-VECTOR LENGTH 2.";
    canonical_pic = Some "PIC X(2)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_runtime_unstring_pointer_joined_declaration =
  {
    declaration_id = "model:decl:midnight:runtime-unstring-pointer:joined";
    source_name = "JOINED";
    compact_name = "joined";
    spelling = spelling "01 JOINED OCTET-VECTOR LENGTH 3.";
    canonical_pic = Some "PIC X(3)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_length_source_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-length:source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling = spelling "05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_length_output_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-length:out-length";
    source_name = "OUT-LENGTH";
    compact_name = "out_length";
    spelling = spelling "01 OUT-LENGTH PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_vector_length_source_declaration =
  {
    declaration_id = "model:decl:midnight:vector-length:allowed-keys";
    source_name = "ALLOWED-KEYS";
    compact_name = "allowed_keys";
    spelling =
      spelling
        "05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_vector_length_output_declaration =
  {
    declaration_id = "model:decl:midnight:vector-length:out-length";
    source_name = "OUT-LENGTH";
    compact_name = "out_length";
    spelling = spelling "01 OUT-LENGTH PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_vector_return_source_declaration =
  {
    declaration_id = "model:decl:midnight:vector-return:allowed-keys";
    source_name = "ALLOWED-KEYS";
    compact_name = "allowed_keys";
    spelling =
      spelling
        "05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_uint_vector_return_source_declaration =
  {
    declaration_id = "model:decl:midnight:uint-vector-return:numbers";
    source_name = "NUMBERS";
    compact_name = "numbers";
    spelling = spelling "05 NUMBERS PIC 9 OCCURS 3 TIMES.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_field_vector_return_source_declaration =
  {
    declaration_id = "model:decl:midnight:field-vector-return:field-values";
    source_name = "FIELD-VALUES";
    compact_name = "field_values";
    spelling =
      spelling
        "05 FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS 3 TIMES.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_boolean_vector_return_source_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-vector-return:flags";
    source_name = "FLAGS";
    compact_name = "flags";
    spelling = spelling "05 FLAGS PIC BOOLEAN OCCURS 3 TIMES.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_vector_includes_source_declaration =
  {
    declaration_id = "model:decl:midnight:vector-includes:allowed-keys";
    source_name = "ALLOWED-KEYS";
    compact_name = "allowed_keys";
    spelling =
      spelling
        "05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_vector_includes_needle_declaration =
  {
    declaration_id = "model:decl:midnight:vector-includes:account-key";
    source_name = "ACCOUNT-KEY";
    compact_name = "account_key";
    spelling = spelling "05 ACCOUNT-KEY PIC X(32) USAGE IS OCTET-VECTOR.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_uint_vector_includes_source_declaration =
  {
    declaration_id = "model:decl:midnight:uint-vector-includes:numbers";
    source_name = "NUMBERS";
    compact_name = "numbers";
    spelling = spelling "05 NUMBERS PIC 9 OCCURS 3 TIMES.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_uint_vector_includes_needle_declaration =
  {
    declaration_id = "model:decl:midnight:uint-vector-includes:needle";
    source_name = "NEEDLE";
    compact_name = "needle";
    spelling = spelling "05 NEEDLE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_field_vector_includes_source_declaration =
  {
    declaration_id = "model:decl:midnight:field-vector-includes:field-values";
    source_name = "FIELD-VALUES";
    compact_name = "field_values";
    spelling =
      spelling
        "05 FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS 3 TIMES.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_field_vector_includes_needle_declaration =
  {
    declaration_id = "model:decl:midnight:field-vector-includes:needle";
    source_name = "NEEDLE";
    compact_name = "needle";
    spelling = spelling "05 NEEDLE PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_boolean_vector_includes_source_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-vector-includes:flags";
    source_name = "FLAGS";
    compact_name = "flags";
    spelling = spelling "05 FLAGS PIC BOOLEAN OCCURS 3 TIMES.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_boolean_vector_includes_needle_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-vector-includes:needle";
    source_name = "NEEDLE";
    compact_name = "needle";
    spelling = spelling "05 NEEDLE PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_vector_index_source_declaration =
  {
    declaration_id = "model:decl:midnight:vector-index:allowed-keys";
    source_name = "ALLOWED-KEYS";
    compact_name = "allowed_keys";
    spelling =
      spelling
        "05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_vector_index_position_declaration =
  {
    declaration_id = "model:decl:midnight:vector-index:input-idx";
    source_name = "INPUT-IDX";
    compact_name = "input_idx";
    spelling = spelling "05 INPUT-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_vector_index_selected_declaration =
  {
    declaration_id = "model:decl:midnight:vector-index:selected-key";
    source_name = "SELECTED-KEY";
    compact_name = "selected_key";
    spelling = spelling "01 SELECTED-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_uint_vector_index_source_declaration =
  {
    declaration_id = "model:decl:midnight:uint-vector-index:numbers";
    source_name = "NUMBERS";
    compact_name = "numbers";
    spelling = spelling "05 NUMBERS PIC 9 OCCURS 3 TIMES.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_uint_vector_index_position_declaration =
  {
    declaration_id = "model:decl:midnight:uint-vector-index:input-idx";
    source_name = "INPUT-IDX";
    compact_name = "input_idx";
    spelling = spelling "05 INPUT-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_uint_vector_index_selected_declaration =
  {
    declaration_id = "model:decl:midnight:uint-vector-index:selected-number";
    source_name = "SELECTED-NUMBER";
    compact_name = "selected_number";
    spelling = spelling "01 SELECTED-NUMBER PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_field_vector_index_source_declaration =
  {
    declaration_id = "model:decl:midnight:field-vector-index:field-values";
    source_name = "FIELD-VALUES";
    compact_name = "field_values";
    spelling =
      spelling
        "05 FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS 3 TIMES.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_field_vector_index_position_declaration =
  {
    declaration_id = "model:decl:midnight:field-vector-index:input-idx";
    source_name = "INPUT-IDX";
    compact_name = "input_idx";
    spelling = spelling "05 INPUT-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_field_vector_index_selected_declaration =
  {
    declaration_id = "model:decl:midnight:field-vector-index:selected-field";
    source_name = "SELECTED-FIELD";
    compact_name = "selected_field";
    spelling =
      spelling "01 SELECTED-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.";
    canonical_pic = Some "PIC 9(78)";
    canonical_usage = Usage_computational_x;
    semantic_domain = Domain_field;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_boolean_vector_index_source_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-vector-index:flags";
    source_name = "FLAGS";
    compact_name = "flags";
    spelling = spelling "05 FLAGS PIC BOOLEAN OCCURS 3 TIMES.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_boolean_vector_index_position_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-vector-index:input-idx";
    source_name = "INPUT-IDX";
    compact_name = "input_idx";
    spelling = spelling "05 INPUT-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_boolean_vector_index_selected_declaration =
  {
    declaration_id = "model:decl:midnight:boolean-vector-index:selected-flag";
    source_name = "SELECTED-FLAG";
    compact_name = "selected_flag";
    spelling = spelling "01 SELECTED-FLAG PIC BOOLEAN.";
    canonical_pic = Some "PIC BOOLEAN";
    canonical_usage = Usage_display;
    semantic_domain = Domain_boolean;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_slice_source_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-slice:source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling = spelling "05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_slice_tail_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-slice:tail-value";
    source_name = "TAIL-VALUE";
    compact_name = "tail_value";
    spelling = spelling "01 TAIL-VALUE OCTET-VECTOR LENGTH 31.";
    canonical_pic = Some "PIC X(31)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_index_source_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-index:source-bytes";
    source_name = "SOURCE-BYTES";
    compact_name = "source_bytes";
    spelling = spelling "05 SOURCE-BYTES OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_index_position_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-index:input-idx";
    source_name = "INPUT-IDX";
    compact_name = "input_idx";
    spelling = spelling "05 INPUT-IDX PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_index_selected_declaration =
  {
    declaration_id = "model:decl:midnight:fixed-byte-index:selected-byte";
    source_name = "SELECTED-BYTE";
    compact_name = "selected_byte";
    spelling = spelling "01 SELECTED-BYTE OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_inspect_replacing_passing_text_declaration =
  {
    declaration_id =
      "model:decl:midnight:inspect-replacing:passing-text";
    source_name = "PASSING-TEXT";
    compact_name = "passing_text";
    spelling = spelling "05 PASSING-TEXT OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_inspect_replacing_search_byte_declaration =
  {
    declaration_id =
      "model:decl:midnight:inspect-replacing:search-byte";
    source_name = "SEARCH-BYTE";
    compact_name = "search_byte";
    spelling = spelling "05 SEARCH-BYTE OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_inspect_replacing_replacement_byte_declaration =
  {
    declaration_id =
      "model:decl:midnight:inspect-replacing:replacement-byte";
    source_name = "REPLACEMENT-BYTE";
    compact_name = "replacement_byte";
    spelling = spelling "05 REPLACEMENT-BYTE OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_inspect_replacing_text_data_declaration =
  {
    declaration_id = "model:decl:midnight:inspect-replacing:text-data";
    source_name = "TEXT-DATA";
    compact_name = "text_data";
    spelling = spelling "01 TEXT-DATA OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_inspect_tallying_passing_text_declaration =
  {
    declaration_id =
      "model:decl:midnight:inspect-tallying:passing-text";
    source_name = "PASSING-TEXT";
    compact_name = "passing_text";
    spelling = spelling "05 PASSING-TEXT OCTET-VECTOR LENGTH 5.";
    canonical_pic = Some "PIC X(5)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_inspect_tallying_needle_declaration =
  {
    declaration_id = "model:decl:midnight:inspect-tallying:needle";
    source_name = "NEEDLE";
    compact_name = "needle";
    spelling = spelling "05 NEEDLE OCTET-VECTOR LENGTH 1.";
    canonical_pic = Some "PIC X(1)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_inspect_tallying_counter_declaration =
  {
    declaration_id = "model:decl:midnight:inspect-tallying:char-count";
    source_name = "CHAR-COUNT";
    compact_name = "char_count";
    spelling = spelling "01 CHAR-COUNT PIC 9 VALUE 0.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_identity_source_bytes_declaration_with_width ~profile ~width =
  {
    declaration_id =
      "model:decl:midnight:" ^ profile ^ ":source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling =
      spelling
        (Printf.sprintf "05 SOURCE-VALUE OCTET-VECTOR LENGTH %d." width);
    canonical_pic = Some (Printf.sprintf "PIC X(%d)" width);
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_identity_source_bytes_declaration =
  midnight_identity_source_bytes_declaration_with_width
    ~profile:"byte-identity" ~width:32

let midnight_identity_output_bytes_declaration_with_width ~profile ~width =
  {
    declaration_id =
      "model:decl:midnight:" ^ profile ^ ":output-value";
    source_name = "OUTPUT-VALUE";
    compact_name = "output_value";
    spelling =
      spelling
        (Printf.sprintf "01 OUTPUT-VALUE OCTET-VECTOR LENGTH %d." width);
    canonical_pic = Some (Printf.sprintf "PIC X(%d)" width);
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_identity_output_bytes_declaration =
  midnight_identity_output_bytes_declaration_with_width
    ~profile:"byte-identity" ~width:32

let midnight_identity_source_uint64_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-identity:source-value";
    source_name = "SOURCE-VALUE";
    compact_name = "source_value";
    spelling = spelling "05 SOURCE-VALUE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_identity_output_uint64_declaration =
  {
    declaration_id = "model:decl:midnight:uint64-identity:output-value";
    source_name = "OUTPUT-VALUE";
    compact_name = "output_value";
    spelling = spelling "01 OUTPUT-VALUE PIC 9.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_domain_separator_declaration =
  {
    declaration_id = "model:decl:midnight:witness-hash:domain-separator";
    source_name = "DOMAIN-SEPARATOR";
    compact_name = "domain_separator";
    spelling =
      spelling "01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE \"bboard:pk:\".";
    canonical_pic = Some "PIC X(10)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Source_only;
    boundary_phase = Phase_source_only;
  }

let midnight_witness_secret_key_declaration =
  {
    declaration_id = "model:decl:midnight:witness-hash:secret-key";
    source_name = "SECRET-KEY";
    compact_name = "secret_key";
    spelling = spelling "01 SECRET-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Private_witness_input;
    boundary_phase = Phase_proof_setup;
  }

let midnight_derived_key_declaration =
  {
    declaration_id = "model:decl:midnight:witness-hash:derived-key";
    source_name = "DERIVED-KEY";
    compact_name = "derived_key";
    spelling = spelling "01 DERIVED-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_author_public_key_output_declaration =
  {
    declaration_id = "model:decl:midnight:witness-hash:author-public-key";
    source_name = "AUTHOR-PUBLIC-KEY";
    compact_name = "author_public_key";
    spelling =
      spelling "01 AUTHOR-PUBLIC-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_bulletin_domain_separator_declaration =
  {
    declaration_id =
      "model:decl:midnight:privacy-bulletin-board:domain-separator";
    source_name = "DOMAIN-SEPARATOR";
    compact_name = "domain_separator";
    spelling =
      spelling "01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE \"bboard:pk:\".";
    canonical_pic = Some "PIC X(10)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Source_only;
    boundary_phase = Phase_source_only;
  }

let midnight_bulletin_derived_key_declaration =
  {
    declaration_id = "model:decl:midnight:privacy-bulletin-board:derived-key";
    source_name = "DERIVED-KEY";
    compact_name = "derived_key";
    spelling = spelling "01 DERIVED-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Local_scratch;
    boundary_phase = Phase_source_only;
  }

let midnight_bulletin_board_status_declaration =
  {
    declaration_id = "model:decl:midnight:privacy-bulletin-board:board-status";
    source_name = "BOARD-STATUS";
    compact_name = "board_status";
    spelling = spelling "05 BOARD-STATUS PIC 9 VALUE 0.";
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_bulletin_current_message_declaration =
  {
    declaration_id =
      "model:decl:midnight:privacy-bulletin-board:current-message";
    source_name = "CURRENT-MESSAGE";
    compact_name = "current_message";
    spelling = spelling "05 CURRENT-MESSAGE PIC X(64) VALUE SPACES.";
    canonical_pic = Some "PIC X(64)";
    canonical_usage = Usage_display;
    semantic_domain = Domain_bytes;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_bulletin_author_public_key_declaration =
  {
    declaration_id =
      "model:decl:midnight:privacy-bulletin-board:author-public-key";
    source_name = "AUTHOR-PUBLIC-KEY";
    compact_name = "author_public_key";
    spelling =
      spelling "05 AUTHOR-PUBLIC-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_output;
    boundary_phase = Phase_artifact_lifecycle;
  }

let midnight_bulletin_secret_key_declaration =
  {
    declaration_id = "model:decl:midnight:privacy-bulletin-board:secret-key";
    source_name = "SECRET-KEY";
    compact_name = "secret_key";
    spelling = spelling "01 SECRET-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Private_witness_input;
    boundary_phase = Phase_proof_setup;
  }

let midnight_bulletin_passing_message_declaration =
  {
    declaration_id =
      "model:decl:midnight:privacy-bulletin-board:passing-message";
    source_name = "PASSING-MESSAGE";
    compact_name = "passing_message";
    spelling = spelling "05 PASSING-MESSAGE PIC X(64).";
    canonical_pic = Some "PIC X(64)";
    canonical_usage = Usage_display;
    semantic_domain = Domain_bytes;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let midnight_bulletin_board_status_snapshot_declaration =
  {
    midnight_bulletin_board_status_declaration with
    declaration_id =
      "model:decl:midnight:privacy-bulletin-board:board-status:snapshot";
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_bulletin_author_public_key_snapshot_declaration =
  {
    midnight_bulletin_author_public_key_declaration with
    declaration_id =
      "model:decl:midnight:privacy-bulletin-board:author-public-key:snapshot";
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let midnight_bulletin_secret_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let midnight_bulletin_message_hex =
  String.concat "" (List.init 64 (fun _index -> "41"))

let midnight_bulletin_author_hex =
  "f00102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let midnight_pure_hash_program () =
  let secret =
    Expr_variable
      {
        expression_id = "model:expr:midnight:passing-secret";
        compact_name = "passing_secret";
      }
  in
  let domain =
    Expr_bytes_hex
      {
        expression_id = "model:expr:midnight:domain-separator";
        bytes_hex = "626f6172643a706b3a";
        semantic_domain = Domain_bytes;
      }
  in
  let hash =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:persistent-hash";
        spelling = spelling "FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)";
        intrinsic_name = "PERSISTENT-HASH";
        arguments = [ domain; secret ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let target =
    Expr_variable
      {
        expression_id = "model:expr:midnight:commitment-target";
        compact_name = "commitment";
      }
  in
  let disclose =
    Stmt_disclose
      {
        statement_id = "model:stmt:midnight:disclose-commitment";
        source = hash;
        target;
        spelling = spelling "MOVE COMMITMENT TO LEDGER-COMMITMENT WITH DISCLOSURE";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:commit";
      source_name = "COMMIT";
      compact_name = "commit";
      public_arguments = [ midnight_secret_declaration ];
      statements = [ disclose; Stmt_exit_circuit { statement_id = "model:stmt:midnight:exit" } ];
      expected_outcome = success "model:outcome:midnight:success";
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let secret_value ~value_id ~bytes_hex =
    Scenario_bytes_hex
      {
        value_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let replay_success_scenario name =
    {
      scenario_id = "model:scenario:midnight:pure-hash:" ^ name;
      scenario_name = name;
      entry_point = "commit";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "pure-hash"; entry_name = "COMMIT" };
      inputs =
        [
          {
            input_id = "model:input:midnight:pure-hash:" ^ name;
            compact_name = "passing_secret";
            value =
              secret_value
                ~value_id:("model:value:midnight:pure-hash:" ^ name)
                ~bytes_hex:base_secret_hex;
            declaration = midnight_secret_declaration;
          };
        ];
      expected_outcome = success ("model:outcome:midnight:pure-hash:" ^ name);
    }
  in
  let overwide_scenario =
    let name = "overwide-public-input" in
    {
      scenario_id = "model:scenario:midnight:pure-hash:" ^ name;
      scenario_name = name;
      entry_point = "commit";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "pure-hash"; entry_name = "COMMIT" };
      inputs =
        [
          {
            input_id = "model:input:midnight:pure-hash:" ^ name;
            compact_name = "passing_secret";
            value =
              secret_value
                ~value_id:("model:value:midnight:pure-hash:" ^ name)
                ~bytes_hex:(base_secret_hex ^ "20");
            declaration = midnight_secret_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id = "model:failure:midnight:pure-hash:" ^ name;
            phase = Phase_input_adapter;
            diagnostic_code = "MIDNIGHT-SIZE-001";
            source_construct = "ENTRY-POINT COMMIT USING PASSING-SECRET";
            private_data_must_be_redacted = false;
          };
    }
  in
  let replay_scenarios =
    [ "successful-replay"; "verified-success" ]
    |> List.map replay_success_scenario
  in
  {
    program_id = "model:program:midnight:pure-hash";
    contract_name = "PURE-HASH-COMMITMENT";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id = "model:section:midnight:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id = "model:section:midnight:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_commitment_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_secret_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_secret_declaration; midnight_commitment_declaration ];
    entry_points = [ entry ];
    scenarios = replay_scenarios @ [ overwide_scenario ];
    expected_outcome = success "model:outcome:midnight:program";
  }

let midnight_disclosed_ledger_write_program () =
  let passing_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:passing-value";
        compact_name = "passing_value";
      }
  in
  let current_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:current-value-output";
        compact_name = "current_value";
      }
  in
  let disclose =
    Stmt_disclose
      {
        statement_id = "model:stmt:midnight:disclose-current-value";
        source = passing_value;
        target = current_value;
        spelling =
          spelling "MOVE PASSING-VALUE TO CURRENT-VALUE WITH DISCLOSURE";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:set-value";
      source_name = "SET-VALUE";
      compact_name = "set_value";
      public_arguments = [ midnight_passing_value_declaration ];
      statements =
        [
          disclose;
          Stmt_exit_circuit
            { statement_id = "model:stmt:midnight:set-value:exit" };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:set-value:success";
            return_value = None;
            ledger_writes = [ "current_value" ];
        };
    }
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:disclosed-ledger-write:success";
      scenario_name = "verified-disclosed-write-success";
      entry_point = "set_value";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "disclosed-ledger-write";
            entry_name = "SET-VALUE";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:disclosed-ledger-write:passing-value";
            compact_name = "passing_value";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:disclosed-ledger-write:passing-value";
                  value = 7;
                };
            declaration = midnight_passing_value_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:disclosed-ledger-write:scenario:success";
            return_value = None;
            ledger_writes = [ "current_value" ];
          };
    }
  in
  {
    program_id = "model:program:midnight:disclosed-ledger-write";
    contract_name = "DISCLOSED-LEDGER-WRITE-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:disclosed-write:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-write:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:disclosed-write:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-write:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_current_value_output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:disclosed-write:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-write:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_passing_value_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_current_value_output_declaration;
        midnight_passing_value_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        (* Lane A: the pure-hash runner-stage scenarios (successful
           replay, runner/output defects) moved to this ledger program
           when pure circuits started failing closed; the replay
           harness addresses them by these scenario names. Same
           passing_value=7 input shape as the success scenario, with
           fresh IDs. *)
        {
          scenario_id =
            "model:scenario:midnight:disclosed-ledger-write:successful-replay";
          scenario_name = "successful-replay";
          entry_point = "set_value";
          boundary =
            Boundary_entry_arguments
              {
                abi_fixture_name = "disclosed-ledger-write";
                entry_name = "SET-VALUE";
              };
          inputs =
            [
              {
                input_id =
                  "model:input:midnight:disclosed-ledger-write:successful-replay";
                compact_name = "passing_value";
                value =
                  Scenario_integer
                    {
                      value_id =
                        "model:value:midnight:disclosed-ledger-write:successful-replay";
                      value = 7;
                    };
                declaration = midnight_passing_value_declaration;
              };
            ];
          expected_outcome =
            Expect_success
              {
                outcome_id =
                  "model:outcome:midnight:disclosed-ledger-write:successful-replay";
                return_value = None;
                ledger_writes = [ "current_value" ];
              };
        };
        {
          scenario_id =
            "model:scenario:midnight:disclosed-ledger-write:verified-success";
          scenario_name = "verified-success";
          entry_point = "set_value";
          boundary =
            Boundary_entry_arguments
              {
                abi_fixture_name = "disclosed-ledger-write";
                entry_name = "SET-VALUE";
              };
          inputs =
            [
              {
                input_id =
                  "model:input:midnight:disclosed-ledger-write:verified-success";
                compact_name = "passing_value";
                value =
                  Scenario_integer
                    {
                      value_id =
                        "model:value:midnight:disclosed-ledger-write:verified-success";
                      value = 7;
                    };
                declaration = midnight_passing_value_declaration;
              };
            ];
          expected_outcome =
            Expect_success
              {
                outcome_id =
                  "model:outcome:midnight:disclosed-ledger-write:verified-success";
                return_value = None;
                ledger_writes = [ "current_value" ];
              };
        };
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:disclosed-ledger-write:program";
          return_value = None;
          ledger_writes = [ "current_value" ];
        };
  }

let midnight_disclosed_ledger_bytes_program () =
  let passing_key =
    Expr_variable
      {
        expression_id = "model:expr:midnight:passing-key";
        compact_name = "passing_key";
      }
  in
  let ledger_key =
    Expr_variable
      {
        expression_id = "model:expr:midnight:ledger-key-output";
        compact_name = "ledger_key";
      }
  in
  let disclose =
    Stmt_disclose
      {
        statement_id = "model:stmt:midnight:disclose-ledger-key";
        source = passing_key;
        target = ledger_key;
        spelling =
          spelling "MOVE PASSING-KEY TO LEDGER-KEY WITH DISCLOSURE";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:set-key";
      source_name = "SET-KEY";
      compact_name = "set_key";
      public_arguments = [ midnight_passing_key_declaration ];
      statements =
        [
          disclose;
          Stmt_exit_circuit
            { statement_id = "model:stmt:midnight:set-key:exit" };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:set-key:success";
            return_value = None;
            ledger_writes = [ "ledger_key" ];
        };
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:disclosed-ledger-bytes:success";
      scenario_name = "verified-disclosed-bytes-success";
      entry_point = "set_key";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "disclosed-ledger-bytes";
            entry_name = "SET-KEY";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:disclosed-ledger-bytes:passing-key";
            compact_name = "passing_key";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:disclosed-ledger-bytes:passing-key";
                  bytes_hex = base_secret_hex;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_passing_key_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:disclosed-ledger-bytes:scenario:success";
            return_value = None;
            ledger_writes = [ "ledger_key" ];
          };
    }
  in
  {
    program_id = "model:program:midnight:disclosed-ledger-bytes";
    contract_name = "DISCLOSED-LEDGER-BYTES-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:disclosed-bytes:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-bytes:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:disclosed-bytes:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-bytes:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_ledger_key_output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:disclosed-bytes:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-bytes:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_passing_key_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_ledger_key_output_declaration;
        midnight_passing_key_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:disclosed-ledger-bytes:program";
          return_value = None;
          ledger_writes = [ "ledger_key" ];
        };
  }

let midnight_disclosed_ledger_field_program () =
  let passing_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:passing-field";
        compact_name = "passing_field";
      }
  in
  let current_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:current-field-output";
        compact_name = "current_field";
      }
  in
  let disclose =
    Stmt_disclose
      {
        statement_id = "model:stmt:midnight:disclose-current-field";
        source = passing_field;
        target = current_field;
        spelling =
          spelling "MOVE PASSING-FIELD TO CURRENT-FIELD WITH DISCLOSURE";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:set-field";
      source_name = "SET-FIELD";
      compact_name = "set_field";
      public_arguments = [ midnight_passing_field_declaration ];
      statements =
        [
          disclose;
          Stmt_exit_circuit
            { statement_id = "model:stmt:midnight:set-field:exit" };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:set-field:success";
            return_value = None;
            ledger_writes = [ "current_field" ];
        };
    }
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:disclosed-ledger-field:success";
      scenario_name = "verified-disclosed-field-success";
      entry_point = "set_field";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "disclosed-ledger-field";
            entry_name = "SET-FIELD";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:disclosed-ledger-field:passing-field";
            compact_name = "passing_field";
            value =
              Scenario_field_integer_text
                {
                  value_id =
                    "model:value:midnight:disclosed-ledger-field:passing-field";
                  integer_text = "42";
                };
            declaration = midnight_passing_field_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:disclosed-ledger-field:scenario:success";
            return_value = None;
            ledger_writes = [ "current_field" ];
          };
    }
  in
  {
    program_id = "model:program:midnight:disclosed-ledger-field";
    contract_name = "DISCLOSED-LEDGER-FIELD-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:disclosed-field:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-field:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:disclosed-field:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-field:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_current_field_output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:disclosed-field:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:disclosed-field:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_passing_field_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_current_field_output_declaration;
        midnight_passing_field_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:disclosed-ledger-field:program";
          return_value = None;
          ledger_writes = [ "current_field" ];
        };
  }

let midnight_branch_same_target_ledger_field_program () =
  let selector =
    Expr_variable
      {
        expression_id = "model:expr:midnight:branch:selector";
        compact_name = "selector";
      }
  in
  let selector_equals_one =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:branch:selector-equals-one";
        spelling = spelling "SELECTOR EQUAL 1";
        intrinsic_name = "EQUAL";
        arguments =
          [
            selector;
            Expr_integer
              {
                expression_id = "model:expr:midnight:branch:selector-one";
                value = 1;
              };
          ];
        semantic_domain = Domain_boolean;
      }
  in
  let then_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:branch:then-field";
        compact_name = "then_field";
      }
  in
  let else_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:branch:else-field";
        compact_name = "else_field";
      }
  in
  let then_current_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:branch:then-current-field";
        compact_name = "current_field";
      }
  in
  let else_current_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:branch:else-current-field";
        compact_name = "current_field";
      }
  in
  let then_disclose =
    Stmt_disclose
      {
        statement_id = "model:stmt:midnight:branch:then-disclose-current-field";
        source = then_field;
        target = then_current_field;
        spelling =
          spelling "MOVE THEN-FIELD TO CURRENT-FIELD WITH DISCLOSURE";
      }
  in
  let else_disclose =
    Stmt_disclose
      {
        statement_id = "model:stmt:midnight:branch:else-disclose-current-field";
        source = else_field;
        target = else_current_field;
        spelling =
          spelling "MOVE ELSE-FIELD TO CURRENT-FIELD WITH DISCLOSURE";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:branch:selector-if";
        condition = selector_equals_one;
        then_statements = [ then_disclose ];
        else_statements = [ else_disclose ];
        spelling = spelling "IF SELECTOR EQUAL 1";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:set-field-selected";
      source_name = "SET-FIELD-SELECTED";
      compact_name = "set_field_selected";
      public_arguments =
        [
          midnight_branch_selector_declaration;
          midnight_branch_then_field_declaration;
          midnight_branch_else_field_declaration;
        ];
      statements =
        [
          branch;
          Stmt_exit_circuit
            { statement_id = "model:stmt:midnight:branch:exit" };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:branch:set-field-selected:success";
            return_value = None;
            ledger_writes = [ "current_field" ];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:branch-field-ledger-write:success";
      scenario_name = "verified-branch-field-ledger-write-success";
      entry_point = "set_field_selected";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "branch-field-ledger-write";
            entry_name = "SET-FIELD-SELECTED";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:branch-field-ledger-write:selector";
            compact_name = "selector";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:branch-field-ledger-write:selector";
                  value = 1;
                };
            declaration = midnight_branch_selector_declaration;
          };
          {
            input_id =
              "model:input:midnight:branch-field-ledger-write:then-field";
            compact_name = "then_field";
            value =
              Scenario_field_integer_text
                {
                  value_id =
                    "model:value:midnight:branch-field-ledger-write:then-field";
                  integer_text = "42";
                };
            declaration = midnight_branch_then_field_declaration;
          };
          {
            input_id =
              "model:input:midnight:branch-field-ledger-write:else-field";
            compact_name = "else_field";
            value =
              Scenario_field_integer_text
                {
                  value_id =
                    "model:value:midnight:branch-field-ledger-write:else-field";
                  integer_text = "77";
                };
            declaration = midnight_branch_else_field_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:branch-field-ledger-write:scenario:success";
            return_value = None;
            ledger_writes = [ "current_field" ];
          };
    }
  in
  {
    program_id = "model:program:midnight:branch-field-ledger-write";
    contract_name = "BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:branch-field:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:branch-field:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:branch-field:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:branch-field:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations =
                  [ midnight_branch_current_field_output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:branch-field:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:branch-field:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_branch_selector_declaration;
                    midnight_branch_then_field_declaration;
                    midnight_branch_else_field_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_branch_current_field_output_declaration;
        midnight_branch_selector_declaration;
        midnight_branch_then_field_declaration;
        midnight_branch_else_field_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:branch-field-ledger-write:program";
          return_value = None;
          ledger_writes = [ "current_field" ];
        };
  }

let midnight_branch_same_target_ledger_variant_program ~kind ~program_id
    ~contract_name ~entry_id ~entry_source_name ~entry_compact_name
    ~abi_fixture_name ~(ledger_output : declaration)
    ~(then_declaration : declaration) ~(else_declaration : declaration)
    ~scenario_name ~then_value ~else_value =
  let selector =
    Expr_variable
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:branch:%s:selector" kind;
        compact_name = "selector";
      }
  in
  let selector_equals_one =
    Expr_intrinsic_call
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:branch:%s:selector-equals-one"
            kind;
        spelling = spelling "SELECTOR EQUAL 1";
        intrinsic_name = "EQUAL";
        arguments =
          [
            selector;
            Expr_integer
              {
                expression_id =
                  Printf.sprintf
                    "model:expr:midnight:branch:%s:selector-one" kind;
                value = 1;
              };
          ];
        semantic_domain = Domain_boolean;
      }
  in
  let then_source =
    Expr_variable
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:branch:%s:%s" kind
            then_declaration.compact_name;
        compact_name = then_declaration.compact_name;
      }
  in
  let else_source =
    Expr_variable
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:branch:%s:%s" kind
            else_declaration.compact_name;
        compact_name = else_declaration.compact_name;
      }
  in
  let current_target arm =
    Expr_variable
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:branch:%s:%s-%s" kind arm
            ledger_output.compact_name;
        compact_name = ledger_output.compact_name;
      }
  in
  let then_disclose =
    Stmt_disclose
      {
        statement_id =
          Printf.sprintf "model:stmt:midnight:branch:%s:then-disclose" kind;
        source = then_source;
        target = current_target "then";
        spelling =
          spelling
            (Printf.sprintf "MOVE %s TO %s WITH DISCLOSURE"
               then_declaration.source_name ledger_output.source_name);
      }
  in
  let else_disclose =
    Stmt_disclose
      {
        statement_id =
          Printf.sprintf "model:stmt:midnight:branch:%s:else-disclose" kind;
        source = else_source;
        target = current_target "else";
        spelling =
          spelling
            (Printf.sprintf "MOVE %s TO %s WITH DISCLOSURE"
               else_declaration.source_name ledger_output.source_name);
      }
  in
  let branch =
    Stmt_if
      {
        statement_id =
          Printf.sprintf "model:stmt:midnight:branch:%s:selector-if" kind;
        condition = selector_equals_one;
        then_statements = [ then_disclose ];
        else_statements = [ else_disclose ];
        spelling = spelling "IF SELECTOR EQUAL 1";
      }
  in
  let success_outcome suffix =
    Expect_success
      {
        outcome_id =
          Printf.sprintf "model:outcome:midnight:branch-%s:%s" kind suffix;
        return_value = None;
        ledger_writes = [ ledger_output.compact_name ];
      }
  in
  let entry =
    {
      entry_id;
      source_name = entry_source_name;
      compact_name = entry_compact_name;
      public_arguments =
        [
          midnight_branch_selector_declaration;
          then_declaration;
          else_declaration;
        ];
      statements =
        [
          branch;
          Stmt_exit_circuit
            {
              statement_id =
                Printf.sprintf "model:stmt:midnight:branch:%s:exit" kind;
            };
        ];
      expected_outcome = success_outcome "entry:success";
    }
  in
  let success_scenario =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:branch-%s-ledger-write:success"
          kind;
      scenario_name;
      entry_point = entry_compact_name;
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name; entry_name = entry_source_name };
      inputs =
        [
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:branch-%s-ledger-write:selector" kind;
            compact_name = "selector";
            value =
              Scenario_integer
                {
                  value_id =
                    Printf.sprintf
                      "model:value:midnight:branch-%s-ledger-write:selector"
                      kind;
                  value = 1;
                };
            declaration = midnight_branch_selector_declaration;
          };
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:branch-%s-ledger-write:%s" kind
                then_declaration.compact_name;
            compact_name = then_declaration.compact_name;
            value = then_value;
            declaration = then_declaration;
          };
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:branch-%s-ledger-write:%s" kind
                else_declaration.compact_name;
            compact_name = else_declaration.compact_name;
            value = else_value;
            declaration = else_declaration;
          };
        ];
      expected_outcome = success_outcome "scenario:success";
    }
  in
  {
    program_id;
    contract_name;
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            Printf.sprintf "model:division:midnight:branch-%s:environment"
              kind;
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  Printf.sprintf
                    "model:section:midnight:branch-%s:configuration" kind;
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            Printf.sprintf "model:division:midnight:branch-%s:data" kind;
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  Printf.sprintf
                    "model:section:midnight:branch-%s:ledger-storage" kind;
                section_kind = Ledger_storage_section;
                declarations = [ ledger_output ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            Printf.sprintf "model:division:midnight:branch-%s:procedure"
              kind;
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  Printf.sprintf "model:section:midnight:branch-%s:entry"
                    kind;
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_branch_selector_declaration;
                    then_declaration;
                    else_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        ledger_output;
        midnight_branch_selector_declaration;
        then_declaration;
        else_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome = success_outcome "program";
  }

let midnight_branch_same_target_ledger_boolean_program () =
  midnight_branch_same_target_ledger_variant_program ~kind:"boolean"
    ~program_id:"model:program:midnight:branch-boolean-ledger-write"
    ~contract_name:"BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL"
    ~entry_id:"model:entry:midnight:set-flag-selected"
    ~entry_source_name:"SET-FLAG-SELECTED"
    ~entry_compact_name:"set_flag_selected"
    ~abi_fixture_name:"branch-boolean-ledger-write"
    ~ledger_output:midnight_branch_current_boolean_output_declaration
    ~then_declaration:midnight_branch_then_boolean_declaration
    ~else_declaration:midnight_branch_else_boolean_declaration
    ~scenario_name:"verified-branch-boolean-ledger-write-success"
    ~then_value:
      (Scenario_boolean
         {
           value_id =
             "model:value:midnight:branch-boolean-ledger-write:then-flag";
           value = true;
         })
    ~else_value:
      (Scenario_boolean
         {
           value_id =
             "model:value:midnight:branch-boolean-ledger-write:else-flag";
           value = false;
         })

let midnight_branch_same_target_ledger_bytes_program () =
  midnight_branch_same_target_ledger_variant_program ~kind:"bytes"
    ~program_id:"model:program:midnight:branch-bytes-ledger-write"
    ~contract_name:"BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL"
    ~entry_id:"model:entry:midnight:set-key-selected"
    ~entry_source_name:"SET-KEY-SELECTED"
    ~entry_compact_name:"set_key_selected"
    ~abi_fixture_name:"branch-bytes-ledger-write"
    ~ledger_output:midnight_branch_current_bytes_output_declaration
    ~then_declaration:midnight_branch_then_bytes_declaration
    ~else_declaration:midnight_branch_else_bytes_declaration
    ~scenario_name:"verified-branch-bytes-ledger-write-success"
    ~then_value:
      (Scenario_bytes_hex
         {
           value_id =
             "model:value:midnight:branch-bytes-ledger-write:then-key";
           bytes_hex = midnight_branch_then_key_hex;
           semantic_domain = Domain_byte_vector;
           private_payload = false;
         })
    ~else_value:
      (Scenario_bytes_hex
         {
           value_id =
             "model:value:midnight:branch-bytes-ledger-write:else-key";
           bytes_hex = midnight_branch_else_key_hex;
           semantic_domain = Domain_byte_vector;
           private_payload = false;
         })

let midnight_byte_identity_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:byte-identity:source-value";
        compact_name = "source_value";
      }
  in
  let output_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:byte-identity:output-value";
        compact_name = "output_value";
      }
  in
  let identity =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:byte-identity:identity";
        spelling = spelling "FUNCTION IDENTITY(SOURCE-VALUE)";
        intrinsic_name = "IDENTITY";
        arguments = [ source_value ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:byte-identity:assign-output-value";
        target = output_value;
        source = identity;
        spelling =
          spelling "MOVE FUNCTION IDENTITY(SOURCE-VALUE) TO OUTPUT-VALUE";
      }
  in
  let return =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:byte-identity:return-output-value";
        value = output_value;
        spelling = spelling "GOBACK RETURNING OUTPUT-VALUE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:byte-identity:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_identity_source_bytes_declaration ];
      statements = [ assign; return ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:byte-identity:run:success";
            return_value = Some "output_value";
            ledger_writes = [];
        };
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:byte-identity:success";
      scenario_name = "verified-byte-identity-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "byte-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id = "model:input:midnight:byte-identity:source-value:success";
            compact_name = "source_value";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:byte-identity:source-value:success";
                  bytes_hex = base_secret_hex;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_identity_source_bytes_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:byte-identity:scenario:success";
            return_value = Some "output_value";
            ledger_writes = [];
          };
    }
  in
  let short_input_scenario =
    {
      scenario_id = "model:scenario:midnight:byte-identity:short-input";
      scenario_name = "byte-identity-short-input";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "byte-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id = "model:input:midnight:byte-identity:source-value:short";
            compact_name = "source_value";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:byte-identity:source-value:short";
                  bytes_hex = String.sub base_secret_hex 0 62;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_identity_source_bytes_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:byte-identity:source-value:short";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-bytes-wrong-exact-width";
            source_construct = "entryArguments:source_value";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:byte-identity";
    contract_name = "PURE-IDENTITY-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:byte-identity:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:byte-identity:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:byte-identity:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:byte-identity:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_identity_output_bytes_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:byte-identity:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:byte-identity:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_identity_source_bytes_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_identity_output_bytes_declaration;
        midnight_identity_source_bytes_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario; short_input_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:byte-identity:program";
          return_value = Some "output_value";
          ledger_writes = [];
        };
  }

let midnight_byte5_identity_program () =
  let source_declaration =
    midnight_identity_source_bytes_declaration_with_width
      ~profile:"byte5-identity" ~width:5
  in
  let output_declaration =
    midnight_identity_output_bytes_declaration_with_width
      ~profile:"byte5-identity" ~width:5
  in
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:byte5-identity:source-value";
        compact_name = "source_value";
      }
  in
  let output_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:byte5-identity:output-value";
        compact_name = "output_value";
      }
  in
  let identity =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:byte5-identity:identity";
        spelling = spelling "FUNCTION IDENTITY(SOURCE-VALUE)";
        intrinsic_name = "IDENTITY";
        arguments = [ source_value ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:byte5-identity:assign-output-value";
        target = output_value;
        source = identity;
        spelling =
          spelling "MOVE FUNCTION IDENTITY(SOURCE-VALUE) TO OUTPUT-VALUE";
      }
  in
  let return =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:byte5-identity:return-output-value";
        value = output_value;
        spelling = spelling "GOBACK RETURNING OUTPUT-VALUE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:byte5-identity:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ source_declaration ];
      statements = [ assign; return ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:byte5-identity:run:success";
            return_value = Some "output_value";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:byte5-identity:success";
      scenario_name = "verified-byte5-identity-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "byte5-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:byte5-identity:source-value:success";
            compact_name = "source_value";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:byte5-identity:source-value:success";
                  bytes_hex = "0102030405";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:byte5-identity:scenario:success";
            return_value = Some "output_value";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:byte5-identity";
    contract_name = "PURE-IDENTITY-BYTES5-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:byte5-identity:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:byte5-identity:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:byte5-identity:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:byte5-identity:working-storage";
                section_kind = Working_storage_section;
                declarations = [ output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:byte5-identity:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:byte5-identity:entry";
                section_kind = Linkage_section;
                declarations = [ source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ output_declaration; source_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:byte5-identity:program";
          return_value = Some "output_value";
          ledger_writes = [];
        };
  }

let midnight_uint64_identity_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint64-identity:source-value";
        compact_name = "source_value";
      }
  in
  let output_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint64-identity:output-value";
        compact_name = "output_value";
      }
  in
  let identity =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:uint64-identity:identity";
        spelling = spelling "FUNCTION IDENTITY(SOURCE-VALUE)";
        intrinsic_name = "IDENTITY";
        arguments = [ source_value ];
        semantic_domain = Domain_integer;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:uint64-identity:assign-output-value";
        target = output_value;
        source = identity;
        spelling =
          spelling "MOVE FUNCTION IDENTITY(SOURCE-VALUE) TO OUTPUT-VALUE";
      }
  in
  let return =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:uint64-identity:return-output-value";
        value = output_value;
        spelling = spelling "GOBACK RETURNING OUTPUT-VALUE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint64-identity:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_identity_source_uint64_declaration ];
      statements = [ assign; return ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:uint64-identity:run:success";
            return_value = Some "output_value";
            ledger_writes = [];
        };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:uint64-identity:success";
      scenario_name = "verified-uint64-identity-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint64-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint64-identity:source-value:success";
            compact_name = "source_value";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:uint64-identity:source-value:success";
                  value = 42;
                };
            declaration = midnight_identity_source_uint64_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint64-identity:scenario:success";
            return_value = Some "output_value";
            ledger_writes = [];
          };
    }
  in
  let negative_scenario =
    {
      scenario_id = "model:scenario:midnight:uint64-identity:negative";
      scenario_name = "uint64-identity-negative";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint64-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint64-identity:source-value:negative";
            compact_name = "source_value";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:uint64-identity:source-value:negative";
                  value = -1;
                };
            declaration = midnight_identity_source_uint64_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:uint64-identity:source-value:negative";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-integer-out-of-range";
            source_construct = "entryArguments:source_value";
            private_data_must_be_redacted = false;
          };
    }
  in
  let overflow_scenario =
    {
      scenario_id = "model:scenario:midnight:uint64-identity:overflow";
      scenario_name = "uint64-identity-overflow";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint64-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint64-identity:source-value:overflow";
            compact_name = "source_value";
            value =
              Scenario_integer_text
                {
                  value_id =
                    "model:value:midnight:uint64-identity:source-value:overflow";
                  integer_text = "18446744073709551616";
                };
            declaration = midnight_identity_source_uint64_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:uint64-identity:source-value:overflow";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-integer-out-of-range";
            source_construct = "entryArguments:source_value";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:uint64-identity";
    contract_name = "PURE-IDENTITY-UINT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:uint64-identity:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-identity:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:uint64-identity:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-identity:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_identity_output_uint64_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:uint64-identity:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:uint64-identity:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_identity_source_uint64_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_identity_output_uint64_declaration;
        midnight_identity_source_uint64_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario; negative_scenario; overflow_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:uint64-identity:program";
          return_value = Some "output_value";
          ledger_writes = [];
        };
  }

let midnight_field_identity_program () =
  let source_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:field-identity:source-field";
        compact_name = "source_field";
      }
  in
  let output_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:field-identity:output-field";
        compact_name = "output_field";
      }
  in
  let identity =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:field-identity:identity";
        spelling = spelling "FUNCTION IDENTITY(SOURCE-FIELD)";
        intrinsic_name = "IDENTITY";
        arguments = [ source_field ];
        semantic_domain = Domain_field;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:field-identity:assign-output-field";
        target = output_field;
        source = identity;
        spelling =
          spelling "MOVE FUNCTION IDENTITY(SOURCE-FIELD) TO OUTPUT-FIELD";
      }
  in
  let return =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:field-identity:return-output-field";
        value = output_field;
        spelling = spelling "GOBACK RETURNING OUTPUT-FIELD.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:field-identity:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_identity_source_field_declaration ];
      statements = [ assign; return ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:field-identity:run:success";
            return_value = Some "output_field";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:field-identity:success";
      scenario_name = "verified-field-identity-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:field-identity:source-field:success";
            compact_name = "source_field";
            value =
              Scenario_field_integer_text
                {
                  value_id =
                    "model:value:midnight:field-identity:source-field:success";
                  integer_text = "42";
                };
            declaration = midnight_identity_source_field_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:field-identity:scenario";
            return_value = Some "42";
            ledger_writes = [];
          };
    }
  in
  let over_modulus_scenario =
    {
      scenario_id = "model:scenario:midnight:field-identity:over-modulus";
      scenario_name = "field-identity-over-modulus";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:field-identity:source-field:over-modulus";
            compact_name = "source_field";
            value =
              Scenario_field_integer_text
                {
                  value_id =
                    "model:value:midnight:field-identity:source-field:over-modulus";
                  integer_text =
                    Cabol_midnight.Field_policy.modulus ^ "0";
                };
            declaration = midnight_identity_source_field_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:field-identity:source-field:over-modulus";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-integer-out-of-range";
            source_construct = "entryArguments:source_field";
            private_data_must_be_redacted = false;
          };
    }
  in
  let wrong_domain_scenario =
    {
      scenario_id = "model:scenario:midnight:field-identity:wrong-domain";
      scenario_name = "field-identity-wrong-domain";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:field-identity:source-field:wrong-domain";
            compact_name = "source_field";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:field-identity:source-field:wrong-domain";
                  bytes_hex = "00";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_identity_source_field_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:field-identity:source-field:wrong-domain";
            phase = Phase_input_adapter;
            diagnostic_code = "official-proof-runner-replay-missing-integer";
            source_construct = "entryArguments:source_field";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:field-identity";
    contract_name = "FIELD-IDENTITY-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:field-identity:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-identity:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:field-identity:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-identity:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_identity_output_field_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:field-identity:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:field-identity:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_identity_source_field_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_identity_output_field_declaration;
        midnight_identity_source_field_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [ success_scenario; over_modulus_scenario; wrong_domain_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:field-identity:program";
          return_value = Some "output_field";
          ledger_writes = [];
        };
  }

let midnight_boolean_identity_program () =
  let flag =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-identity:flag";
        compact_name = "flag";
      }
  in
  let out_flag =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-identity:out-flag";
        compact_name = "out_flag";
      }
  in
  let identity =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:boolean-identity:identity";
        spelling = spelling "FUNCTION IDENTITY(FLAG)";
        intrinsic_name = "IDENTITY";
        arguments = [ flag ];
        semantic_domain = Domain_boolean;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:boolean-identity:assign-out-flag";
        target = out_flag;
        source = identity;
        spelling = spelling "MOVE FUNCTION IDENTITY(FLAG) TO OUT-FLAG";
      }
  in
  let return =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:boolean-identity:return-out-flag";
        value = out_flag;
        spelling = spelling "GOBACK RETURNING OUT-FLAG.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:boolean-identity:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_identity_source_boolean_declaration ];
      statements = [ assign; return ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-identity:run:success";
            return_value = Some "out_flag";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-identity:success";
      scenario_name = "verified-boolean-identity-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id = "model:input:midnight:boolean-identity:flag:success";
            compact_name = "flag";
            value =
              Scenario_boolean
                {
                  value_id =
                    "model:value:midnight:boolean-identity:flag:success";
                  value = true;
                };
            declaration = midnight_identity_source_boolean_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:boolean-identity:scenario";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let false_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-identity:false";
      scenario_name = "verified-boolean-identity-false-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id = "model:input:midnight:boolean-identity:flag:false";
            compact_name = "flag";
            value =
              Scenario_boolean
                {
                  value_id =
                    "model:value:midnight:boolean-identity:flag:false";
                  value = false;
                };
            declaration = midnight_identity_source_boolean_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-identity:false-scenario";
            return_value = Some "false";
            ledger_writes = [];
          };
    }
  in
  let wrong_domain_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-identity:wrong-domain";
      scenario_name = "boolean-identity-wrong-domain";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-identity"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:boolean-identity:flag:wrong-domain";
            compact_name = "flag";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:boolean-identity:flag:wrong-domain";
                  value = 1;
                };
            declaration = midnight_identity_source_boolean_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:boolean-identity:flag:wrong-domain";
            phase = Phase_input_adapter;
            diagnostic_code = "official-proof-runner-replay-missing-boolean";
            source_construct = "entryArguments:flag";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:boolean-identity";
    contract_name = "BOOLEAN-IDENTITY-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:boolean-identity:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-identity:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:boolean-identity:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-identity:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_identity_output_boolean_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:boolean-identity:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-identity:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_identity_source_boolean_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_identity_output_boolean_declaration;
        midnight_identity_source_boolean_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [ success_scenario; false_scenario; wrong_domain_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:boolean-identity:program";
          return_value = Some "out_flag";
          ledger_writes = [];
        };
  }

let midnight_witness_hash_disclosure_program () =
  let domain =
    Expr_variable
      {
        expression_id = "model:expr:midnight:witness-hash:domain-separator";
        compact_name = "domain_separator";
      }
  in
  let secret =
    Expr_variable
      {
        expression_id = "model:expr:midnight:witness-hash:secret-key";
        compact_name = "secret_key";
      }
  in
  let derived =
    Expr_variable
      {
        expression_id = "model:expr:midnight:witness-hash:derived-key";
        compact_name = "derived_key";
      }
  in
  let author =
    Expr_variable
      {
        expression_id = "model:expr:midnight:witness-hash:author-public-key";
        compact_name = "author_public_key";
      }
  in
  let fetch_secret =
    Stmt_call
      {
        statement_id = "model:stmt:midnight:witness-hash:get-local-witness";
        target_name = "GET-LOCAL-WITNESS";
        arguments = [];
        returning = Some secret;
        spelling = spelling "CALL \"GET-LOCAL-WITNESS\" RETURNING SECRET-KEY";
      }
  in
  let hash =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:witness-hash:persistent-hash";
        spelling =
          spelling "FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)";
        intrinsic_name = "PERSISTENT-HASH";
        arguments = [ domain; secret ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let assign_hash =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:witness-hash:assign-derived-key";
        target = derived;
        source = hash;
        spelling =
          spelling
            "MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY) TO \
             DERIVED-KEY";
      }
  in
  let disclose =
    Stmt_disclose
      {
        statement_id =
          "model:stmt:midnight:witness-hash:disclose-author-public-key";
        source = derived;
        target = author;
        spelling =
          spelling "MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:witness-hash:post";
      source_name = "POST";
      compact_name = "post";
      public_arguments = [];
      statements =
        [
          fetch_secret;
          assign_hash;
          disclose;
          Stmt_exit_circuit
            { statement_id = "model:stmt:midnight:witness-hash:exit" };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:witness-hash:post:success";
            return_value = None;
            ledger_writes = [ "author_public_key" ];
        };
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let witness_value ~value_id ~bytes_hex =
    Scenario_bytes_hex
      {
        value_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = true;
      }
  in
  let witness_input ~input_id value =
    {
      input_id;
      compact_name = "secret_key";
      value;
      declaration = midnight_witness_secret_key_declaration;
    }
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:witness-hash-disclosure:success";
      scenario_name = "verified-witness-hash-disclose-success";
      entry_point = "post";
      boundary =
        Boundary_witness_return
          {
            abi_fixture_name = "witness-hash";
            callback_name = "GET-LOCAL-WITNESS";
          };
      inputs =
        [
          witness_input
            ~input_id:
              "model:input:midnight:witness-hash:secret-key:success"
            (witness_value
               ~value_id:
                 "model:value:midnight:witness-hash:secret-key:success"
               ~bytes_hex:base_secret_hex);
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:witness-hash-disclosure:scenario:success";
            return_value = None;
            ledger_writes = [ "author_public_key" ];
          };
    }
  in
  let short_return_scenario =
    {
      scenario_id =
        "model:scenario:midnight:witness-hash-disclosure:short-return";
      scenario_name = "witness-hash-short-return";
      entry_point = "post";
      boundary =
        Boundary_witness_return
          {
            abi_fixture_name = "witness-hash";
            callback_name = "GET-LOCAL-WITNESS";
          };
      inputs =
        [
          witness_input
            ~input_id:
              "model:input:midnight:witness-hash:secret-key:short-return"
            (witness_value
               ~value_id:
                 "model:value:midnight:witness-hash:secret-key:short-return"
               ~bytes_hex:(String.sub base_secret_hex 0 62));
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:witness-hash:secret-key:short-return";
            phase = Phase_proof_setup;
            diagnostic_code =
              "official-proof-runner-replay-bytes-wrong-exact-width";
            source_construct = "witnessReturns:get_local_witness";
            private_data_must_be_redacted = true;
          };
    }
  in
  {
    program_id = "model:program:midnight:witness-hash-disclosure";
    contract_name = "WITNESS-HASH-DISCLOSE-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:witness-hash:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:witness-hash:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:witness-hash:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:witness-hash:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_domain_separator_declaration;
                    midnight_derived_key_declaration;
                  ];
                entries = [];
              };
              {
                section_id =
                  "model:section:midnight:witness-hash:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_author_public_key_output_declaration ];
                entries = [];
              };
              {
                section_id =
                  "model:section:midnight:witness-hash:witness-storage";
                section_kind = Witness_storage_section;
                declarations = [ midnight_witness_secret_key_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:witness-hash:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:witness-hash:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_domain_separator_declaration;
        midnight_derived_key_declaration;
        midnight_author_public_key_output_declaration;
        midnight_witness_secret_key_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario; short_return_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:witness-hash-disclosure:program";
          return_value = None;
          ledger_writes = [ "author_public_key" ];
        };
  }

let midnight_privacy_bulletin_board_program () =
  let variable suffix compact_name =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:privacy-bulletin-board:" ^ suffix;
        compact_name;
      }
  in
  let post_guard_failure =
    {
      failure_id = "model:failure:midnight:privacy-bulletin-board:post-occupied";
      phase = Phase_contract_reject;
      diagnostic_code = "BB-POST-001";
      source_construct =
        "IF NOT STATUS-VACANT REJECT-TRANSACTION CODE \"BB-POST-001\"";
      private_data_must_be_redacted = false;
    }
  in
  let clear_vacant_failure =
    {
      failure_id = "model:failure:midnight:privacy-bulletin-board:clear-vacant";
      phase = Phase_contract_reject;
      diagnostic_code = "BB-CLEAR-001";
      source_construct =
        "IF NOT STATUS-OCCUPIED REJECT-TRANSACTION CODE \"BB-CLEAR-001\"";
      private_data_must_be_redacted = false;
    }
  in
  let clear_auth_failure =
    {
      failure_id = "model:failure:midnight:privacy-bulletin-board:clear-auth";
      phase = Phase_contract_reject;
      diagnostic_code = "BB-AUTH-001";
      source_construct =
        "IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY REJECT-TRANSACTION CODE \
         \"BB-AUTH-001\"";
      private_data_must_be_redacted = true;
    }
  in
  let post_secret = variable "post:secret-key" "secret_key" in
  let post_domain = variable "post:domain-separator" "domain_separator" in
  let post_derived = variable "post:derived-key" "derived_key" in
  let post_message = variable "post:passing-message" "passing_message" in
  let post_status = variable "post:board-status" "board_status" in
  let post_current_message =
    variable "post:current-message" "current_message"
  in
  let post_author =
    variable "post:author-public-key" "author_public_key"
  in
  let post_hash =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:privacy-bulletin-board:post:persistent-hash";
        spelling =
          spelling "FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)";
        intrinsic_name = "PERSISTENT-HASH";
        arguments = [ post_domain; post_secret ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let post_entry =
    {
      entry_id = "model:entry:midnight:privacy-bulletin-board:post-message";
      source_name = "POST-MESSAGE";
      compact_name = "post_message";
      public_arguments = [ midnight_bulletin_passing_message_declaration ];
      statements =
        [
          Stmt_reject
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:guard";
              failure = post_guard_failure;
              spelling =
                spelling
                  "IF NOT STATUS-VACANT REJECT-TRANSACTION CODE \
                   \"BB-POST-001\"";
            };
          Stmt_call
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:get-local-witness";
              target_name = "GET-LOCAL-WITNESS";
              arguments = [];
              returning = Some post_secret;
              spelling =
                spelling "CALL \"GET-LOCAL-WITNESS\" RETURNING SECRET-KEY";
            };
          Stmt_assign
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:assign-derived-key";
              target = post_derived;
              source = post_hash;
              spelling =
                spelling
                  "MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, \
                   SECRET-KEY) TO DERIVED-KEY";
            };
          Stmt_disclose
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:disclose-status";
              source =
                Expr_integer
                  {
                    expression_id =
                      "model:expr:midnight:privacy-bulletin-board:post:occupied-status";
                    value = 1;
                  };
              target = post_status;
              spelling = spelling "MOVE 1 TO BOARD-STATUS WITH DISCLOSURE";
            };
          Stmt_disclose
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:disclose-message";
              source = post_message;
              target = post_current_message;
              spelling =
                spelling
                  "MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE";
            };
          Stmt_disclose
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:disclose-author";
              source = post_derived;
              target = post_author;
              spelling =
                spelling
                  "MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE";
            };
          Stmt_exit_circuit
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:post:exit";
            };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:privacy-bulletin-board:post:success";
            return_value = None;
            ledger_writes =
              [ "board_status"; "current_message"; "author_public_key" ];
          };
    }
  in
  let clear_secret = variable "clear:secret-key" "secret_key" in
  let clear_domain = variable "clear:domain-separator" "domain_separator" in
  let clear_derived = variable "clear:derived-key" "derived_key" in
  let clear_status = variable "clear:board-status" "board_status" in
  let clear_current_message =
    variable "clear:current-message" "current_message"
  in
  let clear_author =
    variable "clear:author-public-key" "author_public_key"
  in
  let clear_hash =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:privacy-bulletin-board:clear:persistent-hash";
        spelling =
          spelling "FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)";
        intrinsic_name = "PERSISTENT-HASH";
        arguments = [ clear_domain; clear_secret ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let clear_entry =
    {
      entry_id = "model:entry:midnight:privacy-bulletin-board:clear-message";
      source_name = "CLEAR-MESSAGE";
      compact_name = "clear_message";
      public_arguments = [];
      statements =
        [
          Stmt_reject
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:vacant-guard";
              failure = clear_vacant_failure;
              spelling =
                spelling
                  "IF NOT STATUS-OCCUPIED REJECT-TRANSACTION CODE \
                   \"BB-CLEAR-001\"";
            };
          Stmt_call
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:get-local-witness";
              target_name = "GET-LOCAL-WITNESS";
              arguments = [];
              returning = Some clear_secret;
              spelling =
                spelling "CALL \"GET-LOCAL-WITNESS\" RETURNING SECRET-KEY";
            };
          Stmt_assign
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:assign-derived-key";
              target = clear_derived;
              source = clear_hash;
              spelling =
                spelling
                  "MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, \
                   SECRET-KEY) TO DERIVED-KEY";
            };
          Stmt_reject
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:auth-guard";
              failure = clear_auth_failure;
              spelling =
                spelling
                  "IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY \
                   REJECT-TRANSACTION CODE \"BB-AUTH-001\"";
            };
          Stmt_disclose
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:disclose-status";
              source =
                Expr_integer
                  {
                    expression_id =
                      "model:expr:midnight:privacy-bulletin-board:clear:vacant-status";
                    value = 0;
                  };
              target = clear_status;
              spelling = spelling "MOVE 0 TO BOARD-STATUS WITH DISCLOSURE";
            };
          Stmt_disclose
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:disclose-message";
              source =
                Expr_bytes_hex
                  {
                    expression_id =
                      "model:expr:midnight:privacy-bulletin-board:clear:spaces-message";
                    bytes_hex = "";
                    semantic_domain = Domain_bytes;
                  };
              target = clear_current_message;
              spelling =
                spelling "MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE";
            };
          Stmt_disclose
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:disclose-author";
              source =
                Expr_bytes_hex
                  {
                    expression_id =
                      "model:expr:midnight:privacy-bulletin-board:clear:low-values-author";
                    bytes_hex = "";
                    semantic_domain = Domain_byte_vector;
                  };
              target = clear_author;
              spelling =
                spelling "MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE";
            };
          Stmt_exit_circuit
            {
              statement_id =
                "model:stmt:midnight:privacy-bulletin-board:clear:exit";
            };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:privacy-bulletin-board:clear:success";
            return_value = None;
            ledger_writes =
              [ "board_status"; "current_message"; "author_public_key" ];
          };
    }
  in
  let success_outcome slug =
    Expect_success
      {
        outcome_id =
          "model:outcome:midnight:privacy-bulletin-board:replay:" ^ slug;
        return_value = None;
        ledger_writes =
          [ "board_status"; "current_message"; "author_public_key" ];
      }
  in
  let message_input slug =
    {
      input_id =
        "model:input:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":passing-message";
      compact_name = "passing_message";
      declaration = midnight_bulletin_passing_message_declaration;
      value =
        Scenario_bytes_hex
          {
            value_id =
              "model:value:midnight:privacy-bulletin-board:replay:" ^ slug
              ^ ":passing-message";
            bytes_hex = midnight_bulletin_message_hex;
            semantic_domain = Domain_bytes;
            private_payload = false;
          };
    }
  in
  let status_input slug value =
    {
      input_id =
        "model:input:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":board-status";
      compact_name = "board_status";
      declaration = midnight_bulletin_board_status_snapshot_declaration;
      value =
        Scenario_integer
          {
            value_id =
              "model:value:midnight:privacy-bulletin-board:replay:" ^ slug
              ^ ":board-status";
            value;
          };
    }
  in
  let author_input slug =
    {
      input_id =
        "model:input:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":author-public-key";
      compact_name = "author_public_key";
      declaration = midnight_bulletin_author_public_key_snapshot_declaration;
      value =
        Scenario_bytes_hex
          {
            value_id =
              "model:value:midnight:privacy-bulletin-board:replay:" ^ slug
              ^ ":author-public-key";
            bytes_hex = midnight_bulletin_author_hex;
            semantic_domain = Domain_byte_vector;
            private_payload = false;
          };
    }
  in
  let witness_input slug =
    {
      input_id =
        "model:input:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":secret-key";
      compact_name = "get_local_witness";
      declaration = midnight_bulletin_secret_key_declaration;
      value =
        Scenario_bytes_hex
          {
            value_id =
              "model:value:midnight:privacy-bulletin-board:replay:" ^ slug
              ^ ":secret-key";
            bytes_hex = midnight_bulletin_secret_hex;
            semantic_domain = Domain_byte_vector;
            private_payload = true;
          };
    }
  in
  let post_entry_replay_scenario scenario_name slug =
    {
      scenario_id =
        "model:scenario:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":post-entry-arguments";
      scenario_name = scenario_name ^ ":post_message-entry-arguments";
      entry_point = "post_message";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "privacy-bulletin-board";
            entry_name = "post_message";
          };
      inputs = [ message_input (slug ^ ":post-entry-arguments") ];
      expected_outcome = success_outcome (slug ^ ":post-entry-arguments");
    }
  in
  let post_ledger_replay_scenario scenario_name slug =
    {
      scenario_id =
        "model:scenario:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":post-ledger-snapshots";
      scenario_name = scenario_name ^ ":post_message-ledger-snapshots";
      entry_point = "post_message";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "privacy-bulletin-board";
            entry_name = "post_message";
          };
      inputs = [ status_input (slug ^ ":post-ledger-snapshots") 0 ];
      expected_outcome = success_outcome (slug ^ ":post-ledger-snapshots");
    }
  in
  let witness_replay_scenario scenario_name slug entry_point =
    {
      scenario_id =
        "model:scenario:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":" ^ entry_point ^ ":witness-return";
      scenario_name = scenario_name ^ ":" ^ entry_point ^ "-witness-return";
      entry_point;
      boundary =
        Boundary_witness_return
          {
            abi_fixture_name = "privacy-bulletin-board";
            callback_name = "get_local_witness";
          };
      inputs = [ witness_input (slug ^ ":" ^ entry_point ^ ":witness-return") ];
      expected_outcome =
        success_outcome (slug ^ ":" ^ entry_point ^ ":witness-return");
    }
  in
  let clear_entry_replay_scenario scenario_name slug =
    {
      scenario_id =
        "model:scenario:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":clear-entry-arguments";
      scenario_name = scenario_name ^ ":clear_message-entry-arguments";
      entry_point = "clear_message";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "privacy-bulletin-board";
            entry_name = "clear_message";
          };
      inputs = [];
      expected_outcome = success_outcome (slug ^ ":clear-entry-arguments");
    }
  in
  let clear_ledger_replay_scenario scenario_name slug =
    {
      scenario_id =
        "model:scenario:midnight:privacy-bulletin-board:replay:" ^ slug
        ^ ":clear-ledger-snapshots";
      scenario_name = scenario_name ^ ":clear_message-ledger-snapshots";
      entry_point = "clear_message";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "privacy-bulletin-board";
            entry_name = "clear_message";
          };
      inputs =
        [
          status_input (slug ^ ":clear-ledger-snapshots") 1;
          author_input (slug ^ ":clear-ledger-snapshots");
        ];
      expected_outcome = success_outcome (slug ^ ":clear-ledger-snapshots");
    }
  in
  let incomplete_replay_scenario_name =
    "verified-incomplete-replay-coverage"
  in
  let bundle_replay_scenario_name = "verified-bulletin-bundle-success" in
  let replay_scenarios =
    [
      post_entry_replay_scenario incomplete_replay_scenario_name
        "verified-incomplete";
      post_ledger_replay_scenario incomplete_replay_scenario_name
        "verified-incomplete";
      witness_replay_scenario incomplete_replay_scenario_name
        "verified-incomplete" "post_message";
      post_entry_replay_scenario bundle_replay_scenario_name
        "verified-bundle";
      post_ledger_replay_scenario bundle_replay_scenario_name
        "verified-bundle";
      witness_replay_scenario bundle_replay_scenario_name "verified-bundle"
        "post_message";
      clear_entry_replay_scenario bundle_replay_scenario_name
        "verified-bundle";
      clear_ledger_replay_scenario bundle_replay_scenario_name
        "verified-bundle";
      witness_replay_scenario bundle_replay_scenario_name "verified-bundle"
        "clear_message";
    ]
  in
  {
    program_id = "model:program:midnight:privacy-bulletin-board";
    contract_name = "PRIVACY-BULLETIN-BOARD";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:privacy-bulletin-board:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:privacy-bulletin-board:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:privacy-bulletin-board:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:privacy-bulletin-board:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_bulletin_domain_separator_declaration;
                    midnight_bulletin_derived_key_declaration;
                  ];
                entries = [];
              };
              {
                section_id =
                  "model:section:midnight:privacy-bulletin-board:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations =
                  [
                    midnight_bulletin_board_status_declaration;
                    midnight_bulletin_current_message_declaration;
                    midnight_bulletin_author_public_key_declaration;
                  ];
                entries = [];
              };
              {
                section_id =
                  "model:section:midnight:privacy-bulletin-board:witness-storage";
                section_kind = Witness_storage_section;
                declarations = [ midnight_bulletin_secret_key_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:privacy-bulletin-board:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:privacy-bulletin-board:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_bulletin_passing_message_declaration ];
                entries = [ post_entry; clear_entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_bulletin_domain_separator_declaration;
        midnight_bulletin_derived_key_declaration;
        midnight_bulletin_board_status_declaration;
        midnight_bulletin_current_message_declaration;
        midnight_bulletin_author_public_key_declaration;
        midnight_bulletin_secret_key_declaration;
        midnight_bulletin_passing_message_declaration;
      ];
    entry_points = [ post_entry; clear_entry ];
    scenarios = replay_scenarios;
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:privacy-bulletin-board:program";
          return_value = None;
          ledger_writes =
            [ "board_status"; "current_message"; "author_public_key" ];
        };
  }

let midnight_read_only_ledger_program () =
  let ledger_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:current-value";
        compact_name = "current_value";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:return-current-value";
        value = ledger_value;
        spelling = spelling "GOBACK RETURNING CURRENT-VALUE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:read-value";
      source_name = "READ-VALUE";
      compact_name = "read_value";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:read-value:success";
            return_value = Some "current_value";
            ledger_writes = [];
        };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:read-only-ledger:success";
      scenario_name = "verified-ledger-success";
      entry_point = "read_value";
      boundary =
        Boundary_ledger_snapshots
          { abi_fixture_name = "read-only-ledger"; entry_name = "read_value" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger:current-value:success";
            compact_name = "current_value";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:read-only-ledger:current-value:success";
                  value = 7;
                };
            declaration = midnight_current_value_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:read-only-ledger:scenario:success";
            return_value = Some "current_value";
            ledger_writes = [];
          };
    }
  in
  let overflow_scenario =
    {
      scenario_id = "model:scenario:midnight:read-only-ledger:overflow";
      scenario_name = "ledger-snapshot-overflow";
      entry_point = "read_value";
      boundary =
        Boundary_ledger_snapshots
          { abi_fixture_name = "read-only-ledger"; entry_name = "read_value" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger:current-value:overflow";
            compact_name = "current_value";
            value =
              Scenario_integer_text
                {
                  value_id =
                    "model:value:midnight:read-only-ledger:current-value:overflow";
                  integer_text = "18446744073709551616";
                };
            declaration = midnight_current_value_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:read-only-ledger:current-value:overflow";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-integer-out-of-range";
            source_construct = "ledgerSnapshots:current_value";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:read-only-ledger";
    contract_name = "READ-ONLY-LEDGER-DIRECT";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:read-only:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:read-only:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_current_value_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:read-only:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:read-only:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_current_value_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario; overflow_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:read-only-ledger:program";
          return_value = Some "current_value";
          ledger_writes = [];
        };
  }

let midnight_read_only_ledger_group_leaf_program () =
  let account_nonce =
    Expr_variable
      {
        expression_id = "model:expr:midnight:account-state:account-nonce";
        compact_name = "account_nonce";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:account-state:return-account-nonce";
        value = account_nonce;
        spelling =
          spelling "GOBACK RETURNING ACCOUNT-NONCE OF ACCOUNT-STATE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:account-state:read-nonce";
      source_name = "READ-NONCE";
      compact_name = "read_nonce";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:account-state:read-nonce:success";
            return_value = Some "account_nonce";
            ledger_writes = [];
        };
    }
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:read-only-ledger-group-leaf:success";
      scenario_name = "verified-ledger-group-leaf-success";
      entry_point = "read_nonce";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "read-only-ledger-group-leaf";
            entry_name = "read_nonce";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger-group-leaf:account-nonce";
            compact_name = "account_nonce";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:read-only-ledger-group-leaf:account-nonce";
                  value = 42;
                };
            declaration = midnight_account_nonce_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:read-only-ledger-group-leaf:scenario:success";
            return_value = Some "account_nonce";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:read-only-ledger-group-leaf";
    contract_name = "READ-ONLY-LEDGER-GROUP-LEAF";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:read-only-group-leaf:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-group-leaf:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:read-only-group-leaf:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-group-leaf:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations =
                  [
                    midnight_account_nonce_declaration;
                    midnight_account_key_declaration;
                  ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:read-only-group-leaf:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-group-leaf:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [ midnight_account_nonce_declaration; midnight_account_key_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:read-only-ledger-group-leaf:program";
          return_value = Some "account_nonce";
          ledger_writes = [];
        };
  }

let midnight_read_only_ledger_bytes_program () =
  let ledger_key =
    Expr_variable
      {
        expression_id = "model:expr:midnight:ledger-key";
        compact_name = "ledger_key";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:return-ledger-key";
        value = ledger_key;
        spelling = spelling "GOBACK RETURNING LEDGER-KEY.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:read-key";
      source_name = "READ-KEY";
      compact_name = "read_key";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:read-key:success";
            return_value = Some "ledger_key";
            ledger_writes = [];
        };
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:read-only-ledger-bytes:success";
      scenario_name = "verified-ledger-bytes-success";
      entry_point = "read_key";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "read-only-ledger-bytes";
            entry_name = "read_key";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger-bytes:ledger-key:success";
            compact_name = "ledger_key";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:read-only-ledger-bytes:ledger-key:success";
                  bytes_hex = base_secret_hex;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_ledger_key_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:read-only-ledger-bytes:scenario:success";
            return_value = Some "ledger_key";
            ledger_writes = [];
          };
    }
  in
  let short_snapshot_scenario =
    {
      scenario_id = "model:scenario:midnight:read-only-ledger-bytes:short";
      scenario_name = "ledger-bytes-short-snapshot";
      entry_point = "read_key";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "read-only-ledger-bytes";
            entry_name = "read_key";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger-bytes:ledger-key:short";
            compact_name = "ledger_key";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:read-only-ledger-bytes:ledger-key:short";
                  bytes_hex = String.sub base_secret_hex 0 62;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_ledger_key_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:read-only-ledger-bytes:ledger-key:short";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-bytes-wrong-exact-width";
            source_construct = "ledgerSnapshots:ledger_key";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:read-only-ledger-bytes";
    contract_name = "READ-ONLY-LEDGER-BYTES";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:read-only-bytes:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-bytes:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:read-only-bytes:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-bytes:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_ledger_key_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:read-only-bytes:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:read-only-bytes:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_ledger_key_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario; short_snapshot_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:read-only-ledger-bytes:program";
          return_value = Some "ledger_key";
          ledger_writes = [];
        };
  }

let midnight_read_only_ledger_vector_program () =
  let ledger_keys =
    Expr_variable
      {
        expression_id = "model:expr:midnight:ledger-keys";
        compact_name = "ledger_keys";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:return-ledger-keys";
        value = ledger_keys;
        spelling = spelling "GOBACK RETURNING LEDGER-KEYS.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:read-keys";
      source_name = "READ-KEYS";
      compact_name = "read_keys";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:read-keys:success";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let element element_id bytes_hex =
    Scenario_bytes_hex
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:read-only-ledger-vector:ledger-keys:%s"
            element_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          "model:value:midnight:read-only-ledger-vector:ledger-keys:" ^ suffix;
        elements;
        element_semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:read-only-ledger-vector:success";
      scenario_name = "verified-ledger-vector-success";
      entry_point = "read_keys";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "read-only-ledger-vector";
            entry_name = "read_keys";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger-vector:ledger-keys:success";
            compact_name = "ledger_keys";
            value =
              vector_value "success"
                [
                  element "0"
                    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
                  element "1"
                    "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
                  element "2"
                    "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
                ];
            declaration = midnight_ledger_keys_vector_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:read-only-ledger-vector:scenario:success";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    {
      scenario_id =
        "model:scenario:midnight:read-only-ledger-vector:count-mismatch";
      scenario_name = "ledger-vector-count-mismatch";
      entry_point = "read_keys";
      boundary =
        Boundary_ledger_snapshots
          {
            abi_fixture_name = "read-only-ledger-vector";
            entry_name = "read_keys";
          };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:read-only-ledger-vector:ledger-keys:count-mismatch";
            compact_name = "ledger_keys";
            value =
              vector_value "count-mismatch"
                [
                  element "count-mismatch:0"
                    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
                  element "count-mismatch:1"
                    "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
                ];
            declaration = midnight_ledger_keys_vector_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              "model:failure:midnight:read-only-ledger-vector:ledger-keys:count-mismatch";
            phase = Phase_input_adapter;
            diagnostic_code =
              "official-proof-runner-replay-vector-count-mismatch";
            source_construct = "ledgerSnapshots:ledger_keys";
            private_data_must_be_redacted = false;
          };
    }
  in
  {
    program_id = "model:program:midnight:read-only-ledger-vector";
    contract_name = "READ-ONLY-LEDGER-VECTOR-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:read-only-vector:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-vector:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:read-only-vector:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-vector:ledger-storage";
                section_kind = Ledger_storage_section;
                declarations = [ midnight_ledger_keys_vector_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:read-only-vector:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:read-only-vector:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_ledger_keys_vector_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario; count_mismatch_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:read-only-ledger-vector:program";
          return_value = Some "vectorElements";
          ledger_writes = [];
        };
  }

let midnight_fixed_byte_constant_program () =
  let result_bytes =
    Expr_variable
      {
        expression_id = "model:expr:midnight:result-bytes";
        compact_name = "result_bytes";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:return-result-bytes";
        value = result_bytes;
        spelling = spelling "GOBACK RETURNING RESULT-BYTES.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:run-byte-constant";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:byte-constant:success";
            return_value = Some "48454C4C4F";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:"model:scenario:midnight:byte-constant:success"
      ~scenario_name:"verified-byte-constant-success" ~entry_point:"run"
      ~abi_fixture_name:"fixed-byte-constant" ~entry_name:"run"
      ~outcome_id:"model:outcome:midnight:byte-constant:scenario"
      ~return_value:"48454C4C4F" ()
  in
  {
    program_id = "model:program:midnight:fixed-byte-constant";
    contract_name = "PURE-BYTE-CONSTANT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:byte-constant:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:byte-constant:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:byte-constant:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:byte-constant:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_result_bytes_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:byte-constant:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:byte-constant:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_result_bytes_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:fixed-byte-constant:program";
          return_value = Some "48454C4C4F";
          ledger_writes = [];
        };
  }

let midnight_string_fixed_byte_concat_program () =
  let part_a =
    Expr_variable
      {
        expression_id = "model:expr:midnight:string-concat:part-a";
        compact_name = "part_a";
      }
  in
  let part_b =
    Expr_variable
      {
        expression_id = "model:expr:midnight:string-concat:part-b";
        compact_name = "part_b";
      }
  in
  let joined =
    Expr_variable
      {
        expression_id = "model:expr:midnight:string-concat:joined";
        compact_name = "joined";
      }
  in
  let concat =
    Stmt_string_delimited_by_size
      {
        statement_id = "model:stmt:midnight:string-concat:join";
        target = joined;
        sources = [ part_a; part_b ];
        spelling =
          spelling
            "STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE INTO \
             JOINED";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:string-concat:return-joined";
        value = joined;
        spelling = spelling "GOBACK RETURNING JOINED.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:string-concat:join-bytes";
      source_name = "JOIN-BYTES";
      compact_name = "join_bytes";
      public_arguments =
        [
          midnight_concat_part_a_declaration;
          midnight_concat_part_b_declaration;
        ];
      statements = [ concat; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:string-concat:success";
            return_value = Some "4142434445";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:string-concat:success";
      scenario_name = "verified-string-fixed-byte-concat-success";
      entry_point = "join_bytes";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "string-fixed-byte-concat";
            entry_name = "join_bytes";
          };
      inputs =
        [
          {
            input_id = "model:input:midnight:string-concat:part-a:success";
            compact_name = "part_a";
            value =
              Scenario_bytes_hex
                {
                  value_id = "model:value:midnight:string-concat:part-a:success";
                  bytes_hex = "4142";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_concat_part_a_declaration;
          };
          {
            input_id = "model:input:midnight:string-concat:part-b:success";
            compact_name = "part_b";
            value =
              Scenario_bytes_hex
                {
                  value_id = "model:value:midnight:string-concat:part-b:success";
                  bytes_hex = "434445";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_concat_part_b_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:string-concat:scenario";
            return_value = Some "4142434445";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:string-fixed-byte-concat";
    contract_name = "STRING-FIXED-BYTE-CONCAT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:string-concat:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:string-concat:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:string-concat:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:string-concat:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_concat_joined_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:string-concat:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:string-concat:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_concat_part_a_declaration;
                    midnight_concat_part_b_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_concat_joined_declaration;
        midnight_concat_part_a_declaration;
        midnight_concat_part_b_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:string-concat:program";
          return_value = Some "4142434445";
          ledger_writes = [];
        };
  }

let midnight_constant_bytes_concat_program () =
  let part_a =
    Expr_variable
      {
        expression_id = "model:expr:midnight:constant-concat:part-a";
        compact_name = "part_a";
      }
  in
  let part_b =
    Expr_variable
      {
        expression_id = "model:expr:midnight:constant-concat:part-b";
        compact_name = "part_b";
      }
  in
  let joined =
    Expr_variable
      {
        expression_id = "model:expr:midnight:constant-concat:joined";
        compact_name = "joined";
      }
  in
  let concat =
    Stmt_string_delimited_by_size
      {
        statement_id = "model:stmt:midnight:constant-concat:join";
        target = joined;
        sources = [ part_a; part_b ];
        spelling =
          spelling
            "STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE INTO \
             JOINED";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:constant-concat:return-joined";
        value = joined;
        spelling = spelling "GOBACK RETURNING JOINED.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:constant-concat:join-values";
      source_name = "JOIN-VALUES";
      compact_name = "join_values";
      public_arguments = [];
      statements = [ concat; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:constant-concat:success";
            return_value = Some "4142434445";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:"model:scenario:midnight:constant-concat:success"
      ~scenario_name:"verified-constant-bytes-concat-success"
      ~entry_point:"join_values" ~abi_fixture_name:"constant-bytes-concat"
      ~entry_name:"join_values"
      ~outcome_id:"model:outcome:midnight:constant-concat:scenario"
      ~return_value:"4142434445" ()
  in
  {
    program_id = "model:program:midnight:constant-bytes-concat";
    contract_name = "PURE-CONSTANT-CONCAT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:constant-concat:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:constant-concat:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:constant-concat:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:constant-concat:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_constant_concat_joined_declaration;
                    midnight_constant_concat_part_a_declaration;
                    midnight_constant_concat_part_b_declaration;
                  ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:constant-concat:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:constant-concat:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_constant_concat_joined_declaration;
        midnight_constant_concat_part_a_declaration;
        midnight_constant_concat_part_b_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:constant-concat:program";
          return_value = Some "4142434445";
          ledger_writes = [];
        };
  }

let midnight_runtime_string_delimiter_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string:source-value";
        compact_name = "source_value";
      }
  in
  let delim =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string:delim";
        compact_name = "delim";
      }
  in
  let joined =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string:joined";
        compact_name = "joined";
      }
  in
  let string_statement =
    Stmt_string_delimited_by_operand
      {
        statement_id = "model:stmt:midnight:runtime-string:string";
        target = joined;
        source = source_value;
        delimiter = delim;
        pointer = None;
        spelling =
          spelling
            "STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:runtime-string:return";
        value = joined;
        spelling = spelling "GOBACK RETURNING JOINED.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:runtime-string:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_runtime_string_delim_declaration ];
      statements = [ string_statement; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:runtime-string:success";
            return_value = Some "4142";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:runtime-string:success";
      scenario_name = "verified-runtime-string-delimiter-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "runtime-string-delimiter"; entry_name = "run" };
      inputs =
        [
          {
            input_id = "model:input:midnight:runtime-string:delim:success";
            compact_name = "delim";
            value =
              Scenario_bytes_hex
                {
                  value_id = "model:value:midnight:runtime-string:delim:success";
                  bytes_hex = "2d";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_runtime_string_delim_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:runtime-string:scenario";
            return_value = Some "4142";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:runtime-string-delimiter";
    contract_name = "RUNTIME-STRING-DIRECT-HANDOFF";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:runtime-string:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-string:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:runtime-string:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-string:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_runtime_string_source_declaration;
                    midnight_runtime_string_joined_declaration;
                  ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:runtime-string:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:runtime-string:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_runtime_string_delim_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_runtime_string_source_declaration;
        midnight_runtime_string_joined_declaration;
        midnight_runtime_string_delim_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:runtime-string:program";
          return_value = Some "4142";
          ledger_writes = [];
        };
  }

let midnight_runtime_unstring_delimiter_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring:source-value";
        compact_name = "source_value";
      }
  in
  let delim =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring:delim";
        compact_name = "delim";
      }
  in
  let left_part =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring:left-part";
        compact_name = "left_part";
      }
  in
  let right_part =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring:right-part";
        compact_name = "right_part";
      }
  in
  let joined =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring:joined";
        compact_name = "joined";
      }
  in
  let unstring_statement =
    Stmt_unstring_delimited_by_operand
      {
        statement_id = "model:stmt:midnight:runtime-unstring:unstring";
        source = source_value;
        delimiter = delim;
        targets = [ left_part; right_part ];
        pointer = None;
        spelling =
          spelling
            "UNSTRING SOURCE-VALUE DELIMITED BY DELIM INTO LEFT-PART \
             RIGHT-PART END-UNSTRING.";
      }
  in
  let concat =
    Stmt_string_delimited_by_size
      {
        statement_id = "model:stmt:midnight:runtime-unstring:join";
        target = joined;
        sources = [ left_part; right_part ];
        spelling =
          spelling
            "STRING LEFT-PART DELIMITED BY SIZE RIGHT-PART DELIMITED BY SIZE \
             INTO JOINED END-STRING.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:runtime-unstring:return";
        value = joined;
        spelling = spelling "GOBACK RETURNING JOINED.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:runtime-unstring:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_runtime_unstring_source_declaration;
          midnight_runtime_unstring_delim_declaration;
        ];
      statements = [ unstring_statement; concat; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:runtime-unstring:success";
            return_value = Some "41424344";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:runtime-unstring:success";
      scenario_name = "verified-runtime-unstring-delimiter-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "runtime-unstring-delimiter"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:runtime-unstring:source-value:success";
            compact_name = "source_value";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:runtime-unstring:source-value:success";
                  bytes_hex = "41427c4344";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_runtime_unstring_source_declaration;
          };
          {
            input_id = "model:input:midnight:runtime-unstring:delim:success";
            compact_name = "delim";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:runtime-unstring:delim:success";
                  bytes_hex = "7c";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_runtime_unstring_delim_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:runtime-unstring:scenario";
            return_value = Some "41424344";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:runtime-unstring-delimiter";
    contract_name = "UNSTRING-DIRECT-HANDOFF";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:runtime-unstring:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-unstring:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:runtime-unstring:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-unstring:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_runtime_unstring_left_declaration;
                    midnight_runtime_unstring_right_declaration;
                    midnight_runtime_unstring_joined_declaration;
                  ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:runtime-unstring:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:runtime-unstring:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_runtime_unstring_source_declaration;
                    midnight_runtime_unstring_delim_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_runtime_unstring_left_declaration;
        midnight_runtime_unstring_right_declaration;
        midnight_runtime_unstring_joined_declaration;
        midnight_runtime_unstring_source_declaration;
        midnight_runtime_unstring_delim_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:runtime-unstring:program";
          return_value = Some "41424344";
          ledger_writes = [];
        };
  }

let midnight_runtime_string_pointer_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string-pointer:source-value";
        compact_name = "source_value";
      }
  in
  let delim =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string-pointer:delim";
        compact_name = "delim";
      }
  in
  let joined =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string-pointer:joined";
        compact_name = "joined";
      }
  in
  let ptr =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string-pointer:ptr";
        compact_name = "ptr";
      }
  in
  let input_ptr =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-string-pointer:input-ptr";
        compact_name = "input_ptr";
      }
  in
  let copy_pointer =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:runtime-string-pointer:copy-ptr";
        target = ptr;
        source = input_ptr;
        spelling = spelling "MOVE INPUT-PTR TO PTR.";
      }
  in
  let string_statement =
    Stmt_string_delimited_by_operand
      {
        statement_id = "model:stmt:midnight:runtime-string-pointer:string";
        target = joined;
        source = source_value;
        delimiter = delim;
        pointer = Some ptr;
        spelling =
          spelling
            "STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED WITH POINTER \
             PTR END-STRING.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:runtime-string-pointer:return";
        value = joined;
        spelling = spelling "GOBACK RETURNING JOINED.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:runtime-string-pointer:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_runtime_string_delim_declaration;
          midnight_runtime_string_input_pointer_declaration;
        ];
      statements = [ copy_pointer; string_statement; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:runtime-string-pointer:success";
            return_value = Some "5758414251";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:runtime-string-pointer:success";
      scenario_name = "verified-runtime-string-pointer-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "runtime-string-pointer"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:runtime-string-pointer:delim:success";
            compact_name = "delim";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:runtime-string-pointer:delim:success";
                  bytes_hex = "2d";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_runtime_string_delim_declaration;
          };
          {
            input_id =
              "model:input:midnight:runtime-string-pointer:input-ptr:success";
            compact_name = "input_ptr";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:runtime-string-pointer:input-ptr:success";
                  value = 3;
                };
            declaration = midnight_runtime_string_input_pointer_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:runtime-string-pointer:scenario";
            return_value = Some "5758414251";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:runtime-string-pointer";
    contract_name = "STRING-POINTER-DIRECT-HANDOFF";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:runtime-string-pointer:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-string-pointer:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:runtime-string-pointer:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-string-pointer:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_runtime_string_source_declaration;
                    midnight_runtime_string_pointer_joined_declaration;
                    midnight_runtime_string_pointer_declaration;
                  ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:runtime-string-pointer:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-string-pointer:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_runtime_string_delim_declaration;
                    midnight_runtime_string_input_pointer_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_runtime_string_source_declaration;
        midnight_runtime_string_pointer_joined_declaration;
        midnight_runtime_string_pointer_declaration;
        midnight_runtime_string_delim_declaration;
        midnight_runtime_string_input_pointer_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:runtime-string-pointer:program";
          return_value = Some "5758414251";
          ledger_writes = [];
        };
  }

let midnight_runtime_unstring_pointer_program () =
  let source_value =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:runtime-unstring-pointer:source-value";
        compact_name = "source_value";
      }
  in
  let delimiter =
    Expr_bytes_hex
      {
        expression_id = "model:expr:midnight:runtime-unstring-pointer:delimiter";
        bytes_hex = "7c";
        semantic_domain = Domain_byte_vector;
      }
  in
  let scan_ptr =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring-pointer:scan-ptr";
        compact_name = "scan_ptr";
      }
  in
  let input_ptr =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:runtime-unstring-pointer:input-ptr";
        compact_name = "input_ptr";
      }
  in
  let left_part =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring-pointer:left-part";
        compact_name = "left_part";
      }
  in
  let right_part =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:runtime-unstring-pointer:right-part";
        compact_name = "right_part";
      }
  in
  let joined =
    Expr_variable
      {
        expression_id = "model:expr:midnight:runtime-unstring-pointer:joined";
        compact_name = "joined";
      }
  in
  let copy_pointer =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:runtime-unstring-pointer:copy-ptr";
        target = scan_ptr;
        source = input_ptr;
        spelling = spelling "MOVE INPUT-PTR TO SCAN-PTR.";
      }
  in
  let unstring_statement =
    Stmt_unstring_delimited_by_operand
      {
        statement_id =
          "model:stmt:midnight:runtime-unstring-pointer:unstring";
        source = source_value;
        delimiter;
        targets = [ left_part; right_part ];
        pointer = Some scan_ptr;
        spelling =
          spelling
            "UNSTRING SOURCE-VALUE DELIMITED BY \"|\" INTO LEFT-PART \
             RIGHT-PART WITH POINTER SCAN-PTR END-UNSTRING.";
      }
  in
  let concat =
    Stmt_string_delimited_by_size
      {
        statement_id = "model:stmt:midnight:runtime-unstring-pointer:join";
        target = joined;
        sources = [ left_part; right_part ];
        spelling =
          spelling
            "STRING LEFT-PART DELIMITED BY SIZE RIGHT-PART DELIMITED BY SIZE \
             INTO JOINED END-STRING.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:runtime-unstring-pointer:return";
        value = joined;
        spelling = spelling "GOBACK RETURNING JOINED.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:runtime-unstring-pointer:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_runtime_unstring_input_pointer_declaration ];
      statements = [ copy_pointer; unstring_statement; concat; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:runtime-unstring-pointer:success";
            return_value = Some "424344";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:runtime-unstring-pointer:success";
      scenario_name = "verified-runtime-unstring-pointer-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "runtime-unstring-pointer"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:runtime-unstring-pointer:input-ptr:success";
            compact_name = "input_ptr";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:runtime-unstring-pointer:input-ptr:success";
                  value = 2;
                };
            declaration = midnight_runtime_unstring_input_pointer_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:runtime-unstring-pointer:scenario";
            return_value = Some "424344";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:runtime-unstring-pointer";
    contract_name = "UNSTRING-POINTER-DIRECT-HANDOFF";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:runtime-unstring-pointer:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-unstring-pointer:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:runtime-unstring-pointer:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-unstring-pointer:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [
                    midnight_runtime_unstring_pointer_source_declaration;
                    midnight_runtime_unstring_pointer_declaration;
                    midnight_runtime_unstring_pointer_left_declaration;
                    midnight_runtime_unstring_pointer_right_declaration;
                    midnight_runtime_unstring_pointer_joined_declaration;
                  ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:runtime-unstring-pointer:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:runtime-unstring-pointer:entry";
                section_kind = Linkage_section;
                declarations =
                  [ midnight_runtime_unstring_input_pointer_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_runtime_unstring_pointer_source_declaration;
        midnight_runtime_unstring_pointer_declaration;
        midnight_runtime_unstring_pointer_left_declaration;
        midnight_runtime_unstring_pointer_right_declaration;
        midnight_runtime_unstring_pointer_joined_declaration;
        midnight_runtime_unstring_input_pointer_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:runtime-unstring-pointer:program";
          return_value = Some "424344";
          ledger_writes = [];
        };
  }

let midnight_fixed_byte_length_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-length:source-value";
        compact_name = "source_value";
      }
  in
  let out_length =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-length:out-length";
        compact_name = "out_length";
      }
  in
  let length_of_source =
    Expr_length_of
      {
        expression_id = "model:expr:midnight:fixed-byte-length:length-of";
        receiver = source_value;
        semantic_domain = Domain_integer;
      }
  in
  let compute_length =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:fixed-byte-length:compute";
        target = out_length;
        source = length_of_source;
        spelling = spelling "COMPUTE OUT-LENGTH = LENGTH OF SOURCE-VALUE.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:fixed-byte-length:return";
        value = out_length;
        spelling = spelling "GOBACK RETURNING OUT-LENGTH.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:fixed-byte-length:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_length_source_declaration ];
      statements = [ compute_length; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:fixed-byte-length:success";
            return_value = Some "32";
            ledger_writes = [];
          };
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:fixed-byte-length:success";
      scenario_name = "verified-fixed-byte-length-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "fixed-byte-length"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:fixed-byte-length:source-value:success";
            compact_name = "source_value";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:fixed-byte-length:source-value:success";
                  bytes_hex = base_secret_hex;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_length_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:fixed-byte-length:scenario";
            return_value = Some "32";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:fixed-byte-length";
    contract_name = "PURE-OCTET-LENGTH-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:fixed-byte-length:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:fixed-byte-length:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:fixed-byte-length:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:fixed-byte-length:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_length_output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:fixed-byte-length:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:fixed-byte-length:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_length_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [ midnight_length_output_declaration; midnight_length_source_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:fixed-byte-length:program";
          return_value = Some "32";
          ledger_writes = [];
        };
  }

let midnight_vector_length_program () =
  let allowed_keys =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-length:allowed-keys";
        compact_name = "allowed_keys";
      }
  in
  let out_length =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-length:out-length";
        compact_name = "out_length";
      }
  in
  let length_of_allowed_keys =
    Expr_length_of
      {
        expression_id = "model:expr:midnight:vector-length:length-of";
        receiver = allowed_keys;
        semantic_domain = Domain_integer;
      }
  in
  let compute_length =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:vector-length:compute";
        target = out_length;
        source = length_of_allowed_keys;
        spelling = spelling "COMPUTE OUT-LENGTH = LENGTH OF ALLOWED-KEYS.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:vector-length:return";
        value = out_length;
        spelling = spelling "GOBACK RETURNING OUT-LENGTH.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:vector-length:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_vector_length_source_declaration ];
      statements = [ compute_length; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-length:success";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  let element element_id bytes_hex =
    Scenario_bytes_hex
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-length:allowed-keys:%s" element_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:vector-length:success";
      scenario_name = "verified-vector-length-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-length"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:vector-length:allowed-keys:success";
            compact_name = "allowed_keys";
            value =
              Scenario_vector_elements
                {
                  value_id =
                    "model:value:midnight:vector-length:allowed-keys:success";
                  elements =
                    [
                      element "0"
                        "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
                      element "1"
                        "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
                      element "2"
                        "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
                    ];
                  element_semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_vector_length_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-length:scenario";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:vector-length";
    contract_name = "PURE-VECTOR-LENGTH-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:vector-length:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:vector-length:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:vector-length:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:vector-length:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_vector_length_output_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:vector-length:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:vector-length:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_vector_length_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_vector_length_output_declaration;
        midnight_vector_length_source_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:vector-length:program";
          return_value = Some "3";
          ledger_writes = [];
        };
  }

let midnight_vector_return_program () =
  let allowed_keys =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-return:allowed-keys";
        compact_name = "allowed_keys";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:vector-return:return";
        value = allowed_keys;
        spelling = spelling "GOBACK RETURNING ALLOWED-KEYS.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:vector-return:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_vector_return_source_declaration ];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-return:success";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let element element_id bytes_hex =
    Scenario_bytes_hex
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-return:allowed-keys:%s" element_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let wrong_domain_element =
    Scenario_integer
      {
        value_id =
          "model:value:midnight:vector-return:allowed-keys:wrong-domain:1";
        value = 7;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-return:allowed-keys:%s" suffix;
        elements;
        element_semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      elements =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:vector-return:%s" suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:vector-return:allowed-keys:%s" suffix;
            compact_name = "allowed_keys";
            value = vector_value suffix elements;
            declaration = midnight_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:vector-return:allowed-keys:%s"
                suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:vector-return:success";
      scenario_name = "verified-vector-return-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:vector-return:allowed-keys:success";
            compact_name = "allowed_keys";
            value =
              vector_value "success"
                [
                  element "0"
                    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
                  element "1"
                    "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
                  element "2"
                    "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
                ];
            declaration = midnight_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-return:scenario";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "vector-return-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:allowed_keys"
      [
        element "count-mismatch:0"
          "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
        element "count-mismatch:1"
          "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
      ]
  in
  let short_element_scenario =
    failure_scenario "short-element" "vector-return-short-element"
      "official-proof-runner-replay-bytes-wrong-exact-width"
      "entryArguments:allowed_keys.element2"
      [
        element "short-element:0"
          "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
        element "short-element:1" "00";
        element "short-element:2"
          "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
      ]
  in
  let wrong_domain_scenario =
    failure_scenario "wrong-domain" "vector-return-wrong-domain"
      "official-proof-runner-replay-missing-bytes-hex"
      "entryArguments:allowed_keys.element2"
      [
        element "wrong-domain:0"
          "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
        wrong_domain_element;
        element "wrong-domain:2"
          "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
      ]
  in
  {
    program_id = "model:program:midnight:vector-return";
    contract_name = "PURE-VECTOR-RETURN-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:vector-return:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:vector-return:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:vector-return:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:vector-return:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_vector_return_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_vector_return_source_declaration ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        short_element_scenario;
        wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:vector-return:program";
          return_value = Some "vectorElements";
          ledger_writes = [];
        };
  }

let midnight_uint_vector_return_program () =
  let numbers =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint-vector-return:numbers";
        compact_name = "numbers";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:uint-vector-return:return";
        value = numbers;
        spelling = spelling "GOBACK RETURNING NUMBERS.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint-vector-return:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_uint_vector_return_source_declaration ];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:uint-vector-return:success";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let element element_id value =
    Scenario_integer
      {
        value_id =
          Printf.sprintf "model:value:midnight:uint-vector-return:numbers:%s"
            element_id;
        value;
      }
  in
  let integer_text_element element_id integer_text =
    Scenario_integer_text
      {
        value_id =
          Printf.sprintf "model:value:midnight:uint-vector-return:numbers:%s"
            element_id;
        integer_text;
      }
  in
  let wrong_domain_element =
    Scenario_bytes_hex
      {
        value_id =
          "model:value:midnight:uint-vector-return:numbers:wrong-domain:1";
        bytes_hex = "00";
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:uint-vector-return:numbers:%s" suffix;
        elements;
        element_semantic_domain = Domain_integer;
        private_payload = false;
      }
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      elements =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:uint-vector-return:%s" suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint-vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:uint-vector-return:numbers:%s" suffix;
            compact_name = "numbers";
            value = vector_value suffix elements;
            declaration = midnight_uint_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:uint-vector-return:numbers:%s" suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:uint-vector-return:success";
      scenario_name = "verified-uint-vector-return-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint-vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint-vector-return:numbers:success";
            compact_name = "numbers";
            value =
              vector_value "success"
                [ element "0" 7; element "1" 8; element "2" 9 ];
            declaration = midnight_uint_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint-vector-return:scenario";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "uint-vector-return-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:numbers"
      [ element "count-mismatch:0" 7; element "count-mismatch:1" 8 ]
  in
  let negative_scenario =
    failure_scenario "negative" "uint-vector-return-negative"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:numbers.element2"
      [ element "negative:0" 7; element "negative:1" (-1); element "negative:2" 9 ]
  in
  let overflow_scenario =
    failure_scenario "overflow" "uint-vector-return-overflow"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:numbers.element2"
      [
        element "overflow:0" 7;
        integer_text_element "overflow:1" "18446744073709551616";
        element "overflow:2" 9;
      ]
  in
  let wrong_domain_scenario =
    failure_scenario "wrong-domain" "uint-vector-return-wrong-domain"
      "official-proof-runner-replay-missing-integer"
      "entryArguments:numbers.element2"
      [ element "wrong-domain:0" 7; wrong_domain_element; element "wrong-domain:2" 9 ]
  in
  {
    program_id = "model:program:midnight:uint-vector-return";
    contract_name = "PURE-UINT-VECTOR-RETURN-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint-vector-return:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint-vector-return:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:uint-vector-return:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:uint-vector-return:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_uint_vector_return_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_uint_vector_return_source_declaration ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        negative_scenario;
        overflow_scenario;
        wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:uint-vector-return:program";
          return_value = Some "vectorElements";
          ledger_writes = [];
        };
  }

let midnight_field_vector_return_program () =
  let field_values =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:field-vector-return:field-values";
        compact_name = "field_values";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:field-vector-return:return";
        value = field_values;
        spelling = spelling "GOBACK RETURNING FIELD-VALUES.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:field-vector-return:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_field_vector_return_source_declaration ];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:field-vector-return:success";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let element element_id integer_text =
    Scenario_field_integer_text
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:field-vector-return:field-values:%s"
            element_id;
        integer_text;
      }
  in
  let wrong_domain_element =
    Scenario_bytes_hex
      {
        value_id =
          "model:value:midnight:field-vector-return:field-values:wrong-domain:1";
        bytes_hex = "00";
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:field-vector-return:field-values:%s"
            suffix;
        elements;
        element_semantic_domain = Domain_field;
        private_payload = false;
      }
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      elements =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:field-vector-return:%s" suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:field-vector-return:field-values:%s"
                suffix;
            compact_name = "field_values";
            value = vector_value suffix elements;
            declaration = midnight_field_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:field-vector-return:field-values:%s"
                suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:field-vector-return:success";
      scenario_name = "verified-field-vector-return-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:field-vector-return:field-values:success";
            compact_name = "field_values";
            value =
              vector_value "success"
                [ element "0" "7"; element "1" "8"; element "2" "9" ];
            declaration = midnight_field_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:field-vector-return:scenario";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "field-vector-return-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:field_values"
      [ element "count-mismatch:0" "7"; element "count-mismatch:1" "8" ]
  in
  let over_modulus_scenario =
    failure_scenario "over-modulus" "field-vector-return-over-modulus"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:field_values.element2"
      [
        element "over-modulus:0" "7";
        element "over-modulus:1" (Cabol_midnight.Field_policy.modulus ^ "0");
        element "over-modulus:2" "9";
      ]
  in
  let wrong_domain_scenario =
    failure_scenario "wrong-domain" "field-vector-return-wrong-domain"
      "official-proof-runner-replay-missing-integer"
      "entryArguments:field_values.element2"
      [
        element "wrong-domain:0" "7";
        wrong_domain_element;
        element "wrong-domain:2" "9";
      ]
  in
  {
    program_id = "model:program:midnight:field-vector-return";
    contract_name = "PURE-FIELD-VECTOR-RETURN-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:field-vector-return:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-return:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:field-vector-return:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-return:entry";
                section_kind = Linkage_section;
                declarations =
                  [ midnight_field_vector_return_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_field_vector_return_source_declaration ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        over_modulus_scenario;
        wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:field-vector-return:program";
          return_value = Some "vectorElements";
          ledger_writes = [];
        };
  }

let midnight_boolean_vector_return_program () =
  let flags =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-vector-return:flags";
        compact_name = "flags";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:boolean-vector-return:return";
        value = flags;
        spelling = spelling "GOBACK RETURNING FLAGS.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:boolean-vector-return:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_boolean_vector_return_source_declaration ];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-vector-return:success";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let element element_id value =
    Scenario_boolean
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:boolean-vector-return:flags:%s" element_id;
        value;
      }
  in
  let wrong_domain_element =
    Scenario_bytes_hex
      {
        value_id =
          "model:value:midnight:boolean-vector-return:flags:wrong-domain:1";
        bytes_hex = "00";
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:boolean-vector-return:flags:%s" suffix;
        elements;
        element_semantic_domain = Domain_boolean;
        private_payload = false;
      }
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      elements =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:boolean-vector-return:%s"
          suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:boolean-vector-return:flags:%s" suffix;
            compact_name = "flags";
            value = vector_value suffix elements;
            declaration = midnight_boolean_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:boolean-vector-return:flags:%s"
                suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-vector-return:success";
      scenario_name = "verified-boolean-vector-return-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-vector-return"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:boolean-vector-return:flags:success";
            compact_name = "flags";
            value =
              vector_value "success"
                [ element "0" true; element "1" false; element "2" true ];
            declaration = midnight_boolean_vector_return_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-vector-return:scenario";
            return_value = Some "vectorElements";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "boolean-vector-return-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:flags"
      [ element "count-mismatch:0" true; element "count-mismatch:1" false ]
  in
  let wrong_domain_scenario =
    failure_scenario "wrong-domain" "boolean-vector-return-wrong-domain"
      "official-proof-runner-replay-missing-boolean"
      "entryArguments:flags.element2"
      [
        element "wrong-domain:0" true;
        wrong_domain_element;
        element "wrong-domain:2" true;
      ]
  in
  {
    program_id = "model:program:midnight:boolean-vector-return";
    contract_name = "PURE-BOOLEAN-VECTOR-RETURN-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:boolean-vector-return:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-return:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:boolean-vector-return:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-return:entry";
                section_kind = Linkage_section;
                declarations =
                  [ midnight_boolean_vector_return_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_boolean_vector_return_source_declaration ];
    entry_points = [ entry ];
    scenarios =
      [ success_scenario; count_mismatch_scenario; wrong_domain_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:boolean-vector-return:program";
          return_value = Some "vectorElements";
          ledger_writes = [];
        };
  }

let midnight_vector_includes_program () =
  let allowed_keys =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-includes:allowed-keys";
        compact_name = "allowed_keys";
      }
  in
  let account_key =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-includes:account-key";
        compact_name = "account_key";
      }
  in
  let contains_key =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:vector-includes:contains-key";
        spelling = spelling "ALLOWED-KEYS CONTAINS ACCOUNT-KEY";
        intrinsic_name = "CONTAINS";
        arguments = [ allowed_keys; account_key ];
        semantic_domain = Domain_boolean;
      }
  in
  let return_true =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:vector-includes:return-true";
        value =
          Expr_boolean
            {
              expression_id = "model:expr:midnight:vector-includes:true-value";
              value = true;
            };
        spelling = spelling "GOBACK RETURNING TRUE.";
      }
  in
  let return_false =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:vector-includes:return-false";
        value =
          Expr_boolean
            {
              expression_id = "model:expr:midnight:vector-includes:false-value";
              value = false;
            };
        spelling = spelling "GOBACK RETURNING FALSE.";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:vector-includes:branch";
        condition = contains_key;
        then_statements = [ return_true ];
        else_statements = [ return_false ];
        spelling =
          spelling
            "IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY GOBACK RETURNING TRUE ELSE \
             GOBACK RETURNING FALSE END-IF";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:vector-includes:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_vector_includes_source_declaration;
          midnight_vector_includes_needle_declaration;
        ];
      statements = [ branch ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-includes:success";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let element element_id bytes_hex =
    Scenario_bytes_hex
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-includes:allowed-keys:%s" element_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let wrong_domain_element =
    Scenario_integer
      {
        value_id =
          "model:value:midnight:vector-includes:allowed-keys:wrong-domain:1";
        value = 7;
      }
  in
  let wrong_domain_needle =
    Scenario_integer
      {
        value_id =
          "model:value:midnight:vector-includes:account-key:wrong-domain";
        value = 7;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-includes:allowed-keys:%s" suffix;
        elements;
        element_semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let needle_value suffix bytes_hex =
    Scenario_bytes_hex
      {
        value_id =
          Printf.sprintf "model:value:midnight:vector-includes:account-key:%s"
            suffix;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let scenario_inputs suffix allowed_keys_value account_key_value =
    [
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:vector-includes:allowed-keys:%s" suffix;
        compact_name = "allowed_keys";
        value = allowed_keys_value;
        declaration = midnight_vector_includes_source_declaration;
      };
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:vector-includes:account-key:%s" suffix;
        compact_name = "account_key";
        value = account_key_value;
        declaration = midnight_vector_includes_needle_declaration;
      };
    ]
  in
  let success_vector suffix =
    vector_value suffix
      [
        element (suffix ^ ":0")
          "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
        element (suffix ^ ":1")
          "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
        element (suffix ^ ":2")
          "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
      ]
  in
  let success_needle suffix =
    needle_value suffix
      "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f"
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      allowed_keys_value account_key_value =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:vector-includes:%s" suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-includes"; entry_name = "run" };
      inputs = scenario_inputs suffix allowed_keys_value account_key_value;
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf "model:failure:midnight:vector-includes:%s"
                suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:vector-includes:success";
      scenario_name = "verified-vector-includes-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-includes"; entry_name = "run" };
      inputs =
        scenario_inputs "success" (success_vector "success")
          (success_needle "success");
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-includes:scenario";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "vector-includes-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:allowed_keys"
      (vector_value "count-mismatch"
         [
           element "count-mismatch:0"
             "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
           element "count-mismatch:1"
             "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
         ])
      (success_needle "count-mismatch")
  in
  let short_element_scenario =
    failure_scenario "short-element" "vector-includes-short-element"
      "official-proof-runner-replay-bytes-wrong-exact-width"
      "entryArguments:allowed_keys.element2"
      (vector_value "short-element"
         [
           element "short-element:0"
             "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
           element "short-element:1" "00";
           element "short-element:2"
             "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
         ])
      (success_needle "short-element")
  in
  let element_wrong_domain_scenario =
    failure_scenario "element-wrong-domain"
      "vector-includes-element-wrong-domain"
      "official-proof-runner-replay-missing-bytes-hex"
      "entryArguments:allowed_keys.element2"
      (vector_value "element-wrong-domain"
         [
           element "element-wrong-domain:0"
             "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
           wrong_domain_element;
           element "element-wrong-domain:2"
             "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
         ])
      (success_needle "element-wrong-domain")
  in
  let needle_short_scenario =
    failure_scenario "needle-short" "vector-includes-needle-short"
      "official-proof-runner-replay-bytes-wrong-exact-width"
      "entryArguments:account_key" (success_vector "needle-short")
      (needle_value "needle-short" "00")
  in
  let needle_wrong_domain_scenario =
    failure_scenario "needle-wrong-domain"
      "vector-includes-needle-wrong-domain"
      "official-proof-runner-replay-missing-bytes-hex"
      "entryArguments:account_key" (success_vector "needle-wrong-domain")
      wrong_domain_needle
  in
  {
    program_id = "model:program:midnight:vector-includes";
    contract_name = "PURE-VECTOR-INCLUDES-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:vector-includes:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:vector-includes:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:vector-includes:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:vector-includes:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_vector_includes_source_declaration;
                    midnight_vector_includes_needle_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_vector_includes_source_declaration;
        midnight_vector_includes_needle_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        short_element_scenario;
        element_wrong_domain_scenario;
        needle_short_scenario;
        needle_wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:vector-includes:program";
          return_value = Some "true";
          ledger_writes = [];
        };
  }

let midnight_boolean_vector_includes_program () =
  let flags =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-vector-includes:flags";
        compact_name = "flags";
      }
  in
  let needle =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-vector-includes:needle";
        compact_name = "needle";
      }
  in
  let contains_needle =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:boolean-vector-includes:contains-needle";
        spelling = spelling "FLAGS CONTAINS NEEDLE";
        intrinsic_name = "CONTAINS";
        arguments = [ flags; needle ];
        semantic_domain = Domain_boolean;
      }
  in
  let return_true =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:boolean-vector-includes:return-true";
        value =
          Expr_boolean
            {
              expression_id =
                "model:expr:midnight:boolean-vector-includes:true-value";
              value = true;
            };
        spelling = spelling "GOBACK RETURNING TRUE.";
      }
  in
  let return_false =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:boolean-vector-includes:return-false";
        value =
          Expr_boolean
            {
              expression_id =
                "model:expr:midnight:boolean-vector-includes:false-value";
              value = false;
            };
        spelling = spelling "GOBACK RETURNING FALSE.";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:boolean-vector-includes:branch";
        condition = contains_needle;
        then_statements = [ return_true ];
        else_statements = [ return_false ];
        spelling =
          spelling
            "IF FLAGS CONTAINS NEEDLE GOBACK RETURNING TRUE ELSE GOBACK \
             RETURNING FALSE END-IF";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:boolean-vector-includes:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_boolean_vector_includes_source_declaration;
          midnight_boolean_vector_includes_needle_declaration;
        ];
      statements = [ branch ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-vector-includes:success";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let element element_id value =
    Scenario_boolean
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:boolean-vector-includes:flags:%s"
            element_id;
        value;
      }
  in
  let wrong_domain_element =
    Scenario_bytes_hex
      {
        value_id =
          "model:value:midnight:boolean-vector-includes:flags:wrong-domain:1";
        bytes_hex = "00";
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let wrong_domain_needle =
    Scenario_integer
      {
        value_id =
          "model:value:midnight:boolean-vector-includes:needle:wrong-domain";
        value = 7;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:boolean-vector-includes:flags:%s" suffix;
        elements;
        element_semantic_domain = Domain_boolean;
        private_payload = false;
      }
  in
  let needle_value suffix value =
    Scenario_boolean
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:boolean-vector-includes:needle:%s" suffix;
        value;
      }
  in
  let scenario_inputs suffix flags_value needle_value =
    [
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:boolean-vector-includes:flags:%s" suffix;
        compact_name = "flags";
        value = flags_value;
        declaration = midnight_boolean_vector_includes_source_declaration;
      };
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:boolean-vector-includes:needle:%s" suffix;
        compact_name = "needle";
        value = needle_value;
        declaration = midnight_boolean_vector_includes_needle_declaration;
      };
    ]
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      flags_value needle_value =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:boolean-vector-includes:%s"
          suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-vector-includes"; entry_name = "run" };
      inputs = scenario_inputs suffix flags_value needle_value;
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:boolean-vector-includes:%s" suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-vector-includes:success";
      scenario_name = "verified-boolean-vector-includes-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-vector-includes"; entry_name = "run" };
      inputs =
        scenario_inputs "success"
          (vector_value "success"
             [ element "0" true; element "1" false; element "2" true ])
          (needle_value "success" true);
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-vector-includes:scenario";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch"
      "boolean-vector-includes-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:flags"
      (vector_value "count-mismatch"
         [ element "count-mismatch:0" true; element "count-mismatch:1" false ])
      (needle_value "count-mismatch" true)
  in
  let element_wrong_domain_scenario =
    failure_scenario "element-wrong-domain"
      "boolean-vector-includes-element-wrong-domain"
      "official-proof-runner-replay-missing-boolean"
      "entryArguments:flags.element2"
      (vector_value "element-wrong-domain"
         [
           element "element-wrong-domain:0" true;
           wrong_domain_element;
           element "element-wrong-domain:2" true;
         ])
      (needle_value "element-wrong-domain" true)
  in
  let needle_wrong_domain_scenario =
    failure_scenario "needle-wrong-domain"
      "boolean-vector-includes-needle-wrong-domain"
      "official-proof-runner-replay-missing-boolean"
      "entryArguments:needle"
      (vector_value "needle-wrong-domain"
         [
           element "needle-wrong-domain:0" true;
           element "needle-wrong-domain:1" false;
           element "needle-wrong-domain:2" true;
         ])
      wrong_domain_needle
  in
  {
    program_id = "model:program:midnight:boolean-vector-includes";
    contract_name = "PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:boolean-vector-includes:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-includes:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:boolean-vector-includes:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-includes:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_boolean_vector_includes_source_declaration;
                    midnight_boolean_vector_includes_needle_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_boolean_vector_includes_source_declaration;
        midnight_boolean_vector_includes_needle_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        element_wrong_domain_scenario;
        needle_wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:boolean-vector-includes:program";
          return_value = Some "true";
          ledger_writes = [];
        };
  }

let midnight_uint_vector_includes_program () =
  let numbers =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint-vector-includes:numbers";
        compact_name = "numbers";
      }
  in
  let needle =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint-vector-includes:needle";
        compact_name = "needle";
      }
  in
  let contains_needle =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:uint-vector-includes:contains-needle";
        spelling = spelling "NUMBERS CONTAINS NEEDLE";
        intrinsic_name = "CONTAINS";
        arguments = [ numbers; needle ];
        semantic_domain = Domain_boolean;
      }
  in
  let return_true =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:uint-vector-includes:return-true";
        value =
          Expr_boolean
            {
              expression_id =
                "model:expr:midnight:uint-vector-includes:true-value";
              value = true;
            };
        spelling = spelling "GOBACK RETURNING TRUE.";
      }
  in
  let return_false =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:uint-vector-includes:return-false";
        value =
          Expr_boolean
            {
              expression_id =
                "model:expr:midnight:uint-vector-includes:false-value";
              value = false;
            };
        spelling = spelling "GOBACK RETURNING FALSE.";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:uint-vector-includes:branch";
        condition = contains_needle;
        then_statements = [ return_true ];
        else_statements = [ return_false ];
        spelling =
          spelling
            "IF NUMBERS CONTAINS NEEDLE GOBACK RETURNING TRUE ELSE GOBACK \
             RETURNING FALSE END-IF";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint-vector-includes:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_uint_vector_includes_source_declaration;
          midnight_uint_vector_includes_needle_declaration;
        ];
      statements = [ branch ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint-vector-includes:success";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let element element_id value =
    Scenario_integer
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:uint-vector-includes:numbers:%s"
            element_id;
        value;
      }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:uint-vector-includes:success";
      scenario_name = "verified-uint-vector-includes-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint-vector-includes"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint-vector-includes:numbers:success";
            compact_name = "numbers";
            value =
              Scenario_vector_elements
                {
                  value_id =
                    "model:value:midnight:uint-vector-includes:numbers:success";
                  elements = [ element "0" 7; element "1" 8; element "2" 9 ];
                  element_semantic_domain = Domain_integer;
                  private_payload = false;
                };
            declaration = midnight_uint_vector_includes_source_declaration;
          };
          {
            input_id =
              "model:input:midnight:uint-vector-includes:needle:success";
            compact_name = "needle";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:uint-vector-includes:needle:success";
                  value = 8;
                };
            declaration = midnight_uint_vector_includes_needle_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint-vector-includes:scenario";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:uint-vector-includes";
    contract_name = "PURE-UINT-VECTOR-INCLUDES-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint-vector-includes:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint-vector-includes:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:uint-vector-includes:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint-vector-includes:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_uint_vector_includes_source_declaration;
                    midnight_uint_vector_includes_needle_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_uint_vector_includes_source_declaration;
        midnight_uint_vector_includes_needle_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:uint-vector-includes:program";
          return_value = Some "true";
          ledger_writes = [];
        };
  }

let midnight_field_vector_includes_program () =
  let field_values =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:field-vector-includes:field-values";
        compact_name = "field_values";
      }
  in
  let needle =
    Expr_variable
      {
        expression_id = "model:expr:midnight:field-vector-includes:needle";
        compact_name = "needle";
      }
  in
  let contains_needle =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:field-vector-includes:contains-needle";
        spelling = spelling "FIELD-VALUES CONTAINS NEEDLE";
        intrinsic_name = "CONTAINS";
        arguments = [ field_values; needle ];
        semantic_domain = Domain_boolean;
      }
  in
  let return_true =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:field-vector-includes:return-true";
        value =
          Expr_boolean
            {
              expression_id =
                "model:expr:midnight:field-vector-includes:true-value";
              value = true;
            };
        spelling = spelling "GOBACK RETURNING TRUE.";
      }
  in
  let return_false =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:field-vector-includes:return-false";
        value =
          Expr_boolean
            {
              expression_id =
                "model:expr:midnight:field-vector-includes:false-value";
              value = false;
            };
        spelling = spelling "GOBACK RETURNING FALSE.";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:field-vector-includes:branch";
        condition = contains_needle;
        then_statements = [ return_true ];
        else_statements = [ return_false ];
        spelling =
          spelling
            "IF FIELD-VALUES CONTAINS NEEDLE GOBACK RETURNING TRUE ELSE \
             GOBACK RETURNING FALSE END-IF";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:field-vector-includes:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_field_vector_includes_source_declaration;
          midnight_field_vector_includes_needle_declaration;
        ];
      statements = [ branch ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:field-vector-includes:success";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let element element_id integer_text =
    Scenario_field_integer_text
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:field-vector-includes:field-values:%s"
            element_id;
        integer_text;
      }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:field-vector-includes:success";
      scenario_name = "verified-field-vector-includes-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-vector-includes"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:field-vector-includes:field-values:success";
            compact_name = "field_values";
            value =
              Scenario_vector_elements
                {
                  value_id =
                    "model:value:midnight:field-vector-includes:field-values:success";
                  elements =
                    [ element "0" "7"; element "1" "8"; element "2" "9" ];
                  element_semantic_domain = Domain_field;
                  private_payload = false;
                };
            declaration = midnight_field_vector_includes_source_declaration;
          };
          {
            input_id =
              "model:input:midnight:field-vector-includes:needle:success";
            compact_name = "needle";
            value =
              Scenario_field_integer_text
                {
                  value_id =
                    "model:value:midnight:field-vector-includes:needle:success";
                  integer_text = "8";
                };
            declaration = midnight_field_vector_includes_needle_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:field-vector-includes:scenario";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:field-vector-includes";
    contract_name = "PURE-FIELD-VECTOR-INCLUDES-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:field-vector-includes:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-includes:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:field-vector-includes:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-includes:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_field_vector_includes_source_declaration;
                    midnight_field_vector_includes_needle_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_field_vector_includes_source_declaration;
        midnight_field_vector_includes_needle_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:field-vector-includes:program";
          return_value = Some "true";
          ledger_writes = [];
        };
  }

let midnight_vector_index_program () =
  let allowed_keys =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-index:allowed-keys";
        compact_name = "allowed_keys";
      }
  in
  let input_idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-index:input-idx";
        compact_name = "input_idx";
      }
  in
  let selected_key =
    Expr_variable
      {
        expression_id = "model:expr:midnight:vector-index:selected-key";
        compact_name = "selected_key";
      }
  in
  let indexed_read =
    Expr_index_access
      {
        expression_id = "model:expr:midnight:vector-index:index-access";
        receiver = allowed_keys;
        index = input_idx;
        semantic_domain = Domain_byte_vector;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:vector-index:move-selected";
        target = selected_key;
        source = indexed_read;
        spelling = spelling "MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:vector-index:return";
        value = selected_key;
        spelling = spelling "GOBACK RETURNING SELECTED-KEY.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:vector-index:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_vector_index_source_declaration;
          midnight_vector_index_position_declaration;
        ];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-index:success";
            return_value =
              Some
                "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
            ledger_writes = [];
          };
    }
  in
  let element element_id bytes_hex =
    Scenario_bytes_hex
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-index:allowed-keys:%s" element_id;
        bytes_hex;
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let wrong_domain_element =
    Scenario_integer
      {
        value_id =
          "model:value:midnight:vector-index:allowed-keys:wrong-domain:1";
        value = 7;
      }
  in
  let wrong_domain_index =
    Scenario_boolean
      {
        value_id = "model:value:midnight:vector-index:input-idx:wrong-domain";
        value = true;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:vector-index:allowed-keys:%s" suffix;
        elements;
        element_semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let index_value suffix value =
    Scenario_integer
      {
        value_id =
          Printf.sprintf "model:value:midnight:vector-index:input-idx:%s"
            suffix;
        value;
      }
  in
  let scenario_inputs suffix allowed_keys_value input_idx_value =
    [
      {
        input_id =
          Printf.sprintf "model:input:midnight:vector-index:allowed-keys:%s"
            suffix;
        compact_name = "allowed_keys";
        value = allowed_keys_value;
        declaration = midnight_vector_index_source_declaration;
      };
      {
        input_id =
          Printf.sprintf "model:input:midnight:vector-index:input-idx:%s"
            suffix;
        compact_name = "input_idx";
        value = input_idx_value;
        declaration = midnight_vector_index_position_declaration;
      };
    ]
  in
  let success_vector suffix =
    vector_value suffix
      [
        element (suffix ^ ":0")
          "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
        element (suffix ^ ":1")
          "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
        element (suffix ^ ":2")
          "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
      ]
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      allowed_keys_value input_idx_value =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:vector-index:%s" suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-index"; entry_name = "run" };
      inputs = scenario_inputs suffix allowed_keys_value input_idx_value;
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf "model:failure:midnight:vector-index:%s" suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:vector-index:success";
      scenario_name = "verified-vector-index-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "vector-index"; entry_name = "run" };
      inputs =
        scenario_inputs "success" (success_vector "success")
          (index_value "success" 2);
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:vector-index:scenario";
            return_value =
              Some
                "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "vector-index-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:allowed_keys"
      (vector_value "count-mismatch"
         [
           element "count-mismatch:0"
             "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
           element "count-mismatch:1"
             "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
         ])
      (index_value "count-mismatch" 2)
  in
  let short_element_scenario =
    failure_scenario "short-element" "vector-index-short-element"
      "official-proof-runner-replay-bytes-wrong-exact-width"
      "entryArguments:allowed_keys.element2"
      (vector_value "short-element"
         [
           element "short-element:0"
             "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
           element "short-element:1" "00";
           element "short-element:2"
             "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
         ])
      (index_value "short-element" 2)
  in
  let wrong_domain_scenario =
    failure_scenario "wrong-domain" "vector-index-element-wrong-domain"
      "official-proof-runner-replay-missing-bytes-hex"
      "entryArguments:allowed_keys.element2"
      (vector_value "wrong-domain"
         [
           element "wrong-domain:0"
             "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
           wrong_domain_element;
           element "wrong-domain:2"
             "404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f";
         ])
      (index_value "wrong-domain" 2)
  in
  let index_negative_scenario =
    failure_scenario "index-negative" "vector-index-index-negative"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:input_idx" (success_vector "index-negative")
      (index_value "index-negative" (-1))
  in
  let index_wrong_domain_scenario =
    failure_scenario "index-wrong-domain" "vector-index-index-wrong-domain"
      "official-proof-runner-replay-missing-integer"
      "entryArguments:input_idx" (success_vector "index-wrong-domain")
      wrong_domain_index
  in
  {
    program_id = "model:program:midnight:vector-index";
    contract_name = "PURE-VECTOR-INDEX-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:vector-index:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:vector-index:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:vector-index:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:vector-index:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_vector_index_selected_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:vector-index:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:vector-index:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_vector_index_source_declaration;
                    midnight_vector_index_position_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_vector_index_selected_declaration;
        midnight_vector_index_source_declaration;
        midnight_vector_index_position_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        short_element_scenario;
        wrong_domain_scenario;
        index_negative_scenario;
        index_wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:vector-index:program";
          return_value =
            Some
              "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f";
          ledger_writes = [];
        };
  }

let midnight_uint_vector_index_program () =
  let numbers =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint-vector-index:numbers";
        compact_name = "numbers";
      }
  in
  let input_idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint-vector-index:input-idx";
        compact_name = "input_idx";
      }
  in
  let selected_number =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:uint-vector-index:selected-number";
        compact_name = "selected_number";
      }
  in
  let indexed_read =
    Expr_index_access
      {
        expression_id = "model:expr:midnight:uint-vector-index:index-access";
        receiver = numbers;
        index = input_idx;
        semantic_domain = Domain_integer;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:uint-vector-index:move-selected";
        target = selected_number;
        source = indexed_read;
        spelling = spelling "MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:uint-vector-index:return";
        value = selected_number;
        spelling = spelling "GOBACK RETURNING SELECTED-NUMBER.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint-vector-index:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_uint_vector_index_source_declaration;
          midnight_uint_vector_index_position_declaration;
        ];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:uint-vector-index:success";
            return_value = Some "8";
            ledger_writes = [];
          };
    }
  in
  let element element_id value =
    Scenario_integer
      {
        value_id =
          Printf.sprintf "model:value:midnight:uint-vector-index:numbers:%s"
            element_id;
        value;
      }
  in
  let integer_text_element element_id integer_text =
    Scenario_integer_text
      {
        value_id =
          Printf.sprintf "model:value:midnight:uint-vector-index:numbers:%s"
            element_id;
        integer_text;
      }
  in
  let wrong_domain_element =
    Scenario_bytes_hex
      {
        value_id =
          "model:value:midnight:uint-vector-index:numbers:wrong-domain:1";
        bytes_hex = "00";
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let wrong_domain_index =
    Scenario_boolean
      {
        value_id =
          "model:value:midnight:uint-vector-index:input-idx:wrong-domain";
        value = true;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:uint-vector-index:numbers:%s" suffix;
        elements;
        element_semantic_domain = Domain_integer;
        private_payload = false;
      }
  in
  let index_value suffix value =
    Scenario_integer
      {
        value_id =
          Printf.sprintf "model:value:midnight:uint-vector-index:input-idx:%s"
            suffix;
        value;
      }
  in
  let scenario_inputs suffix numbers_value input_idx_value =
    [
      {
        input_id =
          Printf.sprintf "model:input:midnight:uint-vector-index:numbers:%s"
            suffix;
        compact_name = "numbers";
        value = numbers_value;
        declaration = midnight_uint_vector_index_source_declaration;
      };
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:uint-vector-index:input-idx:%s" suffix;
        compact_name = "input_idx";
        value = input_idx_value;
        declaration = midnight_uint_vector_index_position_declaration;
      };
    ]
  in
  let success_vector suffix =
    vector_value suffix
      [
        element (suffix ^ ":0") 7;
        element (suffix ^ ":1") 8;
        element (suffix ^ ":2") 9;
      ]
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      numbers_value input_idx_value =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:uint-vector-index:%s" suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint-vector-index"; entry_name = "run" };
      inputs = scenario_inputs suffix numbers_value input_idx_value;
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:uint-vector-index:%s" suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:uint-vector-index:success";
      scenario_name = "verified-uint-vector-index-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint-vector-index"; entry_name = "run" };
      inputs =
        scenario_inputs "success" (success_vector "success")
          (index_value "success" 2);
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:uint-vector-index:scenario";
            return_value = Some "8";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "uint-vector-index-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:numbers"
      (vector_value "count-mismatch"
         [
           element "count-mismatch:0" 7;
           element "count-mismatch:1" 8;
         ])
      (index_value "count-mismatch" 2)
  in
  let negative_scenario =
    failure_scenario "negative" "uint-vector-index-negative"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:numbers.element2"
      (vector_value "negative"
         [
           element "negative:0" 7;
           element "negative:1" (-1);
           element "negative:2" 9;
         ])
      (index_value "negative" 2)
  in
  let overflow_scenario =
    failure_scenario "overflow" "uint-vector-index-overflow"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:numbers.element2"
      (vector_value "overflow"
         [
           element "overflow:0" 7;
           integer_text_element "overflow:1" "18446744073709551616";
           element "overflow:2" 9;
         ])
      (index_value "overflow" 2)
  in
  let wrong_domain_scenario =
    failure_scenario "wrong-domain" "uint-vector-index-wrong-domain"
      "official-proof-runner-replay-missing-integer"
      "entryArguments:numbers.element2"
      (vector_value "wrong-domain"
         [
           element "wrong-domain:0" 7;
           wrong_domain_element;
           element "wrong-domain:2" 9;
         ])
      (index_value "wrong-domain" 2)
  in
  let index_negative_scenario =
    failure_scenario "index-negative" "uint-vector-index-index-negative"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:input_idx" (success_vector "index-negative")
      (index_value "index-negative" (-1))
  in
  let index_wrong_domain_scenario =
    failure_scenario "index-wrong-domain"
      "uint-vector-index-index-wrong-domain"
      "official-proof-runner-replay-missing-integer"
      "entryArguments:input_idx" (success_vector "index-wrong-domain")
      wrong_domain_index
  in
  {
    program_id = "model:program:midnight:uint-vector-index";
    contract_name = "PURE-UINT-VECTOR-INDEX-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint-vector-index:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint-vector-index:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:uint-vector-index:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint-vector-index:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_uint_vector_index_selected_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint-vector-index:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:uint-vector-index:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_uint_vector_index_source_declaration;
                    midnight_uint_vector_index_position_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_uint_vector_index_selected_declaration;
        midnight_uint_vector_index_source_declaration;
        midnight_uint_vector_index_position_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        negative_scenario;
        overflow_scenario;
        wrong_domain_scenario;
        index_negative_scenario;
        index_wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:uint-vector-index:program";
          return_value = Some "8";
          ledger_writes = [];
        };
  }

let midnight_field_vector_index_program () =
  let field_values =
    Expr_variable
      {
        expression_id = "model:expr:midnight:field-vector-index:field-values";
        compact_name = "field_values";
      }
  in
  let input_idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:field-vector-index:input-idx";
        compact_name = "input_idx";
      }
  in
  let selected_field =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:field-vector-index:selected-field";
        compact_name = "selected_field";
      }
  in
  let indexed_read =
    Expr_index_access
      {
        expression_id = "model:expr:midnight:field-vector-index:index-access";
        receiver = field_values;
        index = input_idx;
        semantic_domain = Domain_field;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:field-vector-index:move-selected";
        target = selected_field;
        source = indexed_read;
        spelling = spelling "MOVE FIELD-VALUES(INPUT-IDX) TO SELECTED-FIELD.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:field-vector-index:return";
        value = selected_field;
        spelling = spelling "GOBACK RETURNING SELECTED-FIELD.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:field-vector-index:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_field_vector_index_source_declaration;
          midnight_field_vector_index_position_declaration;
        ];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:field-vector-index:success";
            return_value = Some "8";
            ledger_writes = [];
          };
    }
  in
  let element element_id integer_text =
    Scenario_field_integer_text
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:field-vector-index:field-values:%s"
            element_id;
        integer_text;
      }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:field-vector-index:success";
      scenario_name = "verified-field-vector-index-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-vector-index"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:field-vector-index:field-values:success";
            compact_name = "field_values";
            value =
              Scenario_vector_elements
                {
                  value_id =
                    "model:value:midnight:field-vector-index:field-values:success";
                  elements =
                    [ element "0" "7"; element "1" "8"; element "2" "9" ];
                  element_semantic_domain = Domain_field;
                  private_payload = false;
                };
            declaration = midnight_field_vector_index_source_declaration;
          };
          {
            input_id =
              "model:input:midnight:field-vector-index:input-idx:success";
            compact_name = "input_idx";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:field-vector-index:input-idx:success";
                  value = 2;
                };
            declaration = midnight_field_vector_index_position_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:field-vector-index:scenario";
            return_value = Some "8";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:field-vector-index";
    contract_name = "PURE-FIELD-VECTOR-INDEX-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:field-vector-index:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-index:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:field-vector-index:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-index:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_field_vector_index_selected_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:field-vector-index:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-vector-index:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_field_vector_index_source_declaration;
                    midnight_field_vector_index_position_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_field_vector_index_selected_declaration;
        midnight_field_vector_index_source_declaration;
        midnight_field_vector_index_position_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:field-vector-index:program";
          return_value = Some "8";
          ledger_writes = [];
        };
  }

let midnight_boolean_vector_index_program () =
  let flags =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-vector-index:flags";
        compact_name = "flags";
      }
  in
  let input_idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-vector-index:input-idx";
        compact_name = "input_idx";
      }
  in
  let selected_flag =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:boolean-vector-index:selected-flag";
        compact_name = "selected_flag";
      }
  in
  let indexed_read =
    Expr_index_access
      {
        expression_id = "model:expr:midnight:boolean-vector-index:index-access";
        receiver = flags;
        index = input_idx;
        semantic_domain = Domain_boolean;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:boolean-vector-index:move-selected";
        target = selected_flag;
        source = indexed_read;
        spelling = spelling "MOVE FLAGS(INPUT-IDX) TO SELECTED-FLAG.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:boolean-vector-index:return";
        value = selected_flag;
        spelling = spelling "GOBACK RETURNING SELECTED-FLAG.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:boolean-vector-index:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_boolean_vector_index_source_declaration;
          midnight_boolean_vector_index_position_declaration;
        ];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-vector-index:success";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let element element_id value =
    Scenario_boolean
      {
        value_id =
          Printf.sprintf "model:value:midnight:boolean-vector-index:flags:%s"
            element_id;
        value;
      }
  in
  let wrong_domain_element =
    Scenario_bytes_hex
      {
        value_id =
          "model:value:midnight:boolean-vector-index:flags:wrong-domain:1";
        bytes_hex = "00";
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let wrong_domain_index =
    Scenario_boolean
      {
        value_id =
          "model:value:midnight:boolean-vector-index:input-idx:wrong-domain";
        value = true;
      }
  in
  let vector_value suffix elements =
    Scenario_vector_elements
      {
        value_id =
          Printf.sprintf "model:value:midnight:boolean-vector-index:flags:%s"
            suffix;
        elements;
        element_semantic_domain = Domain_boolean;
        private_payload = false;
      }
  in
  let index_value suffix value =
    Scenario_integer
      {
        value_id =
          Printf.sprintf
            "model:value:midnight:boolean-vector-index:input-idx:%s" suffix;
        value;
      }
  in
  let scenario_inputs suffix flags_value input_idx_value =
    [
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:boolean-vector-index:flags:%s" suffix;
        compact_name = "flags";
        value = flags_value;
        declaration = midnight_boolean_vector_index_source_declaration;
      };
      {
        input_id =
          Printf.sprintf
            "model:input:midnight:boolean-vector-index:input-idx:%s" suffix;
        compact_name = "input_idx";
        value = input_idx_value;
        declaration = midnight_boolean_vector_index_position_declaration;
      };
    ]
  in
  let failure_scenario suffix scenario_name diagnostic_code source_construct
      flags_value input_idx_value =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:boolean-vector-index:%s"
          suffix;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-vector-index"; entry_name = "run" };
      inputs = scenario_inputs suffix flags_value input_idx_value;
      expected_outcome =
        Expect_failure
          {
            failure_id =
              Printf.sprintf
                "model:failure:midnight:boolean-vector-index:%s" suffix;
            phase = Phase_input_adapter;
            diagnostic_code;
            source_construct;
            private_data_must_be_redacted = false;
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-vector-index:success";
      scenario_name = "verified-boolean-vector-index-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "boolean-vector-index"; entry_name = "run" };
      inputs =
        scenario_inputs "success"
          (vector_value "success"
             [ element "0" true; element "1" false; element "2" true ])
          (index_value "success" 1);
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-vector-index:scenario";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let count_mismatch_scenario =
    failure_scenario "count-mismatch" "boolean-vector-index-count-mismatch"
      "official-proof-runner-replay-vector-count-mismatch"
      "entryArguments:flags"
      (vector_value "count-mismatch"
         [ element "count-mismatch:0" true; element "count-mismatch:1" false ])
      (index_value "count-mismatch" 1)
  in
  let element_wrong_domain_scenario =
    failure_scenario "element-wrong-domain"
      "boolean-vector-index-element-wrong-domain"
      "official-proof-runner-replay-missing-boolean"
      "entryArguments:flags.element2"
      (vector_value "element-wrong-domain"
         [
           element "element-wrong-domain:0" true;
           wrong_domain_element;
           element "element-wrong-domain:2" true;
         ])
      (index_value "element-wrong-domain" 1)
  in
  let index_negative_scenario =
    failure_scenario "index-negative" "boolean-vector-index-index-negative"
      "official-proof-runner-replay-integer-out-of-range"
      "entryArguments:input_idx"
      (vector_value "index-negative"
         [
           element "index-negative:0" true;
           element "index-negative:1" false;
           element "index-negative:2" true;
         ])
      (index_value "index-negative" (-1))
  in
  let index_wrong_domain_scenario =
    failure_scenario "index-wrong-domain"
      "boolean-vector-index-index-wrong-domain"
      "official-proof-runner-replay-missing-integer"
      "entryArguments:input_idx"
      (vector_value "index-wrong-domain"
         [
           element "index-wrong-domain:0" true;
           element "index-wrong-domain:1" false;
           element "index-wrong-domain:2" true;
         ])
      wrong_domain_index
  in
  {
    program_id = "model:program:midnight:boolean-vector-index";
    contract_name = "PURE-BOOLEAN-VECTOR-INDEX-GENERATED";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:boolean-vector-index:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-index:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:boolean-vector-index:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-index:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [ midnight_boolean_vector_index_selected_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:boolean-vector-index:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-vector-index:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_boolean_vector_index_source_declaration;
                    midnight_boolean_vector_index_position_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_boolean_vector_index_selected_declaration;
        midnight_boolean_vector_index_source_declaration;
        midnight_boolean_vector_index_position_declaration;
      ];
    entry_points = [ entry ];
    scenarios =
      [
        success_scenario;
        count_mismatch_scenario;
        element_wrong_domain_scenario;
        index_negative_scenario;
        index_wrong_domain_scenario;
      ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:boolean-vector-index:program";
          return_value = Some "true";
          ledger_writes = [];
        };
  }

let midnight_fixed_byte_slice_program () =
  let source_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-slice:source-value";
        compact_name = "source_value";
      }
  in
  let tail_value =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-slice:tail-value";
        compact_name = "tail_value";
      }
  in
  let slice =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:fixed-byte-slice:slice-bytes";
        spelling = spelling "FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE)";
        intrinsic_name = "SLICE-BYTES";
        arguments =
          [
            Expr_integer
              {
                expression_id =
                  "model:expr:midnight:fixed-byte-slice:start-one";
                value = 1;
              };
            Expr_integer
              {
                expression_id =
                  "model:expr:midnight:fixed-byte-slice:length-thirty-one";
                value = 31;
              };
            source_value;
          ];
        semantic_domain = Domain_byte_vector;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:fixed-byte-slice:move-tail";
        target = tail_value;
        source = slice;
        spelling =
          spelling
            "MOVE FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE) TO TAIL-VALUE.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:fixed-byte-slice:return";
        value = tail_value;
        spelling = spelling "GOBACK RETURNING TAIL-VALUE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:fixed-byte-slice:take-tail";
      source_name = "TAKE-TAIL";
      compact_name = "take_tail";
      public_arguments = [ midnight_slice_source_declaration ];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:fixed-byte-slice:success";
            return_value =
              Some
                "0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
            ledger_writes = [];
          };
    }
  in
  let base_secret_hex =
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:fixed-byte-slice:success";
      scenario_name = "verified-fixed-byte-slice-success";
      entry_point = "take_tail";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "fixed-byte-slice"; entry_name = "take_tail" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:fixed-byte-slice:source-value:success";
            compact_name = "source_value";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:fixed-byte-slice:source-value:success";
                  bytes_hex = base_secret_hex;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_slice_source_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:fixed-byte-slice:scenario";
            return_value =
              Some
                "0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:fixed-byte-slice";
    contract_name = "PURE-SLICE-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:fixed-byte-slice:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:fixed-byte-slice:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:fixed-byte-slice:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:fixed-byte-slice:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_slice_tail_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:fixed-byte-slice:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:fixed-byte-slice:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_slice_source_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [ midnight_slice_tail_declaration; midnight_slice_source_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:fixed-byte-slice:program";
          return_value =
            Some
              "0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f";
          ledger_writes = [];
        };
  }

let midnight_fixed_byte_index_program () =
  let source_bytes =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-index:source-bytes";
        compact_name = "source_bytes";
      }
  in
  let input_idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-index:input-idx";
        compact_name = "input_idx";
      }
  in
  let selected_byte =
    Expr_variable
      {
        expression_id = "model:expr:midnight:fixed-byte-index:selected-byte";
        compact_name = "selected_byte";
      }
  in
  let indexed_read =
    Expr_index_access
      {
        expression_id = "model:expr:midnight:fixed-byte-index:index-access";
        receiver = source_bytes;
        index = input_idx;
        semantic_domain = Domain_byte_vector;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id = "model:stmt:midnight:fixed-byte-index:move-selected";
        target = selected_byte;
        source = indexed_read;
        spelling = spelling "MOVE SOURCE-BYTES(INPUT-IDX) TO SELECTED-BYTE.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:fixed-byte-index:return";
        value = selected_byte;
        spelling = spelling "GOBACK RETURNING SELECTED-BYTE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:fixed-byte-index:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_index_source_declaration;
          midnight_index_position_declaration;
        ];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:fixed-byte-index:success";
            return_value = Some "02";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:fixed-byte-index:success";
      scenario_name = "verified-fixed-byte-index-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "fixed-byte-index"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:fixed-byte-index:source-bytes:success";
            compact_name = "source_bytes";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:fixed-byte-index:source-bytes:success";
                  bytes_hex = "0001020304";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_index_source_declaration;
          };
          {
            input_id =
              "model:input:midnight:fixed-byte-index:input-idx:success";
            compact_name = "input_idx";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:fixed-byte-index:input-idx:success";
                  value = 3;
                };
            declaration = midnight_index_position_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:fixed-byte-index:scenario";
            return_value = Some "02";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:fixed-byte-index";
    contract_name = "PURE-FIXED-BYTE-INDEX-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:fixed-byte-index:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:fixed-byte-index:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:fixed-byte-index:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:fixed-byte-index:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_index_selected_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:fixed-byte-index:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:fixed-byte-index:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_index_source_declaration;
                    midnight_index_position_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_index_selected_declaration;
        midnight_index_source_declaration;
        midnight_index_position_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:fixed-byte-index:program";
          return_value = Some "02";
          ledger_writes = [];
        };
  }

let inspect_replacing_mode_source = function
  | Inspect_replace_all -> "ALL"
  | Inspect_replace_first -> "FIRST"
  | Inspect_replace_leading -> "LEADING"

let inspect_replacing_mode_id = function
  | Inspect_replace_all -> "all"
  | Inspect_replace_first -> "first"
  | Inspect_replace_leading -> "leading"

let midnight_inspect_replacing_program_with_mode ~mode ~program_id
    ~contract_name ~expected_return_value () =
  let mode_id = inspect_replacing_mode_id mode in
  let mode_source = inspect_replacing_mode_source mode in
  let model_id suffix =
    match String.split_on_char ':' suffix with
    | [ kind ] ->
        Printf.sprintf "model:%s:midnight:inspect-replacing:%s" kind mode_id
    | kind :: rest ->
        Printf.sprintf "model:%s:midnight:inspect-replacing:%s:%s" kind
          mode_id (String.concat ":" rest)
    | [] -> Printf.sprintf "model:midnight:inspect-replacing:%s" mode_id
  in
  let passing_text =
    Expr_variable
      {
        expression_id = model_id "expr:passing-text";
        compact_name = "passing_text";
      }
  in
  let search_byte =
    Expr_variable
      {
        expression_id = model_id "expr:search-byte";
        compact_name = "search_byte";
      }
  in
  let replacement_byte =
    Expr_variable
      {
        expression_id = model_id "expr:replacement-byte";
        compact_name = "replacement_byte";
      }
  in
  let text_data =
    Expr_variable
      {
        expression_id = model_id "expr:text-data";
        compact_name = "text_data";
      }
  in
  let load_text =
    Stmt_assign
      {
        statement_id = model_id "stmt:load-text";
        target = text_data;
        source = passing_text;
        spelling = spelling "MOVE PASSING-TEXT TO TEXT-DATA.";
      }
  in
  let inspect =
    Stmt_inspect_replacing
      {
        statement_id = model_id "stmt:replace";
        target = text_data;
        mode;
        search = search_byte;
        replacement = replacement_byte;
        spelling =
          spelling
            (Printf.sprintf
               "INSPECT TEXT-DATA REPLACING %s SEARCH-BYTE BY \
                REPLACEMENT-BYTE."
               mode_source);
      }
  in
  let return_statement =
    Stmt_return
      {
        statement_id = model_id "stmt:return";
        value = text_data;
        spelling = spelling "GOBACK RETURNING TEXT-DATA.";
      }
  in
  let entry =
    {
      entry_id = model_id "entry:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_inspect_replacing_passing_text_declaration;
          midnight_inspect_replacing_search_byte_declaration;
          midnight_inspect_replacing_replacement_byte_declaration;
        ];
      statements = [ load_text; inspect; return_statement ];
      expected_outcome =
        Expect_success
          {
            outcome_id = model_id "outcome:success";
            return_value = Some expected_return_value;
            ledger_writes = [];
          };
    }
  in
  let scenario_name =
    match mode with
    | Inspect_replace_all -> "verified-inspect-replacing-success"
    | Inspect_replace_first -> "verified-inspect-replacing-first-success"
    | Inspect_replace_leading -> "verified-inspect-replacing-leading-success"
  in
  let passing_text_hex =
    match mode with
    | Inspect_replace_all -> "4142414241"
    | Inspect_replace_first | Inspect_replace_leading -> "4141414241"
  in
  let success_scenario =
    {
      scenario_id = model_id "scenario:success";
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name =
              "inspect-replacing-" ^ String.lowercase_ascii mode_source;
            entry_name = "run";
          };
      inputs =
        [
          {
            input_id = model_id "input:passing-text:success";
            compact_name = "passing_text";
            value =
              Scenario_bytes_hex
                {
                  value_id = model_id "value:passing-text:success";
                  bytes_hex = passing_text_hex;
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_inspect_replacing_passing_text_declaration;
          };
          {
            input_id = model_id "input:search-byte:success";
            compact_name = "search_byte";
            value =
              Scenario_bytes_hex
                {
                  value_id = model_id "value:search-byte:success";
                  bytes_hex = "41";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_inspect_replacing_search_byte_declaration;
          };
          {
            input_id = model_id "input:replacement-byte:success";
            compact_name = "replacement_byte";
            value =
              Scenario_bytes_hex
                {
                  value_id = model_id "value:replacement-byte:success";
                  bytes_hex = "5a";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration =
              midnight_inspect_replacing_replacement_byte_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = model_id "outcome:scenario";
            return_value = Some expected_return_value;
            ledger_writes = [];
          };
    }
  in
  {
    program_id;
    contract_name;
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = model_id "division:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id = model_id "section:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = model_id "division:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id = model_id "section:working-storage";
                section_kind = Working_storage_section;
                declarations =
                  [ midnight_inspect_replacing_text_data_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = model_id "division:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = model_id "section:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_inspect_replacing_passing_text_declaration;
                    midnight_inspect_replacing_search_byte_declaration;
                    midnight_inspect_replacing_replacement_byte_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_inspect_replacing_text_data_declaration;
        midnight_inspect_replacing_passing_text_declaration;
        midnight_inspect_replacing_search_byte_declaration;
        midnight_inspect_replacing_replacement_byte_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = model_id "outcome:program";
          return_value = Some expected_return_value;
          ledger_writes = [];
        };
  }

let midnight_inspect_replacing_program () =
  midnight_inspect_replacing_program_with_mode ~mode:Inspect_replace_all
    ~program_id:"model:program:midnight:inspect-replacing"
    ~contract_name:"INSPECT-REPLACING-DIRECT-HANDOFF"
    ~expected_return_value:"5a425a425a" ()

let midnight_inspect_replacing_first_program () =
  midnight_inspect_replacing_program_with_mode ~mode:Inspect_replace_first
    ~program_id:"model:program:midnight:inspect-replacing-first"
    ~contract_name:"INSPECT-REPLACING-FIRST-DIRECT-HANDOFF"
    ~expected_return_value:"5a41414241" ()

let midnight_inspect_replacing_leading_program () =
  midnight_inspect_replacing_program_with_mode ~mode:Inspect_replace_leading
    ~program_id:"model:program:midnight:inspect-replacing-leading"
    ~contract_name:"INSPECT-REPLACING-LEADING-DIRECT-HANDOFF"
    ~expected_return_value:"5a5a5a4241" ()

let midnight_inspect_tallying_program () =
  let passing_text =
    Expr_variable
      {
        expression_id = "model:expr:midnight:inspect-tallying:passing-text";
        compact_name = "passing_text";
      }
  in
  let needle =
    Expr_variable
      {
        expression_id = "model:expr:midnight:inspect-tallying:needle";
        compact_name = "needle";
      }
  in
  let char_count =
    Expr_variable
      {
        expression_id = "model:expr:midnight:inspect-tallying:char-count";
        compact_name = "char_count";
      }
  in
  let inspect =
    Stmt_inspect_tallying
      {
        statement_id = "model:stmt:midnight:inspect-tallying:count";
        target = passing_text;
        counter = char_count;
        search = needle;
        spelling =
          spelling
            "INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE.";
      }
  in
  let return_statement =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:inspect-tallying:return";
        value = char_count;
        spelling = spelling "GOBACK RETURNING CHAR-COUNT.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:inspect-tallying:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments =
        [
          midnight_inspect_tallying_passing_text_declaration;
          midnight_inspect_tallying_needle_declaration;
        ];
      statements = [ inspect; return_statement ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:inspect-tallying:success";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:inspect-tallying:success";
      scenario_name = "verified-inspect-tallying-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "inspect-tallying"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:inspect-tallying:passing-text:success";
            compact_name = "passing_text";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:inspect-tallying:passing-text:success";
                  bytes_hex = "4142414241";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_inspect_tallying_passing_text_declaration;
          };
          {
            input_id =
              "model:input:midnight:inspect-tallying:needle:success";
            compact_name = "needle";
            value =
              Scenario_bytes_hex
                {
                  value_id =
                    "model:value:midnight:inspect-tallying:needle:success";
                  bytes_hex = "41";
                  semantic_domain = Domain_byte_vector;
                  private_payload = false;
                };
            declaration = midnight_inspect_tallying_needle_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:inspect-tallying:scenario";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:inspect-tallying";
    contract_name = "INSPECT-TALLYING-DIRECT-HANDOFF";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:inspect-tallying:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:inspect-tallying:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:inspect-tallying:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:inspect-tallying:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_inspect_tallying_counter_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:inspect-tallying:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:inspect-tallying:entry";
                section_kind = Linkage_section;
                declarations =
                  [
                    midnight_inspect_tallying_passing_text_declaration;
                    midnight_inspect_tallying_needle_declaration;
                  ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_inspect_tallying_counter_declaration;
        midnight_inspect_tallying_passing_text_declaration;
        midnight_inspect_tallying_needle_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:inspect-tallying:program";
          return_value = Some "3";
          ledger_writes = [];
        };
  }

let midnight_boolean_value_constant_program () =
  let source_flag =
    Expr_variable
      {
        expression_id = "model:expr:midnight:boolean-value-constant:source-flag";
        compact_name = "source_flag";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:boolean-value-constant:return-source-flag";
        value = source_flag;
        spelling = spelling "GOBACK RETURNING SOURCE-FLAG.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:boolean-value-constant:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-value-constant:success";
            return_value = Some "true";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:"model:scenario:midnight:boolean-value-constant:success"
      ~scenario_name:"verified-boolean-value-constant-success"
      ~entry_point:"run" ~abi_fixture_name:"boolean-value-constant"
      ~entry_name:"run"
      ~outcome_id:"model:outcome:midnight:boolean-value-constant:scenario"
      ~return_value:"true" ()
  in
  {
    program_id = "model:program:midnight:boolean-value-constant";
    contract_name = "PURE-BOOLEAN-VALUE-CONSTANT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:boolean-value-constant:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-value-constant:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:boolean-value-constant:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-value-constant:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_source_flag_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:boolean-value-constant:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-value-constant:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_source_flag_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:boolean-value-constant:program";
          return_value = Some "true";
          ledger_writes = [];
        };
  }

let midnight_field_constant_program () =
  let result_field =
    Expr_variable
      {
        expression_id = "model:expr:midnight:field-constant:result-field";
        compact_name = "result_field";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:field-constant:return-result-field";
        value = result_field;
        spelling = spelling "GOBACK RETURNING RESULT-FIELD.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:field-constant:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [];
      statements = [ return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:field-constant:success";
            return_value = Some "42";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:"model:scenario:midnight:field-constant:success"
      ~scenario_name:"verified-field-constant-success" ~entry_point:"run"
      ~abi_fixture_name:"field-constant" ~entry_name:"run"
      ~outcome_id:"model:outcome:midnight:field-constant:scenario"
      ~return_value:"42" ()
  in
  {
    program_id = "model:program:midnight:field-constant";
    contract_name = "PURE-FIELD-CONSTANT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:field-constant:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-constant:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:field-constant:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-constant:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_result_field_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:field-constant:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:field-constant:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_result_field_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:field-constant:program";
          return_value = Some "42";
          ledger_writes = [];
        };
  }

let midnight_uint64_constant_arithmetic_program () =
  let result_value =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:uint64-constant-arithmetic:result";
        compact_name = "result_value";
      }
  in
  let arithmetic =
    Expr_binary_operation
      {
        expression_id =
          "model:expr:midnight:uint64-constant-arithmetic:one-plus-two";
        operator = Binary_add;
        left =
          Expr_integer
            {
              expression_id =
                "model:expr:midnight:uint64-constant-arithmetic:left-one";
              value = 1;
            };
        right =
          Expr_integer
            {
              expression_id =
                "model:expr:midnight:uint64-constant-arithmetic:right-two";
              value = 2;
            };
        semantic_domain = Domain_integer;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:uint64-constant-arithmetic:compute";
        target = result_value;
        source = arithmetic;
        spelling = spelling "COMPUTE RESULT-VALUE = 1 + 2.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:uint64-constant-arithmetic:return-result";
        value = result_value;
        spelling = spelling "GOBACK RETURNING RESULT-VALUE.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint64-constant-arithmetic:run";
      source_name = "CONSTANT-ARITHMETIC";
      compact_name = "constant_arithmetic";
      public_arguments = [];
      statements = [ assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint64-constant-arithmetic:success";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:
        "model:scenario:midnight:uint64-constant-arithmetic:success"
      ~scenario_name:"verified-uint64-constant-arithmetic-success"
      ~entry_point:"constant_arithmetic"
      ~abi_fixture_name:"uint64-constant-arithmetic"
      ~entry_name:"constant_arithmetic"
      ~outcome_id:
        "model:outcome:midnight:uint64-constant-arithmetic:scenario"
      ~return_value:"3" ()
  in
  {
    program_id = "model:program:midnight:uint64-constant-arithmetic";
    contract_name = "PURE-CONSTANT-ARITHMETIC-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint64-constant-arithmetic:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-constant-arithmetic:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-constant-arithmetic:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-constant-arithmetic:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_result_value_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-constant-arithmetic:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-constant-arithmetic:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ midnight_result_value_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:uint64-constant-arithmetic:program";
          return_value = Some "3";
          ledger_writes = [];
        };
  }

let midnight_uint64_guarded_increment_program () =
  let idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint64-guarded-increment:idx";
        compact_name = "idx";
      }
  in
  let next_idx =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:uint64-guarded-increment:next-idx";
        compact_name = "next_idx";
      }
  in
  let guard_failure =
    {
      failure_id =
        "model:failure:midnight:uint64-guarded-increment:idx-out-of-range";
      phase = Phase_contract_reject;
      diagnostic_code = "IDX-RANGE";
      source_construct =
        "IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3 REJECT-TRANSACTION \
         CODE \"IDX-RANGE\"";
      private_data_must_be_redacted = false;
    }
  in
  let guard =
    Stmt_reject
      {
        statement_id =
          "model:stmt:midnight:uint64-guarded-increment:idx-range-guard";
        failure = guard_failure;
        spelling =
          spelling
            "IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3 \
             REJECT-TRANSACTION CODE \"IDX-RANGE\"";
      }
  in
  let arithmetic =
    Expr_binary_operation
      {
        expression_id =
          "model:expr:midnight:uint64-guarded-increment:idx-plus-one";
        operator = Binary_add;
        left = idx;
        right =
          Expr_integer
            {
              expression_id =
                "model:expr:midnight:uint64-guarded-increment:right-one";
              value = 1;
            };
        semantic_domain = Domain_integer;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:uint64-guarded-increment:compute-next";
        target = next_idx;
        source = arithmetic;
        spelling = spelling "COMPUTE NEXT-IDX = IDX + 1.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:uint64-guarded-increment:return-next";
        value = next_idx;
        spelling = spelling "GOBACK RETURNING NEXT-IDX.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint64-guarded-increment:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_guarded_increment_idx_declaration ];
      statements = [ guard; assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint64-guarded-increment:success";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:uint64-guarded-increment:success";
      scenario_name = "verified-uint64-guarded-increment-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint64-guarded-increment"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint64-guarded-increment:idx:success";
            compact_name = "idx";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:uint64-guarded-increment:idx:success";
                  value = 2;
                };
            declaration = midnight_guarded_increment_idx_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint64-guarded-increment:scenario";
            return_value = Some "3";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:uint64-guarded-increment";
    contract_name = "PURE-GUARDED-UINT-INCREMENT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint64-guarded-increment:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-increment:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-guarded-increment:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-increment:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_guarded_increment_next_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-guarded-increment:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-increment:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_guarded_increment_idx_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_guarded_increment_next_declaration;
        midnight_guarded_increment_idx_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:uint64-guarded-increment:program";
          return_value = Some "3";
          ledger_writes = [];
        };
  }

let midnight_uint64_guarded_decrement_program () =
  let idx =
    Expr_variable
      {
        expression_id = "model:expr:midnight:uint64-guarded-decrement:idx";
        compact_name = "idx";
      }
  in
  let prev_idx =
    Expr_variable
      {
        expression_id =
          "model:expr:midnight:uint64-guarded-decrement:prev-idx";
        compact_name = "prev_idx";
      }
  in
  let guard_failure =
    {
      failure_id =
        "model:failure:midnight:uint64-guarded-decrement:idx-out-of-range";
      phase = Phase_contract_reject;
      diagnostic_code = "IDX-RANGE";
      source_construct =
        "IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3 REJECT-TRANSACTION \
         CODE \"IDX-RANGE\"";
      private_data_must_be_redacted = false;
    }
  in
  let guard =
    Stmt_reject
      {
        statement_id =
          "model:stmt:midnight:uint64-guarded-decrement:idx-range-guard";
        failure = guard_failure;
        spelling =
          spelling
            "IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3 \
             REJECT-TRANSACTION CODE \"IDX-RANGE\"";
      }
  in
  let arithmetic =
    Expr_binary_operation
      {
        expression_id =
          "model:expr:midnight:uint64-guarded-decrement:idx-minus-one";
        operator = Binary_subtract;
        left = idx;
        right =
          Expr_integer
            {
              expression_id =
                "model:expr:midnight:uint64-guarded-decrement:right-one";
              value = 1;
            };
        semantic_domain = Domain_integer;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          "model:stmt:midnight:uint64-guarded-decrement:compute-prev";
        target = prev_idx;
        source = arithmetic;
        spelling = spelling "COMPUTE PREV-IDX = IDX - 1.";
      }
  in
  let return_value =
    Stmt_return
      {
        statement_id =
          "model:stmt:midnight:uint64-guarded-decrement:return-prev";
        value = prev_idx;
        spelling = spelling "GOBACK RETURNING PREV-IDX.";
      }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:uint64-guarded-decrement:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ midnight_guarded_decrement_idx_declaration ];
      statements = [ guard; assign; return_value ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint64-guarded-decrement:success";
            return_value = Some "1";
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id =
        "model:scenario:midnight:uint64-guarded-decrement:success";
      scenario_name = "verified-uint64-guarded-decrement-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "uint64-guarded-decrement"; entry_name = "run" };
      inputs =
        [
          {
            input_id =
              "model:input:midnight:uint64-guarded-decrement:idx:success";
            compact_name = "idx";
            value =
              Scenario_integer
                {
                  value_id =
                    "model:value:midnight:uint64-guarded-decrement:idx:success";
                  value = 2;
                };
            declaration = midnight_guarded_decrement_idx_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:uint64-guarded-decrement:scenario";
            return_value = Some "1";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:uint64-guarded-decrement";
    contract_name = "PURE-GUARDED-UINT-DECREMENT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint64-guarded-decrement:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-decrement:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-guarded-decrement:data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-decrement:working-storage";
                section_kind = Working_storage_section;
                declarations = [ midnight_guarded_decrement_prev_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-guarded-decrement:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-decrement:entry";
                section_kind = Linkage_section;
                declarations = [ midnight_guarded_decrement_idx_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations =
      [
        midnight_guarded_decrement_prev_declaration;
        midnight_guarded_decrement_idx_declaration;
      ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:uint64-guarded-decrement:program";
          return_value = Some "1";
          ledger_writes = [];
        };
  }

let guarded_uint_delta_declaration ~slug ~source_name ~compact_name
    ~privacy_role ~boundary_phase =
  {
    declaration_id =
      Printf.sprintf "model:decl:midnight:uint64-guarded-%s:%s" slug
        compact_name;
    source_name;
    compact_name;
    spelling = spelling (Printf.sprintf "01 %s PIC 9." source_name);
    canonical_pic = Some "PIC 9";
    canonical_usage = Usage_display;
    semantic_domain = Domain_integer;
    privacy_role;
    boundary_phase;
  }

let midnight_uint64_guarded_delta_program ~slug ~contract_name
    ~scenario_name ~result_source_name ~result_compact_name ~operator
    ~left_is_delta ~delta ~scenario_idx ~return_value =
  let idx_declaration =
    {
      (guarded_uint_delta_declaration ~slug ~source_name:"IDX"
         ~compact_name:"idx" ~privacy_role:Public_entry_input
         ~boundary_phase:Phase_input_adapter)
      with
      spelling = spelling "05 IDX PIC 9.";
    }
  in
  let result_declaration =
    guarded_uint_delta_declaration ~slug ~source_name:result_source_name
      ~compact_name:result_compact_name ~privacy_role:Local_scratch
      ~boundary_phase:Phase_source_only
  in
  let idx =
    Expr_variable
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:uint64-guarded-%s:idx" slug;
        compact_name = "idx";
      }
  in
  let result =
    Expr_variable
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:uint64-guarded-%s:result" slug;
        compact_name = result_compact_name;
      }
  in
  let delta_expr side =
    Expr_integer
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:uint64-guarded-%s:%s-delta"
            slug side;
        value = delta;
      }
  in
  let op_text =
    match operator with
    | Binary_add -> "+"
    | Binary_subtract -> "-"
    | Binary_multiply -> "*"
    | Binary_divide -> "/"
  in
  let expression_text =
    if left_is_delta then Printf.sprintf "%d %s IDX" delta op_text
    else Printf.sprintf "IDX %s %d" op_text delta
  in
  let guard_failure =
    {
      failure_id =
        Printf.sprintf
          "model:failure:midnight:uint64-guarded-%s:idx-out-of-range" slug;
      phase = Phase_contract_reject;
      diagnostic_code = "IDX-RANGE";
      source_construct =
        "IF IDX IS LESS THAN 2 OR IDX IS GREATER THAN 4 REJECT-TRANSACTION \
         CODE \"IDX-RANGE\"";
      private_data_must_be_redacted = false;
    }
  in
  let guard =
    Stmt_reject
      {
        statement_id =
          Printf.sprintf
            "model:stmt:midnight:uint64-guarded-%s:idx-range-guard" slug;
        failure = guard_failure;
        spelling =
          spelling
            "IF IDX IS LESS THAN 2 OR IDX IS GREATER THAN 4 \
             REJECT-TRANSACTION CODE \"IDX-RANGE\"";
      }
  in
  let arithmetic =
    Expr_binary_operation
      {
        expression_id =
          Printf.sprintf "model:expr:midnight:uint64-guarded-%s:arithmetic"
            slug;
        operator;
        left = (if left_is_delta then delta_expr "left" else idx);
        right = (if left_is_delta then idx else delta_expr "right");
        semantic_domain = Domain_integer;
      }
  in
  let assign =
    Stmt_assign
      {
        statement_id =
          Printf.sprintf "model:stmt:midnight:uint64-guarded-%s:compute" slug;
        target = result;
        source = arithmetic;
        spelling =
          spelling
            (Printf.sprintf "COMPUTE %s = %s." result_source_name
               expression_text);
      }
  in
  let return_stmt =
    Stmt_return
      {
        statement_id =
          Printf.sprintf "model:stmt:midnight:uint64-guarded-%s:return" slug;
        value = result;
        spelling =
          spelling (Printf.sprintf "GOBACK RETURNING %s." result_source_name);
      }
  in
  let outcome_id suffix =
    Printf.sprintf "model:outcome:midnight:uint64-guarded-%s:%s" slug suffix
  in
  let entry =
    {
      entry_id =
        Printf.sprintf "model:entry:midnight:uint64-guarded-%s:run" slug;
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [ idx_declaration ];
      statements = [ guard; assign; return_stmt ];
      expected_outcome =
        Expect_success
          {
            outcome_id = outcome_id "success";
            return_value = Some return_value;
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    {
      scenario_id =
        Printf.sprintf "model:scenario:midnight:uint64-guarded-%s:success"
          slug;
      scenario_name;
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "uint64-guarded-" ^ slug;
            entry_name = "run";
          };
      inputs =
        [
          {
            input_id =
              Printf.sprintf
                "model:input:midnight:uint64-guarded-%s:idx:success" slug;
            compact_name = "idx";
            value =
              Scenario_integer
                {
                  value_id =
                    Printf.sprintf
                      "model:value:midnight:uint64-guarded-%s:idx:success"
                      slug;
                  value = scenario_idx;
                };
            declaration = idx_declaration;
          };
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id = outcome_id "scenario";
            return_value = Some return_value;
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:uint64-guarded-" ^ slug;
    contract_name;
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id =
            "model:division:midnight:uint64-guarded-" ^ slug
            ^ ":environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-" ^ slug
                  ^ ":configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-guarded-" ^ slug ^ ":data";
          division_kind = Data_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-" ^ slug
                  ^ ":working-storage";
                section_kind = Working_storage_section;
                declarations = [ result_declaration ];
                entries = [];
              };
            ];
        };
        {
          division_id =
            "model:division:midnight:uint64-guarded-" ^ slug ^ ":procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:uint64-guarded-" ^ slug ^ ":entry";
                section_kind = Linkage_section;
                declarations = [ idx_declaration ];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [ result_declaration; idx_declaration ];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = outcome_id "program";
          return_value = Some return_value;
          ledger_writes = [];
        };
  }

let midnight_uint64_guarded_add_delta_program () =
  midnight_uint64_guarded_delta_program ~slug:"add-delta"
    ~contract_name:"PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL"
    ~scenario_name:"verified-uint64-guarded-add-delta-success"
    ~result_source_name:"NEXT-IDX" ~result_compact_name:"next_idx"
    ~operator:Binary_add ~left_is_delta:false ~delta:2 ~scenario_idx:4
    ~return_value:"6"

let midnight_uint64_guarded_reversed_add_delta_program () =
  midnight_uint64_guarded_delta_program ~slug:"reversed-add-delta"
    ~contract_name:"PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL"
    ~scenario_name:"verified-uint64-guarded-reversed-add-delta-success"
    ~result_source_name:"NEXT-IDX" ~result_compact_name:"next_idx"
    ~operator:Binary_add ~left_is_delta:true ~delta:2 ~scenario_idx:4
    ~return_value:"6"

let midnight_uint64_guarded_subtract_delta_program () =
  midnight_uint64_guarded_delta_program ~slug:"subtract-delta"
    ~contract_name:"PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL"
    ~scenario_name:"verified-uint64-guarded-subtract-delta-success"
    ~result_source_name:"PREV-IDX" ~result_compact_name:"prev_idx"
    ~operator:Binary_subtract ~left_is_delta:false ~delta:2 ~scenario_idx:2
    ~return_value:"0"

let midnight_unit_exit_program () =
  let exit_circuit =
    Stmt_exit_circuit
      { statement_id = "model:stmt:midnight:unit-exit:exit-circuit" }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:unit-exit:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [];
      statements = [ exit_circuit ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:unit-exit:success";
            return_value = None;
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:"model:scenario:midnight:unit-exit:success"
      ~scenario_name:"verified-unit-exit-success" ~entry_point:"run"
      ~abi_fixture_name:"unit-exit" ~entry_name:"run"
      ~outcome_id:"model:outcome:midnight:unit-exit:scenario" ()
  in
  {
    program_id = "model:program:midnight:unit-exit";
    contract_name = "PURE-UNIT-EXIT-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:unit-exit:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id = "model:section:midnight:unit-exit:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:unit-exit:data";
          division_kind = Data_division;
          sections = [];
        };
        {
          division_id = "model:division:midnight:unit-exit:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:unit-exit:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:unit-exit:program";
          return_value = None;
          ledger_writes = [];
        };
  }

let midnight_unit_goback_program () =
  let goback =
    Stmt_goback { statement_id = "model:stmt:midnight:unit-goback:goback" }
  in
  let entry =
    {
      entry_id = "model:entry:midnight:unit-goback:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = [];
      statements = [ goback ];
      expected_outcome =
        Expect_success
          {
            outcome_id = "model:outcome:midnight:unit-goback:success";
            return_value = None;
            ledger_writes = [];
          };
    }
  in
  let success_scenario =
    zero_input_success_scenario
      ~scenario_id:"model:scenario:midnight:unit-goback:success"
      ~scenario_name:"verified-unit-goback-success" ~entry_point:"run"
      ~abi_fixture_name:"unit-goback" ~entry_name:"run"
      ~outcome_id:"model:outcome:midnight:unit-goback:scenario" ()
  in
  {
    program_id = "model:program:midnight:unit-goback";
    contract_name = "PURE-UNIT-GOBACK-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:unit-goback:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:unit-goback:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:unit-goback:data";
          division_kind = Data_division;
          sections = [];
        };
        {
          division_id = "model:division:midnight:unit-goback:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id = "model:section:midnight:unit-goback:entry";
                section_kind = Linkage_section;
                declarations = [];
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = [];
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:unit-goback:program";
          return_value = None;
          ledger_writes = [];
        };
  }

let midnight_boolean_binary_program () =
  let variable expression_id compact_name =
    Expr_variable { expression_id; compact_name }
  in
  let left_condition =
    variable "model:expr:midnight:boolean-binary:left-value:condition"
      "left_value"
  in
  let right_condition =
    variable "model:expr:midnight:boolean-binary:right-value:condition"
      "right_value"
  in
  let check_condition =
    variable "model:expr:midnight:boolean-binary:check-value:condition"
      "check_value"
  in
  let floor_condition =
    variable "model:expr:midnight:boolean-binary:floor-value:condition"
      "floor_value"
  in
  let backup_condition =
    variable "model:expr:midnight:boolean-binary:backup-value:condition"
      "backup_value"
  in
  let backup_match_condition =
    variable "model:expr:midnight:boolean-binary:backup-match:condition"
      "backup_match"
  in
  let left_equals_right =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:boolean-binary:left-equals-right";
        spelling = spelling "LEFT-VALUE EQUAL RIGHT-VALUE";
        intrinsic_name = "EQUAL";
        arguments = [ left_condition; right_condition ];
        semantic_domain = Domain_boolean;
      }
  in
  let check_greater_than_floor =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:boolean-binary:check-greater-than-floor";
        spelling = spelling "CHECK-VALUE IS GREATER THAN FLOOR-VALUE";
        intrinsic_name = "GREATER-THAN";
        arguments = [ check_condition; floor_condition ];
        semantic_domain = Domain_boolean;
      }
  in
  let backup_equals_match =
    Expr_intrinsic_call
      {
        expression_id =
          "model:expr:midnight:boolean-binary:backup-equals-match";
        spelling = spelling "BACKUP-VALUE EQUAL BACKUP-MATCH";
        intrinsic_name = "EQUAL";
        arguments = [ backup_condition; backup_match_condition ];
        semantic_domain = Domain_boolean;
      }
  in
  let fallback_ok =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:boolean-binary:fallback-ok";
        spelling =
          spelling
            "(CHECK-VALUE IS GREATER THAN FLOOR-VALUE) OR (BACKUP-VALUE EQUAL BACKUP-MATCH)";
        intrinsic_name = "OR";
        arguments = [ check_greater_than_floor; backup_equals_match ];
        semantic_domain = Domain_boolean;
      }
  in
  let condition =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:boolean-binary:condition";
        spelling =
          spelling
            "((LEFT-VALUE EQUAL RIGHT-VALUE) AND ((CHECK-VALUE IS GREATER THAN FLOOR-VALUE) OR (BACKUP-VALUE EQUAL BACKUP-MATCH)))";
        intrinsic_name = "AND";
        arguments = [ left_equals_right; fallback_ok ];
        semantic_domain = Domain_boolean;
      }
  in
  let then_return =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:boolean-binary:return-left";
        value =
          variable "model:expr:midnight:boolean-binary:left-value:return"
            "left_value";
        spelling = spelling "GOBACK RETURNING LEFT-VALUE.";
      }
  in
  let else_return =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:boolean-binary:return-floor";
        value =
          variable "model:expr:midnight:boolean-binary:floor-value:return"
            "floor_value";
        spelling = spelling "GOBACK RETURNING FLOOR-VALUE.";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:boolean-binary:if";
        condition;
        then_statements = [ then_return ];
        else_statements = [ else_return ];
        spelling =
          spelling
            "IF ((LEFT-VALUE EQUAL RIGHT-VALUE) AND ((CHECK-VALUE IS GREATER THAN FLOOR-VALUE) OR (BACKUP-VALUE EQUAL BACKUP-MATCH)))";
      }
  in
  let arguments =
    [
      midnight_boolean_binary_left_value_declaration;
      midnight_boolean_binary_right_value_declaration;
      midnight_boolean_binary_check_value_declaration;
      midnight_boolean_binary_floor_value_declaration;
      midnight_boolean_binary_backup_value_declaration;
      midnight_boolean_binary_backup_match_declaration;
    ]
  in
  let entry =
    {
      entry_id = "model:entry:midnight:boolean-binary:choose-logic";
      source_name = "CHOOSE-LOGIC";
      compact_name = "choose_logic";
      public_arguments = arguments;
      statements = [ branch ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-binary:choose-logic:success";
            return_value = Some "left_value";
            ledger_writes = [];
          };
    }
  in
  let scenario_input (decl : declaration) value =
    {
      input_id =
        Printf.sprintf "model:input:midnight:boolean-binary:%s"
          decl.compact_name;
      compact_name = decl.compact_name;
      value =
        Scenario_integer
          {
            value_id =
              Printf.sprintf "model:value:midnight:boolean-binary:%s"
                decl.compact_name;
            value;
          };
      declaration = decl;
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:boolean-binary:success";
      scenario_name = "verified-boolean-binary-success";
      entry_point = "choose_logic";
      boundary =
        Boundary_entry_arguments
          {
            abi_fixture_name = "boolean-binary";
            entry_name = "CHOOSE-LOGIC";
          };
      inputs =
        [
          scenario_input midnight_boolean_binary_left_value_declaration 7;
          scenario_input midnight_boolean_binary_right_value_declaration 7;
          scenario_input midnight_boolean_binary_check_value_declaration 1;
          scenario_input midnight_boolean_binary_floor_value_declaration 4;
          scenario_input midnight_boolean_binary_backup_value_declaration 9;
          scenario_input midnight_boolean_binary_backup_match_declaration 9;
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:boolean-binary:scenario:success";
            return_value = Some "7";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:boolean-binary";
    contract_name = "PURE-BOOLEAN-BINARY-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:boolean-binary:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-binary:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:boolean-binary:data";
          division_kind = Data_division;
          sections = [];
        };
        {
          division_id = "model:division:midnight:boolean-binary:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:boolean-binary:entry";
                section_kind = Linkage_section;
                declarations = arguments;
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = arguments;
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:boolean-binary:program";
          return_value = Some "left_value";
          ledger_writes = [];
        };
  }

let midnight_field_equality_program () =
  let variable expression_id compact_name =
    Expr_variable { expression_id; compact_name }
  in
  let left_condition =
    variable "model:expr:midnight:field-equality:left-field:condition"
      "left_field"
  in
  let right_condition =
    variable "model:expr:midnight:field-equality:right-field:condition"
      "right_field"
  in
  let condition =
    Expr_intrinsic_call
      {
        expression_id = "model:expr:midnight:field-equality:condition";
        spelling = spelling "LEFT-FIELD EQUAL RIGHT-FIELD";
        intrinsic_name = "EQUAL";
        arguments = [ left_condition; right_condition ];
        semantic_domain = Domain_boolean;
      }
  in
  let then_return =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:field-equality:return-left";
        value =
          variable "model:expr:midnight:field-equality:left-field:return"
            "left_field";
        spelling = spelling "GOBACK RETURNING LEFT-FIELD.";
      }
  in
  let else_return =
    Stmt_return
      {
        statement_id = "model:stmt:midnight:field-equality:return-right";
        value =
          variable "model:expr:midnight:field-equality:right-field:return"
            "right_field";
        spelling = spelling "GOBACK RETURNING RIGHT-FIELD.";
      }
  in
  let branch =
    Stmt_if
      {
        statement_id = "model:stmt:midnight:field-equality:if";
        condition;
        then_statements = [ then_return ];
        else_statements = [ else_return ];
        spelling = spelling "IF LEFT-FIELD EQUAL RIGHT-FIELD";
      }
  in
  let arguments =
    [
      midnight_field_equality_left_field_declaration;
      midnight_field_equality_right_field_declaration;
    ]
  in
  let entry =
    {
      entry_id = "model:entry:midnight:field-equality:run";
      source_name = "RUN";
      compact_name = "run";
      public_arguments = arguments;
      statements = [ branch ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:field-equality:run:success";
            return_value = Some "left_field";
            ledger_writes = [];
          };
    }
  in
  let scenario_input (decl : declaration) integer_text =
    {
      input_id =
        Printf.sprintf "model:input:midnight:field-equality:%s"
          decl.compact_name;
      compact_name = decl.compact_name;
      value =
        Scenario_field_integer_text
          {
            value_id =
              Printf.sprintf "model:value:midnight:field-equality:%s"
                decl.compact_name;
            integer_text;
          };
      declaration = decl;
    }
  in
  let success_scenario =
    {
      scenario_id = "model:scenario:midnight:field-equality:success";
      scenario_name = "verified-field-equality-success";
      entry_point = "run";
      boundary =
        Boundary_entry_arguments
          { abi_fixture_name = "field-equality"; entry_name = "RUN" };
      inputs =
        [
          scenario_input midnight_field_equality_left_field_declaration "42";
          scenario_input midnight_field_equality_right_field_declaration "42";
        ];
      expected_outcome =
        Expect_success
          {
            outcome_id =
              "model:outcome:midnight:field-equality:scenario:success";
            return_value = Some "42";
            ledger_writes = [];
          };
    }
  in
  {
    program_id = "model:program:midnight:field-equality";
    contract_name = "PURE-FIELD-EQUALITY-OFFICIAL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions =
      [
        {
          division_id = "model:division:midnight:field-equality:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-equality:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
        {
          division_id = "model:division:midnight:field-equality:data";
          division_kind = Data_division;
          sections = [];
        };
        {
          division_id = "model:division:midnight:field-equality:procedure";
          division_kind = Procedure_division;
          sections =
            [
              {
                section_id =
                  "model:section:midnight:field-equality:entry";
                section_kind = Linkage_section;
                declarations = arguments;
                entries = [ entry ];
              };
            ];
        };
      ];
    declarations = arguments;
    entry_points = [ entry ];
    scenarios = [ success_scenario ];
    expected_outcome =
      Expect_success
        {
          outcome_id = "model:outcome:midnight:field-equality:program";
          return_value = Some "left_field";
          ledger_writes = [];
        };
  }

let invalid_target_program () =
  let failure =
    {
      failure_id = "model:failure:invalid-target:plutus-uplc-v3";
      phase = Phase_compile;
      diagnostic_code = "CABOL-TARGET-UNSUPPORTED";
      source_construct = "COMPILER-TARGET. PLUTUS-UPLC-V3.";
      private_data_must_be_redacted = false;
    }
  in
  {
    program_id = "model:program:invalid-target";
    contract_name = "INVALID-PLUTUS-TARGET";
    target =
      Unsupported_target
        { spelling = "PLUTUS-UPLC-V3"; reason_code = failure.diagnostic_code };
    backend_mode = None;
    divisions =
      [
        {
          division_id = "model:division:invalid-target:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id = "model:section:invalid-target:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
      ];
    declarations = [];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_missing_target_program () =
  let failure =
    {
      failure_id = "model:failure:invalid-target:missing";
      phase = Phase_compile;
      diagnostic_code = "CABOL-TARGET-MISSING";
      source_construct = "CONFIGURATION SECTION without COMPILER-TARGET";
      private_data_must_be_redacted = false;
    }
  in
  {
    program_id = "model:program:invalid-target:missing";
    contract_name = "INVALID-MISSING-TARGET";
    target =
      Unsupported_target
        { spelling = "<missing>"; reason_code = failure.diagnostic_code };
    backend_mode = None;
    divisions =
      [
        {
          division_id = "model:division:invalid-target:missing:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:invalid-target:missing:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
      ];
    declarations = [];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_unknown_target_program () =
  let failure =
    {
      failure_id = "model:failure:invalid-target:unknown";
      phase = Phase_compile;
      diagnostic_code = "CABOL-TARGET-UNKNOWN";
      source_construct = "COMPILER-TARGET. CARDANO-ZKIR-V9.";
      private_data_must_be_redacted = false;
    }
  in
  {
    program_id = "model:program:invalid-target:unknown";
    contract_name = "INVALID-UNKNOWN-TARGET";
    target =
      Unsupported_target
        {
          spelling = "CARDANO-ZKIR-V9";
          reason_code = failure.diagnostic_code;
        };
    backend_mode = None;
    divisions =
      [
        {
          division_id = "model:division:invalid-target:unknown:environment";
          division_kind = Environment_division;
          sections =
            [
              {
                section_id =
                  "model:section:invalid-target:unknown:configuration";
                section_kind = Configuration_section;
                declarations = [];
                entries = [];
              };
            ];
        };
      ];
    declarations = [];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_old_hash_call_program () =
  let failure =
    {
      failure_id = "model:failure:midnight:old-hash-call";
      phase = Phase_compile;
      diagnostic_code = "MIDNIGHT-INTRINSIC-001";
      source_construct =
        "CALL \"PERSISTENT-HASH\" USING DOMAIN-SEPARATOR SECRET-KEY \
         RETURNING DERIVED-KEY";
      private_data_must_be_redacted = true;
    }
  in
  let domain =
    {
      declaration_id = "model:decl:invalid:old-hash-call:domain";
      source_name = "DOMAIN-SEPARATOR";
      compact_name = "domain_separator";
      spelling = spelling "01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10.";
      canonical_pic = Some "PIC X(10)";
      canonical_usage = Usage_octet_vector;
      semantic_domain = Domain_byte_vector;
      privacy_role = Source_only;
      boundary_phase = Phase_source_only;
    }
  in
  let secret =
    {
      declaration_id = "model:decl:invalid:old-hash-call:secret";
      source_name = "SECRET-KEY";
      compact_name = "secret_key";
      spelling = spelling "01 SECRET-KEY OCTET-VECTOR LENGTH 32.";
      canonical_pic = Some "PIC X(32)";
      canonical_usage = Usage_octet_vector;
      semantic_domain = Domain_byte_vector;
      privacy_role = Private_witness_input;
      boundary_phase = Phase_proof_setup;
    }
  in
  let derived =
    {
      declaration_id = "model:decl:invalid:old-hash-call:derived";
      source_name = "DERIVED-KEY";
      compact_name = "derived_key";
      spelling = spelling "01 DERIVED-KEY OCTET-VECTOR LENGTH 32.";
      canonical_pic = Some "PIC X(32)";
      canonical_usage = Usage_octet_vector;
      semantic_domain = Domain_byte_vector;
      privacy_role = Local_scratch;
      boundary_phase = Phase_source_only;
    }
  in
  {
    program_id = "model:program:invalid:old-hash-call";
    contract_name = "INVALID-OLD-HASH-CALL";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ domain; secret; derived ];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_witness_using_program () =
  let failure =
    {
      failure_id = "model:failure:midnight:witness-using";
      phase = Phase_compile;
      diagnostic_code = "MIDNIGHT-WITNESS-002";
      source_construct = "CALL \"GET-LOCAL-WITNESS\" USING SECRET-KEY";
      private_data_must_be_redacted = true;
    }
  in
  let secret =
    {
      declaration_id = "model:decl:invalid:witness-using:secret";
      source_name = "SECRET-KEY";
      compact_name = "secret_key";
      spelling = spelling "01 SECRET-KEY OCTET-VECTOR LENGTH 32.";
      canonical_pic = Some "PIC X(32)";
      canonical_usage = Usage_octet_vector;
      semantic_domain = Domain_byte_vector;
      privacy_role = Private_witness_input;
      boundary_phase = Phase_proof_setup;
    }
  in
  {
    program_id = "model:program:invalid:witness-using";
    contract_name = "INVALID-WITNESS-USING";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ secret ];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_reversed_disclosure_program () =
  let failure =
    {
      failure_id = "model:failure:midnight:reversed-disclosure";
      phase = Phase_compile;
      diagnostic_code = "CABOL-DISCLOSURE-DIRECTION";
      source_construct = "DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE";
      private_data_must_be_redacted = false;
    }
  in
  {
    program_id = "model:program:invalid:reversed-disclosure";
    contract_name = "INVALID-REVERSED-DISCLOSURE";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_duplicate_entry_point_program () =
  let failure =
    {
      failure_id = "model:failure:invalid:duplicate-entry-point";
      phase = Phase_compile;
      diagnostic_code = "TARGET015";
      source_construct = "ENTRY-POINT RUN";
      private_data_must_be_redacted = false;
    }
  in
  {
    program_id = "model:program:invalid:duplicate-entry-point";
    contract_name = "INVALID-DUPLICATE-ENTRY-POINT";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let invalid_duplicate_entry_argument_program () =
  let passing_message =
    {
      declaration_id = "model:decl:invalid:duplicate-entry-argument:message";
      source_name = "PASSING-MESSAGE";
      compact_name = "passing_message";
      spelling = spelling "05 PASSING-MESSAGE PIC X(64).";
      canonical_pic = Some "PIC X(64)";
      canonical_usage = Usage_display;
      semantic_domain = Domain_bytes;
      privacy_role = Public_entry_input;
      boundary_phase = Phase_input_adapter;
    }
  in
  let failure =
    {
      failure_id = "model:failure:invalid:duplicate-entry-argument";
      phase = Phase_compile;
      diagnostic_code = "TARGET017";
      source_construct =
        "ENTRY-POINT RUN USING PASSING-MESSAGE PASSING-MESSAGE";
      private_data_must_be_redacted = false;
    }
  in
  {
    program_id = "model:program:invalid:duplicate-entry-argument";
    contract_name = "INVALID-DUPLICATE-ENTRY-ARGUMENT";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ passing_message ];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let overwide_message_declaration =
  {
    declaration_id = "model:decl:midnight:message";
    source_name = "PASSING-MESSAGE";
    compact_name = "passing_message";
    spelling = spelling "05 PASSING-MESSAGE PIC X(64).";
    canonical_pic = Some "PIC X(64)";
    canonical_usage = Usage_display;
    semantic_domain = Domain_bytes;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let overwide_boundary_scenario () =
  let failure =
    {
      failure_id = "model:failure:midnight:overwide-message";
      phase = Phase_input_adapter;
      diagnostic_code = "MIDNIGHT-SIZE-001";
      source_construct = "ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE";
      private_data_must_be_redacted = false;
    }
  in
  let value =
    Scenario_bytes_hex
      {
        value_id = "model:value:midnight:overwide-message";
        bytes_hex =
          String.concat "" (List.init 65 (fun _index -> "41"));
        semantic_domain = Domain_bytes;
        private_payload = false;
      }
  in
  {
    scenario_id = "model:scenario:midnight:overwide-message";
    scenario_name = "oversized-post-input-fails-locally";
    entry_point = "post_message";
    boundary =
      Boundary_entry_arguments
        {
          abi_fixture_name = "privacy-bulletin-board";
          entry_name = "POST-MESSAGE";
        };
    inputs =
      [
        {
          input_id = "model:input:midnight:overwide-message";
          compact_name = "passing_message";
          value;
          declaration = overwide_message_declaration;
        };
      ];
    expected_outcome = Expect_failure failure;
  }

let overwide_ledger_snapshot_declaration =
  {
    declaration_id = "model:decl:midnight:ledger-author";
    source_name = "AUTHOR-PUBLIC-KEY";
    compact_name = "author_public_key";
    spelling = spelling "05 AUTHOR-PUBLIC-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let overwide_ledger_snapshot_scenario () =
  let failure =
    {
      failure_id = "model:failure:midnight:overwide-ledger-snapshot";
      phase = Phase_input_adapter;
      diagnostic_code = "MIDNIGHT-SIZE-001";
      source_construct = "LEDGER-SNAPSHOT AUTHOR-PUBLIC-KEY";
      private_data_must_be_redacted = false;
    }
  in
  let value =
    Scenario_bytes_hex
      {
        value_id = "model:value:midnight:overwide-ledger-snapshot";
        bytes_hex = String.concat "" (List.init 33 (fun _index -> "42"));
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  {
    scenario_id = "model:scenario:midnight:overwide-ledger-snapshot";
    scenario_name = "oversized-ledger-snapshot-fails-locally";
    entry_point = "clear_message";
    boundary =
      Boundary_ledger_snapshots
        {
          abi_fixture_name = "privacy-bulletin-board";
          entry_name = "CLEAR-MESSAGE";
        };
    inputs =
      [
        {
          input_id = "model:input:midnight:overwide-ledger-snapshot";
          compact_name = "author_public_key";
          value;
          declaration = overwide_ledger_snapshot_declaration;
        };
      ];
    expected_outcome = Expect_failure failure;
  }

let overwide_witness_return_declaration =
  {
    declaration_id = "model:decl:midnight:witness-secret";
    source_name = "SECRET-KEY";
    compact_name = "secret_key";
    spelling = spelling "05 SECRET-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Private_witness_input;
    boundary_phase = Phase_proof_setup;
  }

let overwide_witness_return_scenario () =
  let failure =
    {
      failure_id = "model:failure:midnight:overwide-witness-return";
      phase = Phase_proof_setup;
      diagnostic_code = "MIDNIGHT-SIZE-001";
      source_construct = "WITNESS GET-LOCAL-WITNESS RETURNS SECRET-KEY";
      private_data_must_be_redacted = true;
    }
  in
  let value =
    Scenario_bytes_hex
      {
        value_id = "model:value:midnight:overwide-witness-return";
        bytes_hex = String.concat "" (List.init 33 (fun _index -> "73"));
        semantic_domain = Domain_byte_vector;
        private_payload = true;
      }
  in
  {
    scenario_id = "model:scenario:midnight:overwide-witness-return";
    scenario_name = "oversized-witness-return-fails-before-proof";
    entry_point = "get_local_witness";
    boundary =
      Boundary_witness_return
        {
          abi_fixture_name = "privacy-bulletin-board";
          callback_name = "GET-LOCAL-WITNESS";
        };
    inputs =
      [
        {
          input_id = "model:input:midnight:overwide-witness-return";
          compact_name = "secret_key";
          value;
          declaration = overwide_witness_return_declaration;
        };
      ];
    expected_outcome = Expect_failure failure;
  }

let duplicate_boundary_entry_scenario () =
  let failure =
    {
      failure_id = "model:failure:midnight:duplicate-entry-argument";
      phase = Phase_input_adapter;
      diagnostic_code = "MIDNIGHT-INPUT-004";
      source_construct = "ENTRY-POINT RUN USING PASSING-MESSAGE twice";
      private_data_must_be_redacted = false;
    }
  in
  let value suffix char =
    Scenario_bytes_hex
      {
        value_id = "model:value:midnight:duplicate-entry:" ^ suffix;
        bytes_hex = String.concat "" (List.init 64 (fun _index -> char));
        semantic_domain = Domain_bytes;
        private_payload = false;
      }
  in
  let duplicate_message_declaration =
    {
      overwide_message_declaration with
      declaration_id = "model:decl:midnight:message:duplicate";
    }
  in
  {
    scenario_id = "model:scenario:midnight:duplicate-entry-argument";
    scenario_name = "duplicate-entry-argument-fails-locally";
    entry_point = "post_message";
    boundary =
      Boundary_entry_arguments
        {
          abi_fixture_name = "privacy-bulletin-board";
          entry_name = "POST-MESSAGE";
        };
    inputs =
      [
        {
          input_id = "model:input:midnight:duplicate-entry:first";
          compact_name = "passing_message";
          value = value "first" "41";
          declaration = overwide_message_declaration;
        };
        {
          input_id = "model:input:midnight:duplicate-entry:second";
          compact_name = "PASSING_MESSAGE";
          value = value "second" "42";
          declaration = duplicate_message_declaration;
        };
      ];
    expected_outcome = Expect_failure failure;
  }

let map_balances_declaration =
  {
    declaration_id = "model:decl:midnight:ledger-map-balances";
    source_name = "BALANCES";
    compact_name = "balances";
    spelling = spelling "05 BALANCES MAP-OF BYTESTRING TO INTEGER.";
    canonical_pic = None;
    canonical_usage = Usage_data;
    semantic_domain = Domain_map;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let duplicate_map_key_scenario () =
  let failure =
    {
      failure_id = "model:failure:midnight:duplicate-map-key";
      phase = Phase_input_adapter;
      diagnostic_code = "MIDNIGHT-INPUT-004";
      source_construct = "LEDGER-SNAPSHOT BALANCES mapEntries duplicate key";
      private_data_must_be_redacted = false;
    }
  in
  let key key_id =
    Scenario_bytes_hex
      {
        value_id = "model:value:midnight:duplicate-map:key:" ^ key_id;
        bytes_hex = String.concat "" (List.init 32 (fun _index -> "6b"));
        semantic_domain = Domain_byte_vector;
        private_payload = false;
      }
  in
  let value value_id amount =
    Scenario_integer
      {
        value_id = "model:value:midnight:duplicate-map:value:" ^ value_id;
        value = amount;
      }
  in
  {
    scenario_id = "model:scenario:midnight:duplicate-map-key";
    scenario_name = "duplicate-map-key-fails-locally";
    entry_point = "lookup_balance";
    boundary =
      Boundary_ledger_snapshots
        {
          abi_fixture_name = "ledger-map-lookup";
          entry_name = "LOOKUP-BALANCE";
        };
    inputs =
      [
        {
          input_id = "model:input:midnight:duplicate-map:balances";
          compact_name = "balances";
          declaration = map_balances_declaration;
          value =
            Scenario_map_entries
              {
                value_id = "model:value:midnight:duplicate-map:entries";
                private_payload = false;
                entries =
                  [
                    {
                      map_entry_id =
                        "model:map-entry:midnight:duplicate-map:first";
                      key = key "first";
                      value = value "first" 10;
                    };
                    {
                      map_entry_id =
                        "model:map-entry:midnight:duplicate-map:second";
                      key = key "second";
                      value = value "second" 11;
                    };
                  ];
              };
        };
      ];
    expected_outcome = Expect_failure failure;
  }

let map_boundary_replay_hex byte count =
  String.concat "" (List.init count (fun _index -> byte))

let map_boundary_replay_integer case_id entry_id value =
  Scenario_integer
    {
      value_id =
        Printf.sprintf "model:value:midnight:map-replay:%s:%s" case_id
          entry_id;
      value;
    }

let map_boundary_replay_bytes case_id entry_id byte =
  Scenario_bytes_hex
    {
      value_id =
        Printf.sprintf "model:value:midnight:map-replay:%s:%s" case_id
          entry_id;
      bytes_hex = map_boundary_replay_hex byte 32;
      semantic_domain = Domain_byte_vector;
      private_payload = false;
    }

let map_boundary_replay_field case_id entry_id byte =
  Scenario_bytes_hex
    {
      value_id =
        Printf.sprintf "model:value:midnight:map-replay:%s:%s" case_id
          entry_id;
      bytes_hex = map_boundary_replay_hex byte 1;
      semantic_domain = Domain_field;
      private_payload = false;
    }

let map_boundary_replay_entry case_id entry_id key value =
  {
    map_entry_id =
      Printf.sprintf "model:map-entry:midnight:map-replay:%s:%s" case_id
        entry_id;
    key;
    value;
  }

let generated_map_boundary_replay_cases =
  [
    {
      replay_case_id = "lookup-bytes-uint";
      replay_contract_id = "LEDGER-MAP-LOOKUP-BYTES-UINT";
      replay_map_declaration = "01 BALANCES MAP-OF BYTESTRING TO INTEGER.";
      replay_linkage_declarations = "   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.";
      replay_entry_name = "LOOKUP-BALANCE";
      replay_entry_arguments = "ACCOUNT-KEY";
      replay_return_expression = "BALANCES(ACCOUNT-KEY)";
      replay_map_source_name = "BALANCES";
      replay_map_compact_name = "balances";
      replay_entries =
        [
          map_boundary_replay_entry "lookup-bytes-uint" "selected"
            (map_boundary_replay_bytes "lookup-bytes-uint" "selected-key" "6b")
            (map_boundary_replay_integer "lookup-bytes-uint" "selected-value"
               10);
          map_boundary_replay_entry "lookup-bytes-uint" "other"
            (map_boundary_replay_bytes "lookup-bytes-uint" "other-key" "7a")
            (map_boundary_replay_integer "lookup-bytes-uint" "other-value"
               11);
        ];
      expected_key_boundary_kind = "bytes";
      expected_value_boundary_kind = "uint";
    };
    {
      replay_case_id = "lookup-uint-bytes";
      replay_contract_id = "LEDGER-MAP-LOOKUP-UINT-BYTES";
      replay_map_declaration = "01 MESSAGES MAP-OF INTEGER TO BYTESTRING.";
      replay_linkage_declarations = "   05 ACCOUNT-ID PIC 9.";
      replay_entry_name = "LOOKUP-MESSAGE";
      replay_entry_arguments = "ACCOUNT-ID";
      replay_return_expression = "MESSAGES(ACCOUNT-ID)";
      replay_map_source_name = "MESSAGES";
      replay_map_compact_name = "messages";
      replay_entries =
        [
          map_boundary_replay_entry "lookup-uint-bytes" "selected"
            (map_boundary_replay_integer "lookup-uint-bytes" "selected-key" 7)
            (map_boundary_replay_bytes "lookup-uint-bytes" "selected-value"
               "41");
          map_boundary_replay_entry "lookup-uint-bytes" "other"
            (map_boundary_replay_integer "lookup-uint-bytes" "other-key" 8)
            (map_boundary_replay_bytes "lookup-uint-bytes" "other-value" "42");
        ];
      expected_key_boundary_kind = "uint";
      expected_value_boundary_kind = "bytes";
    };
    {
      replay_case_id = "lookup-field-key-uint";
      replay_contract_id = "LEDGER-MAP-LOOKUP-FIELD-KEY";
      replay_map_declaration = "01 FIELD-BALANCES MAP-OF DATA TO INTEGER.";
      replay_linkage_declarations =
        "   05 ACCOUNT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X.";
      replay_entry_name = "LOOKUP-FIELD-BALANCE";
      replay_entry_arguments = "ACCOUNT-FIELD";
      replay_return_expression = "FIELD-BALANCES(ACCOUNT-FIELD)";
      replay_map_source_name = "FIELD-BALANCES";
      replay_map_compact_name = "field_balances";
      replay_entries =
        [
          map_boundary_replay_entry "lookup-field-key-uint" "selected"
            (map_boundary_replay_field "lookup-field-key-uint" "selected-key"
               "0a")
            (map_boundary_replay_integer "lookup-field-key-uint"
               "selected-value" 10);
          map_boundary_replay_entry "lookup-field-key-uint" "other"
            (map_boundary_replay_field "lookup-field-key-uint" "other-key"
               "0b")
            (map_boundary_replay_integer "lookup-field-key-uint" "other-value"
               11);
        ];
      expected_key_boundary_kind = "field";
      expected_value_boundary_kind = "uint";
    };
    {
      replay_case_id = "lookup-bytes-field-value";
      replay_contract_id = "LEDGER-MAP-LOOKUP-FIELD-VALUE";
      replay_map_declaration = "01 FIELD-BY-KEY MAP-OF BYTESTRING TO DATA.";
      replay_linkage_declarations = "   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.";
      replay_entry_name = "LOOKUP-FIELD";
      replay_entry_arguments = "ACCOUNT-KEY";
      replay_return_expression = "FIELD-BY-KEY(ACCOUNT-KEY)";
      replay_map_source_name = "FIELD-BY-KEY";
      replay_map_compact_name = "field_by_key";
      replay_entries =
        [
          map_boundary_replay_entry "lookup-bytes-field-value" "selected"
            (map_boundary_replay_bytes "lookup-bytes-field-value"
               "selected-key" "6b")
            (map_boundary_replay_field "lookup-bytes-field-value"
               "selected-value" "0c");
          map_boundary_replay_entry "lookup-bytes-field-value" "other"
            (map_boundary_replay_bytes "lookup-bytes-field-value" "other-key"
               "7a")
            (map_boundary_replay_field "lookup-bytes-field-value" "other-value"
               "0d");
        ];
      expected_key_boundary_kind = "bytes";
      expected_value_boundary_kind = "field";
    };
  ]

let map_write_output_semantics_promoted_status =
  "promoted-map-output-insert-v1"

let map_write_output_semantics_blocked_status =
  "blocked-map-output-semantics-not-lowered"

let map_write_output_policy_promoted =
  "accept-structured-map-insert-outputs-v1"

let map_write_output_policy_blocked =
  "structured-event-contract-blocked-before-map-output-promotion"

let map_write_output_semantics_status case =
  if case.expected_read_modify then map_write_output_semantics_blocked_status
  else map_write_output_semantics_promoted_status

let map_write_output_policy case =
  if case.expected_read_modify then map_write_output_policy_blocked
  else map_write_output_policy_promoted

let map_write_payload_shape_for_boundary = function
  | "bytes" -> "bytesHex"
  | "uint" | "field" -> "integer"
  | _ -> "<invalid>"

let map_write_domain_for_boundary = function
  | "bytes" -> Some Domain_byte_vector
  | "uint" -> Some Domain_integer
  | "field" -> Some Domain_field
  | _ -> None

let map_write_proof_output_case ?expected_operator ~case_id ~contract_id
    ~map_declaration ~linkage_declarations ~entry_arguments ~source_statement
    ~expected_operation ~expected_source_operation ~expected_semantics
    ~expected_read_modify ~expected_key_boundary_kind
    ~expected_value_boundary_kind () =
  {
    case_model_id =
      "model:map-write-proof-output:midnight:" ^ case_id;
    case_id;
    contract_id;
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    map_declaration;
    linkage_declarations;
    entry_name = "RUN";
    entry_arguments;
    source_statement;
    expected_operation;
    expected_source_operation;
    expected_semantics;
    expected_read_modify;
    expected_operator;
    expected_output_semantics_status =
      (if expected_read_modify then map_write_output_semantics_blocked_status
       else map_write_output_semantics_promoted_status);
    expected_output_policy =
      (if expected_read_modify then map_write_output_policy_blocked
       else map_write_output_policy_promoted);
    expected_key_domain =
      Option.value
        (map_write_domain_for_boundary expected_key_boundary_kind)
        ~default:Domain_invalid_profile;
    expected_key_boundary_kind;
    expected_key_payload_shape =
      map_write_payload_shape_for_boundary expected_key_boundary_kind;
    expected_value_domain =
      Option.value
        (map_write_domain_for_boundary expected_value_boundary_kind)
        ~default:Domain_invalid_profile;
    expected_value_boundary_kind;
    expected_value_payload_shape =
      map_write_payload_shape_for_boundary expected_value_boundary_kind;
    private_data_must_be_redacted = true;
  }

let generated_map_write_proof_output_cases =
  [
    map_write_proof_output_case ~case_id:"assign"
      ~contract_id:"MAP-LEDGER-WRITE"
      ~map_declaration:"01 BALANCES MAP-OF BYTESTRING TO INTEGER."
      ~linkage_declarations:"   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32."
      ~entry_arguments:"ACCOUNT-KEY"
      ~source_statement:"MOVE 1 TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE."
      ~expected_operation:"insert" ~expected_source_operation:"assign"
      ~expected_semantics:"insert" ~expected_read_modify:false
      ~expected_key_boundary_kind:"bytes"
      ~expected_value_boundary_kind:"uint" ();
    map_write_proof_output_case ~case_id:"add"
      ~contract_id:"MAP-LEDGER-WRITE-ADD"
      ~map_declaration:"01 BALANCES MAP-OF BYTESTRING TO INTEGER."
      ~linkage_declarations:"   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32."
      ~entry_arguments:"ACCOUNT-KEY"
      ~source_statement:"ADD 1 TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE."
      ~expected_operation:"add" ~expected_source_operation:"add"
      ~expected_semantics:"read-modify-write" ~expected_read_modify:true
      ~expected_operator:"+" ~expected_key_boundary_kind:"bytes"
      ~expected_value_boundary_kind:"uint" ();
    map_write_proof_output_case ~case_id:"subtract"
      ~contract_id:"MAP-LEDGER-WRITE-SUBTRACT"
      ~map_declaration:"01 BALANCES MAP-OF BYTESTRING TO INTEGER."
      ~linkage_declarations:"   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32."
      ~entry_arguments:"ACCOUNT-KEY"
      ~source_statement:
        "SUBTRACT 1 FROM BALANCES(ACCOUNT-KEY) WITH DISCLOSURE."
      ~expected_operation:"subtract" ~expected_source_operation:"subtract"
      ~expected_semantics:"read-modify-write" ~expected_read_modify:true
      ~expected_operator:"-" ~expected_key_boundary_kind:"bytes"
      ~expected_value_boundary_kind:"uint" ();
    map_write_proof_output_case ~case_id:"add-uint-key-uint-value"
      ~contract_id:"MAP-LEDGER-WRITE-ADD-UINT-KEY"
      ~map_declaration:"01 COUNTS MAP-OF INTEGER TO INTEGER."
      ~linkage_declarations:"   05 ACCOUNT-ID PIC 9."
      ~entry_arguments:"ACCOUNT-ID"
      ~source_statement:"ADD 2 TO COUNTS(ACCOUNT-ID) WITH DISCLOSURE."
      ~expected_operation:"add" ~expected_source_operation:"add"
      ~expected_semantics:"read-modify-write" ~expected_read_modify:true
      ~expected_operator:"+" ~expected_key_boundary_kind:"uint"
      ~expected_value_boundary_kind:"uint" ();
    map_write_proof_output_case ~case_id:"subtract-field-key-uint-value"
      ~contract_id:"MAP-LEDGER-WRITE-SUBTRACT-FIELD-KEY"
      ~map_declaration:"01 FIELD-COUNTS MAP-OF DATA TO INTEGER."
      ~linkage_declarations:
        "   05 ACCOUNT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      ~entry_arguments:"ACCOUNT-FIELD"
      ~source_statement:
        "SUBTRACT 3 FROM FIELD-COUNTS(ACCOUNT-FIELD) WITH DISCLOSURE."
      ~expected_operation:"subtract" ~expected_source_operation:"subtract"
      ~expected_semantics:"read-modify-write" ~expected_read_modify:true
      ~expected_operator:"-" ~expected_key_boundary_kind:"field"
      ~expected_value_boundary_kind:"uint" ();
    map_write_proof_output_case ~case_id:"assign-uint-key-bytes-value"
      ~contract_id:"MAP-LEDGER-WRITE-UINT-BYTES"
      ~map_declaration:"01 MESSAGES MAP-OF INTEGER TO BYTESTRING."
      ~linkage_declarations:
        "   05 ACCOUNT-ID PIC 9.\n\
        \   05 PASSING-BYTES OCTET-VECTOR LENGTH 32."
      ~entry_arguments:"ACCOUNT-ID PASSING-BYTES"
      ~source_statement:
        "MOVE PASSING-BYTES TO MESSAGES(ACCOUNT-ID) WITH DISCLOSURE."
      ~expected_operation:"insert" ~expected_source_operation:"assign"
      ~expected_semantics:"insert" ~expected_read_modify:false
      ~expected_key_boundary_kind:"uint"
      ~expected_value_boundary_kind:"bytes" ();
    map_write_proof_output_case ~case_id:"assign-field-key-uint-value"
      ~contract_id:"MAP-LEDGER-WRITE-FIELD-KEY"
      ~map_declaration:"01 FIELD-BALANCES MAP-OF DATA TO INTEGER."
      ~linkage_declarations:
        "   05 ACCOUNT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      ~entry_arguments:"ACCOUNT-FIELD"
      ~source_statement:
        "MOVE 9 TO FIELD-BALANCES(ACCOUNT-FIELD) WITH DISCLOSURE."
      ~expected_operation:"insert" ~expected_source_operation:"assign"
      ~expected_semantics:"insert" ~expected_read_modify:false
      ~expected_key_boundary_kind:"field"
      ~expected_value_boundary_kind:"uint" ();
    map_write_proof_output_case ~case_id:"assign-bytes-key-field-value"
      ~contract_id:"MAP-LEDGER-WRITE-FIELD-VALUE"
      ~map_declaration:"01 FIELD-BY-KEY MAP-OF BYTESTRING TO DATA."
      ~linkage_declarations:
        "   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\n\
        \   05 PASSING-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      ~entry_arguments:"ACCOUNT-KEY PASSING-FIELD"
      ~source_statement:
        "MOVE PASSING-FIELD TO FIELD-BY-KEY(ACCOUNT-KEY) WITH DISCLOSURE."
      ~expected_operation:"insert" ~expected_source_operation:"assign"
      ~expected_semantics:"insert" ~expected_read_modify:false
      ~expected_key_boundary_kind:"bytes"
      ~expected_value_boundary_kind:"field" ();
  ]

let generated_map_insert_proof_output_case =
  match
    List.find_opt
      (fun map_case -> String.equal map_case.case_id "assign")
      generated_map_write_proof_output_cases
  with
  | Some map_case -> map_case
  | None -> failwith "generated map insert assignment case is not registered"

let map_insert_account_key_declaration =
  {
    declaration_id =
      "model:decl:midnight:map-write-proof-output:assign:account-key";
    source_name = "ACCOUNT-KEY";
    compact_name = "account_key";
    spelling = spelling "05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.";
    canonical_pic = Some "PIC X(32)";
    canonical_usage = Usage_octet_vector;
    semantic_domain = Domain_byte_vector;
    privacy_role = Public_entry_input;
    boundary_phase = Phase_input_adapter;
  }

let map_insert_account_key_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

(* MZK-P R10 P1: abstract ledger-map state threaded through generated
   map_set/map_get sequences. Keys and values are boundary payloads in
   the owning proof-output case's shapes: bytes keys/values are
   lowercase hex, uint/field keys/values are canonical decimal text
   (no leading zeros, no sign, no whitespace). Key normalization
   matches the producer's fingerprint convention (lowercase hex for
   bytes; trimmed text otherwise). A get of a never-set key yields
   [Map_state_miss] and leaves the state unchanged (absent/no-op);
   read-modify output promotion itself stays blocked upstream
   (blocked-map-output-semantics-not-lowered, MZK-K-adjacent). *)

type map_state_operation =
  | Map_state_set of { operation_key : string; operation_value : string }
  | Map_state_get of { operation_key : string }

type map_state = { map_state_entries : (string * string) list }

type map_state_get_outcome = Map_state_hit of string | Map_state_miss

let map_state_empty = { map_state_entries = [] }

let map_state_normalize_key ~key_kind key =
  if String.equal key_kind "bytes" then String.lowercase_ascii key
  else String.trim key

let map_state_set ~key_kind state key value =
  let normalized = map_state_normalize_key ~key_kind key in
  {
    map_state_entries =
      (normalized, value)
      :: List.filter
           (fun (entry_key, _entry_value) ->
             not (String.equal entry_key normalized))
           state.map_state_entries;
  }

let map_state_get ~key_kind state key =
  List.assoc_opt (map_state_normalize_key ~key_kind key) state.map_state_entries

let map_state_run ~key_kind state operations =
  let rec loop state outcomes = function
    | [] -> (state, List.rev outcomes)
    | Map_state_set { operation_key; operation_value } :: rest ->
        loop
          (map_state_set ~key_kind state operation_key operation_value)
          outcomes rest
    | Map_state_get { operation_key } :: rest ->
        let outcome =
          match map_state_get ~key_kind state operation_key with
          | Some value -> Map_state_hit value
          | None -> Map_state_miss
        in
        loop state ((operation_key, outcome) :: outcomes) rest
  in
  loop state [] operations

let map_state_stream_hex_byte seed index position =
  let mixed = (seed * 31) + (index * 131) + (position * 17) + 7 in
  Printf.sprintf "%02x" (Int.abs mixed mod 256)

(* 32-byte generated keys. The "cab0" prefix keeps every generated key
   clear of the replay builder's fixed extra keys (all-"7f"/all-"8f");
   the index is folded into every byte so distinct indices always give
   distinct keys. *)
let map_state_key_at ~seed ~key_kind index =
  match key_kind with
  | "bytes" ->
      "cab0"
      ^ String.concat ""
          (List.init 30 (fun position ->
               map_state_stream_hex_byte seed index (position + 1)))
  | "uint" | "field" ->
      string_of_int (1000 + (Int.abs ((seed * 131) + (index * 7919)) mod 900000))
  | kind -> invalid_arg ("map_state_key_at: unsupported key kind " ^ kind)

let map_state_value_at ~seed ~value_kind index =
  match value_kind with
  | "bytes" ->
      "d00d"
      ^ String.concat ""
          (List.init 30 (fun position ->
               map_state_stream_hex_byte (seed + 1) index (position + 101)))
  | "uint" | "field" ->
      string_of_int (7000 + (Int.abs ((seed * 17) + (index * 104729)) mod 900000))
  | kind -> invalid_arg ("map_state_value_at: unsupported value kind " ^ kind)

let map_state_key_stream ~seed ~key_kind ~count =
  List.init count (fun index -> map_state_key_at ~seed ~key_kind index)

let map_state_value_stream ~seed ~value_kind ~count =
  List.init count (fun index -> map_state_value_at ~seed ~value_kind index)

(* Deterministic 7-op sequence per (seed, iteration): miss-then-set
   (get before its set), read-after-write, overwrite, and a second
   never-set miss. Stream indices stride by iteration so every
   iteration exercises fresh keys/values. *)
let map_state_sequence_for_case ~seed ~iteration map_case =
  let key_kind = map_case.expected_key_boundary_kind in
  let value_kind = map_case.expected_value_boundary_kind in
  let base = iteration * 4 in
  let key offset = map_state_key_at ~seed ~key_kind (base + offset) in
  let value offset = map_state_value_at ~seed ~value_kind (base + offset) in
  let first_key = key 0 in
  let second_key = key 1 in
  let missing_key = key 2 in
  [
    Map_state_get { operation_key = first_key };
    Map_state_set { operation_key = first_key; operation_value = value 0 };
    Map_state_get { operation_key = first_key };
    Map_state_set { operation_key = second_key; operation_value = value 1 };
    Map_state_set { operation_key = first_key; operation_value = value 2 };
    Map_state_get { operation_key = first_key };
    Map_state_get { operation_key = missing_key };
  ]

let map_state_operation_is_get = function
  | Map_state_get _ -> true
  | Map_state_set _ -> false

(* Independent re-derivation over normalized keys: the validator walks
   the operations with its own assoc fold (no map_state_run sharing
   beyond the pinned normalization) and reports any divergence. *)
let validate_map_state_trace ~trace_id ~key_kind operations outcomes =
  let gets =
    List.filter_map
      (function
        | Map_state_get { operation_key } -> Some operation_key
        | Map_state_set _ -> None)
      operations
  in
  let arity =
    if List.length gets = List.length outcomes then []
    else
      [
        violation ~owner:trace_id
          ~code:"CABOL-MODEL-MAP-STATE-ARITY"
          ~message:
            "map-state trace must record exactly one outcome per get operation";
      ]
  in
  let expected =
    let _, expected =
      List.fold_left
        (fun (entries, expected) operation ->
          match operation with
          | Map_state_set { operation_key; operation_value } ->
              let normalized =
                map_state_normalize_key ~key_kind operation_key
              in
              ( (normalized, operation_value)
                :: List.remove_assoc normalized entries,
                expected )
          | Map_state_get { operation_key } ->
              let normalized =
                map_state_normalize_key ~key_kind operation_key
              in
              let outcome =
                match List.assoc_opt normalized entries with
                | Some value -> Map_state_hit value
                | None -> Map_state_miss
              in
              (entries, (operation_key, outcome) :: expected))
        ([], []) operations
    in
    List.rev expected
  in
  let paired =
    match
      (if List.length outcomes = List.length expected then
         List.combine outcomes expected
         |> List.find_opt (fun ((key, outcome), (expected_key, expected_outcome)) ->
                (not (String.equal key expected_key))
                || outcome <> expected_outcome)
       else None)
    with
    | None -> []
    | Some ((key, outcome), (_expected_key, expected_outcome)) ->
        let describe = function
          | Map_state_hit value -> "hit:" ^ value
          | Map_state_miss -> "miss"
        in
        [
          violation ~owner:trace_id
            ~code:"CABOL-MODEL-MAP-STATE-DIVERGENCE"
            ~message:
              (Printf.sprintf
                 "map-state trace diverges at key %s: observed %s, re-derived %s"
                 key (describe outcome) (describe expected_outcome));
        ]
  in
  arity @ paired

let map_insert_entry_argument_input () =
  {
    input_id =
      "model:input:midnight:map-write-proof-output:assign:account-key";
    compact_name = "account_key";
    declaration = map_insert_account_key_declaration;
    value =
      Scenario_bytes_hex
        {
          value_id =
            "model:value:midnight:map-write-proof-output:assign:account-key";
          bytes_hex = map_insert_account_key_hex;
          semantic_domain = Domain_byte_vector;
          private_payload = false;
        };
  }

let generated_map_insert_replay_scenario () =
  let map_case = generated_map_insert_proof_output_case in
  {
    scenario_id =
      "model:scenario:midnight:map-write-proof-output:assign:entry-arguments";
    scenario_name = "verified-map-insert-success";
    entry_point = "run";
    boundary =
      Boundary_entry_arguments
        {
          abi_fixture_name = "generated-map-write-proof-output:assign";
          entry_name = map_case.entry_name;
        };
    inputs = [ map_insert_entry_argument_input () ];
    expected_outcome =
      Expect_success
        {
          outcome_id =
            "model:outcome:midnight:map-write-proof-output:assign:scenario";
          return_value = None;
          ledger_writes = [ "balances[account_key] = 1" ];
        };
  }

let map_boundary_replay_declaration replay_case =
  {
    declaration_id =
      "model:decl:midnight:map-replay:" ^ replay_case.replay_case_id;
    source_name = replay_case.replay_map_source_name;
    compact_name = replay_case.replay_map_compact_name;
    spelling = spelling replay_case.replay_map_declaration;
    canonical_pic = None;
    canonical_usage = Usage_data;
    semantic_domain = Domain_map;
    privacy_role = Public_ledger_snapshot;
    boundary_phase = Phase_input_adapter;
  }

let map_boundary_replay_input ?entries replay_case =
  let entries = Option.value entries ~default:replay_case.replay_entries in
  {
    input_id = "model:input:midnight:map-replay:" ^ replay_case.replay_case_id;
    compact_name = replay_case.replay_map_compact_name;
    declaration = map_boundary_replay_declaration replay_case;
    value =
      Scenario_map_entries
        {
          value_id =
            "model:value:midnight:map-replay:" ^ replay_case.replay_case_id
            ^ ":entries";
          private_payload = false;
          entries;
        };
  }

let map_boundary_replay_scenario ?expected_outcome replay_case input =
  let expected_outcome =
    Option.value expected_outcome
      ~default:
        (Expect_success
           {
             outcome_id =
               "model:outcome:midnight:map-replay:"
               ^ replay_case.replay_case_id;
             return_value = None;
             ledger_writes = [];
           })
  in
  {
    scenario_id =
      "model:scenario:midnight:map-replay:" ^ replay_case.replay_case_id;
    scenario_name = "map-boundary-replay-" ^ replay_case.replay_case_id;
    entry_point = replay_case.replay_entry_name;
    boundary =
      Boundary_ledger_snapshots
        {
          abi_fixture_name =
            "generated-map-boundary-replay:" ^ replay_case.replay_case_id;
          entry_name = replay_case.replay_entry_name;
        };
    inputs = [ input ];
    expected_outcome;
  }

let validate_map_boundary_replay_case replay_case =
  let owner =
    "model:map-boundary-replay-case:" ^ replay_case.replay_case_id
  in
  let nonempty field_name value =
    if String.trim value <> "" then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-REPLAY-FIELD"
          ~message:
            (Printf.sprintf
               "generated map-boundary replay case must set %s" field_name);
      ]
  in
  let boundary_kind field_name value =
    if List.mem value [ "bytes"; "uint"; "field" ] then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-REPLAY-BOUNDARY-KIND"
          ~message:
            (Printf.sprintf
               "generated map-boundary replay case %s must be bytes, uint, or field"
               field_name);
      ]
  in
  let map_declaration =
    let normalized =
      String.uppercase_ascii replay_case.replay_map_declaration
    in
    if
      contains_text "MAP-OF" normalized
      && contains_text
           (String.uppercase_ascii replay_case.replay_map_source_name)
           normalized
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-REPLAY-DECLARATION"
          ~message:
            "generated map-boundary replay case must own a MAP-OF declaration \
             for its source name";
      ]
  in
  let entry_count =
    if List.length replay_case.replay_entries = 2 then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-REPLAY-ENTRY-COUNT"
          ~message:
            "generated map-boundary replay case must carry the canonical \
             selected/other two-entry snapshot";
      ]
  in
  let scenario =
    map_boundary_replay_scenario replay_case
      (map_boundary_replay_input replay_case)
  in
  nonempty "replay_case_id" replay_case.replay_case_id
  @ nonempty "replay_contract_id" replay_case.replay_contract_id
  @ nonempty "replay_linkage_declarations"
      replay_case.replay_linkage_declarations
  @ nonempty "replay_entry_name" replay_case.replay_entry_name
  @ nonempty "replay_entry_arguments" replay_case.replay_entry_arguments
  @ nonempty "replay_return_expression" replay_case.replay_return_expression
  @ nonempty "replay_map_source_name" replay_case.replay_map_source_name
  @ nonempty "replay_map_compact_name" replay_case.replay_map_compact_name
  @ boundary_kind "expected_key_boundary_kind"
      replay_case.expected_key_boundary_kind
  @ boundary_kind "expected_value_boundary_kind"
      replay_case.expected_value_boundary_kind
  @ map_declaration @ entry_count @ validate_scenario scenario

let validate_map_write_proof_output_case map_case =
  let owner = map_case.case_model_id in
  let nonempty field_name value =
    if String.trim value <> "" then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-FIELD"
          ~message:
            (Printf.sprintf
               "generated map-write proof-output case must set %s" field_name);
      ]
  in
  let target =
    if map_case.target = Midnight_zkir_v1 then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-TARGET"
          ~message:
            "generated map-write proof-output cases must target \
             MIDNIGHT-ZKIR-V1";
      ]
  in
  let backend =
    if map_case.backend_mode = Official_direct_zkir then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-BACKEND"
          ~message:
            "generated map-write proof-output cases must use \
             official-direct-zkir";
      ]
  in
  let model_id =
    let expected = "model:map-write-proof-output:midnight:" ^ map_case.case_id in
    if String.equal map_case.case_model_id expected then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-ID"
          ~message:
            "generated map-write proof-output case model ID must derive from \
             its stable case ID";
      ]
  in
  let map_declaration =
    let normalized = String.uppercase_ascii map_case.map_declaration in
    if contains_text "MAP-OF" normalized then []
    else
      [
        violation ~owner
          ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-DECLARATION"
          ~message:
            "generated map-write proof-output case must own a MAP-OF \
             declaration";
      ]
  in
  let boundary_kind field_name value =
    if List.mem value [ "bytes"; "uint"; "field" ] then []
    else
      [
        violation ~owner
          ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-BOUNDARY"
          ~message:
            (Printf.sprintf
               "generated map-write proof-output case %s must be bytes, uint, \
                or field"
               field_name);
      ]
  in
  let boundary_domain field_name boundary_kind actual_domain =
    match map_write_domain_for_boundary boundary_kind with
    | Some expected when expected = actual_domain -> []
    | Some expected ->
        [
          violation ~owner
            ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-DOMAIN"
            ~message:
              (Printf.sprintf
                 "generated map-write proof-output case %s domain must be %s"
                 field_name (semantic_domain_name expected));
        ]
    | None -> []
  in
  let payload_shape field_name boundary_kind actual_shape =
    let expected = map_write_payload_shape_for_boundary boundary_kind in
    if String.equal actual_shape expected then []
    else
      [
        violation ~owner
          ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-PAYLOAD-SHAPE"
          ~message:
            (Printf.sprintf
               "generated map-write proof-output case %s payload shape must be \
                %s"
               field_name expected);
      ]
  in
  let operation =
    match
      ( map_case.expected_operation,
        map_case.expected_source_operation,
        map_case.expected_semantics,
        map_case.expected_read_modify,
        map_case.expected_operator )
    with
    | "insert", "assign", "insert", false, None -> []
    | "add", "add", "read-modify-write", true, Some "+" -> []
    | "subtract", "subtract", "read-modify-write", true, Some "-" -> []
    | _ ->
        [
          violation ~owner
            ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-OPERATION"
            ~message:
              "generated map-write proof-output operation/read-modify metadata \
               is inconsistent";
        ]
  in
  let policy =
    if
      String.equal map_case.expected_output_semantics_status
        (map_write_output_semantics_status map_case)
      && String.equal map_case.expected_output_policy
           (map_write_output_policy map_case)
    then []
    else
      [
        violation ~owner ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-POLICY"
          ~message:
            "generated map-write proof-output policy must match read-modify \
             promotion status";
      ]
  in
  let disclosure =
    let normalized = String.uppercase_ascii map_case.source_statement in
    if contains_text "WITH DISCLOSURE" normalized then []
    else
      [
        violation ~owner
          ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-DISCLOSURE"
          ~message:
            "generated map-write proof-output source must be an explicit \
             disclosure write";
      ]
  in
  let redaction =
    if map_case.private_data_must_be_redacted then []
    else
      [
        violation ~owner
          ~code:"CABOL-MODEL-MAP-WRITE-PROOF-OUTPUT-REDACTION"
          ~message:
            "generated map-write proof-output cases must require payload \
             redaction";
      ]
  in
  nonempty "case_id" map_case.case_id
  @ nonempty "contract_id" map_case.contract_id
  @ nonempty "entry_name" map_case.entry_name
  @ nonempty "entry_arguments" map_case.entry_arguments
  @ nonempty "source_statement" map_case.source_statement
  @ nonempty "expected_operation" map_case.expected_operation
  @ nonempty "expected_source_operation" map_case.expected_source_operation
  @ nonempty "expected_semantics" map_case.expected_semantics
  @ nonempty "expected_output_semantics_status"
      map_case.expected_output_semantics_status
  @ nonempty "expected_output_policy" map_case.expected_output_policy
  @ target @ backend @ model_id @ map_declaration
  @ boundary_kind "expected_key_boundary_kind"
      map_case.expected_key_boundary_kind
  @ boundary_kind "expected_value_boundary_kind"
      map_case.expected_value_boundary_kind
  @ boundary_domain "key" map_case.expected_key_boundary_kind
      map_case.expected_key_domain
  @ boundary_domain "value" map_case.expected_value_boundary_kind
      map_case.expected_value_domain
  @ payload_shape "key" map_case.expected_key_boundary_kind
      map_case.expected_key_payload_shape
  @ payload_shape "value" map_case.expected_value_boundary_kind
      map_case.expected_value_payload_shape
  @ operation @ policy @ disclosure @ redaction

let invalid_mixed_zk_storage_sugar_fixture_program () =
  let failure =
    {
      failure_id = "model:failure:midnight:mixed-zk-storage-sugar";
      phase = Phase_compile;
      diagnostic_code = "MIDNIGHT-TYPE-004";
      source_construct =
        "OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT";
      private_data_must_be_redacted = true;
    }
  in
  let bad_bytes =
    {
      declaration_id = "model:decl:invalid:mixed-zk-storage-sugar:bytes";
      source_name = "BAD-BYTES";
      compact_name = "bad_bytes";
      spelling =
        spelling "01 BAD-BYTES OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.";
      canonical_pic = None;
      canonical_usage = Usage_display;
      semantic_domain = Domain_invalid_profile;
      privacy_role = Invalid_profile_fixture;
      boundary_phase = Phase_compile;
    }
  in
  let bad_scalar =
    {
      declaration_id = "model:decl:invalid:mixed-zk-storage-sugar:scalar";
      source_name = "BAD-SCALAR";
      compact_name = "bad_scalar";
      spelling = spelling "01 BAD-SCALAR ZK-FIELD-ELEMENT USAGE IS OCTET-VECTOR.";
      canonical_pic = None;
      canonical_usage = Usage_display;
      semantic_domain = Domain_invalid_profile;
      privacy_role = Invalid_profile_fixture;
      boundary_phase = Phase_compile;
    }
  in
  {
    program_id = "model:program:invalid:mixed-zk-storage-sugar";
    contract_name = "INVALID-MIXED-ZK-STORAGE-SUGAR";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ bad_bytes; bad_scalar ];
    entry_points = [];
    scenarios = [];
    expected_outcome = Expect_failure failure;
  }

let malformed_direct_emitter_case_name = function
  | Malformed_duplicate_wire_id -> "duplicate-wire-id"
  | Malformed_duplicate_instruction_id -> "duplicate-instruction-id"
  | Malformed_duplicate_output_wire -> "duplicate-output-wire"
  | Malformed_unresolved_instruction_wire -> "unresolved-instruction-wire"
  | Malformed_unbound_input_wire -> "unbound-input-wire"
  | Malformed_public_input_wire_unresolved -> "public-input-wire-unresolved"
  | Malformed_public_input_role_mismatch -> "public-input-role-mismatch"
  | Malformed_ledger_read_wire_unresolved -> "ledger-read-wire-unresolved"
  | Malformed_ledger_write_wire_unresolved -> "ledger-write-wire-unresolved"
  | Malformed_witness_callback_argument_wire_unresolved ->
      "witness-callback-argument-wire-unresolved"
  | Malformed_witness_callback_return_wire_unresolved ->
      "witness-callback-return-wire-unresolved"
  | Malformed_witness_storage_wire_unresolved ->
      "witness-storage-wire-unresolved"
  | Malformed_return_wire_unresolved -> "return-wire-unresolved"
  | Malformed_unknown_source_kind -> "unknown-source-kind"
  | Malformed_unknown_role -> "unknown-role"
  | Malformed_unknown_opcode -> "unknown-opcode"
  | Malformed_encoder_payload_missing -> "encoder-payload-missing"
  | Malformed_payload_field_missing -> "payload-field-missing"
  | Malformed_source_instruction_ref_missing ->
      "source-instruction-ref-missing"
  | Malformed_private_return_wire -> "private-return-wire"

let malformed_direct_emitter_reason = function
  | Malformed_duplicate_wire_id -> "official-duplicate-wire-id"
  | Malformed_duplicate_instruction_id ->
      "official-duplicate-instruction-id"
  | Malformed_duplicate_output_wire -> "official-duplicate-output-wire"
  | Malformed_unresolved_instruction_wire ->
      "official-wire-reference-unresolved"
  | Malformed_unbound_input_wire -> "official-input-wire-unbound"
  | Malformed_public_input_wire_unresolved ->
      "official-public-input-wire-unresolved"
  | Malformed_public_input_role_mismatch ->
      "official-public-input-role-mismatch"
  | Malformed_ledger_read_wire_unresolved ->
      "official-ledger-read-wire-unresolved"
  | Malformed_ledger_write_wire_unresolved ->
      "official-ledger-write-wire-unresolved"
  | Malformed_witness_callback_argument_wire_unresolved ->
      "official-witness-callback-argument-wire-unresolved"
  | Malformed_witness_callback_return_wire_unresolved ->
      "official-witness-callback-return-wire-unresolved"
  | Malformed_witness_storage_wire_unresolved ->
      "official-witness-storage-wire-unresolved"
  | Malformed_return_wire_unresolved -> "official-return-wire-unresolved"
  | Malformed_unknown_source_kind -> "official-wire-source-kind-unknown"
  | Malformed_unknown_role -> "official-wire-role-unknown"
  | Malformed_unknown_opcode -> "official-wire-opcode-unknown"
  | Malformed_encoder_payload_missing -> "official-encoder-payload-missing"
  | Malformed_payload_field_missing -> "official-payload-field-missing"
  | Malformed_source_instruction_ref_missing ->
      "official-source-instruction-ref-missing"
  | Malformed_private_return_wire -> "official-private-return-wire"

let malformed_direct_emitter_source_construct case =
  match case with
  | Malformed_duplicate_wire_id -> "wires[].wireId"
  | Malformed_duplicate_instruction_id -> "instructions[].instructionId"
  | Malformed_duplicate_output_wire -> "instructions[].outputWireIds"
  | Malformed_unresolved_instruction_wire ->
      "instructions[].inputWireIds/outputWireIds"
  | Malformed_unbound_input_wire -> "instructions[].inputWireIds"
  | Malformed_public_input_wire_unresolved -> "publicInputWireIds"
  | Malformed_public_input_role_mismatch -> "publicInputWireIds"
  | Malformed_ledger_read_wire_unresolved -> "ledgerReadWireIds"
  | Malformed_ledger_write_wire_unresolved -> "ledgerWriteWireIds"
  | Malformed_witness_callback_argument_wire_unresolved ->
      "witnessCallbackArgumentWireIds"
  | Malformed_witness_callback_return_wire_unresolved ->
      "witnessCallbackReturnWireIds"
  | Malformed_witness_storage_wire_unresolved -> "witnessStorageWires"
  | Malformed_return_wire_unresolved -> "returnWireIds"
  | Malformed_unknown_source_kind -> "wires[].sourceKind"
  | Malformed_unknown_role -> "wires[].role"
  | Malformed_unknown_opcode -> "instructions[].wireOpcode"
  | Malformed_encoder_payload_missing -> "instructions[].encoderPayload"
  | Malformed_payload_field_missing -> "instructions[].encoderPayload"
  | Malformed_source_instruction_ref_missing ->
      "instructions[].sourceInstructionRef"
  | Malformed_private_return_wire -> "returnWireIds"

let malformed_direct_emitter_fixture case =
  let case_name = malformed_direct_emitter_case_name case in
  let reason = malformed_direct_emitter_reason case in
  {
    malformed_fixture_id =
      "model:artifact:midnight:direct-emitter:" ^ case_name;
    case_name;
    contract_name = "GENERATED-MALFORMED-OFFICIAL-EMITTER-INPUT";
    circuit_name = "generated_bad";
    target = Midnight_zkir_v1;
    backend_mode = Official_direct_zkir;
    source_encoder_input =
      "generated-property.direct-zkir-encoder-input.json";
    malformed_case = case;
    expected_status = "blocked-by-malformed-typed-model";
    expected_validation_status = "blocked-by-malformed-typed-model";
    expected_issue_reasons = [ reason ];
    expected_scope_blocked_circuits = [ "generated_bad" ];
    expected_phase_scope_candidate_count = 0;
    expected_official_zkir = false;
    expected_raw_zkir_emitted = false;
    expected_failure =
      {
        failure_id =
          "model:failure:midnight:direct-emitter:" ^ case_name;
        phase = Phase_artifact_lifecycle;
        diagnostic_code = reason;
        source_construct =
          "contract.direct-zkir-encoder-input.json:"
          ^ malformed_direct_emitter_source_construct case;
        private_data_must_be_redacted = false;
      };
  }

let malformed_direct_emitter_fixtures () =
  [
    Malformed_duplicate_wire_id;
    Malformed_duplicate_instruction_id;
    Malformed_duplicate_output_wire;
    Malformed_unresolved_instruction_wire;
    Malformed_unbound_input_wire;
    Malformed_public_input_wire_unresolved;
    Malformed_public_input_role_mismatch;
    Malformed_ledger_read_wire_unresolved;
    Malformed_ledger_write_wire_unresolved;
    Malformed_witness_callback_argument_wire_unresolved;
    Malformed_witness_callback_return_wire_unresolved;
    Malformed_witness_storage_wire_unresolved;
    Malformed_return_wire_unresolved;
    Malformed_unknown_source_kind;
    Malformed_unknown_role;
    Malformed_unknown_opcode;
    Malformed_encoder_payload_missing;
    Malformed_payload_field_missing;
    Malformed_source_instruction_ref_missing;
    Malformed_private_return_wire;
  ]
  |> List.map malformed_direct_emitter_fixture

let invalid_profile_payload_expected_failure = function
  | Invalid_program_payload program -> expected_failure_opt program.expected_outcome
  | Invalid_scenario_payload scenario ->
      expected_failure_opt scenario.expected_outcome
  | Invalid_map_abi_contract_payload fixture -> Some fixture.expected_failure
  | Invalid_map_proof_spoof_payload fixture -> Some fixture.expected_failure
  | Invalid_map_lookup_fail_closed_payload fixture ->
      Some fixture.expected_failure
  | Invalid_map_proof_output_payload fixture -> Some fixture.expected_failure
  | Invalid_direct_emitter_payload fixture -> Some fixture.expected_failure

let invalid_profile_payload_target = function
  | Invalid_program_payload program -> program.target
  | Invalid_map_abi_contract_payload fixture -> fixture.target
  | Invalid_map_proof_spoof_payload fixture -> fixture.target
  | Invalid_map_lookup_fail_closed_payload fixture -> fixture.target
  | Invalid_map_proof_output_payload fixture -> fixture.target
  | Invalid_scenario_payload _ | Invalid_direct_emitter_payload _ ->
      Midnight_zkir_v1

let invalid_profile_payload_backend_mode = function
  | Invalid_program_payload program ->
      Option.value program.backend_mode ~default:Official_direct_zkir
  | Invalid_map_abi_contract_payload fixture -> fixture.backend_mode
  | Invalid_map_proof_spoof_payload fixture -> fixture.backend_mode
  | Invalid_map_lookup_fail_closed_payload fixture -> fixture.backend_mode
  | Invalid_map_proof_output_payload fixture -> fixture.backend_mode
  | Invalid_scenario_payload _ | Invalid_direct_emitter_payload _ ->
      Official_direct_zkir

let invalid_profile_payload_model_id = function
  | Invalid_program_payload program -> program.program_id
  | Invalid_scenario_payload scenario -> scenario.scenario_id
  | Invalid_map_abi_contract_payload fixture -> fixture.map_abi_fixture_id
  | Invalid_map_proof_spoof_payload fixture -> fixture.map_spoof_fixture_id
  | Invalid_map_lookup_fail_closed_payload fixture ->
      fixture.map_lookup_fixture_id
  | Invalid_map_proof_output_payload fixture ->
      fixture.map_proof_output_fixture_id
  | Invalid_direct_emitter_payload fixture -> fixture.malformed_fixture_id

let invalid_profile_payload_violations = function
  | Invalid_program_payload program -> validate_program program
  | Invalid_scenario_payload scenario -> validate_scenario scenario
  | Invalid_map_abi_contract_payload fixture ->
      validate_map_abi_contract_fixture fixture
  | Invalid_map_proof_spoof_payload fixture ->
      validate_map_proof_spoof_fixture fixture
  | Invalid_map_lookup_fail_closed_payload fixture ->
      validate_map_lookup_fail_closed_fixture fixture
  | Invalid_map_proof_output_payload fixture ->
      validate_map_proof_output_fixture fixture
  | Invalid_direct_emitter_payload fixture ->
      validate_malformed_direct_emitter_fixture fixture

let invalid_profile_case ~seed ~iteration ~family payload =
  match invalid_profile_payload_expected_failure payload with
  | Some expected_failure ->
      {
        invalid_case_id =
          Printf.sprintf "model:invalid-family:%s:%d:%d"
            (invalid_profile_family_name family) seed iteration;
        seed;
        iteration;
        family;
        target = invalid_profile_payload_target payload;
        backend_mode = invalid_profile_payload_backend_mode payload;
        expected_failure;
        payload;
      }
  | None ->
      failwith
        (Printf.sprintf
           "invalid-profile payload %s does not carry an expected failure"
           (invalid_profile_payload_model_id payload))

let select_index seed iteration choices =
  let length = List.length choices in
  if length = 0 then failwith "empty generated invalid-profile choice list";
  List.nth choices (abs (seed + iteration) mod length)

let invalid_profile_payload_for_family seed iteration family =
  match family with
  | Invalid_family_target ->
      Invalid_program_payload
        (select_index seed iteration
           [
             invalid_missing_target_program ();
             invalid_unknown_target_program ();
             invalid_target_program ();
           ])
  | Invalid_family_old_midnight_syntax ->
      Invalid_program_payload
        (select_index seed iteration
           [
             invalid_old_hash_call_program ();
             invalid_witness_using_program ();
             invalid_reversed_disclosure_program ();
           ])
  | Invalid_family_byte_scalar_type ->
      Invalid_program_payload (invalid_mixed_zk_storage_sugar_fixture_program ())
  | Invalid_family_overwide_boundary ->
      Invalid_scenario_payload
        (select_index seed iteration
           [
             overwide_boundary_scenario ();
             overwide_ledger_snapshot_scenario ();
             overwide_witness_return_scenario ();
           ])
  | Invalid_family_duplicate_entry_point ->
      Invalid_program_payload (invalid_duplicate_entry_point_program ())
  | Invalid_family_duplicate_entry_argument ->
      Invalid_program_payload (invalid_duplicate_entry_argument_program ())
  | Invalid_family_duplicate_boundary ->
      Invalid_scenario_payload (duplicate_boundary_entry_scenario ())
  | Invalid_family_malformed_map_payload ->
      Invalid_scenario_payload (duplicate_map_key_scenario ())
  | Invalid_family_map_abi_contract ->
      Invalid_map_abi_contract_payload
        (select_index seed iteration (map_abi_contract_fixtures ()))
  | Invalid_family_map_proof_spoof ->
      Invalid_map_proof_spoof_payload
        (select_index seed iteration (map_proof_spoof_fixtures ()))
  | Invalid_family_map_lookup_fail_closed ->
      Invalid_map_lookup_fail_closed_payload
        (select_index seed iteration (map_lookup_fail_closed_fixtures ()))
  | Invalid_family_map_proof_output ->
      Invalid_map_proof_output_payload
        (select_index seed iteration (map_proof_output_fixtures ()))
  | Invalid_family_malformed_direct_emitter ->
      Invalid_direct_emitter_payload
        (select_index seed iteration (malformed_direct_emitter_fixtures ()))

let invalid_profile_family_for_iteration seed iteration =
  match abs (seed + iteration) mod 13 with
  | 0 -> Invalid_family_target
  | 1 -> Invalid_family_old_midnight_syntax
  | 2 -> Invalid_family_byte_scalar_type
  | 3 -> Invalid_family_overwide_boundary
  | 4 -> Invalid_family_duplicate_entry_point
  | 5 -> Invalid_family_duplicate_entry_argument
  | 6 -> Invalid_family_duplicate_boundary
  | 7 -> Invalid_family_malformed_map_payload
  | 8 -> Invalid_family_map_abi_contract
  | 9 -> Invalid_family_map_proof_spoof
  | 10 -> Invalid_family_map_lookup_fail_closed
  | 11 -> Invalid_family_map_proof_output
  | _ -> Invalid_family_malformed_direct_emitter

let generated_invalid_profile_cases ~seed ~count =
  List.init count (fun iteration ->
      let family = invalid_profile_family_for_iteration seed iteration in
      invalid_profile_case ~seed ~iteration ~family
        (invalid_profile_payload_for_family seed iteration family))

let validate_invalid_profile_case case =
  let expected =
    match invalid_profile_payload_expected_failure case.payload with
    | Some failure -> failure
    | None ->
        {
          failure_id = case.invalid_case_id ^ ":missing-failure";
          phase = Phase_source_only;
          diagnostic_code = "";
          source_construct = "";
          private_data_must_be_redacted = false;
        }
  in
  let expected_match =
    if
      expected.phase = case.expected_failure.phase
      && String.equal expected.diagnostic_code
           case.expected_failure.diagnostic_code
      && String.equal expected.source_construct
           case.expected_failure.source_construct
      && expected.private_data_must_be_redacted
         = case.expected_failure.private_data_must_be_redacted
    then []
    else
      [
        violation ~owner:case.invalid_case_id
          ~code:"CABOL-MODEL-INVALID-FAMILY-EXPECTED-FAILURE"
          ~message:
            "invalid-profile family case must mirror the payload expected \
             failure phase, code, source construct, and redaction policy";
      ]
  in
  let target =
    if case.target = invalid_profile_payload_target case.payload then []
    else
      [
        violation ~owner:case.invalid_case_id
          ~code:"CABOL-MODEL-INVALID-FAMILY-TARGET"
          ~message:"invalid-profile family case target does not match payload";
      ]
  in
  let backend =
    if
      case.backend_mode = invalid_profile_payload_backend_mode case.payload
    then []
    else
      [
        violation ~owner:case.invalid_case_id
          ~code:"CABOL-MODEL-INVALID-FAMILY-BACKEND"
          ~message:
            "invalid-profile family case backend mode does not match payload";
      ]
  in
  let family =
    if String.trim (invalid_profile_family_name case.family) <> "" then []
    else
      [
        violation ~owner:case.invalid_case_id
          ~code:"CABOL-MODEL-INVALID-FAMILY-NAME"
          ~message:"invalid-profile family case must have a stable family";
      ]
  in
  validate_expected_failure_shape case.invalid_case_id
    (Expect_failure case.expected_failure)
  @ expected_match @ target @ backend @ family
  @ invalid_profile_payload_violations case.payload

let repeated_hex_byte byte count =
  String.concat "" (List.init count (fun _index -> byte))

let first_hex_byte bytes_hex =
  if String.length bytes_hex >= 2 then String.sub bytes_hex 0 2 else "00"

let shrink_bytes_to_shortest_still_overwide declaration bytes_hex =
  match (parse_pic_x_width declaration.canonical_pic, byte_length_of_hex bytes_hex) with
  | Some width, Some byte_length when byte_length > width ->
      repeated_hex_byte (first_hex_byte bytes_hex) (width + 1)
  | _ -> bytes_hex

let rec shrink_scenario_value_for_declaration declaration = function
  | Scenario_bytes_hex fields ->
      Scenario_bytes_hex
        {
          fields with
          bytes_hex =
            shrink_bytes_to_shortest_still_overwide declaration
              fields.bytes_hex;
        }
  | Scenario_map_entries fields ->
      Scenario_map_entries
        {
          fields with
          entries = shrink_map_entries_to_duplicate_pair fields.entries;
        }
  | Scenario_vector_elements fields ->
      Scenario_vector_elements
        {
          fields with
          elements =
            List.map
              (shrink_scenario_value_for_declaration declaration)
              fields.elements;
        }
  | ( Scenario_integer _
    | Scenario_integer_text _
    | Scenario_boolean _
    | Scenario_field_integer_text _ ) as value ->
      value

and shrink_map_entries_to_duplicate_pair entries =
  let seen = Hashtbl.create 16 in
  let rec loop = function
    | [] -> entries
    | entry :: rest -> (
        let fingerprint =
          match entry.key with
          | Scenario_bytes_hex { bytes_hex; _ } ->
              Some ("bytes:" ^ String.lowercase_ascii bytes_hex)
          | Scenario_integer _ | Scenario_integer_text _ ->
              Some ("integer:" ^ scenario_integer_fingerprint entry.key)
          | Scenario_field_integer_text _ ->
              Some ("field:" ^ scenario_field_fingerprint entry.key)
          | Scenario_boolean _ | Scenario_vector_elements _
          | Scenario_map_entries _ ->
              None
        in
        match fingerprint with
        | None -> loop rest
        | Some key -> (
            match Hashtbl.find_opt seen key with
            | Some first -> [ first; entry ]
            | None ->
                Hashtbl.add seen key entry;
                loop rest))
  in
  loop entries

let shrink_scenario_input input =
  {
    input with
    value = shrink_scenario_value_for_declaration input.declaration input.value;
  }

let shrink_duplicate_boundary_inputs inputs =
  let seen = Hashtbl.create 16 in
  let rec loop = function
    | [] -> inputs
    | input :: rest ->
        let normalized = String.lowercase_ascii input.compact_name in
        (match Hashtbl.find_opt seen normalized with
        | Some first -> [ first; input ]
        | None ->
            Hashtbl.add seen normalized input;
            loop rest)
  in
  loop inputs

let shrink_scenario scenario =
  let inputs =
    match duplicate_scenario_input_names scenario.inputs with
    | [] -> List.map shrink_scenario_input scenario.inputs
    | _ :: _ -> shrink_duplicate_boundary_inputs scenario.inputs
  in
  { scenario with inputs = List.map shrink_scenario_input inputs }

let shrink_invalid_profile_payload = function
  | Invalid_scenario_payload scenario ->
      Invalid_scenario_payload (shrink_scenario scenario)
  | Invalid_program_payload _ as payload -> payload
  | Invalid_map_abi_contract_payload _ as payload -> payload
  | Invalid_map_proof_spoof_payload _ as payload -> payload
  | Invalid_map_lookup_fail_closed_payload _ as payload -> payload
  | Invalid_map_proof_output_payload _ as payload -> payload
  | Invalid_direct_emitter_payload _ as payload -> payload

let invalid_profile_shrink_step case action =
  {
    shrink_step_id =
      Printf.sprintf "%s:shrink:%s" case.invalid_case_id action;
    action;
    preserved_family = case.family;
    preserved_phase = case.expected_failure.phase;
    preserved_code = case.expected_failure.diagnostic_code;
    preserved_source_construct = case.expected_failure.source_construct;
  }

let shrink_invalid_profile_case case =
  let minimized_payload = shrink_invalid_profile_payload case.payload in
  let minimized_case =
    {
      case with
      invalid_case_id = case.invalid_case_id ^ ":minimized";
      payload = minimized_payload;
    }
  in
  {
    original_case = case;
    minimized_case;
    shrink_path =
      [
        invalid_profile_shrink_step case "preserve-invalid-family";
        invalid_profile_shrink_step case "preserve-phase-code";
      ];
  }

(* MZK-P R10 P2: input-level integer/bytes shrinkers. Candidates run
   smallest-first (integers toward 0, bytes hex toward empty); the
   greedy minimizer keeps the first candidate that preserves the
   failing predicate and recurses until no candidate fails or the step
   budget is exhausted. Deterministic and total: no Random, no
   exceptions on any input. This is the harness equivalent of QCheck
   [Test.make ~shrink]: the runner calls [minimize_invalid_profile_case]
   on its failure path behind [--shrink-limit]. Only scenario payloads
   carry minimizable inputs; the other 6 payload families
   (program, map-abi-contract, map-proof-spoof,
   map-lookup-fail-closed, map-proof-output, direct-emitter) have no
   structural minimizer in the minimal contract and round-trip
   unchanged with zero steps. *)

let shrink_integer_candidates n =
  if n = 0 then []
  else
    let rec loop acc current =
      if current = n then List.rev acc
      else
        let next = current + ((n - current) / 2) in
        if next = current || next = n then List.rev acc
        else loop (next :: acc) next
    in
    0 :: loop [] 0

let shrink_bytes_hex_candidates bytes_hex =
  let length = String.length bytes_hex in
  if length = 0 then []
  else
    let rec prefixes acc width =
      if width >= length then List.rev acc
      else prefixes (String.sub bytes_hex 0 width :: acc) (width * 2)
    in
    "" :: prefixes [] 2

let shrink_integer_text_candidates integer_text =
  match int_of_string_opt (String.trim integer_text) with
  | Some n ->
      List.map string_of_int (shrink_integer_candidates n)
  | None -> (
      match String.trim integer_text with
      | "" | "0" -> []
      | _ -> [ "0" ])

let minimize_scenario_value ~still_fails ~limit value =
  let rec loop remaining used current =
    if remaining <= 0 then (current, used)
    else
      let candidates =
        match current with
        | Scenario_integer fields ->
            List.map
              (fun candidate ->
                Scenario_integer { fields with value = candidate })
              (shrink_integer_candidates fields.value)
        | Scenario_integer_text fields ->
            List.map
              (fun candidate ->
                Scenario_integer_text
                  { fields with integer_text = candidate })
              (shrink_integer_text_candidates fields.integer_text)
        | Scenario_field_integer_text fields ->
            List.map
              (fun candidate ->
                Scenario_field_integer_text
                  { fields with integer_text = candidate })
              (shrink_integer_text_candidates fields.integer_text)
        | Scenario_bytes_hex fields ->
            List.map
              (fun candidate ->
                Scenario_bytes_hex { fields with bytes_hex = candidate })
              (shrink_bytes_hex_candidates fields.bytes_hex)
        | Scenario_boolean _ | Scenario_vector_elements _
        | Scenario_map_entries _ ->
            []
      in
      (match List.find_opt still_fails candidates with
      | None -> (current, used)
      | Some next -> loop (remaining - 1) (used + 1) next)
  in
  loop limit 0 value

let minimize_invalid_profile_case ~still_fails ~limit case =
  match case.payload with
  | Invalid_scenario_payload scenario ->
      let splice target value inputs =
        List.map
          (fun input ->
            if String.equal input.input_id target then { input with value }
            else input)
          inputs
      in
      let final_scenario, used =
        List.fold_left
          (fun (current, used) input ->
            let remaining = limit - used in
            if remaining <= 0 then (current, used)
            else
              let minimized_value, steps =
                minimize_scenario_value
                  ~still_fails:(fun value ->
                    still_fails
                      {
                        case with
                        payload =
                          Invalid_scenario_payload
                            {
                              current with
                              inputs =
                                splice input.input_id value current.inputs;
                            };
                      })
                  ~limit:remaining input.value
              in
              ( {
                  current with
                  inputs =
                    splice input.input_id minimized_value current.inputs;
                },
                used + steps ))
          (scenario, 0) scenario.inputs
      in
      ( { case with payload = Invalid_scenario_payload final_scenario },
        used )
  | Invalid_program_payload _ | Invalid_map_abi_contract_payload _
  | Invalid_map_proof_spoof_payload _
  | Invalid_map_lookup_fail_closed_payload _
  | Invalid_map_proof_output_payload _ | Invalid_direct_emitter_payload _ ->
      (case, 0)

let minimized_case_input_summary case =
  match case.payload with
  | Invalid_scenario_payload scenario ->
      scenario.inputs
      |> List.map (fun input ->
             let fingerprint =
               if input.value |> scenario_value_private_payload then "<redacted>"
               else
                 match input.value with
                 | Scenario_integer { value; _ } -> string_of_int value
                 | Scenario_integer_text { integer_text; _ }
                 | Scenario_field_integer_text { integer_text; _ } ->
                     String.trim integer_text
                 | Scenario_boolean { value; _ } -> string_of_bool value
                 | Scenario_bytes_hex { bytes_hex; _ } -> bytes_hex
                 | Scenario_vector_elements { elements; _ } ->
                     Printf.sprintf "<vector:%d>" (List.length elements)
                 | Scenario_map_entries { entries; _ } ->
                     Printf.sprintf "<map-entries:%d>" (List.length entries)
             in
             input.compact_name ^ "=" ^ fingerprint)
      |> String.concat ","
  | _ -> "<non-scenario-payload>"

let rec scenario_input_has_overwide_value input =
  match input.value with
  | Scenario_bytes_hex { bytes_hex; _ } -> (
      match (parse_pic_x_width input.declaration.canonical_pic, byte_length_of_hex bytes_hex) with
      | Some width, Some byte_length -> byte_length > width
      | _ -> false)
  | Scenario_integer _ | Scenario_integer_text _ | Scenario_boolean _
  | Scenario_field_integer_text _ | Scenario_map_entries _ ->
      false
  | Scenario_vector_elements { elements; _ } ->
      List.exists
        (fun element ->
          scenario_input_has_overwide_value { input with value = element })
        elements

let scenario_has_duplicate_map_keys scenario =
  scenario.inputs
  |> List.exists (fun input ->
         match input.value with
         | Scenario_map_entries { entries; _ } ->
             duplicate_scenario_map_keys entries <> []
         | Scenario_integer _ | Scenario_integer_text _ | Scenario_boolean _
         | Scenario_field_integer_text _ | Scenario_bytes_hex _
         | Scenario_vector_elements _ ->
             false)

let scenario_has_map_entries scenario =
  scenario.inputs
  |> List.exists (fun input ->
         match input.value with
         | Scenario_map_entries { entries; _ } -> entries <> []
         | Scenario_integer _ | Scenario_integer_text _ | Scenario_boolean _
         | Scenario_field_integer_text _ | Scenario_bytes_hex _
         | Scenario_vector_elements _ ->
             false)

let program_preserves_mixed_byte_scalar_declarations program =
  let has_octet_as_field =
    program.declarations
    |> List.exists (fun declaration ->
           source_mentions declaration "OCTET-VECTOR"
           && source_mentions declaration "USAGE IS ZK-FIELD-ELEMENT")
  in
  let has_field_as_octet =
    program.declarations
    |> List.exists (fun declaration ->
           source_mentions declaration "ZK-FIELD-ELEMENT"
           && source_mentions declaration "USAGE IS OCTET-VECTOR")
  in
  has_octet_as_field && has_field_as_octet

let shrink_result_cause_violations result =
  let minimized = result.minimized_case in
  match (minimized.family, minimized.payload) with
  | Invalid_family_byte_scalar_type, Invalid_program_payload program ->
      if program_preserves_mixed_byte_scalar_declarations program then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-BYTE-SCALAR"
            ~message:
              "invalid shrinker must keep both byte-vector-as-field and \
               field-as-byte-vector declaration forms";
        ]
  | Invalid_family_overwide_boundary, Invalid_scenario_payload scenario ->
      if List.exists scenario_input_has_overwide_value scenario.inputs then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-OVERWIDE"
            ~message:
              "invalid shrinker must keep overwide boundary payloads \
               overwide";
        ]
  | Invalid_family_duplicate_boundary, Invalid_scenario_payload scenario ->
      if duplicate_scenario_input_names scenario.inputs <> [] then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-DUPLICATE-BOUNDARY"
            ~message:
              "invalid shrinker must keep the duplicate boundary input pair";
        ]
  | Invalid_family_malformed_map_payload, Invalid_scenario_payload scenario ->
      let diagnostic_code =
        match scenario.expected_outcome with
        | Expect_failure failure -> failure.diagnostic_code
        | Expect_success _ -> ""
      in
      let preserved =
        if String.equal diagnostic_code "MIDNIGHT-INPUT-004" then
          scenario_has_duplicate_map_keys scenario
        else if
          List.mem diagnostic_code
            [ "MIDNIGHT-INPUT-002"; "MIDNIGHT-SIZE-001"; "MIDNIGHT-INPUT-003" ]
        then scenario_has_map_entries scenario
        else scenario_has_duplicate_map_keys scenario
      in
      if preserved then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-DUPLICATE-MAP-KEY"
            ~message:
              "invalid shrinker must keep the malformed map payload shape";
        ]
  | Invalid_family_map_abi_contract, Invalid_map_abi_contract_payload fixture ->
      let preserved =
        match result.original_case.payload with
        | Invalid_map_abi_contract_payload original ->
            original.map_abi_field = fixture.map_abi_field
            && original.map_abi_shape = fixture.map_abi_shape
            && original.nested_field = fixture.nested_field
        | _ -> false
      in
      if preserved then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-MAP-ABI-CONTRACT"
            ~message:
              "invalid shrinker must keep the map ABI proof-contract field \
               and missing-vs-malformed shape";
        ]
  | Invalid_family_map_proof_spoof, Invalid_map_proof_spoof_payload fixture ->
      let preserved =
        match result.original_case.payload with
        | Invalid_map_proof_spoof_payload original ->
            original.map_spoof_case = fixture.map_spoof_case
        | _ -> false
      in
      if preserved then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-MAP-PROOF-SPOOF"
            ~message:
              "invalid shrinker must keep the map proof spoof case";
        ]
  | ( Invalid_family_map_lookup_fail_closed,
      Invalid_map_lookup_fail_closed_payload fixture ) ->
      let preserved =
        match result.original_case.payload with
        | Invalid_map_lookup_fail_closed_payload original ->
            original.map_lookup_case = fixture.map_lookup_case
        | _ -> false
      in
      if preserved then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-MAP-LOOKUP-FAIL-CLOSED"
            ~message:
              "invalid shrinker must keep the map lookup fail-closed case";
        ]
  | ( Invalid_family_map_proof_output,
      Invalid_map_proof_output_payload fixture ) ->
      let preserved =
        match result.original_case.payload with
        | Invalid_map_proof_output_payload original ->
            original.map_proof_output_case = fixture.map_proof_output_case
        | _ -> false
      in
      if preserved then []
      else
        [
          violation ~owner:minimized.invalid_case_id
            ~code:"CABOL-MODEL-SHRINK-REPAIRED-MAP-PROOF-OUTPUT"
            ~message:"invalid shrinker must keep the map proof-output case";
        ]
  | _ -> []

let validate_invalid_profile_shrink_result result =
  let original = result.original_case in
  let minimized = result.minimized_case in
  let path =
    if result.shrink_path <> [] then []
    else
      [
        violation ~owner:original.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-PATH-MISSING"
          ~message:"invalid shrink results must record a shrink path";
      ]
  in
  let path_steps =
    result.shrink_path
    |> List.concat_map (fun step ->
           let family =
             if step.preserved_family = original.family then []
             else
               [
                 violation ~owner:step.shrink_step_id
                   ~code:"CABOL-MODEL-SHRINK-FAMILY"
                   ~message:"shrink step changed invalid family";
               ]
           in
           let phase =
             if step.preserved_phase = original.expected_failure.phase then []
             else
               [
                 violation ~owner:step.shrink_step_id
                   ~code:"CABOL-MODEL-SHRINK-PHASE"
                   ~message:"shrink step changed expected phase";
               ]
           in
           let code =
             if
               String.equal step.preserved_code
                 original.expected_failure.diagnostic_code
             then []
             else
               [
                 violation ~owner:step.shrink_step_id
                   ~code:"CABOL-MODEL-SHRINK-CODE"
                   ~message:"shrink step changed expected diagnostic code";
               ]
           in
           let source_construct =
             if
               String.equal step.preserved_source_construct
                 original.expected_failure.source_construct
             then []
             else
               [
                 violation ~owner:step.shrink_step_id
                   ~code:"CABOL-MODEL-SHRINK-SOURCE-CONSTRUCT"
                   ~message:"shrink step changed expected source construct";
               ]
           in
           family @ phase @ code @ source_construct)
  in
  let family =
    if minimized.family = original.family then []
    else
      [
        violation ~owner:minimized.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-FAMILY"
          ~message:"minimized invalid case changed family";
      ]
  in
  let target =
    if minimized.target = original.target then []
    else
      [
        violation ~owner:minimized.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-TARGET"
          ~message:"minimized invalid case changed target";
      ]
  in
  let backend =
    if minimized.backend_mode = original.backend_mode then []
    else
      [
        violation ~owner:minimized.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-BACKEND"
          ~message:"minimized invalid case changed backend mode";
      ]
  in
  let phase =
    if minimized.expected_failure.phase = original.expected_failure.phase then []
    else
      [
        violation ~owner:minimized.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-PHASE"
          ~message:"minimized invalid case changed expected phase";
      ]
  in
  let code =
    if
      String.equal minimized.expected_failure.diagnostic_code
        original.expected_failure.diagnostic_code
    then []
    else
      [
        violation ~owner:minimized.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-CODE"
          ~message:"minimized invalid case changed expected diagnostic code";
      ]
  in
  let source_construct =
    if
      String.equal minimized.expected_failure.source_construct
        original.expected_failure.source_construct
    then []
    else
      [
        violation ~owner:minimized.invalid_case_id
          ~code:"CABOL-MODEL-SHRINK-SOURCE-CONSTRUCT"
          ~message:"minimized invalid case changed expected source construct";
      ]
  in
  path @ path_steps @ family @ target @ backend @ phase @ code
  @ source_construct
  @ shrink_result_cause_violations result
  @ validate_invalid_profile_case minimized

let invalid_octet_vector_reinterpreted_as_field_program () =
  let declaration =
    {
      declaration_id = "model:decl:invalid:octet-vector-as-field";
      source_name = "SECRET-KEY";
      compact_name = "secret_key";
      spelling = spelling "05 SECRET-KEY OCTET-VECTOR LENGTH 32.";
      canonical_pic = Some "PIC 9(78)";
      canonical_usage = Usage_computational_x;
      semantic_domain = Domain_field;
      privacy_role = Public_entry_input;
      boundary_phase = Phase_input_adapter;
    }
  in
  {
    program_id = "model:program:invalid:octet-vector-as-field";
    contract_name = "INVALID-OCTET-VECTOR-AS-FIELD";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ declaration ];
    entry_points = [];
    scenarios = [];
    expected_outcome = success "model:outcome:invalid:octet-vector-as-field";
  }

let invalid_zk_field_reinterpreted_as_byte_vector_program () =
  let declaration =
    {
      declaration_id = "model:decl:invalid:zk-field-as-bytes";
      source_name = "SECRET-SCALAR";
      compact_name = "secret_scalar";
      spelling = spelling "05 SECRET-SCALAR ZK-FIELD-ELEMENT.";
      canonical_pic = Some "PIC X(32)";
      canonical_usage = Usage_octet_vector;
      semantic_domain = Domain_byte_vector;
      privacy_role = Public_entry_input;
      boundary_phase = Phase_input_adapter;
    }
  in
  {
    program_id = "model:program:invalid:zk-field-as-bytes";
    contract_name = "INVALID-ZK-FIELD-AS-BYTES";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ declaration ];
    entry_points = [];
    scenarios = [];
    expected_outcome = success "model:outcome:invalid:zk-field-as-bytes";
  }

let invalid_mixed_byte_scalar_usage_program () =
  let declaration =
    {
      declaration_id = "model:decl:invalid:mixed-byte-scalar";
      source_name = "SECRET-KEY";
      compact_name = "secret_key";
      spelling =
        spelling
          "05 SECRET-KEY OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.";
      canonical_pic = Some "PIC X(32)";
      canonical_usage = Usage_octet_vector;
      semantic_domain = Domain_byte_vector;
      privacy_role = Public_entry_input;
      boundary_phase = Phase_input_adapter;
    }
  in
  {
    program_id = "model:program:invalid:mixed-byte-scalar";
    contract_name = "INVALID-MIXED-BYTE-SCALAR";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ declaration ];
    entry_points = [];
    scenarios = [];
    expected_outcome = success "model:outcome:invalid:mixed-byte-scalar";
  }

let unsupported_target_success_program () =
  let program = invalid_target_program () in
  {
    program with
    program_id = "model:program:invalid-target-success";
    expected_outcome = success "model:outcome:invalid-target:success";
  }

let invalid_profile_without_diagnostic_program () =
  let declaration =
    {
      declaration_id = "model:decl:invalid-profile:missing-diagnostic";
      source_name = "BAD-SOURCE";
      compact_name = "bad_source";
      spelling = spelling "05 BAD-SOURCE OCTET-ECTOR LENGTH 32.";
      canonical_pic = None;
      canonical_usage = Usage_display;
      semantic_domain = Domain_invalid_profile;
      privacy_role = Invalid_profile_fixture;
      boundary_phase = Phase_compile;
    }
  in
  {
    program_id = "model:program:invalid-profile:missing-diagnostic";
    contract_name = "INVALID-PROFILE-MISSING-DIAGNOSTIC";
    target = Midnight_zkir_v1;
    backend_mode = Some Official_direct_zkir;
    divisions = [];
    declarations = [ declaration ];
    entry_points = [];
    scenarios = [];
    expected_outcome = success "model:outcome:invalid-profile:missing-diagnostic";
  }

let overwide_boundary_success_scenario () =
  let scenario = overwide_boundary_scenario () in
  {
    scenario with
    scenario_id = "model:scenario:midnight:overwide-message-success";
    expected_outcome = success "model:outcome:midnight:overwide-success";
  }
