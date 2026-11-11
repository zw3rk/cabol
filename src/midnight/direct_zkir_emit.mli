(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

type source_kind = Value | Expression | Unknown_source_kind of string
type wire_role =
    Public_input
  | Public_argument
  | Constant
  | Working
  | Ledger
  | Ledger_read
  | Ledger_write
  | Linkage
  | Witness
  | Unknown_role of string
type opcode =
    Wire_assign
  | Wire_branch
  | Wire_return
  | Wire_return_unit
  | Wire_map_insert
  | Wire_host_call
  | Wire_reject
  | Wire_display
  | Expr_reference
  | Expr_persistent_hash
  | Expr_map_lookup
  | Expr_length_property
  | Expr_includes_call
  | Expr_index_access
  | Expr_function_call
  | Expr_data_constr_call
  | Expr_unary_op
  | Expr_conditional
  | Expr_slice
  | Expr_bytes_concat
  | Expr_binary_op
  | Expr_boolean_literal
  | Expr_bytes_literal
  | Expr_pad_bytes_literal
  | Expr_uint_literal
  | Unsupported_opcode of string
type wire = {
  wire_id : string;
  source_kind : source_kind;
  role : wire_role option;
  typ : string option;
  usage : string option;
  value_name : string option;
  source_name : string option;
  occurs_count : int option;
  vector_element_type : string option;
  expression_id : string option;
  constant_value : Yojson.Safe.t option;
}
type instruction = {
  instruction_id : string;
  operation_id : string option;
  operation_kind : string option;
  phase : string option;
  opcode : opcode;
  raw_opcode : string;
  input_wire_ids : string list;
  output_wire_ids : string list;
  expression_id : string option;
  expression_kind : string option;
  payload_present : bool;
  encoder_payload : Yojson.Safe.t option;
  source_instruction_ref : Yojson.Safe.t option;
}
type circuit = {
  source_name : string option;
  compact_name : string option;
  return_type : string option;
  ready_for_raw_encoder : bool;
  public_input_wire_ids : string list;
  ledger_read_wire_ids : string list;
  ledger_write_wire_ids : string list;
  witness_callback_argument_wire_ids : string list;
  witness_callback_return_wire_ids : string list;
  witness_storage_wire_ids : string list;
  return_wire_ids : string list;
  wires : wire list;
  instructions : instruction list;
  structural_blockers : string list;
}
type model = {
  contract : string option;
  source_encoder_input : string;
  circuits : circuit list;
}
type validation_issue = {
  category : string;
  reason : string;
  severity : string;
  wire_id : string option;
  instruction_id : string option;
  field : string option;
  expected : string option;
  observed : string option;
}
val official_format_unimplemented : string
val official_serializer_pin_kinds : string list
type official_serializer_pin = {
  pin_kind : string;
  contract_name : string;
  contract_version : string;
  authority : string;
  source_uri : string option;
  content_digest : string option;
  source_repository_ref : string option;
  crate_name : string option;
  crate_version : string option;
  ir_format : string option;
  text_grammar_version : string option;
  instruction_set_version : string option;
  binary_tool_name : string option;
  validation_command : string option;
  supported_cli_subcommands : string list;
  accepted_input_extensions : string list;
  generated_output_extensions : string list;
  verified_official : bool;
}
val make_official_serializer_pin :
  ?source_uri:string ->
  ?content_digest:string ->
  ?source_repository_ref:string ->
  ?crate_name:string ->
  ?crate_version:string ->
  ?ir_format:string ->
  ?text_grammar_version:string ->
  ?instruction_set_version:string ->
  ?binary_tool_name:string ->
  ?validation_command:string ->
  ?supported_cli_subcommands:string list ->
  ?accepted_input_extensions:string list ->
  ?generated_output_extensions:string list ->
  ?verified_official:bool ->
  pin_kind:string ->
  contract_name:string ->
  contract_version:string ->
  authority:string -> unit -> official_serializer_pin
val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val official_external_contract_decision_json :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `List of [> `String of string ] list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `String of string ])
       list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_int : 'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val assoc_bool :
  'a -> [> `Assoc of ('a * [> `Bool of 'b ]) list ] -> 'b option
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val assoc_string_list :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val bool_field_or_false :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val field_or_null : 'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> 'b
val opt_string_json : 'a option -> [> `Null | `String of 'a ]
val opt_json : ([> `Null ] as 'a) option -> 'a
val string_is_nonempty : string -> bool
val string_contains : needle:string -> string -> bool
val command_first_token : string -> string option
val command_names_binary : binary_tool_name:String.t -> string -> bool
val string_list_contains : String.t -> String.t list -> bool
val string_has_prefix : prefix:string -> string -> bool
val require_selected_optional :
  'a list ref ->
  ?missing:'a -> mismatch:'a -> expected:String.t -> String.t option -> unit
val is_selected_serializer_contract_pin_kind : string -> bool
val compact_identifier_char : char -> bool
val string_references_compact_identifier :
  identifier:string -> string -> bool
val official_serializer_pin_to_json :
  official_serializer_pin ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val required_string_field :
  string ->
  [> `Assoc of (string * [> `String of 'a ]) list ] -> ('a, string) result
val required_int_field :
  string ->
  [> `Assoc of (string * [> `Int of 'a ]) list ] -> ('a, string) result
val required_bool_field :
  string ->
  [> `Assoc of (string * [> `Bool of 'a ]) list ] -> ('a, string) result
val optional_string_field :
  string ->
  [> `Assoc of (string * [> `Null | `String of 'a ]) list ] ->
  ('a option, string) result
val optional_string_list_field :
  string ->
  [> `Assoc of (string * [> `List of [> `String of 'a ] list | `Null ]) list
  ] -> ('a list, string) result
val bind_result :
  ('a, 'b) result -> ('a -> ('c, 'b) result) -> ('c, 'b) result
val official_serializer_pin_of_json :
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of String.t ])
       list ] ->
  (official_serializer_pin, string) result
val official_serializer_pin_of_string :
  string -> (official_serializer_pin, string) result
val official_serializer_pin_from_file :
  string -> (official_serializer_pin, string) result
val official_serializer_pin_path_from_sources :
  ?cli_path:string -> ?env_path:string -> unit -> string option
val official_serializer_pin_path_from_env : unit -> string option
val ir_minor_version_from_env : ?ir_major:int -> unit -> int
val ir_major_version_env_var : string
val ir_major_zkir_version_env_var : string
val ir_major_version_from_env : unit -> int
val ir_source_version_string : int -> int -> string
val v3_var : num_inputs:int -> int -> string
val v3_canonical_imm : string -> string
val v3_rewrite_instruction :
  num_inputs:int -> dest:int list -> Yojson.Safe.t -> Yojson.Safe.t
val v3_fuse_impact : Yojson.Safe.t list -> Yojson.Safe.t list
val v3_uses_of_instruction : Yojson.Safe.t -> Yojson.Safe.t list
val validate_v3_ssa_ir :
  num_inputs:int -> dests:int list list -> Yojson.Safe.t list -> unit
val v3_instructions_of_v2 :
  num_inputs:int -> dests:int list list -> Yojson.Safe.t list -> Yojson.Safe.t list
val v3_typed_inputs :
  num_inputs:int ->
  slot_types:string option list ->
  slot_multi:bool list ->
  Yojson.Safe.t list
val v3_typed_outputs :
  return_type:string option ->
  output_operands:(int * string option) list ->
  Yojson.Safe.t list
val v3_map_key_blockers : circuit -> string list
val official_serializer_pin_failures : official_serializer_pin -> string list
val official_serializer_pin_validation_json :
  official_serializer_pin option ->
  bool * bool * string * string list *
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of [> `String of string ] list
               | `Null
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val digest_json :
  Yojson.Safe.t -> [> `String of string ] * [> `String of string ]
val unique_strings : 'a list -> 'a list
val duplicate_strings : 'a list -> 'a list
val issue :
  ?wire_id:string ->
  ?instruction_id:string ->
  ?field:string ->
  ?expected:string ->
  ?observed:string -> category:string -> string -> validation_issue
val opt_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val validation_issue_to_yojson :
  circuit:string ->
  validation_issue -> [> `Assoc of (string * [> `String of string ]) list ]
val source_kind_of_string : string -> source_kind
val source_kind_to_string : source_kind -> string
val role_of_string : string -> wire_role
val role_to_string : wire_role -> string
val opcode_of_string : string -> opcode
val opcode_to_string : opcode -> string
val opcode_scope_blocker : opcode -> string option
val payload_kind : opcode -> string
val required_payload_fields : opcode -> string list
val payload_missing_fields : instruction -> string list
val payload_ready : instruction -> bool
val payload_validation_json :
  instruction ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val official_emitter_payload_json :
  instruction -> [> `Assoc of (string * Yojson.Safe.t) list ]
val wire_of_yojson : [> `Assoc of (string * Yojson.Safe.t) list ] -> wire
val instruction_of_yojson :
  [> `Assoc of (string * Yojson.Safe.t) list ] -> instruction
val wire_ids : wire list -> string list
val missing_wire_ids : wire list -> instruction list -> string list
val missing_payload_instruction_ids : instruction list -> string list
val wire_id_known : wire list -> string -> bool
val wire_by_id : wire list -> string -> wire option
val all_instruction_output_wire_ids : instruction list -> string list
val instruction_matches_id : instruction -> string -> bool
val instruction_by_id : instruction list -> string -> instruction option
val instruction_outputs_for_ids :
  instruction list -> string list -> string list
val instruction_outputs_wire : instruction list -> string -> instruction list
val initially_bound_wire : wire -> bool
val input_binding_issues :
  wire list -> instruction list -> validation_issue list
val branch_arm_ids : instruction -> (string list * string list) option
val output_count_for_wire : instruction list -> string list -> string -> int
val branch_guarded_duplicate_output_wire : instruction list -> string -> bool
val boundary_wire_id : circuit -> string -> bool
val sequential_assignment_target_for_wire :
  instruction -> string -> string option
val sequential_internal_assignment_duplicate_output_wire :
  circuit -> string -> bool
val boundary_wire_reference_issues :
  field:string ->
  reason:string -> wire list -> string list -> validation_issue list
val public_input_role_issues :
  wire list -> string list -> validation_issue list
val private_return_wire_issues :
  wire list -> string list -> validation_issue list
val vector_element_type_from_type_text : string option -> string option
val vector_metadata_consistency_issues : wire list -> validation_issue list
val typed_payload_validation_issues : circuit -> validation_issue list
val typed_payload_validation_reasons : circuit -> string list
val typed_model_validation_issues : circuit -> validation_issue list
val typed_model_validation_reasons : circuit -> string list
val opcode_blockers : instruction list -> string list
val field_nonempty :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> bool
val ready_for_raw_encoder :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val circuit_name : circuit -> string
val structural_blockers :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list
         | `List of
             [> `Assoc of (string * [> `String of string ]) list
              | `String of string ]
             list
         | `String of string ])
       list ] ->
  wire list -> instruction list -> string list
val circuit_of_yojson :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `String of string ])
       list ] ->
  circuit
val model_of_encoder_input :
  ?source_encoder_input:string ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of (string * [> `Bool of bool ]) list
                    | `List of
                        [> `Assoc of (string * Yojson.Safe.t) list
                         | `String of string ]
                        list
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ] ->
  model
val wire_to_yojson : wire -> [> `Assoc of (string * Yojson.Safe.t) list ]
val instruction_to_yojson :
  instruction -> [> `Assoc of (string * Yojson.Safe.t) list ]
val circuit_official_blockers : circuit -> string list
val circuit_validation_issues : circuit -> validation_issue list
val circuit_validation_json :
  circuit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * [> `String of string ]) list
              | `String of string ]
             list
         | `String of string ])
       list ]
val circuit_to_yojson :
  circuit ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of
                   [> `Assoc of (string * [> `String of string ]) list
                    | `String of string ]
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val phase_scope_candidates : circuit list -> circuit list
val scope_blocked : circuit list -> circuit list
val model_validation_issues : model -> validation_issue list
val model_validation_status : model -> string
val model_validation_json :
  model ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Bool of bool
                    | `Int of int
                    | `List of
                        [> `Assoc of (string * [> `String of string ]) list
                         | `String of string ]
                        list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `String of string ])
       list ]
val model_status : model -> string
val model_blocking_reasons : model -> string list
val to_yojson_from_encoder_input :
  ?source_encoder_input:string ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of (string * [> `Bool of bool ]) list
                    | `List of
                        [> `Assoc of (string * Yojson.Safe.t) list
                         | `String of string ]
                        list
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ] ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Bool of bool
                          | `Int of int
                          | `List of
                              [> `Assoc of
                                   (string * [> `String of string ]) list
                               | `String of string ]
                              list
                          | `String of string ])
                        list
                    | `String of string ]
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Bool of bool
                          | `Int of int
                          | `List of
                              [> `Assoc of
                                   (string * [> `String of string ]) list
                               | `String of string ]
                              list
                          | `String of string ])
                        list
                    | `Bool of bool
                    | `Int of int
                    | `List of
                        [> `Assoc of (string * Yojson.Safe.t) list
                         | `String of string ]
                        list
                    | `Null
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val to_yojson :
  ?source_encoder_input:string ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Bool of bool
                          | `Int of int
                          | `List of
                              [> `Assoc of
                                   (string * [> `String of string ]) list
                               | `String of string ]
                              list
                          | `String of string ])
                        list
                    | `String of string ]
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Bool of bool
                          | `Int of int
                          | `List of
                              [> `Assoc of
                                   (string * [> `String of string ]) list
                               | `String of string ]
                              list
                          | `String of string ])
                        list
                    | `Bool of bool
                    | `Int of int
                    | `List of
                        [> `Assoc of (string * Yojson.Safe.t) list
                         | `String of string ]
                        list
                    | `Null
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val summary_json :
  ?artifact:string ->
  ?map_artifact:string ->
  [> `Assoc of
       (string * ([> `Int of int | `Null | `String of string ] as 'a)) list ] ->
  [> `Assoc of (string * 'a) list ]
val render :
  ?source_encoder_input:string -> Midnight_ir.t -> string
val source_ref_field : instruction -> Yojson.Safe.t
val wire_map_row :
  circuit_name:string ->
  'a ->
  wire ->
  [> `Assoc of (string * [> `Int of 'a | `Null | `String of string ]) list ]
val instruction_map_row :
  circuit_name:string ->
  int -> instruction -> [> `Assoc of (string * Yojson.Safe.t) list ]
val circuit_map_rows :
  int -> circuit -> [> `Assoc of (string * Yojson.Safe.t) list ] list
val map_rows : model -> [> `Assoc of (string * Yojson.Safe.t) list ] list
val map_json :
  ?source_encoder_input:string ->
  ?source_emitter_model:string ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `Assoc of (string * Yojson.Safe.t) list ] list
         | `Null
         | `String of string ])
       list ]
val render_map :
  ?source_encoder_input:string ->
  ?source_emitter_model:string -> Midnight_ir.t -> string
type official_text_wire_node = {
  ast_wire_index : int;
  ast_wire_id : string;
  ast_wire_type : string option;
  ast_wire_role : string;
  ast_wire_source : string;
}
type official_text_instruction_node = {
  ast_instruction_index : int;
  ast_instruction_id : string;
  ast_wire_opcode : opcode;
  ast_payload_kind : string;
  ast_input_wire_ids : string list;
  ast_output_wire_ids : string list;
  ast_payload_digest : string option;
  ast_source_instruction_ref : Yojson.Safe.t option;
  ast_official_emitter_payload : Yojson.Safe.t;
}
type official_text_circuit_ast = {
  ast_contract : string;
  ast_circuit : string;
  ast_return_type : string option;
  ast_wires : official_text_wire_node list;
  ast_instructions : official_text_instruction_node list;
}
val official_text_candidate_path : string -> string
val official_text_candidate_map_path : string -> string
val bracketed : string list -> string
val role_label : wire_role option -> string
val wire_source_label : wire -> string
val payload_digest_string : instruction -> string option
val official_text_wire_node : int -> wire -> official_text_wire_node
val official_text_instruction_node :
  int -> instruction -> official_text_instruction_node
val official_text_circuit_ast :
  contract:string -> circuit -> official_text_circuit_ast
val official_text_ast_line_count : official_text_circuit_ast -> int
val official_text_wire_node_json :
  official_text_wire_node ->
  [> `Assoc of (string * [> `Int of int | `Null | `String of string ]) list ]
val official_text_instruction_node_json :
  official_text_instruction_node ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val official_text_ast_json :
  official_text_circuit_ast ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val official_text_wire_line : official_text_wire_node -> string
val official_text_instruction_line : official_text_instruction_node -> string
val supported_official_text_opcodes : opcode list
val supported_official_text_opcode : opcode -> bool
val supported_official_text_opcode_rows :
  unit ->
  [> `List of [> `Assoc of (string * [> `String of string ]) list ] list ]
val unsupported_official_text_opcode_rows :
  circuit -> [> `Assoc of (string * [> `String of string ]) list ] list
val official_text_payloads_ready : circuit -> bool
val official_text_candidate_text : official_text_circuit_ast -> string
val official_text_candidate_validation_json :
  circuit ->
  'a option ->
  string ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of
             [> `Assoc of (string * [> `String of string ]) list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val official_text_candidate_line_mappings :
  official_text_circuit_ast ->
  [> `Assoc of (string * Yojson.Safe.t) list ] list
val official_text_candidate_map_json :
  source_official_emitter:string ->
  official_text_circuit_ast ->
  ([> `Bool of bool
    | `Int of int
    | `List of [> `Assoc of (string * Yojson.Safe.t) list ] list
    | `String of string ]
   as 'a) ->
  [> `Assoc of (string * 'a) list ]
val official_ir_source_candidate_path : ?ir_major:int -> string -> string
val official_ir_source_candidate_map_path : ?ir_major:int -> string -> string
val string_has_suffix : suffix:string -> string -> bool
val top_level_comma : string -> int option
val map_type_parts : string option -> (string * string) option
val map_shaped_type : string option -> bool
val parse_int_opt : string -> int option
val bytes_width_of_type : string option -> int option
val bytes_width_of_type_allow_empty : string option -> int option
val uint_bits_of_type : string option -> int option
val vector_element_type : string option -> string option
val repeat_value : int -> 'a -> 'a list
val single_byte_field_widths : int -> int list
val repeat_list : int -> 'a list -> 'a list
val field_byte_widths_for_bytes : int -> (int list, string) result
val field_byte_widths_for_type : string option -> (int list, string) result
val native_field_identity_byte_widths : int list
val data_identity_semantics_blocker : string
val data_boundary_semantics_blocker : string
val field_byte_widths_for_identity_type :
  string option -> (int list, string) result
val field_byte_widths_for_conditional_type :
  string option -> (int list, string) result
val scalarized_vector_element_field_byte_widths :
  string -> (int list, string) result
val vector_field_byte_widths :
  element_type:string -> count:int -> (int list, string) result
val wire_vector_element_type : wire -> string option
val native_field_vector_wire : wire -> bool
val wire_vector_field_byte_widths : wire -> (int list, string) result
val field_bit_widths_for_wire_type : string option -> int list -> int list
val field_bit_widths_for_wire : wire -> int list -> int list
val json_int_list : 'a list -> [> `List of [> `Int of 'a ] list ]
val json_string_value :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val json_bool_value :
  'a -> [> `Assoc of ('a * [> `Bool of 'b ]) list ] -> 'b option
val json_int_value :
  'a ->
  [> `Assoc of ('a * [> `Int of int | `Intlit of string ]) list ] ->
  int option
val reference_input_output_wire_ids : instruction -> (string * string) option
val equivalent_reference_wire_ids : circuit -> String.t -> String.t list
val length_property_static_vector_receiver : instruction -> String.t -> bool
val length_property_static_fixed_bytes_receiver :
  instruction -> String.t -> bool
val vector_typed_wire : circuit -> string -> bool
val wire_consumers : circuit -> string -> instruction list
val includes_call_static_vector_receiver : instruction -> String.t -> bool
val index_access_static_vector_receiver : instruction -> String.t -> bool
val vector_wire_static_length_receiver : circuit -> String.t -> bool
val vector_wire_supported_collection_receiver : circuit -> String.t -> bool
val reference_source_and_output :
  instruction -> (string option * string option) option
val vector_reference_static_length_only : circuit -> instruction -> bool
val vector_reference_supported_collection_only :
  circuit -> instruction -> bool
val assignment_bookkeeping_dependency : instruction -> String.t -> bool
val branch_bookkeeping_dependency : instruction -> String.t -> bool
val return_bookkeeping_dependency : instruction -> String.t -> bool
val branch_return_source_wire : instruction -> string option
val identity_type_argument : string -> string option
val normalized_helper_function_name : string -> string
val crypto_helper_function_name : string -> bool
val ir_source_function_call_blocker : string -> string
val slice_range_cuts_field : offset:int -> width:int -> int list -> bool
val fixed_bytes_slice_receiver_payload :
  instruction -> String.t -> (int * int * int) option
val fixed_bytes_slice_receiver : instruction -> String.t -> bool
val fixed_bytes_slice_requires_byte_split : instruction -> String.t -> bool
val fixed_bytes_concat_receiver_payload :
  instruction -> String.t -> (int list * int) option
val fixed_bytes_concat_receiver : instruction -> String.t -> bool
val fixed_bytes_concat_requires_byte_split : instruction -> String.t -> bool
val single_byte_index_access_receiver : instruction -> String.t -> bool
val fixed_bytes_return_receiver : instruction -> String.t -> bool
val fixed_bytes_byte_split_receiver : instruction -> String.t -> bool
val fixed_bytes_supported_receiver : instruction -> String.t -> bool
val fixed_bytes_typed_wire : circuit -> string -> bool
val assignment_source_and_output : instruction -> (string * string) option
val vector_return_receiver : instruction -> String.t -> bool
val vector_wire_same_static_shape : circuit -> string -> string -> bool
val vector_wire_return_only_with_seen :
  circuit -> String.t list -> String.t -> bool
val vector_reference_return_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val vector_assignment_return_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val vector_public_input_return_only : circuit -> String.t -> bool
val supported_scalarized_vector_element_type : String.t -> bool
val wire_vector_return_field_byte_widths : wire -> (int list, string) result
val vector_public_input_return_blocker : circuit -> String.t -> string option
val identity_source_and_output :
  instruction -> (string * string * string) option
val fixed_bytes_wire_type_equals : circuit -> string -> string -> bool
val field_typed_wire : circuit -> string -> bool
val boolean_typed_wire : circuit -> string -> bool
val raw_data_wire : wire -> bool
val raw_data_wire_id : circuit -> string -> bool
val native_field_identity_source_wire : circuit -> string -> bool
val field_identity_receiver : instruction -> String.t -> bool
val wire_producers : circuit -> string -> instruction list
val wire_depends_on_raw_data_wire : circuit -> string list -> string -> bool
val raw_data_identity_instruction : circuit -> instruction -> bool
val wire_depends_on_raw_data_identity :
  circuit -> string list -> string -> bool
val instruction_depends_on_raw_data_identity : circuit -> instruction -> bool
val raw_data_boundary_instruction : circuit -> instruction -> bool
val field_conditional_branch_receiver :
  circuit -> instruction -> String.t -> bool
val field_branch_return_arm_wire : circuit -> string -> string option
val field_branch_return_receiver : circuit -> instruction -> String.t -> bool
val field_branch_return_reject_receiver :
  circuit -> instruction -> String.t -> bool
val instruction_is_branch_arm : circuit -> instruction -> bool
val field_return_receiver : circuit -> instruction -> String.t -> bool
val field_ledger_write_receiver : circuit -> instruction -> String.t -> bool
val native_scalar_field_wire_id : circuit -> string -> bool
val selected_branch_ledger_write_target_supported : circuit -> string -> bool
val disclosed_ledger_assignment_for_operation :
  circuit -> string -> (string * string) option
val disclosed_ledger_assignments_for_operations :
  circuit -> string list -> (string * string) list option
val selected_branch_assignment_targets : ('a * 'b) list -> 'b list
val selected_branch_targets_unique : String.t list -> bool
val selected_branch_ledger_write_shape_supports_operation :
  circuit -> String.t -> bool
val field_selected_branch_ledger_write_receiver :
  circuit -> instruction -> String.t -> bool
val field_scalar_equality_receiver :
  circuit -> instruction -> String.t -> bool
val field_vector_includes_needle_receiver :
  circuit -> instruction -> String.t -> bool
val field_wire_native_receiver_with_seen :
  circuit -> String.t list -> String.t -> bool
val field_reference_native_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val field_assignment_native_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val field_public_input_native_only : circuit -> String.t -> bool
val fixed_bytes_wire_supported_byte_split_receiver_with_seen :
  circuit -> String.t list -> String.t -> bool
val fixed_bytes_reference_byte_split_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val fixed_bytes_assignment_byte_split_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val fixed_bytes_identity_byte_split_only_with_seen :
  circuit -> String.t list -> instruction -> String.t -> bool
val fixed_bytes_wire_supported_byte_split_receiver :
  circuit -> String.t -> bool
val fixed_bytes_reference_byte_split_only :
  circuit -> instruction -> String.t -> bool
val fixed_bytes_public_input_byte_split_only : circuit -> String.t -> bool
val vector_public_input_static_length_only : circuit -> String.t -> bool
val vector_public_input_supported_collection_only :
  circuit -> String.t -> bool
val trim_ascii : string -> string
val parse_simple_quoted_literal : string -> (string, string) result
val parse_pad_literal :
  expected_width:int -> string -> (string, string) result
val parse_byte_constant :
  expected_width:int ->
  [> `String of string ] option -> (string, string) result
val parse_boolean_constant :
  [> `Bool of bool | `String of string ] option -> (bool, string) result
val hex_of_bytes : string -> string
val all_decimal_digits : string -> bool
val normalize_decimal_digits : string -> string
val parse_uint_constant :
  [> `Int of int | `Intlit of string | `String of string ] option ->
  (string, string) result
val parse_uint_literal_digits :
  [> `Int of int | `Intlit of string | `String of string ] option ->
  (string, string) result
val parse_field_decimal :
  ?missing_reason:string ->
  negative_reason:string ->
  malformed_reason:string ->
  out_of_range_reason:string ->
  json_unsupported_reason:string ->
  [> `Int of int | `Intlit of string | `String of string ] option ->
  (string, string) result
val parse_field_constant :
  ?missing_reason:string ->
  [> `Int of int | `Intlit of string | `String of string ] option ->
  (string, string) result
val parse_field_literal : Yojson.Safe.t option -> (string, string) result
val decimal_divmod_small : string -> int -> string * int
val decimal_to_fixed_width_bytes :
  width:int -> string -> (string, string) result
val field_decimal_to_fixed_width_bytes :
  context:string -> string -> (string, string) result
val split_bytes_by_widths :
  int list -> string -> (string list, string) result
type official_ir_source_candidate = {
  ir_source_ready : bool;
  ir_source_blockers : string list;
  ir_source_json : Yojson.Safe.t option;
  ir_source_text : string;
  ir_source_map : Yojson.Safe.t option;
  ir_source_path : string option;
  ir_source_map_path : string option;
  ir_source_instruction_count : int;
  ir_source_num_inputs : int;
}
val uint64_upper_bound : Z.t
type uint_range = { uint_min : Z.t; uint_max : Z.t; }
val uint_range_exact : Z.t -> uint_range
val uint_range_select : uint_range -> uint_range -> uint_range
val uint_range_intersect : uint_range -> uint_range -> uint_range option
val uint_range_add : uint_range -> uint_range -> uint_range
val uint_range_add_delta : uint_range -> Z.t -> uint_range
val uint_range_subtract_delta : uint_range -> Z.t -> uint_range
val uint_range_subtract_one : uint_range -> uint_range
val uint_range_positive_exact : uint_range -> Z.t option
val uint_range_is_uint64_safe : uint_range -> bool
val uint_range_min_at_least : Z.t -> uint_range -> bool
val uint_range_cardinality_at_most : int -> uint_range -> bool
val uint_range_values : uint_range -> Z.t list
type ir_source_emit_context = {
  mutable next_index : int;
  mutable instructions_rev : Yojson.Safe.t list;
  mutable instruction_mappings_rev : Yojson.Safe.t list;
  mutable pending_reserve_rev : int list list;
  mutable ir_source_dest_log_rev : int list list;
  mutable memory_layout_rev : Yojson.Safe.t list;
  mutable sequence : int;
  mutable skipped_operation_ids : string list;
  wire_indices : (string, int list) Hashtbl.t;
  wire_widths : (string, int list) Hashtbl.t;
  wire_uint_ranges : (string, uint_range) Hashtbl.t;
  wire_byte_constants : (string, string) Hashtbl.t;
  map_lookup_selected_entry_commitment_indices : (string, int list) Hashtbl.t;
  mutable transcript_binding_model : bool;
  write_value_indices : (string, int list) Hashtbl.t;
  deferred_ledger_read_indices : (string, int list) Hashtbl.t;
  map_lookup_membership_proof_indices : (string, int list) Hashtbl.t;
  map_lookup_selected_value_membership_binding_indices :
    (string, int list) Hashtbl.t;
  search_index_compacts : string list;
  mutable working_branch_selection_lowered : bool;
  mutable working_branch_search_selection_lowered : bool;
  mutable working_branch_unlowered_mutable_selection_seen : bool;
  mutable reject_guard_assert_lowered : bool;
  mutable blockers : string list;
  wire_epochs : (string, int) Hashtbl.t;
  mutable skipped_epoch : int;
  mutable touched_rev : string list;
  mutable ir_source_attempt_count : int;
  mutable ir_source_skip_count : int;
}
exception Ir_source_deferred
val make_ir_source_context :
  num_inputs:int ->
  search_index_compacts:string list -> ir_source_emit_context
val add_ir_source_blocker : ir_source_emit_context -> string -> unit
val add_ir_source_blocker_or_defer : ir_source_emit_context -> string -> unit
val mark_operation_skipped : ir_source_emit_context -> string -> unit
val instruction_skipped : ir_source_emit_context -> instruction -> bool
val reserve_memory_indices : ir_source_emit_context -> int -> int list
val wire_layout_json :
  binding_kind:string ->
  wire ->
  int list ->
  int list ->
  [> `Assoc of
       (string *
        [> `List of [> `Int of int ] list | `Null | `String of string ])
       list ]
val set_wire_memory :
  ir_source_emit_context ->
  binding_kind:string -> circuit -> string -> int list -> int list -> unit
val v3_input_slot_types :
  num_inputs:int ->
  ir_source_emit_context ->
  circuit ->
  string option list
val v3_output_operands :
  ir_source_emit_context ->
  circuit ->
  Yojson.Safe.t list ->
  (int * string option) list
val set_wire_uint_range :
  ir_source_emit_context -> string -> uint_range -> unit
val set_wire_uint_exact : ir_source_emit_context -> string -> Z.t -> unit
val wire_uint_range : ir_source_emit_context -> string -> uint_range option
val set_wire_byte_constant :
  ir_source_emit_context -> string -> string -> unit
val wire_byte_constant : ir_source_emit_context -> string -> string option
val wire_memory :
  ir_source_emit_context -> string -> (int list, string) result
val wire_widths :
  ir_source_emit_context -> circuit -> string -> (int list, string) result
val wire_widths_for_scalarized_vector_element_output :
  ir_source_emit_context ->
  circuit -> string -> String.t -> (int list, string) result
val add_ir_source_instruction :
  ?source_instruction:instruction ->
  ?output_kind:string ->
  ?output_wire_id:string ->
  ?output_value_name:string ->
  ?output_source_name:string ->
  ?output_type:string ->
  ?mapping_fields:(string * Yojson.Safe.t) list ->
  ir_source_emit_context -> Yojson.Safe.t -> unit
val emit_load_imm :
  ?source_instruction:instruction -> ir_source_emit_context -> string -> int
val emit_uint64_imm :
  ?source_instruction:instruction ->
  ir_source_emit_context -> int -> (int, string) result
val emit_uint64_z_imm :
  ?source_instruction:instruction ->
  ir_source_emit_context -> Z.t -> (int, string) result
val emit_copy :
  ?source_instruction:instruction -> ir_source_emit_context -> int -> int
val emit_cond_select :
  ?source_instruction:instruction ->
  ir_source_emit_context -> bit:int -> a:int -> b:int -> int
val emit_test_eq :
  ?source_instruction:instruction ->
  ir_source_emit_context -> a:int -> b:int -> int
val emit_not :
  ?source_instruction:instruction -> ir_source_emit_context -> a:int -> int
val emit_boolean_and :
  ?source_instruction:instruction ->
  ir_source_emit_context -> int list -> (int, string) result
val emit_boolean_or :
  ?source_instruction:instruction ->
  ir_source_emit_context -> int list -> (int, string) result
val emit_less_than :
  ?source_instruction:instruction ->
  ir_source_emit_context -> a:int -> b:int -> bits:int -> int
val emit_constrain_bits : ir_source_emit_context -> int -> int -> unit
val emit_wire_constrain_bits :
  ir_source_emit_context -> wire -> int list -> int list -> unit
val emit_assert :
  ?source_instruction:instruction -> ir_source_emit_context -> int -> unit
val emit_declare_pub_input : ir_source_emit_context -> int -> unit
val emit_pi_skip : ir_source_emit_context -> int -> int -> unit
val emit_persistent_hash :
  ?source_instruction:instruction ->
  ir_source_emit_context ->
  alignment:Yojson.Safe.t list ->
  inputs:int list -> output_count:int -> int list
val emit_output :
  ?source_instruction:instruction ->
  ?output_kind:string ->
  ?output_wire_id:string ->
  ?output_value_name:string ->
  ?output_source_name:string ->
  ?output_type:string ->
  ?mapping_fields:(string * Yojson.Safe.t) list ->
  ir_source_emit_context -> int -> unit
val emit_output_for_wire :
  ?source_instruction:instruction ->
  output_kind:string -> ir_source_emit_context -> wire -> int -> unit
val alignment_json_for_type :
  string ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `Int of int | `String of string ]) list
          | `String of string ])
        list ],
   string)
  result
val hash_alignment_json_for_type :
  string option ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `Int of int | `String of string ]) list
          | `String of string ])
        list ],
   string)
  result
val map_snapshot_commitment_binding_kind : string
val map_snapshot_commitment_digest_algorithm : string
val map_snapshot_commitment_type : string
val map_snapshot_commitment_widths : int list
val map_selected_entry_commitment_binding_kind : string
val map_selected_entry_commitment_digest_algorithm : string
val map_selected_entry_commitment_type : string
val map_selected_entry_commitment_widths : int list
val map_membership_proof_binding_kind : string
val map_membership_proof_status : string
val map_membership_proof_semantic_blocker : string
val map_membership_proof_semantic_status : string
val map_membership_proof_contract_status : string
val map_membership_proof_type : string
val map_membership_proof_widths : int list
val map_selected_value_membership_binding_kind : string
val map_selected_value_membership_binding_status : string
val map_selected_value_membership_binding_contract_status : string
val map_selected_value_membership_binding_semantic_blocker : string
val map_selected_value_membership_binding_semantic_status : string
val map_selected_value_membership_binding_hash_algorithm : string
val map_selected_value_membership_binding_hash_status : string
val map_selected_value_membership_binding_assertion_failure_code : string
val map_selected_value_membership_binding_type : string
val map_selected_value_membership_binding_widths : int list
val data_constr_extraction_binding_kind : string
val data_constr_semantic_blocker : string
val data_constr_semantic_blockers : string list
val data_constr_expected_argument_types : string -> string list option
val data_constr_wire_type : circuit -> string -> string option
val data_constr_payload_argument_wire_ids :
  [> `Assoc of (string * [> `List of [> `String of 'a ] list ]) list ] ->
  'a list
val data_constr_result_type :
  [> `Assoc of (string * [> `String of string ]) list ] ->
  circuit -> string -> string option
val data_constr_result_widths :
  string -> string option -> (int list, string) result
val data_constr_argument_types_match :
  circuit -> string list -> string list -> bool
val raw_data_wire_is_data_constr_extraction_input :
  circuit -> String.t -> bool
val data_constr_extraction_inputs :
  circuit -> (string * string * string * string option * int list) list
val host_call_callback_name :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
val witness_callback_return_inputs :
  circuit ->
  (string * string option * string * string option * int list) list
val map_lookup_selected_value_inputs :
  circuit -> (string * string * string option * int list) list
val map_lookup_snapshot_commitment_inputs :
  circuit -> (string * string * int list) list
val map_lookup_selected_entry_commitment_inputs :
  circuit ->
  (string * string * string * string * string option * string option *
   int list * int list * int list)
  list
val map_lookup_membership_proof_inputs :
  circuit -> (string * string * string * string * int list) list
val map_lookup_selected_value_membership_binding_inputs :
  circuit -> (string * string * string * string * int list) list
val initialize_proof_inputs : ir_source_emit_context -> circuit -> int
val initialize_constant_wire :
  ir_source_emit_context -> circuit -> wire -> unit
val initialize_constants : ir_source_emit_context -> circuit -> unit
val lower_reference_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_persistent_hash_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val wire_type : circuit -> string -> string option
val lower_function_call_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val scalar_wire_memory :
  ir_source_emit_context -> string -> (int, string) result
val payload_type_or_wire_type :
  [> `Assoc of ('a * [> `String of string ]) list ] ->
  'a -> circuit -> string -> string option
val lower_conditional_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_length_property_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val split_vector_field_indices :
  element_widths:'a list ->
  count:int -> 'b list -> 'a list -> ('b list list, string) result
val lower_includes_call_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val index_access_consumes_index_wire : instruction -> String.t -> bool
val wire_consumers_all_index_access : circuit -> String.t -> bool
val uint_literal_wire_value : circuit -> string -> int option
val uint_literal_wire_digits :
  circuit -> string -> (string, string) result option
val uint_positive_literal_delta :
  circuit -> string -> uint_range -> Z.t option
val binary_subtract_one_index_adapter :
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:String.t -> bool
val index_access_one_based_source_wire : circuit -> String.t -> string option
val emit_index_range_assertions :
  ir_source_emit_context ->
  instruction -> index:int -> count:int -> one_based:bool -> unit
val index_positions : count:int -> one_based:bool -> int list
val select_indexed_field :
  ir_source_emit_context ->
  instruction -> conditions:int list -> int list -> (int, string) result
val lower_index_access_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val field_aligned_slice_fields :
  indices:'a list ->
  widths:int list ->
  offset:int -> width:int -> ('a list * int list, string) result
val emit_constant_fixed_bytes_slice :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  source_wire_id:string ->
  source_width:int ->
  offset:int ->
  width:int -> output_wire_id:string -> output_widths:int list -> bool
val emit_constant_fixed_bytes_slice_from_decl :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  source_wire_id:string ->
  source_type:string option ->
  source_width:int ->
  offset:int ->
  width:int -> output_wire_id:string -> output_widths:int list -> bool
val lower_slice_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val emit_bytes_binding :
  ?source_instruction:instruction ->
  ir_source_emit_context ->
  circuit -> binding_kind:string -> string -> int list -> string -> unit
val literal_instruction_for_output : circuit -> string -> instruction option
val string_literal_payload_value :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> ('a, string) result
val compile_time_fixed_bytes_for_wire :
  ir_source_emit_context ->
  circuit -> string -> string -> (string, string) result
val constant_bytes_concat_payload :
  ir_source_emit_context ->
  circuit ->
  string list -> string list -> string option -> (string, string) result
type mixed_byte_split_concat_component =
    Mixed_byte_split_copy of int list
  | Mixed_byte_split_constant of string
val mixed_byte_split_concat_components :
  ir_source_emit_context ->
  circuit ->
  string list ->
  string list ->
  (int list * int list * int list) list ->
  string option -> (mixed_byte_split_concat_component list, string) result
val emit_mixed_byte_split_concat :
  ?source_instruction:instruction ->
  ir_source_emit_context ->
  mixed_byte_split_concat_component list -> int list
val constant_bytes_from_mixed_components :
  mixed_byte_split_concat_component list option -> string option
val lower_bytes_concat_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val payload_or_wire_type :
  [> `Assoc of ('a * [> `String of String.t ]) list ] ->
  'a ->
  circuit -> string -> mismatch_reason:'b -> (String.t option, 'b) result
val binary_left_type :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit -> string -> (String.t option, string) result
val binary_right_type :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit -> string -> (String.t option, string) result
val binary_result_type :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit -> string -> (String.t option, string) result
val require_binary_boolean_result :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit ->
  string ->
  missing_reason:string -> unsupported_reason:string -> (unit, string) result
val uint_binary_bits :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> (int, string) result
val boolean_binary_types :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> (unit, string) result
val scalar_equality_binary_types :
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  circuit ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> (unit, string) result
val binary_op_wire_alignment :
  instruction ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> (unit, string) result
val lower_fixed_bytes_equality_instruction :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of string ]) list ] ->
  op:string ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> bool
val lower_subtract_one_index_adapter_instruction :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of String.t ]) list ] ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:String.t -> bool
val uint_arithmetic_operator_canonical : string -> string option
type uint_arithmetic_constant_fold =
    Uint_arithmetic_not_constant
  | Uint_arithmetic_folded of string
  | Uint_arithmetic_blocked of string
val uint64_type : string
val z_of_uint_digits : string -> (Z.t, string) result
val uint_arithmetic_constant_fold_decision :
  [> `Assoc of (string * [> `String of string ]) list ] ->
  circuit ->
  op:string ->
  left_wire_id:string ->
  right_wire_id:string ->
  output_wire_id:string -> uint_arithmetic_constant_fold
val lower_constant_uint_arithmetic_instruction :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of string ]) list ] ->
  op:string ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> bool
val uint_arithmetic_policy_blocker :
  [> `Assoc of (string * [> `String of string ]) list ] ->
  circuit ->
  op:string ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> string option
val uint_add_delta_overflow_blocker : Z.t -> string
val uint_add_delta_range_too_wide_blocker : Z.t -> string
val uint_subtract_delta_underflow_blocker : Z.t -> string
val uint_subtract_delta_overflow_blocker : Z.t -> string
val uint_subtract_delta_range_too_wide_blocker : Z.t -> string
val uint_add_delta_binding_kind : Z.t -> string
val uint_subtract_delta_binding_kind : Z.t -> string
val emit_bounded_uint64_add_delta :
  ir_source_emit_context ->
  instruction ->
  source_index:int ->
  source_range:uint_range -> delta:Z.t -> (int, string) result
val emit_bounded_uint64_subtract_delta :
  ir_source_emit_context ->
  instruction ->
  source_index:int ->
  source_range:uint_range -> delta:Z.t -> (int, string) result
val lower_bounded_uint64_add_delta_instruction :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of string ]) list ] ->
  op:string ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> bool
val lower_bounded_uint64_subtract_delta_instruction :
  ir_source_emit_context ->
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of string ]) list ] ->
  op:string ->
  left_wire_id:string ->
  right_wire_id:string -> output_wire_id:string -> bool
val lower_binary_op_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val wire_role : circuit -> string -> wire_role option
val map_lookup_semantic_blockers :
  snapshot_commitment_bound:bool ->
  membership_proof_input_bound:bool ->
  selected_value_membership_binding_input_bound:bool -> string list
val map_lookup_duplicate_key_policy : string
val map_lookup_duplicate_key_policy_status : string
val map_lookup_required_evidence : string list
val map_lookup_wire_role_supported : wire_role option -> bool
type map_lookup_wire_role_resolution =
    Map_lookup_wire_unresolved
  | Map_lookup_wire_not_map
  | Map_lookup_wire_role_unsupported of wire_role option
  | Map_lookup_wire_role_supported of wire_role option
val map_lookup_wire_role_resolution :
  circuit -> String.t -> map_lookup_wire_role_resolution
val map_lookup_wire_blockers : circuit -> String.t -> string list
val map_lookup_wire_resolved_role : circuit -> String.t -> wire_role option
val data_constr_extraction_input_bound :
  circuit -> instruction_id:String.t -> output_wire_id:String.t -> bool
val data_constr_result_type_blockers : string -> string option -> string list
val data_constr_presemantic_blockers : circuit -> instruction -> string list
val data_constr_static_blockers : circuit -> instruction -> string list
val lower_data_constr_call_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val map_lookup_snapshot_commitment_bound :
  circuit -> instruction_id:String.t -> map_wire_id:String.t -> bool
val map_lookup_membership_proof_input_bound :
  circuit ->
  instruction_id:String.t ->
  map_wire_id:String.t ->
  key_wire_id:String.t -> output_wire_id:String.t -> bool
val map_lookup_membership_proof_bound :
  circuit ->
  instruction_id:String.t ->
  map_wire_id:String.t ->
  key_wire_id:String.t -> output_wire_id:String.t -> bool
val map_lookup_selected_value_membership_binding_input_bound :
  circuit ->
  instruction_id:String.t ->
  map_wire_id:String.t ->
  key_wire_id:String.t -> output_wire_id:String.t -> bool
val emit_map_lookup_selected_entry_commitment_assertion :
  ir_source_emit_context ->
  instruction ->
  key_wire_id:string ->
  output_wire_id:string ->
  key_type:string option -> value_type:string option -> unit
val emit_map_lookup_selected_value_membership_binding_assertion :
  ir_source_emit_context ->
  instruction -> output_wire_id:string -> value_type:string option -> bool
val lower_map_lookup_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val map_insert_promoted_status : string
val map_insert_structured_output_policy : string
val map_insert_map_wire : circuit -> instruction -> string -> wire option
val map_insert_map_wire_id :
  circuit -> instruction -> string -> string option
val map_insert_map_wire_ledger_write : circuit -> string -> bool
val map_insert_payload_value_type :
  [> `Assoc of (string * [> `String of string ]) list ] ->
  circuit -> string -> string option
val map_insert_declared_types :
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `String of string ]) list ] ->
  map_name:string ->
  key_wire_id:string -> value_wire_id:string -> string option * string option
val map_insert_type_width_blocker :
  field:string -> string option -> string list
val map_insert_type_widths :
  field:string -> string option -> (int list, string) result
val map_insert_supported_shape_blockers :
  circuit ->
  instruction ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] ->
  string list
val emit_map_insert_field_outputs :
  ir_source_emit_context ->
  instruction ->
  map_name:string ->
  wire_id:string ->
  typ:string option ->
  field:string ->
  operation:string ->
  source_operation:string ->
  semantics:string -> widths:int list -> indices:int list -> unit
val lower_map_insert_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val literal_value : [> `Assoc of (string * 'a) list ] -> 'a option
val decimal_literal_value :
  [> `Int of int | `Intlit of string | `String of string ] option ->
  (string, string) result
val bool_literal_value :
  [> `Bool of bool | `String of string ] option -> (bool, string) result
val string_literal_value : [> `String of 'a ] option -> ('a, string) result
val emit_literal_bytes :
  ir_source_emit_context ->
  circuit -> instruction -> string -> int list -> string -> string -> unit
val lower_literal_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_unary_op_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_assign_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_return_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
type branch_assignment_arm = {
  branch_assignment_source_wire_id : string;
  branch_assignment_output_wire_id : string;
  branch_assignment_disclosure : bool;
}
val branch_assignment_arm : instruction -> branch_assignment_arm option
type branch_assignment_pair = {
  branch_assignment_then_operation_id : string;
  branch_assignment_else_operation_id : string;
  branch_assignment_then_arm : branch_assignment_arm;
  branch_assignment_else_arm : branch_assignment_arm;
}
type branch_ledger_write_selection = {
  branch_selection_pair : branch_assignment_pair;
  branch_selection_output_wire : wire;
  branch_selection_output_widths : int list;
  branch_selection_then_indices : int list;
  branch_selection_else_indices : int list;
}
type branch_assignment_merge_selection = {
  branch_assignment_merge_pair : branch_assignment_pair;
  branch_assignment_merge_output_widths : int list;
  branch_assignment_merge_then_indices : int list;
  branch_assignment_merge_else_indices : int list;
}
type branch_working_binding = {
  branch_working_indices : int list;
  branch_working_widths : int list;
}
type branch_working_tree_result = {
  branch_working_env : (string * branch_working_binding) list;
  branch_working_selected_targets : string list;
  branch_working_skipped_operation_ids : string list;
  branch_working_search_index_assigned : bool;
}
val branch_assignment_output_wire_id : 'a * branch_assignment_arm -> string
val string_list_has_duplicates : String.t list -> bool
val branch_assignment_arms_for_operation_ids :
  circuit -> string list -> (string * branch_assignment_arm) list option
val branch_assignment_arms_and_display_noops_for_operation_ids :
  circuit ->
  string list -> ((string * branch_assignment_arm) list * string list) option
val branch_assignment_pairs :
  (string * branch_assignment_arm) list ->
  (string * branch_assignment_arm) list -> branch_assignment_pair list option
val operation_id_is_reject : circuit -> string -> bool
val operation_id_is_branch_arm : circuit -> string -> bool
val branch_reject_guard_condition_wire_ids : circuit -> string list
val uint_range_refinement_operator :
  string ->
  [> `Equal
   | `Greater_or_equal
   | `Greater_than
   | `Less_or_equal
   | `Less_than
   | `Not_equal ]
  option
type uint_range_constraint = {
  uint_lower_bound : Z.t option;
  uint_upper_bound : Z.t option;
}
val uint_constraint_lower : Z.t -> uint_range_constraint
val uint_constraint_upper : Z.t -> uint_range_constraint
val uint_constraint_exact : Z.t -> uint_range_constraint
val uint_constraint_intersect :
  uint_range_constraint -> uint_range_constraint -> uint_range_constraint
val uint_range_of_constraint : uint_range_constraint -> uint_range option
val uint_guard_constraint_for_var_left :
  assertion_value:bool ->
  [> `Equal
   | `Greater_or_equal
   | `Greater_than
   | `Less_or_equal
   | `Less_than
   | `Not_equal ] ->
  Z.t -> uint_range_constraint option
val uint_guard_constraint_for_var_right :
  assertion_value:bool ->
  [> `Equal
   | `Greater_or_equal
   | `Greater_than
   | `Less_or_equal
   | `Less_than
   | `Not_equal ] ->
  Z.t -> uint_range_constraint option
val uint_guard_boolean_operator : string -> [> `And | `Or ] option
val uint_literal_wire_z : circuit -> string -> (Z.t, string) result
val uint64_wire_id : circuit -> string -> bool
val same_uint_wire_family : circuit -> String.t -> String.t -> bool
val combine_uint_guard_refinements :
  circuit ->
  String.t * uint_range_constraint ->
  String.t * uint_range_constraint ->
  (String.t * uint_range_constraint) option
val refine_uint_wire_range :
  ir_source_emit_context -> circuit -> String.t -> uint_range -> unit
val uint_guard_comparison_refinement :
  circuit ->
  assertion_value:bool ->
  [> `Equal
   | `Greater_or_equal
   | `Greater_than
   | `Less_or_equal
   | `Less_than
   | `Not_equal ] ->
  string -> string -> (string * uint_range_constraint) option
val uint_guard_refinement_from_condition :
  circuit ->
  string -> assertion_value:bool -> (String.t * uint_range_constraint) option
val refine_uint_range_from_branch_reject_guard :
  ir_source_emit_context ->
  circuit -> string -> assertion_matches_condition:bool -> unit
val lower_branch_reject_guard_instruction :
  ir_source_emit_context -> circuit -> instruction -> bool
val branch_assignment_pair_is_disclosed_ledger_write :
  circuit -> branch_assignment_pair -> bool
val branch_assignment_pair_is_working_merge :
  circuit -> branch_assignment_pair -> bool
val validate_branch_ledger_write_selection :
  ir_source_emit_context ->
  circuit ->
  branch_assignment_pair -> (branch_ledger_write_selection, string) result
val validate_branch_ledger_write_selections :
  ir_source_emit_context ->
  circuit ->
  branch_assignment_pair list ->
  (branch_ledger_write_selection list, string) result
val validate_branch_assignment_merge_selection :
  ir_source_emit_context ->
  circuit ->
  branch_assignment_pair ->
  (branch_assignment_merge_selection, string) result
val validate_branch_assignment_merge_selections :
  ir_source_emit_context ->
  circuit ->
  branch_assignment_pair list ->
  (branch_assignment_merge_selection list, string) result
val branch_working_env_find : ('a * 'b) list -> 'a -> 'b option
val branch_working_env_set :
  (String.t * 'a) list -> String.t -> 'a -> (String.t * 'a) list
val branch_working_target_supported : circuit -> string -> bool
val branch_working_target_is_search_index :
  ir_source_emit_context -> circuit -> string -> bool
val branch_working_expression_dependency_wire_ids :
  circuit -> String.t -> String.t list
val branch_working_source_references_target :
  circuit -> String.t -> String.t -> bool
val branch_working_assignment_cross_references_targets :
  circuit -> String.t list -> branch_assignment_arm -> bool
val branch_working_target_ids_for_operation_sequence :
  circuit -> string list -> string list
val branch_working_operation_sequence_has_cross_target_source :
  circuit -> String.t list -> string list -> bool
val branch_working_branch_has_cross_target_source :
  circuit ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  bool
val branch_working_operation_sequence_has_working_effect :
  circuit -> string list -> bool
val branch_working_branch_has_working_effect :
  circuit ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  bool
val mark_unlowered_mutable_branch_selection :
  ir_source_emit_context ->
  circuit ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  unit
val branch_working_operation_sequence_has_search_index_assignment :
  ir_source_emit_context -> circuit -> string list -> bool
val branch_working_branch_has_search_index_assignment :
  ir_source_emit_context ->
  circuit ->
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  bool
val branch_working_binding_for_wire :
  ir_source_emit_context ->
  circuit ->
  (string * branch_working_binding) list ->
  string -> (branch_working_binding, string) result
val branch_working_assignment_binding :
  ir_source_emit_context ->
  circuit ->
  (string * branch_working_binding) list ->
  instruction -> (string * branch_working_binding, string) result
val branch_working_condition_index :
  ir_source_emit_context ->
  circuit ->
  (string * branch_working_binding) list -> string -> (int, string) result
val branch_working_binding_for_target :
  ir_source_emit_context ->
  circuit ->
  (string * branch_working_binding) list ->
  (string * branch_working_binding) list ->
  string -> (branch_working_binding, string) result
val branch_working_result_targets : branch_working_tree_result -> string list
val branch_working_result_skipped : branch_working_tree_result -> string list
val branch_working_operation_id : instruction -> string
val branch_working_eval_operation_sequence :
  ir_source_emit_context ->
  circuit ->
  (String.t * branch_working_binding) list ->
  string list -> (branch_working_tree_result, string) result
val branch_working_eval_branch :
  ir_source_emit_context ->
  circuit ->
  (String.t * branch_working_binding) list ->
  instruction -> (branch_working_tree_result, string) result
val restore_ir_source_instruction_state :
  ir_source_emit_context ->
  next_index:int ->
  sequence:int ->
  instructions_rev:Yojson.Safe.t list ->
  instruction_mappings_rev:Yojson.Safe.t list ->
  pending_reserve_rev:int list list ->
  ir_source_dest_log_rev:int list list -> unit
val lower_branch_working_tree_merge_instruction :
  ir_source_emit_context -> circuit -> instruction -> bool
val lower_branch_ledger_write_instruction :
  ir_source_emit_context -> circuit -> instruction -> bool
val lower_branch_assignment_merge_instruction :
  ir_source_emit_context -> circuit -> instruction -> bool
val lower_host_call_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_reject_instruction : ir_source_emit_context -> instruction -> unit
type branch_return_reject_arm = {
  branch_return_reject_return_operation_id : string;
  branch_return_reject_reject_operation_id : string;
  branch_return_reject_return_wire_id : string;
  branch_return_reject_assertion_matches_condition : bool;
}
val branch_return_reject_arm :
  circuit -> string -> string -> (branch_return_reject_arm, string) result
val lower_branch_return_reject_instruction :
  ir_source_emit_context -> circuit -> instruction -> bool
val lower_branch_return_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val map_lookup_output_wire_ids : instruction list -> string list
val uint_arithmetic_policy_instruction_blocker :
  circuit -> instruction -> string option
val wire_uint_arithmetic_policy_blockers :
  circuit -> string list -> string -> string list
val instruction_uint_arithmetic_policy_blockers :
  circuit -> instruction -> string list
val return_depends_on_map_lookup : circuit -> instruction -> bool
val expression_instruction : instruction -> bool
val lower_ir_source_instruction :
  ir_source_emit_context -> circuit -> instruction -> unit
val source_shape_blocker_promoted_by_working_branch_selection :
  ir_source_emit_context -> string -> bool
val filter_promoted_source_shape_blockers :
  ir_source_emit_context -> string list -> string list
val expression_producer_for_wire : circuit -> string -> instruction option
val operation_expression_input_wire_ids :
  circuit -> instruction -> string list
val lower_expression_dependencies_for_operation :
  ?lowered:(string, unit) Hashtbl.t ->
  ir_source_emit_context -> circuit -> instruction -> unit
val lower_ir_source_operation :
  ?lowered:(string, unit) Hashtbl.t ->
  ir_source_emit_context -> circuit -> instruction -> unit
val branch_reject_guard_has_uint_range_refinement : circuit -> bool
val requires_operation_scoped_expression_lowering : circuit -> bool
val lower_ir_source_instructions :
  ir_source_emit_context -> circuit -> instruction list -> unit
val role_json : wire_role option -> [> `Null | `String of string ]
val map_lookup_static_blockers : circuit -> instruction -> string list
val field_widths_json :
  string option -> [> `List of [> `Int of int ] list | `Null ]
val map_lookup_lowering_evidence_json :
  circuit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of [> `Int of int | `String of string ] list
         | `Null
         | `String of string ])
       list ]
  list
val data_constr_lowering_evidence_json :
  circuit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of [> `Int of int | `Null | `String of string ] list
         | `Null
         | `String of string ])
       list ]
  list
val witness_private_input_lowering_json :
  circuit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of [> `Int of int | `String of string ] list
         | `Null
         | `String of string ])
       list ]
  list
val official_ir_source_candidate_json :
  ?ir_minor:int ->
  ?ir_major:int ->
  contract:string ->
  ?search_index_compacts:string list ->
  ?source_shape_blockers:string list ->
  ?ledger_cells:(string * int) list ->
  circuit -> official_ir_source_candidate
val official_ir_source_candidate_validation_json :
  ?ir_minor:int -> ?ir_major:int ->
  circuit:circuit ->
  official_ir_source_candidate ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Bool of bool
                    | `List of
                        [> `Int of int | `Null | `String of string ] list
                    | `Null
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `String of string ])
       list ]
val circuit_official_text_candidate_json :
  ?ir_minor:int ->
  ?ir_major:int ->
  contract:string ->
  source_official_emitter:string ->
  ?search_index_compacts:string list ->
  ?source_shape_blockers:string list ->
  ?ledger_cells:(string * int) list ->
  circuit -> [> `Assoc of (string * Yojson.Safe.t) list ]
val official_text_status :
  [> `Assoc of (string * [> `Bool of bool ]) list ] list -> string
val official_text_ast_circuits :
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  'a list
val official_text_candidate_file_rows :
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  ('a * 'a * 'a) list
val official_text_candidate_map_file_rows :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `Bool of bool
         | `String of 'a ])
       list ]
  list -> ('a * 'a * string) list
val official_ir_source_candidate_file_rows :
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  ('a * 'a * 'a) list
val official_ir_source_candidate_map_file_rows :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `Bool of bool
         | `String of 'a ])
       list ]
  list -> ('a * 'a * string) list
val official_serializer_contract_json :
  ?official_serializer_pin:official_serializer_pin ->
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `List of [> `String of string ] list
                     | `Null
                     | `String of string ])
                   list
               | `Bool of bool
               | `Int of int
               | `List of
                   [> `Assoc of
                        (string *
                         [> `List of [> `String of string ] list
                          | `String of string ])
                        list
                    | `String of string ]
                   list
               | `Null
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * [> `String of string ]) list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val source_shape_markers_of_text :
  ?search_index_compacts:string list -> string -> string list
val source_shape_markers_of_expression :
  ?search_index_compacts:string list ->
  Midnight_ir.expression -> string list
val source_shape_markers_of_reject :
  ?search_index_compacts:string list ->
  string -> string option -> string list
val expression_references_any_compact :
  string list -> Midnight_ir.expression -> bool
val expression_list_references_any_compact :
  string list -> Midnight_ir.expression list -> bool
val working_target_name :
  String.t list -> Midnight_ir.expression -> string option
val add_unique_string : String.t -> String.t list -> String.t list
val remove_string : String.t -> String.t list -> String.t list
val update_branch_merge_state_after_working_assignment :
  String.t list ->
  String.t list ->
  source_refs_merged:bool ->
  Midnight_ir.expression -> String.t list
val branch_assigned_working_names_of_statement :
  String.t list -> Midnight_ir.statement -> string list
val branch_assigned_working_names_of_statements :
  String.t list -> Midnight_ir.statement list -> string list
val working_assignment_row :
  String.t list ->
  Midnight_ir.statement ->
  (string * Midnight_ir.expression) option
val working_assignment_rows :
  String.t list ->
  Midnight_ir.statement list ->
  (string * Midnight_ir.expression) list option
val working_assignment_names : (String.t * 'a) list -> String.t list
val expression_references_other_branch_targets :
  String.t list -> String.t -> Midnight_ir.expression -> bool
val working_assignment_sources_cross_reference_targets :
  String.t list ->
  (String.t * Midnight_ir.expression) list -> bool
val supported_branch_working_merge_names :
  String.t list ->
  Midnight_ir.statement list ->
  Midnight_ir.statement list -> String.t list
val mutable_branch_state_merge_marker : bool -> string list
val source_shape_markers_of_statement :
  working_compacts:String.t list ->
  search_index_compacts:string list ->
  String.t list ->
  Midnight_ir.statement -> string list * String.t list
val source_shape_markers_of_statements :
  working_compacts:String.t list ->
  search_index_compacts:string list ->
  String.t list ->
  Midnight_ir.statement list -> string list * String.t list
val official_ir_source_source_shape_blockers_for_circuit :
  working_compacts:String.t list ->
  search_index_compacts:string list ->
  Midnight_ir.circuit -> string list
val official_ir_source_source_shape_blockers_by_circuit :
  Midnight_ir.t -> (string * string list) list
val official_text_json :
  ?ir_minor:int ->
  ?ir_major:int ->
  ?official_serializer_pin:official_serializer_pin ->
  ?source_encoder_input:string ->
  ?source_official_emitter:string ->
  ?source_official_emitter_map:string ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string *
                          [> `Bool of bool
                           | `Int of int
                           | `List of [> `String of string ] list
                           | `Null
                           | `String of string ])
                         list
                     | `Bool of bool
                     | `Int of int
                     | `List of
                         [> `Assoc of
                              (string *
                               [> `List of [> `String of string ] list
                                | `String of string ])
                              list
                          | `String of string ]
                         list
                     | `Null
                     | `String of string ])
                   list
               | `Bool of bool
               | `Int of int
               | `List of
                   [> `Assoc of
                        (string *
                         [> `List of [> `String of string ] list
                          | `String of string ])
                        list
                    | `String of string ]
                   list
               | `Null
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val map_lookup_evidence_lowering_summary_json :
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `List of
                              [> `Assoc of
                                   (string *
                                    ([> `List of
                                          [> `String of String.t ] list
                                      | `Null
                                      | `String of String.t ]
                                     as 'a))
                                   list ]
                              list ])
                        list
                    | `Null
                    | `String of String.t ])
                  list ]
             list ])
       list ] ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * 'a) list | `String of String.t ] list
         | `String of string ])
       list ]
val official_text_summary_json :
  ?artifact:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          ([> `List of [> `String of String.t ] list
                            | `Null
                            | `String of String.t ]
                           as 'b))
                         list
                     | `String of String.t ]
                    list
                | `String of string ])
              list
          | `Int of int
          | `List of
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string *
                          [> `List of [> `Assoc of (string * 'b) list ] list
                          ])
                         list
                     | `Null
                     | `String of String.t ])
                   list ]
              list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val official_text_candidate_files :
  Midnight_ir.t -> (string * string * string) list
val official_text_candidate_map_files :
  Midnight_ir.t -> (string * string * string) list
val official_ir_source_candidate_files :
  ?ir_minor:int -> ?ir_major:int -> Midnight_ir.t -> (string * string * string) list
val official_ir_source_candidate_map_files :
  ?ir_minor:int -> ?ir_major:int -> Midnight_ir.t -> (string * string * string) list
val render_official_text :
  ?ir_minor:int ->
  ?ir_major:int ->
  ?official_serializer_pin:official_serializer_pin ->
  ?source_encoder_input:string ->
  ?source_official_emitter:string ->
  ?source_official_emitter_map:string ->
  Midnight_ir.t -> string
