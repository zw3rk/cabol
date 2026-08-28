(** Canonical CONTRACT-only CLI routing (surface retirement 2026-08-27). *)

module Fragment = Cabol_backend.Residual_sc_fragment
module Builder = Cabol_backend.Cps_builder
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Artifacts = Cabol_backend.Backend_artifacts
module Compile = Cabol_backend.Compile
module Eval_reference = Cabol_backend.Eval_reference
module Runtime = Basic_signer_runtime
module F1 = Basic_fc01_residual
module F3 = Basic_fc03_residual
module F5 = Basic_fc05_residual
module Core = Basic_core

let ( let* ) = Result.bind

let key name = String.lowercase_ascii name

let teaching_beneficiary = Bytes.init 28 (fun index -> Char.chr index)
let teaching_signer_a = Bytes.init 28 (fun index -> Char.chr index)
let teaching_signer_b = Bytes.init 28 (fun index -> Char.chr (index + 1))
let teaching_signer_c = Bytes.init 28 (fun index -> Char.chr (index + 2))
let teaching_deadline = Z.of_int 1000
let teaching_minimum = Z.of_int 10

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

let check_error_outcome error =
  {
    Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-CHECK"
          ~message:(Syntax.error_to_string error)
          ~origin:Cabol_backend.Diagnostic.Parser ~language_id:"adabasic" ();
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

let compile_from_fragment ~filename ~source ~version ~residual_mode ~program_name
    fragment =
  let* locs =
    fragment_result
      { Syntax.start = { filename; line = 1; column = 1 };
        stop = { filename; line = 1; column = 1 } }
      (Fragment.to_source_map_locs ~output_file:(filename ^ ".uplc") fragment)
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
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some locs;
    }
  in
  Ok (Compile.compile_from_cps (backend_config ~version ~residual_mode) input)

let rec keyhash_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Keyhash bytes -> Some bytes
  | Core.Parenthesized inner -> keyhash_literal inner
  | _ -> None

let rec time_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Time value -> Some value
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
      | Core.Transaction_signed_by { signer } -> Ok (`Signer signer)
      (* SIGNER_PRESENT(TxSigners, "56-hex") is the literal-capable spelling
         of the same ctx-membership check: the grammar admits a quoted
         PaymentKeyHash only here, so the teaching route accepts this form
         (and F1 lowers it identically). *)
      | Core.Signer_present { signer; _ } -> Ok (`Signer signer)
      | Core.Transaction_validity_starts_at_or_after { deadline } ->
          Ok (`Validity deadline)
      (* VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000): integer deadline
         literals type only in this two-argument spelling. *)
      | Core.Validity_starts_at_or_after { deadline; _ } ->
          Ok (`Validity deadline)
      | _ -> Error "unsupported REQUIRE for teaching residual compile")
  | _ -> Error "expected REQUIRE before ACCEPT"

let compile_teaching_validator ~filename source (contract : Core.contract)
    (validator : Core.validator) =
  let* accept_span = terminal_accept validator in
  match validator.body with
  | [ require; accept ] when require.Core.node <> Core.Accept -> (
      match require_intrinsic require, accept.Core.node with
      | Ok (`Signer signer), Core.Accept -> (
          match keyhash_literal signer with
          | None ->
              Error
                "TRANSACTION_SIGNED_BY / SIGNER_PRESENT teaching compile needs \
                 a quoted 56-hex PaymentKeyHash literal"
          | Some pkh ->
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
                     ~reject:"AdaBasic shared signer REQUIRE failed" ~success)
              in
              compile_from_fragment ~filename ~source
                ~version:"adabasic-shared-signer" ~residual_mode:Artifacts.Residual
                ~program_name:contract.name fragment
              |> Result.map_error Syntax.error_to_string)
      | Ok (`Validity deadline), Core.Accept -> (
          match time_literal deadline with
          | None ->
              Error
                "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER / VALIDITY_STARTS_AT_OR_AFTER \
                 teaching compile needs an integer PosixTime literal"
          | Some bound ->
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
                  (Fragment.validity_starts_at_or_after ~scope ~context_var:"ctx"
                     ~deadline:(Z.to_int bound)
                     ~site:(fragment_site "validity" require.span)
                     ~reject:"AdaBasic shared valid-from REQUIRE failed" ~success)
              in
              compile_from_fragment ~filename ~source
                ~version:"adabasic-shared-valid-from" ~residual_mode:Artifacts.Residual
                ~program_name:contract.name fragment
              |> Result.map_error Syntax.error_to_string)
      | _ -> Error "unsupported teaching validator shape")
  | _ -> Error "teaching residual compile expects exactly one REQUIRE and ACCEPT"

let fc_compile_outcome compiled outcome_of =
  Ok (outcome_of compiled)

module RSS = Residual_sc_surface
module R = Cabol_backend.Residual_sc_pred

let family_residual_source name =
  match key name with
  | "sharedsigner" -> Some "PROGRAM X\nREQUIRE HAS_SIGNER ben\nACCEPT"
  | "sharedvalidfrom" -> Some "PROGRAM X\nREQUIRE TX_LOWER_BOUND >= 1000\nACCEPT"
  | "sharedpaidto" -> Some "PROGRAM X\nREQUIRE VALUE_PAID_TO ben >= 40\nACCEPT"
  | "sharedsignercount" ->
      Some "PROGRAM X\nREQUIRE SIGNER_COUNT 2 OF a1 a2 a3\nACCEPT"
  | _ -> None

let try_family_residual name =
  match family_residual_source name with
  | None -> None
  | Some residual -> RSS.try_compile residual

let try_fc_dispatch ~filename source (contract : Core.contract) =
  match key contract.name with
  | "familyalwaysaccept" -> Ok (R.compile_accept_all ())
  | "fc01vesting" -> (
      match
        F1.compile_source ~filename ~source ~beneficiary:teaching_beneficiary
          ~deadline:teaching_deadline
      with
      | Error error -> Error (F1.error_to_string error)
      | Ok compiled -> fc_compile_outcome compiled F1.compile_outcome)
  | "multisigthreshold" -> (
      match
        F3.compile_source ~filename ~source ~signer_a:teaching_signer_a
          ~signer_b:teaching_signer_b ~signer_c:teaching_signer_c
      with
      | Error error -> Error (F3.error_to_string error)
      | Ok compiled -> fc_compile_outcome compiled F3.compile_outcome)
  | "recoveryvault" -> (
      match
        F5.compile_claim_source ~filename ~source ~beneficiary:teaching_beneficiary
          ~deadline:teaching_deadline ~minimum:teaching_minimum
      with
      | Error error -> Error (F5.error_to_string error)
      | Ok compiled -> fc_compile_outcome compiled F5.compile_outcome)
  | "familymultisigthreshold" -> (
      match
        F3.compile_source ~filename ~source ~signer_a:teaching_signer_a
          ~signer_b:teaching_signer_b ~signer_c:teaching_signer_c
      with
      | Error error -> Error (F3.error_to_string error)
      | Ok compiled -> fc_compile_outcome compiled F3.compile_outcome)
  | _ -> (
      match contract.validators with
      | [ validator ] -> compile_teaching_validator ~filename source contract validator
      | [] -> Error "CONTRACT has no validators"
      | _ ->
          Error
            "adabasic compile: multi-validator CONTRACT requires compile-contract \
             --validator …")

let check_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> Basic_check.check program

let format_source ~filename source =
  match Syntax_parser.parse ~filename source with
  | Error error -> Error error
  | Ok program -> Ok (Syntax_format.format program)

let explain_source ~filename source = Basic_core_explain.explain_source ~filename source

let compile_source ~filename source =
  match route_source ~filename source with
  | Legacy_program -> backend_error_outcome (legacy_retire_message ~command:"compile")
  | Narrowing -> (
      match RSS.try_compile source with
      | Some out -> out
      | None ->
          backend_error_outcome
            "adabasic compile: narrowing source did not compile (expected PLUTUS \
             V3 WITH … END WITH)")
  | Canonical -> (
      match check_source ~filename source with
      | Error error -> check_error_outcome error
      | Ok contract -> (
          match try_fc_dispatch ~filename source contract with
          | Ok outcome -> outcome
          | Error _ -> (
              match try_family_residual contract.name with
              | Some out -> out
              | None -> (
                  match compile_teaching_validator ~filename source contract
                    (List.hd contract.validators)
                  with
                  | Ok out -> out
                  | Error message -> backend_error_outcome message))))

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
