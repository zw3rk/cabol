open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc03_residual
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let resolve_dependency path =
  let path = String.trim path in
  if Filename.is_relative path then
    Filename.concat (Filename.dirname Sys.executable_name) path
  else path

let source_path =
  match Sys.getenv_opt "ADABASIC_A4G_FC03_SOURCE" with
  | Some path -> path
  | None -> resolve_dependency A4g_fc03_test_paths.source

let cli =
  match Sys.getenv_opt "ADABASIC_A4G_FC03_CLI" with
  | Some path -> path
  | None -> resolve_dependency A4g_fc03_test_paths.cli
let a = String.make 56 'a'
let b = String.make 56 'b'
let c = String.make 56 'c'

let read path = In_channel.with_open_bin path In_channel.input_all
let quote = Filename.quote

let remove path =
  try Sys.remove path with Sys_error _ -> ()

let run_cli arguments =
  let command = "compile-contract" :: arguments in
  let out = Filename.temp_file "adabasic-fc03-cli-" ".stdout" in
  let err = Filename.temp_file "adabasic-fc03-cli-" ".stderr" in
  let command =
    String.concat " " (List.map quote (cli :: command))
    ^ " >" ^ quote out ^ " 2>" ^ quote err
  in
  let status = Sys.command command in
  let result = status, read out, read err in
  remove out;
  remove err;
  result

let run_command arguments =
  let out = Filename.temp_file "adabasic-fc03-cli-" ".stdout" in
  let err = Filename.temp_file "adabasic-fc03-cli-" ".stderr" in
  let command =
    String.concat " " (List.map quote (cli :: arguments))
    ^ " >" ^ quote out ^ " 2>" ^ quote err
  in
  let status = Sys.command command in
  let result = status, read out, read err in
  Sys.remove out;
  Sys.remove err;
  result

let output_path suffix =
  let path = Filename.temp_file "adabasic-fc03-cli-" suffix in
  Sys.remove path;
  path

let required_flags output =
  [ source_path; "--validator"; "Authorize"; "--signer-a-hex"; a;
    "--signer-b-hex"; b; "--signer-c-hex"; c; "-o"; output ]

let assert_file_equal left right =
  assert_equal ~printer:(fun value -> value) (read left) (read right)

let assert_file_contents path expected = assert_equal expected (read path)

let summary_field name summary =
  let prefix = name ^ "=" in
  let fields = String.split_on_char ' ' (String.trim summary) in
  match
    List.find_opt
      (fun field ->
        String.length field >= String.length prefix
        && String.sub field 0 (String.length prefix) = prefix)
      fields
  with
  | Some field ->
      String.sub field (String.length prefix)
        (String.length field - String.length prefix)
  | None -> assert_failure ("summary missing " ^ name)

let normalized_path path =
  let path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  try Unix.realpath path with Unix.Unix_error _ -> path

let context signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "fc03-cli"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "" })

let accepted compiled signatories =
  match F.evaluate_data compiled (context signatories) with
  | Ok (E.Success (E.VConst U.Unit)) -> true
  | Ok _ | Error _ -> false

let cleanup_output output emit_flat =
  let stem = Filename.chop_suffix output ".uplc" in
  List.iter remove
    ([ output; stem ^ ".compact.uplc"; output ^ ".map" ]
     @ if emit_flat then [stem ^ ".flat"; stem ^ ".double-cbor.hex"] else [])

let test_normal_matches_direct _ =
  let output = output_path ".uplc" in
  Fun.protect
    ~finally:(fun () -> cleanup_output output false)
    (fun () ->
      let status, stdout, stderr = run_cli (required_flags output) in
      assert_equal 0 status;
      assert_equal "" stderr;
      assert_bool "summary names Authorize" (String.contains stdout '=');
      let source = read source_path in
      let direct =
        match F.compile_source ~filename:source_path ~source
                ~signer_a:(Bytes.make 28 (Char.chr 0xaa))
                ~signer_b:(Bytes.make 28 (Char.chr 0xbb))
                ~signer_c:(Bytes.make 28 (Char.chr 0xcc)) with
        | Ok value -> value
        | Error error -> assert_failure (F.error_to_string error)
      in
      let artifacts =
        match F.output_artifacts direct with
        | Ok value -> value
        | Error message -> assert_failure message
      in
      let compact = Filename.chop_suffix output ".uplc" ^ ".compact.uplc" in
      assert_file_contents output artifacts.F.pretty_uplc;
      assert_file_contents compact artifacts.F.compact_uplc;
      assert_file_contents (output ^ ".map") artifacts.F.source_map;
      assert_bool "direct compiled object accepts canonical 2-of-3 ScriptContext"
        (accepted direct
           [ Bytes.to_string (Bytes.make 28 (Char.chr 0xaa));
             Bytes.to_string (Bytes.make 28 (Char.chr 0xbb)) ]);
      assert_bool "direct compiled object rejects canonical 1-of-3 ScriptContext"
        (not (accepted direct
                [ Bytes.to_string (Bytes.make 28 (Char.chr 0xaa)) ])))

let test_emit_flat_and_determinism _ =
  let first = output_path ".uplc" in
  let second = output_path ".uplc" in
  Fun.protect
    ~finally:(fun () -> cleanup_output first true; cleanup_output second true)
    (fun () ->
      let args output = required_flags output @ ["--emit-flat"] in
      let status1, _, error1 = run_cli (args first) in
      let status2, _, error2 = run_cli (args second) in
      assert_equal ~msg:error1 0 status1;
      assert_equal ~msg:error2 0 status2;
      List.iter (fun suffix ->
        assert_file_equal (Filename.chop_suffix first ".uplc" ^ suffix)
          (Filename.chop_suffix second ".uplc" ^ suffix))
        [".uplc"; ".compact.uplc"; ".uplc.map"; ".flat"; ".double-cbor.hex"])

let test_flag_diagnostics _ =
  let output = output_path ".uplc" in
  Fun.protect
    ~finally:(fun () -> cleanup_output output true)
    (fun () ->
      let expect code args =
        let status, _, stderr = run_cli args in
        assert_bool ("expected nonzero status for " ^ code) (status <> 0);
        assert_bool ("missing " ^ code ^ " in " ^ stderr)
          (let needle = "[" ^ code ^ "]" in
           let rec find index =
             if index + String.length needle > String.length stderr then false
             else if String.sub stderr index (String.length needle) = needle then true
             else find (index + 1)
           in find 0)
      in
      expect "ABAS-CLI-CONTRACT-MISSING"
    [source_path; "--validator"; "Authorize"; "--signer-a-hex"; a;
     "--signer-b-hex"; b; "-o"; output];
  expect "ABAS-CLI-CONTRACT-DUPLICATE"
    (required_flags output @ ["--signer-a-hex"; a]);
  expect "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
    [source_path; "--validator"; "Claim"; "--signer-a-hex"; a;
     "--beneficiary-hex"; a; "--deadline"; "1"; "--minimum"; "1";
     "-o"; output];
  expect "ABAS-CLI-CONTRACT-FLAG"
    (required_flags output @ ["--unknown"]);
  expect "ABAS-CLI-CONTRACT-HEX"
    [source_path; "--validator"; "Authorize"; "--signer-a-hex"; "bad";
     "--signer-b-hex"; b; "--signer-c-hex"; c; "-o"; output])

let contains text needle =
  let rec find index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else find (index + 1)
  in
  needle = "" || find 0

let test_help_and_complete_flag_isolation _ =
  let status, stdout, stderr = run_command ["help"] in
  assert_equal 0 status;
  let help = stdout ^ stderr in
  (* PRE-CAMPAIGN-DRIFT 1, re-pin with rationale: this pin used to demand
     that help advertise the closed factory validators (--validator
     Claim/Cancel/Authorize) — which GEN-9's honesty contract forbids:
     --validator NAME is a source identifier, not a closed enum. Help must
     instead document the complete accepted FLAG surface (every factory
     policy flag) without naming any validator as an owner. *)
  List.iter
    (fun line -> assert_bool ("help missing " ^ line) (contains help line))
    [ "--validator NAME"; "--beneficiary-hex HEX"; "--deadline INTEGER";
      "--minimum INTEGER"; "--custodian-hex HEX"; "--signer-a-hex HEX";
      "--signer-b-hex HEX"; "--signer-c-hex HEX";
      "compile-contract writes OUT.uplc";
      "--emit-flat additionally writes OUT.flat" ];
  List.iter
    (fun owner ->
      assert_bool
        ("help must not advertise factory validator " ^ owner)
        (not (contains help owner)))
    [ "--validator Vesting"; "--validator Claim"; "--validator Cancel";
      "--validator Authorize" ];
  let output = output_path ".uplc" in
  Fun.protect
    ~finally:(fun () -> cleanup_output output true)
    (fun () ->
      let expect code args =
        let status, _, stderr = run_cli args in
        assert_bool (code ^ " should fail") (status <> 0);
        assert_bool (code ^ " diagnostic") (contains stderr ("[" ^ code ^ "]"))
      in
      let remove_pair flag value args =
        let rec loop acc = function
          | [] -> List.rev acc
          | current :: rest when current = flag ->
              (match rest with
               | next :: tail when next = value -> List.rev_append acc tail
               | _ -> List.rev_append acc rest)
          | current :: rest -> loop (current :: acc) rest
        in
        loop [] args
      in
      List.iter
        (fun flag ->
          expect "ABAS-CLI-CONTRACT-MISSING"
            (remove_pair flag
               (match flag with
                | "--signer-a-hex" -> a | "--signer-b-hex" -> b | _ -> c)
               (required_flags output)))
        ["--signer-a-hex"; "--signer-b-hex"; "--signer-c-hex"];
      List.iter
        (fun (flag, value) ->
          expect "ABAS-CLI-CONTRACT-DUPLICATE"
            (required_flags output @ [flag; value]))
        [ ("--signer-a-hex", a); ("--signer-b-hex", b);
          ("--signer-c-hex", c) ];
      List.iter
        (fun (flag, value) ->
          expect "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
            ([source_path; "--validator"; "Claim"; "--beneficiary-hex"; a;
              "--deadline"; "1"; "--minimum"; "1"; "-o"; output;
              flag; value]))
        [ ("--signer-a-hex", a); ("--signer-b-hex", b);
          ("--signer-c-hex", c); ("--custodian-hex", a) ];
      List.iter
        (fun (flag, value) ->
          expect "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
            ([source_path; "--validator"; "Cancel"; "--custodian-hex"; a;
              "-o"; output; flag; value]))
        [ ("--signer-a-hex", a); ("--signer-b-hex", b);
          ("--signer-c-hex", c); ("--beneficiary-hex", a);
          ("--deadline", "1"); ("--minimum", "1") ];
      List.iter
        (fun (flag, value) ->
          expect "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
            (required_flags output @ [flag; value]))
        [ ("--beneficiary-hex", a); ("--deadline", "1");
          ("--minimum", "1"); ("--custodian-hex", a) ];
      List.iter
        (fun (flag, value) ->
          expect "ABAS-CLI-CONTRACT-HEX"
            (required_flags output
             |> remove_pair flag (match flag with
                  | "--signer-a-hex" -> a
                  | "--signer-b-hex" -> b
                  | _ -> c)
             |> fun args -> args @ [flag; value]))
        [ ("--signer-a-hex", "bad"); ("--signer-b-hex", "bad");
          ("--signer-c-hex", "bad");
          ("--signer-a-hex", String.make 55 'a') ];
      expect "ABAS-CLI-CONTRACT-POSITIONAL" (required_flags output @ ["extra"]);
      expect "ABAS-CLI-CONTRACT-FLAG" (required_flags output @ ["--unknown"]);
      expect "ABAS-CLI-CONTRACT-DUPLICATE"
        (required_flags output @ ["--validator"; "Authorize"]);
      expect "ABAS-CLI-CONTRACT-DUPLICATE"
        (required_flags output @ ["-o"; output]))

let test_transactional_failures_preserve_sentinels _ =
  let output = output_path ".uplc" in
  let stem = Filename.chop_suffix output ".uplc" in
  let destinations = [output; stem ^ ".compact.uplc"; output ^ ".map";
                      stem ^ ".flat"; stem ^ ".double-cbor.hex"] in
  Fun.protect
    ~finally:(fun () -> cleanup_output output true)
    (fun () ->
      List.iter
        (fun path -> Out_channel.with_open_bin path (fun channel -> output_string channel "sentinel"))
        destinations;
      let status, _, stderr =
        run_cli (required_flags output |> fun args ->
          let rec replace acc = function
            | "--signer-b-hex" :: _ :: rest ->
                List.rev_append acc ["--signer-b-hex"; a] @ rest
            | item :: rest -> replace (item :: acc) rest
            | [] -> List.rev acc
          in replace [] args)
      in
      assert_bool "configuration failure" (status <> 0);
      assert_bool "configuration diagnostic" (contains stderr "ABAS-A4G-FC03-PARAMETERS");
      List.iter (fun path -> assert_file_contents path "sentinel") destinations;
      let directory = stem ^ ".compact.uplc" in
      remove directory;
      Unix.mkdir directory 0o700;
      let status, _, stderr = run_cli (required_flags output) in
      assert_bool "install preflight failure" (status <> 0);
      assert_bool "install diagnostic" (contains stderr "ABAS-CLI-CONTRACT-WRITE");
      assert_file_contents output "sentinel";
      Unix.rmdir directory)

let test_parallel_canonical_compile_contract _ =
  let baseline = output_path ".uplc" in
  let worker_count = 8 in
  let workers = List.init worker_count (fun _ -> output_path ".uplc") in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun output -> cleanup_output output false)
        (baseline :: workers))
    (fun () ->
      let baseline_status, baseline_stdout, baseline_stderr =
        run_cli (required_flags baseline)
      in
      assert_equal 0 baseline_status;
      assert_equal "" baseline_stderr;
      let baseline_fingerprint =
        summary_field "build_fingerprint" baseline_stdout
      in
      let baseline_policy = summary_field "policy_identity" baseline_stdout in
      assert_bool "baseline build_fingerprint is nonempty"
        (baseline_fingerprint <> "");
      assert_bool "baseline policy_identity is nonempty" (baseline_policy <> "");
      let baseline_pretty = read baseline in
      let baseline_compact =
        read (Filename.chop_suffix baseline ".uplc" ^ ".compact.uplc")
      in
      let baseline_map = read (baseline ^ ".map") in
      let decoded_map =
        match
          Cabol_backend.Source_map_v3_reader.decode
            ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty
            baseline_map
        with
        | Ok value -> value
        | Error error ->
            assert_failure
              (Cabol_backend.Source_map_v3_reader.error_to_string error)
      in
      assert_bool "baseline map has named mappings"
        (decoded_map.named_mappings <> []);
      let expected_source = normalized_path source_path in
      List.iter
        (fun (mapping : Cabol_backend.Source_map_v3_reader.named_mapping) ->
          assert_equal expected_source (normalized_path mapping.source))
        decoded_map.named_mappings;
      let jobs =
        List.map
          (fun output -> Domain.spawn (fun () -> run_cli (required_flags output)))
          workers
      in
      let results =
        List.map2
          (fun output job ->
            try `Completed (output, Domain.join job)
            with exn -> `Raised (output, exn))
          workers jobs
      in
      List.iter
        (function
          | `Raised (output, exn) ->
              assert_failure
                (Printf.sprintf "worker %s raised: %s" output
                   (Printexc.to_string exn))
          | `Completed (output, (status, stdout, stderr)) ->
              assert_equal ~msg:("worker status: " ^ output) 0 status;
              assert_equal ~msg:("worker stderr: " ^ output) "" stderr;
              assert_equal output (summary_field "output" stdout);
              assert_equal baseline_fingerprint
                (summary_field "build_fingerprint" stdout);
              assert_equal baseline_policy (summary_field "policy_identity" stdout);
              assert_file_contents output baseline_pretty;
              assert_file_contents
                (Filename.chop_suffix output ".uplc" ^ ".compact.uplc")
                baseline_compact;
              assert_file_contents (output ^ ".map") baseline_map)
        results)

let suite =
  "a4g-fc03-cli" >::: [
    "normal-matches-direct" >:: test_normal_matches_direct;
    "emit-flat-and-determinism" >:: test_emit_flat_and_determinism;
    "flag-diagnostics" >:: test_flag_diagnostics;
    "help-and-complete-flag-isolation" >:: test_help_and_complete_flag_isolation;
    "transactional-failures-preserve-sentinels" >:: test_transactional_failures_preserve_sentinels;
    "parallel-canonical-compile-contract" >:: test_parallel_canonical_compile_contract;
  ]

let () = run_test_tt_main suite
