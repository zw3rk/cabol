(** Canonical CONTRACT-only CLI routing (surface retirement 2026-08-27). *)

module Fragment = Cabol_backend.Residual_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Runtime = Basic_signer_runtime
module Ctx = Basic_context_residual
module Core = Basic_core

let ( let* ) = Result.bind

let legacy_retire_message ~command =
  Printf.sprintf
    "[ABAS-CLI-LEGACY-RETIRE] adabasic %s: legacy PROGRAM surface is retired; \
     migrate to CONTRACT … END CONTRACT (model: \
     examples/adabasic/identity/vesting_fc01.abas) or archive under \
     examples/adabasic/legacy/\n"
    command

type surface_route = Canonical | Narrowing | Legacy_program

let line_is_noise line =
  let trimmed = String.trim line in
  trimmed = ""
  || String.starts_with ~prefix:"'" trimmed
  ||
  let upper = String.uppercase_ascii trimmed in
  String.starts_with ~prefix:"REM " upper || upper = "REM"

let first_physical_token (source : string) =
  source
  |> String.split_on_char '\n'
  |> List.find_map (fun line ->
         if line_is_noise line then None
         else
           match String.split_on_char ' ' (String.trim line) with
           | [] -> None
           | token :: _ -> Some (String.uppercase_ascii token))

let first_token_route (lines : Syntax.logical_line list) =
  let rec loop = function
    | [] -> None
    | line :: rest ->
        (match Syntax.logical_tokens line with
         | { Syntax.kind = Syntax.Keyword Syntax.Contract; _ } :: _ ->
             Some Canonical
         | { Syntax.kind = Syntax.Keyword Syntax.Program; _ } :: _ ->
             Some Legacy_program
         | { Syntax.kind = Syntax.Identifier token; _ } :: _
           when String.equal (String.uppercase_ascii token) "PLUTUS"
                || String.equal (String.uppercase_ascii token) "CONTEXT" ->
             Some Narrowing
         | _ :: _ -> Some Legacy_program
         | _ -> loop rest)
  in
  loop lines

let route_source ~filename source =
  match first_physical_token source with
  | Some ("PLUTUS" | "CONTEXT") -> Narrowing
  | Some "CONTRACT" -> Canonical
  | Some "PROGRAM" -> Legacy_program
  | _ -> (
  match Syntax.lex ~filename source with
  | Ok lines -> (
      match first_token_route lines with
      | Some route -> route
      | None -> Legacy_program)
  | Error lexical_error ->
      let physical_lines = String.split_on_char '\n' source in
      let rec probe line_number = function
        | [] -> Legacy_program
        | line :: rest ->
            let probe_line =
              if line_number = lexical_error.span.start.line then
                let length =
                  min (String.length line)
                    (max 0 (lexical_error.span.start.column - 1))
                in
                String.sub line 0 length
              else line
            in
            (match Syntax.lex ~filename probe_line with
             | Ok lines ->
                 (match first_token_route lines with
                  | Some route -> route
                  | None -> probe (line_number + 1) rest)
             | Error _ -> Legacy_program)
      in
      probe 1 physical_lines)

let located_purpose = function
  | Syntax_ast.Spending -> "SPENDING"
  | Syntax_ast.Minting -> "MINTING"
  | Syntax_ast.Certifying -> "CERTIFYING"
  | Syntax_ast.Rewarding -> "REWARDING"
  | Syntax_ast.Voting -> "VOTING"
  | Syntax_ast.Proposing -> "PROPOSING"
  | Syntax_ast.Unsupported_purpose identifier -> identifier.spelling

let located_target (program : Syntax_ast.program) =
  match program.target with
  | Some target -> target.spelling
  | None -> "<none>"

let parse_summary (program : Syntax_ast.program) =
  let buffer = Buffer.create 256 in
  Buffer.add_string buffer (Printf.sprintf "contract: %s\n" program.envelope.name.spelling);
  Buffer.add_string buffer (Printf.sprintf "target: %s\n" (located_target program));
  Buffer.add_string buffer
    (Printf.sprintf "validators: %d\n" (List.length program.validators));
  List.iteri
    (fun index (validator : Syntax_ast.validator) ->
      Buffer.add_string buffer
        (Printf.sprintf "validator %d: %s (purpose: %s, body items: %d)\n"
           (index + 1) validator.name.spelling (located_purpose validator.purpose)
           (List.length validator.items)))
    program.validators;
  Buffer.contents buffer

let static_check_error_outcome ~origin error =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CHECK"
          ~message:(Syntax.error_to_string error)
          ~primary:(Runtime.builder_span error.span)
          ~origin ~language_id:"adabasic" ();
      ];
  }

let check_error_outcome error =
  static_check_error_outcome ~origin:Cabol_backend.Diagnostic.Parser error

let typing_error_outcome error =
  static_check_error_outcome ~origin:Cabol_backend.Diagnostic.Typing error

let exact_error_outcome ~origin (error : Syntax.error) =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:error.code
          ~message:(Syntax.error_to_string error)
          ~primary:(Runtime.builder_span error.span)
          ~origin ~language_id:"adabasic" ();
      ];
  }

let backend_error_outcome message =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CANONICAL-COMPILE"
          ~message ~origin:Cabol_backend.Diagnostic.Backend ~language_id:"adabasic" ();
      ];
  }

let legacy_program_span ~filename source =
  source |> String.split_on_char '\n'
  |> List.mapi (fun index line -> (index + 1, line))
  |> List.find_map (fun (line_number, line) ->
         let length = String.length line in
         let rec first_nonspace column =
           if column >= length then None
           else
             match line.[column] with
             | ' ' | '\t' | '\r' -> first_nonspace (column + 1)
             | _ -> Some column
         in
         match first_nonspace 0 with
         | None -> None
         | Some column ->
             let remaining = String.sub line column (length - column) in
             if
               String.length remaining >= 7
               && String.equal
                    (String.uppercase_ascii (String.sub remaining 0 7))
                    "PROGRAM"
             then
               let start = { Syntax.filename; line = line_number; column = column + 1 } in
               let stop = { start with Syntax.column = column + 8 } in
               Some { Syntax.start; stop }
             else None)

let legacy_program_outcome ~filename source =
  let primary =
    legacy_program_span ~filename source |> Option.map Runtime.builder_span
  in
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CLI-LEGACY-RETIRE"
          ~message:(String.trim (legacy_retire_message ~command:"compile"))
          ?primary ~origin:Cabol_backend.Diagnostic.Parser
          ~language_id:"adabasic" ();
      ];
  }

let fragment_site name span : Fragment.site =
  { stable_name = name; loc = Runtime.backend_loc span }

let fragment_result span result =
  Result.map_error
    (fun error ->
      Syntax.
        {
          code = "ABAS-CANONICAL-FRAGMENT";
          span;
          message =
            Fragment.error_code error ^ ": " ^ Fragment.error_message error;
        })
    result

let fragment_result_string span result =
  fragment_result span result |> Result.map_error Syntax.error_to_string

let backend_config ~version ~residual_mode =
  let config = Config.default () in
  {
    config with
    language_id = "adabasic";
    language_version = version;
    compiler_version = version;
    deterministic_seed = version;
    emit_source_map = true;
    residual_mode = Some residual_mode;
  }

let rec keyhash_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Keyhash bytes -> Some bytes
  | Core.Parenthesized inner -> keyhash_literal inner
  | _ -> None

let rec time_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Time value -> Some (value, expression.span)
  | Core.Parenthesized inner -> time_literal inner
  | _ -> None

let terminal_accept (validator : Core.validator) =
  match List.rev validator.body with
  | { Core.node = Core.Accept; span; _ } :: _ -> Ok span
  | _ -> Error "validator must terminate with ACCEPT"

let require_intrinsic (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> (
      match expression.Core.node with
      | Core.Transaction_signed_by { signer } -> Ok (`Signer_key signer)
      (* SIGNER_PRESENT(TxSigners, "56-hex") is the literal-capable spelling
         of the same ctx-membership check: the grammar admits a quoted
         PaymentKeyHash only here, so the teaching route accepts this form
         (and F1 lowers it identically). The checked list MAX owns the
         live signatory walk bound. *)
      | Core.Signer_present { signers; signer } ->
          Ok (`Signer_present (signers, signer))
      | Core.Transaction_validity_starts_at_or_after { deadline } ->
          Ok (`Validity deadline)
      (* VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000): integer deadline
         literals type only in this two-argument spelling. *)
      | Core.Validity_starts_at_or_after { deadline; _ } ->
          Ok (`Validity deadline)
      | _ -> Error "unsupported REQUIRE for teaching residual compile")
  | _ -> Error "expected REQUIRE before ACCEPT"

(** Checked [LIST OF PaymentKeyHash MAX N] bound for teaching SIGNER_PRESENT. *)
let checked_signer_list_max (expression : Core.expr) =
  match expression.Core.typ with
  | Core.List (_, Core.PaymentKeyHash, max_size)
    when Z.fits_int max_size && Z.sign max_size >= 0 ->
      Some (Z.to_int max_size)
  | _ -> None

let lowering_error_outcome ~span ~inner ~message =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-LOWER"
          ~message:(Printf.sprintf "[%s] %s" inner message)
          ~primary:(Runtime.builder_span span)
          ~origin:Cabol_backend.Diagnostic.Lowering ~language_id:"adabasic" ();
      ];
  }

let e2401_outcome ~span =
  lowering_error_outcome ~span ~inner:"ABAS-E2401"
    ~message:"checked validator body has no supported AdaBasic lowering"

let e2402_outcome ~span =
  lowering_error_outcome ~span ~inner:"ABAS-E2402"
    ~message:"checked validator purpose has no supported AdaBasic lowering"

let e2403_outcome ~span =
  lowering_error_outcome ~span ~inner:"ABAS-E2403"
    ~message:"integer literal outside the finite backend range"

let context_lowering_outcome (error : Syntax.error) =
  lowering_error_outcome ~span:error.span ~inner:error.code ~message:error.message

let compile_from_fragment_with_purpose ~output_file ~filename ~source ~version
    ~residual_mode ~program_name ~purpose fragment =
  let* locs =
    fragment_result
      { Syntax.start = { filename; line = 1; column = 1 };
        stop = { filename; line = 1; column = 1 } }
      (Fragment.to_source_map_locs ~output_file fragment)
  in
  let program =
    Builder.program ~name:program_name ~params:[ "ctx" ] ~body:(Fragment.term fragment) ()
  in
  let input =
    {
      Input.program;
      source_files = [ { path = filename; content = Some source } ];
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = version;
      purpose = Some purpose;
      source_map_locs = Some locs;
    }
  in
  Ok (Compile.compile_from_cps (backend_config ~version ~residual_mode) input)

(** Structural non-CONTEXT lowerer: [ACCEPT] (Spending-gated), or one
    signer/validity REQUIRE then ACCEPT. Unsupported shapes are ABAS-E2401.
    Non-Spending declarations are ABAS-E2402 at the validator span. Out-of-range
    PosixTime literals are ABAS-E2403 at the literal span ([Z.fits_int] before
    the sole [Z.to_int]). Supported route purpose remains Spending. *)
let compile_structural_validator ~output_file ~filename source
    (contract : Core.contract) (validator : Core.validator) =
  let unsupported_at (statements : Core.statement list) =
    match statements with
    | stmt :: _ -> e2401_outcome ~span:stmt.span
    | [] -> e2401_outcome ~span:validator.span
  in
  match validator.purpose with
  | Core.Minting | Core.Certifying | Core.Rewarding | Core.Voting
  | Core.Proposing ->
      e2402_outcome ~span:validator.span
  | Core.Spending -> (
      match validator.body with
      | [ { Core.node = Core.Accept; span = accept_span; _ } ] -> (
          match
            let* scope =
              fragment_result_string validator.span
                (Fragment.make_scope "adabasic-structural-accept")
            in
            let* success =
              fragment_result_string accept_span
                (Fragment.unit_success ~scope
                   ~site:(fragment_site "accept" accept_span))
            in
            let* fragment =
              fragment_result_string validator.span
                (Fragment.with_decoded_context ~purpose:Fragment.Guard_spending
                   ~scope ~context_var:"ctx"
                   ~decoder_use_site:(fragment_site "purpose" validator.span)
                   ~stable_projection_site:None
                   ~reject:"AdaBasic accept: script purpose mismatch"
                   ~body:(fun _ -> Ok success))
            in
            compile_from_fragment_with_purpose ~output_file ~filename ~source
              ~version:"adabasic-structural-accept"
              ~residual_mode:Artifacts.Residual ~program_name:contract.name
              ~purpose:Cabol_kernel.Script_context.Spending fragment
            |> Result.map_error Syntax.error_to_string
          with
          | Ok out -> out
          | Error message -> backend_error_outcome message)
      | [ require; rest ] when require.Core.node <> Core.Accept -> (
          match require_intrinsic require, rest.Core.node, terminal_accept validator with
          | Ok (`Signer_present (signers, signer)), Core.Accept, Ok accept_span
            -> (
              match keyhash_literal signer, checked_signer_list_max signers with
              | None, _ | _, None -> unsupported_at [ require ]
              | Some pkh, Some max_signatories -> (
                  match
                    let* scope =
                      fragment_result_string validator.span
                        (Fragment.make_scope "adabasic-shared-signer")
                    in
                    let* success =
                      fragment_result_string accept_span
                        (Fragment.unit_success ~scope
                           ~site:(fragment_site "accept" accept_span))
                    in
                    let* fragment =
                      fragment_result_string require.span
                        (Fragment.with_decoded_context
                           ~purpose:Fragment.Guard_spending ~scope
                           ~context_var:"ctx"
                           ~decoder_use_site:
                             (fragment_site "purpose" validator.span)
                           ~stable_projection_site:None
                           ~reject:"AdaBasic shared signer: script purpose mismatch"
                           ~body:(fun context ->
                             Fragment.signer_present_in_context
                               ~max_signatories
                               ~overflow_site:
                                 (fragment_site "signer-overflow" require.span)
                               ~overflow_reject:
                                 "AdaBasic shared signer list exceeds checked MAX"
                               ~context ~pkh
                               ~site:(fragment_site "signer" require.span)
                               ~reject:
                                 "AdaBasic shared signer REQUIRE failed"
                               ~success ()))
                    in
                    compile_from_fragment_with_purpose ~output_file ~filename
                      ~source ~version:"adabasic-shared-signer"
                      ~residual_mode:Artifacts.Residual
                      ~program_name:contract.name
                      ~purpose:Cabol_kernel.Script_context.Spending fragment
                    |> Result.map_error Syntax.error_to_string
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))
          | Ok (`Signer_key signer), Core.Accept, Ok accept_span -> (
              match keyhash_literal signer with
              | None -> unsupported_at [ require ]
              | Some pkh -> (
                  match
                    let* scope =
                      fragment_result_string validator.span
                        (Fragment.make_scope "adabasic-shared-signer")
                    in
                    let* success =
                      fragment_result_string accept_span
                        (Fragment.unit_success ~scope
                           ~site:(fragment_site "accept" accept_span))
                    in
                    let* fragment =
                      fragment_result_string require.span
                        (Fragment.signer_present ~scope ~context_var:"ctx" ~pkh
                           ~site:(fragment_site "signer" require.span)
                           ~reject:"AdaBasic shared signer REQUIRE failed"
                           ~success)
                    in
                    compile_from_fragment_with_purpose ~output_file ~filename
                      ~source ~version:"adabasic-shared-signer"
                      ~residual_mode:Artifacts.Residual
                      ~program_name:contract.name
                      ~purpose:Cabol_kernel.Script_context.Spending fragment
                    |> Result.map_error Syntax.error_to_string
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))
          | Ok (`Validity deadline), Core.Accept, Ok accept_span -> (
              match time_literal deadline with
              | None -> unsupported_at [ require ]
              | Some (bound, literal_span) when not (Z.fits_int bound) ->
                  e2403_outcome ~span:literal_span
              | Some (bound, _literal_span) -> (
                  match
                    let* scope =
                      fragment_result_string validator.span
                        (Fragment.make_scope "adabasic-shared-valid-from")
                    in
                    let* success =
                      fragment_result_string accept_span
                        (Fragment.unit_success ~scope
                           ~site:(fragment_site "accept" accept_span))
                    in
                    let* fragment =
                      fragment_result_string require.span
                        (Fragment.validity_starts_at_or_after ~scope
                           ~context_var:"ctx" ~deadline:(Z.to_int bound)
                           ~site:(fragment_site "validity" require.span)
                           ~reject:"AdaBasic shared valid-from REQUIRE failed"
                           ~success)
                    in
                    compile_from_fragment_with_purpose ~output_file ~filename
                      ~source ~version:"adabasic-shared-valid-from"
                      ~residual_mode:Artifacts.Residual
                      ~program_name:contract.name
                      ~purpose:Cabol_kernel.Script_context.Spending fragment
                    |> Result.map_error Syntax.error_to_string
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))
          (* Supported REQUIRE prefix owned this body; primary the first
             unsupported statement (e.g. REJECT), not the earlier REQUIRE. *)
          | Ok _, _, _ -> unsupported_at [ rest ]
          | Error _, _, _ -> unsupported_at [ require ])
      | body -> unsupported_at body)

module RSS = Residual_sc_surface

let check_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> Basic_check.check program

let format_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> Ok (Syntax_format.format program)

let explain_source ~filename source = Basic_core_explain.explain_source ~filename source

let compile_checked_contract ~output_file ~filename source
    (contract : Core.contract) =
  match contract.validators with
  | [] -> e2401_outcome ~span:contract.span
  | _ :: _ :: _ as validators ->
      let primary =
        match validators with
        | v :: _ -> v.Core.span
        | [] -> contract.span
      in
      e2401_outcome ~span:primary
  | [ validator ] -> (
      (* Purpose owns the route before CONTEXT-versus-structural selection.
         A valid non-Spending CONTEXT must not reach a more specific lowerer
         and replace frozen ABAS-E2402 with a structural error or artifact. *)
      match validator.purpose with
      | Core.Minting | Core.Certifying | Core.Rewarding | Core.Voting
      | Core.Proposing ->
          e2402_outcome ~span:validator.span
      | Core.Spending -> (
          match validator.context with
          | Some _ -> (
              match
                Ctx.compile_source_for_output ~output_file ~filename ~source
                  contract
              with
              | Ok outcome -> outcome
              | Error error -> context_lowering_outcome error)
          | None ->
              compile_structural_validator ~output_file ~filename source
                contract validator))

let missing_validator_parse_error (error : Syntax.error) =
  String.equal error.code "ABAS-E2101"
  && String.equal error.message "CONTRACT requires at least one VALIDATOR"

let compile_source_for_output_exact ~output_file ~filename source =
  match route_source ~filename source with
  | Legacy_program -> legacy_program_outcome ~filename source
  | Narrowing -> (
      match RSS.try_compile ~output_file ~filename source with
      | Some out -> out
      | None ->
          backend_error_outcome
            "adabasic compile: narrowing source did not compile (expected PLUTUS \
             V3 WITH … END WITH)")
  | Canonical -> (
      match Syntax_parser.parse ~filename source with
      | Error error when missing_validator_parse_error error ->
          e2401_outcome ~span:error.span
      | Error error ->
          exact_error_outcome ~origin:Cabol_backend.Diagnostic.Parser error
      | Ok program -> (
          match Basic_check.check program with
          | Error error ->
              exact_error_outcome ~origin:Cabol_backend.Diagnostic.Typing error
          | Ok contract ->
              compile_checked_contract ~output_file ~filename source contract))

let compatibility_check_envelope (outcome : Compile.compile_outcome) =
  let diagnostics =
    List.map
      (fun (diagnostic : Cabol_backend.Diagnostic.t) ->
        match diagnostic.origin with
        | Cabol_backend.Diagnostic.Parser | Cabol_backend.Diagnostic.Typing
          when String.starts_with ~prefix:"ABAS-E" diagnostic.code ->
            { diagnostic with code = "ABAS-CHECK" }
        | _ -> diagnostic)
      outcome.diagnostics
  in
  { outcome with diagnostics }

let compile_source_for_output ~output_file ~filename source =
  let outcome =
    compile_source_for_output_exact ~output_file ~filename source
  in
  match route_source ~filename source with
  | Canonical -> compatibility_check_envelope outcome
  | Narrowing | Legacy_program -> outcome

let compile_source ~filename source =
  compile_source_for_output ~output_file:(filename ^ ".uplc") ~filename source

type eval_context = {
  eval_signatories : string list;
  eval_validity_lower : int;
}

let eval_context_data (ctx : eval_context) =
  let spending =
    Cabol_kernel.Sc_fixture.Spending
      {
        tx_id = "adabasic-eval";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 0;
        lovelace_have = 0;
        lovelace_need = 0;
        datum_beneficiary = "";
      }
  in
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:ctx.eval_signatories
    ~validity_lower:ctx.eval_validity_lower ~output_addrs:[] spending

let eval_source ~filename source (ctx : eval_context) =
  match route_source ~filename source with
  | Legacy_program -> Error (legacy_retire_message ~command:"eval")
  | Narrowing | Canonical -> (
      match compile_source ~filename source with
      | { artifacts = Some arts; diagnostics } when not (Cabol_backend.Diagnostic.has_error diagnostics) ->
          Ok (Eval_reference.evaluate_validator_with_data arts (eval_context_data ctx))
      | _ -> Error "adabasic eval: compile failed")

let cost_source ~filename source _ctx =
  match route_source ~filename source with
  | Legacy_program -> Error (legacy_retire_message ~command:"cost")
  | Narrowing | Canonical -> (
      if not (Residual.pluc_on_path ()) then
        Error "adabasic cost: pluc not found on PATH (enter nix develop shell)"
      else
        match compile_source ~filename source with
        | out when Cabol_backend.Diagnostic.has_error out.diagnostics || out.artifacts = None ->
            Error "adabasic cost: compile failed"
        | out -> (
            match Residual.pluc_cost_of_outcome out with
            | Error message -> Error message
            | Ok { cpu; mem } -> Ok (cpu, mem)))
