(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

type storage_class = Working | Ledger | Witness | Linkage
type severity = Info | Warning | Error
type diagnostic = {
  severity : severity;
  code : string;
  message : string;
  loc : Cabol_common.Ast.loc;
}
type value_type = {
  picture : string option;
  usage : Cabol_common.Ast.usage option;
  compact_type : string;
}
type declaration = {
  source_name : Cabol_common.Ast.identifier;
  compact_name : string;
  group_path : Cabol_common.Ast.identifier list;
  storage : storage_class;
  value_type : value_type;
  map_of : Cabol_common.Ast.map_decl option;
  occurs :
    (Cabol_common.Ast.integer * Cabol_common.Ast.identifier option) option;
  value : Cabol_common.Ast.operand option;
  loc : Cabol_common.Ast.loc;
}
type occurs_binding = {
  occurs_name : Cabol_common.Ast.identifier;
  occurs_group_path : Cabol_common.Ast.identifier list;
  occurs_count : int;
  occurs_indexed_by : Cabol_common.Ast.identifier option;
}
type search_value_context = {
  search_table_name : Cabol_common.Ast.identifier;
  search_index_name : Cabol_common.Ast.identifier;
  search_occurs_count : int;
  search_current_value : Cabol_common.Ast.operand option;
  search_values : (int * Cabol_common.Ast.operand) list;
}
type condition_binding = {
  condition_name : Cabol_common.Ast.identifier;
  condition_compact_name : string;
  field_name : Cabol_common.Ast.identifier;
  field_compact_name : string;
  field_group_path : Cabol_common.Ast.identifier list;
  condition_value : Cabol_common.Ast.literal;
}
type synthetic_value_kind =
  | OccursIndex
  | LoopTemp
type synthetic_value = {
  synthetic_source_name : Cabol_common.Ast.identifier;
  synthetic_compact_name : string;
  synthetic_type : string;
  synthetic_storage : storage_class;
  synthetic_kind : synthetic_value_kind;
  synthetic_loc : Cabol_common.Ast.loc;
}
type expression = {
  source : string;
  compact : string;
  compact_checked : string;
}
type map_write_operation = Map_insert | Map_add | Map_subtract
val map_write_operation_to_string : map_write_operation -> string
val map_write_source_operation_to_string : map_write_operation -> string
val map_write_operation_semantics : map_write_operation -> string
val map_write_operation_is_read_modify : map_write_operation -> bool
val map_write_operation_operator : map_write_operation -> string option
val map_write_operation_of_arithmetic_operator :
  string -> map_write_operation
val optional_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val map_write_operation_json_fields :
  map_write_operation ->
  (string * [> `Bool of bool | `String of string ]) list
type statement =
    Assign of { target : expression; source : expression; disclosure : bool;
      loc : Cabol_common.Ast.loc;
    }
  | MapInsert of { map_name : string; key : expression; value : expression;
      operation : map_write_operation; disclosure : bool;
      loc : Cabol_common.Ast.loc;
    }
  | If of { condition : expression; then_body : statement list;
      else_body : statement list; loc : Cabol_common.Ast.loc;
    }
  | Reject of { code : string; reason : string option;
      loc : Cabol_common.Ast.loc;
    }
  | HostCall of { target : string; compact_target : string;
      args : expression list; arg_types : string list;
      returning : expression option; loc : Cabol_common.Ast.loc;
    }
  | Display of { message : expression; loc : Cabol_common.Ast.loc; }
  | Return of { value : expression; value_type : string;
      loc : Cabol_common.Ast.loc;
    }
  | ExitCircuit of Cabol_common.Ast.loc
type circuit = {
  source_name : Cabol_common.Ast.identifier;
  compact_name : string;
  public_args : declaration list;
  return_type : string;
  body : statement list;
  loc : Cabol_common.Ast.loc;
}
type t = {
  contract_name : Cabol_common.Ast.identifier;
  compact_name : string;
  declarations : declaration list;
  synthetic_values : synthetic_value list;
  conditions : condition_binding list;
  circuits : circuit list;
  diagnostics : diagnostic list;
}
val severity_to_string : severity -> string
val storage_to_string : storage_class -> string
val loc_to_yojson :
  Cabol_common.Ast.loc ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ]
val diagnostic_to_yojson :
  diagnostic ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ]
val value_type_to_yojson :
  value_type -> [> `Assoc of (string * [> `Null | `String of string ]) list ]
val map_type_to_string : Cabol_common.Ast.map_type -> string
val map_decl_to_yojson :
  Cabol_common.Ast.map_decl ->
  [> `Assoc of (string * [> `String of string ]) list ]
val declaration_to_yojson :
  declaration ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string * [> `Int of int | `Null | `String of string ]) list
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val expression_to_yojson :
  expression -> [> `Assoc of (string * [> `String of string ]) list ]
val statement_to_yojson :
  statement ->
  ([> `Assoc of
        (string *
         [> `Assoc of
              (string * [> `Bool of bool | `Int of int | `String of string ])
              list
          | `Bool of bool
          | `List of 'a list
          | `Null
          | `String of string ])
        list
    | `String of string ]
   as 'a)
val condition_binding_to_yojson :
  condition_binding ->
  [> `Assoc of
       (string *
        [> `List of [> `String of Cabol_common.Ast.identifier ] list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val synthetic_value_kind_to_string : synthetic_value_kind -> string
val synthetic_value_to_yojson :
  synthetic_value ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val circuit_to_yojson :
  circuit ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `List of
             ([> `Assoc of
                   (string *
                    [> `Assoc of
                         (string *
                          [> `Bool of bool
                           | `Int of int
                           | `Null
                           | `String of string ])
                         list
                     | `Bool of bool
                     | `List of 'a list
                     | `Null
                     | `String of Cabol_common.Ast.identifier ])
                   list
               | `String of Cabol_common.Ast.identifier ]
              as 'a)
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val to_yojson :
  t ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string *
                         [> `Int of int | `Null | `String of string ])
                        list
                    | `List of
                        ([> `Assoc of
                              (string *
                               [> `Assoc of
                                    (string *
                                     [> `Bool of bool
                                      | `Int of int
                                      | `Null
                                      | `String of string ])
                                    list
                                | `Bool of bool
                                | `List of 'a list
                                | `Null
                                | `String of Cabol_common.Ast.identifier ])
                              list
                          | `String of Cabol_common.Ast.identifier ]
                         as 'a)
                        list
                    | `Null
                    | `String of Cabol_common.Ast.identifier ])
                  list ]
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val pp_json : Yojson.Safe.t -> string
val compact_keywords : string list
val compact_name_of_identifier : string -> string
val pic_width : string -> int option
val compact_type_of_map_type : Cabol_common.Ast.map_type -> string
val compact_type_of_map_decl : Cabol_common.Ast.map_decl -> string
val boolean_picture : string option -> bool
val compact_type_of_description :
  Cabol_common.Ast.data_description -> value_type
val compact_type_of_storage_description :
  storage_class -> Cabol_common.Ast.data_description -> value_type
val has_elementary_shape : Cabol_common.Ast.data_description -> bool
(* Full upstream midnight-zkir 3.0.0/3.1.0 [IrType] vocabulary: all
    15 constructors. Binary tags 0..15: [V3Bytes 32] is tag 1 with no
    payload; [V3Bytes n] for n <> 32 is tag 15 followed by the u32
    width payload. CABOL [Boolean] declarations still lower to
    [V3Native] via [zkir_v3_type_of_compact_type] (documented compiler
    lowering mapping, separate from this vocabulary). *)
type zkir_v3_type =
  | V3Native
  | V3Bytes of int
  | V3JubjubPoint
  | V3JubjubScalar
  | V3Secp256k1Point
  | V3Secp256k1Base
  | V3Secp256k1Scalar
  | V3Secp256r1Point
  | V3Secp256r1Base
  | V3Secp256r1Scalar
  | V3Curve25519Point
  | V3Curve25519Base
  | V3Curve25519Scalar
  | V3Bool
  | V3Byte
val zkir_v3_wire_discriminants : (zkir_v3_type * int) list
val zkir_v3_type_to_string : zkir_v3_type -> string
val zkir_v3_bytes_width_of_string : string -> int option
val zkir_v3_wire_byte_of_string : string -> int option
val zkir_v3_encoded_len : zkir_v3_type -> int
val zkir_v3_type_of_compact_type : string -> zkir_v3_type option
val zkir_v3_serde_json : zkir_v3_type -> Yojson.Safe.t
val validate_map_key_for_ledger_v9 : string -> (unit, string) result
val collect_declarations :
  storage_class ->
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  declaration list * condition_binding list
val normalized_name : string -> string
val same_group_path : string list -> string list -> bool
val assign_unique_compact_names :
  declaration list ->
  condition_binding list -> declaration list * condition_binding list
val collect_program_declarations :
  Cabol_common.Ast.program -> declaration list * condition_binding list
val collect_occurs_bindings : Cabol_common.Ast.program -> occurs_binding list
val find_occurs_binding_in :
  occurs_binding list -> string -> occurs_binding option
val collect_synthetic_search_indexes :
  Cabol_common.Ast.program -> occurs_binding list -> synthetic_value list
val find_decl : declaration list -> string -> declaration option
val find_decl_by_compact : declaration list -> String.t -> declaration option
val group_path_matches_records : string list -> string list -> bool
val find_decl_in_group :
  declaration list -> string -> string list -> declaration option
val decl_of_operand :
  declaration list -> Cabol_common.Ast.operand -> declaration option
val group_path_contains_records : string list -> string list -> bool
val declarations_under_group_operand :
  declaration list -> Cabol_common.Ast.operand -> declaration list
val bytes_width : string -> int option
val vector_element_type : string -> string option
val declaration_is_occurs : declaration -> bool
val find_condition :
  condition_binding list -> String.t -> condition_binding option
val expression : ?checked:string -> string -> string -> expression
(* DEF-E-26: escape a body for a Compact double-quoted string literal
   (backslash, quote, control and non-ASCII bytes as hex). *)
val compact_string_escaped : string -> string
val literal_to_compact : ?expected_type:string -> string -> string
val integer_literal_from_string : string -> int option
val normalized_intrinsic_name : string -> string
val is_persistent_hash_name : string -> bool
val is_identity_name : string -> bool
val is_slice_bytes_name : string -> bool
val slice_result_width :
  Cabol_common.Ast.operand list -> Cabol_common.Ast.integer option
type value_kind =
    KindBytes of int option
  | KindUint
  | KindField
  | KindBool
  | KindUnknown
type crypto_arg_policy = CryptoBytes
type crypto_function_signature = {
  crypto_result_type : string;
  crypto_result_kind : value_kind;
  crypto_arg_policies : crypto_arg_policy list;
}
val crypto_function_signature : string -> crypto_function_signature option
val indexed_access_type_of_decl : declaration -> string
val compact_type_of_indexed_operand :
  declaration list -> Cabol_common.Ast.operand -> string
val function_type_arg_of_operand :
  declaration list -> Cabol_common.Ast.operand -> string
val figurative_low_values_identifier : string -> bool
val zero_bytes_for_type : string -> string option
val compact_of_function_call :
  declaration list ->
  string -> Cabol_common.Ast.operand list -> string list -> string
val compact_of_operand :
  declaration list -> Cabol_common.Ast.operand -> string
val identity_result_type :
  declaration list -> Cabol_common.Ast.operand list -> string option
val compact_type_of_operand :
  declaration list -> Cabol_common.Ast.operand -> string
val expression_of_operand :
  declaration list -> Cabol_common.Ast.operand -> expression
val expression_of_operand_with_type :
  declaration list -> string -> Cabol_common.Ast.operand -> expression
val map_lookup_expression : string -> expression -> expression
val target_allows_dynamic_source :
  declaration list -> Cabol_common.Ast.operand -> bool
val compact_of_arithmetic_expr :
  declaration list -> Cabol_common.Ast.arithmetic_expr -> string
val comparison_to_compact : Cabol_common.Ast.comparison_op -> string
val compact_of_condition :
  declaration list ->
  condition_binding list -> Cabol_common.Ast.condition -> string
val expression_of_condition :
  declaration list ->
  condition_binding list -> Cabol_common.Ast.condition -> expression
val diagnostic :
  severity -> Cabol_common.Ast.loc -> string -> string -> diagnostic
val arithmetic_size_handler_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val map_iteration_diagnostic : Cabol_common.Ast.loc -> string -> diagnostic
val map_iteration_not_map_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val cardano_only_diagnostic : Cabol_common.Ast.loc -> string -> diagnostic
val cardano_asset_inspect_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val midnight_size_error :
  Cabol_common.Ast.loc -> string -> int -> int -> bool -> diagnostic
val validate_literal_width :
  Cabol_common.Ast.loc -> declaration -> string -> diagnostic list
val is_get_local_witness_name : string -> bool
val data_constr_function_kind : string -> value_kind option
val kind_of_compact_type : string -> value_kind
val kind_of_map_type : Cabol_common.Ast.map_type -> value_kind
val kind_of_operand :
  declaration list -> Cabol_common.Ast.operand -> value_kind
val string_of_kind : value_kind -> string
val crypto_function_arity_diagnostic :
  Cabol_common.Ast.loc -> string -> int -> int -> diagnostic
val crypto_function_argument_diagnostic :
  Cabol_common.Ast.loc -> string -> int -> string -> value_kind -> diagnostic
val slice_function_bounds_diagnostic :
  Cabol_common.Ast.loc -> string -> int -> int -> int -> diagnostic
val crypto_function_target_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> declaration -> diagnostic
val crypto_policy_expected_type : crypto_arg_policy -> string
val crypto_policy_accepts_kind : crypto_arg_policy -> value_kind -> bool
val validate_crypto_function_call :
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> Cabol_common.Ast.operand list -> diagnostic list
val validate_slice_function_call :
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> Cabol_common.Ast.operand list -> diagnostic list
val assignment_type_diagnostic :
  Cabol_common.Ast.loc -> declaration -> value_kind -> diagnostic
val string_source_type_diagnostic :
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand -> value_kind -> diagnostic
val string_target_type_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val validate_assignment_kind :
  Cabol_common.Ast.loc -> declaration option -> value_kind -> diagnostic list
val validate_assignment_type :
  declaration list ->
  Cabol_common.Ast.loc ->
  declaration option -> Cabol_common.Ast.operand -> diagnostic list
val arithmetic_result_kind : value_kind -> value_kind -> value_kind
val kind_of_arithmetic_expr :
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> value_kind
val arithmetic_operand_type_diagnostic :
  Cabol_common.Ast.loc -> value_kind -> diagnostic
val validate_arithmetic_operand_kind :
  Cabol_common.Ast.loc -> value_kind -> diagnostic list
val validate_arithmetic_kinds :
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> diagnostic list
val persistent_hash_arity_diagnostic : Cabol_common.Ast.loc -> diagnostic
val persistent_hash_call_diagnostic : Cabol_common.Ast.loc -> diagnostic
val witness_implicit_output_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val data_constr_call_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val data_constr_call_diagnostics :
  Cabol_common.Ast.loc ->
  string -> Cabol_common.Ast.operand list -> 'a option -> diagnostic list
val map_lookup_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val map_assignment_diagnostic : Cabol_common.Ast.loc -> string -> diagnostic
val map_arithmetic_diagnostic : Cabol_common.Ast.loc -> string -> diagnostic
val map_assignment_value_diagnostic :
  Cabol_common.Ast.loc -> string -> value_kind -> value_kind -> diagnostic
val map_storage_diagnostic :
  Cabol_common.Ast.loc -> string -> storage_class -> diagnostic
val map_iteration_diagnostics :
  declaration list -> Cabol_common.Ast.loc -> string -> diagnostic list
val map_type_name : Cabol_common.Ast.map_type -> string
val map_lookup_diagnostics :
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> Cabol_common.Ast.operand list -> diagnostic list
val map_value_assignment_diagnostics :
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.map_decl -> Cabol_common.Ast.operand -> diagnostic list
val map_assignment_diagnostics :
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand -> diagnostic list
val map_arithmetic_target_diagnostics :
  declaration list ->
  Cabol_common.Ast.loc -> bool -> Cabol_common.Ast.operand -> diagnostic list
val validate_operand_intrinsics :
  declaration list ->
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic list
val validate_operand_maps :
  declaration list ->
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic list
val validate_arithmetic_intrinsics :
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> diagnostic list
val validate_arithmetic_maps :
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> diagnostic list
val validate_condition_intrinsics :
  declaration list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> diagnostic list
val validate_condition_maps :
  declaration list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> diagnostic list
val validate_assignment_source :
  declaration list ->
  Cabol_common.Ast.loc ->
  declaration option -> Cabol_common.Ast.operand -> diagnostic list
val validate_declaration_initializers : declaration list -> diagnostic list
val normalized_picture : string -> String.t
val byte_vector_picture : string -> bool
val field_scalar_picture : string -> bool
val byte_vector_usage_diagnostic :
  Cabol_common.Ast.loc -> declaration -> diagnostic
val field_scalar_usage_diagnostic :
  Cabol_common.Ast.loc -> declaration -> diagnostic
val boolean_usage_diagnostic :
  Cabol_common.Ast.loc -> declaration -> Cabol_common.Ast.usage -> diagnostic
val validate_declaration_types : declaration list -> diagnostic list
val validate_map_declarations : declaration list -> diagnostic list
type privacy_env = {
  private_values : (string, unit) Hashtbl.t;
  static_values : (string, string) Hashtbl.t;
  static_int_values : (string, int) Hashtbl.t;
  static_array_values :
    (string, (int, Cabol_common.Ast.operand) Hashtbl.t) Hashtbl.t;
  static_array_killed : (string, (int, unit) Hashtbl.t) Hashtbl.t;
  static_array_unknown : (string, unit) Hashtbl.t;
  assigned_values : (string, unit) Hashtbl.t;
  snapshot_counter : int ref;
  occurs_bindings : occurs_binding list;
  loop_temps : synthetic_value list ref;
}
type paragraph_body = {
  paragraph_name : Cabol_common.Ast.identifier;
  paragraph_statements :
    Cabol_common.Ast.statement Cabol_common.Ast.node list;
  paragraph_loc : Cabol_common.Ast.loc;
}
val create_privacy_env :
  declaration list -> occurs_binding list -> privacy_env
val clear_static_array_values : privacy_env -> string -> unit
val mark_private : privacy_env -> declaration list -> string -> unit
val operand_decl_is_private : privacy_env -> declaration -> bool
val operand_is_private :
  privacy_env -> declaration list -> Cabol_common.Ast.operand -> bool
val disclosure_diagnostics :
  Cabol_common.Ast.loc -> declaration option -> bool -> diagnostic list
val witness_returning_disclosure_diagnostic :
  Cabol_common.Ast.loc -> declaration -> diagnostic
val display_privacy_diagnostic :
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic
val returning_privacy_diagnostic :
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic
val goback_returning_diagnostic : Cabol_common.Ast.loc -> diagnostic
val goback_return_type_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val goback_empty_exit_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val goback_returning_group_diagnostic :
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand -> declaration list -> diagnostic
val perform_missing_paragraph_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val perform_recursive_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val perform_thru_order_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val perform_static_varying_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val perform_unroll_limit_diagnostic :
  Cabol_common.Ast.loc -> int -> diagnostic
val perform_static_until_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val perform_until_unroll_limit_diagnostic :
  Cabol_common.Ast.loc -> int -> diagnostic
val nested_exit_perform_diagnostic : Cabol_common.Ast.loc -> diagnostic
val exit_perform_outside_loop_diagnostic : Cabol_common.Ast.loc -> diagnostic
val circuit_exit_inside_loop_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val move_corresponding_group_diagnostic :
  Cabol_common.Ast.loc -> string -> diagnostic
val string_delimiter_diagnostic :
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic
val string_unknown_width_diagnostic :
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic
val string_pointer_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val string_width_diagnostic :
  Cabol_common.Ast.loc -> string -> int -> int -> diagnostic
val unstring_static_diagnostic : Cabol_common.Ast.loc -> diagnostic
val unstring_target_count_diagnostic :
  Cabol_common.Ast.loc -> int -> int -> diagnostic
val unstring_target_type_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val unstring_width_diagnostic :
  Cabol_common.Ast.loc -> string -> int -> int -> diagnostic
val unstring_pointer_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val unstring_tallying_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val search_occurs_diagnostic : Cabol_common.Ast.loc -> string -> diagnostic
val search_table_value_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val static_occurs_array_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val inspect_static_diagnostic : Cabol_common.Ast.loc -> string -> diagnostic
val collect_paragraph_bodies :
  Cabol_common.Ast.paragraph Cabol_common.Ast.node list ->
  paragraph_body list
val find_paragraph : paragraph_body list -> string -> paragraph_body option
val paragraph_index :
  paragraph_body list -> string -> (int * paragraph_body) option
val paragraph_range :
  paragraph_body list ->
  Cabol_common.Ast.loc ->
  string -> string -> paragraph_body list * diagnostic list
val paragraph_is_active : string list -> string -> bool
val declaration_is_under_group : string -> declaration -> bool
val declarations_under_group : declaration list -> string -> declaration list
val operand_of_grouped_name :
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier list -> Cabol_common.Ast.operand
val operand_of_declaration : declaration -> Cabol_common.Ast.operand
val arithmetic_is_private :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> bool
val condition_is_private :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> bool
val private_control_public_boundary_diagnostic :
  Cabol_common.Ast.loc -> diagnostic
val statement_has_public_boundary_effect :
  declaration list -> statement -> bool
val private_control_diagnostics :
  declaration list ->
  Cabol_common.Ast.loc -> bool -> statement list -> diagnostic list
val integer_value_of_decl : declaration -> Cabol_common.Ast.integer option
val static_integer_value_of_decl : privacy_env -> declaration -> int option
val int_binding : (string * 'a) list -> string -> 'a option
val set_int_binding :
  (string * 'a) list -> string -> 'a -> (string * 'a) list
val remove_int_binding : (string * 'a) list -> string -> (string * 'a) list
val remove_int_bindings :
  (string * 'a) list -> string list -> (string * 'a) list
val static_int_bindings_now :
  privacy_env -> declaration list -> (string * int) list
val int_of_operand :
  declaration list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.integer option
val int_of_arithmetic :
  declaration list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.arithmetic_expr -> Cabol_common.Ast.integer option
val compare_int : Cabol_common.Ast.comparison_op -> 'a -> 'a -> bool
val condition_value_operand :
  Cabol_common.Ast.literal -> Cabol_common.Ast.operand
val bool_of_condition :
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> bool option
val evaluate_subject_operand :
  Cabol_common.Ast.identifier -> Cabol_common.Ast.operand
val bool_of_operand_equality :
  declaration list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand -> bool option
val bool_of_evaluate_value :
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node -> bool option
type static_evaluate_plan =
    StaticEvaluateBody of
      Cabol_common.Ast.statement Cabol_common.Ast.node list
  | StaticEvaluateUndecidable
val select_static_evaluate_body :
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.identifier ->
  (Cabol_common.Ast.value_or_condition Cabol_common.Ast.node *
   Cabol_common.Ast.statement Cabol_common.Ast.node list)
  list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option ->
  static_evaluate_plan
val max_perform_unroll : int
type perform_varying_plan =
    PerformValues of int list
  | PerformDiagnostics of diagnostic list
type static_bindings_plan =
    StaticBindings of (string * int) list
  | StaticDiagnostics of diagnostic list
type perform_until_plan =
    PerformUntilBodies of
      Cabol_common.Ast.statement Cabol_common.Ast.node list list
  | PerformUntilDiagnostics of diagnostic list
val target_identifier :
  Cabol_common.Ast.operand -> Cabol_common.Ast.identifier option
val target_identifiers :
  Cabol_common.Ast.operand -> Cabol_common.Ast.identifier list
val static_target_identifier :
  declaration list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.identifier option
val set_condition_assigned_identifiers :
  condition_binding list -> String.t -> Cabol_common.Ast.identifier list
val statement_assigned_identifiers :
  condition_binding list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  Cabol_common.Ast.identifier list
val statements_assigned_identifiers :
  condition_binding list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.identifier list
val evaluate_clause_assigned_identifiers :
  condition_binding list ->
  ('a * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option ->
  Cabol_common.Ast.identifier list
val evaluate_matching_assigned_identifiers :
  condition_binding list ->
  Cabol_common.Ast.when_constr_arm list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option ->
  String.t list
val mark_private_assigned_by_private_control :
  privacy_env -> declaration list -> String.t list -> unit
val static_assignment_effect :
  declaration list ->
  Cabol_common.Ast.loc ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> static_bindings_plan
val static_compute_effect :
  declaration list ->
  Cabol_common.Ast.loc ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  string list -> static_bindings_plan
val static_arithmetic_update_effect :
  declaration list ->
  Cabol_common.Ast.loc ->
  (string * Cabol_common.Ast.integer) list ->
  [< `Add | `Subtract ] ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand -> static_bindings_plan
val static_set_condition_effect :
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  (string * Cabol_common.Ast.integer) list ->
  String.t -> bool -> static_bindings_plan
val static_statement_effect :
  condition_binding list ->
  declaration list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node -> static_bindings_plan
val statement_has_loop_scoped_exit_perform :
  Cabol_common.Ast.statement Cabol_common.Ast.node -> bool
val body_has_loop_scoped_exit_perform :
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
val statement_has_nested_loop_scoped_exit_perform :
  Cabol_common.Ast.statement Cabol_common.Ast.node -> bool
val body_has_nested_loop_scoped_exit_perform :
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
type planned_loop_body =
    LoopContinues of Cabol_common.Ast.statement Cabol_common.Ast.node list *
      (string * int) list
  | LoopExits of Cabol_common.Ast.statement Cabol_common.Ast.node list *
      (string * int) list
  | LoopBodyDiagnostics of diagnostic list
val dynamic_loop_statement_effect :
  condition_binding list ->
  declaration list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node -> static_bindings_plan
val plan_loop_body :
  statement_effect:(condition_binding list ->
                    declaration list ->
                    (string * Cabol_common.Ast.integer) list ->
                    Cabol_common.Ast.statement Cabol_common.Ast.node ->
                    static_bindings_plan) ->
  require_static_effects:bool ->
  allow_runtime_if_exit:bool ->
  allow_runtime_evaluate_exit:bool ->
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> planned_loop_body
val plan_loop_statement :
  statement_effect:(condition_binding list ->
                    declaration list ->
                    (string * Cabol_common.Ast.integer) list ->
                    Cabol_common.Ast.statement Cabol_common.Ast.node ->
                    static_bindings_plan) ->
  require_static_effects:bool ->
  allow_runtime_if_exit:bool ->
  allow_runtime_evaluate_exit:bool ->
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  later_nested_exit:bool -> planned_loop_body
val plan_static_loop_body :
  require_static_effects:bool ->
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> planned_loop_body
val plan_dynamic_loop_body :
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> planned_loop_body
val perform_varying_values :
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> perform_varying_plan
val perform_until_bodies :
  declaration list ->
  condition_binding list ->
  (string * Cabol_common.Ast.integer) list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> perform_until_plan
val fresh_loop_temp : privacy_env -> string -> string
val dynamic_loop_target_diagnostic :
  ('a -> string -> 'b) -> 'a -> Cabol_common.Ast.operand -> string -> 'b
val dynamic_loop_target_decl :
  ('a -> string -> 'b) ->
  declaration list ->
  'a -> Cabol_common.Ast.operand -> declaration option * 'b list
val mark_dynamic_loop_assignment : privacy_env -> declaration -> unit
val mark_dynamic_disclosure_assignment :
  privacy_env -> declaration option -> unit
val dynamic_loop_conditional_assign :
  (Cabol_common.Ast.loc -> string -> 'a) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.operand -> expression -> statement list * 'a list
val dynamic_loop_set_varying :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier -> int -> statement list * diagnostic list
val dynamic_loop_set_varying_expr :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier ->
  expression -> statement list * diagnostic list
val dynamic_loop_active_assign :
  privacy_env ->
  Cabol_common.Ast.loc ->
  expression -> expression -> statement list * expression
val dynamic_loop_and : expression -> expression -> expression
val dynamic_loop_and_not : expression -> expression -> expression
val dynamic_loop_temp_assign :
  privacy_env ->
  Cabol_common.Ast.loc ->
  string -> string -> expression -> statement list * expression
val dynamic_loop_next_index :
  privacy_env ->
  Cabol_common.Ast.loc ->
  string ->
  expression -> expression -> expression -> statement list * expression
val dynamic_loop_zero_step_check :
  Cabol_common.Ast.loc -> expression -> statement list
val lower_dynamic_loop_set_condition :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  expression -> String.t -> bool -> statement list * diagnostic list
val dynamic_loop_occurs_binding_for_decl :
  privacy_env -> declaration -> occurs_binding option
val dynamic_loop_static_array_override :
  privacy_env -> declaration -> int -> Cabol_common.Ast.operand option
val dynamic_loop_repeated_value_of_decl :
  declaration -> Cabol_common.Ast.operand option
val dynamic_loop_occurs_value :
  privacy_env -> declaration -> int -> Cabol_common.Ast.operand option
val dynamic_loop_occurs_values :
  privacy_env ->
  declaration ->
  occurs_binding -> (int * Cabol_common.Ast.operand) list option
val dynamic_loop_occurs_conditional_expression :
  declaration list ->
  declaration ->
  string ->
  expression -> (int * Cabol_common.Ast.operand) list -> expression option
val dynamic_loop_occurs_range_guard :
  Cabol_common.Ast.loc ->
  expression -> string -> expression -> int -> statement
val fixed_byte_index_access :
  declaration list ->
  Cabol_common.Ast.operand ->
  (declaration * int * Cabol_common.Ast.operand) option
val linkage_occurs_vector_index_access :
  declaration list ->
  Cabol_common.Ast.operand ->
  (declaration * Cabol_common.Ast.integer * Cabol_common.Ast.operand) option
val zero_based_byte_index_compact :
  Cabol_common.Ast.operand -> expression -> string
val fixed_byte_index_expression :
  Cabol_common.Ast.operand ->
  declaration -> Cabol_common.Ast.operand -> expression -> expression
val fixed_byte_index_range_guard :
  ?active:expression ->
  Cabol_common.Ast.loc -> declaration -> int -> expression -> statement
val linkage_occurs_vector_index_expression :
  Cabol_common.Ast.operand ->
  declaration -> Cabol_common.Ast.operand -> expression -> expression
val linkage_occurs_vector_index_range_guard :
  ?active:expression ->
  Cabol_common.Ast.loc -> declaration -> int -> expression -> statement
type dynamic_loop_guarded_operand = {
  dynamic_operand_expr : expression;
  dynamic_operand_guards : statement list;
  dynamic_operand_private : bool;
  dynamic_operand_diags : diagnostic list;
}
val dynamic_loop_plain_guarded_operand :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand -> dynamic_loop_guarded_operand
val dynamic_loop_occurs_guarded_operand :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  string ->
  declaration ->
  occurs_binding -> Cabol_common.Ast.operand -> dynamic_loop_guarded_operand
val dynamic_loop_guarded_operand_expression :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression -> Cabol_common.Ast.operand -> dynamic_loop_guarded_operand
val combine_dynamic_loop_guarded_operands :
  string ->
  string ->
  ?checked:string ->
  dynamic_loop_guarded_operand list ->
  dynamic_loop_guarded_operand
val dynamic_loop_arithmetic_op_to_compact :
  Cabol_common.Ast.arithmetic_op -> string
val dynamic_loop_guarded_arithmetic_expression :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  dynamic_loop_guarded_operand
val dynamic_loop_guarded_condition_expression :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  expression ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  dynamic_loop_guarded_operand
val dynamic_loop_guarded_evaluate_value_expression :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  dynamic_loop_guarded_operand
val mark_dynamic_loop_private_assignment :
  privacy_env -> declaration option -> unit
val lower_dynamic_loop_move_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> statement list * diagnostic list
val lower_dynamic_loop_arithmetic_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  string ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand -> statement list * diagnostic list
val lower_dynamic_loop_compute_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cabol_common.Ast.identifier list -> statement list * diagnostic list
val dynamic_loop_guarded_then :
  Cabol_common.Ast.loc -> expression -> statement list -> statement list
val dynamic_loop_map_value_expression :
  declaration list ->
  dynamic_loop_guarded_operand ->
  Cabol_common.Ast.map_decl -> Cabol_common.Ast.operand -> expression
val lower_dynamic_loop_disclosure_assignment :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> statement list * diagnostic list
val lower_dynamic_loop_arithmetic_disclosure :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  string ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand -> statement list * diagnostic list
val lower_dynamic_loop_move_corresponding :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression -> string -> string -> bool -> statement list * diagnostic list
val lower_dynamic_loop_display :
  'a ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression -> Cabol_common.Ast.operand -> statement list * diagnostic list
val lower_dynamic_loop_data_constr_call :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand list ->
  Cabol_common.Ast.identifier option -> statement list * diagnostic list
val dynamic_loop_string_piece :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option ->
  (expression * int * bool) option * diagnostic list
val dynamic_loop_string_concat_expression :
  string -> (expression * 'a * 'b) list -> expression
val dynamic_loop_show_string_source :
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option ->
  string
val dynamic_loop_show_string_statement :
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  string -> string
val dynamic_loop_collect_options : 'a option list -> 'a list option
type dynamic_loop_runtime_string_piece_option = {
  dynamic_runtime_piece_expr : expression;
  dynamic_runtime_piece_width : int;
  dynamic_runtime_piece_condition : string;
  dynamic_runtime_piece_private : bool;
  dynamic_runtime_piece_full_source : bool;
}
type dynamic_loop_string_pointer_context = {
  dynamic_pointer_name : string;
  dynamic_pointer_decl : declaration;
  dynamic_pointer_expr : expression;
  dynamic_pointer_static_start : int option;
}
type dynamic_loop_string_pointer_case = {
  dynamic_pointer_case_condition : string;
  dynamic_pointer_case_target_expr : expression;
  dynamic_pointer_case_width : int;
  dynamic_pointer_case_needs_target : bool;
}
val dynamic_loop_fixed_bytes_width_of_operand :
  declaration list -> Cabol_common.Ast.operand -> int option
val dynamic_loop_delimiter_match_expr :
  expression -> expression -> int -> int -> string
val dynamic_loop_int_range : int -> int -> int list
val dynamic_loop_or_compact : string list -> string
val dynamic_loop_not_compact : string -> string
val dynamic_loop_and_compact : String.t list -> String.t
val dynamic_loop_runtime_slice_expression :
  expression -> int -> int -> expression
val dynamic_loop_runtime_string_empty_expr : expression -> expression
val dynamic_loop_runtime_string_prefix_expr :
  expression -> int -> int -> expression
val dynamic_loop_runtime_string_option_for_width :
  expression ->
  expression ->
  int -> int -> int -> dynamic_loop_runtime_string_piece_option option
val dynamic_loop_runtime_string_fixed_piece_options :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  dynamic_loop_runtime_string_piece_option list option * diagnostic list
val dynamic_loop_runtime_string_dynamic_piece_options :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand ->
  dynamic_loop_runtime_string_piece_option list option * diagnostic list
val dynamic_loop_runtime_string_piece_options :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option ->
  dynamic_loop_runtime_string_piece_option list option * diagnostic list
val dynamic_loop_runtime_string_width_combinations :
  int ->
  dynamic_loop_runtime_string_piece_option list list ->
  dynamic_loop_runtime_string_piece_option list list
val dynamic_loop_runtime_string_combo_condition :
  dynamic_loop_runtime_string_piece_option list -> String.t
val dynamic_loop_runtime_string_combo_expression :
  string -> dynamic_loop_runtime_string_piece_option list -> expression
val dynamic_loop_runtime_string_select_expression :
  string -> dynamic_loop_runtime_string_piece_option list list -> expression
val dynamic_loop_runtime_string_guard_reason :
  ('a * Cabol_common.Ast.string_delimiter option) list ->
  string ->
  int -> dynamic_loop_runtime_string_piece_option list list -> string
val dynamic_loop_runtime_string_guard :
  Cabol_common.Ast.loc ->
  expression ->
  ('a * Cabol_common.Ast.string_delimiter option) list ->
  string ->
  int -> dynamic_loop_runtime_string_piece_option list list -> statement list
val dynamic_loop_runtime_string_has_private_piece :
  dynamic_loop_runtime_string_piece_option list list -> bool
val dynamic_loop_runtime_string_combo_width :
  dynamic_loop_runtime_string_piece_option list -> int
val dynamic_loop_runtime_string_combinations_up_to :
  int ->
  dynamic_loop_runtime_string_piece_option list list ->
  dynamic_loop_runtime_string_piece_option list list
val dynamic_loop_runtime_string_delimiter_size_diagnostic :
  Cabol_common.Ast.loc ->
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  string -> int -> diagnostic
val dynamic_loop_string_pointer_size_diagnostic :
  Cabol_common.Ast.loc -> string -> int -> int -> diagnostic
val validate_dynamic_loop_string_pointer_context :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  dynamic_loop_string_pointer_context option * diagnostic list
val dynamic_loop_string_pointer_rewrite_expression :
  expression -> int -> expression -> int -> int -> expression
val dynamic_loop_string_pointer_cases :
  dynamic_loop_string_pointer_context ->
  expression ->
  int ->
  dynamic_loop_runtime_string_piece_option list list ->
  dynamic_loop_string_pointer_case list
val dynamic_loop_string_pointer_valid_combos :
  dynamic_loop_string_pointer_context ->
  int ->
  dynamic_loop_runtime_string_piece_option list list ->
  dynamic_loop_runtime_string_piece_option list list
val dynamic_loop_string_select_pointer_target :
  string -> dynamic_loop_string_pointer_case list -> expression
val dynamic_loop_string_pointer_next_expression :
  dynamic_loop_string_pointer_context ->
  dynamic_loop_runtime_string_piece_option list list -> expression
val dynamic_loop_string_pointer_delimiter_guard :
  Cabol_common.Ast.loc ->
  expression ->
  dynamic_loop_string_pointer_context ->
  string ->
  dynamic_loop_runtime_string_piece_option list list -> statement list
val dynamic_loop_string_pointer_guard :
  Cabol_common.Ast.loc ->
  expression ->
  dynamic_loop_string_pointer_context ->
  dynamic_loop_string_pointer_case list -> statement list
val lower_dynamic_loop_string_pointer_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  Cabol_common.Ast.identifier ->
  int option ->
  diagnostic list ->
  diagnostic list ->
  diagnostic list ->
  Cabol_common.Ast.identifier -> (statement list * diagnostic list) option
val lower_dynamic_loop_runtime_string_delimiter_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  Cabol_common.Ast.identifier ->
  'a option ->
  int option ->
  diagnostic list ->
  diagnostic list ->
  diagnostic list ->
  diagnostic list -> (statement list * diagnostic list) option
val lower_dynamic_loop_string_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.string_stmt -> statement list * diagnostic list
type dynamic_loop_unstring_target = {
  dynamic_unstring_target_name : string;
  dynamic_unstring_target_decl : declaration option;
  dynamic_unstring_target_width : int option;
  dynamic_unstring_target_diags : diagnostic list;
}
type dynamic_loop_unstring_pointer_context = {
  dynamic_unstring_pointer_name : Cabol_common.Ast.identifier;
  dynamic_unstring_pointer_expr : expression;
  dynamic_unstring_pointer_static_start : int option;
}
val dynamic_loop_unstring_size_diagnostic :
  Cabol_common.Ast.loc -> int -> int -> int -> diagnostic
val dynamic_loop_unstring_target :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier -> dynamic_loop_unstring_target
val validate_dynamic_loop_unstring_pointer_context :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  int ->
  Cabol_common.Ast.identifier ->
  dynamic_loop_unstring_pointer_context option * diagnostic list
val dynamic_loop_unstring_tallying :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string option -> (string * declaration) option * diagnostic list
val dynamic_loop_unstring_required_delimiters :
  expression -> expression -> int -> int -> int list -> (int * string) list
val dynamic_loop_unstring_forbidden_delimiter_tests :
  expression -> expression -> int -> int -> int -> int list -> string list
val dynamic_loop_unstring_invalid_delimiter_condition :
  expression -> expression -> int -> int -> int -> int list -> string
val dynamic_loop_unstring_pointer_range_guard :
  Cabol_common.Ast.loc ->
  expression -> dynamic_loop_unstring_pointer_context -> int -> statement
val dynamic_loop_unstring_delimiter_guard :
  Cabol_common.Ast.loc ->
  expression ->
  expression ->
  expression ->
  Cabol_common.Ast.operand -> int -> int -> int -> int list -> statement list
val dynamic_loop_unstring_pointer_delimiter_guard :
  Cabol_common.Ast.loc ->
  expression ->
  expression ->
  expression ->
  Cabol_common.Ast.operand ->
  int ->
  int ->
  int list ->
  dynamic_loop_unstring_pointer_context -> int list -> statement list
val dynamic_loop_unstring_target_exprs :
  expression -> int -> int -> int list -> expression list
val dynamic_loop_unstring_pointer_target_exprs :
  expression ->
  dynamic_loop_unstring_pointer_context ->
  int list -> int -> int list -> expression list
val lower_dynamic_loop_unstring_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.unstring_stmt -> statement list * diagnostic list
val dynamic_loop_fixed_nonempty_bytes_operand :
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  string -> (int * expression) option * diagnostic list
val dynamic_loop_inspect_count_statements :
  privacy_env ->
  Cabol_common.Ast.loc ->
  expression -> int -> expression -> int -> statement list * expression
val dynamic_loop_slice_expression : expression -> int -> int -> expression
val dynamic_loop_bytes_concat_expression :
  string -> (expression * int) list -> expression
val dynamic_loop_inspect_replacement_statements :
  privacy_env ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.inspect_replacing ->
  expression -> int -> expression -> int -> expression -> int ->
  statement list * expression
val lower_dynamic_loop_inspect_tallying :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.inspect_for -> statement list * diagnostic list
val lower_dynamic_loop_inspect_replacing :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.inspect_replacing ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> statement list * diagnostic list
val dynamic_loop_overflow_check :
  string ->
  string ->
  Cabol_common.Ast.loc -> expression -> expression -> statement list
val expression_of_evaluate_value :
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node -> expression
val evaluate_value_diagnostics :
  declaration list ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  diagnostic list
val evaluate_value_is_private :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node -> bool
val option_exists : ('a -> bool) -> 'a option -> bool
val option_guarantees_terminal : ('a -> bool) -> 'a option -> bool
val statements_have_empty_successful_exit :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
val statement_has_empty_successful_exit :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node -> bool
val paragraph_bodies_have_empty_successful_exit :
  paragraph_body list ->
  Cabol_common.Ast.identifier list -> paragraph_body list -> bool
val source_statements_guarantee_terminal :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
val source_statement_guarantees_terminal :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node -> bool
val source_paragraph_bodies_guarantee_terminal :
  paragraph_body list ->
  Cabol_common.Ast.identifier list -> paragraph_body list -> bool
val source_statements_may_fall_through :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
val source_paragraph_bodies_may_fall_through :
  paragraph_body list ->
  Cabol_common.Ast.identifier list -> paragraph_body list -> bool
val private_empty_exit_controls_fallthrough :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list list -> bool
val evaluate_tail_has_empty_successful_exit :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  ('a * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option -> bool
val evaluate_tail_may_fall_through :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  ('a * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option -> bool
val matching_tail_has_empty_successful_exit :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.when_constr_arm list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option -> bool
val matching_tail_may_fall_through :
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.when_constr_arm list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option -> bool
val search_basic_alternatives : int -> ('a * 'b) list -> 'b -> 'b list
val search_all_alternatives : 'a -> 'a list
val unique_locs : 'a list -> 'a list
val source_statements_have_reachable_public_boundary :
  declaration list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
val source_paragraph_bodies_have_reachable_public_boundary :
  declaration list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list -> paragraph_body list -> bool
val source_statement_has_public_boundary :
  declaration list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node -> bool
val private_controlled_empty_exit_continuation_locs :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  Cabol_common.Ast.loc list
val private_controlled_empty_exit_body_fallthrough_locs :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.loc list
val private_controlled_empty_exit_paragraph_bodies_fallthrough_locs :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  paragraph_body list -> Cabol_common.Ast.loc list
val private_controlled_empty_exit_internal_public_locs :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  Cabol_common.Ast.loc list
val private_controlled_empty_exit_paragraph_bodies_internal_public_locs :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  paragraph_body list -> Cabol_common.Ast.loc list
val evaluate_matching_field_function : declaration list -> string -> string
type dynamic_loop_body_lowering = {
  body_stmts : statement list;
  body_diags : diagnostic list;
  active_after : expression;
  hard_exit : bool;
}
val dynamic_loop_body_result :
  ?hard_exit:bool ->
  statement list ->
  diagnostic list -> expression -> dynamic_loop_body_lowering
val dynamic_loop_inactive : expression
val dynamic_loop_merge_active :
  privacy_env ->
  Cabol_common.Ast.loc ->
  expression -> expression -> expression -> statement list * expression
val dynamic_loop_evaluate_matching_condition :
  declaration list -> Cabol_common.Ast.identifier -> int -> expression
val dynamic_loop_evaluate_matching_binds :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  expression ->
  Cabol_common.Ast.identifier ->
  String.t list -> statement list * diagnostic list
val dynamic_loop_no_match_result :
  Cabol_common.Ast.loc -> expression -> dynamic_loop_body_lowering
val lower_dynamic_loop_statement :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  string ->
  privacy_env ->
  declaration list ->
  condition_binding list ->
  expression ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  dynamic_loop_body_lowering
val lower_dynamic_loop_body :
  (Cabol_common.Ast.loc -> string -> diagnostic) ->
  string ->
  privacy_env ->
  declaration list ->
  condition_binding list ->
  expression ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  dynamic_loop_body_lowering
val runtime_varying_operand_diagnostics :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> value_kind -> Cabol_common.Ast.operand -> diagnostic list
val lower_runtime_perform_varying :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  diagnostic list -> statement list * diagnostic list
val lower_dynamic_perform_varying :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (string * Cabol_common.Ast.integer) list ->
  diagnostic list -> statement list * diagnostic list
val lower_dynamic_perform_until :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (string * Cabol_common.Ast.integer) list ->
  diagnostic list -> statement list * diagnostic list
val mark_assignment_privacy :
  privacy_env -> bool -> declaration option -> unit
val find_occurs_binding_now : privacy_env -> string -> occurs_binding option
val find_occurs_binding_for_decl :
  privacy_env -> declaration -> occurs_binding option
val static_repeated_value_of_decl :
  declaration -> Cabol_common.Ast.operand option
val static_array_override :
  privacy_env -> declaration -> int -> Cabol_common.Ast.operand option
val install_static_array_value :
  privacy_env -> declaration -> int -> Cabol_common.Ast.operand -> unit
val static_occurs_value_of_decl_access :
  privacy_env ->
  declaration list ->
  declaration -> Cabol_common.Ast.operand -> Cabol_common.Ast.operand option
val static_occurs_value_of_access :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand option
val static_literal_of_operand_now :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.literal option
val static_integer_of_operand_now :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.integer option
val static_integer_of_arithmetic_now :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cabol_common.Ast.integer option
val install_static_assignment_now :
  privacy_env -> declaration option -> string option -> unit
val install_static_integer_assignment_now :
  privacy_env -> declaration option -> int option -> unit
val install_static_bytes_for_decl :
  privacy_env -> declaration option -> string -> unit
val static_operand_for_decl :
  privacy_env ->
  declaration list ->
  declaration -> Cabol_common.Ast.operand -> Cabol_common.Ast.operand option
val materialized_occurs_value_of_operand :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand option
val stable_runtime_operand :
  declaration list -> Cabol_common.Ast.operand -> bool
val assignable_materialized_kind : value_kind -> value_kind -> bool
val materialized_source_operand :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand option
val materialized_operand_for_decl :
  privacy_env ->
  declaration list ->
  declaration -> Cabol_common.Ast.operand -> Cabol_common.Ast.operand option
val expression_of_operand_static :
  privacy_env -> declaration list -> Cabol_common.Ast.operand -> expression
val arithmetic_op_to_compact : Cabol_common.Ast.arithmetic_op -> string
val compact_of_arithmetic_expr_static :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> string
val compact_of_condition_static :
  privacy_env ->
  declaration list ->
  condition_binding list -> Cabol_common.Ast.condition -> string
val expression_of_condition_static :
  privacy_env ->
  declaration list ->
  condition_binding list -> Cabol_common.Ast.condition -> expression
val expression_of_evaluate_value_static :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node -> expression
val static_occurs_access_diagnostics :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  declaration -> Cabol_common.Ast.operand list -> diagnostic list
val validate_operand_static_occurs_access :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> diagnostic list
val validate_arithmetic_static_occurs_access :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> diagnostic list
val validate_condition_static_occurs_access :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> diagnostic list
val validate_evaluate_value_static_occurs_access :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  diagnostic list
type dynamic_occurs_read =
    Not_dynamic_occurs_read
  | Dynamic_occurs_read of { guards : statement list;
      source : expression option; source_private : bool;
      diagnostics : diagnostic list;
    }
val static_occurs_values_for_decl :
  privacy_env ->
  declaration list ->
  declaration ->
  occurs_binding ->
  (Cabol_common.Ast.integer * Cabol_common.Ast.operand) list option
val dynamic_occurs_conditional_expression :
  declaration list ->
  declaration ->
  expression ->
  (int * Cabol_common.Ast.operand) list -> string -> expression option
val dynamic_occurs_range_guard :
  Cabol_common.Ast.loc -> string -> expression -> int -> statement
val dynamic_occurs_read_for_decl :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  declaration ->
  occurs_binding -> Cabol_common.Ast.operand -> dynamic_occurs_read
val dynamic_occurs_read_plan :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> dynamic_occurs_read
type guarded_expression = {
  expr : expression;
  guards : statement list;
  diagnostics : diagnostic list;
}
val guarded : expression -> guarded_expression
val combine_guarded :
  expression -> guarded_expression list -> guarded_expression
val source_needs_target_type : Cabol_common.Ast.operand -> bool
val target_typed_source_expression :
  declaration list ->
  declaration option ->
  Cabol_common.Ast.operand -> guarded_expression -> guarded_expression
val guarded_operand_expression :
  ?allow_dynamic:bool ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc -> Cabol_common.Ast.operand -> guarded_expression
val guarded_map_key_expression :
  ?allow_dynamic:bool ->
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.map_decl -> Cabol_common.Ast.operand -> guarded_expression
val map_value_expression :
  declaration list ->
  guarded_expression ->
  Cabol_common.Ast.map_decl -> Cabol_common.Ast.operand -> expression
val guarded_arithmetic_expression :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  guarded_expression
val guarded_condition_expression :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node -> guarded_expression
val guarded_evaluate_value_expression :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  guarded_expression
val fresh_occurs_snapshot_name : privacy_env -> declaration -> int -> string
val mutable_local_snapshot_source :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  declaration ->
  int ->
  Cabol_common.Ast.operand ->
  guarded_expression -> (Cabol_common.Ast.operand * statement list) option
type occurs_assignment_index =
    StaticIndex of int
  | DynamicIndex of Cabol_common.Ast.operand
  | InvalidIndex of string
type occurs_assignment_value =
    AssignmentValue of Cabol_common.Ast.operand * statement list
  | AssignmentValueSkipped
  | AssignmentValueError of string
val occurs_assignment_value :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  declaration ->
  int ->
  Cabol_common.Ast.operand ->
  guarded_expression -> bool -> occurs_assignment_value
val dynamic_occurs_assignment_for_decl :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  declaration ->
  occurs_binding ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand ->
  statement list -> statement list * diagnostic list
val dynamic_occurs_arithmetic_update_for_decl :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  declaration ->
  occurs_binding ->
  Cabol_common.Ast.operand ->
  string -> guarded_expression -> statement list * diagnostic list
val lower_static_occurs_assignment_for_decl :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  declaration ->
  occurs_binding ->
  Cabol_common.Ast.operand list ->
  Cabol_common.Ast.operand ->
  guarded_expression ->
  bool -> diagnostic list -> statement list * diagnostic list
val lower_static_occurs_assignment :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.operand list ->
  Cabol_common.Ast.operand ->
  guarded_expression ->
  bool -> diagnostic list -> statement list * diagnostic list
val lower_static_occurs_arithmetic_update_for_decl :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  declaration ->
  occurs_binding ->
  Cabol_common.Ast.operand list ->
  string ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  guarded_expression ->
  bool -> diagnostic list -> statement list * diagnostic list
val lower_static_occurs_arithmetic_update :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.operand list ->
  string ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  guarded_expression ->
  bool -> diagnostic list -> statement list * diagnostic list
val lower_assignment :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> bool -> statement list * diagnostic list
val lower_set_condition :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  Cabol_common.Ast.loc ->
  String.t -> bool -> statement list * diagnostic list
val lower_move_corresponding :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> string -> bool -> statement list * diagnostic list
type string_piece = {
  piece_expr : expression;
  piece_width : int;
  piece_private : bool;
  piece_literal : string option;
}
type runtime_string_piece_option = {
  runtime_piece_expr : expression;
  runtime_piece_width : int;
  runtime_piece_condition : string;
  runtime_piece_private : bool;
  runtime_piece_full_source : bool;
}
type runtime_string_pointer_context = {
  runtime_pointer_name : Cabol_common.Ast.identifier;
  runtime_pointer_decl : declaration;
  runtime_pointer_expr : expression;
  runtime_pointer_static_start : int option;
}
type runtime_string_pointer_case = {
  runtime_case_condition : string;
  runtime_case_target_expr : expression;
  runtime_case_width : int;
  runtime_case_needs_target : bool;
}
type string_pointer_plan = {
  pointer_name : Cabol_common.Ast.identifier;
  pointer_next : expression;
  pointer_next_static : int option;
  target_prefix : string option;
  target_suffix : string option;
  runtime_guard : statement list;
  runtime_rewrite : bool;
}
type unstring_static_plan = {
  unstring_pieces : string list;
  unstring_pointer_next : int option;
}
type runtime_unstring_pointer_context = {
  runtime_unstring_pointer_name : Cabol_common.Ast.identifier;
  runtime_unstring_pointer_expr : expression;
  runtime_unstring_pointer_static_start : int option;
}
val find_substring_from : string -> string -> int -> int option
val find_substring : string -> string -> int option
val split_literal_string : string -> string -> string list option
val compact_of_string_piece :
  declaration list ->
  Cabol_common.Ast.operand -> int -> string option -> string
val string_piece_of_literal : Cabol_common.Ast.literal -> int -> string_piece
val string_concat_expression : string -> string_piece list -> expression
val with_nonempty_literal_piece :
  Cabol_common.Ast.literal -> int -> string_piece list -> string_piece list
val collect_options : 'a option list -> 'a list option
val static_literal_of_operand :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.literal option
val static_string_piece :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.string_delimiter option -> Cabol_common.Ast.literal option
val validate_unstring_pointer :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc -> int -> string -> int option * diagnostic list
val validate_unstring_tallying :
  declaration list ->
  Cabol_common.Ast.loc -> string -> declaration option * diagnostic list
val static_unstring_plan :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand list ->
  string option -> unstring_static_plan option * diagnostic list
val fixed_bytes_width_of_operand :
  declaration list -> Cabol_common.Ast.operand -> int option
val delimiter_match_expr : expression -> expression -> int -> int -> string
val int_range : int -> int -> int list
val or_compact : string list -> string
val not_compact : string -> string
val and_compact : String.t list -> String.t
val runtime_slice_expression : expression -> int -> int -> expression
val runtime_unstring_size_diagnostic :
  ?exact:bool -> Cabol_common.Ast.loc -> int -> int -> int -> diagnostic
val target_width_for_unstring :
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  declaration option * int option * diagnostic list
val runtime_unstring_pointer_range_guard :
  Cabol_common.Ast.loc -> string -> expression -> int -> statement
val validate_runtime_unstring_pointer_context :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  int ->
  Cabol_common.Ast.identifier ->
  runtime_unstring_pointer_context option * diagnostic list
val runtime_unstring_required_delimiters :
  expression -> expression -> int -> int -> int list -> (int * string) list
val runtime_unstring_forbidden_delimiter_tests :
  expression -> expression -> int -> int -> int -> int list -> string list
val runtime_unstring_guard :
  Cabol_common.Ast.loc ->
  expression ->
  expression ->
  Cabol_common.Ast.operand -> int -> int -> int -> int list -> statement list
val runtime_unstring_invalid_delimiter_condition :
  expression -> expression -> int -> int -> int -> int list -> string
val runtime_unstring_pointer_delimiter_guard :
  Cabol_common.Ast.loc ->
  expression ->
  expression ->
  Cabol_common.Ast.operand ->
  int ->
  int ->
  int list -> runtime_unstring_pointer_context -> int list -> statement list
val runtime_unstring_target_exprs :
  expression -> int -> int -> int list -> expression list
val runtime_unstring_pointer_target_exprs :
  expression ->
  runtime_unstring_pointer_context ->
  int list -> int -> int list -> expression list
val lower_runtime_unstring_statement :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.unstring_stmt -> (statement list * diagnostic list) option
val static_exact_bytes_of_identifier :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> (declaration * string) option * diagnostic list
val static_nonempty_bytes_of_operand :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  string -> Cabol_common.Ast.literal option * diagnostic list
val count_non_overlapping : string -> string -> int
val fixed_bytes_decl_of_identifier :
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> string -> (declaration * int) option * diagnostic list
val fixed_nonempty_bytes_of_operand :
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  string -> (int * expression) option * diagnostic list
val runtime_inspect_count_statements :
  privacy_env ->
  Cabol_common.Ast.loc ->
  expression -> int -> expression -> int -> statement list * expression
val runtime_byte_piece : expression -> int -> string_piece
val runtime_concat_expression :
  string -> (expression * int) list -> expression
val runtime_string_pointer_expression :
  expression -> expression -> int -> string_piece list -> int -> expression
val runtime_inspect_replacement_statements :
  privacy_env ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.inspect_replacing ->
  expression -> int -> expression -> int -> expression -> int ->
  statement list * expression
val lower_tallying_assignment :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  expression -> bool -> int option -> statement list * diagnostic list
val inspect_occurs_kind_compatible : value_kind -> value_kind -> bool
val static_bool_of_operand_now :
  privacy_env -> declaration list -> Cabol_common.Ast.operand -> bool option
val static_inspect_occurs_equal :
  privacy_env ->
  declaration list ->
  value_kind ->
  Cabol_common.Ast.operand -> Cabol_common.Ast.operand -> bool option
val static_inspect_occurs_count :
  privacy_env ->
  declaration list ->
  value_kind ->
  ('a * Cabol_common.Ast.operand) list ->
  Cabol_common.Ast.operand -> int option
val runtime_inspect_occurs_count_expression :
  declaration list ->
  declaration ->
  string -> ('a * Cabol_common.Ast.operand) list -> expression -> expression
val lower_inspect_occurs_tallying :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.inspect_for ->
  declaration -> occurs_binding -> statement list * diagnostic list
val replace_non_overlapping :
  ?first_only:bool -> string -> string -> string -> string
val replace_leading : string -> string -> string -> string
val show_string_source :
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option ->
  string
val show_string_statement :
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  string -> string
val lower_string_piece :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option ->
  string_piece option * diagnostic list
val runtime_string_delimiter_size_diagnostic :
  Cabol_common.Ast.loc ->
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  string -> int -> diagnostic
val runtime_string_empty_expr : expression -> expression
val runtime_string_prefix_expr : expression -> int -> int -> expression
val runtime_string_option_for_width :
  expression ->
  expression -> int -> int -> int -> runtime_string_piece_option option
val runtime_string_is_dynamic_delimiter :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option -> bool
val runtime_string_fixed_piece_options :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.string_delimiter option ->
  runtime_string_piece_option list option * diagnostic list
val runtime_string_dynamic_piece_options :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand ->
  runtime_string_piece_option list option * diagnostic list
val runtime_string_piece_options :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option ->
  runtime_string_piece_option list option * diagnostic list
val runtime_string_width_combinations :
  int ->
  runtime_string_piece_option list list ->
  runtime_string_piece_option list list
val runtime_string_combo_condition :
  runtime_string_piece_option list -> String.t
val runtime_string_combo_expression :
  string -> runtime_string_piece_option list -> expression
val runtime_string_select_expression :
  string -> runtime_string_piece_option list list -> expression
val runtime_string_guard_reason :
  ('a * Cabol_common.Ast.string_delimiter option) list ->
  string -> int -> runtime_string_piece_option list list -> string
val runtime_string_guard :
  Cabol_common.Ast.loc ->
  ('a * Cabol_common.Ast.string_delimiter option) list ->
  string -> int -> runtime_string_piece_option list list -> statement list
val runtime_string_pointer_delimiter_guard :
  Cabol_common.Ast.loc ->
  runtime_string_pointer_context ->
  string -> runtime_string_piece_option list list -> statement list
val runtime_string_has_private_piece :
  runtime_string_piece_option list list -> bool
val target_has_current_runtime_value :
  privacy_env -> declaration option -> bool
val validate_runtime_string_pointer_context :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier option ->
  runtime_string_pointer_context option * diagnostic list
val runtime_string_combo_width : runtime_string_piece_option list -> int
val runtime_string_combinations_up_to :
  int ->
  runtime_string_piece_option list list ->
  runtime_string_piece_option list list
val runtime_string_pointer_rewrite_expression :
  expression -> int -> expression -> int -> int -> expression
val runtime_string_pointer_cases :
  runtime_string_pointer_context ->
  expression ->
  int ->
  runtime_string_piece_option list list -> runtime_string_pointer_case list
val runtime_string_pointer_valid_combos :
  runtime_string_pointer_context ->
  int ->
  runtime_string_piece_option list list ->
  runtime_string_piece_option list list
val runtime_string_pointer_guard :
  Cabol_common.Ast.loc ->
  runtime_string_pointer_context ->
  runtime_string_pointer_case list -> statement list
val runtime_string_select_pointer_target :
  string -> runtime_string_pointer_case list -> expression
val runtime_string_pointer_next_expression :
  runtime_string_pointer_context ->
  runtime_string_piece_option list list -> expression
val lower_runtime_string_delimiter_statement :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  (Cabol_common.Ast.operand * Cabol_common.Ast.string_delimiter option) list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier option ->
  declaration option ->
  int option ->
  diagnostic list ->
  diagnostic list -> (statement list * diagnostic list) option
val string_pointer_range_guard :
  Cabol_common.Ast.loc -> string -> expression -> int -> int -> statement
val lower_string_pointer_plan :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  declaration option ->
  int ->
  Cabol_common.Ast.identifier option ->
  int -> string_pointer_plan option * diagnostic list
val lower_string_statement :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.string_stmt -> statement list * diagnostic list
val lower_unstring_statement :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.unstring_stmt -> statement list * diagnostic list
val lower_inspect_tallying :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.inspect_for -> statement list * diagnostic list
val lower_inspect_replacing :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.inspect_replacing ->
  Cabol_common.Ast.operand ->
  Cabol_common.Ast.operand -> statement list * diagnostic list
val handler_diagnostics :
  Cabol_common.Ast.loc -> string -> 'a option -> 'b option -> diagnostic list
val lower_compute_assignment :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cabol_common.Ast.identifier -> statement list * diagnostic list
val lower_arithmetic_update :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand -> bool -> statement list * diagnostic list
val lower_data_constr_call :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand list ->
  Cabol_common.Ast.identifier option -> statement list * diagnostic list
val lower_statement :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  statement list * diagnostic list
val lower_perform :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.perform_stmt -> statement list * diagnostic list
val lower_perform_varying :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  statement list * diagnostic list
val lower_perform_until :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  statement list * diagnostic list
val lower_perform_paragraph :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier -> statement list * diagnostic list
val lower_perform_bodies :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  paragraph_body list -> statement list * diagnostic list
val lower_evaluate :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  (Cabol_common.Ast.value_or_condition Cabol_common.Ast.node *
   Cabol_common.Ast.statement Cabol_common.Ast.node list)
  list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option ->
  statement list * diagnostic list
val lower_evaluate_matching_binds :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  String.t list -> statement list * diagnostic list
val lower_evaluate_matching :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.when_constr_arm list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option ->
  statement list * diagnostic list
val find_occurs_binding :
  privacy_env -> Cabol_common.Ast.identifier -> occurs_binding option
val same_identifier :
  Cabol_common.Ast.identifier -> Cabol_common.Ast.identifier -> bool
val static_occurs_values :
  privacy_env ->
  declaration list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.integer ->
  (Cabol_common.Ast.integer * Cabol_common.Ast.operand) list
val search_value_for_index :
  search_value_context ->
  Cabol_common.Ast.integer -> Cabol_common.Ast.operand option
val search_all_current_values_available : search_value_context -> bool
val search_index_supported :
  search_value_context -> bool -> Cabol_common.Ast.operand list -> bool
val search_current_index_used :
  search_value_context -> Cabol_common.Ast.operand list -> bool
val search_replacement_value :
  search_value_context ->
  bool -> Cabol_common.Ast.operand list -> Cabol_common.Ast.operand option
val search_operand_value_diagnostics :
  Cabol_common.Ast.loc ->
  search_value_context -> bool -> Cabol_common.Ast.operand -> diagnostic list
val search_arithmetic_value_diagnostics :
  Cabol_common.Ast.loc ->
  search_value_context ->
  bool ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node -> diagnostic list
val search_condition_value_diagnostics :
  search_value_context ->
  bool -> Cabol_common.Ast.condition Cabol_common.Ast.node -> diagnostic list
val search_value_or_condition_value_diagnostics :
  search_value_context ->
  bool ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  diagnostic list
val search_statement_value_diagnostics :
  search_value_context ->
  bool -> Cabol_common.Ast.statement Cabol_common.Ast.node -> diagnostic list
val search_statements_value_diagnostics :
  search_value_context ->
  bool ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> diagnostic list
val search_perform_value_diagnostics :
  search_value_context ->
  bool -> Cabol_common.Ast.perform_stmt -> diagnostic list
val search_nested_search_value_diagnostics :
  search_value_context ->
  bool -> Cabol_common.Ast.search_stmt -> diagnostic list
val replace_search_operand :
  search_value_context ->
  bool -> Cabol_common.Ast.operand -> Cabol_common.Ast.operand
val replace_search_operand_node :
  search_value_context ->
  bool ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node
val replace_search_arithmetic :
  search_value_context ->
  bool ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node ->
  Cabol_common.Ast.arithmetic_expr Cabol_common.Ast.node
val replace_search_condition :
  search_value_context ->
  bool ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node
val replace_search_value_or_condition :
  search_value_context ->
  bool ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node
val replace_search_statement :
  search_value_context ->
  bool ->
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node
val replace_search_statements :
  search_value_context ->
  bool ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list
val replace_search_perform :
  search_value_context ->
  bool -> Cabol_common.Ast.perform_stmt -> Cabol_common.Ast.perform_stmt
val replace_nested_search :
  search_value_context ->
  bool -> Cabol_common.Ast.search_stmt -> Cabol_common.Ast.search_stmt
val lower_search_when_clauses :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  (Cabol_common.Ast.condition Cabol_common.Ast.node *
   Cabol_common.Ast.statement Cabol_common.Ast.node list)
  list ->
  statement list * diagnostic list -> statement list * diagnostic list
val lower_search_unrolled :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.identifier option ->
  (Cabol_common.Ast.condition Cabol_common.Ast.node *
   Cabol_common.Ast.statement Cabol_common.Ast.node list)
  list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  statement list * diagnostic list
val lower_search_statement :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.search_stmt -> statement list * diagnostic list
val lower_statements :
  privacy_env ->
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  Cabol_common.Ast.identifier list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  statement list * diagnostic list
val missing_entry_argument_diagnostic :
  Cabol_common.Ast.loc -> string -> string -> diagnostic
val entry_argument_storage_diagnostic :
  Cabol_common.Ast.loc -> string -> declaration -> diagnostic
type return_summary = {
  value_returns : (string * Cabol_common.Ast.loc) list;
  empty_returns : Cabol_common.Ast.loc list;
  guaranteed_terminal : bool;
}
val empty_return_summary : return_summary
val merge_return_summaries : return_summary list -> bool -> return_summary
val summarize_statement_returns : statement -> return_summary
val summarize_body_returns : statement list -> return_summary
val return_type_for_body :
  Cabol_common.Ast.loc -> statement list -> string * diagnostic list
val lookup_entry_argument :
  declaration list ->
  Cabol_common.Ast.loc ->
  string -> Cabol_common.Ast.identifier -> declaration * diagnostic list
val lower_entry :
  declaration list ->
  condition_binding list ->
  paragraph_body list ->
  occurs_binding list ->
  Cabol_common.Ast.entry_point Cabol_common.Ast.node ->
  circuit * synthetic_value list * diagnostic list
val type_of_expression : declaration list -> expression -> string
val host_calls_of_statement :
  statement ->
  (string * string * expression list * string list * expression option *
   Cabol_common.Ast.loc)
  list
val validate_witness_signatures :
  declaration list -> circuit list -> diagnostic list
val lower_program : Cabol_common.Ast.program -> t

(** Refuse emitted-name collisions after group qualification; repeated uses of
    one witness callback remain valid. *)
val validate_compact_names : declaration list -> circuit list -> diagnostic list
