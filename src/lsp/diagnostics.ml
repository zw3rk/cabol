(* Diagnostics Module for CABOL LSP Server
   
   This module handles the creation and management of diagnostics
   (errors, warnings, hints) for CABOL source files.
*)

open Lsp.Types

type severity =
  | Error
  | Warning
  | Information
  | Hint

type diagnostic_kind =
  | SyntaxError of string
  | TypeError of string
  | UndefinedVariable of string
  | UnusedVariable of string
  | ContractValidation of string
  | UPLCCompilation of string

type t = {
  message : string;
  severity : severity;
  kind : diagnostic_kind;
  span : Cabol_uplc.Span_final_complete.t;
  related_information : (string * Cabol_uplc.Span_final_complete.t) list;
}

(* Convert internal severity to LSP diagnostic severity *)
let severity_to_lsp_severity = function
  | Error -> DiagnosticSeverity.Error
  | Warning -> DiagnosticSeverity.Warning
  | Information -> DiagnosticSeverity.Information
  | Hint -> DiagnosticSeverity.Hint

(* Get diagnostic source based on kind *)
let get_diagnostic_source = function
  | SyntaxError _ -> "cabol-parser"
  | TypeError _ -> "cabol-typechecker"
  | UndefinedVariable _ | UnusedVariable _ -> "cabol-analyzer"
  | ContractValidation _ -> "cabol-validator"
  | UPLCCompilation _ -> "cabol-uplc"

(* Create a diagnostic from a parse error *)
let from_parse_error message span =
  {
    message;
    severity = Error;
    kind = SyntaxError message;
    span;
    related_information = [];
  }

(* Create a diagnostic from a type error *)
let from_type_error message span =
  {
    message;
    severity = Error;
    kind = TypeError message;
    span;
    related_information = [];
  }

(* Create a diagnostic for undefined variable *)
let undefined_variable var_name span =
  {
    message = Printf.sprintf "Undefined variable: %s" var_name;
    severity = Error;
    kind = UndefinedVariable var_name;
    span;
    related_information = [];
  }

(* Create a diagnostic for unused variable *)
let unused_variable var_name span =
  {
    message = Printf.sprintf "Unused variable: %s" var_name;
    severity = Warning;
    kind = UnusedVariable var_name;
    span;
    related_information = [];
  }

(* Create a diagnostic for contract validation *)
let contract_validation_error message span =
  {
    message;
    severity = Error;
    kind = ContractValidation message;
    span;
    related_information = [];
  }

(* Create a diagnostic for UPLC compilation *)
let uplc_compilation_error message span =
  {
    message;
    severity = Error;
    kind = UPLCCompilation message;
    span;
    related_information = [];
  }

(* Add related information to a diagnostic *)
let add_related_info diagnostic info =
  { diagnostic with related_information = diagnostic.related_information @ [info] }

(* Convert diagnostic to LSP diagnostic *)
let to_lsp_diagnostic doc diagnostic =
  match Document_manager.span_to_range doc diagnostic.span with
  | Some range ->
      let lsp_diag = Diagnostic.create ()
        ~range
        ~severity:(severity_to_lsp_severity diagnostic.severity)
        ~source:(get_diagnostic_source diagnostic.kind)
        ~message:diagnostic.message
      in
      (* Add related information if any *)
      let lsp_diag = 
        if diagnostic.related_information <> [] then
          let related_infos = List.filter_map (fun (msg, span) ->
            match Document_manager.span_to_range doc span with
            | Some rel_range ->
                Some (DiagnosticRelatedInformation.create
                  ~location:(Location.create ~uri:doc.uri ~range:rel_range)
                  ~message:msg)
            | None -> None
          ) diagnostic.related_information in
          if related_infos <> [] then
            Diagnostic.create ()
              ~range
              ~severity:(severity_to_lsp_severity diagnostic.severity)
              ~source:(get_diagnostic_source diagnostic.kind)
              ~message:diagnostic.message
              ~relatedInformation:related_infos
          else
            lsp_diag
        else
          lsp_diag
      in
      Some lsp_diag
  | None -> None

(* Group diagnostics by severity *)
let group_by_severity diagnostics =
  List.fold_left (fun (errors, warnings, infos, hints) diag ->
    match diag.severity with
    | Error -> (diag :: errors, warnings, infos, hints)
    | Warning -> (errors, diag :: warnings, infos, hints)
    | Information -> (errors, warnings, diag :: infos, hints)
    | Hint -> (errors, warnings, infos, diag :: hints)
  ) ([], [], [], []) diagnostics

(* Filter diagnostics by severity *)
let filter_by_severity severity diagnostics =
  List.filter (fun d -> d.severity = severity) diagnostics

(* Check if there are any errors *)
let has_errors diagnostics =
  List.exists (fun d -> d.severity = Error) diagnostics