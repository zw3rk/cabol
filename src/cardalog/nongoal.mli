(** OX-H11 Prolog non-goal diagnostic codes. *)

val cut : string
val dynamic_database : string
val meta_call : string
val cyclic_term : string
val unbounded_recursion : string

val cut_message : string
val cyclic_term_message : string
val dynamic_database_message : string -> string
val meta_call_message : string
val unbounded_recursion_message : string -> string

val is_dynamic_database_name : string -> bool
val is_meta_call_name : string -> bool
val parse_code_from_message : string -> string option
