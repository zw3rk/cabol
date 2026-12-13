(** Flow-sensitive CBL-84/BE-CPS-WF validation over a desugared
    program: case-sensitive resolution of binder names (PERFORM
    VARYING counters, PERFORM VARYING ... IN map binders, EVALUATE
    MATCHING arm binds, SEARCH VARYING), implicit writes (writes to
    names with no DATA DIVISION declaration, which introduce the
    name), and undeclared reads no declaration or binder reaches.

    Complements {!Source_refs.check_program}, which owns the normal
    WORKING-STORAGE/LINKAGE declaration case; names declared in the
    DATA DIVISION (case-insensitively) are left to that pass here.
    [validate] raises [Transform_error.Error] ([CBL-84] via
    [StringRule], or [BE-CPS-WF] via [StringRule]) at the first
    offending reference, in flow order from the entry paragraph
    through PERFORM/THRU calls, and finally over paragraphs no flow
    reaches (CBL-84 only). *)

val validate : Cabol_common.Ast.program -> unit
