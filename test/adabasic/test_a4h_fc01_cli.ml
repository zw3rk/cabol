open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc01_residual
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let resolve_dependency path =
  let path = String.trim path in
  if Filename.is_relative path then
    Filename.concat (Filename.dirname Sys.executable_name) path
  else path

let source_path =
  match Sys.getenv_opt "ADABASIC_A4H_FC01_SOURCE" with
  | Some path -> path
  | None -> resolve_dependency A4h_fc01_test_paths.source

let cli_path =
  match Sys.getenv_opt "ADABASIC_A4H_FC01_CLI" with
  | Some path -> path
  | None -> resolve_dependency A4h_fc01_test_paths.cli

let source = In_channel.with_open_bin source_path In_channel.input_all
let beneficiary_hex = "01010101010101010101010101010101010101010101010101010101"
let beneficiary = Bytes.init 28 (fun _ -> Char.chr 1)

let read_all channel =
  let buffer = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buffer (input_line channel);
       Buffer.add_char buffer '\n'
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run args =
  let command = String.concat " " (List.map Filename.quote (cli_path :: args)) ^ " 2>&1" in
  let channel = Unix.open_process_in command in
  let output = read_all channel in
  let status = Unix.close_process_in channel in
  let code = match status with Unix.WEXITED value -> value | _ -> -1 in
  code, output

let output_path () =
  let path = Filename.temp_file "adabasic-a4h-fc01-" ".uplc" in
  Sys.remove path;
  path

let outputs ?(emit_flat = false) path =
  let stem = Filename.chop_suffix path ".uplc" in
  let base = [path; stem ^ ".compact.uplc"; path ^ ".map"] in
  if emit_flat then base @ [stem ^ ".flat"; stem ^ ".double-cbor.hex"] else base

let cleanup ?(emit_flat = false) path =
  List.iter (fun file -> try Sys.remove file with Sys_error _ -> ())
    (outputs ~emit_flat path)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let full path =
  ["compile-contract"; source_path; "--validator"; "Vesting";
   "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100"; "-o"; path]

let compiled_and_artifacts () =
  match F.compile_source ~filename:source_path ~source ~beneficiary
          ~deadline:(Z.of_int 100) with
  | Error error -> assert_failure (F.error_to_string error)
  | Ok compiled ->
      (match F.output_artifacts ~emit_flat:true compiled with
       | Error message -> assert_failure message
       | Ok artifacts -> compiled, artifacts)

let read path = In_channel.with_open_bin path In_channel.input_all

let context ?(signers = [Bytes.to_string beneficiary]) ?(validity_lower = 100) () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories:signers ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "fc01-cli"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 1; lovelace_need = 1;
         datum_beneficiary = Bytes.to_string beneficiary })

let accepted compiled data =
  match F.evaluate_data compiled data with
  | Ok (E.Success (E.VConst U.Unit)) -> true
  | Ok _ | Error _ -> false

let test_compile_contract _ =
  let output = output_path () in
  let compiled, expected = compiled_and_artifacts () in
  Fun.protect ~finally:(fun () -> cleanup ~emit_flat:true output) (fun () ->
    let code, text = run (full output @ ["--emit-flat"]) in
    assert_equal ~msg:text 0 code;
    assert_bool "Vesting routes to live residual" (contains text "validator=Claim");
    assert_bool "summary has Residual stamp" (contains text "residual_stamp=[RESIDUAL-SC]");
    let expected_contents =
      [expected.F.pretty_uplc; expected.F.compact_uplc; expected.F.source_map]
      @ (match expected.F.flat, expected.F.double_cbor_hex with
         | Some flat, Some double -> [Bytes.to_string flat; double]
         | _ -> assert_failure "expected complete FC01 flat artifacts")
    in
    List.iter2
      (fun file contents ->
        assert_bool ("missing or empty artifact " ^ file)
          (Sys.file_exists file && String.length (read file) > 0);
        assert_equal contents (read file))
      (outputs ~emit_flat:true output) expected_contents);
    assert_bool "direct compiled object accepts canonical ScriptContext"
      (accepted compiled (context ()));
    assert_bool "direct compiled object rejects missing beneficiary signer"
      (not (accepted compiled (context ~signers:[] ())))

let write_source text =
  let path = Filename.temp_file "adabasic-a4h-fc01-source-" ".abas" in
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel text; flush channel);
  path

let test_negative_case label needle message_fragment make_args =
  let output = output_path () in
  Fun.protect ~finally:(fun () -> cleanup ~emit_flat:true output) (fun () ->
    let code, text = run (make_args output) in
    assert_bool (label ^ " should fail") (code <> 0);
    assert_bool (label ^ " diagnostic code") (contains text needle);
    assert_bool (label ^ " diagnostic message") (contains text message_fragment);
    List.iter
      (fun file -> assert_bool (label ^ " left output " ^ file) (not (Sys.file_exists file)))
      (outputs ~emit_flat:true output))

let test_negative_flags_and_inputs _ =
  test_negative_case "invalid beneficiary hex" "ABAS-CLI-CONTRACT-HEX"
    "must contain exactly 56 hexadecimal characters"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; "not-hex"; "--deadline"; "100"; "-o"; output;
       "--emit-flat"]);
  test_negative_case "invalid decimal deadline" "ABAS-CLI-CONTRACT-INTEGER"
    "must be a non-negative integer"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; beneficiary_hex; "--deadline"; "not-decimal";
       "-o"; output; "--emit-flat"]);
  test_negative_case "negative deadline" "ABAS-CLI-CONTRACT-INTEGER"
    "must be a non-negative integer"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; beneficiary_hex; "--deadline"; "-1";
       "-o"; output; "--emit-flat"]);
  let other_source = write_source (Str.global_replace
      (Str.regexp_string "Fc01Vesting") "OtherContract" source) in
  Fun.protect ~finally:(fun () -> Sys.remove other_source) (fun () ->
    test_negative_case "non-FC01 envelope" "ABAS-A4H-FC01-ENVELOPE"
      "FC01 contract identity"
      (fun output ->
        ["compile-contract"; other_source; "--validator"; "Vesting";
         "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100";
         "-o"; output; "--emit-flat"]));
  test_negative_case "missing beneficiary" "ABAS-CLI-CONTRACT-MISSING"
    "--beneficiary-hex is required"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--deadline"; "100"; "-o"; output; "--emit-flat"]);
  test_negative_case "missing deadline" "ABAS-CLI-CONTRACT-MISSING"
    "--deadline is required"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; beneficiary_hex; "-o"; output; "--emit-flat"]);
  test_negative_case "duplicate beneficiary" "ABAS-CLI-CONTRACT-DUPLICATE"
    "duplicate --beneficiary-hex"
    (fun output -> full output @ ["--emit-flat"; "--beneficiary-hex"; beneficiary_hex]);
  test_negative_case "duplicate deadline" "ABAS-CLI-CONTRACT-DUPLICATE"
    "duplicate --deadline"
    (fun output -> full output @ ["--emit-flat"; "--deadline"; "101"]);
  test_negative_case "cross-validator flag" "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
    "--minimum"
    (fun output -> full output @ ["--emit-flat"; "--minimum"; "1"]);
  test_negative_case "unknown flag" "ABAS-CLI-CONTRACT-FLAG" "unknown flag"
    (fun output -> full output @ ["--emit-flat"; "--unknown"])

let suite =
  "a4h-fc01-cli" >::: [
    "compile-contract" >:: test_compile_contract;
    "negative-flags-and-inputs" >:: test_negative_flags_and_inputs;
  ]

let () = run_test_tt_main suite
