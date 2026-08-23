(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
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
val opt_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val opt_int_field : 'a -> 'b option -> ('a * [> `Int of 'b ]) list
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val source_instruction :
  [> `Assoc of (string * [> `Assoc of 'a ]) list ] ->
  [> `Assoc of 'a ] option
val unique_strings : 'a list -> 'a list
val required_payload_fields : string -> string list
val payload_field_names : string -> string list
val payload_json :
  [> `Assoc of
       (string * [> `Assoc of (string * 'a) list | `String of string ]) list
  ] -> [> `Assoc of (string * 'a) list ] option
val source_instruction_ref :
  source_wire_program:string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val missing_payload_rows :
  [> `Assoc of
       (string * [> `Assoc of (string * 'a) list | `String of string ]) list
  ] list -> [> `Assoc of (string * [> `String of string ]) list ] list
val wire_ids :
  [> `Assoc of (string * [> `String of 'a ]) list ] list -> 'a list
val supported_wire_opcode : string -> bool
val known_wire_table :
  [> `Assoc of (string * [> `String of 'a ]) list ] list ->
  ('a, unit) Hashtbl.t
val unknown_wire_rows :
  (string, 'a) Hashtbl.t ->
  [> `Assoc of
       (string *
        [> `List of [> `String of string ] list | `String of string ])
       list ]
  list -> [> `Assoc of (string * [> `String of string ]) list ] list
val unsupported_opcode_rows :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of (string * [> `Null | `String of string ]) list ] list
val encoder_input_validation_json :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * 'a) list
         | `List of [> `String of string ] list
         | `String of string ])
       list ]
  list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of (string * [> `Null | `String of string ]) list ]
             list ])
       list ]
val normalized_wire_json :
  [> `Assoc of
       (string * ([> `Int of 'b | `Null | `String of 'c ] as 'a)) list ] ->
  [> `Assoc of (string * 'a) list ]
val wire_rows_by_ids :
  [> `Assoc of
       (string * ([> `Int of 'b | `Null | `String of String.t ] as 'a)) list
  ] list -> String.t list -> [> `Assoc of (string * 'a) list ] list
val normalized_instruction_json :
  source_wire_program:string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of (string * Yojson.Safe.t) list ]
val instruction_id :
  [> `Assoc of (string * [> `String of 'a ]) list ] -> 'a option
val encoder_ready : [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val encoder_circuit_json :
  ?blocked_for_raw_encoder:bool ->
  source_wire_program:string ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string * [> `Null | `String of String.t ]) list ]
                    list ])
              list
          | `Bool of bool
          | `List of
              [> `Assoc of (string * Yojson.Safe.t) list
               | `String of String.t ]
              list
          | `Null ]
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
                          [> `Assoc of
                               (string * [> `Null | `String of String.t ])
                               list ]
                          list ])
                    list
                | `Bool of bool
                | `List of
                    [> `Assoc of (string * Yojson.Safe.t) list
                     | `String of String.t ]
                    list
                | `Null ])
              list
          | `Bool of bool
          | `List of 'b list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val encoder_input_validation_ready :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val top_level_status :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `Bool of bool ])
       list ]
  list -> string
val top_level_validation :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `Bool of bool ])
       list ]
  list -> [> `Assoc of (string * [> `Bool of bool | `Int of int ]) list ]
val ready_circuit_names :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list
         | `Bool of bool
         | `String of 'a ])
       list ]
  list -> 'a list
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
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
  ?source_wire_program:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> string
