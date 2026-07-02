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
  | Expr_bytes_hex of {
      expression_id : model_id;
      bytes_hex : string;
      semantic_domain : semantic_domain;
    }
  | Expr_variable of {
      expression_id : model_id;
      compact_name : string;
    }
  | Expr_intrinsic_call of {
      expression_id : model_id;
      spelling : source_spelling;
      intrinsic_name : string;
      arguments : expression list;
      semantic_domain : semantic_domain;
    }

type statement =
  | Stmt_assign of {
      statement_id : model_id;
      target : expression;
      source : expression;
      spelling : source_spelling;
    }
  | Stmt_disclose of {
      statement_id : model_id;
      source : expression;
      target : expression;
      spelling : source_spelling;
    }
  | Stmt_reject of {
      statement_id : model_id;
      failure : expected_failure;
      spelling : source_spelling;
    }
  | Stmt_exit_circuit of { statement_id : model_id }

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
  | Scenario_bytes_hex of {
      value_id : model_id;
      bytes_hex : string;
      semantic_domain : semantic_domain;
      private_payload : bool;
    }

type scenario_input = {
  input_id : model_id;
  compact_name : string;
  value : scenario_value;
  declaration : declaration;
}

type scenario = {
  scenario_id : model_id;
  scenario_name : string;
  entry_point : string;
  inputs : scenario_input list;
  expected_outcome : expected_outcome;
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
  | Phase_contract_reject -> "contract-reject"
  | Phase_verifier_reject -> "verifier-reject"
  | Phase_emitter_unsupported -> "emitter-unsupported"
  | Phase_artifact_lifecycle -> "artifact-lifecycle"
  | Phase_external_tool -> "external-tool"

let id_of_expression = function
  | Expr_integer { expression_id; _ }
  | Expr_bytes_hex { expression_id; _ }
  | Expr_variable { expression_id; _ }
  | Expr_intrinsic_call { expression_id; _ } ->
      expression_id

let rec expression_ids expression =
  let self = [ id_of_expression expression ] in
  match expression with
  | Expr_intrinsic_call { arguments; _ } ->
      self @ List.concat_map expression_ids arguments
  | Expr_integer _ | Expr_bytes_hex _ | Expr_variable _ -> self

let statement_ids = function
  | Stmt_assign { statement_id; target; source; _ }
  | Stmt_disclose { statement_id; source; target; _ } ->
      statement_id :: expression_ids target @ expression_ids source
  | Stmt_reject { statement_id; failure; _ } ->
      [ statement_id; failure.failure_id ]
  | Stmt_exit_circuit { statement_id } -> [ statement_id ]

let scenario_value_id = function
  | Scenario_integer { value_id; _ }
  | Scenario_bytes_hex { value_id; _ } ->
      value_id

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
         [
           input.input_id;
           input.declaration.declaration_id;
           scenario_value_id input.value;
         ])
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
    scenarios = [];
    expected_outcome = success "model:outcome:midnight:program";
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
