(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_bool :
  'a -> [> `Assoc of ('a * [> `Bool of 'b ]) list ] -> 'b option
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val assoc_string_list :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val bool_field_or_false :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val opt_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val starts_with : prefix:string -> string -> bool
val unique_rows : ('a -> 'b) -> 'a list -> 'a list
val unique_strings : 'a list -> 'a list
val wire_opcode_of_draft_opcode : string -> string
val wire_table_refs_by_role :
  String.t ->
  ([> `Assoc of (string * [> `String of String.t ]) list ] as 'a) list ->
  'a list
val wire_table_refs_by_ids :
  'a list ->
  ([> `Assoc of (string * [> `String of 'a ]) list ] as 'b) list -> 'b list
val value_names_from_ref_field :
  'a ->
  [> `Assoc of
       ('a *
        [> `List of [> `Assoc of (string * [> `String of 'b ]) list ] list ])
       list ]
  list -> 'b list
val wire_table_refs_by_value_names :
  string list ->
  ([> `Assoc of (string * [> `String of string ]) list ] as 'a) list ->
  'a list
val ledger_wire_refs_for_field :
  'a ->
  [> `Assoc of
       ('a *
        [> `List of
             [> `Assoc of (string * [> `String of string ]) list ] list ])
       list ]
  list ->
  ([> `Assoc of (string * [> `String of string ]) list ] as 'b) list ->
  'b list
val return_wire_ids :
  [> `Assoc of
       (string * [> `List of [> `String of 'a ] list | `String of string ])
       list ]
  list -> 'a list
val assignment_output_wire_ids :
  [> `Assoc of
       (string * [> `List of [> `String of 'a ] list | `String of string ])
       list ]
  list -> 'a list
val host_call_argument_wire_ids :
  [> `Assoc of
       (string *
        [> `List of [> `String of String.t ] list | `String of string ])
       list ]
  list -> String.t list
val host_call_return_wire_ids :
  [> `Assoc of
       (string *
        [> `List of [> `String of String.t ] list | `String of string ])
       list ]
  list -> String.t list
val source_instruction_ref :
  source_wire_program:string ->
  draft_opcode:string ->
  Yojson.Safe.t -> [> `Assoc of (string * Yojson.Safe.t) list ]
val wire_instruction_json :
  source_wire_program:string ->
  string -> Yojson.Safe.t -> [> `Assoc of (string * Yojson.Safe.t) list ]
val unsupported_opcode_rows :
  [> `Assoc of (string * ([> `Null | `String of string ] as 'a)) list ] list ->
  [> `Assoc of (string * 'a) list ] list
val unknown_wire_rows :
  [> `Assoc of
       (string *
        [> `List of [> `String of string ] list | `String of string ])
       list ]
  list -> [> `Assoc of (string * [> `String of string ]) list ] list
val wire_validation_failure_status :
  unsupported_opcodes:'a list ->
  unknown_wires:'b list -> ready_for_encoder:bool -> string
val wire_validation_failure_codes :
  unsupported_opcodes:'a list -> unknown_wires:'b list -> string list
val wire_validation_json :
  ([> `Assoc of
        (string *
         ([> `List of [> `String of string ] list | `Null | `String of string
          ] as 'b))
        list ]
   as 'a)
  list ->
  'a list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * 'b) list | `String of string ] list
         | `String of string ])
       list ]
val circuit_wire_program_json :
  source_wire_program:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of (string * Yojson.Safe.t) list
                     | `String of string ]
                    list
                | `String of string ])
              list
          | `Bool of bool
          | `List of Yojson.Safe.t list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val skipped_ready_summary :
  source_wire_program:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * 'a) list
          | `Bool of bool
          | `Int of int
          | `List of Yojson.Safe.t list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val skipped_circuit_summary :
  source_wire_program:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Assoc of
                    (string *
                     [> `Bool of bool
                      | `Int of int
                      | `List of
                          [> `Assoc of (string * Yojson.Safe.t) list
                           | `String of string ]
                          list
                      | `String of string ])
                    list
                | `Bool of bool
                | `List of Yojson.Safe.t list
                | `Null ])
              list
          | `Bool of bool
          | `List of 'b list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val circuit_ready_for_encoder :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val circuit_validation_list :
  'a ->
  [> `Assoc of
       (string * [> `Assoc of ('a * [> `List of 'b list ]) list ]) list ] ->
  'b list
val top_level_validation :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `List of 'a list ]) list | `Bool of bool ])
       list ]
  list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `String of string ] list
         | `String of string ])
       list ]
val wire_program_status :
  emitted_names:'a list ->
  ready_for_encoder:bool ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:string ->
  Midnight_ir.t ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool
               | `Int of int
               | `List of [> `String of string ] list
               | `String of string ])
             list
         | `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string *
                   ([> `Assoc of (string * 'a) list
                     | `Bool of bool
                     | `Int of int
                     | `List of Yojson.Safe.t list
                     | `Null
                     | `String of Cabol_common.Ast.identifier ]
                    as 'a))
                  list
              | `String of Cabol_common.Ast.identifier ]
             list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:string -> Midnight_ir.t -> string
