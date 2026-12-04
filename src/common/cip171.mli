(** CIP-0171 source-verification manifest construction. *)

val default_constructor_id : int
val default_compiler : string
val default_compiler_version : string

val is_hex : char -> bool
val strip_hex_prefix : string -> string
val normalize_commit_hash : string -> string
val require_non_empty : string -> string -> string

val build_manifest :
  constructor_id:int ->
  source_url:string ->
  commit_hash:string ->
  ?source_path:string ->
  compiler_version:string ->
  unit ->
  Cip57.json
