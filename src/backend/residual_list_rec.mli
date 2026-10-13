(** Tier-12 X6 — recursive (Z-combinator) list sum residual under BE-009.

    Unlike the N≤8 unrolled residual walks used by FE bulk teaching paths,
    this residual walks a [List Data] of [IData] integers with a {e recursive}
    CEK loop (strict Z combinator + [nullList]/[headList]/[tailList]/[unIData]/
    [addInteger]). Length is not unrolled at compile time.

    Bound: [Eval_reference.max_steps] (step budget). Document size growth:
    UPLC size is O(1) in list length N (list is a constant arg or Data);
    CEK steps scale O(N).

    Stamped [language_id = "cabol"] for substrate; FEs may re-stamp. *)

(** Default reject when sum < threshold. *)
val default_reject : string

(** Compile recursive list-sum residual: accept iff sum(items) ≥ threshold.

    [items] may exceed the historic N≤8 unroll bound — that is the point of X6. *)
val compile_sum :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Compile.compile_outcome

(** [compile_sum] with an explicit optimization request for this call. *)
val compile_sum_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Compile.compile_outcome

(** Compile + BE-009 evaluate (Unit arg; list is closed in the program). *)
val eval_sum :
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Compile.compile_outcome * Eval_reference.t

(** Policy note for docs / status. *)
val policy_note : string

(** BE-009 CEK step budget (recursive walk bound). *)
val cek_step_bound : int

(** DEF-010 product name: generic recursive int-list fold with threshold.
    Same implementation as [compile_sum] — not N≤8 unroll. *)
val compile_recursive_fold :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Compile.compile_outcome

(** [compile_recursive_fold] with an explicit optimization request for this call. *)
val compile_recursive_fold_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Compile.compile_outcome

val eval_recursive_fold :
  ?reject_message:string ->
  threshold:int ->
  items:int list ->
  unit ->
  Compile.compile_outcome * Eval_reference.t
