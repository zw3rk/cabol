(** LamAda S-expression reader: tokens -> [sx] forms with 0-based spans. *)
open Lamada_ast

val read_all : path:string -> string -> sx list
val hex_decode : string -> bytes
val bytes_of_hex : span -> string -> bytes
