(** Source-only CABOL validation: static declaration/reference checks
    extracted from the legacy CPS transform. *)

(** [validate prog] raises [Transform_error.Error] on the first violated
    static rule (TYPE001-006, CBL-77, CBL-84, CBL-61, CBL-76, CBL-78,
    CBL-80, PIC/VALUE width, SUB-PARAM-1, CBL-57), preserving the legacy
    diagnostics (location, code, message) and precedence. Returns [()]
    when the program passes every check. No CPS is emitted. *)
val validate : Cabol_common.Ast.program -> unit
