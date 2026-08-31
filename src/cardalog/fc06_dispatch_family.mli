(** FC06 claim/refund Constr+datum family port — public compile route. *)

val is_dispatch_port : Checked.program -> bool
(** Does the checked program carry the FC06 dispatch marker — both a
    [selected_claim] and a [selected_refund] rule? *)

val try_compile :
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome option
(** Compile an FC06-dispatch-marked program to one residual UPLC.

    [None] when [is_dispatch_port] is false. [Some outcome] otherwise: either
    artifacts, or a located error diagnostic. *)

module For_tooling : sig
  val try_compile :
    output_file:string ->
    optimization:Cabol_common.Optimization_level.t ->
    filename:string ->
    source:string ->
    Checked.program -> Cabol_backend.Compile.compile_outcome option
end
