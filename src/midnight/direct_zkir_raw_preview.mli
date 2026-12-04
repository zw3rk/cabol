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
val join_csv : string list -> string
val raw_preview_path : string -> string
val raw_preview_map_path : string -> string
val raw_preview_program_path : string -> string
val line_count : string -> int
val byte_length : string -> int
val digest_json :
  string -> [> `Null | `String of string ] * [> `Null | `String of string ]
val wire_rows_by_ids :
  ([> `Assoc of (string * [> `String of String.t ]) list ] as 'a) list ->
  String.t list -> 'a list
val ready_for_raw_encoder :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `Bool of bool ])
       list ] ->
  bool
val wire_line : [> `Assoc of (string * Yojson.Safe.t) list ] -> string
val bracketed : string list -> string
val payload_json :
  [> `Assoc of (string * [> `Assoc of 'a ]) list ] ->
  [> `Assoc of 'a ] option
val payload_digest_json :
  [> `Assoc of (string * [> `Assoc of (string * Yojson.Safe.t) list ]) list ] ->
  [> `Null | `String of string ] * [> `Null | `String of string ]
val payload_scalar : [> `Assoc of ('a * Yojson.Safe.t) list ] -> 'a -> string
val payload_wire_list :
  [> `Assoc of ('a * [> `List of [> `String of string ] list ]) list ] ->
  'a -> string
val payload_literal : [> `Assoc of (string * Yojson.Safe.t) list ] -> string
val payload_source_value :
  [> `Assoc of (string * Yojson.Safe.t) list ] -> string
val first_output_wire :
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  string
val expression_output_wire :
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val type_args :
  [> `Assoc of (string * [> `List of [> `String of string ] list ]) list ] ->
  string
val instruction_payload_summary :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `List of [> `String of string ] list ])
       list ] ->
  string -> string option
val instruction_payload_detail :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `List of [> `String of string ] list ])
       list ] ->
  string -> string
val preview_opcode : string -> string
val instruction_line :
  [> `Assoc of
       (string *
        [> `Assoc of (string * Yojson.Safe.t) list
         | `List of [> `String of string ] list
         | `String of string ])
       list ] ->
  string
val circuit_preview_lines :
  string ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `String of string ])
       list ] ->
  string list
val circuit_preview_text :
  string ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of (string * Yojson.Safe.t) list | `String of string ]
             list
         | `String of string ])
       list ] ->
  string
val map_row :
  'a ->
  'b ->
  (string * ([> `Int of 'a | `String of 'b ] as 'c)) list ->
  [> `Assoc of (string * 'c) list ]
val opt_string_map_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val instruction_start_line : int -> int
val raw_preview_program_row :
  'a ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * Yojson.Safe.t) list
          | `Int of 'a
          | `List of [> `String of string ] list
          | `Null
          | `String of string ]
         as 'b))
       list ] ->
  [> `Assoc of (string * 'b) list ]
val raw_preview_program_rows :
  'a list ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * Yojson.Safe.t) list
          | `Int of int
          | `List of [> `String of string ] list
          | `Null
          | `String of string ]
         as 'b))
       list ]
  list -> [> `Assoc of (string * 'b) list ] list
val has_field : 'a -> [> `Assoc of ('a * 'b) list ] -> bool
val missing_program_fields : [> `Assoc of (string * 'a) list ] -> string list
val program_row_instruction_id :
  [> `Assoc of (string * [> `String of string ]) list ] -> string
val missing_program_field_rows :
  [> `Assoc of (string * [> `String of string ]) list ] list ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ] list
val program_line_numbers_aligned :
  'a list -> [> `Assoc of (string * [> `Int of int ]) list ] list -> bool
val raw_preview_program_validation_json :
  ready:bool ->
  'a list ->
  'b list ->
  [> `Assoc of (string * [> `Int of int | `String of string ]) list ] list ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of
             [> `Assoc of
                  (string * [> `Int of int | `String of string ]) list ]
             list ])
       list ]
val wire_map_row :
  'a ->
  [> `Assoc of
       (string * ([> `Int of 'a | `Null | `String of string ] as 'b)) list ] ->
  [> `Assoc of (string * 'b) list ]
val instruction_map_row :
  'a ->
  [> `Assoc of
       (string *
        ([> `Assoc of (string * Yojson.Safe.t) list
          | `Int of 'a
          | `List of [> `String of string ] list
          | `Null
          | `String of string ]
         as 'b))
       list ] ->
  [> `Assoc of (string * 'b) list ]
val circuit_preview_map_json :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] ->
  [> `Assoc of
       (string *
        [> `Bool of bool
         | `Int of int
         | `List of [> `Assoc of (string * Yojson.Safe.t) list ] list
         | `String of string ])
       list ]
val circuit_preview_program_json :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  string ->
  [> `Assoc of
       (string *
        [> `List of
             [> `Assoc of
                  (string *
                   ([> `Assoc of (string * Yojson.Safe.t) list
                     | `Int of int
                     | `List of [> `String of string ] list
                     | `Null
                     | `String of string ]
                    as 'a))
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
                        (string * [> `Int of int | `String of string ]) list
                   ] list ])
             list
         | `Bool of bool
         | `Int of int
         | `List of [> `Assoc of (string * 'a) list ] list
         | `String of string ])
       list ]
val circuit_preview_json :
  ?blocked_for_raw_preview:bool ->
  string ->
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of
                         (string * [> `Int of int | `String of String.t ])
                         list ]
                    list ])
              list
          | `Bool of bool
          | `Int of int
          | `List of
              [> `Assoc of (string * Yojson.Safe.t) list
               | `String of String.t ]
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
                                [> `Int of int | `String of String.t ])
                               list ]
                          list ])
                    list
                | `Bool of bool
                | `Int of int
                | `List of
                    [> `Assoc of (string * Yojson.Safe.t) list
                     | `String of String.t ]
                    list
                | `Null
                | `String of string ])
              list
          | `Bool of bool
          | `List of 'b list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val preview_row_ready :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val preview_row_nonempty :
  [> `Assoc of (string * [> `Bool of bool ]) list ] -> bool
val preview_row_program_complete :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `Bool of bool ]) list ]) list ] ->
  bool
val ready_circuit_names :
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  'a list
val status_of :
  [> `Assoc of (string * [> `Bool of bool ]) list ] list -> string
val validation_json :
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `Bool of bool ]) list | `Bool of bool ])
       list ]
  list ->
  [> `Assoc of
       (string * [> `Bool of bool | `Int of int | `Null | `String of string ])
       list ]
val preview_file_rows :
  [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] list ->
  ('a * 'a * 'a) list
val preview_file_json : 'a * 'b * 'c -> [> `String of 'b ]
val preview_map_file_rows :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  string ->
  [> `Assoc of (string * Yojson.Safe.t) list ] list ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] list ->
  (string * string * string) list
val preview_program_file_rows :
  source_plan:string ->
  source_draft:string ->
  source_wire_program:string ->
  source_encoder_input:string ->
  string ->
  [> `Assoc of
       (string *
        [> `List of [> `Assoc of (string * Yojson.Safe.t) list ] list
         | `String of string ])
       list ]
  list ->
  [> `Assoc of (string * [> `Bool of bool | `String of string ]) list ] list ->
  (string * string * string) list
val to_yojson :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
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
val preview_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier *
   Cabol_common.Ast.identifier)
  list
val preview_map_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier * string) list
val preview_program_files :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  Midnight_ir.t ->
  (Cabol_common.Ast.identifier * Cabol_common.Ast.identifier * string) list
val render :
  ?source_plan:Cabol_common.Ast.identifier ->
  ?source_draft:Cabol_common.Ast.identifier ->
  ?source_wire_program:Cabol_common.Ast.identifier ->
  ?source_encoder_input:Cabol_common.Ast.identifier ->
  Midnight_ir.t -> string
