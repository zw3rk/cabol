(** Explicit compatibility interface for {!module:Transform_perform}. *)

module Utils = Transform_utils
module Error = Transform_error
val fresh_var : string -> Cps_ast.var
val fresh_cont : string -> Cps_ast.cont
val bind_primop :
  Cps_ast.primop ->
  Cps_ast.term list ->
  Cps_ast.var -> Cps_ast.term -> Cps_ast.term
val mk_var : Cps_ast.var -> Cps_ast.term
val mk_value : Cps_ast.value -> Cps_ast.term
type transform_stmts_fn =
    Transform_context.context ->
    Cabol_common.Ast.statement Cabol_common.Ast.node list ->
    Cps_ast.term
val has_terminal_unit : Cps_ast.term -> bool
val replace_terminal_unit :
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
val extend_body_with_recurse :
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
val perform_marker_prefix : string
val perform_marker : string -> Cps_ast.term
val perform_marker_name : string -> string option
val substitute_paragraph_markers :
  (string * Cps_ast.term) list ->
  Cps_ast.term -> Cps_ast.term * bool
val parent_of_condition :
  (string * (string * string) list) list -> string -> string
(** Parent WS / LINKAGE name of an 88-level condition: [SET IS-OK TO
    TRUE] writes the parent flag, not the condition identifier. Shared
    with the TxInfo-root write scan, which must treat an 88 write as a
    write to its parent. *)

val body_has_exit_perform :
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
val collect_body_mutations :
  ?condition_values:(string * (string * string) list) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> String.t list
val transform_perform_thru :
  Transform_context.context ->
  string -> string -> Cps_ast.term
val make_accumulator_init :
  Transform_context.context ->
  Cabol_common.Ast.identifier -> Cps_ast.term
val prepare_exit_flag :
  on_exit:Cps_ast.term ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.var option *
  (Cps_ast.term -> Cps_ast.term)
val transform_perform_varying :
  transform_stmts_fn ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.term
val transform_perform_until :
  transform_stmts_fn ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.term
val transform_perform_varying_map :
  transform_stmts_fn ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  key_var:String.t ->
  value_var:String.t ->
  map_name:Cabol_common.Ast.identifier ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.term
val transform_perform_stmt :
  transform_stmts_fn ->
  Transform_context.context ->
  Cabol_common.Ast.perform_stmt -> Cps_ast.term
val transform_perform_stmt_with_rest :
  transform_stmts_fn ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.perform_stmt -> Cps_ast.term
