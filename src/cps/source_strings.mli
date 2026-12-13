(** STRING/UNSTRING shape rules (CBL-63/64/65) and the MOVE
    literal-width rule (CBL-68), extracted from the legacy CPS
    lowering as source-only checks. *)

(** [validate prog] raises [Transform_error.Error] ([StringRule]) on
    the first violated rule in statement order, preserving the
    legacy diagnostics (location, code, message) and precedence:
    CBL-63 (STRING target / UNSTRING receiver must be an elementary
    alphanumeric item), CBL-64 (WITH POINTER must be an integer item
    large enough for size + 1), CBL-65 (TALLYING IN must be an
    integer item), CBL-68 (a MOVE alphanumeric literal whose byte
    length differs from the destination PIC width). No-op on
    non-Cardano targets. Expects the desugared program, after
    declaration and reference validation. *)
val validate : Cabol_common.Ast.program -> unit
