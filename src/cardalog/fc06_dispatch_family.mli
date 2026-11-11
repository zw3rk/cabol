(** FC06 claim/refund Constr+datum family port — public compile route. *)

val is_dispatch_port : Checked.program -> bool
(** Does the checked program carry the FC06 dispatch marker — both a
    [selected_claim] and a [selected_refund] rule? *)

val try_compile :
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome option

(** [try_compile] with an explicit optimization request for this call. *)
val try_compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?check_policy:Cabol_common.Check_policy.t ->
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome option
(** Compile an FC06-dispatch-marked program to one residual UPLC.
    [check_policy] defaults to all checks on; the product route passes
    the effective policy so [--unchecked] classes are honoured. The D2
    bit is ignored: dispatch gates stay D2-off, matching the checked
    baseline.

    [None] when [is_dispatch_port] is false. [Some outcome] otherwise: either
    artifacts, or a located error diagnostic. *)
