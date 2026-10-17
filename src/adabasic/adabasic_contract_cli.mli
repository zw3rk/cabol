(** Public FC05 CONTRACT command implementation used by [adabasic_main]. *)

type operation = Compile | Check | Eval | Cost | Format | Explain

val run : ?operation:operation -> string list -> int

(** [run] with an explicit optimization request for this call. *)
val run_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?check_policy:Cabol_common.Check_policy.t ->
  ?operation:operation -> string list -> int
