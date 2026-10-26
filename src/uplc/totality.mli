(** Shared sound-totality analysis for the UPLC optimizer. *)

open Uplc_ast

val is_total : term -> bool
(** [is_total term] holds only when evaluating [term] cannot fail.
    Used by the beta2, dead-binding, float and CSE passes to decide
    whether a term may be moved into a conditional position or
    dropped. A false [false] only declines a rewrite; a false [true]
    is a miscompile.

    Precondition: builtin ARGUMENTS are well typed (the compilers emit
    well-typed UPLC). The analysis models out-of-domain failures only,
    not ill-typed ones: e.g. a 7-argument chooseData over an integer
    scrutinee with total lambda branches is classed total although it
    fails with "non-Data scrutinee" (round-3 review probe
    choose7_wrong_scrut). The CONDITION kind of rule (a) and the
    SCRUTINEE kind of rule (b') do NOT rest on this precondition:
    they are established by shape (a Bool constant, or a saturated
    bool-returning-builtin application), so an ill-typed condition or
    scrutinee (e.g. an integer where a Bool is expected) is never
    classed total. See DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION
    in lode/DEBT.md. *)

val bool_returning_builtin : Uplc_ast.default_fun -> bool
(** Builtins statically known to return Bool. Single definition shared
    with the PV11b static types ([Optimize.bool_returning_builtin]
    re-exports it) and the known-Bool case rule. *)

val trace_active : unit -> bool
(** [trace_active ()] holds when [CABOL_TOTALITY_TRACE] is set in the
    environment (lane-34 instrumentation switch). *)

val asked : string -> term -> bool
(** [asked asker term] is [is_total term], and — only when
    [trace_active ()] holds and the answer is [false] — records the
    query in the lane-34 trace table under ([asker], shape class)
    together with whether the pre-lane-33 analysis would still have
    called the term total. [asker] names the asking pass:
    ["beta_strict"], ["beta_profit"], ["deadbind"], ["float"],
    ["cse"], ["keeper_verdict"]. The table is dumped to stderr at
    process exit when tracing is active. *)
