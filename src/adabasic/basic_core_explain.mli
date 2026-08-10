(** Deterministic structural explanation of an already checked AdaBasic core. *)

val render : Basic_core.contract -> string

val render_validator : Basic_core.validator -> string

val explain_source :
  filename:string -> string -> (string, Syntax.error) result
