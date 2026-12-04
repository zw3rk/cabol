(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val unique_strings : 'a list -> 'a list
val names_for_storage :
  Midnight_ir.storage_class ->
  Midnight_ir.t -> (string, unit) Hashtbl.t
val find_decl_by_compact :
  Midnight_ir.t ->
  String.t -> Midnight_ir.declaration option
val string_starts_with : string -> string -> bool
val index_of_char_from : string -> int -> char -> int option
val decimal_int : string -> int option
type decimal_integer_literal = {
  literal_text : string;
  literal_negative : bool;
  literal_digits : string;
}
val all_decimal_digits : string -> bool
val normalize_decimal_digits : string -> string
val parse_decimal_integer_literal : string -> decimal_integer_literal option
val uint64_max_decimal : string
val decimal_digits_leq : string -> string -> bool
val decimal_literal_fits_uint64 : decimal_integer_literal -> bool
val uint_literal_json :
  decimal_integer_literal -> [> `Int of int | `Intlit of string ]
val synthetic_occurs_index_entries :
  Midnight_ir.t -> (Cabol_common.Ast.identifier * string) list
type synthetic_value_entry = {
  synthetic_entry_source_name : string;
  synthetic_entry_compact_name : string;
  synthetic_entry_type : string;
  synthetic_entry_storage : string;
  synthetic_entry_kind : string;
}
val synthetic_occurs_index_value_entry :
  string * string -> synthetic_value_entry
val occurs_snapshot_entry_for_name :
  Midnight_ir.t -> string -> synthetic_value_entry option
val expression_identifier_candidates :
  Midnight_ir.expression -> string list
val snapshot_name_candidates_of_statement :
  Midnight_ir.statement -> string list
val synthetic_occurs_snapshot_entries_for_circuit :
  Midnight_ir.t ->
  Midnight_ir.circuit -> synthetic_value_entry list
val synthetic_value_entry_by_compact :
  Midnight_ir.t -> String.t -> synthetic_value_entry option
val is_known_value_name : Midnight_ir.t -> String.t -> bool
val expression_references_names :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
val expr_read_reasons : 'a -> 'b -> 'c list
val host_call_return_reasons :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.expression option -> string list
val assignment_target_reasons :
  (string, 'a) Hashtbl.t ->
  'b ->
  disclosure:bool -> Midnight_ir.expression -> string list
val map_insert_target_reasons :
  ('a, 'b) Hashtbl.t -> disclosure:bool -> 'a -> string list
val statement_reasons :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.statement -> string list
val reasons_for_circuit :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t -> Midnight_ir.circuit -> string list
val eligibility_rows :
  Midnight_ir.t ->
  (Midnight_ir.circuit * string list) list
val eligible_circuit_names :
  (Midnight_ir.circuit * string list) list -> string list
val ineligible_circuit_names :
  (Midnight_ir.circuit * string list) list -> string list
val circuit_eligibility_json :
  Midnight_ir.circuit * string list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of [> `String of string ] list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val eligibility_json :
  ?plan_artifact:string ->
  ?boundary_artifact:string ->
  ?draft_artifact:string ->
  ?wire_program_artifact:string ->
  ?encoder_input_artifact:string ->
  ?raw_preview_artifact:string ->
  ?raw_encoder_artifact:string ->
  ?raw_text_candidate_artifact:string ->
  ?raw_artifact_artifact:string ->
  ?comparison_artifact:string ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Bool of bool
                    | `List of [> `String of string ] list
                    | `String of Cabol_common.Ast.identifier ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val compact_type_starts_with : string -> string -> bool
val split_pad_args : string -> (string * string) option
val is_digit : char -> bool
val compact_string_literal_payload : string -> string option
val parse_pad_bytes : string -> (int * string) option
val trim : string -> string
val strip_wrapping : char -> char -> string -> string option
val split_top_level_commas : string -> string list
val split_compact_vector_items : string -> string list
val strip_spread_prefix : string -> string option
type bytes_concat_parse = {
  bytes_concat_components : string list;
  bytes_concat_component_shapes_supported : bool;
}
val parse_bytes_concat : string -> bytes_concat_parse option
val find_matching_angle : string -> int -> int option
val parse_persistent_hash : string -> (string list * string list) option
val find_matching_paren : string -> int -> int option
val find_matching_bracket : string -> int -> int option
val strip_balanced_outer_parens : string -> string
val parse_compact_call : string -> (string * string list) option
type argument_type_policy = Exact_type of string | Bytes_type
type data_constr_index_policy = No_index | Literal_non_negative_index
val data_constr_signature :
  string ->
  (string * argument_type_policy list * data_constr_index_policy) option
val data_constr_result_type : string -> string option
val parse_data_constr_call : string -> (string * string * string list) option
val compact_type_is_bytes : string -> bool
val direct_identity_type_supported : String.t -> bool
val identity_type_argument : string -> string option
val argument_type_matches : argument_type_policy -> String.t -> bool
val argument_types_match : argument_type_policy list -> String.t list -> bool
val data_constr_call_unsupported_reasons :
  string -> string list -> String.t list -> string list
val data_constr_byte_width_context_reasons :
  has_type_hint:bool -> String.t -> string list
val parse_map_lookup : string -> (string * string) option
val parse_property_access : string -> string -> string option
val parse_length_property : string -> string option
val parse_includes_call : string -> (string * string) option
val parse_function_call : string -> (string * string list) option
val function_call_signature :
  string -> (string * argument_type_policy list) option
val function_call_result_type : string -> string option
val function_call_unsupported_reasons :
  string -> 'a list -> String.t list -> string list
val parse_index_access : string -> (string * string) option
val map_lookup_result_type :
  Midnight_ir.t -> String.t -> string
val map_lookup_key_type :
  Midnight_ir.t -> String.t -> string option
val map_lookup_unsupported_reasons :
  Midnight_ir.t -> String.t -> String.t -> string list
val vector_element_type : string -> string option
val vector_length_for_receiver :
  Midnight_ir.t -> String.t -> Cabol_common.Ast.integer option
val bytes_width_of_type : string -> int option
val index_access_result_type_from_receiver : string -> string
type slice_parse = {
  slice_width_text : string option;
  slice_width : int option;
  slice_source : string option;
  slice_offset_text : string option;
  slice_offset : int option;
  slice_call_shape_supported : bool;
}
val parse_slice : string -> slice_parse option
val parse_conditional : string -> (string * string * string) option
val parse_unary_not : string -> string option
val compact_binary_operators : string list
val compact_operator_precedence : string -> int
val compact_operator_kind : string -> string
val starts_with_at : string -> int -> string -> bool
val is_space : char -> bool
val previous_non_space_char : string -> int -> char option
val invalid_binary_left_end : char -> bool
val expression_left_can_end_at : string -> int -> bool
val looks_like_type_argument_open : string -> int -> bool
val find_operator_at : string -> int -> string list -> string option
val binary_at :
  string -> int -> int -> string list -> (string * string * string) option
val better_binary_candidate :
  ('a * 'b * string * 'c) option ->
  'a * 'b * string * 'c -> ('a * 'b * string * 'c) option
val parse_top_level_binary : string -> (string * string * string) option
val compact_text_has_identifier : string -> bool
val slice_unsupported_reasons :
  slice_parse -> source_type:string option -> string list
val bytes_concat_unsupported_reasons :
  bytes_concat_parse -> string list -> string list
val pad_bytes_unsupported_reasons :
  width:int -> payload:string -> string list
val uint_literal_unsupported_reasons : decimal_integer_literal -> string list
val field_literal_in_scalar_range : decimal_integer_literal -> bool
val decimal_literal_unsupported_reasons :
  expression_type:String.t -> decimal_integer_literal -> string list
val persistent_hash_unsupported_reasons :
  String.t list -> 'a list -> String.t list -> string list
val length_property_unsupported_reasons : string -> string list
val includes_call_unsupported_reasons : string -> String.t -> string list
val index_access_unsupported_reasons : string -> String.t -> string list
val unary_not_unsupported_reasons : String.t -> string list
val conditional_unsupported_reasons :
  String.t -> String.t -> String.t -> string list
val binary_equality_type_supported : String.t -> bool
val binary_op_unsupported_reasons :
  string -> String.t -> String.t -> string list
val expression_type :
  Midnight_ir.t ->
  Midnight_ir.expression -> String.t
val known_value_names :
  Midnight_ir.t ->
  Midnight_ir.circuit -> (string, unit) Hashtbl.t
val dependencies_for_expr :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
type expression_context = {
  ir : Midnight_ir.t;
  contract_name : string;
  circuit_name : string;
  circuit_source_name : string;
  circuit_return_type : string;
  known_names : (string, unit) Hashtbl.t;
  type_hints : (string, string) Hashtbl.t;
  ids : (string, string) Hashtbl.t;
  locs : (string, Cabol_common.Ast.loc) Hashtbl.t;
  mutable rows : (string * Midnight_ir.expression) list;
  mutable next_id : int;
  mutable next_op_id : int;
  mutable gen_clock : int;
  multi_names : (string, unit) Hashtbl.t;
  rmw_map_names : (string, unit) Hashtbl.t;
  row_gen : (string, int) Hashtbl.t;
  mutable gen_override : int option;
}
val expression_type_with_hints :
  expression_context -> Midnight_ir.expression -> String.t
val expression_key :
  expression_context -> Midnight_ir.expression -> string
val note_expression_loc :
  expression_context ->
  Midnight_ir.expression -> Cabol_common.Ast.loc -> unit
val source_location_for_expr :
  expression_context ->
  Midnight_ir.expression -> Cabol_common.Ast.loc
val expression_emitter_kind :
  expression_context ->
  Midnight_ir.expression -> string * string list
val emitter_unsupported_phase : string
val direct_plan_target : string
val direct_plan_backend_mode : string
val direct_plan_artifact : string
val diagnostic_code_of_unsupported_reason : string -> string
val unsupported_reason_diagnostic_json :
  expression_context ->
  source_location:Cabol_common.Ast.loc ->
  subject_kind:string ->
  subject:string ->
  emitter_kind:string ->
  string ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ]
val unsupported_diagnostic_rows :
  expression_context ->
  source_location:Cabol_common.Ast.loc ->
  subject_kind:string ->
  subject:string ->
  emitter_kind:string ->
  string list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ]
  list
val unsupported_diagnostic_codes : string list -> string list
val unsupported_support_fields :
  expression_context ->
  source_location:Cabol_common.Ast.loc ->
  subject_kind:string ->
  subject:string ->
  emitter_kind:string ->
  string list ->
  (string *
   [> `List of
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `String of string ])
             list
         | `String of string ]
        list
    | `Null
    | `String of string ])
  list
val expression_emitter_support_json :
  expression_context ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val expression_context :
  Midnight_ir.t ->
  circuit_name:string ->
  circuit_source_name:string ->
  circuit_return_type:string ->
  type_hints:(string, string) Hashtbl.t ->
  (string, unit) Hashtbl.t -> expression_context
val target_typed_data_constr_bytes :
  Midnight_ir.expression -> bool
val target_typed_unknown_function_call :
  Midnight_ir.expression -> bool
val add_type_hint :
  (string, String.t) Hashtbl.t ->
  Midnight_ir.expression -> String.t -> unit
val compact_expr : string -> Midnight_ir.expression
val expression_type_from_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t ->
  Midnight_ir.expression -> String.t
val add_type_hints_for_target_type :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t ->
  Midnight_ir.expression -> String.t -> unit
val add_bytes_concat_type_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t ->
  Midnight_ir.expression ->
  String.t -> int -> string list -> unit
val add_conditional_type_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t ->
  Midnight_ir.expression ->
  String.t -> string -> string -> unit
val add_expression_internal_type_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t ->
  Midnight_ir.expression -> unit
val add_includes_call_type_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t -> string -> string -> unit
val add_map_lookup_type_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t -> String.t -> string -> unit
val add_binary_equality_type_hints :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t -> string -> string -> unit
val target_compact_type :
  Midnight_ir.t ->
  Midnight_ir.expression -> string option
val map_key_value_types :
  Midnight_ir.t -> String.t -> (string * string) option
val collect_type_hints_for_operation :
  Midnight_ir.t ->
  (string, String.t) Hashtbl.t ->
  Midnight_ir.statement -> unit
val type_hints_for_circuit :
  Midnight_ir.t ->
  Midnight_ir.circuit -> (string, String.t) Hashtbl.t
val expression_id :
  expression_context -> Midnight_ir.expression -> string
val expression_ref_json :
  expression_context ->
  Midnight_ir.expression ->
  [> `Assoc of (string * [> `String of String.t ]) list ]
val expression_node_json :
  expression_context ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `Intlit of string
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `String of String.t ])
                  list
              | `String of String.t ]
             list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list
   | `List of [> `String of string ] list
   | `String of String.t ]
val expression_json :
  expression_context ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of (string * [> `String of String.t ]) list
               | `Bool of bool
               | `Int of Cabol_common.Ast.integer
               | `Intlit of string
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string * [> `Int of int | `String of string ])
                              list
                          | `String of String.t ])
                        list
                    | `String of String.t ]
                   list
               | `Null
               | `String of Cabol_common.Ast.identifier ])
             list
         | `List of [> `String of string ] list
         | `String of String.t ])
       list ]
val expression_rows :
  expression_context -> (string * Midnight_ir.expression) list
val expression_order_json :
  ('a * 'b) list -> [> `List of [> `String of 'a ] list ]
val expression_table_json :
  (string * Midnight_ir.expression) list ->
  expression_context ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of (string * [> `String of String.t ]) list
               | `Bool of bool
               | `Int of Cabol_common.Ast.integer
               | `Intlit of string
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string * [> `Int of int | `String of string ])
                              list
                          | `String of String.t ])
                        list
                    | `String of String.t ]
                   list
               | `Null
               | `String of Cabol_common.Ast.identifier ])
             list
         | `Int of int
         | `List of [> `String of string ] list
         | `String of String.t ])
       list ]
  list
val operation_id : expression_context -> string
val operation_graph_fields_for_id :
  'a ->
  ?reads:'b list ->
  ?writes:'b list ->
  ?value_reads:'b list ->
  unit ->
  (string * [> `List of [> `String of 'b ] list | `String of 'a ]) list
val operation_graph_fields :
  ?reads:'a list ->
  ?writes:'a list ->
  ?value_reads:'a list ->
  expression_context ->
  (string * [> `List of [> `String of 'a ] list | `String of string ]) list
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_int : 'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val assoc_json : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string_list :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val assoc_bool : 'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val loc_of_json :
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ] ->
  Cabol_common.Ast.loc
val operation_source_location :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list ])
       list ] ->
  Cabol_common.Ast.loc
val circuit_plan_compact_name :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val circuit_plan_emitter_ready :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val operation_order_json :
  ([> `Assoc of (string * [> `List of 'a list | `String of 'b ]) list ] as 'a) ->
  'b list
val operation_id_list_json :
  ([> `Assoc of (string * [> `List of 'a list | `String of 'b ]) list ] as 'a)
  list -> [> `List of [> `String of 'b ] list ]
val operation_table_entry_json :
  ([> `Assoc of (String.t * 'b) list ] as 'a) -> 'a
val operation_table_rows :
  ([> `Assoc of (String.t * [> `List of 'a list ]) list ] as 'a) -> 'a list
val operation_table_json :
  ([> `Assoc of (String.t * [> `List of 'a list ]) list ] as 'a) list ->
  'a list
val declaration_ref_json :
  Midnight_ir.declaration ->
  [> `Assoc of
       (string * [> `Null | `String of Cabol_common.Ast.identifier ]) list ]
val target_type :
  Midnight_ir.t ->
  Midnight_ir.expression -> string option
val target_type_json :
  Midnight_ir.t ->
  Midnight_ir.expression -> [> `String of string ]
val map_value_type_json :
  Midnight_ir.t -> String.t -> [> `String of string ]
val operation_emitter_support_json :
  expression_context ->
  source_location:Cabol_common.Ast.loc ->
  string ->
  string list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val target_storage :
  Midnight_ir.t ->
  Midnight_ir.expression ->
  Midnight_ir.storage_class option
val assignment_unsupported_reasons :
  disclosure:bool ->
  target_storage:Midnight_ir.storage_class option ->
  target_type:String.t option -> source_type:String.t -> string list
val return_unsupported_reasons :
  circuit_return_type:String.t ->
  statement_value_type:String.t ->
  inferred_value_type:String.t -> string list
val return_unit_unsupported_reasons :
  circuit_return_type:String.t -> string list
val if_unsupported_reasons : String.t -> string list
val map_insert_unsupported_reasons :
  Midnight_ir.t ->
  map_name:String.t ->
  key_type:String.t -> value_type:String.t -> disclosure:bool -> string list
val operation_json :
  expression_context ->
  Midnight_ir.statement ->
  ([> `Assoc of
        (string *
         [> `Assoc of
              (string *
               [> `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          [> `Assoc of
                               (string * [> `Int of int | `String of string ])
                               list
                           | `String of String.t ])
                         list
                     | `String of String.t ]
                    list
                | `Null
                | `String of String.t ])
              list
          | `Bool of bool
          | `List of 'a list
          | `Null
          | `String of String.t ])
        list
    | `String of String.t ]
   as 'a)
val working_constant_json :
  Midnight_ir.t ->
  Midnight_ir.declaration ->
  [> `Assoc of (string * [> `String of Cabol_common.Ast.identifier ]) list ]
  option
val working_constants_json :
  Midnight_ir.t ->
  [> `Assoc of (string * [> `String of Cabol_common.Ast.identifier ]) list ]
  list
val unique_declarations_by_compact :
  Midnight_ir.declaration list ->
  Midnight_ir.declaration list
val public_arg_names :
  Midnight_ir.circuit -> (string, unit) Hashtbl.t
val role_for_value :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  'c option -> Midnight_ir.declaration -> string
val value_json :
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.declaration ->
  [> `Assoc of
       (string *
        [> `Int of Cabol_common.Ast.integer
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val synthetic_value_entry_json :
  synthetic_value_entry ->
  [> `Assoc of (string * [> `Bool of bool | `Null | `String of string ]) list
  ]
val value_table_json :
  Midnight_ir.t ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
  list
val build_value_lookup :
  ([> `Assoc of (string * [> `String of 'b ]) list ] as 'a) list ->
  ('b, 'a) Hashtbl.t
val value_ref_json :
  ('a,
   [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] as 'b)
  Hashtbl.t -> 'a -> 'b
val operation_value_flow_entry_json :
  ('a,
   [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] as 'b)
  Hashtbl.t ->
  [> `Assoc of
       (string * [> `List of [> `String of 'a ] list | `String of string ])
       list ] ->
  [> `Assoc of (string * [> `List of 'b list | `String of string ]) list ]
val value_flow_json :
  ('a,
   [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] as 'b)
  Hashtbl.t ->
  [> `Assoc of
       (string * [> `List of [> `String of 'a ] list | `String of string ])
       list ]
  list ->
  [> `Assoc of (string * [> `List of 'b list | `String of string ]) list ]
  list
val operation_emitter_status :
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `List of [> `String of string ] list | `String of string ])
             list
         | `String of string ])
       list ] ->
  string * string list
val unsupported_expression_json :
  expression_context ->
  string * Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val unsupported_operation_json :
  expression_context ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Int of int
               | `List of [> `String of string ] list
               | `String of string ])
             list
         | `String of string ])
       list ] ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of string ])
       list ]
val emitter_readiness_json :
  expression_context ->
  (string * Midnight_ir.expression) list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Int of int
               | `List of [> `String of string ] list
               | `String of string ])
             list
         | `String of string ])
       list ]
  list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `List of
                        [> `Assoc of
                             (string *
                              [> `Assoc of
                                   (string *
                                    [> `Int of int | `String of string ])
                                   list
                               | `String of string ])
                             list
                         | `String of string ]
                        list
                    | `Null
                    | `String of string ])
                  list
              | `String of string ]
             list ])
       list ]
val circuit_plan_json :
  Midnight_ir.t ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string * [> `Int of int | `String of string ])
                              list
                          | `List of
                              [> `Assoc of
                                   (string *
                                    [> `Assoc of
                                         (string *
                                          [> `Int of int | `String of string
                                          ])
                                         list
                                     | `String of String.t ])
                                   list
                               | `String of String.t ]
                              list
                          | `Null
                          | `String of String.t ])
                        list
                    | `String of String.t ]
                   list ])
             list
         | `List of
             ([> `Assoc of
                   (String.t *
                    [> `Assoc of
                         (string *
                          [> `Assoc of
                               (string * [> `String of String.t ]) list
                           | `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `Intlit of string
                           | `List of
                               [> `Assoc of
                                    (string *
                                     [> `Assoc of
                                          (string *
                                           [> `Int of int | `String of string
                                           ])
                                          list
                                      | `String of String.t ])
                                    list
                                | `String of String.t ]
                               list
                           | `Null
                           | `String of Cabol_common.Ast.identifier ])
                         list
                     | `Bool of bool
                     | `Int of Cabol_common.Ast.integer
                     | `List of 'a list
                     | `Null
                     | `String of Cabol_common.Ast.identifier ])
                   list
               | `String of String.t ]
              as 'a)
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val eligible_circuit_plan_json :
  Midnight_ir.t ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string * [> `Int of int | `String of string ])
                              list
                          | `List of
                              [> `Assoc of
                                   (string *
                                    [> `Assoc of
                                         (string *
                                          [> `Int of int | `String of string
                                          ])
                                         list
                                     | `String of String.t ])
                                   list
                               | `String of String.t ]
                              list
                          | `Null
                          | `String of String.t ])
                        list
                    | `String of String.t ]
                   list ])
             list
         | `Bool of bool
         | `List of
             ([> `Assoc of
                   (String.t *
                    [> `Assoc of
                         (string *
                          [> `Assoc of
                               (string * [> `String of String.t ]) list
                           | `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `Intlit of string
                           | `List of
                               [> `Assoc of
                                    (string *
                                     [> `Assoc of
                                          (string *
                                           [> `Int of int | `String of string
                                           ])
                                          list
                                      | `String of String.t ])
                                    list
                                | `String of String.t ]
                               list
                           | `Null
                           | `String of Cabol_common.Ast.identifier ])
                         list
                     | `Bool of bool
                     | `Int of Cabol_common.Ast.integer
                     | `List of 'a list
                     | `Null
                     | `String of Cabol_common.Ast.identifier ])
                   list
               | `String of String.t ]
              as 'a)
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val blocked_circuit_plan_json :
  Midnight_ir.t ->
  Midnight_ir.circuit * String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string * [> `Int of int | `String of string ])
                              list
                          | `List of
                              [> `Assoc of
                                   (string *
                                    [> `Assoc of
                                         (string *
                                          [> `Int of int | `String of string
                                          ])
                                         list
                                     | `String of String.t ])
                                   list
                               | `String of String.t ]
                              list
                          | `Null
                          | `String of String.t ])
                        list
                    | `String of String.t ]
                   list ])
             list
         | `Bool of bool
         | `List of
             ([> `Assoc of
                   (String.t *
                    [> `Assoc of
                         (string *
                          [> `Assoc of
                               (string * [> `String of String.t ]) list
                           | `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `Intlit of string
                           | `List of
                               [> `Assoc of
                                    (string *
                                     [> `Assoc of
                                          (string *
                                           [> `Int of int | `String of string
                                           ])
                                          list
                                      | `String of String.t ])
                                    list
                                | `String of String.t ]
                               list
                           | `Null
                           | `String of Cabol_common.Ast.identifier ])
                         list
                     | `Bool of bool
                     | `Int of Cabol_common.Ast.integer
                     | `List of 'a list
                     | `Null
                     | `String of Cabol_common.Ast.identifier ])
                   list
               | `String of String.t ]
              as 'a)
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val skipped_circuit_json :
  Midnight_ir.t ->
  Midnight_ir.circuit * String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `List of
                         [> `Assoc of
                              (string *
                               [> `Assoc of
                                    (string *
                                     [> `Int of int | `String of string ])
                                    list
                                | `List of
                                    [> `Assoc of
                                         (string *
                                          [> `Assoc of
                                               (string *
                                                [> `Int of int
                                                 | `String of string ])
                                               list
                                           | `String of String.t ])
                                         list
                                     | `String of String.t ]
                                    list
                                | `Null
                                | `String of String.t ])
                              list
                          | `String of String.t ]
                         list ])
                   list
               | `Bool of bool
               | `List of
                   ([> `Assoc of
                         (String.t *
                          [> `Assoc of
                               (string *
                                [> `Assoc of
                                     (string * [> `String of String.t ]) list
                                 | `Bool of bool
                                 | `Int of Cabol_common.Ast.integer
                                 | `Intlit of string
                                 | `List of
                                     [> `Assoc of
                                          (string *
                                           [> `Assoc of
                                                (string *
                                                 [> `Int of int
                                                  | `String of string ])
                                                list
                                            | `String of String.t ])
                                          list
                                      | `String of String.t ]
                                     list
                                 | `Null
                                 | `String of Cabol_common.Ast.identifier ])
                               list
                           | `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `List of 'a list
                           | `Null
                           | `String of Cabol_common.Ast.identifier ])
                         list
                     | `String of String.t ]
                    as 'a)
                   list
               | `String of Cabol_common.Ast.identifier ])
             list
         | `List of [> `String of String.t ] list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val to_yojson :
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Assoc of
                              (string *
                               [> `Bool of bool
                                | `List of
                                    [> `Assoc of
                                         (string *
                                          [> `Assoc of
                                               (string *
                                                [> `Int of int
                                                 | `String of string ])
                                               list
                                           | `List of
                                               [> `Assoc of
                                                    (string *
                                                     [> `Assoc of
                                                          (string *
                                                           [> `Int of int
                                                            | `String of
                                                                string ])
                                                          list
                                                      | `String of String.t ])
                                                    list
                                                | `String of String.t ]
                                               list
                                           | `Null
                                           | `String of String.t ])
                                         list
                                     | `String of String.t ]
                                    list ])
                              list
                          | `Bool of bool
                          | `List of
                              ([> `Assoc of
                                    (String.t *
                                     [> `Assoc of
                                          (string *
                                           [> `Assoc of
                                                (string *
                                                 [> `String of String.t ])
                                                list
                                            | `Bool of bool
                                            | `Int of
                                                Cabol_common.Ast.integer
                                            | `Intlit of string
                                            | `List of
                                                [> `Assoc of
                                                     (string *
                                                      [> `Assoc of
                                                           (string *
                                                            [> `Int of int
                                                             | `String of
                                                                 string ])
                                                           list
                                                       | `String of String.t
                                                      ])
                                                     list
                                                 | `String of String.t ]
                                                list
                                            | `Null
                                            | `String of
                                                Cabol_common.Ast.identifier ])
                                          list
                                      | `Bool of bool
                                      | `Int of Cabol_common.Ast.integer
                                      | `List of 'a list
                                      | `Null
                                      | `String of
                                          Cabol_common.Ast.identifier ])
                                    list
                                | `String of String.t ]
                               as 'a)
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list
                    | `Bool of bool
                    | `List of
                        ([> `Assoc of
                              (String.t *
                               [> `Assoc of
                                    (string *
                                     [> `Assoc of
                                          (string * [> `String of String.t ])
                                          list
                                      | `Bool of bool
                                      | `Int of Cabol_common.Ast.integer
                                      | `Intlit of string
                                      | `List of
                                          [> `Assoc of
                                               (string *
                                                [> `Assoc of
                                                     (string *
                                                      [> `Int of int
                                                       | `String of string ])
                                                     list
                                                 | `String of String.t ])
                                               list
                                           | `String of String.t ]
                                          list
                                      | `Null
                                      | `String of
                                          Cabol_common.Ast.identifier ])
                                    list
                                | `Bool of bool
                                | `Int of Cabol_common.Ast.integer
                                | `List of 'b list
                                | `Null
                                | `String of Cabol_common.Ast.identifier ])
                              list
                          | `String of String.t ]
                         as 'b)
                        list
                    | `String of Cabol_common.Ast.identifier ])
                  list
              | `String of Cabol_common.Ast.identifier ]
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val render : Midnight_ir.t -> string
