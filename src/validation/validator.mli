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

(** One static write to a LINKAGE-denoting name (CBL-57 survey/refusal).
    [lw_linkage] is [Some l] when the write reaches LINKAGE storage
    through another spelling: a REDEFINES alias of LINKAGE item [l],
    or an 88 condition name whose parent is [l]. *)
type linkage_write = {
  lw_loc : loc;
  lw_kind : string;
  lw_name : string;
  lw_linkage : string option;
}

(** Collect every static write to a LINKAGE-declared name in the
    procedure division, in source order. Pure survey: no diagnostics. *)
val collect_linkage_writes :
  data_division -> procedure_division node -> linkage_write list

(** Format a validation error for display *)
val format_validation_error : validation_error -> string

(** Print validation results to stdout *)
val print_validation_result : validation_result -> unit