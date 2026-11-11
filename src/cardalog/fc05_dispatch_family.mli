(** FC05 claim/cancel Constr+datum family port — public compile route.

    The C6b flagship route compiles the retained canonical integer-dispatch
    fixture ([Fc05_dispatch_plan]); this module compiles the FAMILY port shape:
    Constr redeemer tags ([selected_claim]/[selected_cancel] or user-named
    [selected_take]/[selected_drop] pairs), Spending Just-datum product
    binders, and take/claim vs drop/cancel legs stated by that source's own
    comparisons. Named [fc05_claim] heads remain valid; they are not
    required. *)

val is_dispatch_port : Checked.program -> bool
(** Does the checked program carry the dispatch marker — both a
    [selected_claim] and a [selected_cancel] rule, or a generic two-arm
    selection graph with source tags? *)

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
(** Compile a dispatch-marked program to one residual UPLC.
    [check_policy] defaults to all checks on; the product route passes
    the effective policy so [--unchecked] classes are honoured. The D2
    bit is ignored: dispatch gates stay D2-off, matching the checked
    baseline.

    [None] when [is_dispatch_port] is false (the recognizer falls through).
    [Some outcome] otherwise: either artifacts, or a located error diagnostic
    — the dispatch shape is recognisable, so a malformed port is refused here
    with a precise message instead of the generic typed-port boundary error. *)
