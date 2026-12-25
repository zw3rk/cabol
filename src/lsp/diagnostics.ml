(* Diagnostic creation and management *)

open Lsp.Types
open Cabol_common

(* Convert parser error to diagnostics *)
let diagnostics_from_parse_error ?content (error : Cabol_parser.Parse.parse_error) : Diagnostic.t =
  (* Span the whole codepoint at the error column (UTF-16 conversion
     downstream then yields exactly that codepoint's width — 1 unit,
     or 2 for an astral character — never a mid-codepoint slice). *)
  let err_len =
    match content with
    | Some c ->
        Lsp_protocol.utf8_codepoint_len_at
          (Lsp_protocol.line_at c (max 0 (error.line - 1))) error.column
    | None -> 1
  in
  let loc = {
    Ast.filename = error.filename;
    line_start = error.line;
    line_end = error.line;
    col_start = error.column;
    col_end = error.column + err_len;
  } in
  let range =
    match content with
    | Some content -> Lsp_protocol.range_of_loc_in_content content loc
    | None -> Lsp_protocol.ast_loc_to_range loc
  in
  let severity = DiagnosticSeverity.Error in
  let code =
    Option.map (fun diagnostic_code -> `String diagnostic_code)
      error.diagnostic_code
  in
  Diagnostic.create ()
    ~range
    ~severity
    ~source:"cabol"
    ?code
    ~message:error.message

(* Parse once and return both the diagnostics (parse-error or
   generic-exception, if any) AND the parsed program (if it
   succeeded). The previous split-into-two-helpers shape parsed
   the source TWICE per keystroke. *)
let parse_with_diagnostics ~filename content
    : Ast.program option * Diagnostic.t list =
  try
    match Cabol_parser.Parse.parse_string ~filename content with
    | Ok prog -> (Some prog, [])
    | Error err -> (None, [diagnostics_from_parse_error ~content err])
  with
  | Cabol_parser.Parse.ParseError err ->
      (None, [diagnostics_from_parse_error ~content err])
  | e ->
      let loc = {
        Ast.filename = filename;
        line_start = 1;
        line_end = 1;
        col_start = 1;
        col_end = 1;
      } in
      let range = Lsp_protocol.ast_loc_to_range loc in
      let diag = Diagnostic.create ()
        ~range
        ~severity:DiagnosticSeverity.Error
        ~source:"cabol"
        ~code:(`String "LSP-E-INTERNAL")
        ~message:
          (match e with
           | Failure msg -> "internal parse error: " ^ msg
           | Invalid_argument msg -> "internal parse error: " ^ msg
           | Assert_failure _ ->
               "internal parse error: assertion failure"
           | _ -> "internal parse error")
      in
      (None, [diag])

(* Compatibility shim: some callers (and the original public
   signature) only want diagnostics. *)
let create_diagnostics ~filename content =
  let _, diags = parse_with_diagnostics ~filename content in
  diags

(* Document-level checks that AREN'T covered by Cabol_validation.Validator
   or Cabol_validation.Type_checker, plus a couple of CABOL-specific
   structural invariants. The duplicate-symbol and undefined-identifier
   checks that used to live here were stripped in 2026-05-18: they
   produced false positives on legal COBOL like multiple [FILLER]s and
   on identifiers the LSP's [extract_symbols] doesn't reach into
   (88-level condition names, sub-fields of OCCURS groups), and the
   real Validator now runs and covers the same cases more accurately. *)
let validate_semantics ?content (prog : Ast.program) : Diagnostic.t list =
  let diagnostics = ref [] in

  let add_diagnostic severity loc message =
    let range =
      match content with
      | Some content -> Lsp_protocol.range_of_loc_in_content content loc
      | None -> Lsp_protocol.ast_loc_to_range loc
    in
    let diag = Diagnostic.create ()
      ~range
      ~severity
      ~source:"cabol"
      ~message
    in
    diagnostics := diag :: !diagnostics
  in
  let _ = add_diagnostic in (* silence in case nothing fires below *)
  
  (* Add contract-specific validations *)
  
  (* Check that END CONTRACT name matches CONTRACT-ID. We don't yet
     carry a dedicated location for END CONTRACT in the AST, so
     attribute the diagnostic to the CONTRACT-ID line — that's
     where the user named the contract and is the easiest place to
     reconcile. Better than the previous [Ast.dummy_loc] which
     pointed at 0:0. *)
  if prog.end_contract_name <> prog.identification.Ast.node.contract_id then
    add_diagnostic DiagnosticSeverity.Error prog.identification.Ast.loc
      (Printf.sprintf "END CONTRACT name '%s' does not match CONTRACT-ID '%s'"
        prog.end_contract_name prog.identification.Ast.node.contract_id);
  
  (* Check that the procedure division has at least one paragraph.
     We do NOT require the entry paragraph to be named "MAIN" — the
     lowering treats the FIRST paragraph as the entry point
     regardless of name, and contracts in this repo use MAIN-LOGIC,
     VALIDATE-MINING, etc. The earlier "MAIN literal required"
     check produced a false-positive on every well-formed
     contract. *)
  if prog.procedure.Ast.node.paragraphs = [] then
    add_diagnostic DiagnosticSeverity.Error prog.procedure.Ast.loc
      "PROCEDURE DIVISION must contain at least one paragraph";

  List.rev !diagnostics

(* Translate Cabol_validation.Validator diagnostics into LSP. *)
let diagnostic_of_validation_error ?content
    (err : Cabol_validation.Validator.validation_error) =
  let severity = match err.severity with
    | Cabol_validation.Validator.Error -> DiagnosticSeverity.Error
    | Cabol_validation.Validator.Warning -> DiagnosticSeverity.Warning
    | Cabol_validation.Validator.Info -> DiagnosticSeverity.Information
  in
  Diagnostic.create ()
    ~range:
      (match content with
       | Some content ->
           Lsp_protocol.range_of_loc_in_content content err.location
       | None -> Lsp_protocol.ast_loc_to_range err.location)
    ~severity
    ~source:"cabol"
    ~code:(`String err.code)
    ~message:err.message

(* Map Cabol_validation.Type_checker warnings to LSP errors
   Unsafe issues stop compilation and use Error severity in the LSP.
   Keep the legacy API. *)
let diagnostic_of_type_warning ?content (w : Cabol_validation.Type_checker.warning) =
  Diagnostic.create ()
    ~range:
      (match content with
       | Some content -> Lsp_protocol.range_of_loc_in_content content w.w_loc
       | None -> Lsp_protocol.ast_loc_to_range w.w_loc)
    ~severity:(DiagnosticSeverity.Error)
    ~source:"cabol-types"
    ~code:(`String w.w_code)
    ~message:w.w_message

(* Whole-document fallback range when a downstream stage produces an
   error without a precise loc. Lands the diagnostic
   on line 1 col 0 — visible in the gutter without competing with
   line-precise diagnostics. *)
let document_range () =
  Range.create
    ~start:(Position.create ~line:0 ~character:0)
    ~end_:(Position.create ~line:0 ~character:0)

let document_diagnostic ~severity ~source message =
  Diagnostic.create ()
    ~range:(document_range ())
    ~severity
    ~source
    ~message

(* Translate a backend [Diagnostic.t] (Cardano-IR lowering/validation)
   into an LSP diagnostic at its primary location, keeping the code. *)
let diagnostic_of_backend_diag ?content (d : Cabol_backend.Diagnostic.t) =
  let severity =
    match d.Cabol_backend.Diagnostic.severity with
    | Cabol_backend.Diagnostic.Error -> DiagnosticSeverity.Error
    | Cabol_backend.Diagnostic.Warning -> DiagnosticSeverity.Warning
    | Cabol_backend.Diagnostic.Info -> DiagnosticSeverity.Information
    | Cabol_backend.Diagnostic.Hint -> DiagnosticSeverity.Hint
  in
  let range =
    match d.Cabol_backend.Diagnostic.primary with
    | Some (loc : Cabol_backend.Diagnostic.loc) ->
        let bloc =
          {
            Ast.filename = loc.filename;
            line_start = loc.line_start;
            line_end = loc.line_end;
            col_start = loc.col_start;
            col_end = loc.col_end;
          }
        in
        (match content with
         | Some content ->
             Lsp_protocol.range_of_loc_in_content content bloc
         | None -> Lsp_protocol.ast_loc_to_range bloc)
    | None -> document_range ()
  in
  let module BD = Cabol_backend.Diagnostic in
  let message =
    let with_notes =
      List.fold_left
        (fun acc n -> acc ^ "\nnote: " ^ n)
        d.BD.message d.BD.notes
    in
    match d.BD.help with
    | None -> with_notes
    | Some h -> with_notes ^ "\nhelp: " ^ h
  in
  let related_information =
    List.map
      (fun (r : BD.related_span) ->
        DiagnosticRelatedInformation.create
          ~location:
            (Location.create
               ~uri:(DocumentUri.of_path r.BD.loc.BD.filename)
               ~range:
                 (let rloc =
                   {
                     Ast.filename = r.BD.loc.BD.filename;
                     line_start = r.BD.loc.BD.line_start;
                     line_end = r.BD.loc.BD.line_end;
                     col_start = r.BD.loc.BD.col_start;
                     col_end = r.BD.loc.BD.col_end;
                   }
                 in
                 match content with
                 | Some content ->
                     Lsp_protocol.range_of_loc_in_content content rloc
                 | None -> Lsp_protocol.ast_loc_to_range rloc))
          ~message:r.BD.message)
      d.BD.related
  in
  Diagnostic.create () ~range ~severity
    ~source:
      (Option.value d.BD.language_id ~default:"cabol")
    ~code:(`String d.BD.code)
    ~message
    ?relatedInformation:(match related_information with [] -> None | _ -> Some related_information)

(* Run the same validator chain that cabol.ml runs at compile time.
   Single parse — the result is reused for every downstream stage.
   Stages are wrapped in [try] so a failure at stage N doesn't hide
   diagnostics from earlier stages. *)
let analyze_document ~filename content =
  match parse_with_diagnostics ~filename content with
  | None, parse_diags ->
      (* Parse failed; downstream stages need a well-formed AST. *)
      (None, parse_diags)
  | Some _, (_ :: _ as parse_diags) ->
      (* Parse surfaced diagnostics but still returned an AST.
         The current parser never does this, but be defensive — if
         it ever starts emitting warning-level parse diags, surface
         them without running downstream stages that may misbehave
         on a partial AST. *)
      (None, parse_diags)
  | Some prog, [] ->
      (* H8: per-stage catching. An unexpected exception in stage N used
         to wipe every accumulated diagnostic (outer [with _ -> (None, [])]
         and inner [type_diags ... with _ -> []]). Now each stage's
         diagnostics are accumulated as they are produced, an unexpected
         exception becomes a visible internal-error diagnostic naming the
         stage, and downstream stages are skipped instead of allowed to
         silently swallow earlier results. *)
      let diags = ref [] in
      let stage_failed = ref false in
      let internal stage e =
        let detail =
          match e with
          | Failure msg -> msg
          | Invalid_argument msg -> msg
          | Assert_failure _ -> "assertion failure"
          | _ -> "unexpected exception"
        in
        Diagnostic.create ()
          ~range:(document_range ())
          ~severity:DiagnosticSeverity.Error
          ~source:"cabol-internal"
          ~code:(`String "LSP-E-INTERNAL")
          ~message:
            (Printf.sprintf "Internal %s error: %s" stage detail)
      in
      (try
          let basic = validate_semantics ~content prog in
          diags := basic;
          (* Semantic validation (same call cabol.ml makes). *)
          (try
             match Cabol_validation.Validator.validate_program prog with
             | Cabol_validation.Validator.Valid -> ()
             | Cabol_validation.Validator.Invalid errors ->
                 diags :=
                   !diags @ List.map (diagnostic_of_validation_error ~content) errors
           with e ->
             stage_failed := true;
             diags := !diags @ [ internal "validation" e ]);
          if not !stage_failed then (
            (* Unsafe type errors. *)
            (try
               diags :=
                 !diags
                 @ List.map (diagnostic_of_type_warning ~content)
                     (Cabol_validation.Type_checker.check_program prog)
             with e ->
               stage_failed := true;
               diags := !diags @ [ internal "type-check" e ]);
            (* The documented fail-fast contract: the lowering stage is
               skipped whenever an earlier stage produced any error. *)
            if not !stage_failed
               && not (List.exists
                         (fun (d : Lsp.Types.Diagnostic.t) ->
                           d.severity = Some DiagnosticSeverity.Error)
                         !diags)
            then
              (* Cardano-IR lowering: [Cabol_cir.lower_program] validates
                 the IR internally and returns located backend
                 diagnostics (e.g. [CBL-CIR-FALLBACK] for constructs the
                 new route refuses), ranged at their primary spans. *)
              try
                (match
                   Cabol_cir.lower_program ~source_path:filename prog
                 with
                | Ok _ -> ()
                | Error diags' ->
                    diags :=
                      !diags
                      @ List.map (diagnostic_of_backend_diag ~content) diags')
              with e ->
                diags := !diags @ [ internal "CIR lowering" e ]);
          (Some prog, !diags)
        with e ->
          (* Nothing may erase what earlier stages produced — not even a
             crash in the orchestrator itself. *)
          (None, !diags @ [ internal "analysis" e ]))
