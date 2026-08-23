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
val opt_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val raw_encoder_path : string -> string
val has_field : 'a -> [> `Assoc of ('a * 'b) list ] -> bool
val assoc_object :
  'a ->
  [> `Assoc of ('a * [> `Assoc of 'b ]) list ] -> [> `Assoc of 'b ] option
val payload_digest_json :
  [> `Assoc of (string * [> `Assoc of (string * Yojson.Safe.t) list ]) list ] ->
  [> `Null | `String of string ] * [> `Null | `String of string ]
val validation_bool :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val raw_preview_program_complete :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val supported_preview_opcode : string -> bool
val encoder_opcode : string -> string
val wire_opcode_of_preview_opcode : string -> string
val required_encoder_payload_fields : string -> string list
val raw_encoder_program_row :
  int ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * Yojson.Safe.t) list
          | `Int of int
          | `List of 'b list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val required_encoder_fields : string list
val row_instruction_id :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val missing_encoder_field_rows :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ] list
val unsupported_encoder_opcode_rows :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of (string * [> `Null | `String of string ]) list ] list
val missing_encoder_payload_field_rows :
  [> `Assoc of
       (string * [> `Assoc of (string * 'a) list | `String of string ]) list
  ] list ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ] list
val raw_encoder_validation_json :
  preview_ready:bool ->
  program_complete:bool ->
  'a list ->
  [> `Assoc of
       (string * [> `Assoc of (string * 'b) list | `String of string ]) list
  ] list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string * [> `Int of int | `Null | `String of string ])
                  list ]
             list ])
       list ]
val circuit_raw_encoder_json :
  ?blocked_for_raw_encoder:bool ->
  string ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          [> `Int of int | `Null | `String of string ])
                         list ]
                    list ])
              list
          | `Bool of bool
          | `Int of int
          | `List of
              [> `Assoc of
                   (string *
                    [> `Assoc of (string * Yojson.Safe.t) list
                     | `Int of int
                     | `List of 'b list
                     | `Null
                     | `String of string ])
                   list ]
              list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val skipped_circuit_summary :
  string ->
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
                               (string *
                                [> `Int of int | `Null | `String of string ])
                               list ]
                          list ])
                    list
                | `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string *
                          [> `Assoc of (string * Yojson.Safe.t) list
                           | `Int of int
                           | `List of 'b list
                           | `Null
                           | `String of string ])
                         list ]
                    list
                | `Null
                | `String of string ])
              list
          | `Bool of bool
          | `List of 'c list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val raw_encoder_row_ready :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val ready_circuit_names :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `String of 'a ])
       list ]
  list -> 'a list
val status_of :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ]
  list -> string
val validation_json :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ]
  list -> [> `Assoc of (string * [> `Bool of bool | `Int of int ]) list ]
val raw_encoder_file_json : 'a * 'b * 'c -> [> `String of 'b ]
val circuit_raw_encoder_program_json :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  string ->
  [> `Assoc of
       (string *
        ([> `Bool of bool
          | `Int of int
          | `List of 'b list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val raw_encoder_file_rows :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] list ->
  (string * string * string) list
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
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
val encoder_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier * string) list
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> string
