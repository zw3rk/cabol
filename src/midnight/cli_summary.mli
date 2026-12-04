(** Machine-readable summary of a Midnight compilation result.

    The helper functions remain visible to preserve the package's previously
    inferred installed API. *)

val field : 'a -> [> `Assoc of ('a * ([> `Null ] as 'b)) list ] -> 'b

val string_field_or :
  default:'a ->
  'b ->
  [> `Assoc of ('b * [> `Null | `String of 'a ]) list ] ->
  'a

val bool_field_or :
  default:'a ->
  'b ->
  [> `Assoc of ('b * [> `Bool of 'a | `Null ]) list ] ->
  'a

val parse_manifest :
  Backend.compile_result -> (Yojson.Safe.t, string) result

val artifact_statuses :
  output_dir:string ->
  [> `Assoc of
       (string *
        [> `Assoc of
             (string *
              [> `Bool of bool | `Int of int | `Null | `String of string ])
             list ])
       list ]

val artifact_navigation :
  [> `Assoc of
       (string *
        [> `List of [> `String of string ] list | `String of string ])
       list ]

val summary_json :
  Backend.compile_result -> [> `Assoc of (string * Yojson.Safe.t) list ]

val to_string : Backend.compile_result -> string
