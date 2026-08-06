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

(** Fixed-length residual sum + threshold: multi-step [PAdd] then residual
    [PLte threshold ≤ sum]. Not host-fold + inject alone.
    Accepts when [threshold ≤ sum items]. N ≤ [max_sum_residual_n].

    Uses unrolled [PAdd] (not [HeadList]/[NullList] list fold): full list
    builtins need [mkNilData]/[iData]/[unIData] beyond current BE-009. *)
val to_sum_threshold_program :
  ?name:string ->
  ?reject_message:string ->
  threshold:int ->
  t ->
  Ast.program
