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
  (match Cabol_midnight_frontend.Frontend_cli.parse ["source.cbl"; "--json"] with
   | Cabol_midnight_frontend.Frontend_cli.Parsed options ->
       check (options.command = Cabol_midnight_frontend.Frontend_cli.Direct)
         "bare FILE did not parse as direct midnight";
       check options.common.json "direct --json was lost"
   | _ -> fail "bare FILE direct form rejected");
  (match Cabol_midnight_frontend.Frontend_cli.parse ["--unknown"; "--json"] with
   | Cabol_midnight_frontend.Frontend_cli.Error { json = true; _ } -> ()
   | _ -> fail "JSON output was lost for an unsupported option");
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
  (* midnight_ocaml_env.sh runs bundles under env -i without HOME/XDG_STATE_HOME,
     but Midnight_product_config.load derives a state directory from them even
     for compile (profile-given) runs. Pin a benign HOME so bundle tests do not
     fail closed with ENVIRONMENT before any product work. HOME="" is not
     unset: product_config rejects empty roots as INPUT, so leave /tmp when
     HOME was originally absent. *)
  let previous_home = Sys.getenv_opt "HOME" in
  (match previous_home with
   | Some v when v <> "" -> ()
   | _ -> Unix.putenv "HOME" "/tmp");
  Fun.protect ~finally:(fun () ->
    List.iter (fun (key, value) ->
      match value with
      | Some v -> Unix.putenv key v
      | None -> Unix.putenv key "") previous;
    (match previous_home with
     | Some v when v <> "" -> Unix.putenv "HOME" v
     | _ -> Unix.putenv "HOME" "/tmp"))
    action

let run_capturing ?map_source ?composition_source ~check_source args =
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
      let status = match map_source, composition_source with
        | None, None -> Cabol_midnight_frontend.Frontend_cli.run ~check_source args
        | Some map_source, None ->
            Cabol_midnight_frontend.Frontend_cli.run ~map_source
              ~check_source args
        | None, Some composition_source ->
            Cabol_midnight_frontend.Frontend_cli.run ~composition_source
              ~check_source args
        | Some _, Some _ -> fail "run_capturing: map and composition sources are exclusive"
      in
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

(* N3: end-to-end `--ir-major 3` bundle test through the real CLI route
   (prepare_map ~ir_major:3 + lifecycle with a mock 3.x tool). This exercises
   the same v3 seam the four map suites and the vector suite pin at the
   library level (prepare_map/prepare_map_privacy/prepare_bounded_vector
   ~ir_major:3), but through Frontend_cli.run ["compile"; ...; "--ir-major";
   "3"; ...] down to files on disk: the bundle report plus the emitted v3
   serializer outputs. The checked shape mirrors the AdaBasic map_balance
   fixture (single disclosed insert + readback, Bytes32/Uint64) and goes
   through the shared Map_input / Product_service seam, so it covers the
   Slice 2 family path without linking a language parser in this exe. The
   mock satisfies Toolchain cleanly: --version prints exactly
   "midnight-zkir 3.1.0" (see validate_tool) and
   `compile <bzkir> <prover> <verifier>` exits 0 after writing nonempty
   prover/verifier files (see publish_prepared/record). The generic
   Checked_input boolean path is intentionally not used here: Boolean is
   not a v3 IrType (only Scalar<BLS12-381>/Bytes<32>/... are), so a boolean
   bundle fails v3 serialization with unknown-ir-type. *)
(* Dune runs test binaries with a build directory as cwd (the test's own
   build dir for default test actions, _build/default for custom ones), so
   repo-relative fixtures cannot assume a workspace-root cwd. Anchor them at
   the workspace root instead: honor DUNE_SOURCEROOT when it points at a
   checkout, else walk up from the cwd to the directory containing
   dune-project. *)
let workspace_root () =
  let is_root dir = Sys.file_exists (Filename.concat dir "dune-project") in
  match Sys.getenv_opt "DUNE_SOURCEROOT" with
  | Some dir when is_root dir -> dir
  | _ ->
      let rec walk dir =
        if is_root dir then dir
        else
          let parent = Filename.dirname dir in
          if parent = dir then Sys.getcwd () else walk parent
      in
      walk (Sys.getcwd ())

let repo_path rel =
  if Sys.file_exists rel then rel
  else
    let candidate = Filename.concat (workspace_root ()) rel in
    if Sys.file_exists candidate then candidate
    else Filename.concat (Sys.getcwd ()) rel

let rec remove_rec path =
  (try
     let stat = Unix.lstat path in
     (match stat.Unix.st_kind with
      | Unix.S_DIR ->
          Array.iter
            (fun name ->
              if name <> "." && name <> ".." then
                remove_rec (Filename.concat path name))
            (Sys.readdir path);
          Unix.rmdir path
      | _ -> Sys.remove path)
   with _ -> ())

let read_all path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let valid_map_checked () =
  let module I = Cabol_midnight.Map_input in
  let span = {
    I.filename = "input.abas"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 24;
  } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = {
    I.id = id 0; name = "BALANCES"; value_type = I.Map_bytes32_uint64;
    storage = I.Public_ledger; initial_value = I.Empty_map;
    source_metadata = None; span;
  } in
  let key = {
    I.id = id 1; name = "ACCOUNT_KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let amount = {
    I.id = id 2; name = "NEW_BALANCE"; value_type = I.Uint64;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let read = I.Map_read { map = map.I.id; key = ref_ key; span } in
  let entry = {
    I.id = id 3; name = "UPDATE_BALANCE";
    arguments = [key.I.id; amount.I.id];
    effects = [
      I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ amount; span };
      I.Return_uint64 { value = read; span };
    ];
    result_type = I.Uint64; span;
  } in
  let contract = {
    I.frontend = "test"; name = "MAP-BALANCE"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = [];
    declarations = [map; key; amount]; entries = [entry]; span;
  } in
  match I.check contract with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : I.diagnostic) ->
        d.I.code ^ ": " ^ d.message) diagnostics in
      fail ("test map contract was rejected: " ^ String.concat "; " messages)

let test_compile_ir_major_3_end_to_end_bundle () =
  with_cleared_version_env (fun () ->
    let tmp_dir = Filename.temp_file "midnight-frontend-ir3-bundle" "" in
    Sys.remove tmp_dir;
    Unix.mkdir tmp_dir 0o700;
    Fun.protect ~finally:(fun () -> remove_rec tmp_dir) (fun () ->
      (* Map promotion is opt-in; the family suites set
         CABOL_MIDNIGHT_MAP_READS=1 (AdaBasic/CardaLog globally, Karda via
         with_map_flag). Enable it for this bundle run. *)
      let previous_map = Sys.getenv_opt "CABOL_MIDNIGHT_MAP_READS" in
      Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
      Fun.protect ~finally:(fun () ->
        (match previous_map with
         | Some v -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" v
         | None -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" ""))
        (fun () ->
      (* Fake zkir 3.x tool. *)
      let fake_zkir = Filename.concat tmp_dir "fake_zkir.sh" in
      let script =
        "#!/bin/sh\n\
         if [ \"$1\" = \"--version\" ]; then printf 'midnight-zkir 3.1.0\\n'; exit 0; fi\n\
         if [ \"$1\" != \"compile\" ]; then exit 7; fi\n\
         printf 'midnight:prover-key[v7](ir-source[v3-generic]):mock' > \"$3\"\n\
         printf 'midnight:verifier-key[v4]:mock' > \"$4\"\n\
         exit 0\n"
      in
      let channel = open_out_bin fake_zkir in
      output_string channel script;
      close_out channel;
      Unix.chmod fake_zkir 0o755;
      let digest =
        Digestif.SHA256.(to_hex (digest_string (read_all fake_zkir)))
      in
      (* Toolchain profile: v9/v3 fixture with the mock tool pinned. *)
      let fixture = repo_path "test/midnight_product/fixtures/profile-v9-zkir-v3.json" in
      check (Sys.file_exists fixture) "v9 profile fixture is missing";
      let profile_json = Yojson.Safe.from_string (read_all fixture) in
      let fields = match profile_json with
        | `Assoc fields -> fields
        | _ -> fail "v9 profile fixture is not an object"
      in
      let zkir_obj = match List.assoc_opt "zkir" fields with
        | Some (`Assoc entries) -> entries
        | _ -> fail "v9 profile fixture has no zkir object"
      in
      let zkir' = `Assoc (
        ("path", `String fake_zkir)
        :: ("sha256", `String digest)
        :: List.filter (fun (key, _) -> key <> "path" && key <> "sha256") zkir_obj)
      in
      let profile' = `Assoc (
        ("zkir", zkir')
        :: List.filter (fun (key, _) -> key <> "zkir") fields)
      in
      let profile_path = Filename.concat tmp_dir "profile-v3.json" in
      let out = open_out_bin profile_path in
      output_string out (Yojson.Safe.to_string profile');
      close_out out;
      (* Source input: AdaBasic-shaped map source; the map_source callback
         admits it to the shared Map_input seam (the exe cannot link the
         AdaBasic parser, so the typed check is built from the same
         Bytes32/Uint64 insert shape as map_balance.abas). *)
      let source_path = Filename.concat tmp_dir "input.abas" in
      let source_channel = open_out_bin source_path in
      output_string source_channel "source";
      close_out source_channel;
      let bundle_dir = Filename.concat tmp_dir "bundle" in
      let map_source : Cabol_midnight_frontend.Frontend_cli.map_source = {
        Cabol_midnight_frontend.Frontend_cli.claims_source =
          (fun ~filename:_ ~source:_ -> true);
        check_source = (fun ~filename:_ ~source:_ -> Ok (valid_map_checked ()));
      } in
      let status, output = run_capturing ~map_source
          ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
          ["compile"; source_path; "-o"; bundle_dir;
           "--profile"; profile_path;
           "--ir-major"; "3"; "--zkir-version"; "3.1.0";
           "--ledger-version"; "9.1.0.1"; "--json"]
      in
      check (status = 0) ("v3 compile bundle exited non-zero: " ^ output);
      let report = (try Yojson.Safe.from_string output
        with _ -> fail ("v3 bundle output is not JSON: " ^ output)) in
      let member name = match report with
        | `Assoc fields -> List.assoc_opt name fields
        | _ -> None
      in
      check (member "compileSucceeded" = Some (`Bool true))
        "v3 bundle omitted compileSucceeded true";
      check (member "artifactReady" = Some (`Bool true))
        "v3 bundle omitted artifactReady true";
      (* irMajor rides the bundle manifest on the v3 path (the CLI report
         itself carries compileSucceeded/artifactReady); assert it on disk
         so the --ir-major 3 selection is pinned end to end. The .zkir JSON
         version (major 3, minor 0) rides the manifest serializer
         (ir-source-v3, major 3, minor 0); the binary .bzkir header pins the
         v3-generic envelope plus the minor-0 version byte. *)
      check (contains_substring "\"compileSucceeded\"" output)
        "v3 bundle report omitted compileSucceeded";
      check (contains_substring "\"artifactReady\"" output)
        "v3 bundle report omitted artifactReady";
      let manifest_path = Filename.concat bundle_dir "manifest.json" in
      check (Sys.file_exists manifest_path) "v3 bundle manifest is missing";
      let manifest_json =
        (try Yojson.Safe.from_string (read_all manifest_path)
         with _ -> fail "v3 bundle manifest is not JSON")
      in
      check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "irMajor") = `Int 3)
        "v3 bundle manifest profile omitted irMajor 3";
      check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "ledgerVersion") = `String "9.1.0.1")
        "v3 bundle manifest profile omitted ledger 9.1.0.1";
      check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "era") = `String "V3_ledger9")
        "v3 bundle manifest profile omitted era V3_ledger9";
      check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "serializer" |> member "format") = `String "ir-source-v3")
        "v3 bundle manifest omitted ir-source-v3 serializer format";
      check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "serializer" |> member "major") = `Int 3)
        "v3 bundle manifest serializer omitted major 3";
      let zkir_dir = Filename.concat bundle_dir "zkir" in
      check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
        "v3 bundle zkir directory is missing";
      let bzkirs = Sys.readdir zkir_dir |> Array.to_list
        |> List.filter (fun name -> Filename.check_suffix name ".bzkir")
      in
      check (bzkirs <> []) "v3 bundle emitted no .bzkir files";
      List.iter (fun name ->
        let bytes = read_all (Filename.concat zkir_dir name) in
        let header = "midnight:ir-source[v3-generic]:" in
        check (String.length bytes > String.length header
               && String.sub bytes 0 (String.length header) = header)
          ("v3 bundle bzkir lacks v3-generic header: " ^ name);
        check (bytes.[String.length header] = '\x00')
          ("v3 bundle bzkir lacks minor-0 version byte: " ^ name))
        bzkirs;
      (* Discriminating negative: --ir-major 2 against the v3 profile must
         fail closed, proving the CLI flag is checked against the resolved
         toolchain profile rather than merely echoed into the report. *)
      let bundle_dir_mismatch = Filename.concat tmp_dir "bundle-mismatch" in
      let mismatch_status, mismatch_output = run_capturing ~map_source
          ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
          ["compile"; source_path; "-o"; bundle_dir_mismatch;
           "--profile"; profile_path;
           "--ir-major"; "2"; "--json"]
      in
      check (mismatch_status <> 0)
        "ir-major 2 against v3 profile unexpectedly succeeded";
      check (mismatch_status = 4
             && contains_substring "MIDNIGHT-PRODUCT-ENVIRONMENT" mismatch_output)
        "ir-major mismatch did not fail closed with MIDNIGHT-PRODUCT-ENVIRONMENT")))

(* Map<Bytes<32>, Field> single disclosed insert returning Unit, through the
   shared Map_input seam (mirrors MAP-DATA-INSERT). *)
let valid_field_map_checked () =
  let module I = Cabol_midnight.Map_input in
  let span = {
    I.filename = "input.cbl"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 24;
  } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = {
    I.id = id 0; name = "REGISTRY"; value_type = I.Map_bytes32_field;
    storage = I.Public_ledger; initial_value = I.Empty_map;
    source_metadata = None; span;
  } in
  let key = {
    I.id = id 1; name = "ACCOUNT_KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let payload = {
    I.id = id 2; name = "PAYLOAD"; value_type = I.Field;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let entry = {
    I.id = id 3; name = "UPDATE_REGISTRY";
    arguments = [key.I.id; payload.I.id];
    effects = [
      I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ payload; span };
    ];
    result_type = I.Unit; span;
  } in
  let contract = {
    I.frontend = "test"; name = "FIELD-REGISTRY"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = [];
    declarations = [map; key; payload]; entries = [entry]; span;
  } in
  match I.check contract with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : I.diagnostic) ->
        d.I.code ^ ": " ^ d.message) diagnostics in
      fail ("test field map contract was rejected: " ^ String.concat "; " messages)

(* Single-cell Map<Bytes<32>, Uint<64>> with all three C1 shapes on one cell:
   standalone disclosed insert (insert-unit), disclosed insert followed by a
   same-key read (insert-present-read), and a bare present read. *)
let valid_uint64_multi_entry_map_checked () =
  let module I = Cabol_midnight.Map_input in
  let span = {
    I.filename = "input.abas"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 24;
  } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = {
    I.id = id 0; name = "BALANCES"; value_type = I.Map_bytes32_uint64;
    storage = I.Public_ledger; initial_value = I.Empty_map;
    source_metadata = None; span;
  } in
  let key = {
    I.id = id 1; name = "ACCOUNT_KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let amount = {
    I.id = id 2; name = "NEW_BALANCE"; value_type = I.Uint64;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let read = I.Map_read { map = map.I.id; key = ref_ key; span } in
  let update_balance = {
    I.id = id 3; name = "UPDATE_BALANCE";
    arguments = [key.I.id; amount.I.id];
    effects = [
      I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ amount; span };
      I.Exit_circuit { span };
    ];
    result_type = I.Unit; span;
  } in
  let insert_and_read = {
    I.id = id 4; name = "INSERT_AND_READ";
    arguments = [key.I.id; amount.I.id];
    effects = [
      I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ amount; span };
      I.Return_uint64 { value = read; span };
    ];
    result_type = I.Uint64; span;
  } in
  let read_balance = {
    I.id = id 5; name = "READ_BALANCE";
    arguments = [key.I.id];
    effects = [ I.Return_uint64 { value = read; span } ];
    result_type = I.Uint64; span;
  } in
  let contract = {
    I.frontend = "test"; name = "MAP-BALANCE-MULTI"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = [];
    declarations = [map; key; amount];
    entries = [update_balance; insert_and_read; read_balance]; span;
  } in
  match I.check contract with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : I.diagnostic) ->
        d.I.code ^ ": " ^ d.message) diagnostics in
      fail ("test multi-entry map contract was rejected: " ^ String.concat "; " messages)

(* Shared v3 bundle-compile driver for checked map contracts: mock 3.x tool,
   v9 profile fixture, --ir-major 3, then the common bundle assertions. The
   continuation receives the bundle directory and parsed manifest.json. *)
let with_v3_map_bundle checked label f =
  with_cleared_version_env (fun () ->
    let tmp_dir = Filename.temp_file ("midnight-frontend-" ^ label) "" in
    Sys.remove tmp_dir;
    Unix.mkdir tmp_dir 0o700;
    Fun.protect ~finally:(fun () -> remove_rec tmp_dir) (fun () ->
      let previous_map = Sys.getenv_opt "CABOL_MIDNIGHT_MAP_READS" in
      Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
      Fun.protect ~finally:(fun () ->
        (match previous_map with
         | Some v -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" v
         | None -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" ""))
        (fun () ->
          let fake_zkir = Filename.concat tmp_dir "fake_zkir.sh" in
          let script =
            "#!/bin/sh\n\
             if [ \"$1\" = \"--version\" ]; then printf 'midnight-zkir 3.1.0\\n'; exit 0; fi\n\
             if [ \"$1\" != \"compile\" ]; then exit 7; fi\n\
             printf 'midnight:prover-key[v7](ir-source[v3-generic]):mock' > \"$3\"\n\
             printf 'midnight:verifier-key[v4]:mock' > \"$4\"\n\
             exit 0\n"
          in
          let channel = open_out_bin fake_zkir in
          output_string channel script;
          close_out channel;
          Unix.chmod fake_zkir 0o755;
          let digest =
            Digestif.SHA256.(to_hex (digest_string (read_all fake_zkir)))
          in
          let fixture = repo_path "test/midnight_product/fixtures/profile-v9-zkir-v3.json" in
          check (Sys.file_exists fixture) "v9 profile fixture is missing";
          let profile_json = Yojson.Safe.from_string (read_all fixture) in
          let fields = match profile_json with
            | `Assoc fields -> fields
            | _ -> fail "v9 profile fixture is not an object"
          in
          let zkir_obj = match List.assoc_opt "zkir" fields with
            | Some (`Assoc entries) -> entries
            | _ -> fail "v9 profile fixture has no zkir object"
          in
          let zkir' = `Assoc (
            ("path", `String fake_zkir)
            :: ("sha256", `String digest)
            :: List.filter (fun (key, _) -> key <> "path" && key <> "sha256") zkir_obj)
          in
          let profile' = `Assoc (
            ("zkir", zkir')
            :: List.filter (fun (key, _) -> key <> "zkir") fields)
          in
          let profile_path = Filename.concat tmp_dir "profile-v3.json" in
          let out = open_out_bin profile_path in
          output_string out (Yojson.Safe.to_string profile');
          close_out out;
          let source_path = Filename.concat tmp_dir "input.src" in
          let source_channel = open_out_bin source_path in
          output_string source_channel "source";
          close_out source_channel;
          let bundle_dir = Filename.concat tmp_dir "bundle" in
          let map_source : Cabol_midnight_frontend.Frontend_cli.map_source = {
            Cabol_midnight_frontend.Frontend_cli.claims_source =
              (fun ~filename:_ ~source:_ -> true);
            check_source = (fun ~filename:_ ~source:_ -> Ok checked);
          } in
          let status, output = run_capturing ~map_source
              ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
              ["compile"; source_path; "-o"; bundle_dir;
               "--profile"; profile_path;
               "--ir-major"; "3"; "--zkir-version"; "3.1.0";
               "--ledger-version"; "9.1.0.1"; "--json"]
          in
          check (status = 0) (label ^ " bundle exited non-zero: " ^ output);
          let report = (try Yojson.Safe.from_string output
            with _ -> fail (label ^ " bundle output is not JSON: " ^ output)) in
          let member name = match report with
            | `Assoc fields -> List.assoc_opt name fields
            | _ -> None
          in
          check (member "compileSucceeded" = Some (`Bool true))
            (label ^ " bundle omitted compileSucceeded true");
          check (member "artifactReady" = Some (`Bool true))
            (label ^ " bundle omitted artifactReady true");
          let manifest_path = Filename.concat bundle_dir "manifest.json" in
          check (Sys.file_exists manifest_path)
            (label ^ " bundle manifest is missing");
          let manifest_json =
            (try Yojson.Safe.from_string (read_all manifest_path)
             with _ -> fail (label ^ " bundle manifest is not JSON"))
          in
          check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "irMajor") = `Int 3)
            (label ^ " bundle manifest profile omitted irMajor 3");
          let zkir_dir = Filename.concat bundle_dir "zkir" in
          check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
            (label ^ " bundle zkir directory is missing");
          let bzkirs = Sys.readdir zkir_dir |> Array.to_list
            |> List.filter (fun name -> Filename.check_suffix name ".bzkir")
          in
          check (bzkirs <> []) (label ^ " bundle emitted no .bzkir files");
          List.iter (fun name ->
            let bytes = read_all (Filename.concat zkir_dir name) in
            check (String.length bytes > 0)
              (label ^ " bundle bzkir is empty: " ^ name))
            bzkirs;
          f bundle_dir manifest_json)))

let manifest_capability manifest_json =
  let open Yojson.Safe.Util in
  let cap = manifest_json |> member "mapCapability" in
  let id = cap |> member "id" |> to_string in
  let circuits = cap |> member "circuits" |> to_list
    |> List.map (fun row ->
      (row |> member "compactName" |> to_string, row |> member "queryShape" |> to_string))
  in
  (id, circuits)

let assert_abi_entry_args bundle_dir label entry_name sample_args =
  let abi_path = Filename.concat bundle_dir "contract.midnight-abi.json" in
  check (Sys.file_exists abi_path) (label ^ " emitted ABI is missing");
  let abi = Yojson.Safe.from_file abi_path in
  match Midnight_product_values.encode_arguments ~abi ~entrypoint:entry_name
          (Midnight_product_values.Text sample_args) with
  | Ok _ -> ()
  | Error e ->
      fail (label ^ " entry " ^ entry_name
            ^ " arguments refused by Midnight_product_values.encode_arguments: "
            ^ e.message)

let test_compile_field_map_end_to_end_bundle () =
  with_v3_map_bundle (valid_field_map_checked ()) "field-map"
    (fun bundle_dir manifest_json ->
      let id, circuits = manifest_capability manifest_json in
      check (id = "c1-map-bytes32-field-v1")
        "field bundle manifest mapCapability id changed";
      check (circuits = [("update_registry", "insert-unit")])
        "field bundle manifest mapCapability circuits changed";
      assert_abi_entry_args bundle_dir "field-map" "update_registry"
        ["hex:" ^ String.make 64 '0'; "42"])

let test_compile_multi_entry_map_end_to_end_bundle () =
  with_v3_map_bundle (valid_uint64_multi_entry_map_checked ()) "multi-entry-map"
    (fun bundle_dir manifest_json ->
      let id, circuits = manifest_capability manifest_json in
      check (id = "c1-map-bytes32-uint64-v1")
        "multi-entry bundle manifest mapCapability id changed";
      check (List.sort compare circuits = List.sort compare
               [("update_balance", "insert-unit");
                ("insert_and_read", "insert-present-read");
                ("read_balance", "present-read")])
        "multi-entry bundle manifest mapCapability circuits changed";
      assert_abi_entry_args bundle_dir "multi-entry-map" "update_balance"
        ["hex:" ^ String.make 64 'a'; "17"];
      assert_abi_entry_args bundle_dir "multi-entry-map" "insert_and_read"
        ["hex:" ^ String.make 64 'b'; "18"];
      assert_abi_entry_args bundle_dir "multi-entry-map" "read_balance"
        ["hex:" ^ String.make 64 'c'])

(* Worker 2F: multi-entry Map<Bytes<32>, Field> on one cell (REGISTRY-MULTI):
   standalone disclosed insert returning Unit (insert-unit), disclosed insert
   followed by a same-key present read returning Field (insert-present-read),
   and a bare present read returning Field (present-read). *)
let valid_field_multi_entry_map_checked () =
  let module I = Cabol_midnight.Map_input in
  let span = {
    I.filename = "input.cbl"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 24;
  } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = {
    I.id = id 0; name = "REGISTRY"; value_type = I.Map_bytes32_field;
    storage = I.Public_ledger; initial_value = I.Empty_map;
    source_metadata = None; span;
  } in
  let key = {
    I.id = id 1; name = "ACCOUNT_KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let payload = {
    I.id = id 2; name = "PAYLOAD"; value_type = I.Field;
    storage = I.Public_argument; initial_value = I.No_initial_value;
    source_metadata = None; span;
  } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let read = I.Map_read { map = map.I.id; key = ref_ key; span } in
  let update_registry = {
    I.id = id 3; name = "UPDATE-REGISTRY";
    arguments = [key.I.id; payload.I.id];
    effects = [
      I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ payload; span };
    ];
    result_type = I.Unit; span;
  } in
  let insert_and_read_registry = {
    I.id = id 4; name = "INSERT-AND-READ-REGISTRY";
    arguments = [key.I.id; payload.I.id];
    effects = [
      I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ payload; span };
      I.Return_field { value = read; span };
    ];
    result_type = I.Field; span;
  } in
  let read_registry = {
    I.id = id 5; name = "READ-REGISTRY";
    arguments = [key.I.id];
    effects = [ I.Return_field { value = read; span } ];
    result_type = I.Field; span;
  } in
  let contract = {
    I.frontend = "test"; name = "REGISTRY-MULTI"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = [];
    declarations = [map; key; payload];
    entries = [update_registry; insert_and_read_registry; read_registry]; span;
  } in
  match I.check contract with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : I.diagnostic) ->
        d.I.code ^ ": " ^ d.message) diagnostics in
      fail ("test field multi-entry map contract was rejected: "
        ^ String.concat "; " messages)

(* Concise ZKIR v2 bundle driver for checked map contracts: mock 2.x tool,
   default v8 (preprod) profile fixture, --ir-major 2. Mirrors
   with_v3_map_bundle minus the v3-only manifest/profile assertions. *)
let with_v2_map_bundle checked label f =
  with_cleared_version_env (fun () ->
    let tmp_dir = Filename.temp_file ("midnight-frontend-" ^ label) "" in
    Sys.remove tmp_dir;
    Unix.mkdir tmp_dir 0o700;
    Fun.protect ~finally:(fun () -> remove_rec tmp_dir) (fun () ->
      let previous_map = Sys.getenv_opt "CABOL_MIDNIGHT_MAP_READS" in
      Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
      Fun.protect ~finally:(fun () ->
        (match previous_map with
         | Some v -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" v
         | None -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" ""))
        (fun () ->
          let fake_zkir = Filename.concat tmp_dir "fake_zkir.sh" in
          let script =
            "#!/bin/sh\n\
             if [ \"$1\" = \"--version\" ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n\
             if [ \"$1\" != \"compile\" ]; then exit 7; fi\n\
             printf 'midnight:prover-key[v7](ir-source[v2]):mock' > \"$3\"\n\
             printf 'midnight:verifier-key[v6]:mock' > \"$4\"\n\
             exit 0\n"
          in
          let channel = open_out_bin fake_zkir in
          output_string channel script;
          close_out channel;
          Unix.chmod fake_zkir 0o755;
          let digest =
            Digestif.SHA256.(to_hex (digest_string (read_all fake_zkir)))
          in
          let fixture = repo_path "test/midnight_product/fixtures/profile-preprod-v1.json" in
          check (Sys.file_exists fixture) "v8 preprod profile fixture is missing";
          let profile_json = Yojson.Safe.from_string (read_all fixture) in
          let fields = match profile_json with
            | `Assoc fields -> fields
            | _ -> fail "v8 profile fixture is not an object"
          in
          let zkir_obj = match List.assoc_opt "zkir" fields with
            | Some (`Assoc entries) -> entries
            | _ -> fail "v8 profile fixture has no zkir object"
          in
          let zkir' = `Assoc (
            ("path", `String fake_zkir)
            :: ("sha256", `String digest)
            :: List.filter (fun (key, _) -> key <> "path" && key <> "sha256") zkir_obj)
          in
          let profile' = `Assoc (
            ("zkir", zkir')
            :: List.filter (fun (key, _) -> key <> "zkir") fields)
          in
          let profile_path = Filename.concat tmp_dir "profile-v8.json" in
          let out = open_out_bin profile_path in
          output_string out (Yojson.Safe.to_string profile');
          close_out out;
          let source_path = Filename.concat tmp_dir "input.src" in
          let source_channel = open_out_bin source_path in
          output_string source_channel "source";
          close_out source_channel;
          let bundle_dir = Filename.concat tmp_dir "bundle" in
          let map_source : Cabol_midnight_frontend.Frontend_cli.map_source = {
            Cabol_midnight_frontend.Frontend_cli.claims_source =
              (fun ~filename:_ ~source:_ -> true);
            check_source = (fun ~filename:_ ~source:_ -> Ok checked);
          } in
          let status, output = run_capturing ~map_source
              ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
              ["compile"; source_path; "-o"; bundle_dir;
               "--profile"; profile_path;
               "--ir-major"; "2"; "--json"]
          in
          check (status = 0) (label ^ " v2 bundle exited non-zero: " ^ output);
          let report = (try Yojson.Safe.from_string output
            with _ -> fail (label ^ " v2 bundle output is not JSON: " ^ output)) in
          let member name = match report with
            | `Assoc fields -> List.assoc_opt name fields
            | _ -> None
          in
          check (member "compileSucceeded" = Some (`Bool true))
            (label ^ " v2 bundle omitted compileSucceeded true");
          check (member "artifactReady" = Some (`Bool true))
            (label ^ " v2 bundle omitted artifactReady true");
          let manifest_path = Filename.concat bundle_dir "manifest.json" in
          check (Sys.file_exists manifest_path)
            (label ^ " v2 bundle manifest is missing");
          let manifest_json =
            (try Yojson.Safe.from_string (read_all manifest_path)
             with _ -> fail (label ^ " v2 bundle manifest is not JSON"))
          in
          check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "serializer" |> member "format") = `String "ir-source-v2")
            (label ^ " v2 bundle manifest omitted ir-source-v2 serializer format");
          check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "serializer" |> member "major") = `Int 2)
            (label ^ " v2 bundle manifest serializer omitted major 2");
          let zkir_dir = Filename.concat bundle_dir "zkir" in
          check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
            (label ^ " v2 bundle zkir directory is missing");
          let bzkirs = Sys.readdir zkir_dir |> Array.to_list
            |> List.filter (fun name -> Filename.check_suffix name ".bzkir")
          in
          check (bzkirs <> []) (label ^ " v2 bundle emitted no .bzkir files");
          List.iter (fun name ->
            let bytes = read_all (Filename.concat zkir_dir name) in
            check (String.length bytes > 0)
              (label ^ " v2 bundle bzkir is empty: " ^ name))
            bzkirs;
          f bundle_dir manifest_json)))

let manifest_field_capability manifest_json =
  let open Yojson.Safe.Util in
  let cap = manifest_json |> member "mapCapability" in
  let id = cap |> member "id" |> to_string in
  let value_width = cap |> member "valueWidth" |> to_int in
  let circuits = cap |> member "circuits" |> to_list
    |> List.map (fun row ->
      (row |> member "compactName" |> to_string, row |> member "queryShape" |> to_string))
  in
  (id, value_width, circuits)

let assert_field_multi_capability label manifest_json =
  let id, value_width, circuits = manifest_field_capability manifest_json in
  check (id = "c1-map-bytes32-field-v1")
    (label ^ " bundle manifest mapCapability id changed");
  check (value_width = 32)
    (label ^ " bundle manifest mapCapability valueWidth changed");
  check (List.sort compare circuits = List.sort compare
           [("update_registry", "insert-unit");
            ("insert_and_read_registry", "insert-present-read");
            ("read_registry", "present-read")])
    (label ^ " bundle manifest mapCapability circuits changed")

let assert_field_multi_bzkirs label bundle_dir =
  let zkir_dir = Filename.concat bundle_dir "zkir" in
  check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
    (label ^ " bundle zkir directory is missing");
  List.iter (fun name ->
    let path = Filename.concat zkir_dir (name ^ ".bzkir") in
    check (Sys.file_exists path) (label ^ " bundle bzkir missing: " ^ name);
    let bytes = read_all path in
    check (String.length bytes > 0) (label ^ " bundle bzkir is empty: " ^ name))
    ["update_registry"; "insert_and_read_registry"; "read_registry"]

let assert_field_multi_abi_args label bundle_dir =
  let abi_path = Filename.concat bundle_dir "contract.midnight-abi.json" in
  check (Sys.file_exists abi_path) (label ^ " emitted ABI is missing");
  let abi = Yojson.Safe.from_file abi_path in
  let key = "hex:" ^ String.make 64 'a' in
  let maximum = Cabol_midnight.Field_policy.maximum_value in
  let modulus = Cabol_midnight.Field_policy.modulus in
  let expect_ok entry args =
    match Midnight_product_values.encode_arguments ~abi ~entrypoint:entry
            (Midnight_product_values.Text args) with
    | Ok _ -> ()
    | Error e -> fail (label ^ " entry " ^ entry
        ^ " arguments refused by Midnight_product_values.encode_arguments: " ^ e.message)
  in
  let expect_err entry args =
    match Midnight_product_values.encode_arguments ~abi ~entrypoint:entry
            (Midnight_product_values.Text args) with
    | Error _ -> ()
    | Ok _ -> fail (label ^ " entry " ^ entry ^ " accepted out-of-range Field value")
  in
  expect_ok "update_registry" [key; "42"];
  expect_ok "update_registry" [key; maximum];
  expect_err "update_registry" [key; modulus];
  expect_ok "insert_and_read_registry" [key; "17"];
  expect_ok "insert_and_read_registry" [key; maximum];
  expect_err "insert_and_read_registry" [key; modulus];
  expect_ok "read_registry" [key]

let read_process_channel channel =
  let buffer = Buffer.create 1024 in
  (try while true do Buffer.add_channel buffer channel 4096 done
   with End_of_file -> ());
  Buffer.contents buffer

(* Node.js runtime check of the ACTUAL emitted bundle files: derives the
   c1-map-bytes32-field-v1 capability from contract.midnight-abi.json plus
   the emitted execution graph (contract.midnight-exec.json), matches it
   against manifest.json, loads the ABI with the map opt-in, resolves all
   three entrypoints, and exercises encodeValue/encodeMapEntries. The JS
   imports use only the zero-dependency runtime/midnight/*.mjs modules. *)
let run_node_field_capability_check label bundle_dir =
  let abi_path = Filename.concat bundle_dir "contract.midnight-abi.json" in
  let manifest_path = Filename.concat bundle_dir "manifest.json" in
  let exec_path = Filename.concat bundle_dir "contract.midnight-exec.json" in
  List.iter (fun path ->
    check (Sys.file_exists path) (label ^ " bundle file is missing: " ^ path))
    [abi_path; manifest_path; exec_path];
  if Sys.command "command -v node >/dev/null 2>&1" <> 0 then
    fail (label ^ " node is not available for JS runtime verification");
  let absolutize path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path
  in
  let url rel =
    let abs = absolutize (repo_path rel) in
    check (Sys.file_exists abs) (label ^ " runtime module is missing: " ^ rel);
    "file://" ^ abs
  in
  let abi_url = url "runtime/midnight/abi.mjs"
  and mapcap_url = url "runtime/midnight/map-capability.mjs"
  and values_url = url "runtime/midnight/values.mjs" in
  let script = Printf.sprintf {|
import { readFile } from 'node:fs/promises';
import { deriveMapCapability, assertManifestCapability, encodeMapEntries } from '%s';
import { loadAbi, resolveEntry } from '%s';
import { encodeValue } from '%s';
const abiPath = process.env.CABOL_ABI_PATH;
const manifestPath = process.env.CABOL_MANIFEST_PATH;
const execPath = process.env.CABOL_EXEC_PATH;
const abiJson = JSON.parse(await readFile(abiPath, 'utf8'));
const manifest = JSON.parse(await readFile(manifestPath, 'utf8'));
const execJson = JSON.parse(await readFile(execPath, 'utf8'));
const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
const expected = { id: 'c1-map-bytes32-field-v1', cell: 0, keyWidth: 32, valueWidth: 32, circuits: [
  { compactName: 'update_registry', queryShape: 'insert-unit' },
  { compactName: 'insert_and_read_registry', queryShape: 'insert-present-read' },
  { compactName: 'read_registry', queryShape: 'present-read' } ] };
if (JSON.stringify(capability) !== JSON.stringify(expected)) {
  console.error('CAPABILITY_MISMATCH got=' + JSON.stringify(capability));
  process.exit(1);
}
if (assertManifestCapability({ manifest, capability }) !== true) {
  console.error('MANIFEST_MISMATCH');
  process.exit(1);
}
const loaded = await loadAbi({ path: abiPath,
  env: { ...process.env, CABOL_MIDNIGHT_MAP_READS: '1' }, mapCapability: capability });
for (const name of ['update_registry', 'insert_and_read_registry', 'read_registry']) {
  resolveEntry({ abi: loaded, name });
}
const maxField = 52435875175126190479447740508185965837690552500527637822603658699938581184512n;
const readEntry = resolveEntry({ abi: loaded, name: 'read_registry' });
const outRead = encodeValue({ type: readEntry, value: maxField });
if (!outRead || outRead.kind !== 'field' || outRead.decimal !== maxField.toString()) {
  console.error('ENCODE_READ_MISMATCH ' + JSON.stringify(outRead));
  process.exit(1);
}
const insertReadEntry = resolveEntry({ abi: loaded, name: 'insert_and_read_registry' });
const outInsertRead = encodeValue({ type: insertReadEntry, value: 42n });
if (!outInsertRead || outInsertRead.kind !== 'field' || outInsertRead.decimal !== '42') {
  console.error('ENCODE_INSERT_READ_MISMATCH ' + JSON.stringify(outInsertRead));
  process.exit(1);
}
const keyA = new Uint8Array(32).fill(7);
const keyB = new Uint8Array(32).fill(9);
const maps = encodeMapEntries({ accessor: [[keyA, maxField], [keyB, 42n]], valueCompactType: 'Field' });
if (!maps || maps.kind !== 'map' || !Array.isArray(maps.entries) || maps.entries.length !== 2) {
  console.error('MAP_ENTRIES_MISMATCH ' + JSON.stringify(maps));
  process.exit(1);
}
for (const row of maps.entries) {
  if (!row || !row.key || row.key.kind !== 'bytes' || typeof row.key.hex !== 'string' || row.key.hex.length !== 64) {
    console.error('MAP_KEY_MISMATCH ' + JSON.stringify(row));
    process.exit(1);
  }
  if (!row.value || row.value.kind !== 'field' || typeof row.value.decimal !== 'string') {
    console.error('MAP_VALUE_MISMATCH ' + JSON.stringify(row));
    process.exit(1);
  }
}
console.log(JSON.stringify({ ok: true }));
|} mapcap_url abi_url values_url in
  let strip prefix s =
    let n = String.length prefix in
    String.length s < n || String.sub s 0 n <> prefix
  in
  let env =
    let current = Array.to_list (Unix.environment ()) in
    let filtered = List.filter (fun s ->
      strip "CABOL_ABI_PATH=" s && strip "CABOL_MANIFEST_PATH=" s
      && strip "CABOL_EXEC_PATH=" s) current in
    Array.of_list (filtered @ [
      "CABOL_ABI_PATH=" ^ abi_path;
      "CABOL_MANIFEST_PATH=" ^ manifest_path;
      "CABOL_EXEC_PATH=" ^ exec_path ])
  in
  let stdout_c, stdin_c, stderr_c =
    Unix.open_process_full "node --input-type=module -" env
  in
  output_string stdin_c script;
  flush stdin_c;
  close_out stdin_c;
  let output = read_process_channel stdout_c in
  let errors = read_process_channel stderr_c in
  let status = Unix.close_process_full (stdout_c, stdin_c, stderr_c) in
  (match status with
   | Unix.WEXITED 0 -> ()
   | Unix.WEXITED n ->
       fail (label ^ " node check exited " ^ string_of_int n ^ ": " ^ errors)
   | Unix.WSIGNALED n ->
       fail (label ^ " node check signaled " ^ string_of_int n ^ ": " ^ errors)
   | Unix.WSTOPPED n ->
       fail (label ^ " node check stopped " ^ string_of_int n ^ ": " ^ errors));
  check (contains_substring "\"ok\":true" output)
    (label ^ " node check omitted ok:true: " ^ output ^ errors)

let test_compile_multi_entry_field_map_end_to_end_bundle () =
  with_v3_map_bundle (valid_field_multi_entry_map_checked ()) "field-multi"
    (fun bundle_dir manifest_json ->
      assert_field_multi_capability "field-multi-v3" manifest_json;
      assert_field_multi_bzkirs "field-multi-v3" bundle_dir;
      assert_field_multi_abi_args "field-multi-v3" bundle_dir;
      run_node_field_capability_check "field-multi-v3" bundle_dir);
  with_v2_map_bundle (valid_field_multi_entry_map_checked ()) "field-multi-v2"
    (fun bundle_dir manifest_json ->
      assert_field_multi_capability "field-multi-v2" manifest_json;
      assert_field_multi_bzkirs "field-multi-v2" bundle_dir;
      assert_field_multi_abi_args "field-multi-v2" bundle_dir;
      run_node_field_capability_check "field-multi-v2" bundle_dir)

(* Witness-guarded Map<Bytes<32>, Field> composition on one cell
   (REGISTRY). Guarded entry 1 is a disclosed insert + same-key present read
   returning Field (guarded-insert-present-read) behind the enrolled
   GET-LOCAL-WITNESS + bboard:pk: persistent-hash + key-equality guard.
   Helpers 2/3 are the unguarded C1 insert-unit / present-read shapes on the
   same cell, so the bundle capability is c3-map-guarded-bytes32-field-v1
   with mixed guarded + helper queryShapes. *)
let valid_guarded_field_map_checked () =
  let module M = Cabol_midnight.Map_input in
  let module P = Cabol_midnight.Privacy_input in
  let map_span = {
    M.filename = "input.cbl"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 24;
  } in
  let priv_span = {
    P.filename = "input.cbl"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 24;
  } in
  let map_id ordinal = { M.frontend = "test"; ordinal } in
  let priv_id ordinal = { P.frontend = "test"; ordinal } in
  let map = {
    M.id = map_id 0; name = "REGISTRY"; value_type = M.Map_bytes32_field;
    storage = M.Public_ledger; initial_value = M.Empty_map;
    source_metadata = None; span = map_span;
  } in
  let key = {
    M.id = map_id 1; name = "ACCOUNT_KEY"; value_type = M.Bytes32;
    storage = M.Public_argument; initial_value = M.No_initial_value;
    source_metadata = None; span = map_span;
  } in
  let payload = {
    M.id = map_id 2; name = "PAYLOAD"; value_type = M.Field;
    storage = M.Public_argument; initial_value = M.No_initial_value;
    source_metadata = None; span = map_span;
  } in
  let map_ref (d : M.declaration) = M.Reference (d.M.id, map_span) in
  let map_read = M.Map_read { map = map.M.id; key = map_ref key; span = map_span } in
  let guarded_write_and_read = {
    M.id = map_id 3; name = "GUARDED-WRITE-AND-READ";
    arguments = [key.M.id; payload.M.id];
    effects = [
      M.Insert_disclosed { map = map.M.id; key = map_ref key; value = map_ref payload; span = map_span };
      M.Return_field { value = map_read; span = map_span };
    ];
    result_type = M.Field; span = map_span;
  } in
  let update_registry = {
    M.id = map_id 4; name = "UPDATE-REGISTRY";
    arguments = [key.M.id; payload.M.id];
    effects = [
      M.Insert_disclosed { map = map.M.id; key = map_ref key; value = map_ref payload; span = map_span };
    ];
    result_type = M.Unit; span = map_span;
  } in
  let read_registry = {
    M.id = map_id 5; name = "READ-REGISTRY";
    arguments = [key.M.id];
    effects = [ M.Return_field { value = map_read; span = map_span } ];
    result_type = M.Field; span = map_span;
  } in
  let map_contract = {
    M.frontend = "test"; name = "GUARDED-FIELD-MULTI"; target = M.Midnight_zkir_v1;
    map = map.M.id; additional_maps = [];
    declarations = [map; key; payload];
    entries = [guarded_write_and_read; update_registry; read_registry]; span = map_span;
  } in
  let domain = {
    P.id = priv_id 7; name = "DOMAIN-SEPARATOR";
    value_type = P.Bytes { width = 10; policy = P.Exact };
    storage = P.Local; initial_value = P.Bytes_lit "bboard:pk:"; span = priv_span;
  } in
  let secret = {
    P.id = priv_id 8; name = "SECRET-KEY";
    value_type = P.Bytes { width = 32; policy = P.Exact };
    storage = P.Witness; initial_value = P.Absent; span = priv_span;
  } in
  let derived = {
    P.id = priv_id 9; name = "DERIVED-KEY";
    value_type = P.Bytes { width = 32; policy = P.Exact };
    storage = P.Local; initial_value = P.Absent; span = priv_span;
  } in
  let priv_key = {
    P.id = priv_id 1; name = "ACCOUNT_KEY";
    value_type = P.Bytes { width = 32; policy = P.Exact };
    storage = P.Public_argument; initial_value = P.Absent; span = priv_span;
  } in
  let priv_ref id = P.Reference (id, priv_span) in
  let guard_entry = {
    P.id = priv_id 3; name = "GUARDED-WRITE-AND-READ";
    arguments = [priv_key.P.id];
    effects = [
      P.Fetch_witness { callback = "GET-LOCAL-WITNESS"; target = secret.P.id; span = priv_span };
      P.Assign_local { target = derived.P.id;
        value = P.Hash { args = [priv_ref domain.P.id; priv_ref secret.P.id]; span = priv_span };
        span = priv_span };
      P.If { condition = P.Not (P.Equal (priv_ref derived.P.id, priv_ref priv_key.P.id, priv_span), priv_span);
        then_body = [ P.Reject { code = "MAP-AUTH-001"; message = "NOT THE ACCOUNT OWNER"; span = priv_span } ];
        else_body = []; span = priv_span };
    ];
    result_type = P.Unit; span = priv_span;
  } in
  let privacy_contract = {
    P.frontend = "test"; name = "GUARDED-FIELD-MULTI"; target = P.Midnight_zkir_v1;
    declarations = [domain; secret; derived; priv_key];
    entries = [guard_entry]; span = priv_span;
  } in
  match Cabol_midnight.Map_privacy_input.check { privacy = privacy_contract; map = map_contract } with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : Cabol_midnight.Map_privacy_input.diagnostic) ->
        d.Cabol_midnight.Map_privacy_input.code ^ ": " ^ d.Cabol_midnight.Map_privacy_input.message) diagnostics in
      fail ("test guarded field map contract was rejected: " ^ String.concat "; " messages)

(* Composition bundle drivers: same mock-tool/profile shape as the map
   drivers, but through Frontend_cli.run ~composition_source so the witness
   prelude (GET-LOCAL-WITNESS + bboard:pk: persistent-hash + key guard)
   rides the product route. *)
let with_v3_composition_bundle checked label f =
  with_cleared_version_env (fun () ->
    let tmp_dir = Filename.temp_file ("midnight-frontend-" ^ label) "" in
    Sys.remove tmp_dir;
    Unix.mkdir tmp_dir 0o700;
    Fun.protect ~finally:(fun () -> remove_rec tmp_dir) (fun () ->
      let previous_map = Sys.getenv_opt "CABOL_MIDNIGHT_MAP_READS" in
      Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
      Fun.protect ~finally:(fun () ->
        (match previous_map with
         | Some v -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" v
         | None -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" ""))
        (fun () ->
          let fake_zkir = Filename.concat tmp_dir "fake_zkir.sh" in
          let script =
            "#!/bin/sh\n\
             if [ \"$1\" = \"--version\" ]; then printf 'midnight-zkir 3.1.0\\n'; exit 0; fi\n\
             if [ \"$1\" != \"compile\" ]; then exit 7; fi\n\
             printf 'midnight:prover-key[v7](ir-source[v3-generic]):mock' > \"$3\"\n\
             printf 'midnight:verifier-key[v4]:mock' > \"$4\"\n\
             exit 0\n"
          in
          let channel = open_out_bin fake_zkir in
          output_string channel script;
          close_out channel;
          Unix.chmod fake_zkir 0o755;
          let digest =
            Digestif.SHA256.(to_hex (digest_string (read_all fake_zkir)))
          in
          let fixture = repo_path "test/midnight_product/fixtures/profile-v9-zkir-v3.json" in
          check (Sys.file_exists fixture) "v9 profile fixture is missing";
          let profile_json = Yojson.Safe.from_string (read_all fixture) in
          let fields = match profile_json with
            | `Assoc fields -> fields
            | _ -> fail "v9 profile fixture is not an object"
          in
          let zkir_obj = match List.assoc_opt "zkir" fields with
            | Some (`Assoc entries) -> entries
            | _ -> fail "v9 profile fixture has no zkir object"
          in
          let zkir' = `Assoc (
            ("path", `String fake_zkir)
            :: ("sha256", `String digest)
            :: List.filter (fun (key, _) -> key <> "path" && key <> "sha256") zkir_obj)
          in
          let profile' = `Assoc (
            ("zkir", zkir')
            :: List.filter (fun (key, _) -> key <> "zkir") fields)
          in
          let profile_path = Filename.concat tmp_dir "profile-v3.json" in
          let out = open_out_bin profile_path in
          output_string out (Yojson.Safe.to_string profile');
          close_out out;
          let source_path = Filename.concat tmp_dir "input.src" in
          let source_channel = open_out_bin source_path in
          output_string source_channel "source";
          close_out source_channel;
          let bundle_dir = Filename.concat tmp_dir "bundle" in
          let composition_source : Cabol_midnight_frontend.Frontend_cli.composition_source = {
            Cabol_midnight_frontend.Frontend_cli.claims_source =
              (fun ~filename:_ ~source:_ -> true);
            check_source = (fun ~filename:_ ~source:_ -> Ok checked);
          } in
          let status, output = run_capturing ~composition_source
              ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
              ["compile"; source_path; "-o"; bundle_dir;
               "--profile"; profile_path;
               "--ir-major"; "3"; "--zkir-version"; "3.1.0";
               "--ledger-version"; "9.1.0.1"; "--json"]
          in
          check (status = 0) (label ^ " bundle exited non-zero: " ^ output);
          let report = (try Yojson.Safe.from_string output
            with _ -> fail (label ^ " bundle output is not JSON: " ^ output)) in
          let member name = match report with
            | `Assoc fields -> List.assoc_opt name fields
            | _ -> None
          in
          check (member "compileSucceeded" = Some (`Bool true))
            (label ^ " bundle omitted compileSucceeded true");
          check (member "artifactReady" = Some (`Bool true))
            (label ^ " bundle omitted artifactReady true");
          let manifest_path = Filename.concat bundle_dir "manifest.json" in
          check (Sys.file_exists manifest_path)
            (label ^ " bundle manifest is missing");
          let manifest_json =
            (try Yojson.Safe.from_string (read_all manifest_path)
             with _ -> fail (label ^ " bundle manifest is not JSON"))
          in
          check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "irMajor") = `Int 3)
            (label ^ " bundle manifest profile omitted irMajor 3");
          let zkir_dir = Filename.concat bundle_dir "zkir" in
          check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
            (label ^ " bundle zkir directory is missing");
          let bzkirs = Sys.readdir zkir_dir |> Array.to_list
            |> List.filter (fun name -> Filename.check_suffix name ".bzkir")
          in
          check (bzkirs <> []) (label ^ " bundle emitted no .bzkir files");
          List.iter (fun name ->
            let bytes = read_all (Filename.concat zkir_dir name) in
            check (String.length bytes > 0)
              (label ^ " bundle bzkir is empty: " ^ name))
            bzkirs;
          f bundle_dir manifest_json)))

let with_v2_composition_bundle checked label f =
  with_cleared_version_env (fun () ->
    let tmp_dir = Filename.temp_file ("midnight-frontend-" ^ label) "" in
    Sys.remove tmp_dir;
    Unix.mkdir tmp_dir 0o700;
    Fun.protect ~finally:(fun () -> remove_rec tmp_dir) (fun () ->
      let previous_map = Sys.getenv_opt "CABOL_MIDNIGHT_MAP_READS" in
      Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
      Fun.protect ~finally:(fun () ->
        (match previous_map with
         | Some v -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" v
         | None -> Unix.putenv "CABOL_MIDNIGHT_MAP_READS" ""))
        (fun () ->
          let fake_zkir = Filename.concat tmp_dir "fake_zkir.sh" in
          let script =
            "#!/bin/sh\n\
             if [ \"$1\" = \"--version\" ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n\
             if [ \"$1\" != \"compile\" ]; then exit 7; fi\n\
             printf 'midnight:prover-key[v7](ir-source[v2]):mock' > \"$3\"\n\
             printf 'midnight:verifier-key[v6]:mock' > \"$4\"\n\
             exit 0\n"
          in
          let channel = open_out_bin fake_zkir in
          output_string channel script;
          close_out channel;
          Unix.chmod fake_zkir 0o755;
          let digest =
            Digestif.SHA256.(to_hex (digest_string (read_all fake_zkir)))
          in
          let fixture = repo_path "test/midnight_product/fixtures/profile-preprod-v1.json" in
          check (Sys.file_exists fixture) "v8 preprod profile fixture is missing";
          let profile_json = Yojson.Safe.from_string (read_all fixture) in
          let fields = match profile_json with
            | `Assoc fields -> fields
            | _ -> fail "v8 profile fixture is not an object"
          in
          let zkir_obj = match List.assoc_opt "zkir" fields with
            | Some (`Assoc entries) -> entries
            | _ -> fail "v8 profile fixture has no zkir object"
          in
          let zkir' = `Assoc (
            ("path", `String fake_zkir)
            :: ("sha256", `String digest)
            :: List.filter (fun (key, _) -> key <> "path" && key <> "sha256") zkir_obj)
          in
          let profile' = `Assoc (
            ("zkir", zkir')
            :: List.filter (fun (key, _) -> key <> "zkir") fields)
          in
          let profile_path = Filename.concat tmp_dir "profile-v8.json" in
          let out = open_out_bin profile_path in
          output_string out (Yojson.Safe.to_string profile');
          close_out out;
          let source_path = Filename.concat tmp_dir "input.src" in
          let source_channel = open_out_bin source_path in
          output_string source_channel "source";
          close_out source_channel;
          let bundle_dir = Filename.concat tmp_dir "bundle" in
          let composition_source : Cabol_midnight_frontend.Frontend_cli.composition_source = {
            Cabol_midnight_frontend.Frontend_cli.claims_source =
              (fun ~filename:_ ~source:_ -> true);
            check_source = (fun ~filename:_ ~source:_ -> Ok checked);
          } in
          let status, output = run_capturing ~composition_source
              ~check_source:(fun ~filename:_ ~source:_ -> Ok (valid_checked ()))
              ["compile"; source_path; "-o"; bundle_dir;
               "--profile"; profile_path;
               "--ir-major"; "2"; "--json"]
          in
          check (status = 0) (label ^ " v2 bundle exited non-zero: " ^ output);
          let report = (try Yojson.Safe.from_string output
            with _ -> fail (label ^ " v2 bundle output is not JSON: " ^ output)) in
          let member name = match report with
            | `Assoc fields -> List.assoc_opt name fields
            | _ -> None
          in
          check (member "compileSucceeded" = Some (`Bool true))
            (label ^ " v2 bundle omitted compileSucceeded true");
          check (member "artifactReady" = Some (`Bool true))
            (label ^ " v2 bundle omitted artifactReady true");
          let manifest_path = Filename.concat bundle_dir "manifest.json" in
          check (Sys.file_exists manifest_path)
            (label ^ " v2 bundle manifest is missing");
          let manifest_json =
            (try Yojson.Safe.from_string (read_all manifest_path)
             with _ -> fail (label ^ " v2 bundle manifest is not JSON"))
          in
          check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "serializer" |> member "format") = `String "ir-source-v2")
            (label ^ " v2 bundle manifest omitted ir-source-v2 serializer format");
          check (Yojson.Safe.Util.(manifest_json |> member "profile" |> member "serializer" |> member "major") = `Int 2)
            (label ^ " v2 bundle manifest serializer omitted major 2");
          let zkir_dir = Filename.concat bundle_dir "zkir" in
          check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
            (label ^ " v2 bundle zkir directory is missing");
          let bzkirs = Sys.readdir zkir_dir |> Array.to_list
            |> List.filter (fun name -> Filename.check_suffix name ".bzkir")
          in
          check (bzkirs <> []) (label ^ " v2 bundle emitted no .bzkir files");
          List.iter (fun name ->
            let bytes = read_all (Filename.concat zkir_dir name) in
            check (String.length bytes > 0)
              (label ^ " v2 bundle bzkir is empty: " ^ name))
            bzkirs;
          f bundle_dir manifest_json)))

let assert_guarded_field_capability label manifest_json =
  let id, value_width, circuits = manifest_field_capability manifest_json in
  check (id = "c3-map-guarded-bytes32-field-v1")
    (label ^ " bundle manifest mapCapability id changed");
  check (value_width = 32)
    (label ^ " bundle manifest mapCapability valueWidth changed");
  check (circuits = [("guarded_write_and_read", "guarded-insert-present-read");
           ("update_registry", "insert-unit");
           ("read_registry", "present-read")])
    (label ^ " bundle manifest mapCapability circuits changed")

let assert_guarded_field_bzkirs label bundle_dir =
  let zkir_dir = Filename.concat bundle_dir "zkir" in
  check (Sys.file_exists zkir_dir && Sys.is_directory zkir_dir)
    (label ^ " bundle zkir directory is missing");
  List.iter (fun name ->
    let path = Filename.concat zkir_dir (name ^ ".bzkir") in
    check (Sys.file_exists path) (label ^ " bundle bzkir missing: " ^ name);
    let bytes = read_all path in
    check (String.length bytes > 0) (label ^ " bundle bzkir is empty: " ^ name))
    ["guarded_write_and_read"; "update_registry"; "read_registry"]

let assert_guarded_field_abi_args label bundle_dir =
  let abi_path = Filename.concat bundle_dir "contract.midnight-abi.json" in
  check (Sys.file_exists abi_path) (label ^ " emitted ABI is missing");
  let abi = Yojson.Safe.from_file abi_path in
  let key = "hex:" ^ String.make 64 'b' in
  let maximum = Cabol_midnight.Field_policy.maximum_value in
  let modulus = Cabol_midnight.Field_policy.modulus in
  let expect_ok entry args =
    match Midnight_product_values.encode_arguments ~abi ~entrypoint:entry
            (Midnight_product_values.Text args) with
    | Ok _ -> ()
    | Error e -> fail (label ^ " entry " ^ entry
        ^ " arguments refused by Midnight_product_values.encode_arguments: " ^ e.message)
  in
  let expect_err entry args =
    match Midnight_product_values.encode_arguments ~abi ~entrypoint:entry
            (Midnight_product_values.Text args) with
    | Error _ -> ()
    | Ok _ -> fail (label ^ " entry " ^ entry ^ " accepted out-of-range Field value")
  in
  expect_ok "guarded_write_and_read" [key; "0"];
  expect_ok "guarded_write_and_read" [key; "42"];
  expect_ok "guarded_write_and_read" [key; maximum];
  expect_err "guarded_write_and_read" [key; modulus];
  expect_ok "update_registry" [key; "0"];
  expect_ok "update_registry" [key; "42"];
  expect_ok "update_registry" [key; maximum];
  expect_err "update_registry" [key; modulus];
  expect_ok "read_registry" [key]

(* Node.js runtime check of the ACTUAL guarded bundle files: derives the
   c3-map-guarded-bytes32-field-v1 capability from contract.midnight-abi.json
   plus the emitted execution graph (contract.midnight-exec.json), matches it
   against manifest.json, loads the ABI with the map opt-in, resolves all
   three entries, and exercises encodeValue/encodeMapEntries. *)
let run_node_guarded_field_capability_check label bundle_dir =
  let abi_path = Filename.concat bundle_dir "contract.midnight-abi.json" in
  let manifest_path = Filename.concat bundle_dir "manifest.json" in
  let exec_path = Filename.concat bundle_dir "contract.midnight-exec.json" in
  List.iter (fun path ->
    check (Sys.file_exists path) (label ^ " bundle file is missing: " ^ path))
    [abi_path; manifest_path; exec_path];
  if Sys.command "command -v node >/dev/null 2>&1" <> 0 then
    fail (label ^ " node is not available for JS runtime verification");
  let absolutize path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path
  in
  let url rel =
    let abs = absolutize (repo_path rel) in
    check (Sys.file_exists abs) (label ^ " runtime module is missing: " ^ rel);
    "file://" ^ abs
  in
  let abi_url = url "runtime/midnight/abi.mjs"
  and mapcap_url = url "runtime/midnight/map-capability.mjs"
  and values_url = url "runtime/midnight/values.mjs" in
  let script = Printf.sprintf {|
import { readFile } from 'node:fs/promises';
import { deriveMapCapability, assertManifestCapability, encodeMapEntries } from '%s';
import { loadAbi, resolveEntry } from '%s';
import { encodeValue } from '%s';
const abiPath = process.env.CABOL_ABI_PATH;
const manifestPath = process.env.CABOL_MANIFEST_PATH;
const execPath = process.env.CABOL_EXEC_PATH;
const abiJson = JSON.parse(await readFile(abiPath, 'utf8'));
const manifest = JSON.parse(await readFile(manifestPath, 'utf8'));
const execJson = JSON.parse(await readFile(execPath, 'utf8'));
const capability = deriveMapCapability({ abi: abiJson, exec: execJson });
const expected = { id: 'c3-map-guarded-bytes32-field-v1', cell: 0, keyWidth: 32, valueWidth: 32, circuits: [
  { compactName: 'guarded_write_and_read', queryShape: 'guarded-insert-present-read' },
  { compactName: 'update_registry', queryShape: 'insert-unit' },
  { compactName: 'read_registry', queryShape: 'present-read' } ] };
if (JSON.stringify(capability) !== JSON.stringify(expected)) {
  console.error('CAPABILITY_MISMATCH got=' + JSON.stringify(capability));
  process.exit(1);
}
if (assertManifestCapability({ manifest, capability }) !== true) {
  console.error('MANIFEST_MISMATCH');
  process.exit(1);
}
const loaded = await loadAbi({ path: abiPath,
  env: { ...process.env, CABOL_MIDNIGHT_MAP_READS: '1' }, mapCapability: capability });
for (const name of ['guarded_write_and_read', 'update_registry', 'read_registry']) {
  resolveEntry({ abi: loaded, name });
}
const maxField = 52435875175126190479447740508185965837690552500527637822603658699938581184512n;
const readEntry = resolveEntry({ abi: loaded, name: 'read_registry' });
const outRead = encodeValue({ type: readEntry, value: maxField });
if (!outRead || outRead.kind !== 'field' || outRead.decimal !== maxField.toString()) {
  console.error('ENCODE_READ_MISMATCH ' + JSON.stringify(outRead));
  process.exit(1);
}
const guardedEntry = resolveEntry({ abi: loaded, name: 'guarded_write_and_read' });
const outGuarded = encodeValue({ type: guardedEntry, value: 42n });
if (!outGuarded || outGuarded.kind !== 'field' || outGuarded.decimal !== '42') {
  console.error('ENCODE_GUARDED_MISMATCH ' + JSON.stringify(outGuarded));
  process.exit(1);
}
const keyA = new Uint8Array(32).fill(7);
const keyB = new Uint8Array(32).fill(9);
const maps = encodeMapEntries({ accessor: [[keyA, maxField], [keyB, 42n]], valueCompactType: 'Field' });
if (!maps || maps.kind !== 'map' || !Array.isArray(maps.entries) || maps.entries.length !== 2) {
  console.error('MAP_ENTRIES_MISMATCH ' + JSON.stringify(maps));
  process.exit(1);
}
for (const row of maps.entries) {
  if (!row || !row.key || row.key.kind !== 'bytes' || typeof row.key.hex !== 'string' || row.key.hex.length !== 64) {
    console.error('MAP_KEY_MISMATCH ' + JSON.stringify(row));
    process.exit(1);
  }
  if (!row.value || row.value.kind !== 'field' || typeof row.value.decimal !== 'string') {
    console.error('MAP_VALUE_MISMATCH ' + JSON.stringify(row));
    process.exit(1);
  }
}
console.log(JSON.stringify({ ok: true }));
|} mapcap_url abi_url values_url in
  let strip prefix s =
    let n = String.length prefix in
    String.length s < n || String.sub s 0 n <> prefix
  in
  let env =
    let current = Array.to_list (Unix.environment ()) in
    let filtered = List.filter (fun s ->
      strip "CABOL_ABI_PATH=" s && strip "CABOL_MANIFEST_PATH=" s
      && strip "CABOL_EXEC_PATH=" s) current in
    Array.of_list (filtered @ [
      "CABOL_ABI_PATH=" ^ abi_path;
      "CABOL_MANIFEST_PATH=" ^ manifest_path;
      "CABOL_EXEC_PATH=" ^ exec_path ])
  in
  let stdout_c, stdin_c, stderr_c =
    Unix.open_process_full "node --input-type=module -" env
  in
  output_string stdin_c script;
  flush stdin_c;
  close_out stdin_c;
  let output = read_process_channel stdout_c in
  let errors = read_process_channel stderr_c in
  let status = Unix.close_process_full (stdout_c, stdin_c, stderr_c) in
  (match status with
   | Unix.WEXITED 0 -> ()
   | Unix.WEXITED n ->
       fail (label ^ " node check exited " ^ string_of_int n ^ ": " ^ errors)
   | Unix.WSIGNALED n ->
       fail (label ^ " node check signaled " ^ string_of_int n ^ ": " ^ errors)
   | Unix.WSTOPPED n ->
       fail (label ^ " node check stopped " ^ string_of_int n ^ ": " ^ errors));
  check (contains_substring "\"ok\":true" output)
    (label ^ " node check omitted ok:true: " ^ output ^ errors)

let test_compile_guarded_field_map_end_to_end_bundle () =
  with_v3_composition_bundle (valid_guarded_field_map_checked ()) "guarded-field"
    (fun bundle_dir manifest_json ->
      assert_guarded_field_capability "guarded-field-v3" manifest_json;
      assert_guarded_field_bzkirs "guarded-field-v3" bundle_dir;
      assert_guarded_field_abi_args "guarded-field-v3" bundle_dir;
      run_node_guarded_field_capability_check "guarded-field-v3" bundle_dir);
  with_v2_composition_bundle (valid_guarded_field_map_checked ()) "guarded-field-v2"
    (fun bundle_dir manifest_json ->
      assert_guarded_field_capability "guarded-field-v2" manifest_json;
      assert_guarded_field_bzkirs "guarded-field-v2" bundle_dir;
      assert_guarded_field_abi_args "guarded-field-v2" bundle_dir;
      run_node_guarded_field_capability_check "guarded-field-v2" bundle_dir)

let test_parse_direct () =
  let module F = Cabol_midnight_frontend.Frontend_cli in
  let module P = Cabol_midnight_frontend.Midnight_product_cli in
  (match F.parse ["midnight"; "source.cbl"; "--format"; "abi"] with
   | F.Parsed options ->
       check (options.command = F.Direct) "midnight FILE not direct";
       check (options.format = Some P.Abi) "direct --format abi lost";
       check (options.source_path = "source.cbl") "direct FILE lost"
   | _ -> fail "direct abi form rejected");
  (match F.parse ["midnight"; "--prove"; "scenarios.json"; "source.cbl"] with
   | F.Parsed options ->
       check (options.prove = P.Prove_file "scenarios.json")
         "prove scenarios before FILE lost"
   | _ -> fail "prove-before-FILE form rejected");
  (match F.parse ["midnight"; "source.cbl"; "--prove"] with
   | F.Parsed options ->
       check (options.prove = P.Prove_bare) "bare --prove not recorded"
   | _ -> fail "bare prove form rejected");
  (match F.parse ["midnight"; "compile"; "source.cbl"; "--out"; "bundle"] with
   | F.Parsed options ->
       check (options.command = F.Compile) "midnight compile not compile";
       check (options.output_dir = Some "bundle") "midnight compile --out lost"
   | _ -> fail "midnight compile --out rejected");
  (match F.parse ["midnight"; "--abi"; "--format"; "compact"; "source.cbl"] with
   | F.Error _ -> ()
   | _ -> fail "--abi/--format conflict accepted");
  (match F.parse ["midnight"; "check"; "source.cbl"; "--format"; "abi"] with
   | F.Error _ -> ()
   | _ -> fail "check --format accepted")

let test_run_direct_formats () =
  let path = Filename.temp_file "midnight-frontend-direct" ".src" in
  let cleanup () = try Sys.remove path with Sys_error _ -> () in
  Fun.protect ~finally:cleanup (fun () ->
    let channel = open_out_bin path in
    output_string channel "source";
    close_out channel;
    let ok_source ~filename:_ ~source:_ = Ok (valid_checked ()) in
    let status, output =
      run_capturing ~check_source:ok_source
        ["midnight"; path; "--format"; "abi"]
    in
    check (status = 0) "direct abi run failed";
    check (contains_substring "frontendProvenance" output)
      ("direct abi output malformed: " ^ output);
    let status, output =
      run_capturing ~check_source:ok_source
        ["midnight"; "--format"; "compact"; path]
    in
    check (status = 0) "direct compact run failed";
    check (contains_substring "pragma language_version" output)
      ("direct compact output malformed: " ^ output);
    let status, output =
      run_capturing ~check_source:ok_source
        ["midnight"; path; "--format"; "zkir"]
    in
    check (status = 0) "direct zkir run failed";
    check (contains_substring "\"contract\"" output)
      ("direct zkir output malformed: " ^ output);
    let dir =
      let candidate = Filename.temp_file "midnight-direct-out" ".dir" in
      Sys.remove candidate;
      Unix.mkdir candidate 0o755;
      candidate
    in
    Fun.protect
      ~finally:(fun () ->
        (try Sys.remove (Filename.concat dir "contract.midnight-abi.json")
         with Sys_error _ -> ());
        (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
      (fun () ->
        let status, _ =
          run_capturing ~check_source:ok_source
            ["midnight"; "--abi"; "--out"; dir; path]
        in
        check (status = 0) "direct abi --out run failed";
        check
          (Sys.file_exists
             (Filename.concat dir "contract.midnight-abi.json"))
          "direct abi --out artifact missing");
    let status, _ =
      run_capturing ~check_source:ok_source ["midnight"; path; "--prove"]
    in
    check (status = 2) "direct bare --prove did not fail as input";
    let called = ref false in
    let status, _ =
      run_capturing
        ~check_source:(fun ~filename:_ ~source:_ ->
          called := true;
          Ok (valid_checked ()))
        ["midnight"; "--format"; "bogus"; path]
    in
    check (status = 2) "direct bogus --format did not fail as input";
    check (not !called) "bogus --format reached source admission")


let () =
  test_parse ();
  test_parse_direct ();
  test_run_direct_formats ();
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
  test_compile_ir_major_3_end_to_end_bundle ();
  test_compile_field_map_end_to_end_bundle ();
  test_compile_multi_entry_map_end_to_end_bundle ();
  test_compile_multi_entry_field_map_end_to_end_bundle ();
  test_compile_guarded_field_map_end_to_end_bundle ();
  print_endline "Midnight frontend CLI: parsing, target gating and callback provenance passed"
