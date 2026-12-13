(** Purpose and signature checks for literal and dynamic CALLs.
    Dynamic dispatch skips an inadmissible candidate. A literal call
    reports the same error at its source position. *)

exception Refusal of Cabol_common.Ast.loc * string

val raise_located :
  Cabol_common.Ast.loc -> string -> 'a
(** Raise a located transform error with exactly [msg]. *)

val check_call :
  loc:Cabol_common.Ast.loc ->
  name:string ->
  using_params:Cabol_common.Ast.operand list ->
  returning:string option ->
  unit
(** Validate arity / RETURNING shape (and the integer-literal index
    for the bounded asset censuses) for the CALL probes whose legacy
    handlers refused malformed use with a located diagnostic.
    Names not in the table are left to the lowering. *)
