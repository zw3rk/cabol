(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val assoc_int_opt :
  'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val field_or_null : 'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> 'b
val unique_strings : 'a list -> 'a list
val compact_type_starts_with : string -> string -> bool
val bytes_length_of_compact_type : string -> int option
val vector_element_type : string -> string option
val exact_byte_length_json : string -> [> `Int of int | `Null ]
val boundary_kind : String.t -> string
val byte_length_policy_json :
  Cabol_common.Ast.usage option -> string -> [> `Null | `String of string ]
val minimum_integer_json : string -> [> `Int of int | `Null ]
val field_payload_required_json : String.t -> [> `Bool of bool ]
val boundary_fields :
  ?usage:Cabol_common.Ast.usage ->
  String.t ->
  (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
  list
val usage_of_map_type :
  Cabol_common.Ast.map_type -> Cabol_common.Ast.usage option
val map_component_boundary_json :
  Cabol_common.Ast.map_type ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val map_expression_component_boundary_json :
  Cabol_common.Ast.map_type ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val map_boundary_json :
  Cabol_common.Ast.map_decl ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list ])
       list ]
val declaration_boundary_json :
  ?role:Cabol_common.Ast.identifier ->
  Midnight_ir.declaration ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of string ])
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val find_decl_by_compact :
  Midnight_ir.t ->
  String.t -> Midnight_ir.declaration option
val names_for_storage :
  Midnight_ir.storage_class ->
  Midnight_ir.t -> (string, unit) Hashtbl.t
val declarations_for_storage :
  Midnight_ir.storage_class ->
  Midnight_ir.t -> Midnight_ir.declaration list
val expression_type :
  Midnight_ir.t ->
  Midnight_ir.expression -> string
val expression_usage :
  Midnight_ir.t ->
  Midnight_ir.expression -> Cabol_common.Ast.usage option
val expression_boundary_json :
  ?compact_type:String.t ->
  Midnight_ir.t ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `Null | `String of String.t ])
       list ]
val expression_references_names :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
(* Witness-storage reads are intentionally direct-eligible: they cross no
   boundary, so no reason is ever produced (DEF-E-25). *)
val expr_read_reasons : Midnight_ir.expression -> string list
val host_call_return_reasons :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.expression option -> string list
val assignment_target_reasons :
  (string, 'a) Hashtbl.t ->
  disclosure:bool -> Midnight_ir.expression -> string list
val map_insert_target_reasons :
  ('a, 'b) Hashtbl.t -> disclosure:bool -> 'a -> string list
val direct_ineligibility_reasons :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.statement -> string list
val circuit_ineligibility_reasons :
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t -> Midnight_ir.circuit -> string list
val ledger_references :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
val ledger_write_for_expr :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
type boundary_acc = {
  ledger_reads : string list;
  ledger_writes : string list;
  ledger_write_events : Yojson.Safe.t list;
  map_lookup_evidence : Yojson.Safe.t list;
  witness_callbacks : Yojson.Safe.t list;
  disclosure_moves : Yojson.Safe.t list;
  rejection_points : Yojson.Safe.t list;
  display_diagnostics : Yojson.Safe.t list;
}
type ledger_write_path_step = {
  branch_kind : string;
  branch_arm : string;
  branch_arm_ordinal : int;
  branch_arm_statement_count : int;
  branch_condition : Midnight_ir.expression;
  branch_loc : Cabol_common.Ast.loc;
}
val empty_acc : boundary_acc
val merge_acc : boundary_acc -> boundary_acc -> boundary_acc
val map_lookup_evidence_json :
  Midnight_ir.t ->
  String.t ->
  string ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of string ])
                   list
               | `Bool of bool
               | `Int of int
               | `List of [> `Int of int ] list
               | `Null
               | `String of String.t ])
             list
         | `Bool of bool
         | `List of [> `String of string ] list
         | `String of String.t ])
       list ]
  option
val map_lookup_evidence_of_expr :
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  Cabol_common.Ast.loc ->
  Midnight_ir.expression ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of string ])
                   list
               | `Bool of bool
               | `Int of int
               | `List of [> `Int of int ] list
               | `Null
               | `String of String.t ])
             list
         | `Bool of bool
         | `List of [> `String of string ] list
         | `String of String.t ])
       list ]
  list
val acc_of_expr :
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  Cabol_common.Ast.loc ->
  Midnight_ir.expression -> boundary_acc
val host_call_json :
  Midnight_ir.t ->
  string ->
  string ->
  Midnight_ir.expression list ->
  String.t list ->
  Midnight_ir.expression option ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of String.t ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   [> `Bool of bool
                    | `Int of int
                    | `Null
                    | `String of String.t ])
                  list ]
             list
         | `Null
         | `String of string ])
       list ]
val assign_disclosure_json :
  Midnight_ir.t ->
  Midnight_ir.expression ->
  Midnight_ir.expression ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of String.t ])
             list
         | `String of string ])
       list ]
val map_write_operation_boundary_fields :
  Midnight_ir.map_write_operation ->
  (string * [> `Bool of bool | `String of string ]) list
val map_read_modify_required_evidence : string list
val map_output_semantics_promoted_status : string
val map_output_semantics_blocked_status : string
val map_output_semantics_status :
  Midnight_ir.map_write_operation -> string
val map_read_modify_lookup_evidence_status : string
val map_read_modify_old_value_status : string
val map_read_modify_evidence_binding_fields :
  ?map_name:string ->
  ?key:Midnight_ir.expression ->
  Midnight_ir.t ->
  Midnight_ir.map_write_operation ->
  (string *
   [> `Assoc of
        (string *
         [> `Bool of bool | `Int of int | `Null | `String of String.t ])
        list
    | `List of [> `String of string ] list
    | `Null
    | `String of string ])
  list
val map_disclosure_json :
  Midnight_ir.t ->
  string ->
  Midnight_ir.expression ->
  Midnight_ir.expression ->
  Midnight_ir.map_write_operation ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of String.t ])
             list
         | `Bool of bool
         | `List of [> `String of string ] list
         | `Null
         | `String of string ])
       list ]
val ledger_write_path_step_id : ledger_write_path_step -> string
val ledger_write_path_step_json :
  Midnight_ir.t ->
  int ->
  ledger_write_path_step ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of String.t ])
             list
         | `Int of int
         | `String of string ])
       list ]
val ledger_write_path_policy : string
val ledger_write_path_boundary_phase : string
val ledger_write_path_status : string
val ledger_write_path_selected_status : string
val ledger_write_path_ambiguous_status : string
val ledger_write_path_unsupported_status : string
val ledger_write_path_ambiguous_code : string
val ledger_write_path_unsupported_code : string
val ledger_write_path_selected_boundary_status : string
val ledger_write_path_ambiguous_boundary_status : string
val ledger_write_path_unsupported_boundary_status : string
val ledger_write_path_mixed_boundary_status : string
val ledger_write_path_ready_status : string
val ledger_write_path_fields :
  Midnight_ir.t ->
  ledger_write_path_step list ->
  (string *
   [> `Bool of bool
    | `Int of int
    | `List of
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of String.t ])
                   list
               | `Int of int
               | `String of string ])
             list ]
        list
    | `String of string ])
  list
val declaration_boundary_or_name_json :
  Midnight_ir.t ->
  Cabol_common.Ast.identifier ->
  String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of string ])
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val ledger_write_event_name :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val ledger_write_event_id :
  int -> [> `Assoc of (string * [> `String of string ]) list ] -> string
val ledger_write_event_with_ordinal :
  int ->
  ([> `Assoc of (string * 'a) list | `Int of int | `String of string ] as 'a) ->
  [> `Assoc of (string * 'a) list ]
val ledger_write_event_path_sensitive :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val path_sensitive_ledger_write_events :
  ([> `Assoc of (string * [> `Bool of bool ]) list ] as 'a) list -> 'a list
val ledger_write_event_disclosed :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val ledger_write_event_native_scalar_field_boundary :
  [> `Assoc of (string * [> `String of String.t ]) list ] -> bool
val ledger_write_event_selectable_branch_boundary :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of String.t ]) list ])
       list ] ->
  bool
val ledger_write_path_step :
  [> `Assoc of (string * [> `List of 'a list ]) list ] -> 'a option
val ledger_write_path_step_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val ledger_write_path_step_int :
  'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val ledger_write_path_step_location_key :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Int of int ]) list ]) list ] ->
  string option
val ledger_write_path_step_condition_key :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of 'a ]) list ]) list ] ->
  'a option
val ledger_write_path_step_branch_key :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `String of string ])
       list ] ->
  string option
type branch_ledger_write_event = {
  branch_ledger_write_event_id : string option;
  branch_ledger_write_target : string;
  branch_ledger_write_key : string;
  branch_ledger_write_arm : string;
  branch_ledger_write_arm_ordinal : int;
  branch_ledger_write_arm_statement_count : int;
}
val branch_ledger_write_event_of_row :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ] ->
  branch_ledger_write_event option
val branch_ledger_write_event_groups :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ]
  list -> (string * branch_ledger_write_event list) list
val string_list_has_duplicates : String.t list -> bool
val branch_arm_target_set : branch_ledger_write_event list -> String.t list
val branch_arm_is_exhaustive_write_set :
  branch_ledger_write_event list -> bool
val selected_branch_ledger_write_targets_for_group :
  branch_ledger_write_event list -> String.t list
val selected_branch_ledger_write_events_for_group :
  branch_ledger_write_event list -> branch_ledger_write_event list
val branch_ledger_write_event_identity : branch_ledger_write_event -> string
val selected_branch_ledger_write_event_identities :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ]
  list -> String.t list
val ledger_write_row_selected_branch_event :
  String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ] ->
  bool
val ledger_write_path_diagnostic_fields :
  String.t list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of String.t ]) list
         | `Bool of bool
         | `List of
             [> `Assoc of
                  (string *
                   [> `Assoc of
                        (string * [> `Int of int | `String of string ]) list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ] ->
  (string *
   [> `List of [> `String of string ] list | `Null | `String of string ])
  list
val annotate_ledger_write_event :
  String.t list ->
  ([> `Assoc of
        (string *
         [> `Assoc of (string * [> `String of String.t ]) list
          | `Bool of bool
          | `List of
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string * [> `Int of int | `String of string ]) list
                     | `Int of int
                     | `String of string ])
                   list
               | `String of string ]
              list
          | `Null
          | `String of string ])
        list ]
   as 'a) ->
  'a
val ledger_write_events_with_ordinals :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `List of
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `Int of int
               | `String of string ])
             list
         | `String of string ]
        list
    | `Null
    | `String of String.t ]
   as 'a)
  list -> [> `Assoc of (string * 'a) list ] list
val ledger_write_path_event_status :
  String.t ->
  ([> `Assoc of (string * [> `String of String.t ]) list ] as 'a) list ->
  'a list
val string_list_field :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val unique_sorted_event_targets :
  [> `Assoc of (string * [> `String of String.t ]) list ] list ->
  String.t list
val ledger_write_path_diagnostic_codes :
  [> `Assoc of (string * [> `List of [> `String of String.t ] list ]) list ]
  list -> String.t list
val ledger_write_path_summary_fields :
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `List of [> `String of String.t ] list
         | `String of String.t ])
       list ]
  list ->
  (string *
   [> `Int of int
    | `List of [> `String of String.t ] list
    | `String of string ])
  list
val map_ledger_write_events :
  ([> `Assoc of (string * [> `String of string ]) list ] as 'a) list ->
  'a list
val assignment_ledger_write_event_json :
  Midnight_ir.t ->
  ledger_write_path_step list ->
  Midnight_ir.expression ->
  Midnight_ir.expression ->
  bool ->
  Cabol_common.Ast.loc ->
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
                           | `Null
                           | `String of string ])
                         list
                     | `String of string ])
                   list
               | `Bool of bool
               | `Int of Cabol_common.Ast.integer
               | `List of [> `String of Cabol_common.Ast.identifier ] list
               | `Null
               | `String of String.t ])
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
                          | `Null
                          | `String of String.t ])
                        list
                    | `Int of int
                    | `String of string ])
                  list ]
             list
         | `String of string ])
       list ]
val map_ledger_write_event_json :
  Midnight_ir.t ->
  ledger_write_path_step list ->
  String.t ->
  Midnight_ir.expression ->
  Midnight_ir.expression ->
  Midnight_ir.map_write_operation ->
  Cabol_common.Ast.loc ->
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
                           | `Null
                           | `String of string ])
                         list
                     | `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of String.t ])
                   list
               | `Bool of bool
               | `Int of Cabol_common.Ast.integer
               | `List of [> `String of Cabol_common.Ast.identifier ] list
               | `Null
               | `String of String.t ])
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
                          | `Null
                          | `String of String.t ])
                        list
                    | `Int of int
                    | `String of string ])
                  list
              | `String of string ]
             list
         | `Null
         | `String of String.t ])
       list ]
val rejection_json :
  'a ->
  'a option ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Int of int | `String of string ]) list
         | `Null
         | `String of 'a ])
       list ]
val display_json :
  Midnight_ir.t ->
  Midnight_ir.expression ->
  Cabol_common.Ast.loc ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of String.t ])
             list ])
       list ]
val branch_path_statement_count :
  Midnight_ir.statement list -> int
val boundary_of_statement :
  ?path:ledger_write_path_step list ->
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  Midnight_ir.statement -> boundary_acc
val boundary_of_circuit :
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  Midnight_ir.circuit -> boundary_acc
val unique_json_by_string :
  'a -> ([> `Assoc of ('a * [> `String of 'c ]) list ] as 'b) list -> 'b list
val declaration_for_name_json :
  Midnight_ir.t ->
  Cabol_common.Ast.identifier ->
  String.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of string ])
                   list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val return_values_of_circuit :
  Midnight_ir.circuit ->
  Midnight_ir.expression list
val consistent_static_return_occurs_count :
  Midnight_ir.t ->
  Midnight_ir.circuit -> Cabol_common.Ast.integer option
val proof_return_boundary_json :
  ?occurs_count:int ->
  String.t ->
  [> `Assoc of
       (string *
        [> `Bool of bool | `Int of int | `Null | `String of String.t ])
       list ]
val optional_boundary_fields :
  'a list -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> ('a * 'b) list
val local_proof_boundary_name_fields :
  [> `Assoc of (string * ([> `Null ] as 'a)) list ] -> (string * 'a) list
val local_proof_input_row :
  input_kind:'a ->
  failure_phase:'a ->
  ([> `Assoc of (string * 'b) list | `Bool of bool | `Null | `String of 'a ]
   as 'b) ->
  [> `Assoc of (string * 'b) list ]
val local_proof_witness_return_row :
  ([> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Null
    | `String of String.t ]
   as 'a) ->
  [> `Assoc of (string * 'a) list ]
val local_proof_output_row :
  output_kind:string ->
  ([> `Assoc of (string * 'a) list | `Null | `String of string ] as 'a) ->
  [> `Assoc of (string * 'a) list ]
val local_proof_return_output_json :
  String.t ->
  ([> `Bool of bool | `Int of int | `Null | `String of String.t ] as 'a) ->
  [> `Assoc of (string * 'a) list ]
val local_proof_inputs_json :
  ?map_lookup_evidence:([> `Assoc of
                             (string *
                              ([> `Assoc of (string * 'b) list
                                | `Bool of bool
                                | `Null
                                | `String of String.t ]
                               as 'b))
                             list ]
                        as 'a)
                       list ->
  'b list ->
  'b list ->
  'b list ->
  [> `Assoc of (string * [> `Int of int | `List of 'a list ]) list ]
val local_proof_outputs_json :
  ?ledger_write_events:([> `Assoc of
                             (string *
                              ([> `Assoc of (string * 'b) list
                                | `Null
                                | `String of string ]
                               as 'b))
                             list ]
                        as 'a)
                       list ->
  String.t ->
  ([> `Bool of bool | `Int of int | `Null | `String of String.t ] as 'c) ->
  'b list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * 'c) list | `Int of int | `List of 'a list ])
       list ]
val proof_surface :
  proof_required:bool -> witness_callbacks:'a list -> string
val proof_artifact_policy : string -> string
val circuit_boundary_json :
  Midnight_ir.t ->
  (string, 'a) Hashtbl.t ->
  (string, 'b) Hashtbl.t ->
  Midnight_ir.circuit ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string *
                    [> `Assoc of
                         (string *
                          [> `Bool of bool
                           | `Int of Cabol_common.Ast.integer
                           | `Null
                           | `String of String.t ])
                         list
                     | `Bool of bool
                     | `Int of int
                     | `Null
                     | `String of String.t ])
                   list
               | `Bool of bool
               | `Int of Cabol_common.Ast.integer
               | `List of Yojson.Safe.t list
               | `Null
               | `String of String.t ])
             list
         | `Bool of bool
         | `Int of int
         | `List of Yojson.Safe.t list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val circuit_compact_name :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
val circuit_bool :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val status_of :
  [> `Assoc of (string * [> `Bool of bool ]) list ] list -> string
val names_with_bool :
  string ->
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  'a list
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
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
                               [> `Assoc of
                                    (string *
                                     [> `Bool of bool
                                      | `Int of Cabol_common.Ast.integer
                                      | `Null
                                      | `String of String.t ])
                                    list
                                | `Bool of bool
                                | `Int of int
                                | `Null
                                | `String of String.t ])
                              list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of Yojson.Safe.t list
                          | `Null
                          | `String of String.t ])
                        list
                    | `Bool of bool
                    | `Int of Cabol_common.Ast.integer
                    | `List of Yojson.Safe.t list
                    | `Null
                    | `String of Cabol_common.Ast.identifier ])
                  list
              | `String of Cabol_common.Ast.identifier ]
             list
         | `String of Cabol_common.Ast.identifier ])
       list ]
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> string
