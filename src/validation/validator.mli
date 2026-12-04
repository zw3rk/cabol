(** Contract validation framework for CABOL *)

open Cabol_common.Ast

(** Validation error information *)
type validation_error = {
  location : loc;
  severity : severity;
  code : string;      (** Error code like "DATA001" *)
  message : string;   (** Human-readable message *)
}

and severity = Error | Warning | Info

(** Result of validation *)
type validation_result = 
  | Valid
  | Invalid of validation_error list

(** Validate a parsed CABOL program *)
val validate_program : program -> validation_result

(** Format a validation error for display *)
val format_validation_error : validation_error -> string

(** Print validation results to stdout *)
val print_validation_result : validation_result -> unit