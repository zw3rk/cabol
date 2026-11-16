open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc05_residual
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_common.Optimization_level

let resolve_dependency path =
  let path = String.trim path in
  if Filename.is_relative path then
    Filename.concat (Filename.dirname Sys.executable_name) path
  else path

let source_path =
  match Sys.getenv_opt "ADABASIC_A4G_SOURCE" with
  | Some path -> path
  | None ->
      let path = resolve_dependency A4g_test_paths.source in
      Unix.putenv "ADABASIC_A4G_SOURCE" path;
      path

let cli_path =
  match Sys.getenv_opt "ADABASIC_A4G_CLI" with
  | Some path -> path
  | None ->
      let path = resolve_dependency A4g_test_paths.cli in
      Unix.putenv "ADABASIC_A4G_CLI" path;
      path
let source = In_channel.with_open_bin source_path In_channel.input_all

let legacy_retire command =
  Printf.sprintf
    "[ABAS-CLI-LEGACY-RETIRE] adabasic %s: legacy PROGRAM surface is retired; \
     migrate to CONTRACT … END CONTRACT (model: \
     examples/adabasic/identity/vesting_fc01.abas) or archive under \
     examples/adabasic/legacy/\n"
    command

let beneficiary = Bytes.init 28 (fun index -> Char.chr index)
let beneficiary_hex = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b"
let custodian = Bytes.make 28 '\255'
let custodian_hex = "ffffffffffffffffffffffffffffffffffffffffffffffffffffffff"

let encode_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun character ->
      Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code character)))
    text;
  Buffer.contents buffer

let generated_name ~scope ~site ~role =
  "a4g_" ^ encode_name scope ^ "_" ^ encode_name site ^ "_"
  ^ encode_name role ^ "_0"

let remove path =
  try Sys.remove path with Sys_error _ -> ()

let write_binary path text =
  let output = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr output)
    (fun () -> output_string output text; flush output)

let fresh_output () =
  let path = Filename.temp_file "adabasic-a4g-cli-" ".uplc" in
  remove path;
  path

let output_paths output emit_flat =
  let stem = Filename.chop_suffix output ".uplc" in
  let base = [ output; stem ^ ".compact.uplc"; output ^ ".map" ] in
  if emit_flat then base @ [ stem ^ ".flat"; stem ^ ".double-cbor.hex" ] else base

let find_substring text needle start =
  let last = String.length text - String.length needle in
  let rec loop index =
    if index > last then None
    else if String.sub text index (String.length needle) = needle then Some index
    else loop (index + 1)
  in
  if start > last then None else loop start

let code_present text code =
  match find_substring text ("[" ^ code ^ "]") 0 with
  | Some _ -> true
  | None -> false

let assert_no_outputs output emit_flat =
  List.iter
    (fun path -> assert_bool ("unexpected output: " ^ path) (not (Sys.file_exists path)))
    (output_paths output emit_flat)

let read path = In_channel.with_open_bin path In_channel.input_all

let close_fd_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let stdout_path = Filename.temp_file "adabasic-a4g-cli-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-a4g-cli-" ".stderr" in
  let stdout_fd = Unix.openfile stdout_path [Unix.O_WRONLY; Unix.O_TRUNC] 0o600 in
  let stderr_fd = Unix.openfile stderr_path [Unix.O_WRONLY; Unix.O_TRUNC] 0o600 in
  let stdout_open = ref true in
  let stderr_open = ref true in
  let child = ref None in
  let cleanup () =
    if !stdout_open then (close_fd_noerr stdout_fd; stdout_open := false);
    if !stderr_open then (close_fd_noerr stderr_fd; stderr_open := false);
    remove stdout_path;
    remove stderr_path
  in
  try
    let argv = Array.of_list (cli_path :: args) in
    let pid = Unix.create_process cli_path argv Unix.stdin stdout_fd stderr_fd in
    child := Some pid;
    close_fd_noerr stdout_fd;
    stdout_open := false;
    close_fd_noerr stderr_fd;
    stderr_open := false;
    let _, status = waitpid_nointr pid in
    child := None;
    let result = status_code status, read stdout_path, read stderr_path in
    cleanup ();
    result
  with exn ->
    if !stdout_open then (close_fd_noerr stdout_fd; stdout_open := false);
    if !stderr_open then (close_fd_noerr stderr_fd; stderr_open := false);
    (match !child with
     | None -> ()
     | Some pid ->
         (try ignore (waitpid_nointr pid) with Unix.Unix_error _ -> ());
         child := None);
    cleanup ();
    raise exn

let claim_args output ?(emit_flat = false) ?(source = source_path) () =
  [ "compile-contract"; source; "--validator"; "Claim";
    "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100";
    "--minimum"; "10"; "-o"; output ]
  @ if emit_flat then ["--emit-flat"] else []

let canonical_claim_args output ?(emit_flat = false) ?(source = source_path) () =
  [ "contract"; "compile"; source; "--validator"; "Claim";
    "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100";
    "--minimum"; "10"; "-o"; output ]
  @ if emit_flat then ["--emit-flat"] else []

let cancel_args output ?(emit_flat = false) ?(source = source_path) () =
  [ "compile-contract"; source; "--validator"; "Cancel";
    "--custodian-hex"; custodian_hex; "-o"; output ]
  @ if emit_flat then ["--emit-flat"] else []

let compile_claim () =
  match F.compile_claim_source ~filename:source_path ~source ~beneficiary
          ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (F.error_to_string error)

let compile_cancel () =
  match F.compile_cancel_source ~filename:source_path ~source ~custodian with
  | Ok compiled -> compiled
  | Error error -> assert_failure (F.error_to_string error)

(* Ruling 25: structural source-map fidelity pins the O1 lowering.
   Library/CLI parity tests above stay on the O3 default. *)
let compile_claim_o1 () =
  match F.compile_claim_source_with ~requested_optimization:(Some Opt.O1)
          ~filename:source_path ~source ~beneficiary
          ~deadline:(Z.of_int 100) ~minimum:(Z.of_int 10) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (F.error_to_string error)

let bundle compiled ?(emit_flat = false) () =
  match F.output_artifacts ~emit_flat compiled with
  | Ok artifacts -> artifacts
  | Error message -> assert_failure message

let expected_summary output artifacts =
  let flat_size, double_size =
    match artifacts.F.flat, artifacts.F.double_cbor_hex with
    | Some flat, Some double ->
        string_of_int (Bytes.length flat), string_of_int (String.length double / 2)
    | _ -> "not-requested", "not-requested"
  in
  Printf.sprintf
    "validator=%s residual_stamp=%s pretty=%d compact=%d map=%d flat=%s double=%s build_fingerprint=%s policy_identity=%s output=%s\n"
    artifacts.F.validator_name artifacts.F.residual_stamp
    (String.length artifacts.F.pretty_uplc) (String.length artifacts.F.compact_uplc)
    (String.length artifacts.F.source_map) flat_size double_size
    artifacts.F.build_fingerprint artifacts.F.policy_identity output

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

let assert_files_equal output artifacts emit_flat =
  let paths = output_paths output emit_flat in
  List.iter
    (fun path ->
      assert_bool ("missing or empty artifact: " ^ path)
        (Sys.file_exists path && (Unix.stat path).Unix.st_size > 0))
    paths;
  let expected =
    [ artifacts.F.pretty_uplc; artifacts.F.compact_uplc; artifacts.F.source_map ]
    @ match artifacts.F.flat, artifacts.F.double_cbor_hex with
      | Some flat, Some double -> [Bytes.to_string flat; double]
      | None, None -> []
      | _ -> assert_failure "incomplete direct flat bundle"
  in
  List.iter2
    (fun path contents -> assert_equal contents (read path)) paths expected

let assert_artifact_bytes_equal left right emit_flat =
  assert_equal ~msg:"retained CLI artifact bytes differ"
    (List.map read (output_paths left emit_flat))
    (List.map read (output_paths right emit_flat))

let test_explicit_canonical_route_parity _ =
  let canonical_output = fresh_output () in
  let compatibility_output = fresh_output () in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        (output_paths canonical_output true
         @ output_paths compatibility_output true))
    (fun () ->
      let canonical =
        run_cli (canonical_claim_args canonical_output ~emit_flat:true ())
      in
      let compatibility =
        run_cli (claim_args compatibility_output ~emit_flat:true ())
      in
      assert_equal ~msg:"explicit canonical route status" 0
        (let code, _, _ = canonical in code);
      assert_equal ~msg:"compile-contract compatibility status" 0
        (let code, _, _ = compatibility in code);
      assert_artifact_bytes_equal canonical_output compatibility_output true)

let test_explicit_legacy_route_parity _ =
  let program = Filename.temp_file "adabasic-explicit-program-" ".abas" in
  let explicit_output = fresh_output () in
  let compatibility_output = fresh_output () in
  let program_source =
    "PROGRAM ExplicitRouteProgram\nDIM amount AS INT = 5\n"
    ^ "REQUIRE amount > 0\nACCEPT\n"
  in
  Fun.protect
    ~finally:(fun () ->
      remove program;
      remove explicit_output;
      remove compatibility_output)
    (fun () ->
      write_binary program program_source;
      let explicit =
        run_cli [ "program"; "compile"; program; "-o"; explicit_output ]
      in
      let compatibility = run_cli [ "compile"; program; "-o"; compatibility_output ] in
      let explicit_code, explicit_stdout, explicit_stderr = explicit in
      let compatibility_code, compatibility_stdout, compatibility_stderr = compatibility in
      assert_equal ~msg:"explicit legacy route status" compatibility_code explicit_code;
      assert_equal ~msg:"explicit legacy route stdout" compatibility_stdout explicit_stdout;
      assert_equal 1 explicit_code;
      assert_bool "explicit legacy route diagnostic"
        (code_present explicit_stderr "ABAS-CLI-LEGACY-RETIRE");
      assert_bool "compatibility legacy route diagnostic"
        (code_present compatibility_stderr "ABAS-CLI-LEGACY-RETIRE"))

let test_explicit_routes_reject_opposite_surfaces _ =
  let program = Filename.temp_file "adabasic-explicit-negative-" ".abas" in
  let canonical_output = fresh_output () in
  let legacy_output = fresh_output () in
  let program_source = "PROGRAM ExplicitNegativeProgram\nACCEPT\n" in
  Fun.protect
    ~finally:(fun () ->
      remove program;
      List.iter remove (output_paths canonical_output true @ output_paths legacy_output true))
    (fun () ->
      write_binary program program_source;
      let canonical_code, canonical_stdout, _ =
        run_cli (canonical_claim_args canonical_output ~source:program ())
      in
      assert_bool "canonical route must reject PROGRAM" (canonical_code <> 0);
      assert_equal "" canonical_stdout;
      assert_no_outputs canonical_output true;
      let legacy_code, legacy_stdout, legacy_stderr =
        run_cli [ "program"; "compile"; source_path; "-o"; legacy_output ]
      in
      assert_equal ~msg:"program alias refuses PARAMETER Claim with status 1"
        1 legacy_code;
      assert_equal ~msg:"program alias refusal stdout empty" "" legacy_stdout;
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the canonical refusal renders
         with the bare message under code ABAS-LOWER; the contract-route
         pointer below is what pins it. *)
      assert_bool "program alias refusal names the contract route"
        (code_present legacy_stderr "ABAS-LOWER"
         && find_substring legacy_stderr "contract compile --validator" 0
            <> None);
      assert_no_outputs legacy_output true;
      let accept_source =
        Filename.temp_file "adabasic-explicit-accept-" ".abas"
      in
      let accept_output = fresh_output () in
      Fun.protect
        ~finally:(fun () ->
          remove accept_source;
          List.iter remove (output_paths accept_output true))
        (fun () ->
          write_binary accept_source
            ("CONTRACT ExplicitAccept\nTARGET Cardano.PlutusV3\n"
             ^ "VALIDATOR Claim SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
          let accept_code, accept_stdout, _ =
            run_cli [ "compile"; accept_source; "-o"; accept_output ]
          in
          assert_bool "generic compile accepts honest ACCEPT CONTRACT"
            (accept_code = 0);
          assert_bool "ACCEPT compile emits summary or artifact"
            (accept_stdout <> "" || Sys.file_exists accept_output)))

let test_claim_default _ =
  let output = fresh_output () in
  let compiled = compile_claim () in
  let artifacts = bundle compiled () in
  Fun.protect
    ~finally:(fun () -> List.iter remove (output_paths output true))
    (fun () ->
      let code, stdout, _stderr = run_cli (claim_args output ()) in
      assert_equal 0 code;
      assert_files_equal output artifacts false;
      let stem = Filename.chop_suffix output ".uplc" in
      assert_bool "flat sidecar was not requested" (not (Sys.file_exists (stem ^ ".flat")));
      assert_bool "double sidecar was not requested"
        (not (Sys.file_exists (stem ^ ".double-cbor.hex")));
      assert_equal (expected_summary output artifacts) stdout)

let test_claim_emit_flat _ =
  let output = fresh_output () in
  let compiled = compile_claim () in
  let artifacts = bundle compiled ~emit_flat:true () in
  Fun.protect
    ~finally:(fun () -> List.iter remove (output_paths output true))
    (fun () ->
      let code, stdout, _stderr = run_cli (claim_args output ~emit_flat:true ()) in
      assert_equal 0 code;
      assert_files_equal output artifacts true;
      assert_equal (expected_summary output artifacts) stdout;
      match artifacts.F.flat, artifacts.F.double_cbor_hex with
      | Some flat, Some double ->
          assert_equal double (Cabol_common.Cip57.double_cbor_wrap_hex flat)
      | _ -> assert_failure "Claim flat bundle is incomplete")

let test_cancel_and_identity _ =
  let output = fresh_output () in
  let claim = bundle (compile_claim ()) ~emit_flat:true () in
  let cancel = bundle (compile_cancel ()) ~emit_flat:true () in
  Fun.protect
    ~finally:(fun () -> List.iter remove (output_paths output true))
    (fun () ->
      let code, stdout, _stderr = run_cli (cancel_args output ~emit_flat:true ()) in
      assert_equal 0 code;
      assert_files_equal output cancel true;
      assert_equal (expected_summary output cancel) stdout;
      assert_bool "validator identities differ"
        (claim.F.validator_name <> cancel.F.validator_name);
      assert_bool "build fingerprints differ"
        (claim.F.build_fingerprint <> cancel.F.build_fingerprint);
      assert_bool "policy identities differ"
        (claim.F.policy_identity <> cancel.F.policy_identity))

let run_twice args output emit_flat =
  let code_a, stdout_a, _ = run_cli args in
  let files_a = List.map read (output_paths output emit_flat) in
  let code_b, stdout_b, _ = run_cli args in
  let files_b = List.map read (output_paths output emit_flat) in
  assert_equal 0 code_a;
  assert_equal 0 code_b;
  assert_equal stdout_a stdout_b;
  assert_equal files_a files_b

let test_determinism_both_validators _ =
  let claim_output = fresh_output () in
  let cancel_output = fresh_output () in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove (output_paths claim_output true @ output_paths cancel_output true))
    (fun () ->
      run_twice (claim_args claim_output ~emit_flat:true ()) claim_output true;
      run_twice (cancel_args cancel_output ~emit_flat:true ()) cancel_output true)

let test_parallel_public_compile_contract ~label ~expected_stderr make_args =
  let baseline = fresh_output () in
  let worker_count = 8 in
  let workers = List.init worker_count (fun _ -> fresh_output ()) in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun output -> List.iter remove (output_paths output true))
        (baseline :: workers))
    (fun () ->
      let baseline_status, baseline_stdout, baseline_stderr =
        run_cli (make_args baseline)
      in
      assert_equal ~msg:(label ^ " baseline status") 0 baseline_status;
      assert_equal ~msg:(label ^ " baseline stderr") expected_stderr baseline_stderr;
      assert_equal baseline (summary_field "output" baseline_stdout);
      let baseline_fingerprint =
        summary_field "build_fingerprint" baseline_stdout
      in
      let baseline_policy = summary_field "policy_identity" baseline_stdout in
      assert_bool (label ^ " baseline build_fingerprint is nonempty")
        (baseline_fingerprint <> "");
      assert_bool (label ^ " baseline policy_identity is nonempty")
        (baseline_policy <> "");
      let baseline_pretty = read baseline in
      let baseline_compact =
        read (Filename.chop_suffix baseline ".uplc" ^ ".compact.uplc")
      in
      let baseline_map = read (baseline ^ ".map") in
      let decoded_map =
        match
          Cabol_backend.Source_map_v3.decode
            ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty
            baseline_map
        with
        | Ok value -> value
        | Error error ->
            assert_failure
              (Cabol_backend.Source_map_v3.error_to_string error)
      in
      assert_bool (label ^ " baseline map has named mappings")
        (decoded_map.named_mappings <> []);
      let expected_source = normalized_path source_path in
      List.iter
        (fun (mapping : Cabol_backend.Source_map_v3.named_mapping) ->
          assert_equal expected_source (normalized_path mapping.source))
        decoded_map.named_mappings;
      let jobs =
        List.map
          (fun output -> Domain.spawn (fun () -> run_cli (make_args output)))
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
                (Printf.sprintf "%s worker %s raised: %s" label output
                   (Printexc.to_string exn))
          | `Completed (output, (status, stdout, stderr)) ->
              assert_equal ~msg:(label ^ " worker status: " ^ output) 0 status;
              assert_equal ~msg:(label ^ " worker stderr: " ^ output) expected_stderr stderr;
              assert_equal output (summary_field "output" stdout);
              assert_equal baseline_fingerprint
                (summary_field "build_fingerprint" stdout);
              assert_equal baseline_policy (summary_field "policy_identity" stdout);
              assert_equal baseline_pretty (read output);
              assert_equal baseline_compact
                (read (Filename.chop_suffix output ".uplc"
                       ^ ".compact.uplc"));
              assert_equal baseline_map (read (output ^ ".map")))
        results)

let test_parallel_canonical_compile_contract _ =
  (* Ruling 25 (C16): successful compiles are silent. *)
  test_parallel_public_compile_contract ~label:"Claim"
    ~expected_stderr:""
    (fun output -> claim_args output ());
  test_parallel_public_compile_contract ~label:"Cancel"
    ~expected_stderr:""
    (fun output -> cancel_args output ())

let count_substring text needle =
  let rec loop start count =
    match find_substring text needle start with
    | None -> count
    | Some index -> loop (index + String.length needle) (count + 1)
  in
  loop 0 0

let test_command_help _ =
  let code, _stdout, stderr = run_cli ["help"] in
  assert_equal 0 code;
  List.iter
    (fun form ->
      assert_bool ("missing compile-contract help form: " ^ form)
        (find_substring stderr form 0 <> None))
    (* PRE-CAMPAIGN-DRIFT 2, re-pin with rationale: the forms naming
       --validator Claim/Cancel advertised a closed factory enum, which
       GEN-9's honesty contract forbids (--validator NAME is a source
       identifier). Help must show the generic NAME forms plus the program
       alias and the canonical-route note. *)
    [ "adabasic compile-contract FILE.abas --validator NAME -o OUT.uplc";
      "adabasic contract compile FILE.abas --validator NAME [policy flags] -o OUT.uplc";
      "adabasic program compile FILE.abas";
      "existing generic commands use the canonical CONTRACT route" ];
  List.iter
    (fun owner ->
      assert_bool
        ("help must not advertise factory validator " ^ owner)
        (find_substring stderr owner 0 = None))
    [ "--validator Vesting"; "--validator Claim"; "--validator Cancel";
      "--validator Authorize" ];
  List.iter
    (fun sentence -> assert_equal 1 (count_substring stderr sentence))
    [ "compile-contract writes OUT.uplc, OUT.compact.uplc, and OUT.uplc.map.";
      "--emit-flat additionally writes OUT.flat and OUT.double-cbor.hex." ]

let json_string_field text key =
  match find_substring text (Printf.sprintf "\"%s\"" key) 0 with
  | None -> None
  | Some start ->
      let rec value_start index =
        if index >= String.length text then None
        else if text.[index] = ':' then
          let rec skip cursor =
            if cursor < String.length text
               && (text.[cursor] = ' ' || text.[cursor] = '\t')
            then skip (cursor + 1) else Some cursor
          in
          skip (index + 1)
        else value_start (index + 1)
      in
      let first =
        match value_start (start + String.length key + 2) with
        | Some index -> index
        | None -> String.length text
      in
      if first >= String.length text || text.[first] <> '"' then None
      else
        let rec finish index escaped =
          if index >= String.length text then None
          else if text.[index] = '"' && not escaped then
            Some (String.sub text (first + 1) (index - first - 1))
          else
            finish (index + 1) (text.[index] = '\\' && not escaped)
        in
        finish (first + 1) false

let json_string_array text key =
  match find_substring text (Printf.sprintf "\"%s\"" key) 0 with
  | None -> None
  | Some start ->
      let rec array_start index =
        if index >= String.length text then None
        else if text.[index] = '[' then Some index
        else array_start (index + 1)
      in
      let first =
        match array_start (start + String.length key + 2) with
        | Some index -> index + 1
        | None -> String.length text
      in
      let rec loop index acc =
        if index >= String.length text then None
        else if text.[index] = ']' then Some (List.rev acc)
        else if text.[index] = '"' then
          let rec finish cursor =
            if cursor >= String.length text then None
            else if text.[cursor] = '"' && text.[cursor - 1] <> '\\' then
              Some (String.sub text (index + 1) (cursor - index - 1), cursor + 1)
            else finish (cursor + 1)
          in
          (match finish (index + 1) with
           | None -> None
           | Some (value, next) -> loop next (value :: acc))
        else loop (index + 1) acc
      in
      loop first []

let test_map_is_exact_and_structural _ =
  let compiled = compile_claim_o1 () in
  let artifacts = bundle compiled () in
  let evidence = F.artifact_evidence compiled in
  match evidence.F.source_map, json_string_field artifacts.F.source_map "mappings",
        json_string_array artifacts.F.source_map "sources",
        json_string_array artifacts.F.source_map "names" with
  | Some evidence_map, Some mappings, Some [source_name], Some names ->
      assert_equal evidence_map artifacts.F.source_map;
      assert_equal source_path source_name;
      assert_bool "V3 mappings are nonempty" (mappings <> "");
      assert_bool "generated names are present" (evidence.F.generated_names <> []);
      List.iter
        (fun generated -> assert_bool "generated name is not in names"
           (List.mem generated names)) evidence.F.generated_names;
      List.iter
        (fun location -> assert_bool "generated location has no generated name"
           (List.mem location.F.name evidence.F.generated_names))
        evidence.F.generated_locations;
      let expected_validity_names =
        List.map
          (fun role ->
            generated_name ~scope:"adabasic-a4g-fc05-claim" ~site:"validity"
              ~role)
          [ "validity_range_tag_k"; "validity_range_tag";
            "validity_range_tag_equals_k"; "validity_range_tag_equals" ]
      in
      let expected_emitted_validity_names =
        [ List.nth expected_validity_names 1; List.nth expected_validity_names 3 ]
      in
      assert_equal expected_emitted_validity_names
        (List.filter (fun name -> List.mem name expected_emitted_validity_names)
           evidence.F.generated_names);
      let validity_site =
        match List.find_opt (fun site -> site.F.name = "validity") evidence.F.semantic_sites with
        | Some site -> site
        | None -> assert_failure "missing FC05 validity semantic site"
      in
      let validity_locations =
        List.filter
          (fun site -> List.mem site.F.name expected_validity_names)
          evidence.F.generated_locations
      in
      assert_equal expected_emitted_validity_names
        (List.map (fun site -> site.F.name) validity_locations);
      List.iter
        (fun site -> assert_equal validity_site.F.span site.F.span)
        validity_locations;
      let raw_validity_names =
        List.filter
          (fun name -> List.mem name expected_validity_names)
          evidence.F.generated_use_names
      in
      assert_equal expected_validity_names raw_validity_names;
      let raw_validity_locations =
        List.filter
          (fun site -> List.mem site.F.name expected_validity_names)
          evidence.F.generated_use_locations
      in
      assert_equal expected_validity_names
        (List.map (fun site -> site.F.name) raw_validity_locations);
      List.iter
        (fun site -> assert_equal validity_site.F.span site.F.span)
        raw_validity_locations
  | _ -> assert_failure "source map lacks structural V3 fields"

let context ?(signers = []) ?(validity_lower = 100) ?addresses ~credential
    outputs =
  let output_addrs =
    match addresses with
    | Some pairs -> pairs
    | None -> List.map (fun amount -> (credential, amount)) outputs
  in
  let fixture =
    Cabol_kernel.Sc_fixture.Spending
      { tx_id = "a4g-cli"; out_index = 0; redeemer_int = 0;
        deadline_posix_ms = 100; lovelace_have = 0; lovelace_need = 0;
        datum_beneficiary = credential }
  in
  (* S1 ABI migration: the shared paid walk decodes real Map Values. *)
  Cabol_kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada
    ~output_lovelaces:outputs ~output_addrs ~signatories:signers
    ~validity_lower fixture

let replace_nth index replacement values =
  List.mapi (fun current value -> if current = index then replacement else value) values

let replace_validity_range_tag tag context =
  match context with
  | U.Constr (context_tag, U.Constr (txinfo_tag, fields) :: tail) ->
      let replacement =
        match List.nth_opt fields 7 with
        | Some (U.Constr (_, range_fields)) -> U.Constr (Z.of_int tag, range_fields)
        | Some _ -> assert_failure "fixture validity range was not a Constr"
        | None -> assert_failure "fixture did not contain a validity range field"
      in
      U.Constr
        (context_tag, U.Constr (txinfo_tag, replace_nth 7 replacement fields) :: tail)
  | _ -> assert_failure "fixture did not have the expected ScriptContext shape"

let malformed_rows context rows =
  match context with
  | U.Constr (context_tag,
              U.Constr (txinfo_tag, first :: second :: _old :: rest) :: tail) ->
      U.Constr (context_tag,
                U.Constr (txinfo_tag, first :: second :: U.DataList rows :: rest) :: tail)
  | _ -> assert_failure "unexpected ScriptContext fixture shape"

let accepted compiled data =
  match F.evaluate_data compiled data with
  | Ok outcome -> E.is_unit_success outcome
  | Error error -> assert_failure (F.error_to_string error)

let test_direct_runtime_matrix_without_recompile _ =
  let claim = compile_claim () in
  let cancel = compile_cancel () in
  let claim_output = fresh_output () in
  let cancel_output = fresh_output () in
  let beneficiary_key = Bytes.to_string beneficiary in
  let custodian_key = Bytes.to_string custodian in
  let claim_context ?(signers = [beneficiary_key]) ?(validity_lower = 100)
      ?addresses outputs =
    context ~credential:beneficiary_key ~signers ~validity_lower ?addresses
      outputs
  in
  let cancel_context ?(signers = [custodian_key]) () =
    context ~credential:custodian_key ~signers []
  in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        (output_paths claim_output false @ output_paths cancel_output false))
    (fun () ->
      let claim_artifacts = bundle claim () in
      let cancel_artifacts = bundle cancel () in
      let claim_code, _, claim_error =
        run_cli (claim_args claim_output ())
      in
      assert_equal ~msg:claim_error 0 claim_code;
      assert_files_equal claim_output claim_artifacts false;
      let cancel_code, _, cancel_error =
        run_cli (cancel_args cancel_output ())
      in
      assert_equal ~msg:cancel_error 0 cancel_code;
      assert_files_equal cancel_output cancel_artifacts false;
      assert_bool "Claim accepts" (accepted claim (claim_context [10]));
      assert_bool "Claim underpay rejects" (not (accepted claim (claim_context [9])));
      assert_bool "Claim missing signer rejects"
        (not (accepted claim (claim_context ~signers:[] [10])));
      assert_bool "Claim early validity rejects"
        (not (accepted claim (claim_context ~validity_lower:99 [10])));
      assert_bool "Claim wrong validity range tag rejects or fails closed"
        (not (accepted claim
                (replace_validity_range_tag 1 (claim_context [10]))));
      let malformed = U.Constr (Z.zero, [U.B (Bytes.of_string "malformed")]) in
      assert_bool "Claim malformed row rejects"
        (not (accepted claim (malformed_rows (claim_context []) [malformed])));
      (* Ruling 23, 2026-10-14: claim.abas omits UP TO, so output 9 is
         read. The first eight pay a different key with distinct amounts.
         A walk that stopped at eight would miss the payment, and identical
         rows would collapse under the paid-to Set. *)
      let other = String.make 28 '\001' in
      let ninth_paid =
        List.init 9 (fun index ->
            if index = 8 then (beneficiary_key, 10) else (other, index + 1))
      in
      assert_bool "Claim ninth output is read"
        (accepted claim
           (claim_context ~addresses:ninth_paid (List.map snd ninth_paid)));
      let unpaid = List.init 9 (fun index -> (other, index + 1)) in
      assert_bool "Claim nine unpaid outputs reject"
        (not
           (accepted claim
              (claim_context ~addresses:unpaid (List.map snd unpaid))));
      let signed_cancel_context = cancel_context () in
      assert_bool "Cancel accepts" (accepted cancel signed_cancel_context);
      assert_bool "Cancel ignores wrong validity range tag when Claim is not run"
        (accepted cancel (replace_validity_range_tag 1 signed_cancel_context));
      assert_bool "Cancel missing custodian rejects"
        (not (accepted cancel (cancel_context ~signers:[] ())));
      assert_bool "Cancel malformed context rejects"
        (not (accepted cancel (U.B (Bytes.of_string "malformed")))))

let code_prefix stderr code =
  let prefix = "[" ^ code ^ "]" in
  String.length stderr >= String.length prefix
  && String.sub stderr 0 (String.length prefix) = prefix

let test_ordinary_commands_accept_canonical_contract _ =
  let canonical = Filename.temp_file "adabasic-a4g-contract-route-" ".abas" in
  let output = fresh_output () in
  let canonical_source =
    "\n\n' CONTRACT in an apostrophe comment\nREM CONTRACT in a REM comment\n"
    ^ "cOnTrAcT Routed\nTARGET Cardano.PlutusV3\n"
    ^ "VALIDATOR Claim SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  Fun.protect
    ~finally:(fun () -> remove canonical; List.iter remove (output_paths output true))
    (fun () ->
      write_binary canonical canonical_source;
      let cases =
        [ ("compile",
           ["compile"; canonical; "-o"; output; "--source-map"; "--blueprint"], 0);
          ("check", ["check"; canonical], 0);
          ("cost", ["cost"; canonical], 0);
          ("eval", ["eval"; canonical], 0) ]
      in
      List.iter
        (fun (command, args, expected_status) ->
          let status, stdout, stderr = run_cli args in
          assert_equal ~msg:(command ^ " status") expected_status status;
          assert_bool (command ^ " succeeds on honest ACCEPT CONTRACT")
            (status = 0 && (stdout <> "" || stderr = "")))
        cases)

let test_ordinary_program_route_characterizations _ =
  let baseline_program =
    Filename.temp_file "adabasic-a4g-program-baseline-" ".abas"
  in
  let program_with_contract_path =
    Filename.temp_file "adabasic-a4g-CONTRACT-program-" ".abas"
  in
  let later_contract = Filename.temp_file "adabasic-a4g-later-contract-" ".abas" in
  let baseline_output = fresh_output () in
  let program_output = fresh_output () in
  let later_output = fresh_output () in
  Fun.protect
    ~finally:(fun () ->
      remove baseline_program;
      remove program_with_contract_path;
      remove later_contract;
      List.iter remove
        (output_paths baseline_output true @ output_paths program_output true
         @ output_paths later_output true))
    (fun () ->
      let clean_program_source =
        "PROGRAM RouteProgram\nDIM amount AS INT = 5\n"
        ^ "REQUIRE amount > 0\nACCEPT\n"
      in
      let commented_program_source =
        "' CONTRACT mentioned in a comment\nREM CONTRACT mentioned again\n"
        ^ clean_program_source
      in
      write_binary baseline_program clean_program_source;
      write_binary program_with_contract_path commented_program_source;
      let baseline = run_cli ["compile"; baseline_program; "-o"; baseline_output] in
      let program =
        run_cli ["compile"; program_with_contract_path; "-o"; program_output]
      in
      assert_equal ~msg:"baseline PROGRAM status" 1 (let code, _, _ = baseline in code);
      assert_equal ~msg:"PROGRAM path/comment status" 1
        (let code, _, _ = program in code);
      let _, baseline_stdout, baseline_stderr = baseline in
      let _, program_stdout, program_stderr = program in
      assert_equal ~msg:"PROGRAM stdout unchanged" baseline_stdout program_stdout;
      assert_equal ~msg:"PROGRAM stderr unchanged" baseline_stderr program_stderr;
      assert_equal ~msg:"PROGRAM retire diagnostic" (legacy_retire "compile") baseline_stderr;
      write_binary later_contract
        "PROGRAM LaterContract\nACCEPT\nCONTRACT Later\n";
      let status, stdout, stderr =
        run_cli ["compile"; later_contract; "-o"; later_output]
      in
      assert_equal ~msg:"later CONTRACT keeps legacy status" 1 status;
      assert_equal ~msg:"later CONTRACT emits no stdout" "" stdout;
      assert_equal ~msg:"later CONTRACT retire diagnostic" (legacy_retire "compile") stderr;
      assert_no_outputs later_output true)

let test_rejection_matrix _ =
  let output_for () = fresh_output () in
  let run_case name args expected =
    let output = output_for () in
    let code, _stdout, stderr = run_cli (args output) in
    assert_bool (name ^ " should fail") (code <> 0);
    assert_bool (name ^ " error code") (code_prefix stderr expected);
    assert_no_outputs output true
  in
  let claim_full output = claim_args output () in
  let cancel_full output = cancel_args output () in
  let without_pair flag value args =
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
  let without_source args =
    match args with
    | "compile-contract" :: current :: rest when current = source_path ->
        "compile-contract" :: rest
    | _ -> args
  in
  let append tail output = (claim_full output) @ tail in
  run_case "unknown validator"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Unknown"; "-o"; output])
    "ABAS-CLI-CONTRACT-VALIDATOR";
  run_case "missing source"
    (fun output -> without_source (claim_full output))
    "ABAS-CLI-CONTRACT-SOURCE";
  run_case "missing validator"
    (fun output -> ["compile-contract"; source_path; "--beneficiary-hex"; beneficiary_hex;
                    "--deadline"; "100"; "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-VALIDATOR";
  run_case "missing output"
    (fun output -> without_pair "-o" output (claim_full output))
    "ABAS-CLI-CONTRACT-OUTPUT";
  run_case "duplicate validator" (fun output -> append ["--validator"; "Claim"] output)
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "duplicate beneficiary" (fun output -> append ["--beneficiary-hex"; beneficiary_hex] output)
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "duplicate deadline" (fun output -> append ["--deadline"; "100"] output)
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "duplicate minimum" (fun output -> append ["--minimum"; "10"] output)
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "duplicate custodian"
    (fun output -> (cancel_full output) @ ["--custodian-hex"; custodian_hex])
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "duplicate output" (fun output -> append ["-o"; output] output)
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "duplicate emit-flat" (fun output -> append ["--emit-flat"; "--emit-flat"] output)
    "ABAS-CLI-CONTRACT-DUPLICATE";
  run_case "Claim missing beneficiary"
    (fun output -> without_pair "--beneficiary-hex" beneficiary_hex (claim_full output))
    "ABAS-CLI-CONTRACT-MISSING";
  run_case "Claim missing deadline"
    (fun output -> without_pair "--deadline" "100" (claim_full output))
    "ABAS-CLI-CONTRACT-MISSING";
  run_case "Claim missing minimum"
    (fun output -> without_pair "--minimum" "10" (claim_full output))
    "ABAS-CLI-CONTRACT-MISSING";
  run_case "Cancel missing custodian"
    (fun output -> without_pair "--custodian-hex" custodian_hex (cancel_full output))
    "ABAS-CLI-CONTRACT-MISSING";
  run_case "Claim cross leg"
    (fun output -> append ["--custodian-hex"; custodian_hex] output)
    "ABAS-CLI-CONTRACT-CROSS-VALIDATOR";
  run_case "Cancel cross leg"
    (fun output -> (cancel_full output) @ ["--minimum"; "10"])
    "ABAS-CLI-CONTRACT-CROSS-VALIDATOR";
  run_case "bad hex character"
    (fun output ->
      let args = claim_full output in
      let rec replace acc = function
        | [] -> List.rev acc
        | "--beneficiary-hex" :: _ :: rest ->
            List.rev_append acc ("--beneficiary-hex" ::
                                  ("z" ^ String.sub beneficiary_hex 1 55) :: rest)
        | item :: rest -> replace (item :: acc) rest
      in
      replace [] args)
    "ABAS-CLI-CONTRACT-HEX";
  run_case "odd hex"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; String.sub beneficiary_hex 0 55;
                    "--deadline"; "100"; "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-HEX";
  run_case "short hex"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; String.sub beneficiary_hex 0 54;
                    "--deadline"; "100"; "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-HEX";
  run_case "wrong length hex"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; beneficiary_hex ^ "00";
                    "--deadline"; "100"; "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-HEX";
  run_case "negative integer"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; beneficiary_hex; "--deadline"; "-1";
                    "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-INTEGER";
  run_case "non-integer"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; beneficiary_hex; "--deadline"; "1.0";
                    "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-INTEGER";
  run_case "too-large integer"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; beneficiary_hex;
                    "--deadline"; "999999999999999999999999999999";
                    "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-INTEGER";
  run_case "extremely long integer"
    (fun output -> ["compile-contract"; source_path; "--validator"; "Claim";
                    "--beneficiary-hex"; beneficiary_hex; "--deadline";
                    String.make 100_000 '9'; "--minimum"; "10"; "-o"; output])
    "ABAS-CLI-CONTRACT-INTEGER";
  run_case "unknown flag" (fun output -> append ["--unknown"] output)
    "ABAS-CLI-CONTRACT-FLAG";
  run_case "extra positional" (fun output -> append ["extra.abas"] output)
    "ABAS-CLI-CONTRACT-POSITIONAL";
  run_case "output suffix" (fun output ->
    let invalid = Filename.chop_suffix output ".uplc" ^ ".out" in
    ["compile-contract"; source_path; "--validator"; "Claim";
     "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100";
     "--minimum"; "10"; "-o"; invalid])
    "ABAS-CLI-CONTRACT-OUTPUT"

let test_aliases_and_preflight _ =
  let stem = Filename.temp_file "adabasic-a4g-alias-" ".seed" in
  remove stem;
  let output = stem ^ ".uplc" in
  let aliases = [ output; stem ^ ".compact.uplc"; output ^ ".map";
                  stem ^ ".flat"; stem ^ ".double-cbor.hex" ] in
  Fun.protect
    ~finally:(fun () -> List.iter remove aliases)
    (fun () ->
      List.iter
        (fun source_alias ->
          write_binary source_alias source;
          let code, _stdout, stderr =
            run_cli (claim_args output ~emit_flat:true ~source:source_alias ())
          in
          assert_bool "aliased input fails" (code <> 0);
          assert_bool "aliased input code"
            (code_prefix stderr "ABAS-CLI-CONTRACT-INPUT-OUTPUT");
          remove source_alias;
          assert_no_outputs output true)
        aliases;
      write_binary output "sentinel";
      let compact = stem ^ ".compact.uplc" in
      Unix.mkdir compact 0o700;
      let code, _stdout, stderr = run_cli (claim_args output ()) in
      assert_bool "destination preflight fails" (code <> 0);
      assert_bool ("destination preflight code: " ^ stderr)
        (code_present stderr "ABAS-CLI-CONTRACT-WRITE");
      assert_equal "sentinel" (read output);
      assert_bool "map was not created" (not (Sys.file_exists (output ^ ".map")));
      Unix.rmdir compact;
      remove output)

let test_source_and_legacy_rejection _ =
  let malformed = Filename.temp_file "adabasic-a4g-malformed-" ".abas" in
  let output = fresh_output () in
  Fun.protect
    ~finally:(fun () -> remove malformed; List.iter remove (output_paths output false))
    (fun () ->
      write_binary malformed "CONTRACT Broken\n";
      let code, _stdout, stderr =
        run_cli ["compile-contract"; malformed; "--validator"; "Claim";
                 "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100";
                 "--minimum"; "10"; "-o"; output]
      in
      assert_bool "malformed source fails" (code <> 0);
      assert_bool "exact malformed source diagnostic"
        (let prefix = malformed ^ ":1:1: [ABAS-E2105]" in
         String.length stderr >= String.length prefix
         && String.sub stderr 0 (String.length prefix) = prefix);
      assert_no_outputs output false;
      let generic_code, generic_stdout, generic_stderr =
        run_cli ["compile"; source_path; "-o"; output]
      in
      assert_equal ~msg:"PARAMETER Claim refused on generic compile with status 1"
        1 generic_code;
      assert_equal ~msg:"generic Claim refusal stdout empty" "" generic_stdout;
      (* Lane 99 item 4 (DEBT-DEFECTS-3): the canonical refusal renders
         with the bare message under code ABAS-LOWER; the contract-route
         pointer below is what pins it. *)
      assert_bool "generic refusal names the contract route"
        (code_present generic_stderr "ABAS-LOWER"
         && find_substring generic_stderr "contract compile --validator" 0
            <> None);
      assert_no_outputs output false;
      let typed_code, _typed_stdout, _typed_stderr =
        run_cli (canonical_claim_args output ~source:source_path ())
      in
      assert_bool "compile-contract still accepts PARAMETER Claim" (typed_code = 0);
      remove output;
      remove (output ^ ".map");
      remove (output ^ ".compact.uplc"))

let suite = "a4g-fc05-cli" >::: [
  "Claim default artifacts" >:: test_claim_default;
  "Claim emit-flat artifacts and summary" >:: test_claim_emit_flat;
  "Cancel artifacts and identities" >:: test_cancel_and_identity;
  "Claim and Cancel determinism" >:: test_determinism_both_validators;
  "parallel Claim and Cancel compile-contract" >:: test_parallel_canonical_compile_contract;
  "explicit canonical route parity" >:: test_explicit_canonical_route_parity;
  "explicit legacy route parity" >:: test_explicit_legacy_route_parity;
  "explicit routes reject opposite surfaces" >:: test_explicit_routes_reject_opposite_surfaces;
  "command help" >:: test_command_help;
  "structural source map equality" >:: test_map_is_exact_and_structural;
  "direct runtime matrices" >:: test_direct_runtime_matrix_without_recompile;
  "configuration rejection matrix" >:: test_rejection_matrix;
  "ordinary commands accept canonical CONTRACT check route"
    >:: test_ordinary_commands_accept_canonical_contract;
  "ordinary PROGRAM route characterizations" >:: test_ordinary_program_route_characterizations;
  "destination aliases and preflight" >:: test_aliases_and_preflight;
  "source and legacy rejection" >:: test_source_and_legacy_rejection;
]

let () = run_test_tt_main suite
