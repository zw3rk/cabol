type route = Fc01 | Fc03 | Fc05

(** Exact classifier: check under each route schema, then recognize. *)
val classify : Syntax.program -> route option

(** Coarse structural hint for the enrolled one-pass FC01/FC05 compile path.
    Does not type-check. Not a substitute for {!classify}. *)
val classify_coarse : Syntax.program -> route option

(** Normalize only a recognized checked dataflow into the existing audited
    canonical live-plan names. Expression sources and spans are retained. *)
val normalize_checked : route -> Typed.checked_program -> Typed.checked_program option
