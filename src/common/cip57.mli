(** CIP-57 Plutus blueprint and double-CBOR construction. *)

open Ast

type json =
  | J_str of string
  | J_int of int
  | J_arr of json list
  | J_obj of (string * json) list

val write : Buffer.t -> json -> unit
val write_pretty : Buffer.t -> string -> json -> unit
val to_string : json -> string

val cbor_bs_header : Buffer.t -> int -> unit
val double_cbor_wrap_hex : bytes -> string

val pic_is_digit : string -> bool
val pic_is_alpha : string -> bool
val primitive_schema : ?title:string -> string -> json
val entry_schema : data_entry node -> json
val linkage_record_schema : string * 'a * data_entry node list -> json
val purpose_string : script_purpose -> string
val needs_datum : script_purpose -> bool

val validator_entry :
  program:program ->
  compiled_code_hex:string ->
  hash_hex:string option ->
  json

val build_blueprint :
  program:program ->
  compiled_code_hex:string ->
  hash_hex:string option ->
  json
