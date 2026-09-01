(** Test-only residual Parse + v1 compile. Not installed. *)

module Parse = Parse
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference

let language_id = Cabol_pascard.Pascard.language_id

let nongoal_outcome (hit : Nongoal.hit) : Compile.compile_outcome =
  let span = hit.Nongoal.span in
  {
    artifacts = None;
    diagnostics =
      [
        Diagnostic.error ~code:hit.Nongoal.code ~message:hit.Nongoal.message
          ~primary:
            {
              Diagnostic.filename = span.Surface_ast.filename;
              line_start = span.Surface_ast.start_pos.line;
              line_end = span.Surface_ast.end_pos.line;
              col_start = span.Surface_ast.start_pos.column;
              col_end = span.Surface_ast.end_pos.column;
            }
          ~language_id ~origin:Diagnostic.Parser ();
      ];
  }

let compile_source_grammar_miss_fallback ?purpose
    (grammar_err : Parse_checked.parse_error) src =
  let grammar_diag =
    let d = Parse_checked.diagnostic_of_parse_error grammar_err in
    if String.equal d.Diagnostic.code "PASC-E2001" then
      {
        d with
        Diagnostic.code = "PC-PARSE";
        message =
          Printf.sprintf "line %d: %s" grammar_err.Parse_diag.line_start
            d.message;
      }
    else d
  in
  let grammar_line = grammar_err.Parse_diag.line_start in
  match Residual_sc_surface.try_compile ?purpose src with
  | Some ({ artifacts = Some _; _ } as out) -> out
  | Some ({ artifacts = None; diagnostics } as out) -> (
      let scanner_line =
        List.find_map
          (fun (d : Diagnostic.t) ->
            Option.map (fun loc -> loc.Diagnostic.line_start) d.primary)
          diagnostics
      in
      match (Some grammar_line, scanner_line) with
      | Some gl, Some sl when sl < gl ->
          let grammar : Compile.compile_outcome =
            {
              artifacts = None;
              diagnostics =
                [
                  {
                    grammar_diag with
                    Diagnostic.notes =
                      grammar_diag.Diagnostic.notes
                      @ [
                          Printf.sprintf
                            "the residual line-scanner (line %d) also rejects \
                             this source: %s"
                            sl
                            (String.concat "; "
                               (List.map Diagnostic.to_string diagnostics));
                        ];
                  };
                ];
            }
          in
          { grammar with diagnostics = grammar.diagnostics @ diagnostics }
      | Some gl, Some sl when sl = gl ->
          { out with diagnostics = out.diagnostics @ [ grammar_diag ] }
      | _ -> out)
  | None -> { artifacts = None; diagnostics = [ grammar_diag ] }

let compile_source_v1 ?config ?purpose ?(filename = "<input>") (src : string) :
    Compile.compile_outcome =
  match Nongoal.detect ~filename src with
  | Some hit -> nongoal_outcome hit
  | None -> (
      match Legacy_parse_checked.of_string_detailed ~filename src with
      | Error err -> compile_source_grammar_miss_fallback ?purpose err src
      | Ok detailed ->
          let typing = Parse_checked.validate_detailed ~filename detailed in
          if Diagnostic.has_error typing then
            { artifacts = None; diagnostics = typing }
          else
            let prog = Parse_checked.program_of_detailed detailed in
            match
              Cabol_pascard.Pascard.compile_program_with_source_located ?config
                ?purpose ~filename ~source:src
                ~plutus_primary:
                  (Parse_checked.plutus_primary_of_detailed ~filename detailed)
                prog
            with
            | { artifacts = Some _; _ } as out -> out
            | { artifacts = None; _ } as general_out -> (
                match Recovery_vault.compile_checked_source src with
                | Ok compiled ->
                    {
                      artifacts = Some compiled.artifact.backend;
                      diagnostics = [];
                    }
                | Error _ -> (
                    match
                      Canonical_v2.compile_source ?config ?purpose ~filename src
                    with
                    | { artifacts = Some _; _ } as vault_out -> vault_out
                    | _ -> (
                        match Residual_sc_surface.classify ?purpose src with
                        | Residual_sc_surface.Classified_error (msg, line) ->
                            let scanner =
                              Residual_sc_surface.error_outcome ?line msg
                            in
                            {
                              general_out with
                              diagnostics =
                                general_out.diagnostics @ scanner.diagnostics;
                            }
                        | _ -> general_out))))

let compile_file_v1 ?config ?purpose ?output_file:_ (path : string) :
    Compile.compile_outcome =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error msg -> Error msg
  with
  | Error msg ->
      {
        artifacts = None;
        diagnostics =
          [
            Diagnostic.error ~code:"PC-PARSE" ~message:msg ~language_id
              ~origin:Diagnostic.Parser ();
          ];
      }
  | Ok src -> compile_source_v1 ?config ?purpose ~filename:path src

let surface_claim_when_source ?(max_amount = 100) () : string =
  Printf.sprintf
    "program PasCard-surface-claim-when\n\
     params claim\n\
     purpose spending\n\
     type VestingAction variant Claim Refund\n\
     case claim\n\
     when Claim(amount)\n\
     \  require-le amount %d\n\
     \  accept\n\
     when Refund\n\
     \  reject refund\n\
     end-case\n"
    max_amount

let compile_surface_claim_when ?(max_amount = 100) () : Compile.compile_outcome =
  compile_source_v1 (surface_claim_when_source ~max_amount ())

let eval_surface_claim_when ?(max_amount = 100) ?surface_source
    (claim : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    match surface_source with
    | Some src -> compile_source_v1 src
    | None -> compile_surface_claim_when ~max_amount ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "compile surface_claim_when residual failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts claim
  in
  (out, ev)
