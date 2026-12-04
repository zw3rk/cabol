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
    choose7_wrong_scrut). The known-Bool shape of rule (a)'s
    CONDITION and rule (b')'s SCRUTINEE gives the result KIND only
    when the condition/scrutinee builtin SUCCEEDS; SUCCESS rests on
    this same precondition — exactly as base [check_arity] for any
    saturated builtin — because [is_total] does not see an
    ill-typed-argument failure (r2 probes c0-halt [IF "a" = 1] and
    c1-halt [IF WS-N = "a"]: this lane widens the assumption's
    effect to the enclosing conditional). The precondition is made
    true by the front ends: CABOL comparison and condition type
    checks (lane 36, extended lane 34 round 9: at comparison
    positions a proven Int/Bytes/Data operand refuses a mismatched
    proven kind — Data ordering included, which has no builtin —
    and the comparison lowering picks the builtin from the same
    proven kinds, so a proven kind never reaches the wrong
    builtin); PasCard scalar IF/CASE gates (PASC-P5-E012/
    E010); AdaBasic typed conditions/comparisons (ABAS-E2208/
    E2206); Karda typed guards (KRD-07, E2213, KARD-E2304);
    CardaLog has no surface conditionals; CABOL VALIDATE/EP
    conditions are compiler-generated Bools. What the front ends do
    NOT prove stays assumed well-typed ([Unknown]): a WS USAGE DATA
    item with mixed-kind or unproven writes; a LINKAGE USAGE DATA
    item (its representation is context-dependent); LINKAGE items
    without a proven PIC rule; SCRIPT-PARAMETERS reads; unproven
    FUNCTION results; binder/SELECT names written or re-bound
    anywhere in the program, spelling compared case-insensitively
    (round 11: a SEARCH VARYING index, an EVALUATE MATCHING arm
    bind, a nested PERFORM VARYING ... IN install, a PERFORM
    VARYING counter — including inside performed paragraphs, which
    the lowering pastes at the PERFORM site; the void is
    flow-insensitive); WS group items compared as a whole (round
    11: groups bind no scalar); binder names read inside a
    performed paragraph (round 11: the pasted paragraph captures
    the loop binding while the classifier sees no binder); a WS
    item used as a SEARCH VARYING index, read after END-SEARCH
    (round 12: the index bind ends the PIC fact — Unknown at every
    read — while the comparison lowering keeps the historical
    picture dispatch, so the dead read faults at O0 and is erased
    at O1/O3/default); binder/SELECT reads at
    FUNCTION-argument and arithmetic positions (proven only at
    comparison positions); REDEFINES
    aliases whose picture crosses the base's proven kind;
    undeclared names (refused at every level — no binding; unlike
    the paragraph-binder case above, which compiles); unproven
    table reads and table elements. See
    DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION and
    DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA in lode/DEBT.md. *)

val bool_returning_builtin : Uplc_ast.default_fun -> bool
(** Builtins statically known to return Bool. Single definition shared
    with the PV11b static types ([Optimize.bool_returning_builtin]
    re-exports it) and the known-Bool case rule. *)

val precision_enabled : unit -> bool
(** Lane 34 round 7 (controller decision Y1): [precision_enabled ()]
    holds unless [CABOL_DEBUG_UPLC_DISABLE] names [totprec] (same
    comma-separated parsing as [Optimize.pass_enabled], read on every
    query and never cached). When it does not hold, rules (a) and (b')
    are off and [is_total] answers as the pre-lane-34 analysis did, so
    a disabled run reproduces the pre-lane-34 optimizer bytes. *)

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
