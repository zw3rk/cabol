(** Utility functions for CPS transformation *)

open Cabol_common.Ast
open Cps_ast

(** Run an operation while holding the shared compiler-state lock. The
    source transform and backend use this lock because both reset and consume
    the same mutable fresh-name state. The callback must not acquire this lock
    recursively. *)
val with_compiler_state_lock : (unit -> 'a) -> 'a

(** Generate fresh variable names *)
val fresh_var : string -> var

(** Lane 86 r29: exact 10^n by integer arithmetic. *)
val int_pow10 : int -> int
val fresh_cont : string -> cont
val reset_var_counter : unit -> unit

(** Lane 69 r21 (review r20 B3): like [reset_var_counter] but keeps
    the CBL-84 lowering records for the backend diagnostic gate.
    The lowering entry clears them per compilation instead. *)
val reset_var_counter_preserving_cbl84 : unit -> unit

(** Lane-42 R9 G2: snapshot/restore the CPS fresh-name counter so the
    direct CLI routes can restart each gate variant from the same
    supply state (see the [.ml] comment for why the side tables are
    out of scope). *)
val var_counter_value : unit -> int

val restore_var_counter : int -> unit

(** Spelling of the fresh temporaries the TxInfo legacy decode allocates.
    While true (the default) they keep the historical ["pair" /
    "txfields"] spellings; CABOL's transform entry sets it to false for
    the compilation to mint the reserved underscore spelling instead.
    The entry restores it afterwards, so other callers (notably Karda)
    always see the historical spellings. *)
val decode_temporaries_legacy_names : bool ref

(** Source location of the CABOL statement currently being
    transformed. [fresh_var] reads this to record an entry in
    [fresh_var_locs] for every synthetic name it mints. *)
val current_stmt_loc : Cabol_common.Ast.loc option ref

(** Lane 69 r7: the lowering's own record of flow-local binder scope
    (see the [.ml] comment). Populated during lowering only; consumed
    by the post-splice scope check after paragraph splicing. *)
val cbl84_flow_installs :
  (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int) list ref

val cbl84_unbound_uses :
  (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int) list ref

val cbl84_unbound_writes :
  (string * Cabol_common.Ast.loc * Cabol_common.Ast.loc * int) list ref

(** Lane 69 r10: parser-assigned occurrence identity (see the .ml
    comment). *)
val occ_id_of :
  (string * int * Cabol_common.Ast.loc) list -> string -> int option

(** Lane 69 r10: source span of a token occurrence (see the .ml
    comment). *)
val occ_loc_of :
  (string * int * Cabol_common.Ast.loc) list ->
  string ->
  Cabol_common.Ast.loc option

val cbl84_record_install :
  ?occ:int option ->
  string ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  int

val cbl84_record_use :
  ?occ:int option ->
  string ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  int

val cbl84_record_write :
  ?occ:int option ->
  string ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  int

val cbl84_find_write_occ : int -> int option

val cbl84_find_use_exact :
  ?occ:int option -> string -> Cabol_common.Ast.loc -> int option

(** Lane 69 r9 FIX-1: a shared call-site argument copies its body
    occurrence, so the record carries that occurrence's own sequence
    ([body_seq], the body's USE/WRITE record identity) alongside its
    own fresh sequence — set where the copy is made, never looked up
    by spelling. *)
val cbl84_callarg_uses :
  (string
   * Cabol_common.Ast.loc
   * Cabol_common.Ast.loc
   * Cabol_common.Ast.loc
   * string
   * int
   * int)
    list ref

val cbl84_record_callarg :
  string ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  string ->
  int ->
  int

val cbl84_search_refs :
  (string
  * Cabol_common.Ast.loc
  * Cabol_common.Ast.loc
  * int
  * int option)
  list ref

val cbl84_record_searchref :
  ?occ:int option ->
  string ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  int

(** Lane 69 r10 (R9-B1): a call-site copy of a body SEARCH emission
    (see the .ml comment). *)
val cbl84_record_searchref_copy :
  int ->
  string ->
  Cabol_common.Ast.loc ->
  Cabol_common.Ast.loc ->
  int

(** Lane 69 r12 (review r11 B2): the original body record sequence
    behind a call-site SEARCH copy (see the .ml comment). *)
val cbl84_searchref_orig_seq : int -> int option

(** Lane 69 r9, rule 1: exact occurrence identity (see the .ml
    comment). Binder nodes carry [(name, install-sequence)] pairs;
    read/argument leaves carry [sequence] lists. Physical identity;
    rebuilt spine nodes carry their source's identity through the
    [cbl84_carry_*] functions, set where the copy is made. *)
val cbl84_tag_binder : Cps_ast.term -> (string * int) list -> unit

val cbl84_tag_occ : Cps_ast.term -> int -> unit

val cbl84_binder_tagged : Cps_ast.term -> (string * int) list

val cbl84_occ_tagged : Cps_ast.term -> int list

val cbl84_is_plumbing_seq : int -> bool

val cbl84_tag_search_anchor : Cps_ast.term -> int -> unit

val cbl84_search_anchor_tagged : Cps_ast.term -> int list

(** Lane 69 r13 (review r12 B1): post-loop reaching installations,
    keyed by loop-exit node identity and by loop variable name
    (see the .ml comment). Diagnostic-only side tables. *)
val cbl84_record_loop_exit : Cps_ast.term -> (string * int) list -> unit

val cbl84_loop_exit_of : Cps_ast.term -> (string * int) list

val cbl84_record_loop_exit_var : string -> (string * int) list -> unit

val cbl84_loop_exit_var_of : string -> (string * int) list

val cbl84_all_loop_exit_installs : unit -> int list

(** Lane 69 r15 (review r14 B1b): TIMES-loop reaching-installation
    classes and the walk-time refresh (see the .ml comments).
    Diagnostic-only. *)
type cbl84_times_class = TimesLitGe1 | TimesLitLt1 | TimesRuntime

val cbl84_record_times_loop :
  string -> string list -> cbl84_times_class -> unit

val cbl84_times_loop_of : string -> (string list * cbl84_times_class) option

(** Lane 69 r17 (review r15 B1): accumulator names per loop, for
    every loop kind (see the .ml comments). Diagnostic-only. *)
val cbl84_record_loop_accumulators : string -> string list -> unit

val cbl84_loop_accumulators_of : string -> string list option

val cbl84_refresh_loop_reach : (string -> int option) -> string -> unit

val cbl84_eager_refresh_loop :
  (string -> int option) -> Cps_ast.term -> unit

val cbl84_record_prepass_varying : string -> unit

val cbl84_prepass_varying_mem : string -> bool

val cbl84_prepass_begin : unit -> unit

val cbl84_prepass_end : unit -> unit

val cbl84_in_prepass_phase : unit -> bool

val cbl84_census_begin : unit -> unit

val cbl84_census_end : unit -> unit

val cbl84_in_census : unit -> bool

val cbl84_census_note_loop : string -> unit

val cbl84_census_note_perform : string -> unit

val cbl84_census_note_para_order : string list -> unit

val cbl84_census_para_order_of : string -> string -> string list
(** [cbl84_census_para_order_of from_para to_para] expands a PERFORM
    THRU range to the walked paragraphs between the endpoints
    (inclusive) in walk order, from the census pass's paragraph order;
    unknown endpoints expand to just the endpoints. *)

val cbl84_walk_set_para : string -> unit

val cbl84_walk_cond_enter : unit -> unit

val cbl84_walk_cond_exit : unit -> unit

val cbl84_walk_push_loop : string -> unit

val cbl84_walk_pop_loop : unit -> unit

val cbl84_walk_note_performed : string -> unit

val cbl84_census_may_carry : string -> bool

val cbl84_prepass_clear_names : unit -> unit
(** Clear only the walk-order VARYING name set between the census and
    checking passes (the census tables persist for the checking
    pass). *)

val cbl84_any_counter_intro_mem : string -> bool

(** Lane 69 r20 (controller decision, rule 1): MAP-OF key/value
    binder introductions. Records the exact binder spelling with its
    installation sequence and binder definition span; lookup is
    case-insensitive (most recent wins) and the caller fires only on
    a case difference. *)
val cbl84_record_map_binder_intro :
  string -> int -> Cabol_common.Ast.loc -> unit

val cbl84_map_binder_intro_seq :
  string -> (string * int * Cabol_common.Ast.loc) option

(** Lane 69 r21 (review r20 B3): the lowering-order-first recorded
    operand span of a source-level read of [name] (reads, then SEARCH
    VARYING references, then writes; matched exactly; plumbing
    records and empty-filename spans excluded). [None] when nothing
    was recorded — internal (compiler-generated) free variables keep
    the historical handling. *)
val cbl84_recorded_read_span : string -> Cabol_common.Ast.loc option

(** Lane 69 r21 (review r20 B3): whether [l] is a recorded operand
    span of a source-level read, SEARCH VARYING reference or write of
    [name] (same tables and exclusions as
    [cbl84_recorded_read_span]). The validator uses it to tell a
    free leaf's own span (the lowering wrapped this very read in it)
    from an ancestor's span (a statement start, a caller's PERFORM,
    a paragraph header, or a consumer the optimizer moved the leaf
    into). *)
val cbl84_has_record_span : string -> Cabol_common.Ast.loc -> bool

val cbl84_shared_call_installs : string -> (string * int) list option

val cbl84_refresh_times_loop :
  (string -> int option) -> Cps_ast.term -> string -> unit

(** Case-insensitive name equality (lane 69 exact-spelling rule). *)
val cbl84_same_ident : string -> string -> bool

(** Lane 69 r13 (review r12 B1): literal environments and loop-body
    exit scans (see the .ml comments). Diagnostic-only. *)
type cbl84_lit = LInt of int | LBool of bool

val cbl84_kill_lits : string list -> (string * cbl84_lit) list -> (string * cbl84_lit) list

val cbl84_eval_lit :
  (string * cbl84_lit) list -> Cps_ast.term -> cbl84_lit option

val cbl84_body_exit_installs :
  ?resolve_call:(string -> (string * int) list option) ->
  string list ->
  Cps_ast.term ->
  (string * int) list

(** Lane 69 r13 (review r12 B1): post-loop reaching installations
    pushed innermost past a loop (see the .ml comment).
    Diagnostic-only. *)
val cbl84_push_installs :
  ?keep:string * int option * bool ->
  (string * int option * bool) list ->
  (string * int) list ->
  (string * int option * bool) list

(** Lane 69 r13 (review r12 B1): tail-spine post-state (see the .ml
    comment). Diagnostic-only. *)
val cbl84_tail_loop_exits : Cps_ast.term -> (string * int) list

(** Lane 69 r13 (review r12 B2): VARYING counter introductions,
    keyed by (enclosing paragraph, counter spelling — both
    case-sensitive exact). The most recently recorded introduction
    wins, so sequential same-spelled counters resolve deterministically
    to the textually last one. Diagnostic-only side table. *)
val cbl84_record_loop_counter_intro : string -> string -> int -> unit

val cbl84_loop_counter_intro_of : string -> string -> int option

val cbl84_is_loop_counter_intro : int -> bool

(** Lane 69 r13 (review r12 B1): binder installations proven
    literal-dead (a literal-decidable IF's untaken arm). A use the
    dead binder dominates still evaluates — in the untaken arm's own
    scope and in continuations the arm shares — but the use binds the
    next live installation, never the dead one. Diagnostic-only. *)
val cbl84_record_dead_binder : int -> unit

val cbl84_binder_is_dead : int -> bool

(** Lane 69 r13 (review r12 B1): literal-dead IF arms, keyed by the
    (stripped) TIf node: [true] when the then-arm is untaken, [false]
    when the else-arm is. The post-splice walk skips the untaken
    arm's occurrences (they never execute); the taken arm and the
    condition always evaluate. Recorded on the final body just
    before the walk, so no rebuild carries are needed. Diagnostic-
    only. *)
val cbl84_record_dead_arm : Cps_ast.term -> bool -> unit

val cbl84_dead_arm_of : Cps_ast.term -> bool option

type cbl84_body_occs = {
  searches : (int * bool) list;
  uses : int list;
  writes : int list;
  result_installs : (string * int list) list;
  uses_self_bound : int list;
}

val cbl84_empty_body_occs : cbl84_body_occs

val cbl84_func_body_occs : (string, cbl84_body_occs) Hashtbl.t

val cbl84_mark_call_owned_search : int -> unit

val cbl84_is_call_owned_search : int -> bool

val cbl84_install_of_write_seq : int -> int option

val cbl84_carry_binder : from:Cps_ast.term -> to_:Cps_ast.term -> unit

val cbl84_carry_occ : from:Cps_ast.term -> to_:Cps_ast.term -> unit

(** Lane 69 r9, rule 2: coverage gaps (kind, occurrence span,
    detail). Missing identity never refuses; it is counted here
    for the report. *)
val cbl84_coverage_gaps :
  (string * Cabol_common.Ast.loc * string) list ref

val cbl84_record_gap : string -> Cabol_common.Ast.loc -> string -> unit

val cbl84_tables_clear : unit -> unit

(** Legacy mutable side-table retained for installed client compatibility.
    The compiler derives binding snapshots from located CPS nodes. New
    source-map callers must use {!Transform.transform_program_with_locations}
    or {!Add_locations_enhanced.cps_binding_locations}. *)
val fresh_var_locs : (string, Cabol_common.Ast.loc) Hashtbl.t

(** Names bound to raw Data values by
    CALL "data-constr-field-data" RETURNING <name>. Consulted by
    {!Transform_expr.lift_operand_to_data} to skip the PIData /
    PBData re-lift when one of these names appears as a USING
    argument to a downstream Data-consuming CALL or in a
    PEqualsData comparison. Populated via [mark_data_bound],
    queried via [is_data_bound]; cleared by [reset_var_counter]
    between compilations. *)
val data_bound_names : (string, unit) Hashtbl.t
val mark_data_bound : string -> unit
val is_data_bound : string -> bool
val unmark_data_bound : string -> unit

(** Lane 68 r2 B1: loop-machinery provenance (see the .ml comment).
    [mark_loop_machinery self vars] records the counter/step
    (variable, declared-store) pairs a loop lowering generated for
    the fix spine bound by [self]; [loop_machinery_of self] is [None]
    for spines no PERFORM lowering registered (non-PERFORM fix
    builders). Cleared by [reset_var_counter] between compilations. *)
val loop_machinery_names : (string, (string * bool) list) Hashtbl.t
val mark_loop_machinery : string -> (string * bool) list -> unit
val loop_machinery_of : string -> (string * bool) list option

(** Run [body ()] with [current_stmt_loc] temporarily set to [loc].
    Restores the previous value (even on exception) so nested
    statement transforms compose correctly. *)
val with_stmt_loc : Cabol_common.Ast.loc -> (unit -> 'a) -> 'a

(** Innermost statement node currently being transformed. The
    CBL-57/CBL-61 refusal layer reads it to key written-operand
    locations by physical identity; a miss falls back to
    [current_stmt_loc]. *)
val current_stmt_node
  : Cabol_common.Ast.statement Cabol_common.Ast.node option ref

(** Run [body ()] with [current_stmt_loc] set to the statement's
    location and [current_stmt_node] set to the statement node itself.
    Restores both (even on exception) so nested statement transforms
    compose correctly. *)
val with_stmt_node
  : Cabol_common.Ast.statement Cabol_common.Ast.node -> (unit -> 'a) -> 'a

(** Lane 38 R6 R1: recorded lane-38 refusals. See the [.ml] comment.
    Checks record during lowering; [lane38_raise_recorded] raises the
    smallest-source-order recorded refusal (no-op when empty) as the
    final phase of the lowering; [lane38_first_in_source_order]
    observes it without raising; [lane38_clear] discards it on the
    lowering error path. *)
val lane38_record : Cabol_common.Ast.loc -> string -> string -> unit
val lane38_clear : unit -> unit
val lane38_raise_recorded : unit -> unit
val lane38_first_in_source_order
  : unit -> (Cabol_common.Ast.loc * string * string) option

(** Create basic CPS terms *)
val mk_var : var -> term
val mk_value : value -> term

(** True iff [term] reaches a [TValue VUnit] leaf along some continuation
    path. Walks only continuation positions — never argument positions. *)
val has_terminal_unit : term -> bool

(** Replace every [TValue VUnit] leaf reachable along continuation paths
    with [replacement]. Mirrors {!has_terminal_unit}'s traversal so loop
    accumulator threading and the [sequence] combinator agree on the
    notion of "terminal VUnit". *)
val replace_terminal_unit : term -> term -> term

(** Field resolution utilities *)
module FieldResolver : sig
  type field_info = {
    record_name : string;
    field_name : string;
    param_name : string;
  }

  val find_field_in_linkage :
    (string * (identifier * int) list) list ->
    string list ->
    string list ->
    field_info option

  val build_field_access : string -> string list -> term
end

(** List operation utilities *)
module ListOps : sig
  val mapi : (int -> 'a -> 'b) -> 'a list -> 'b list
  
  val fold_until :
    ('acc -> 'a -> [`Continue of 'acc | `Stop of 'b]) ->
    'acc -> 'a list -> 'acc * 'b option

  val find_map : ('a -> 'b option) -> 'a list -> 'b option
end

(** Condition name utilities *)
module ConditionNames : sig
  val collect_from_entries :
    string -> (string * (string * string) list) list -> 
    data_entry node list -> (string * (string * string) list) list

  val lookup_value :
    (string * (string * string) list) list ->
    string -> string -> string option
end

(** Common CPS patterns *)
module CpsPatterns : sig
  val binary_op_assign :
    ?bind_tag:(string -> term -> unit) ->
    primop ->
    term ->
    term ->
    identifier ->
    string ->
    term
  val unary_op : primop -> term -> string -> term
  val sequence : term list -> term
  val build_if_chain :
    ('a -> term) -> ('b -> term) -> ('a * 'b) list -> term -> term
end

(** List update utilities.

    Update operations are continuation-style: each takes a [dest_name]
    to bind the rebuilt list to and a [body] term to run afterwards. *)
module ListUpdate : sig
  val update_at_index :
    ?wrap_data:primop ->
    ?bind_tag:(string -> term -> unit) ->
    ?raw:bool ->
    term -> int -> term -> identifier -> term -> term
  (** [update_at_index list_term n new_value dest body] produces a CPS
      term that constructs [list_term] with element at static index [n]
      replaced by [new_value], binds the result to [dest], and runs
      [body] in the resulting scope. [wrap_data] selects the
      [PIData]/[PBData] element constructor (G3; defaults to
      [PIData]). [~raw:true] conses [new_value] unchanged (lane 76
      ITEM B: the value is already Data). [bind_tag] stamps the
      destination binder (lane 69 r10 R9-B3). *)

  val update_at_dynamic_index :
    ?wrap_data:primop ->
    ?bind_tag:(string -> term -> unit) ->
    ?raw:bool ->
    term -> term -> term -> identifier -> term -> term
  (** Dynamic-index variant. Currently emits a [TError] at runtime — a
      proper implementation needs a recursive [fix] traversal.
      [wrap_data] selects the [PIData]/[PBData] element constructor
      (G3; defaults to [PIData]). [~raw:true] conses [new_value]
      unchanged (lane 76 ITEM B: the value is already Data). [bind_tag]
      stamps the destination binder (lane 69 r10 R9-B3). *)
end
