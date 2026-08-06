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
