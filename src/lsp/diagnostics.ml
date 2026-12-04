(* Diagnostic creation and management *)

open Lsp.Types
open Cabol_common

(* Convert parser error to diagnostics *)
let diagnostics_from_parse_error (error : Cabol_parser.Parse.parse_error) : Diagnostic.t =
  let loc = {
    Ast.filename = error.filename;
    line_start = error.line;
    line_end = error.line;
    col_start = error.column;
    col_end = error.column + 1;  (* Assume single character for now *)
  } in
  let range = Lsp_protocol.ast_loc_to_range loc in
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
    | Error err -> (None, [diagnostics_from_parse_error err])
  with
  | Cabol_parser.Parse.ParseError err ->
      (None, [diagnostics_from_parse_error err])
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
        ~message:(Printexc.to_string e)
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
let validate_semantics (prog : Ast.program) : Diagnostic.t list =
  let diagnostics = ref [] in

  let add_diagnostic severity loc message =
    let range = Lsp_protocol.ast_loc_to_range loc in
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
     CPS transform treats the FIRST paragraph as the entry point
     regardless of name, and contracts in this repo use MAIN-LOGIC,
     VALIDATE-MINING, etc. The earlier "MAIN literal required"
     check produced a false-positive on every well-formed
     contract. *)
  if prog.procedure.Ast.node.paragraphs = [] then
    add_diagnostic DiagnosticSeverity.Error prog.procedure.Ast.loc
      "PROCEDURE DIVISION must contain at least one paragraph";

  List.rev !diagnostics

(* Translate Cabol_validation.Validator diagnostics into LSP. *)
let diagnostic_of_validation_error
    (err : Cabol_validation.Validator.validation_error) =
  let severity = match err.severity with
    | Cabol_validation.Validator.Error -> DiagnosticSeverity.Error
    | Cabol_validation.Validator.Warning -> DiagnosticSeverity.Warning
    | Cabol_validation.Validator.Info -> DiagnosticSeverity.Information
  in
  Diagnostic.create ()
    ~range:(Lsp_protocol.ast_loc_to_range err.location)
    ~severity
    ~source:"cabol"
    ~code:(`String err.code)
    ~message:err.message

(* Map Cabol_validation.Type_checker warnings to LSP errors
   Unsafe issues stop compilation and use Error severity in the LSP.
   Keep the legacy API. *)
let diagnostic_of_type_warning (w : Cabol_validation.Type_checker.warning) =
  Diagnostic.create ()
    ~range:(Lsp_protocol.ast_loc_to_range w.w_loc)
    ~severity:(DiagnosticSeverity.Error)
    ~source:"cabol-types"
    ~code:(`String w.w_code)
    ~message:w.w_message

(* Whole-document fallback range when a downstream stage produces an
   error without a precise loc (CPS transform exceptions, CPS
   free-variable bugs, UPLC structural issues). Lands the diagnostic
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
        document_diagnostic
          ~severity:DiagnosticSeverity.Error
          ~source:"cabol-internal"
          (Printf.sprintf "Internal %s error: %s" stage (Printexc.to_string e))
      in
      (try
          let basic = validate_semantics prog in
          diags := basic;
          (* Semantic validation (same call cabol.ml makes). *)
          (try
             match Cabol_validation.Validator.validate_program prog with
             | Cabol_validation.Validator.Valid -> ()
             | Cabol_validation.Validator.Invalid errors ->
                 diags :=
                   !diags @ List.map diagnostic_of_validation_error errors
           with e ->
             stage_failed := true;
             diags := !diags @ [ internal "validation" e ]);
          if not !stage_failed then (
            (* Unsafe type errors. *)
            (try
               diags :=
                 !diags
                 @ List.map diagnostic_of_type_warning
                     (Cabol_validation.Type_checker.check_program prog)
             with e ->
               stage_failed := true;
               diags := !diags @ [ internal "type-check" e ]);
            (* The documented fail-fast contract: the CPS stage is skipped
               whenever the type stage produced any diagnostic (restored —
               the H8 rewrite accidentally dropped it and the CPS stage
               duplicated the type stage's report). *)
            if not !stage_failed
               && not (List.exists
                         (fun (d : Lsp.Types.Diagnostic.t) ->
                           d.severity = Some DiagnosticSeverity.Error)
                         !diags)
            then
              (* CPS transform: parity for "Unsupported pattern" errors
                 we raise from transform_validate (INSPECT TALLYING
                 guard etc.). No loc available, so attach to document
                 head. *)
              try
                let cps_prog = Cabol_cps.Transform.transform_program prog in
                (* CPS well-formedness. *)
                let check = Cabol_cps.Cps_validator.validate_program cps_prog in
                diags :=
                  !diags
                  @ List.map
                      (fun err ->
                        document_diagnostic
                          ~severity:DiagnosticSeverity.Error
                          ~source:"cabol-cps"
                          (Cabol_cps.Cps_validator.string_of_issue err))
                      check.errors
              with
              (* Merged CBL-57/CBL-61/CBL-62/CBL-63/64/65: one mechanism
                 ranges every located transform error at its own
                 location (no double wrap — each constructor carries
                 exactly one span). CBL-57, CBL-61 and CBL-63/64/65
                 keep their registered code and bare message; CBL-62
                 (and any other located error) keeps the CLI text shape
                 with the operand span as its range; unlocated errors
                 keep the whole-document fallback. *)
              | Cabol_cps.Transform_error.Error err -> (
                  match err with
                  | Cabol_cps.Transform_error.LinkageWrite (loc, message) ->
                      (* CBL-57: the transform carries the written
                         operand's location — surface it as a ranged
                         diagnostic with the registered code, the same
                         shape the validator used to produce. *)
                      diags :=
                        !diags
                        @ [
                              Diagnostic.create ()
                                ~range:(Lsp_protocol.ast_loc_to_range loc)
                                ~severity:DiagnosticSeverity.Error
                                ~source:"cabol"
                                ~code:(`String "CBL-57")
                                ~message;
                            ]
                  | Cabol_cps.Transform_error.DuplicateWsLinkage pairs ->
                      (* CBL-61: the transform carries one (later
                         declaration location, message) pair per
                         clashing name — surface one ranged diagnostic
                         per name with the registered code. *)
                      diags :=
                        !diags
                        @ List.map
                              (fun (loc, message) ->
                                Diagnostic.create ()
                                  ~range:(Lsp_protocol.ast_loc_to_range loc)
                                  ~severity:DiagnosticSeverity.Error
                                  ~source:"cabol"
                                  ~code:(`String "CBL-61")
                                  ~message)
                              pairs
                  | Cabol_cps.Transform_error.AmbiguousName (loc, message) ->
                      (* CBL-77: the transform carries the ambiguous
                         reference's location and the bare diagnostic
                         body — surface it as a ranged diagnostic with
                         the registered code, like CBL-57/CBL-61. *)
                      diags :=
                        !diags
                        @ [
                              Diagnostic.create ()
                                ~range:(Lsp_protocol.ast_loc_to_range loc)
                                ~severity:DiagnosticSeverity.Error
                                ~source:"cabol"
                                ~code:(`String "CBL-77")
                                ~message;
                            ]
                  | Cabol_cps.Transform_error.Located (Some loc, _) ->
                      (* CBL-62: the unsubscripted-table-field refusal
                         carries the offending operand's span (falling
                         back to the referencing statement's span) —
                         range the diagnostic there. *)
                      diags :=
                        !diags
                        @ [ Diagnostic.create ()
                              ~range:(Lsp_protocol.ast_loc_to_range loc)
                              ~severity:DiagnosticSeverity.Error
                              ~source:"cabol-cps"
                              ~message:
                                ("CPS transformation error: "
                                ^ Cabol_cps.Transform_error.to_string err)
                          ]
                  | Cabol_cps.Transform_error.StringRule (loc, code, message) ->
                      (* Lane 31 (CBL-63/64/65): the transform carries
                         the written operand's location and the rule
                         code — surface it as a ranged diagnostic with
                         the registered code, the same shape as
                         CBL-57/CBL-61. *)
                      diags :=
                        !diags
                        @ [
                              Diagnostic.create ()
                                ~range:(Lsp_protocol.ast_loc_to_range loc)
                                ~severity:DiagnosticSeverity.Error
                                ~source:"cabol"
                                ~code:(`String code)
                                ~message;
                            ]
                  | _ ->
                      diags :=
                        !diags
                        @ [ document_diagnostic
                              ~severity:DiagnosticSeverity.Error
                              ~source:"cabol-cps"
                              ("CPS transformation error: "
                              ^ Cabol_cps.Transform_error.to_string err) ]
                  )
              | e ->
                  diags := !diags @ [ internal "CPS" e ]);
          (Some prog, !diags)
        with e ->
          (* Nothing may erase what earlier stages produced — not even a
             crash in the orchestrator itself. *)
          (None, !diags @ [ internal "analysis" e ]))
