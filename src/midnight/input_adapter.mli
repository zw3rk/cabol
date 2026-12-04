(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

type boundary_value =
    Bytes of string
  | Integer of int
  | Bool of bool
  | Field of string
  | MapEntries of (boundary_value * boundary_value) list
  | Vector of boundary_value list
  | Unit
type failure_phase = Input_adapter | Proof_setup
type phased_diagnostic = {
  phase : failure_phase;
  diagnostic : Midnight_ir.diagnostic;
}
val string_of_failure_phase : failure_phase -> string
val phased_diagnostic_to_yojson :
  phased_diagnostic ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Assoc of
                   (string * [> `Int of int | `String of string ]) list
               | `String of string ])
             list
         | `String of string ])
       list ]
val with_phase :
  failure_phase ->
  Midnight_ir.diagnostic list -> phased_diagnostic list
val diagnostics_of_phased :
  phased_diagnostic list -> Midnight_ir.diagnostic list
val normalized_name : string -> string
val diagnostic :
  Cabol_common.Ast.loc ->
  string -> string -> Midnight_ir.diagnostic
val bytes_width : string -> int option
val vector_element_type : string -> string option
type compact_kind =
    KindBytes of int
  | KindVector of string
  | KindUint
  | KindBool
  | KindField
  | KindUnknown
val compact_kind : String.t -> compact_kind
val value_kind : boundary_value -> string
val type_error :
  Cabol_common.Ast.loc ->
  string -> string -> boundary_value -> Midnight_ir.diagnostic
val size_error :
  Cabol_common.Ast.loc ->
  string -> int -> int -> bool -> Midnight_ir.diagnostic
val range_error :
  ?redact_actual:bool ->
  Cabol_common.Ast.loc ->
  string -> string -> string -> Midnight_ir.diagnostic
val vector_count_error :
  Cabol_common.Ast.loc ->
  string -> int -> int -> Midnight_ir.diagnostic
val duplicate_map_key_error :
  Cabol_common.Ast.loc ->
  string -> int -> int -> Midnight_ir.diagnostic
val validate_bytes_value :
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.usage option ->
  int -> int -> Midnight_ir.diagnostic list
val compact_type_of_map_type : Cabol_common.Ast.map_type -> string
val usage_of_map_type :
  Cabol_common.Ast.map_type -> Cabol_common.Ast.usage option
val boundary_key_fingerprint : boundary_value -> string option
val validate_compact_value :
  ?redact_actual:bool ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.usage option ->
  String.t -> boundary_value -> Midnight_ir.diagnostic list
val duplicate_map_key_errors :
  Cabol_common.Ast.loc ->
  string ->
  (boundary_value * 'a) list -> Midnight_ir.diagnostic list
val validate_map_entries :
  ?redact_actual:bool ->
  Cabol_common.Ast.loc ->
  string ->
  Cabol_common.Ast.map_decl ->
  (boundary_value * boundary_value) list ->
  Midnight_ir.diagnostic list
val validate_decl_value :
  ?redact_actual:bool ->
  Midnight_ir.declaration ->
  boundary_value -> Midnight_ir.diagnostic list
val name_matches : string -> string -> string -> bool
val source_name_counts :
  Midnight_ir.declaration list -> (string, int) Hashtbl.t
val source_alias_allowed :
  (string, int) Hashtbl.t -> Midnight_ir.declaration -> bool
val supplied_name_matches_decl :
  (string, int) Hashtbl.t ->
  string -> Midnight_ir.declaration -> bool
val supplied_lookup_with_counts :
  (string, int) Hashtbl.t ->
  (string * 'a) list ->
  Midnight_ir.declaration -> (string * 'a) option
val find_entry :
  Midnight_ir.t ->
  string -> Midnight_ir.circuit option
val supplied_lookup :
  (string * 'a) list ->
  Midnight_ir.declaration -> (string * 'a) option
val missing_entry_error : string -> Midnight_ir.diagnostic
val missing_argument_error :
  Midnight_ir.circuit ->
  Midnight_ir.declaration ->
  Midnight_ir.diagnostic
val unexpected_argument_error :
  Midnight_ir.circuit ->
  string -> Midnight_ir.diagnostic
val missing_ledger_state_error :
  Midnight_ir.declaration ->
  Midnight_ir.diagnostic
val unexpected_ledger_state_error :
  Midnight_ir.t ->
  string -> Midnight_ir.diagnostic
val duplicate_argument_error :
  Midnight_ir.circuit ->
  Midnight_ir.declaration ->
  string list -> Midnight_ir.diagnostic
val duplicate_ledger_state_error :
  Midnight_ir.declaration ->
  string list -> Midnight_ir.diagnostic
val duplicate_supplied_for_decl :
  (string * 'a) list ->
  Midnight_ir.declaration -> string list option
val duplicate_supplied_for_decl_with_counts :
  (string, int) Hashtbl.t ->
  (string * 'a) list ->
  Midnight_ir.declaration -> string list option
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
val adapter_contract_json : ([> `Assoc of (string * 'a) list ] as 'a) -> 'a
val usage_of_abi_string : string option -> Cabol_common.Ast.usage option
val usage_of_abi_row :
  ?prefix:string ->
  [> `Assoc of (string * [> `String of string ]) list ] ->
  Cabol_common.Ast.usage option
val map_type_of_abi_string : string -> Cabol_common.Ast.map_type option
val map_decl_of_abi_row :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of string ]) list ]) list
  ] -> Cabol_common.Ast.map_decl option
val boundary_decl_of_abi_row :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `Int of Cabol_common.Ast.integer
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `String of Cabol_common.Ast.identifier ])
       list ] ->
  Midnight_ir.declaration
val boundary_decl_of_witness_return_row :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `String of Cabol_common.Ast.identifier ])
       list ] ->
  Midnight_ir.declaration
val abi_missing_boundary_error :
  string ->
  string ->
  Midnight_ir.declaration ->
  Midnight_ir.diagnostic
val abi_unexpected_boundary_error :
  string -> string -> string -> Midnight_ir.diagnostic
val abi_duplicate_boundary_error :
  string ->
  string ->
  Midnight_ir.declaration ->
  string list -> Midnight_ir.diagnostic
val validate_abi_boundary_rows_with_phase :
  phase:failure_phase ->
  role:string ->
  entry_name:string ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `Bool of bool
         | `Int of Cabol_common.Ast.integer
         | `List of [> `String of Cabol_common.Ast.identifier ] list
         | `String of Cabol_common.Ast.identifier ])
       list ]
  list -> (string * boundary_value) list -> phased_diagnostic list
val adapter_circuit_matches_name :
  string -> [> `Assoc of (string * [> `String of String.t ]) list ] -> bool
val find_adapter_circuit_row :
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * [> `String of String.t ]) list ] as 'b) list
   ] as 'a) ->
  entry_name:string -> 'b option
val find_adapter_circuit :
  ([> `Assoc of (string * 'a) list
    | `List of
        ([> `Assoc of (string * [> `String of String.t ]) list ] as 'b) list
   ] as 'a) ->
  string -> 'b option
val adapter_boundary_rows :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string * [> `List of 'b list | `String of String.t ]) list ]
        list ]
   as 'a) ->
  entry_name:string -> section:string -> 'b list
val validate_entry_arguments_from_abi_with_phase :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of
                              [> `String of Cabol_common.Ast.identifier ]
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list ]
                   list
               | `String of String.t ])
             list ]
        list ]
   as 'a) ->
  entry_name:string ->
  (string * boundary_value) list -> phased_diagnostic list
val validate_entry_arguments_from_abi :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of
                              [> `String of Cabol_common.Ast.identifier ]
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list ]
                   list
               | `String of String.t ])
             list ]
        list ]
   as 'a) ->
  entry_name:string ->
  (string * boundary_value) list ->
  Midnight_ir.diagnostic list
val validate_ledger_snapshots_from_abi_with_phase :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of
                              [> `String of Cabol_common.Ast.identifier ]
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list ]
                   list
               | `String of String.t ])
             list ]
        list ]
   as 'a) ->
  entry_name:string ->
  (string * boundary_value) list -> phased_diagnostic list
val validate_ledger_snapshots_from_abi :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `List of
                              [> `String of Cabol_common.Ast.identifier ]
                              list
                          | `String of Cabol_common.Ast.identifier ])
                        list ]
                   list
               | `String of String.t ])
             list ]
        list ]
   as 'a) ->
  entry_name:string ->
  (string * boundary_value) list ->
  Midnight_ir.diagnostic list
val unique_strings : 'a list -> 'a list
val ledger_declarations :
  Midnight_ir.t -> Midnight_ir.declaration list
val ledger_names : Midnight_ir.t -> (string, unit) Hashtbl.t
val ledger_declaration_by_compact :
  Midnight_ir.t ->
  String.t -> Midnight_ir.declaration option
val ledger_references_in_expression :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.expression -> string list
val ledger_reads_of_statement :
  (string, 'a) Hashtbl.t ->
  Midnight_ir.statement -> string list
val ledger_snapshot_declarations_for_entry :
  Midnight_ir.t ->
  Midnight_ir.circuit ->
  Midnight_ir.declaration list
val validate_entry_arguments_with_phase :
  Midnight_ir.t ->
  entry_name:string ->
  (string * boundary_value) list -> phased_diagnostic list
val validate_entry_arguments :
  Midnight_ir.t ->
  entry_name:string ->
  (string * boundary_value) list ->
  Midnight_ir.diagnostic list
val validate_ledger_declarations_with_phase :
  unexpected_error:(string -> Midnight_ir.diagnostic) ->
  Midnight_ir.declaration list ->
  (string * boundary_value) list -> phased_diagnostic list
val validate_ledger_state_with_phase :
  Midnight_ir.t ->
  (string * boundary_value) list -> phased_diagnostic list
val validate_ledger_state :
  Midnight_ir.t ->
  (string * boundary_value) list ->
  Midnight_ir.diagnostic list
val unexpected_ledger_snapshot_error :
  Midnight_ir.circuit ->
  string -> Midnight_ir.diagnostic
val validate_ledger_snapshots_with_phase :
  Midnight_ir.t ->
  entry_name:string ->
  (string * boundary_value) list -> phased_diagnostic list
val validate_ledger_snapshots :
  Midnight_ir.t ->
  entry_name:string ->
  (string * boundary_value) list ->
  Midnight_ir.diagnostic list
val find_decl_by_compact :
  Midnight_ir.declaration list ->
  String.t -> Midnight_ir.declaration option
val expression_type :
  Midnight_ir.declaration list ->
  Midnight_ir.expression -> string
val host_calls_of_statement :
  Midnight_ir.statement ->
  (string * string * Midnight_ir.expression option *
   Cabol_common.Ast.loc)
  list
val find_witness_call :
  Midnight_ir.t ->
  string ->
  (string * string * Midnight_ir.expression option *
   Cabol_common.Ast.loc)
  option
val missing_witness_error : string -> Midnight_ir.diagnostic
val witness_return_boundary_row :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   ([> `Assoc of (string * [> `String of string ]) list ]
                    as 'b)
                   list ])
             list ]
        list ]
   as 'a) ->
  callback_name:string -> 'b option
val find_witness_return_abi_row :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   ([> `Assoc of (string * [> `String of string ]) list ]
                    as 'b)
                   list ])
             list ]
        list ]
   as 'a) ->
  string -> 'b option
val witness_return_required :
  [> `Assoc of (string * [> `Bool of bool | `String of String.t ]) list ] ->
  bool
val validate_witness_return_from_abi_with_phase :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `String of string ])
                        list ]
                   list ])
             list ]
        list ]
   as 'a) ->
  callback_name:string -> boundary_value -> phased_diagnostic list
val validate_witness_return_from_abi :
  ([> `Assoc of (string * 'a) list
    | `List of
        [> `Assoc of
             (string *
              [> `List of
                   [> `Assoc of
                        (string *
                         [> `Assoc of (string * [> `String of string ]) list
                          | `Bool of bool
                          | `String of string ])
                        list ]
                   list ])
             list ]
        list ]
   as 'a) ->
  callback_name:string ->
  boundary_value -> Midnight_ir.diagnostic list
val validate_return_expression :
  ?redact_actual:bool ->
  Midnight_ir.t ->
  string ->
  Midnight_ir.expression ->
  boundary_value -> Midnight_ir.diagnostic list
val validate_witness_return_with_phase :
  Midnight_ir.t ->
  callback_name:string -> boundary_value -> phased_diagnostic list
val validate_witness_return :
  Midnight_ir.t ->
  callback_name:string ->
  boundary_value -> Midnight_ir.diagnostic list
