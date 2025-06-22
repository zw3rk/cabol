(** CPS transformation with source location tracking *)

open Cabol_common

(** Transform CABOL AST to CPS with location annotations *)
val transform_program : Ast.program -> Cps_ast.program