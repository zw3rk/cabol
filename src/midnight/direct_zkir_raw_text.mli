(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_bool :
  'a -> [> `Assoc of ('a * [> `Bool of 'b ]) list ] -> 'b option
val assoc_int : 'a -> [> `Assoc of ('a * [> `Int of 'b ]) list ] -> 'b option
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val assoc_string_list :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val opt_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val validation_bool :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val raw_text_candidate_path : string -> string
val raw_text_candidate_map_path : string -> string
val line_count : string -> int
val byte_length : string -> int
val digest_json :
  string -> [> `Null | `String of string ] * [> `Null | `String of string ]
val bracketed : string list -> string
val field_as_text : 'a -> [> `Assoc of ('a * Yojson.Safe.t) list ] -> string
val row_instruction_id :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val text_candidate_row_line :
  [> `Assoc of (string * Yojson.Safe.t) list ] -> string
val raw_text_candidate_text :
  contract:string ->
  source_raw_encoder:string ->
  compact_name:string ->
  return_type:string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] list -> string
val map_row :
  'a ->
  'b ->
  (string * ([> `Int of 'a | `String of 'b ] as 'c)) list ->
  [> `Assoc of (string * 'c) list ]
val raw_text_candidate_instruction_map_row :
  'a ->
  [> `Assoc of
       (string *
        ([> `Int of 'a | `List of 'c list | `Null | `String of string ] as 'b))
       list ] ->
  [> `Assoc of (string * 'b) list ]
val raw_text_candidate_line_mappings :
  contract:string ->
  source_raw_encoder:string ->
  compact_name:string ->
  return_type:string ->
  [> `Assoc of
       (string *
        ([> `Int of int | `List of 'b list | `Null | `String of string ]
         as 'a))
       list ]
  list -> [> `Assoc of (string * 'a) list ] list
val supported_text_opcode : string -> bool
val required_text_fields : string list
val has_field : 'a -> [> `Assoc of ('a * 'b) list ] -> bool
val missing_text_field_rows :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ] list
val unsupported_text_opcode_rows :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of (string * [> `Null | `String of string ]) list ] list
val raw_encoder_rows_complete :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val raw_encoder_payloads_complete :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val raw_encoder_missing_payload_fields :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `List of 'a list ]) list ]) list ] ->
  'a list
val raw_text_candidate_validation_json :
  raw_encoder_ready:bool ->
  raw_encoder_rows_complete:bool ->
  raw_encoder_payloads_complete:bool ->
  missing_encoder_payload_fields:([> `Assoc of
                                       (string *
                                        [> `Int of int
                                         | `Null
                                         | `String of string ])
                                       list ]
                                  as 'a)
                                 list ->
  text:string ->
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `List of 'a list ]) list ]
val raw_encoder_row_ready :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `Bool of bool ])
       list ] ->
  bool
val circuit_raw_text_candidate_json :
  ?blocked_for_raw_text_candidate:bool ->
  source_raw_encoder:string ->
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
          | `List of [> `Assoc of (string * Yojson.Safe.t) list ] list
          | `Null
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val skipped_circuit_summary :
  string ->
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
                | `List of [> `Assoc of (string * Yojson.Safe.t) list ] list
                | `Null
                | `String of string ])
              list
          | `Bool of bool
          | `List of 'b list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val raw_text_candidate_row_ready :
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
val raw_text_candidate_file_json : 'a * 'b * 'c -> [> `String of 'b ]
val circuit_raw_text_candidate_map_json :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  source_raw_encoder:string ->
  string ->
  [> `Assoc of
       (string *
        ([> `Bool of bool
          | `Int of int
          | `List of
              [> `Assoc of
                   (string *
                    [> `Int of int
                     | `List of 'b list
                     | `Null
                     | `String of string ])
                   list ]
              list
          | `String of string ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val raw_text_candidate_file_rows :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `String of 'a ])
       list ]
  list -> ('a * 'a * 'a) list
val raw_text_candidate_map_file_rows :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  source_raw_preview:string ->
  source_raw_encoder:string ->
  string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] list ->
  (string * string * string) list
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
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
val candidate_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier *
   Cabol_common.Ast.identifier)
  list
val candidate_map_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier * string) list
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  ?source_raw_preview:Cabol_common.Ast.identifier ->
  ?source_raw_encoder:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> string
