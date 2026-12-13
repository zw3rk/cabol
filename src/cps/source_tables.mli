(** CBL-62: reject unsubscripted references to table fields (items
    described with OCCURS / OCCURS DYNAMIC, or subordinate to one at
    any depth, in WORKING-STORAGE or LINKAGE) at positions where the
    lowering reads or writes ONE element value. The refusal is the
    located legacy diagnostic
    ([error: [CBL-62] <field> is a table field (<occurs> OCCURS <n>); use <field>(n)],
    or the variable-length wording for OCCURS DYNAMIC), located at the
    offending reference (expression/recorded-operand span, falling
    back to the enclosing statement span for bare statement operands).

    Whole-table positions stay legal: SEARCH/SEARCH ALL table names,
    LENGTH OF, CONTAINS/IN lists, the DISPLAY trace of an OCCURS item
    itself, the INSPECT tallying target, whole-list FUNCTION/CALL
    parameters, and subscripted element reads (whose index operands
    are still checked). Only single-binding names refuse: a name
    bound more than once anywhere in the program never refuses
    (compile exactly as base). *)

(** [validate prog] raises [Transform_error.Error] (a [Located]
    diagnostic) on the first offending reference in source order.
    [prog] is the DESUGARED program, checked after
    declaration and reference validation (so CBL-77/CBL-61/CBL-57 precedence is
    already settled). Cardano target only; a no-op on any other
    target. *)
val validate : Cabol_common.Ast.program -> unit

(** A MOVE CORRESPONDING with no matching leaf paths writes nothing. *)
val corresponding_writes : Cabol_common.Ast.program -> string -> string -> bool
