(** Shared sound-totality analysis for the UPLC optimizer. *)

open Uplc_ast

val is_total : term -> bool
(** [is_total term] holds only when evaluating [term] cannot fail.
    Used by the beta2, dead-binding, float and CSE passes to decide
    whether a term may be moved into a conditional position or
    dropped. A false [false] only declines a rewrite; a false [true]
    is a miscompile. *)
