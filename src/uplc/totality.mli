(** Shared sound-totality analysis for the UPLC optimizer. *)

open Uplc_ast

val is_total : term -> bool
(** [is_total term] holds only when evaluating [term] cannot fail.
    Used by the beta2, dead-binding, float and CSE passes to decide
    whether a term may be moved into a conditional position or
    dropped. A false [false] only declines a rewrite; a false [true]
    is a miscompile.

    Precondition: builtin arguments are well typed (the compilers emit
    well-typed UPLC). The analysis models out-of-domain failures only,
    not ill-typed ones: e.g. a 7-argument chooseData over an integer
    scrutinee with total lambda branches is classed total although it
    fails with "non-Data scrutinee" (round-3 review probe
    choose7_wrong_scrut). See DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION
    in lode/DEBT.md. *)
