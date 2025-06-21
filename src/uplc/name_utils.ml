(** Utilities for handling UPLC variable names *)

(** Sanitize a COBOL identifier for use in UPLC 
    COBOL allows hyphens in identifiers, but UPLC typically follows
    Haskell-like naming rules which don't allow hyphens.
    We convert hyphens to underscores to maintain readability. *)
let sanitize_name name =
  String.map (function
    | '-' -> '_'
    | c -> c
  ) name

(** Check if a name needs sanitization *)
let needs_sanitization name =
  String.contains name '-'

(** Common COBOL names that might need sanitization *)
let test_names = [
  "BENEFICIARY-PKH";
  "MY-TEMP-VAR";
  "SCRIPT-CONTEXT";
  "TX-INFO";
  "SCR-SIGNATORIES";
]

(** Example usage:
    sanitize_name "BENEFICIARY-PKH" = "BENEFICIARY_PKH"
    sanitize_name "MY-VAR" = "MY_VAR"
    sanitize_name "simple" = "simple"
*)