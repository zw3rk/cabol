(** Lower PasCard host IR to CPS via [Cabol_backend.Cps_builder].

    No [TSelect] is ever produced (safe under [Backend_input.No_fields]).
    Spans use [Cps_builder.synthetic_span] with filename
    ["pascard:<name>"]. *)

(** Convert a host [Ast.program] to a well-formed CPS program.

    - [Accept] → [THalt] unit
    - [Reject msg] → [TError msg]
    - [If (c, t, e)] → [TIf] with lowered condition and branches

    Returns [Error] only for structural problems (empty program name). *)
val to_cps : Ast.program -> (Cabol_cps.Cps_ast.program, string) result
