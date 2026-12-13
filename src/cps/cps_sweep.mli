(** Shared pure CPS sweep machinery: CPS size/depth metrics, the
    continuation-sharing sweep, the halt-erasure guard, and the
    continuation-statistics attribution used by the optimizer,
    backend, UPLC codegen and tests. *)

(** CPS node count. [TLocated] is transparent; every other node
    counts 1 plus its children. *)
val cps_node_count : Cps_ast.term -> int

(** Maximum CPS nesting depth of a term (lane 42 W4): every
    constructor adds one level, locations are transparent. *)
val cps_max_depth : Cps_ast.term -> int

(** First source line in preorder with a real filename, or 0 for
    fully synthesized terms. Lane-42 statistics attribution. *)
val cont_stats_line : Cps_ast.term -> int

(** True iff a [THalt] can execute when [term] runs (conservative:
    an unresolved paragraph-call marker counts as halting; a
    recognized loop fix spine defers its kernel). *)
val may_halt : Cps_ast.term -> bool

(** Always-on H1 guard: no [TLet] may sequence a rest after a term
    that may halt, since codegen erases [THalt] in value position.
    Raises a located refusal naming [~para] when known. *)
val assert_no_halt_erase : ?para:string -> Cps_ast.term -> unit

(** Continuation-sharing sweep (lane 42 W4): share profitable
    repeated subterms of the final CPS tree once as a shared
    continuation. [~depth_cap] bounds the resulting CPS nesting
    depth; [~min_nodes] overrides the default minimum subtree size
    for a share candidate. Returns the input unchanged when the
    sweep is suppressed (via [sweep_suppressed_by_flag] or
    [CABOL_DEBUG_NO_SWEEP=1]). *)
val sweep_shared_continuations :
  ?depth_cap:int option -> ?min_nodes:int option -> Cps_ast.term -> Cps_ast.term

(** Shares performed by the most recent [sweep_shared_continuations]
    call. Always written, even with statistics off; reset by callers
    on entry (e.g. the optimizer). *)
val sweep_last_shared : int ref

(** When true, [sweep_shared_continuations] returns its input
    unchanged (and records 0 shares). *)
val sweep_suppressed_by_flag : bool ref
