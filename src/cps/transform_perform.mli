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
val cps_node_count : Cps_ast.term -> int
val marker_occurrences : Cps_ast.term -> (string, int) Hashtbl.t
val thru_range_names : string list -> string -> string -> string list
val direct_sites_in_stmts :
  string list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (string, int) Hashtbl.t
type para_stat = { sites : int; own_size : int; pasted_size : int }
val paragraph_stats :
  string list ->
  (string * Cps_ast.term) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (string * para_stat) list * bool
val maybe_report_paragraph_sizes :
  paragraph_names:string list ->
  raw_bodies:(string * Cps_ast.term) list ->
  entry_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  unit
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
