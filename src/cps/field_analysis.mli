(** Field position analysis for CABOL programs *)

type field_info = {
  datum_fields : (string * int) list;
  redeemer_fields : (string * int) list;
  context_fields : (string * int) list;
  (* Store the actual parameter names from LINKAGE SECTION *)
  datum_param_name : string option;
  redeemer_param_name : string option;
  context_param_name : string option;
}
(** Field information for code generation *)

val empty_field_info : field_info
(** Empty field information *)

val collect_field_info : Cabol_common.Ast.program -> field_info
(** Collect field information from a CABOL AST program *)

val analyze_field_access : Cps_ast.term -> (string * string) list
(** Analyze a CPS program to determine which fields are accessed Returns a list
    of (record_name, field_name) pairs *)

val analyze_program : Cabol_common.Ast.program -> Cps_ast.program -> field_info
(** Analyze a CABOL program and CPS term to get field information This combines
    field collection from the AST with usage analysis from CPS *)
