(** Lower CPS terms into the UPLC AST. *)

val uplc_reserved : string list
val sanitize_name : string -> string
val plutus_v3_uplc_version : int * int * int

val extract_field_path :
  Cabol_cps.Cps_ast.term ->
  (Cabol_cps.Cps_ast.var * string list) option

module Env : sig
  type t = {
    conts : (string * Uplc_ast.term) list;
    field_info : Cabol_cps.Field_analysis.field_info;
  }

  val empty : t
  val bind_cont : string -> Uplc_ast.term -> t -> t
  val with_field_info : Cabol_cps.Field_analysis.field_info -> t -> t
  val lookup_cont : string -> t -> Uplc_ast.term
end

val builtin_force_count : Uplc_ast.default_fun -> int
val force_builtin : Uplc_ast.default_fun -> Uplc_ast.term
val convert_primop : Cabol_cps.Cps_ast.primop -> Uplc_ast.default_fun
val generate_value : 'a -> Cabol_cps.Cps_ast.value -> Uplc_ast.term
val generate_term : Env.t -> Cabol_cps.Cps_ast.term -> Uplc_ast.term
val generate : Cabol_cps.Cps_ast.term -> Uplc_ast.term
val generate_program : Cabol_cps.Cps_ast.term -> Uplc_ast.program

val generate_program_with_field_info :
  Cabol_cps.Field_analysis.field_info ->
  Cabol_cps.Cps_ast.term ->
  Uplc_ast.program

val generate_validator_program :
  string list -> Cabol_cps.Cps_ast.term -> Uplc_ast.program

val generate_validator_program_with_field_info :
  Cabol_cps.Field_analysis.field_info ->
  string list ->
  Cabol_cps.Cps_ast.term ->
  Uplc_ast.program
