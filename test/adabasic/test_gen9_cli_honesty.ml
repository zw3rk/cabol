(** GEN-9: AdaBasic CLI usage does not advertise factory validators.

    − [adabasic help] and [--help] contain [compile FILE] and do not list
      [--validator Vesting|Claim|Cancel|Authorize] as compile-contract
      owners. The closed-enum lecture
      [must be Vesting, Claim, Cancel, or Authorize] is absent.
    + [adabasic compile FILE -o] of a GEN-1 CONST signer CONTRACT still
      emits UPLC.
    − CLI compile of garbage source exits nonzero and writes no UPLC. *)

open OUnit2

let signer_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let closed_enum_story = "must be Vesting, Claim, Cancel, or Authorize"

let factory_validator_owners =
  [ "--validator Vesting";
    "--validator Claim";
    "--validator Cancel";
    "--validator Authorize" ]

let gen1_const_signer_source =
  String.concat "\n"
    [ "CONTRACT AnyName";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let garbage_source = "%%% this is not an AdaBasic CONTRACT\n"

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "ADABASIC_GEN9_CLI"

let read path = In_channel.with_open_bin path In_channel.input_all

let run_cli args =
  let stdout_path = Filename.temp_file "adabasic-gen9-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-gen9-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote stdout_path ^ " 2>" ^ Filename.quote stderr_path
  in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let status = Sys.command command in
      status, read stdout_path, read stderr_path)

let write_source text =
  let path = Filename.temp_file "adabasic-gen9-source-" ".abas" in
  Out_channel.with_open_bin path (fun channel -> output_string channel text);
  path

let output_path () =
  let path = Filename.temp_file "adabasic-gen9-" ".uplc" in
  Sys.remove path;
  path

let cleanup_output path =
  let stem = Filename.chop_suffix path ".uplc" in
  List.iter
    (fun file -> try Sys.remove file with Sys_error _ -> ())
    [ path; stem ^ ".compact.uplc"; path ^ ".map" ]

let with_source text f =
  let source = write_source text in
  Fun.protect ~finally:(fun () -> try Sys.remove source with Sys_error _ -> ())
    (fun () -> f source)

let with_output f =
  let output = output_path () in
  Fun.protect ~finally:(fun () -> cleanup_output output) (fun () -> f output)

let assert_usage_honest ~label text =
  assert_bool (label ^ " must contain compile FILE: " ^ text)
    (contains ~needle:"compile FILE" text);
  assert_bool
    (label ^ " must keep compile FILE.abas as the first product line: " ^ text)
    (contains ~needle:"adabasic compile FILE.abas" text);
  assert_bool
    (label ^ " must keep --validator NAME as a source identifier: " ^ text)
    (contains ~needle:"--validator NAME selects a VALIDATOR from the source" text);
  assert_bool
    (label ^ " must show generic compile-contract --validator NAME: " ^ text)
    (contains
       ~needle:"adabasic compile-contract FILE.abas --validator NAME -o OUT.uplc"
       text);
  assert_bool
    (label ^ " must show generic contract compile --validator NAME: " ^ text)
    (contains
       ~needle:
         "adabasic contract compile FILE.abas --validator NAME [policy flags] -o OUT.uplc"
       text);
  assert_bool
    (label ^ " must not lecture the four-product enum: " ^ text)
    (not (contains ~needle:closed_enum_story text));
  List.iter
    (fun owner ->
      assert_bool
        (label ^ " must not list " ^ owner ^ " as a compile-contract owner: " ^ text)
        (not (contains ~needle:owner text)))
    factory_validator_owners

let test_help_usage_is_honest _ =
  let status, stdout, stderr = run_cli [ "help" ] in
  let text = stdout ^ stderr in
  assert_equal ~msg:("help stderr: " ^ stderr) 0 status;
  assert_usage_honest ~label:"adabasic help" text

let test_long_help_usage_is_honest _ =
  let status, stdout, stderr = run_cli [ "--help" ] in
  let text = stdout ^ stderr in
  assert_equal ~msg:("--help stderr: " ^ stderr) 0 status;
  assert_usage_honest ~label:"adabasic --help" text

let test_cli_compile_file_const_signer_emits_uplc _ =
  with_source gen1_const_signer_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          assert_equal ~msg:("compile FILE stderr: " ^ stderr) 0 status;
          assert_bool ("compile FILE wrote pretty: " ^ stdout)
            (Sys.file_exists output);
          let pretty = read output in
          assert_bool "compile FILE artifact is non-empty"
            (String.length pretty > 0);
          assert_bool "compile FILE artifact is UPLC"
            (contains ~needle:"(program" pretty)))

let test_cli_compile_garbage_exits_nonzero _ =
  with_source garbage_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool ("garbage compile must exit nonzero: " ^ err) (status <> 0);
          assert_bool "garbage compile left no pretty artifact"
            (not (Sys.file_exists output))))

let suite =
  "gen9-cli-honesty"
  >::: [ "adabasic help does not advertise factory validators"
         >:: test_help_usage_is_honest;
         "adabasic --help does not advertise factory validators"
         >:: test_long_help_usage_is_honest;
         "CLI compile FILE -o CONST signer still emits UPLC"
         >:: test_cli_compile_file_const_signer_emits_uplc;
         "CLI compile of garbage source exit nonzero"
         >:: test_cli_compile_garbage_exits_nonzero ]

let () = run_test_tt_main suite
