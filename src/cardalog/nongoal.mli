(** OX-H11 Prolog non-goal diagnostic codes.

    Bare [=] / cyclic-term unification is intentionally {e not} owned here;
    that residual waits on the OX-H05 equality freeze. *)

val cut : string
val dynamic_database : string
val meta_call : string
val unbounded_recursion : string

val cut_message : string
val dynamic_database_message : string -> string
val meta_call_message : string
val unbounded_recursion_message : string -> string

val is_prolog_nongoal_code : string -> bool
val is_dynamic_database_shape : string -> int -> bool
val is_meta_call_shape : string -> int -> bool
val leading_error_code : string -> string option
val parse_code_from_message : string -> string option
