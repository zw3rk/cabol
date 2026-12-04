(** Explicit compatibility interface for {!module:Transform_evaluate}. *)

module Utils = Transform_utils
module Error = Transform_error
val fresh_var : string -> Cps_ast.var
val fresh_cont : string -> Cps_ast.cont
val mk_var : Cps_ast.var -> Cps_ast.term
val mk_value : Cps_ast.value -> Cps_ast.term
type transform_stmts_fn =
    Transform_context.context ->
    Cabol_common.Ast.statement Cabol_common.Ast.node list ->
    Cps_ast.term
val transform_evaluate :
  transform_stmts_fn ->
  Transform_context.context ->
  Cabol_common.Ast.identifier ->
  (Cabol_common.Ast.value_or_condition Cabol_common.Ast.node *
   Cabol_common.Ast.statement Cabol_common.Ast.node list)
  list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list option ->
  Cps_ast.term
