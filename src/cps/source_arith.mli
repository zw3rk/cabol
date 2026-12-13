(** Source-only CBL-74/CBL-75 checks for FUNCTION argument kinds and
    arithmetic operand kinds on the Cardano target. *)

(** [validate prog] raises [Transform_error.Error] ([StringRule]
    CBL-74/CBL-75) on the first definite kind mismatch in source
    order, with the legacy diagnostics (argument/operand span, code,
    message). [prog] is the desugared original program, after
    declaration and reference validation. Returns [()] on non-Cardano targets
    and when every checked operand is numeric/unknown-kind. *)
val validate : Cabol_common.Ast.program -> unit
