type route = Fc01 | Fc03 | Fc05

val classify : Syntax.program -> route option

(** Normalize only a recognized checked dataflow into the existing audited
    canonical live-plan names. Expression sources and spans are retained. *)
val normalize_checked : route -> Typed.checked_program -> Typed.checked_program option
