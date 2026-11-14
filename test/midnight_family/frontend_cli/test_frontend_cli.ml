let fail message = failwith message
let check condition message = if not condition then fail message

let test_parse () =
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["check"; "source.cbl"; "--target"; "MidnightZkirV1"; "--json"] with
   | Cabol_midnight_frontend.Frontend_cli.Parsed options ->
       check (options.source_path = "source.cbl") "source path changed";
       check options.common.json "JSON option was lost"
   | Cabol_midnight_frontend.Frontend_cli.Error error -> fail ("valid check rejected: " ^ error.message)
   | Cabol_midnight_frontend.Frontend_cli.Help _ -> fail "valid check returned help");
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["compile"; "source.cbl"; "-o"; "bundle"; "--timeout"; "0"] with
   | Cabol_midnight_frontend.Frontend_cli.Error _ -> ()
   | _ -> fail "zero timeout was accepted");
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["check"; "source.cbl"; "--target"; "CARDANO-UPLC-V3"; "--json"] with
   | Cabol_midnight_frontend.Frontend_cli.Error { json = true; _ } -> ()
   | _ -> fail "wrong target did not fail as JSON CLI input");
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["check"; "--unknown"; "source.cbl"; "--json"] with
   | Cabol_midnight_frontend.Frontend_cli.Error { json = true; _ } -> ()
   | _ -> fail "JSON output depended on the option's position after a parse error");
  (match Cabol_midnight_frontend.Frontend_cli.parse ["unsupported"; "--json"] with
   | Cabol_midnight_frontend.Frontend_cli.Error { json = true; _ } -> ()
   | _ -> fail "JSON output was lost for an unsupported command");
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["compile"; "source.cbl"; "-o"; "bundle"] with
   | Cabol_midnight_frontend.Frontend_cli.Parsed { output_dir = Some "bundle"; common = { profile_path = None; _ }; _ } -> ()
   | _ -> fail "compile output parsing changed")

let test_target_rejected_before_callback () =
  let called = ref false in
  let status = Cabol_midnight_frontend.Frontend_cli.run
      ~check_source:(fun ~filename:_ ~source:_ ->
        called := true;
        Error [])
      ["check"; "missing.cbl"; "--target"; "CARDANO-UPLC-V3"] in
  check (status = 2) "invalid target returned success";
  check (not !called) "invalid target reached source admission"

let test_selection () =
  let module F = Cabol_midnight_frontend.Frontend_cli in
  let never ~filename:_ ~source:_ = false in
  check (F.selected ~claims_source:never ["check"; "missing"; "--target"; "wrong"])
    "explicit target must reach native mismatch rejection";
  check (not (F.selected ~claims_source:never ["compile"; "missing"; "-o"; "--target"]))
    "output value was mistaken for target flag";
  check (not (F.selected ~claims_source:never ["check"; "--profile"; "--target"]))
    "profile value was mistaken for target flag";
  let path = Filename.temp_file "cabol-source-target" ".txt" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    let out = open_out path in output_string out "source target"; close_out out;
    check (F.selected ~claims_source:(fun ~filename ~source ->
        filename = path && source = "source target") ["check"; path; "--json"])
      "source target did not select native path")

let test_bundle_does_not_use_source_admission () =
  let module F = Cabol_midnight_frontend.Frontend_cli in
  let path = Filename.temp_file "midnight-bundle-cli" ".dir" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect ~finally:(fun () -> Unix.rmdir path) (fun () ->
    let called = ref false in
    let check_source ~filename:_ ~source:_ = called := true; Error [] in
    check (F.selected ~claims_source:(fun ~filename:_ ~source:_ -> false)
      ["check"; path; "--json"]) "bundle path fell through to Cardano/source routing";
    let status = F.run ~check_source ["check"; path; "--prove"; "missing-scenarios.json";
      "--profile"; "missing-profile.json"; "--state-dir"; path; "--json"] in
    check (status = 3) "unchecked bundle did not fail before profile/prover access";
    check (not !called) "bundle check called the language source parser";
    let status = F.run ~check_source ["check"; path; "--prove"; "a.json";
      "--prove"; "b.json"; "--json"] in
    check (status = 2 && not !called) "duplicate prove flag bypassed common CLI rejection")

let test_source_callback_receives_file () =
  let path = Filename.temp_file "cabol-midnight-cli" ".cbl" in
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
    let channel = open_out_bin path in
    output_string channel "source payload";
    close_out channel;
    let seen = ref None in
    let status = Cabol_midnight_frontend.Frontend_cli.run
        ~check_source:(fun ~filename ~source ->
          seen := Some (filename, source);
          Error [{
            Cabol_midnight.Checked_input.code = "TEST-DIAGNOSTIC";
            message = "Rejected by test callback";
            span = {
              Cabol_midnight.Checked_input.filename = filename;
              line_start = 3; col_start = 2; line_end = 3; col_end = 4;
            };
          }])
        ["check"; path; "--json"] in
    check (status = 2) "callback diagnostic returned success";
    check (!seen = Some (path, "source payload"))
      "source filename or contents were not passed to frontend admission")


let valid_checked () =
  let module C = Cabol_midnight.Checked_input in
  let span = {
    C.filename = "callback.cbl";
    line_start = 1; col_start = 0; line_end = 1; col_end = 10;
  } in
  let id ordinal = { C.frontend = "test"; ordinal } in
  let ledger_id = id 0 and argument_id = id 1 in
  let contract = {
    C.frontend = "test";
    name = "BOOLEAN-TRANSITION";
    target = C.Midnight_zkir_v1;
    declarations = [
      { C.id = ledger_id; name = "CURRENT"; value_type = C.Boolean;
        storage = C.Public_ledger; initial_value = Some false; span };
      { C.id = argument_id; name = "PROPOSED"; value_type = C.Boolean;
        storage = C.Public_argument; initial_value = None; span };
    ];
    entries = [{
      C.id = id 2; name = "TRANSITION"; arguments = [argument_id];
      effects = [
        C.Write_public { target = ledger_id;
          value = C.Reference (argument_id, span); span };
        C.Return_unit span;
      ];
      result_type = C.Unit; span;
    }];
    span;
  } in
  match C.check contract with
  | Ok checked -> checked
  | Error _ -> fail "test typed contract did not satisfy shared admission"

let test_source_digest_uses_callback_snapshot () =
  let path = Filename.temp_file "midnight-frontend-snapshot" ".src" in
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
    let channel = open_out_bin path in
    output_string channel "source as read";
    close_out channel;
    let admitted = Cabol_midnight_frontend.Frontend_cli.admit_source
        ~check_source:(fun ~filename ~source ->
          check (filename = path) "snapshot callback filename changed";
          check (source = "source as read") "snapshot callback source changed";
          let changed = open_out_bin filename in
          output_string changed "source changed after callback began";
          close_out changed;
          Ok (valid_checked ()))
        ~filename:path ~source:"source as read" in
    match admitted with
    | Error _ -> fail "typed callback snapshot was not admitted"
    | Ok snapshot ->
        let expected = Digestif.SHA256.(to_hex (digest_string "source as read")) in
        check (snapshot.source_digest = expected)
          "source digest did not match bytes passed to the checker";
        let changed = let channel = open_in_bin path in
          Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
            really_input_string channel (in_channel_length channel)) in
        check (changed <> "source as read") "digest test did not mutate the backing file")

let test_missing_source_path () =
  let called = ref false in
  let status = Cabol_midnight_frontend.Frontend_cli.run
      ~check_source:(fun ~filename:_ ~source:_ -> called := true; Error [])
      ["check"; "/no/such/cabol-midnight-source.cbl"] in
  check (status = 2) "missing source path returned success";
  check (not !called) "missing source path reached frontend admission"

let test_profile_failure_after_typed_admission () =
  let source_path = Filename.temp_file "cabol-midnight-cli-profile" ".cbl" in
  let output_path = Filename.temp_file "cabol-midnight-cli-result" ".json" in
  let missing_profile = Filename.concat (Filename.dirname source_path)
      "cabol-midnight-profile-that-does-not-exist.json" in
  Fun.protect ~finally:(fun () ->
    List.iter (fun path -> try Sys.remove path with _ -> ()) [source_path; output_path])
    (fun () ->
      let source_channel = open_out_bin source_path in
      output_string source_channel "source";
      close_out source_channel;
      let output_channel = open_out_bin output_path in
      flush stdout;
      let saved_stdout = Unix.dup Unix.stdout in
      Fun.protect ~finally:(fun () ->
        flush stdout;
        Unix.dup2 saved_stdout Unix.stdout;
        Unix.close saved_stdout;
        close_out_noerr output_channel)
        (fun () ->
          Unix.dup2 (Unix.descr_of_out_channel output_channel) Unix.stdout;
          let called = ref false in
          let status = Cabol_midnight_frontend.Frontend_cli.run
              ~check_source:(fun ~filename:_ ~source:_ ->
                called := true;
                Ok (valid_checked ()))
              ["compile"; source_path; "-o"; source_path ^ ".bundle";
               "--profile"; missing_profile; "--json"] in
          check (status = 4) "missing profile did not return environment failure";
          check !called "compile did not pass typed contract to frontend callback");
      let result = let channel = open_in_bin output_path in
        Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
          really_input_string channel (in_channel_length channel)) in
      check (String.length result > 0) "profile failure omitted JSON result";
      check (try ignore (Str.search_forward (Str.regexp_string "MIDNIGHT-PRODUCT-ENVIRONMENT") result 0); true with Not_found -> false)
        "profile failure exposed the wrong structured error" )

let test_privacy_rejection_never_falls_back () =
  let path = Filename.temp_file "midnight-privacy-no-fallback" ".src" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    let channel = open_out_bin path in
    output_string channel "invalid privacy source";
    close_out channel;
    let boolean_called = ref false and privacy_called = ref false in
    let privacy_source : Cabol_midnight_frontend.Frontend_cli.privacy_source = {
      Cabol_midnight_frontend.Frontend_cli.claims_source =
        (fun ~filename ~source ->
          filename = path && source = "invalid privacy source");
      check_source = (fun ~filename ~source ->
        privacy_called := true;
        check (filename = path && source = "invalid privacy source")
          "privacy checker received a different source snapshot";
        Error [{ Cabol_midnight.Checked_input.code = "TEST-PRIVACY-REJECTION";
          message = "Invalid disclosure";
          span = { Cabol_midnight.Checked_input.filename = filename;
            line_start = 4; col_start = 2; line_end = 4; col_end = 8 } }]);
    } in
    let status = Cabol_midnight_frontend.Frontend_cli.run ~privacy_source
        ~check_source:(fun ~filename:_ ~source:_ ->
          boolean_called := true; Ok (valid_checked ())) ["check"; path] in
    check (status = 2 && !privacy_called) "privacy rejection did not reach the CLI";
    check (not !boolean_called) "invalid privacy source fell back to Boolean admission")

let test_bounded_vector_rejection_never_falls_back () =
  let path = Filename.temp_file "midnight-bounded-vector-no-fallback" ".src" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    let channel = open_out_bin path in
    output_string channel "invalid bounded vector source";
    close_out channel;
    let bounded_called = ref false and boolean_called = ref false in
    let bounded_source : Cabol_midnight_frontend.Frontend_cli.bounded_source = {
      claims_source = (fun ~filename ~source ->
        filename = path && source = "invalid bounded vector source");
      check_source = (fun ~filename ~source ->
        bounded_called := true;
        check (filename = path && source = "invalid bounded vector source")
          "bounded-vector checker received a different source snapshot";
        Error [{ Cabol_midnight.Checked_input.code = "TEST-BOUNDED-VECTOR-REJECTION";
          message = "Invalid vector shape";
          span = { Cabol_midnight.Checked_input.filename = filename;
            line_start = 2; col_start = 3; line_end = 2; col_end = 9 } }]);
    } in
    let status = Cabol_midnight_frontend.Frontend_cli.run ~bounded_source
        ~check_source:(fun ~filename:_ ~source:_ ->
          boolean_called := true; Ok (valid_checked ())) ["check"; path] in
    check (status = 2 && !bounded_called)
      "bounded-vector rejection did not reach the CLI";
    check (not !boolean_called)
      "invalid bounded-vector source fell back to Boolean admission")

let version_env_vars = [
  "CABOL_MIDNIGHT_IR_MAJOR";
  "CABOL_MIDNIGHT_IR_MAJOR_VERSION";
  "CABOL_MIDNIGHT_IR_MINOR";
  "CABOL_MIDNIGHT_ZKIR_VERSION";
  "CABOL_MIDNIGHT_ZKIR_VERSION_OVERRIDE";
  "CABOL_MIDNIGHT_LEDGER_VERSION";
  "CABOL_MIDNIGHT_LEDGER_VERSION_OVERRIDE";
]

let with_cleared_version_env action =
  let previous = List.map (fun key -> key, Sys.getenv_opt key) version_env_vars in
  List.iter (fun key -> Unix.putenv key "") version_env_vars;
  Fun.protect ~finally:(fun () ->
    List.iter (fun (key, value) ->
      match value with
      | Some v -> Unix.putenv key v
      | None -> Unix.putenv key "") previous)
    action

let run_capturing ~check_source args =
  let output_path = Filename.temp_file "midnight-frontend-v3-run" ".json" in
  let output_channel = open_out_bin output_path in
  flush stdout;
  let saved_stdout = Unix.dup Unix.stdout in
  let status = Fun.protect ~finally:(fun () ->
    flush stdout;
    Unix.dup2 saved_stdout Unix.stdout;
    Unix.close saved_stdout;
    close_out_noerr output_channel)
    (fun () ->
      Unix.dup2 (Unix.descr_of_out_channel output_channel) Unix.stdout;
      let status = Cabol_midnight_frontend.Frontend_cli.run ~check_source args in
      flush stdout;
      status) in
  let channel = open_in_bin output_path in
  let contents = Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel)) in
  (try Sys.remove output_path with _ -> ());
  status, contents

let contains_substring needle haystack =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0); true
  with Not_found -> false

let test_parse_v3_flags () =
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["check"; "source.cbl"; "--ir-major"; "3";
            "--zkir-version"; "3.1.0"; "--ledger-version"; "9.1.0.1"] with
   | Cabol_midnight_frontend.Frontend_cli.Parsed options ->
       check (options.common.ir_major = Some 3) "check lost --ir-major 3";
       check (options.common.zkir_version = Some "3.1.0") "check lost --zkir-version 3.1.0";
       check (options.common.ledger_version = Some "9.1.0.1") "check lost --ledger-version 9.1.0.1"
   | Cabol_midnight_frontend.Frontend_cli.Error error ->
       fail ("valid v3 check rejected: " ^ error.message)
   | Cabol_midnight_frontend.Frontend_cli.Help _ -> fail "valid v3 check returned help");
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["compile"; "source.cbl"; "-o"; "bundle"; "--ir-major"; "3";
            "--zkir-version"; "3.1.0"; "--ledger-version"; "9.1.0.1"] with
   | Cabol_midnight_frontend.Frontend_cli.Parsed options ->
       check (options.common.ir_major = Some 3) "compile lost --ir-major 3";
       check (options.common.zkir_version = Some "3.1.0") "compile lost --zkir-version 3.1.0";
       check (options.common.ledger_version = Some "9.1.0.1") "compile lost --ledger-version 9.1.0.1"
   | Cabol_midnight_frontend.Frontend_cli.Error error ->
       fail ("valid v3 compile rejected: " ^ error.message)
   | Cabol_midnight_frontend.Frontend_cli.Help _ -> fail "valid v3 compile returned help");
  (match Cabol_midnight_frontend.Frontend_cli.parse
           ["check"; "source.cbl"; "--ir-major"; "4"] with
   | Cabol_midnight_frontend.Frontend_cli.Error _ -> ()
   | _ -> fail "invalid --ir-major 4 was accepted")

let test_run_v3_check_succeeds () =
  with_cleared_version_env (fun () ->
    let path = Filename.temp_file "cabol-midnight-v3-check" ".cbl" in
    Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
      let channel = open_out_bin path in
      output_string channel "source";
      close_out channel;
      let called = ref false in
      let status, output = run_capturing
          ~check_source:(fun ~filename:_ ~source:_ ->
            called := true;
            Ok (valid_checked ()))
          ["check"; path; "--ir-major"; "3"; "--zkir-version"; "3.1.0";
           "--ledger-version"; "9.1.0.1"; "--json"] in
      check (status = 0) "v3 check did not succeed";
      check !called "v3 check did not prepare the contract";
      check (contains_substring "sourceChecked" output)
        "v3 check omitted the source check report"))

let test_run_v3_era_conflict_fail_closed () =
  with_cleared_version_env (fun () ->
    let path = Filename.temp_file "cabol-midnight-v3-conflict" ".cbl" in
    Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
      let channel = open_out_bin path in
      output_string channel "source";
      close_out channel;
      let conflict args =
        let called = ref false in
        let status, output = run_capturing
            ~check_source:(fun ~filename:_ ~source:_ ->
              called := true;
              Ok (valid_checked ()))
            args in
        check (status = 4) "era conflict did not fail closed with status 4";
        check (contains_substring "MIDNIGHT-PRODUCT-ENVIRONMENT" output)
          "era conflict omitted MIDNIGHT-PRODUCT-ENVIRONMENT";
        check (not !called) "era conflict reached source admission" in
      conflict ["check"; path; "--ir-major"; "3"; "--zkir-version"; "2.1.0"; "--json"];
      conflict ["check"; path; "--ir-major"; "2"; "--ledger-version"; "9.1.0.1"; "--json"]))

let () =
  test_parse ();
  test_target_rejected_before_callback ();
  test_selection ();
  test_bundle_does_not_use_source_admission ();
  test_source_callback_receives_file ();
  test_missing_source_path ();
  test_profile_failure_after_typed_admission ();
  test_source_digest_uses_callback_snapshot ();
  test_privacy_rejection_never_falls_back ();
  test_bounded_vector_rejection_never_falls_back ();
  test_parse_v3_flags ();
  test_run_v3_check_succeeds ();
  test_run_v3_era_conflict_fail_closed ();
  print_endline "Midnight frontend CLI: parsing, target gating and callback provenance passed"
