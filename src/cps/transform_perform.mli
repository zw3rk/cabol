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
(* Lane 38 R6 R1: statement-list lowering. No per-statement boundary:
   lane-38 checks record during lowering and the final raise is at the
   end of [Transform.transform_program_unlocked]. *)
type transform_stmts_fn =
    Transform_context.context ->
    Cabol_common.Ast.statement Cabol_common.Ast.node list ->
    Cps_ast.term
val has_terminal_unit : Cps_ast.term -> bool
val replace_terminal_unit :
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
(* Lane 86 r26 (review r22 B4): sequence a shared-function body's
   return continuation after every loop exit in every conditional
   arm (loop-aware; [replace_terminal_unit]-identical on loop-free
   bodies). *)
val thread_shared_tail :
  site:string -> Cps_ast.term -> Cps_ast.term -> Cps_ast.term
(* Lane 86 r26 (review r22 B4): kapp-aware loop-exit threading for
   shared function bodies (rewrites exactly the unit-valued kernel
   exits; loop-free and already-returning trees unchanged). *)
val push_shared_tail :
  site:string -> Cps_ast.term -> Cps_ast.term -> Cps_ast.term
(* Lane 86 r26 (review r22 B4): kernel-aware unit-escape check (sees
   loop-kernel exits; a unit inside a sound wrap is protected). *)
val shared_body_escapes_unit : Cps_ast.var -> Cps_ast.term -> bool
(* Lane 86 r26 (review r22 B4): fail the compile with a located
   unsupported-shape error naming the paragraph when a shared
   function body can escape with unit instead of applying its return
   continuation (r28: states the unsupported shape, not "internal
   error"). *)
val assert_shared_body_returns :
  para:string ->
  khead:Cps_ast.var ->
  Cabol_common.Ast.loc option ->
  Cps_ast.term ->
  unit
(* Lane 44: [?exit_conts] lists the in-scope loop-exit join
   continuations (innermost first). An application of one of them (an
   EXIT PERFORM transfer) already runs the loop's exit code with the
   current state, so the splice absorbs it (leaves it alone) instead
   of sequencing [after] past it. Default [] preserves the
   historical shape where no transfer is in scope. *)
val append_after_loop_exits :
  ?site:string ->
  ?force_gate:bool ->
  ?exit_conts:Cps_ast.cont list ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term option

val sequence_stmt_rest :
  append_site:string ->
  exit_site:string ->
  join_site:string ->
  Cps_ast.cont list ->
  Cps_ast.term ->
  Cps_ast.term ->
  Cps_ast.term
val contains_exit_app : Cps_ast.cont list -> Cps_ast.term -> bool
val as_bare_exit_transfer : Cps_ast.cont list -> Cps_ast.term -> bool
val refuse_exit_unthreadable : ?site:string -> Cps_ast.term -> 'a
(* First source line in preorder with a real filename, or 0 for fully
   synthesized terms. Lane-42 statistics attribution. *)
val cont_stats_line : Cps_ast.term -> int
val branch_halts : Cps_ast.term -> bool
val reaches_thalt : Cps_ast.term -> bool
val may_halt : Cps_ast.term -> bool
val halt_needs_drop : Cps_ast.term -> bool
val contains_marker : Cps_ast.term -> bool
val thread_rest_join :
  ?exit_conts:Cps_ast.cont list ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term option
val refuse_halt_erase :
  ?para:string -> ?site:string -> Cabol_common.Ast.loc list -> 'a
val assert_no_halt_erase : ?para:string -> Cps_ast.term -> unit
val extend_body_with_recurse :
  ?exit_conts:Cps_ast.cont list ->
  Cps_ast.term -> Cps_ast.term -> Cps_ast.term
val perform_marker_prefix : string
val perform_marker : string -> Cps_ast.term
val perform_marker_name : string -> string option
val substitute_paragraph_markers :
  (string * Cps_ast.term) list ->
  Cps_ast.term -> Cps_ast.term * bool
val cps_node_count : Cps_ast.term -> int
val cps_max_depth : Cps_ast.term -> int
val sweep_shared_continuations :
  ?depth_cap:int option -> ?min_nodes:int option -> Cps_ast.term -> Cps_ast.term
val sweep_last_shared : int ref
val sweep_suppressed_by_flag : bool ref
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
val maybe_report_punts : (string * string) list -> unit
val body_has_exit_perform :
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
(* Lane 86 r3 (review r2 F6): arm-record sinks, per-arm rest
   selection, custom body shapes, paragraph table support. *)
val lane86_push_sink :
  Transform_context.context ->
  (string option * bool * Transform_context.lane86_arm_sink list * bool
   * string option * int * int)
  * Transform_context.lane86_arm_record list ref
val lane86_pop_sink :
  Transform_context.context ->
  (string option * bool * Transform_context.lane86_arm_sink list * bool
   * string option * int * int)
  * Transform_context.lane86_arm_record list ref ->
  Transform_context.lane86_arm_record list
val lane86_gap_up :
  Transform_context.context -> int
val lane86_top_records :
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Transform_context.lane86_arm_record list ->
  Transform_context.lane86_arm_record list
val lane86_reexport :
  Transform_context.context ->
  Transform_context.lane86_arm_record -> bool
val lane86_select_rest :
  string ->
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list ->
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list ->
  ((Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list ->
   Cps_ast.term) ->
  Cps_ast.term
val lane86_refine_ends_with_entry :
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list ->
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list ->
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list
val lane86_install_ends_aliased :
  Transform_context.context ->
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list ->
  (Transform_context.lane76_repr_key * Transform_context.lane76_value_repr) list
type lane86_custom_body =
  | CustomLoop
  | CustomPerform of string
val lane86_custom_body_shape :
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  lane86_custom_body option
val lane86_para_sink_push :
  Transform_context.context ->
  string ->
  (string option * bool * Transform_context.lane86_arm_sink list * bool
   * string option)
  * Transform_context.lane86_arm_record list ref
val lane86_para_sink_pop :
  Transform_context.context ->
  string ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (string option * bool * Transform_context.lane86_arm_sink list * bool
   * string option)
  * Transform_context.lane86_arm_record list ref ->
  unit
val collect_body_mutations :
  ?condition_values:(string * (string * string) list) list ->
  ?set_parent:(string -> string) ->
  ?ctx:Transform_context.context ->
  ?include_map_binders:bool ->
  ?include_handler_bodies:bool ->
  ?include_arm_binders:bool ->
  ?include_search_indices:bool ->
  ?include_string_aux:bool ->
  ?include_redefines_bases:bool ->
  ?include_nested_loop_bodies:bool ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> String.t list
val transform_perform_thru :
  Transform_context.context ->
  ?site:Cabol_common.Ast.loc ->
  string -> string -> Cps_ast.term
val make_accumulator_init :
  Transform_context.context ->
  Cabol_common.Ast.identifier -> Cps_ast.term
(* Lane 44: build the loop-exit join ([prepare_exit_join] in the
   implementation): when the body contains EXIT PERFORM, mint the
   exit continuation taking [exit_params] and wrap the kernel in a
   [TLetCont] running [on_exit]; EXIT PERFORM lowers to an
   application of that continuation. *)
val prepare_exit_join :
  ?cbl84_binder_seqs:(string * int) list ->
  exit_params:Cps_ast.var list ->
  on_exit:Cps_ast.term ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (Cps_ast.cont * Cps_ast.var list) option *
  (Cps_ast.term -> Cps_ast.term)
val transform_perform_varying :
  transform_stmts_fn ->
  ?tail_stmts:transform_stmts_fn ->
  ?test_after:bool ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  ?cps_rest:Cps_ast.term ->
  Cabol_common.Ast.identifier ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.operand Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.term
val transform_perform_until :
  transform_stmts_fn ->
  ?tail_stmts:transform_stmts_fn ->
  ?test_after:bool ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  ?cps_rest:Cps_ast.term ->
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.term
val transform_perform_varying_map :
  transform_stmts_fn ->
  ?tail_stmts:transform_stmts_fn ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  ?cps_rest:Cps_ast.term ->
  key_var:String.t ->
  value_var:String.t ->
  map_name:Cabol_common.Ast.identifier ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cps_ast.term
val transform_perform_stmt :
  transform_stmts_fn ->
  ?site:Cabol_common.Ast.loc ->
  Transform_context.context ->
  Cabol_common.Ast.perform_stmt -> Cps_ast.term
val transform_perform_stmt_with_rest :
  transform_stmts_fn ->
  ?tail_stmts:transform_stmts_fn ->
  ?cps_rest:Cps_ast.term ->
  ?site:Cabol_common.Ast.loc ->
  Transform_context.context ->
  rest_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  Cabol_common.Ast.perform_stmt -> Cps_ast.term

val default_call_budget : int
val function_body_chunk_nodes : int
val call_budget : unit -> int
val direct_callees :
  string list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> string list
val transitive_writes :
  string list ->
  (string * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  (string * (string * string) list) list ->
  (string, string list) Hashtbl.t
val transitive_reads :
  string list ->
  (string * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  (string * Cps_ast.term) list ->
  Transform_context.context ->
  (string, string list) Hashtbl.t
val body_free_vars_list : Cps_ast.term -> string list
val mentioned_identifiers :
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> string list
val uses_var : Cps_ast.var -> Cps_ast.term -> bool
val function_params :
  ctx:Transform_context.context ->
  trans_writes:string list ->
  trans_reads:string list ->
  body_counters:string list -> raw_body:Cps_ast.term -> string list
type func_spec = {
  pname : string;
  fname : string;
  kname : string;
  params : string list;
  overrides : string list;
  linkage_params : string list;
  linkage_unwrap : string list;
  results : string list;
  stag : int option;
}
type scc_group = {
  gmembers : string list;
  gspecs : func_spec list;
  gname : string;
  gkname : string;
  gtag : string;
  gself : string;
}
type selection = {
  funcs : func_spec list;
  punts : (string * string) list;
  groups : scc_group list;
  rec_refusals : (string * string) list;
  scc_info : (string * string list) list;
}
val scc_paragraphs :
  string list ->
  (string * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  string list list
val is_cycle_member :
  string list list -> has_self_edge:(string -> bool) -> string -> bool
val perform_site_locs :
  string list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  (string * Cabol_common.Ast.loc) list
val build_scc_dispatch :
  tagvar:Cps_ast.var ->
  (int * Cps_ast.term * Cabol_common.Ast.loc option) list -> Cps_ast.term
val select_functions :
  ctx:Transform_context.context ->
  para_stmts:(string * Cabol_common.Ast.statement Cabol_common.Ast.node list) list ->
  raw_bodies:(string * Cps_ast.term) list ->
  entry_stmts:Cabol_common.Ast.statement Cabol_common.Ast.node list ->
  selection
val nest_lambdas : Cps_ast.var list -> Cps_ast.term -> Cps_ast.term
val return_app : Cps_ast.var -> Cps_ast.var list -> Cps_ast.term
val cbl84_collect_body_occs :
  kname:Cps_ast.var ->
  results:Cps_ast.var list ->
  Cps_ast.term ->
  Transform_utils.cbl84_body_occs
val cbl84_collect_dead_binders : Cps_ast.term -> unit
val build_call :
  ctx:Transform_context.context ->
  ?site:Cabol_common.Ast.loc ->
  func_spec -> Cps_ast.term -> Cps_ast.term
val function_writes_in_body :
  Transform_context.context ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> string list
val paragraph_needs_retransform :
  paragraph_names:string list ->
  func_names:string list ->
  para_callees:(string * string list) list ->
  Cabol_common.Ast.statement Cabol_common.Ast.node list -> bool
type func_entry = {
  spec : func_spec;
  splice_body : Cps_ast.term;
}
val resolve_function_markers :
  ctx:Transform_context.context ->
  funcs:func_entry list ->
  top_hole:Cps_ast.term option ->
  ?seed:string list ->
  ?scc_info:(string * string list) list ->
  ?repair_bound:string list ->
  ?marker_reads:((string -> string list option) option) ->
  ?marker_writes:((string -> string list option) option) ->
  Cps_ast.term -> Cps_ast.term
val repair_lane86_joins :
  func_entry list ->
  ?seed:string list ->
  ?repair_bound:string list ->
  ?marker_reads:((string -> string list option) option) ->
  ?marker_writes:((string -> string list option) option) ->
  Cps_ast.term -> Cps_ast.term
val markers_in_term : string list -> Cps_ast.term -> string list
val preamble_ws_bound_names : Transform_context.context -> string list
val entry_has_loop : Cps_ast.term -> bool
