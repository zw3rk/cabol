(** Cleared-review regressions for the AdaBasic source-truth P0 candidate.

    This suite pins three boundaries without changing older protected tests:
    canonical CONTEXT signer cardinality, parse/check diagnostic origins, and
    purpose refusal before CONTEXT-versus-structural lowerer selection. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let read_file path = In_channel.with_open_text path In_channel.input_all

let compile_fc05 () =
  let path = Adabasic_critical_fix_paths.fc05_port in
  let source = read_file path in
  let out = Adabasic_canonical_cli.compile_source ~filename:path source in
  match out.Compile.artifacts with
  | Some artifacts when not (Diagnostic.has_error out.diagnostics) -> artifacts
  | _ ->
      assert_failure
        ("FC05 CONTEXT port did not compile: "
        ^ String.concat "; " (List.map Diagnostic.to_string out.diagnostics))

let data_i value = U.I (Z.of_int value)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let pkh_string label =
  let raw =
    Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label)
  in
  String.sub raw 0 28

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      data_constr P.Maybe.just_tag [ datum ] ]

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected a ScriptContext with a 16-field TxInfo"

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ tx_info; _; _ ]) ->
      U.Constr (tag, [ tx_info; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let output ~pkh ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ()

let context ~redeemer ~datum ~outputs ~signatories ~validity_lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "critical-signer-bound";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = validity_lower;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

type action = Claim | Cancel

let action_name = function Claim -> "Claim" | Cancel -> "Cancel"

let action_context action ~signatories =
  let beneficiary = pkh_string "critical-beneficiary" in
  let custodian = pkh_string "critical-custodian" in
  let deadline = 4_000 in
  let minimum = 25 in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string beneficiary); U.B (Bytes.of_string custodian);
        data_i deadline; data_i minimum ]
  in
  match action with
  | Claim ->
      context ~redeemer:(data_constr 0 []) ~datum
        ~outputs:[ output ~pkh:beneficiary ~lovelace:minimum ] ~signatories
        ~validity_lower:deadline
  | Cancel ->
      context ~redeemer:(data_constr 1 []) ~datum ~outputs:[] ~signatories
        ~validity_lower:0

let action_signer = function
  | Claim -> pkh_string "critical-beneficiary"
  | Cancel -> pkh_string "critical-custodian"

let signers_with ~length ~position signer =
  let filler = pkh_string "critical-filler" in
  List.init length (fun index -> if index = position then signer else filler)

let absent_signers length =
  List.init length (fun _ -> pkh_string "critical-filler")

let is_accept artifacts context =
  Eval_reference.evaluate_validator_with_data artifacts context
  |> Eval_reference.is_unit_success

let is_reject artifacts context =
  Eval_reference.evaluate_validator_with_data artifacts context
  |> Eval_reference.is_failure

let test_context_signer_max8 _ =
  let artifacts = compile_fc05 () in
  List.iter
    (fun action ->
      let label = action_name action in
      let signer = action_signer action in
      List.iter
        (fun (position_label, position) ->
          let signatories = signers_with ~length:8 ~position signer in
          assert_bool
            (Printf.sprintf "%s exact-bound match at %s must accept" label
               position_label)
            (is_accept artifacts (action_context action ~signatories)))
        [ ("first", 0); ("middle", 3) ];
      assert_bool (label ^ " exact-bound absent signer must reject")
        (is_reject artifacts
           (action_context action ~signatories:(absent_signers 8)));
      (* Limit removal, 2026-10-14: nine signers are read. A present
         signer accepts. An absent signer still rejects. *)
      List.iter
        (fun (position_label, signatories) ->
          assert_bool
            (Printf.sprintf
               "%s bound+1 %s signer is read" label
               position_label)
            (is_accept artifacts (action_context action ~signatories)))
        [ ("first", signers_with ~length:9 ~position:0 signer);
          ("middle", signers_with ~length:9 ~position:4 signer);
          ("ninth", signers_with ~length:9 ~position:8 signer) ];
      assert_bool (label ^ " bound+1 absent signer must reject")
        (is_reject artifacts
           (action_context action ~signatories:(absent_signers 9))))
    [ Claim; Cancel ]

let parser_source =
  {|CONTRACT BadParser
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
BOGUS
END VALIDATOR
END CONTRACT
|}

let typing_source =
  {|CONTRACT BadTyping
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
REQUIRE 1
ACCEPT
END VALIDATOR
END CONTRACT
|}

let assert_check_diagnostic ~label ~filename ~inner_code ~inner_message ~column
    ~column_end ~origin out =
  assert_bool (label ^ ": no artifacts") (out.Compile.artifacts = None);
  match out.diagnostics with
  | [ diagnostic ] ->
      (* MENV: the outer code is the precise ABAS-E* code itself — the
         generic ABAS-CHECK envelope is retired.
         Lane 50 (A2, DEBT-DEFECTS-3): the message carries the bare problem
         text; location and code travel in [primary] and [code], so each
         renders once. *)
      assert_equal ~msg:(label ^ ": outer code") inner_code diagnostic.code;
      assert_equal ~msg:(label ^ ": origin") origin diagnostic.origin;
      assert_equal ~msg:(label ^ ": exact message") inner_message
        diagnostic.message;
      (match diagnostic.primary with
       | None -> assert_failure (label ^ ": missing primary span")
       | Some primary ->
           assert_equal ~msg:(label ^ ": path") filename primary.filename;
           assert_equal ~msg:(label ^ ": line start") 4 primary.line_start;
           assert_equal ~msg:(label ^ ": line end") 4 primary.line_end;
           assert_equal ~msg:(label ^ ": column start") column
             primary.col_start;
           assert_equal ~msg:(label ^ ": column end") column_end
             primary.col_end)
  | diagnostics ->
      assert_failure
        (Printf.sprintf "%s: expected one diagnostic, got %d" label
           (List.length diagnostics))

let test_library_parser_origin _ =
  let filename = "critical-parser.abas" in
  Adabasic_canonical_cli.compile_source ~filename parser_source
  |> assert_check_diagnostic ~label:"parser" ~filename
       ~inner_code:"ABAS-E2101" ~inner_message:"malformed assignment" ~column:1
       ~column_end:6 ~origin:Diagnostic.Parser

let test_library_typing_origin _ =
  let filename = "critical-typing.abas" in
  Adabasic_canonical_cli.compile_source ~filename typing_source
  |> assert_check_diagnostic ~label:"typing" ~filename
       ~inner_code:"ABAS-E2208"
       ~inner_message:"condition must be Boolean, got Integer" ~column:9
       ~column_end:10 ~origin:Diagnostic.Typing

let remove_noerr path = try Sys.remove path with Sys_error _ -> ()
let read_bytes path = In_channel.with_open_bin path In_channel.input_all

let write_bytes path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let close_noerr descriptor =
  try Unix.close descriptor with Unix.Unix_error _ -> ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let cli = Adabasic_critical_fix_paths.cli in
  assert_bool ("AdaBasic CLI missing at " ^ cli) (Sys.file_exists cli);
  let stdout_path = Filename.temp_file "adabasic-critical" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-critical" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      close_noerr stdout_fd;
      close_noerr stderr_fd;
      remove_noerr stdout_path;
      remove_noerr stderr_path)
    (fun () ->
      let argv = Array.of_list (cli :: args) in
      let pid = Unix.create_process cli argv Unix.stdin stdout_fd stderr_fd in
      close_noerr stdout_fd;
      close_noerr stderr_fd;
      let _, status = Unix.waitpid [] pid in
      (status_code status, read_bytes stdout_path, read_bytes stderr_path))

let with_source prefix source f =
  let path = Filename.temp_file prefix ".abas" in
  Fun.protect ~finally:(fun () -> remove_noerr path) (fun () ->
      write_bytes path source;
      f path)

let assert_cli_diagnostic ~label ~source ~column ~column_end ~inner_code
    ~inner_message =
  with_source ("adabasic-" ^ label) source (fun path ->
      let code, stdout, stderr = run_cli [ "compile"; path ] in
      assert_equal ~msg:(label ^ ": CLI exit") 1 code;
      assert_equal ~msg:(label ^ ": CLI stdout") "" stdout;
      assert_equal ~msg:(label ^ ": exact CLI stderr")
        (Printf.sprintf "%s:4:%d: error: [%s] %s\n" path column inner_code
           inner_message)
        stderr;
      let machine_code, machine_stdout, machine_stderr =
        run_cli [ "compile"; path; "--family-diagnostic" ]
      in
      assert_equal ~msg:(label ^ ": machine CLI exit") 1 machine_code;
      assert_equal ~msg:(label ^ ": machine CLI stdout") "" machine_stdout;
      assert_equal ~msg:(label ^ ": exact machine code/span")
        (Printf.sprintf
           {|{"schema":"cabol.family.diagnostic/v1","code":"%s","span":{"line_start":4,"column_start":%d,"line_end":4,"column_end":%d}}
|}
           inner_code column column_end)
        machine_stderr)

let test_cli_parser_diagnostic _ =
  assert_cli_diagnostic ~label:"parser" ~source:parser_source ~column:1
    ~column_end:6 ~inner_code:"ABAS-E2101" ~inner_message:"malformed assignment"

let test_cli_typing_diagnostic _ =
  assert_cli_diagnostic ~label:"typing" ~source:typing_source ~column:9
    ~column_end:10 ~inner_code:"ABAS-E2208"
    ~inner_message:"condition must be Boolean, got Integer"

let unsupported_context_source =
  {|CONTRACT ContextMint
TARGET Cardano.PlutusV3
VALIDATOR Main MINTING
CONTEXT Ctx AS SCRIPTCONTEXT
WITH Ctx.SCRIPT AS MINTING
  ACCEPT
END WITH
END VALIDATOR
END CONTRACT
|}

let test_context_purpose_precedes_lowerer_selection _ =
  let filename = "critical-context-purpose.abas" in
  let validator_span =
    match
      Adabasic_canonical_cli.check_source ~filename unsupported_context_source
    with
    | Ok { Basic_core.validators = [ validator ]; _ } -> validator.span
    | Ok _ -> assert_failure "expected exactly one checked CONTEXT validator"
    | Error error ->
        assert_failure
          ("unsupported-purpose CONTEXT must be semantically valid: "
          ^ Syntax.error_to_string error)
  in
  let out =
    Adabasic_canonical_cli.compile_source ~filename unsupported_context_source
  in
  assert_bool "unsupported CONTEXT purpose: no artifacts"
    (out.Compile.artifacts = None);
  match out.diagnostics with
  | [ diagnostic ] ->
      assert_equal "ABAS-LOWER" diagnostic.code;
      assert_equal Diagnostic.Lowering diagnostic.origin;
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the lowering message is bare. *)
      assert_equal
        "checked validator purpose has no supported AdaBasic lowering"
        diagnostic.message;
      (match diagnostic.primary with
       | None -> assert_failure "unsupported CONTEXT purpose lacks primary"
       | Some primary ->
           assert_equal validator_span.start.filename primary.filename;
           assert_equal validator_span.start.line primary.line_start;
           assert_equal validator_span.start.column primary.col_start;
           assert_equal validator_span.stop.line primary.line_end;
           assert_equal validator_span.stop.column primary.col_end)
  | _ -> assert_failure "unsupported CONTEXT purpose must emit one diagnostic"

let suite =
  "adabasic-critical-source-truth-fix"
  >::: [ "CONTEXT signer MAX 8" >:: test_context_signer_max8;
         "library parser origin" >:: test_library_parser_origin;
         "library typing origin" >:: test_library_typing_origin;
         "CLI parser diagnostic" >:: test_cli_parser_diagnostic;
         "CLI typing diagnostic" >:: test_cli_typing_diagnostic;
         "CONTEXT purpose before lowerer"
         >:: test_context_purpose_precedes_lowerer_selection ]

let () = run_test_tt_main suite
