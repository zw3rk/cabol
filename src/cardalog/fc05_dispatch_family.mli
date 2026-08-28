(** FC05 claim/cancel action-dispatch family port — public compile route.

    The C6b flagship route compiles the retained canonical dispatch fixture
    ([Fc05_dispatch_plan]); this module compiles the FAMILY port shape: the
    same frozen dispatch skeleton (redeemer integer action, [selected_claim] /
    [selected_cancel] tag rules) written in a shipped [.clog] source, with the
    claim/cancel legs stated by that source's own facts and comparisons. *)

val is_dispatch_port : Checked.program -> bool
(** Does the checked program carry the dispatch marker — both a
    [selected_claim] and a [selected_cancel] rule? *)

val try_compile :
  filename:string ->
  source:string ->
  Checked.program ->
  Cabol_backend.Compile.compile_outcome option
(** Compile a dispatch-marked program to one residual UPLC.

    [None] when [is_dispatch_port] is false (the recognizer falls through).
    [Some outcome] otherwise: either artifacts, or a located error diagnostic
    — the dispatch shape is recognisable, so a malformed port is refused here
    with a precise message instead of the generic typed-port boundary error. *)
