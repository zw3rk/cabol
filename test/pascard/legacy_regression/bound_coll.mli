(** PASC-4 host bounded integer collections (reference model).

    Static max-len via [Cabol_kernel.Bounds]; host map/filter/fold only. *)

type t

val make : name:string -> max_len:int -> int list -> (t, string) result
val length : t -> int
val items : t -> int list
val max_len : t -> int
val bound_name : t -> string

val map : (int -> int) -> t -> (t, string) result
val filter : (int -> bool) -> t -> (t, string) result
val fold : (int -> int -> int) -> int -> t -> int
val sum : t -> int

val count_geq : threshold:int -> t -> int
val threshold_met : min_weight:int -> need:int -> t -> bool

(** Host list → residual multi-sig threshold program ([n_signers] Let). *)
val to_threshold_program :
  ?name:string -> need:int -> t -> Ast.program

(** Max N for residual bulk-sum (fixed-length PAdd chain). *)
val max_sum_residual_n : int

(** Why residual [HeadList]/[NullList]/[MkCons] fold is blocked; best
    residual is [to_sum_threshold_program] (fixed-N [PAdd]). *)
val list_fold_unblock_note : string

(** W13 / PASC-4: cost-formula note for the residual list-walk fold and
    fixed-N PAdd sum (linear in N; [uncosted-ledger-era] until a real
    Cardano era cost model is wired). *)
val list_walk_cost_formula_note : string

(** W14 / PASC-4: full bar statement for dossier bounded collections.
    Fixed-N unroll is the full bar; recursive/nullList-driven unbounded fold
    is out of bar (UPLC has no recursion; FE does not lower [PERFORM
    VARYING] to a fixed-N residual loop). BE-009 reduces [PNullList]. *)
val bounded_collections_full_bar_note : string

(** Fixed-length residual sum + threshold: multi-step [PAdd] then residual
    [PLte threshold ≤ sum]. Not host-fold + inject alone.
    Accepts when [threshold ≤ sum items]. N ≤ [max_sum_residual_n].

    Uses unrolled [PAdd] (not [HeadList]/[NullList] list fold): see
    [list_fold_unblock_note]. *)
val to_sum_threshold_program :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  t ->
  Ast.program

(** Residual list walk: build [List Data] via mkNilData/iData/mkCons, fold
    with nullList/headList/tailList/unIData + PAdd, then PLte threshold.
    Compiles under [No_fields]; requires BE-009 Data+list residual. *)
val to_list_walk_sum_cps :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  t ->
  Cabol_cps.Cps_ast.program

val compile_list_walk_sum :
  ?config:Cabol_backend.Backend_config.t ->
  ?name:string ->
  threshold:int ->
  t ->
  Cabol_backend.Compile.compile_outcome

(** [compile_list_walk_sum] with an explicit optimization request for this call. *)
val compile_list_walk_sum_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?name:string ->
  threshold:int ->
  t ->
  Cabol_backend.Compile.compile_outcome

(** Tier-12 X6 / P1: recursive Z-combinator list-sum residual (NOT N≤8 unroll).

    Unlike {!to_sum_threshold_program} / {!to_list_walk_sum_cps} (fixed-N
    unrolls bounded by [max_sum_residual_n]), this residual walks the list with
    a {e recursive} Z-combinator loop: [VBuiltin "fix"] wraps a lambda whose
    body checks [PNullList]; on empty it compares the accumulator against
    [threshold] via [PLte], on cons it recurses with [PTailList] and adds
    [PUnIData (PHeadList …)]. The compiled UPLC is O(1) in list length — only
    the CEK step count scales O(N) — because the loop body is a fixed block
    and the list is closed into the program as a constant constructor chain.

    This is the pascard-stamped adaptation of the substrate X6 residual
    ([Cabol_backend.Residual_list_rec]): same recursive shape, but
    [language_id = "pascard"]. No [max_sum_residual_n] guard — the fold is
    recursive, so list length is bounded only by the BE-009 CEK step budget,
    not by a compile-time unroll.

    {b Residual, not full surface.} The FE does not lower surface
    [PERFORM VARYING] to this residual yet (see
    {!bounded_collections_full_bar_note}); this is the recursive-fold cap for
    the dossier's bounded-collection rung. Accepts iff
    [threshold ≤ sum items]. *)
val to_recursive_sum_cps :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  t ->
  Cabol_cps.Cps_ast.program

(** Compile {!to_recursive_sum_cps} stamped [language_id = "pascard"] (Tier-12
    X6 / P1 recursive Z-combinator list sum; no N≤8 guard). *)
val compile_recursive_sum :
  ?config:Cabol_backend.Backend_config.t ->
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  t ->
  Cabol_backend.Compile.compile_outcome

(** [compile_recursive_sum] with an explicit optimization request for this call. *)
val compile_recursive_sum_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  t ->
  Cabol_backend.Compile.compile_outcome
