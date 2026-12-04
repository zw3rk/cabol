(** Exact compatibility interface for the installed Midnight module.

    This preserves the complete former inferred surface. *)

val string_list_json : 'a list -> [> `List of [> `String of 'a ] list ]
val assoc : 'a -> [> `Assoc of ('a * 'b) list ] -> 'b option
val assoc_string :
  'a -> [> `Assoc of ('a * [> `String of 'b ]) list ] -> 'b option
val assoc_bool :
  'a -> [> `Assoc of ('a * [> `Bool of 'b ]) list ] -> 'b option
val assoc_int :
  'a ->
  [> `Assoc of ('a * [> `Int of int | `Intlit of string ]) list ] ->
  int option
val assoc_list :
  'a -> [> `Assoc of ('a * [> `List of 'b list ]) list ] -> 'b list
val assoc_string_list :
  'a ->
  [> `Assoc of ('a * [> `List of [> `String of 'b ] list ]) list ] -> 'b list
val bool_field_or_false :
  'a -> [> `Assoc of ('a * [> `Bool of bool ]) list ] -> bool
val build_value_lookup :
  ([> `Assoc of (string * [> `String of 'b ]) list ] as 'a) list ->
  ('b, 'a) Hashtbl.t
val value_ref_json :
  ('a,
   [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] as 'b)
  Hashtbl.t -> 'a -> 'b
val value_ref_list_json :
  ('a,
   [> `Assoc of (string * [> `Bool of bool | `String of 'a ]) list ] as 'b)
  Hashtbl.t -> 'a list -> [> `List of 'b list ]
val first_string : 'a list -> 'a option
val opt_string_field : 'a -> 'b option -> ('a * [> `String of 'b ]) list
val opt_int_field : 'a -> 'b option -> ('a * [> `Int of 'b ]) list
val opt_json_field : 'a -> 'b option -> ('a * 'b) list
val instruction_id : int -> string
val expression_instruction_id : int -> string
val wire_id : int -> string
val opcode_for_operation : string -> string
val operation_lookup :
  ([> `Assoc of (string * [> `String of 'b ]) list ] as 'a) list ->
  ('b, 'a) Hashtbl.t
val ordered_operations :
  [> `Assoc of
       (string *
        [> `List of
             ([> `Assoc of (string * [> `String of 'b ]) list | `String of 'b
              ] as 'a)
             list ])
       list ] ->
  'a list
val expression_lookup :
  ([> `Assoc of (string * [> `String of 'b ]) list ] as 'a) list ->
  ('b, 'a) Hashtbl.t
val ordered_expressions :
  ([> `Assoc of
        (string * [> `List of [> `String of 'b ] list | `String of 'b ]) list
   ] as 'a)
  list -> 'b list -> 'a list
type wire_lookup = {
  value_wires : (string, string) Hashtbl.t;
  expression_wires : (string, string) Hashtbl.t;
}
val emitter_kind_of_expression :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of 'a ]) list ]) list ] ->
  'a option
val node_of_expression : [> `Assoc of (string * 'a) list ] -> 'a option
val expression_kind :
  [> `Assoc of
       (string * [> `Assoc of (string * [> `String of string ]) list ]) list
  ] -> string
val opcode_for_expression_kind : string -> string
val value_wire_json :
  int ->
  [> `Assoc of
       (string *
        ([> `Int of int | `Intlit of string | `String of string ] as 'a))
       list ] ->
  string * [> `Assoc of (string * 'a) list ]
val expression_wire_json :
  int ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `String of string ])
       list ] ->
  string * [> `Assoc of (string * [> `String of string ]) list ]
val build_wire_data :
  [> `Assoc of
       (string *
        ([> `Int of int | `Intlit of string | `String of string ] as 'a))
       list ]
  list ->
  [> `Assoc of
       (string *
        [> `Assoc of (string * [> `String of string ]) list
         | `String of string ])
       list ]
  list -> wire_lookup * [> `Assoc of (string * 'a) list ] list
val wire_id_or_unknown : (string, string) Hashtbl.t -> string -> string
val wire_ids : (string, string) Hashtbl.t -> string list -> string list
val expression_instruction_json :
  (string,
   [> `Assoc of (string * 'a) list
    | `Bool of bool
    | `Int of int
    | `Intlit of string
    | `List of 'a list
    | `Null
    | `String of string ]
   as 'a)
  Hashtbl.t ->
  wire_lookup ->
  value_reads:string list ->
  int ->
  [> `Assoc of (string * 'a) list ] -> [> `Assoc of (string * 'a) list ]
val instruction_json :
  (string,
   [> `Assoc of (string * [> `Bool of bool | `String of string ]) list
    | `List of 'a list
    | `String of string ]
   as 'a)
  Hashtbl.t ->
  wire_lookup ->
  value_reads:string list ->
  value_writes:string list ->
  resolve_write:(string -> string) ->
  int ->
  [> `Assoc of (string * 'a) list ] -> [> `Assoc of (string * 'a) list ]
val expression_draft_json :
  [> `Assoc of
       (string *
        ([> `Assoc of (string * [> `String of 'b ]) list
          | `List of 'c list
          | `Null
          | `String of 'b ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val circuit_draft_json :
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Bool of bool
                | `List of
                    [> `Assoc of
                         (string * [> `Int of int | `String of string ])
                         list ]
                    list ])
              list
          | `Bool of bool
          | `List of
              ([> `Assoc of (string * 'b) list
                | `Bool of bool
                | `Int of int
                | `Intlit of string
                | `List of 'b list
                | `Null
                | `String of string ]
               as 'b)
              list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
val skipped_circuit_draft_json :
  [> `Assoc of
       (string *
        ([> `Assoc of
              (string *
               [> `Assoc of
                     (string *
                      [> `Bool of bool
                       | `List of
                           [> `Assoc of
                                (string * [> `Int of int | `String of string ])
                                list ]
                           list ])
                     list
                | `Bool of bool
                | `List of
                    ([> `Assoc of (string * 'b) list
                      | `Bool of bool
                      | `Int of int
                      | `Intlit of string
                      | `List of 'b list
                      | `Null
                      | `String of string ]
                     as 'b)
                    list
                | `Null ])
              list
          | `Bool of bool
          | `List of 'c list
          | `Null ]
         as 'a))
       list ] ->
  [> `Assoc of (string * 'a) list ]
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
                               [> `Bool of bool
                                | `List of
                                    [> `Assoc of
                                         (string *
                                          [> `Assoc of
                                               (string *
                                                [> `Int of int
                                                 | `String of string ])
                                               list
                                           | `Int of int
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
                              ([> `Assoc of (String.t * 'a) list
                                | `Bool of bool
                                | `Int of Cabol_common.Ast.integer
                                | `Intlit of string
                                | `List of 'a list
                                | `Null
                                | `String of String.t ]
                               as 'a)
                              list
                          | `Null
                          | `String of Cabol_common.Ast.identifier ])
                        list
                    | `Bool of bool
                    | `List of
                        ([> `Assoc of (String.t * 'b) list
                          | `Bool of bool
                          | `Int of Cabol_common.Ast.integer
                          | `Intlit of string
                          | `List of 'b list
                          | `Null
                          | `String of String.t ]
                         as 'b)
                        list
                    | `Null
                    | `String of Cabol_common.Ast.identifier ])
                  list
              | `String of Cabol_common.Ast.identifier ]
             list
         | `Null
         | `String of Cabol_common.Ast.identifier ])
       list ]
val render : Midnight_ir.t -> string
