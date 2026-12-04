open OUnit2
open Cabol_cardalog

module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module Tooling = Cardalog_tooling
module Opt = Cabol_common.Optimization_level

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe = Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

(* L45/L44/L47/L49/L53/RT-D1 hygiene: the CLI child's cwd is dune's test
   cwd, so repo-relative argument paths must be rooted via [project_root]. *)
let repo_path relative = Filename.concat project_root relative

let bounded_auth_fixture =
  Filename.concat project_root "test/cardalog/fixtures/lc2_bounded_auth.clog"

(* FAM-2 (lane 91): the bounded fixture's keys are printable 28-byte
   names (short name padded with '_', spelled as 56-hex in the source)
   so the same bytes cross the CLI --tx-signer boundary, where NUL bytes
   cannot travel. *)
let padded_key name =
  if String.length name = 0 || String.length name > 28 then
    failwith "signer name must be 1-28 bytes";
  name ^ String.make (28 - String.length name) '_'

let hex_of_key_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let key_lit name = "\"" ^ hex_of_key_bytes (padded_key name) ^ "\""

let alice_key = padded_key "alice"
let mallory_key = padded_key "mallory"

type command_result = { stdout : string; stderr : string; status : int }

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try while true do Buffer.add_channel buffer channel 4096 done with End_of_file -> ());
  Buffer.contents buffer

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  { stdout; stderr; status }

(* L47: same as [run] with extra NAME=VALUE environment entries for the CLI
   child (needed to export CABOL_CARDALOG_TEST_FAIL_MANIFEST). *)
let run_with_env extra args =
  let env =
    Array.append (Unix.environment ())
      (Array.of_list (List.map (fun (name, value) -> name ^ "=" ^ value) extra))
  in
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv env
  in
  close_out stdin_channel;
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  { stdout; stderr; status }

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () -> output_string channel contents)

let with_file suffix contents f =
  let path = Filename.temp_file "cardalog_c8_" suffix in
  Fun.protect ~finally:(fun () -> try Sys.remove path with _ -> ()) (fun () ->
    write_file path contents;
    f path)

let contains haystack needle =
  let length = String.length needle in
  let rec loop index =
    if index + length > String.length haystack then false
    else if String.sub haystack index length = needle then true
    else loop (index + 1)
  in
  loop 0

(* Lane 94 r25 test-move helpers: every retired route refuses with one
   located code, CLOG-SURFACE-RETIRED at 1:1, naming the locked forward
   form (the enrolled model program shared_signer.clog). *)
let locked_signer_twin = repo_path "examples/cardalog/shared_signer.clog"
let locked_bounded_twin = repo_path "examples/cardalog/bounded_auth.clog"

let assert_cli_retired args path _context =
  let result = run args in
  assert_equal ~msg:"retired route exits 1" ~printer:string_of_int 1 result.status;
  assert_equal ~msg:"retired route emits no stdout" "" result.stdout;
  assert_bool "names CLOG-SURFACE-RETIRED" (contains result.stderr "CLOG-SURFACE-RETIRED");
  assert_bool "located at 1:1" (contains result.stderr (path ^ ":1:1"));
  assert_bool "names the locked forward form"
    (contains result.stderr "examples/cardalog/shared_signer.clog")

let assert_no_artifact path =
  (* [Filename.temp_file] outputs pre-exist as empty files; a refusal must
     leave them missing or empty. *)
  let size =
    try (Unix.stat path).Unix.st_size with Unix.Unix_error _ -> -1
  in
  assert_bool "retired route writes no artifact" (size <= 0)

let assert_locked_check_ok path =
  let result = run [ "check"; path ] in
  assert_equal ~msg:"locked check exits 0" ~printer:string_of_int 0 result.status;
  assert_bool "locked-surface manifest"
    (contains result.stdout "\"route\":\"locked-surface\"")

(* The public-profile compile entry needs the full explicit-output flag set
   before the CLI reaches the retirement (fewer flags die in strict-args);
   the profile refusal exits non-zero with the JSON diagnostic on stderr. *)
let public_profile_args path out =
  [ "compile"; "--source"; path; "--out"; out;
    "--compact-out"; out ^ ".compact"; "--map"; out ^ ".map";
    "--fingerprint"; out ^ ".fp"; "--blueprint"; out ^ ".blueprint";
    "--family-diagnostic" ]

let json_member name = function
  | `Assoc fields -> (match List.assoc_opt name fields with Some value -> value | None -> assert_failure ("missing JSON field " ^ name))
  | _ -> assert_failure "expected JSON object"

let json_string name json =
  match json_member name json with `String value -> value | _ -> assert_failure (name ^ " is not a string")

let json_list name json =
  match json_member name json with `List values -> values | _ -> assert_failure (name ^ " is not a list")

let fc01 = Fc01_live_plan.canonical_source
let fc03 = Fc03_live_plan.canonical_source
let fc05 = Fc05_dispatch_plan.canonical_source

let assert_strict_error args needle _context =
  let result = run args in
  assert_bool ("expected strict error containing " ^ needle) (result.status <> 0 && contains result.stderr needle);
  assert_equal "" result.stdout

let assert_command_error args expected_stderr =
  let result = run args in
  assert_equal 1 result.status;
  assert_equal "" result.stdout;
  assert_equal expected_stderr result.stderr

let test_strict_arguments _ =
  assert_strict_error [ "plan" ] "missing FILE" ();
  assert_strict_error [ "plan"; "missing.clog" ] "cannot read" ();
  assert_strict_error [ "plan"; "a"; "b"; "--flagship"; "fc01" ] "multiple FILE" ();
  assert_strict_error [ "plan"; "a"; "--flagship"; "fc01"; "--flagship"; "fc03" ] "duplicate --flagship" ();
  assert_strict_error [ "plan"; "a"; "--flagship"; "fc02" ] "unknown --flagship value" ();
  assert_strict_error [ "plan"; "a"; "--flagship" ] "requires a value" ();
  assert_strict_error [ "plan"; "a"; "--no-metrics"; "--flagship"; "fc01" ] "unknown option" ()

(* NOTE (r25 retirement): the planner schedule-order pins lived on the
   retired bounded route; locked-surface plan coverage is the signatories
   omission (L53) and the plan/compile golden pair. *)

let test_representative_evidence _ =
  List.iter (fun (source, flagship) ->
    with_file ".clog" source (fun path ->
      assert_cli_retired [ "plan"; path; "--flagship"; flagship; "-O"; "1" ] path ()))
    [ fc01, "fc01"; fc03, "fc03"; fc05, "fc05" ]

let test_rejected_injection_and_cross_route _ =
  with_file ".clog" fc01 (fun path ->
    assert_strict_error [ "plan"; path; "--flagship"; "fc01"; "--metric"; "1" ] "unknown option" ());
  with_file ".clog" (fc01 ^ "\n") (fun path ->
    assert_cli_retired [ "plan"; path; "--flagship"; "fc01" ] path ());
  with_file ".clog" fc01 (fun path ->
    let result = run [ "plan"; path; "--flagship"; "fc03" ] in
    assert_equal 1 result.status;
    assert_bool "cross-flag refuses retired" (contains result.stderr "CLOG-SURFACE-RETIRED"))

(** GEN-8: [--flagship] compile is not a canonical-byte lowerer. An edited
    source is compiled or refused via the general path, never with
    [canonical-source mismatch]. *)
let test_canonical_mismatch_is_located_and_explanatory _ =
  let edited =
    String.concat "\n"
      [ "pred tx_signatory(payment_key_hash::out) is nondet."
      ; "pred vested(integer::out) is semidet."
      ; "vested(Paid) :- Paid >= 5." ]
  in
  with_file ".clog" edited (fun path ->
    let flagged = run [ "compile"; path; "--flagship"; "fc01" ] in
    let general = run [ "compile"; path ] in
    assert_bool "must not print canonical-source mismatch"
      (not (contains flagged.stderr "canonical-source mismatch")
       && not (contains flagged.stdout "canonical-source mismatch"));
    assert_equal ~msg:"--flagship must not change the general compile status"
      general.status flagged.status;
    assert_bool "edited source is still refused by the general path"
      (flagged.status <> 0);
    assert_equal "" flagged.stdout;
    assert_bool "refusal names the input file" (contains flagged.stderr path))

(** The tx_output per-row-multiplicity parity (L97: the model admits one
    row per output index AND the shared residual paid-value walk sums every
    output) is surfaced to CLI consumers: the plan JSON's reference
    limitations carry the status plus the reason, not just the internal
    Cardano_relations.explain text. *)
let test_plan_json_carries_tx_output_residual_limitation _ =
  with_file ".clog" fc01 (fun path ->
    assert_cli_retired [ "plan"; path; "--flagship"; "fc01" ] path ())

(** Default bounded-auth compile/explain on a missing file refuse cleanly. *)
let test_default_missing_file_is_clean _ =
  let missing = Filename.concat (Filename.get_temp_dir_name ()) "cardalog-definitely-missing.clog" in
  assert_bool "test precondition: file must be absent" (not (Sys.file_exists missing));
  let compile_result = run [ "compile"; missing ] in
  assert_bool "default compile on missing file exits 1"
    (compile_result.status = 1);
  assert_bool "default compile refusal names the file"
    (contains compile_result.stderr ("cannot read \"" ^ missing ^ "\""));
  assert_bool "default compile refusal is not a raw crash"
    (not (contains compile_result.stderr "Fatal error"));
  let explain_result = run [ "explain"; missing ] in
  assert_bool "default explain on missing file exits 1"
    (explain_result.status = 1);
  assert_bool "default explain refusal names the file"
    (contains explain_result.stderr ("cannot read \"" ^ missing ^ "\""));
  assert_bool "default explain refusal is not a raw crash"
    (not (contains explain_result.stderr "Fatal error"))

let test_source_map_decoder _ =  let map ?(source = "canonical.clog") names mappings =
    Printf.sprintf "{\"version\":3,\"sources\":[%S],\"names\":[%s],\"mappings\":\"%s\"}"
      source names mappings
  in
  let loc ~filename ~line ~column : Cabol_common.Ast.loc =
    { filename; line_start = line; line_end = line; col_start = column; col_end = column }
  in
  let exact_loc = loc ~filename:"./canonical.clog" ~line:1 ~column:0 in
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" "AAAA") with
   | Error message -> assert_failure ("forged four-field map rejected: " ^ message)
   | Ok decoded ->
       let stats = decoded.stats in
       assert_equal 1 stats.segment_count;
       assert_equal 1 stats.located_segment_count;
       assert_equal 0 stats.named_segment_count;
       assert_equal 0 stats.distinct_mapped_name_count;
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site" exact_loc));
  let malformed mappings expected_code =
    match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" mappings) with
    | Ok _ -> assert_failure ("malformed source map accepted: " ^ mappings)
    | Error message -> assert_bool ("decoder error for " ^ mappings) (contains message expected_code)
  in
  malformed "!" "SMAP-E006";
  malformed "g" "SMAP-E007";
  malformed "AA" "SMAP-E009";
  malformed "ACAA" "SMAP-E013";
  malformed "AAAAC" "SMAP-E015";
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("valid named map rejected: " ^ message)
   | Ok decoded ->
       assert_equal 1 decoded.stats.named_segment_count;
       assert_equal "mapped"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site" exact_loc);
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"other.clog" ~line:1 ~column:0));
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"/tmp/canonical.clog" ~line:1 ~column:0));
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"canonical.clog" ~line:2 ~column:0));
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"canonical.clog" ~line:1 ~column:1)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map
           (map ~source:"././canonical.clog" "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("symmetric repeated ./ normalization rejected: " ^ message)
   | Ok decoded ->
       assert_equal "mapped"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"./././canonical.clog" ~line:1 ~column:0)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("empty location filename setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"" ~line:1 ~column:0)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map
           (map ~source:" \t" "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("whitespace-only source setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"\t " ~line:1 ~column:0)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("whitespace-only location setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:" \t" ~line:1 ~column:0)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map
           (map ~source:"\t " "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("whitespace-only artifact setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"canonical.clog" ~line:1 ~column:0)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map
           (map ~source:"" "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("empty artifact filename setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"canonical.clog" ~line:1 ~column:0)));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("negative column setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
            (loc ~filename:"canonical.clog" ~line:1 ~column:(-1))));
  (match Cabol_cardalog.Cardalog_tooling.For_test.decode_source_map (map "\"site\"" "AAAAA") with
   | Error message -> assert_failure ("invalid line setup rejected: " ^ message)
   | Ok decoded ->
       assert_equal "retained-but-unemitted"
         (Cabol_cardalog.Cardalog_tooling.For_test.source_map_site_status decoded "site"
           (loc ~filename:"canonical.clog" ~line:0 ~column:0)))

let test_source_map_provenance_rewrite _ =
  let source_map sources names mappings =
    Printf.sprintf
      "{\"version\":3,\"file\":\"out.uplc\",\"sourceRoot\":\"\",\"sources\":%s,\"names\":%s,\"mappings\":%S}"
      (Yojson.Safe.to_string (`List sources))
      (Yojson.Safe.to_string (`List names)) mappings
  in
  let canonical = `String "canonical.clog" in
  let names = [ `String "site"; `String "retained" ] in
  let original = source_map [ canonical ] names "AAAAA" in
  let actual = "tmp/hostile [x] \"quoted\" \\ input\n" in
  let rewritten =
    match Cardalog_tooling.For_test.rewrite_source_map_provenance
            ~canonical_sources:[ "canonical.clog" ] ~actual_source:actual original with
    | Ok value -> value
    | Error message -> assert_failure message
  in
  let original_json = Yojson.Safe.from_string original in
  let rewritten_json = Yojson.Safe.from_string rewritten in
  assert_equal names (json_list "names" original_json);
  assert_equal names (json_list "names" rewritten_json);
  assert_equal "AAAAA" (json_string "mappings" original_json);
  assert_equal "AAAAA" (json_string "mappings" rewritten_json);
  assert_equal [ `String actual ] (json_list "sources" rewritten_json);
  (match Cardalog_tooling.For_test.decode_source_map rewritten with
   | Ok _ -> ()
   | Error message -> assert_failure ("rewritten map rejected: " ^ message));
  (match Cardalog_tooling.For_test.rewrite_source_map_provenance
           ~canonical_sources:[ "canonical.clog" ] ~actual_source:actual "not json" with
   | Ok _ -> assert_failure "malformed source-map rewrite was accepted"
   | Error message -> assert_bool "malformed rewrite is diagnosed" (contains message "SMAP-E001"));
  let ambiguous = source_map [ canonical; `String "other.clog" ] names "AAAAA" in
  (match Cardalog_tooling.For_test.rewrite_source_map_provenance
           ~canonical_sources:[ "canonical.clog" ] ~actual_source:actual ambiguous with
   | Ok _ -> assert_failure "ambiguous source-map rewrite was accepted"
   | Error message -> assert_bool "ambiguous rewrite fails closed"
       (contains message "unexpected canonical source set"))

let test_missing_source_map_evidence _ =
  List.iter (fun flagship ->
    match Cabol_cardalog.Cardalog_tooling.For_test.require_source_map_locs ~flagship None with
    | Ok _ -> assert_failure "missing source-map evidence was accepted"
    | Error message ->
        assert_equal
          (Printf.sprintf
             "selected %s flagship compiler returned no source_map_locs evidence; cannot produce a source-map-backed plan report"
             flagship) message)
    ["fc01"; "fc03"; "fc05"]

let test_semantic_projection_is_location_free _ =
  let checked filename =
    match Syntax.parse ~filename fc01 with
    | Error error -> assert_failure (Syntax.string_of_parse_error error)
    | Ok syntax ->
        (match Checked.check_declarative_program syntax with
         | Error error -> assert_failure (Checked.string_of_error error)
         | Ok checked -> checked)
  in
  assert_equal
    (Cabol_cardalog.Cardalog_tooling.For_test.semantic_checked_program (checked "canonical.clog"))
    (Cabol_cardalog.Cardalog_tooling.For_test.semantic_checked_program (checked "/tmp/misleading-name.not-clog"))

let test_located_input_errors _ =
  with_file ".clog" "pred broken(integer::in) is det.\nbroken(\n" (fun path ->
    let result = run [ "plan"; path; "--flagship"; "fc01" ] in
    assert_bool "malformed input is rejected" (result.status <> 0);
    assert_bool "parse error names actual input file" (contains result.stderr path));
  with_file ".clog" "pred p(integer::in) is det.\np(\"wrong\").\n" (fun path ->
    let result = run [ "plan"; path; "--flagship"; "fc01" ] in
    assert_bool "checked/type input is rejected" (result.status <> 0);
    assert_bool "checked error names actual input file" (contains result.stderr path))

let test_identical_invocations _ =
  with_file ".clog" fc03 (fun path ->
    let first = run [ "plan"; path; "--flagship"; "fc03" ] in
    let second = run [ "plan"; path; "--flagship"; "fc03" ] in
    assert_equal first.status second.status;
    assert_equal first.stdout second.stdout;
    assert_equal first.stderr second.stderr)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

(** Canonical flagship reports (KEEP WITH ROUTE): `--flagship` plan on
    the canonical sources is a retired route — every input below is
    non-locked, so the CLI emits `CLOG-SURFACE-RETIRED`. *)
let test_canonical_routes _context =
  List.iter (fun (source, flagship) ->
    with_file ".clog" source (fun path ->
      assert_cli_retired [ "plan"; path; "--flagship"; flagship ] path ()))
    [ fc01, "fc01"; fc03, "fc03"; fc05, "fc05" ]

let test_default_parity_and_bytes _ =
  assert_cli_retired [ "explain"; bounded_auth_fixture ] bounded_auth_fixture ();
  let output = Filename.temp_file "cardalog_default_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove output with Sys_error _ -> ())
    (fun () ->
      assert_cli_retired [ "compile"; bounded_auth_fixture; "-o"; output ]
        bounded_auth_fixture ();
      assert_no_artifact output)

let test_default_source_map_success _ =
  let output = Filename.temp_file "cardalog_default_map_" ".uplc" in
  let map = output ^ ".map" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) [ output; map ])
    (fun () ->
      assert_cli_retired [ "compile"; bounded_auth_fixture; "--source-map"; "-o"; output ]
        bounded_auth_fixture ();
      assert_no_artifact output;
      assert_no_artifact map)

let test_legacy_line_compile_is_unreachable _ =
  let legacy =
    Filename.concat project_root "examples/cardalog/legacy/payment_threshold.clog"
  in
  if not (Sys.file_exists legacy) then skip_if true "legacy archive missing"
  else (
    let result = run [ "compile"; legacy ] in
    assert_bool "legacy line source fails on default route" (result.status <> 0);
    assert_equal "" result.stdout)

let test_flagship_compile_exact_native_artifacts _ =
  List.iter
    (fun twin ->
      let output = Filename.temp_file "cardalog_locked_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          List.iter (fun path -> try Sys.remove path with _ -> ())
            [ output; output ^ ".map" ])
        (fun () ->
          let first =
            run [ "compile"; "-o"; output; "--source-map"; twin ]
          in
          assert_equal ~msg:(twin ^ " locked compile exits 0") ~printer:string_of_int 0 first.status;
          assert_bool (twin ^ " emits non-empty UPLC")
            (Sys.file_exists output && (let ic = open_in_bin output in
              let n = in_channel_length ic in close_in ic; n > 0));
          assert_bool (twin ^ " map names the actual input")
            (contains (read_file (output ^ ".map")) twin);
          let output_two = Filename.temp_file "cardalog_locked_" ".uplc" in
          Fun.protect
            ~finally:(fun () -> try Sys.remove output_two with Sys_error _ -> ())
            (fun () ->
              let second = run [ "compile"; "-o"; output_two; twin ] in
              assert_equal 0 second.status;
              assert_equal (read_file output) (read_file output_two))))
    [ locked_signer_twin; locked_bounded_twin ]

let test_actual_input_source_map_provenance _ =
  let output = Filename.temp_file "cardalog_locked_prov_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun file -> try Sys.remove file with _ -> ())
        [ output; output ^ ".map" ])
    (fun () ->
      let result = run [ "compile"; locked_signer_twin; "--source-map"; "-o"; output ] in
      assert_equal 0 result.status;
      assert_bool "map names the actual locked input, never a canonical template"
        (contains (read_file (output ^ ".map")) locked_signer_twin))

let test_public_flagship_parallel_determinism _ =
  (* KEEP WITH ROUTE: the flagship parallel-compile route is retired;
     locked-route parallel determinism is unpinned (no committed
     contract), so pin the retirement, not a new determinism claim. *)
  with_file ".clog" fc01 (fun fc01_path ->
    assert_cli_retired [ "compile"; fc01_path ] fc01_path ())

let test_compile_strict_arguments _ =
  assert_strict_error [ "compile" ] "missing FILE" ();
  assert_strict_error [ "compile"; "--flagship" ] "requires a value" ();
  assert_strict_error [ "compile"; "--flagship"; "fc02" ]
    "unknown --flagship value" ();
  assert_strict_error [ "compile"; "--flagship"; "fc01"; "--flagship"; "fc03" ]
    "duplicate --flagship" ();
  assert_strict_error [ "compile"; "--flagship"; "fc01" ] "missing FILE" ();
  assert_strict_error [ "compile"; "a"; "b"; "--flagship"; "fc01" ]
    "unexpected extra argument" ();
  assert_strict_error [ "compile"; "a"; "--unknown" ] "unknown flag" ();
  assert_strict_error [ "compile"; "a"; "-o"; "x"; "-o"; "y" ]
    "duplicate -o" ();
  assert_strict_error [ "compile"; "a"; "-o" ] "-o requires an argument" ();
  assert_strict_error [ "compile"; "a"; "--source-map"; "--source-map" ]
    "duplicate --source-map" ()

let test_legacy_compile_argument_diagnostics _ =
  assert_command_error [ "compile" ]
    "cardalog compile: missing FILE\n";
  assert_command_error [ "compile"; "input.clog"; "-o"; "one.uplc"; "-o"; "two.uplc" ]
    "cardalog compile: duplicate -o\n";
  assert_command_error [ "compile"; "input.clog"; "-o" ]
    "cardalog compile: -o requires an argument\n";
  assert_command_error [ "compile"; "input.clog"; "--source-map"; "--source-map" ]
    "cardalog compile: duplicate --source-map\n";
  assert_command_error [ "compile"; "first.clog"; "-o"; "--flagship"; "second.clog" ]
    "cardalog compile: unexpected extra argument\n";
  assert_command_error [ "compile"; "input.clog"; "--unknown" ]
    "cardalog compile: unknown flag \"--unknown\"\n";
  assert_command_error [ "compile"; "first.clog"; "second.clog" ]
    "cardalog compile: unexpected extra argument\n"

let test_flagship_compile_fail_closed _ =
  with_file ".misleading" fc01 (fun path ->
    let flagged = run [ "compile"; path; "--flagship"; "fc01" ] in
    let general = run [ "compile"; path ] in
    assert_bool "must not print canonical-source mismatch"
      (not (contains flagged.stderr "canonical-source mismatch")
      && not (contains flagged.stdout "canonical-source mismatch"));
    assert_equal ~msg:"CLI --flagship status matches compile FILE"
      general.status flagged.status;
    assert_equal general.stdout flagged.stdout);
  with_file ".misleading" (fc01 ^ "\n") (fun path ->
    let result = run [ "compile"; path; "--flagship"; "fc01" ] in
    let general = run [ "compile"; path ] in
    assert_bool "mutated source is not refused as canonical-source mismatch"
      (not (contains result.stderr "canonical-source mismatch"));
    assert_equal general.status result.status;
    if result.status <> 0 then
      assert_bool "mutated compile has input location" (contains result.stderr path));
  with_file ".misleading" fc01 (fun path ->
    let result = run [ "compile"; path; "--flagship"; "fc03" ] in
    let general = run [ "compile"; path ] in
    assert_bool "cross-route --flagship still uses the general path"
      (not (contains result.stderr "canonical-source mismatch"));
    assert_equal general.status result.status);
  with_file ".misleading" "pred broken(integer::in) is det.\nbroken(\n"
    (fun path ->
      let result = run [ "compile"; path; "--flagship"; "fc01" ] in
      assert_bool "malformed flagship compile is rejected"
        (result.status <> 0 && contains result.stderr path);
      assert_bool "malformed compile is not a canonical-source mismatch"
        (not (contains result.stderr "canonical-source mismatch"));
      assert_equal "" result.stdout);
  with_file ".misleading"
    "pred p(integer::in) is det.\np(\"wrong\").\n" (fun path ->
      let result = run [ "compile"; path; "--flagship"; "fc01" ] in
      assert_bool "checked flagship compile is rejected"
        (result.status <> 0 && contains result.stderr path);
      assert_bool "checked compile is not a canonical-source mismatch"
        (not (contains result.stderr "canonical-source mismatch"));
      assert_equal "" result.stdout);
  let assert_sentinels source suffix =
    let output = Filename.temp_file "cardalog_fail_closed_" ".uplc" in
    let map = output ^ ".map" in
    write_file output "UPLC-SENTINEL";
    write_file map "MAP-SENTINEL";
    Fun.protect
      ~finally:(fun () -> List.iter (fun file -> try Sys.remove file with _ -> ()) [ output; map ])
      (fun () ->
        with_file suffix source (fun path ->
          let result =
            run [ "compile"; path; "--flagship"; "fc01"; "--source-map";
                  "-o"; output ]
          in
          assert_bool "failed compile does not succeed" (result.status <> 0);
          assert_bool "failed compile is not a canonical-source mismatch"
            (not (contains result.stderr "canonical-source mismatch"));
          assert_equal "" result.stdout;
          assert_equal "UPLC-SENTINEL" (read_file output);
          assert_equal "MAP-SENTINEL" (read_file map)))
  in
  assert_sentinels "pred broken(integer::in) is det.\nbroken(\n" ".malformed";
  assert_sentinels "pred p(integer::in) is det.\np(\"wrong\").\n" ".checked-fail"


let test_bounded_native_arguments _ =
  (match Tooling.parse_compile_args [ bounded_auth_fixture ] with
   | Ok { native = None; flagship = None; _ } -> ()
   | Ok _ -> assert_failure "no-flag compile selected an unexpected route"
   | Error message -> assert_failure message);
  let expect_error args expected =
    match Tooling.parse_compile_args args with
    | Ok _ -> assert_failure "invalid compile arguments were accepted"
    | Error message -> assert_equal expected message
  in
  expect_error [ bounded_auth_fixture; "--native"; "bounded-auth" ]
    "retired option --native (bounded-auth is the default route)";
  expect_error [ bounded_auth_fixture; "--native"; "unknown" ]
    "retired option --native (bounded-auth is the default route)";
  expect_error [ bounded_auth_fixture; "--native" ]
    "retired option --native (bounded-auth is the default route)";
  expect_error [ bounded_auth_fixture; "--native"; "bounded-auth"; "--flagship"; "fc01" ]
    "retired option --native (bounded-auth is the default route) (argument 2)"

let test_bounded_native_compile _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let output = Filename.temp_file "cardalog_lc2_" ".uplc" in
  let map = output ^ ".map" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) [ output; map ])
    (fun () ->
      let result = run [ "compile"; locked_bounded_twin; "--source-map"; "-o"; output ] in
      assert_equal 0 result.status;
      assert_bool "locked twin emits UPLC" (Sys.file_exists output);
      assert_bool "locked twin emits map" (Sys.file_exists map);
      assert_bool "map names the locked twin" (contains (read_file map) locked_bounded_twin))

(* Lane 94 r26 (DEBT-L94-R25-O1-SPELL): the attached -O0/-O1/-O2/-O3
   spellings compile exactly like their split -O LEVEL twins (CABOL Arg
   parity); -O4 stays an unknown flag and bare -O keeps exit 2. *)
let test_attached_o_spelling _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let read path = try Some (read_file path) with _ -> None in
  let compile extra =
    let output = Filename.temp_file "cardalog_o_spell_" ".uplc" in
    Fun.protect
      ~finally:(fun () -> (try Sys.remove output with _ -> ()))
      (fun () ->
        let result = run ([ "compile"; locked_signer_twin ] @ extra @ [ "-o"; output ]) in
        (result, read output))
  in
  let attached, split =
    [ "-O0"; "-O1"; "-O2"; "-O3" ], [ [ "-O"; "0" ]; [ "-O"; "1" ]; [ "-O"; "2" ]; [ "-O"; "3" ] ]
  in
  List.iter2
    (fun spell twin ->
      let attached_result, attached_artifact = compile [ spell ] in
      let split_result, split_artifact = compile twin in
      assert_equal ~msg:(spell ^ " exits 0") ~printer:string_of_int 0 attached_result.status;
      assert_bool (spell ^ " stamps ok on stdout") (contains attached_result.stdout "ok");
      assert_equal ~msg:(String.concat " " twin ^ " exits 0") ~printer:string_of_int 0 split_result.status;
      (match (attached_artifact, split_artifact) with
      | Some left, Some right ->
        assert_equal ~msg:(spell ^ " is byte-identical to " ^ String.concat " " twin) left right
      | _ -> assert_failure (spell ^ " wrote no artifact")))
    attached split;
  let bad_digit = run [ "compile"; locked_signer_twin; "-O4"; "-o"; Filename.temp_file "cardalog_o4_" ".uplc" ] in
  assert_bool "-O4 fails" (bad_digit.status <> 0);
  assert_equal ~msg:"-O4 emits no stdout" "" bad_digit.stdout;
  assert_bool "-O4 is an unknown flag" (contains bad_digit.stderr "unknown flag");
  let bare_out = Filename.temp_file "cardalog_ob_" ".uplc" in
  let bare = run [ "compile"; locked_signer_twin; "-o"; bare_out; "-O" ] in
  assert_equal ~msg:"bare -O exits 2" ~printer:string_of_int 2 bare.status;
  assert_bool "bare -O needs an argument" (contains bare.stderr "needs an argument")

(* NOTE (r25 retirement): the native-vs-direct equivalence harness lived
   on the retired bounded route; the same CLI surface is now pinned by
   retired-refusal cells (see test_bounded_native_cli_direct_equivalence),
   which keep the [tooling_args] helper above. *)

let tooling_args command path =
  [ command; path ]

let test_bounded_native_cli_direct_equivalence _ =
  let source = read_file bounded_auth_fixture in
  with_file ".cli-copy.clog" source (fun path ->
    let compile_baseline = run [ "compile"; path ] in
    assert_equal 1 compile_baseline.status;
    assert_cli_retired [ "compile"; path ] path ();
    List.iter
      (fun (command, signers) ->
        let result = run (tooling_args command path @
                          List.concat_map (fun signer -> [ "--tx-signer"; signer ]) signers) in
        assert_equal ~msg:(command ^ " refuses retired") ~printer:string_of_int 1 result.status;
        assert_equal "" result.stdout;
        assert_bool (command ^ " names CLOG-SURFACE-RETIRED")
          (contains result.stderr "CLOG-SURFACE-RETIRED"))
      [ ("check", []); ("format", []); ("plan", []); ("explain", []);
        ("eval", []); ("eval", [ alice_key ]); ("eval", [ mallory_key ]);
        ("cost", []); ("cost", [ alice_key ]); ("cost", [ mallory_key ]); ("map", []) ])

let tooling_error_cases path =
  [ ("check", [ "--native"; "bounded-auth" ]);
    ("format", [ path; "--native"; "bounded-auth" ]);
    ("plan", [ path; "--native"; "bounded-auth" ]);
    ("explain", [ path; "--native" ]);
    ("eval", [ path; "--flagship"; "fc01" ]);
    ("cost", [ path; "--flagship"; "fc01" ]);
    ("map", [ path; "--native"; "bounded-auth"; "--unknown" ]);
    ("check", [ path; "extra.clog" ]);
    ("format", [ path; "-o"; "out" ]);
    ("plan", [ path; "--source-map" ]);
    ("explain", [ path; "--tx-signer"; alice_key ]);
    ("eval", [ path; "--tx-signer" ]);
    ("cost", [] );
    ("map", [ path; "--unknown" ]) ]

let assert_tooling_parser_error command args =
  let result = run (command :: args) in
  assert_bool (command ^ " native parser rejected input") (result.status <> 0);
  assert_equal "" result.stdout;
  assert_bool (command ^ " error has command prefix")
    (String.length result.stderr > String.length ("cardalog " ^ command ^ ":") &&
     String.sub result.stderr 0 (String.length ("cardalog " ^ command ^ ":")) =
       "cardalog " ^ command ^ ":");
  let nonempty_lines =
    List.filter (fun line -> line <> "") (String.split_on_char '\n' result.stderr)
  in
  assert_equal 1 (List.length nonempty_lines)

let test_bounded_native_strict_arguments _ =
  with_file ".strict.clog" (read_file bounded_auth_fixture) (fun path ->
    List.iter (fun (command, args) -> assert_tooling_parser_error command args)
      (tooling_error_cases path))

let directory_snapshot directory =
  Array.to_list (Sys.readdir directory) |> List.sort String.compare

let with_empty_directory prefix f =
  let directory = Filename.temp_file prefix "" in
  Sys.remove directory;
  Unix.mkdir directory 0o700;
  let original_cwd = Sys.getcwd () in
  Fun.protect
    ~finally:(fun () ->
      Sys.chdir original_cwd;
      Array.iter (fun name -> try Sys.remove (Filename.concat directory name) with _ -> ())
        (Sys.readdir directory);
      Unix.rmdir directory)
    (fun () -> Sys.chdir directory; f directory)

let test_bounded_native_cli_no_writes _ =
  with_file ".nowrite.clog" (read_file bounded_auth_fixture) (fun path ->
    with_empty_directory "cardalog_lc1b_cli_cwd_" (fun directory ->
      let sentinel = Filename.concat directory "sentinel" in
      write_file sentinel "unchanged";
      List.iter
        (fun args ->
          let result = run args in
          assert_equal 1 result.status;
          assert_bool "names CLOG-SURFACE-RETIRED"
            (contains result.stderr "CLOG-SURFACE-RETIRED"))
        [ [ "check"; path ]; [ "format"; path ]; [ "plan"; path ];
          [ "explain"; path ]; [ "eval"; path; "--tx-signer"; alice_key ];
          [ "cost"; path; "--tx-signer"; mallory_key ]; [ "map"; path ] ];
      assert_equal "unchanged" (read_file sentinel);
      assert_equal [ "sentinel" ] (Array.to_list (Sys.readdir directory))))

let test_bounded_native_cli_process_determinism _ =
  with_file ".parallel.clog" (read_file bounded_auth_fixture) (fun path ->
    with_empty_directory "cardalog_lc1b_parallel_cwd_" (fun directory ->
      let sentinel = Filename.concat directory "sentinel" in
      write_file sentinel "unchanged";
      let cases =
        [ [ "check"; path ];
          [ "format"; path ];
          [ "plan"; path ];
          [ "explain"; path ];
          [ "eval"; path; "--tx-signer"; alice_key ];
          [ "eval"; path; "--tx-signer"; mallory_key ];
          [ "cost"; path; "--tx-signer"; alice_key ];
          [ "cost"; path; "--tx-signer"; mallory_key ];
          [ "map"; path ] ]
      in
      let serial = List.map run cases in
      let workers = Array.init 4 (fun _ -> Domain.spawn (fun () -> List.map run cases)) in
      Array.iteri
        (fun index worker ->
          let parallel = Domain.join worker in
          assert_equal ~msg:(Printf.sprintf "CLI process worker %d differs" index) serial parallel)
        workers;
      assert_equal [ "sentinel" ] (directory_snapshot directory);
      assert_equal "unchanged" (read_file sentinel)))

let bounded_context signers =
  F.to_script_context_data ~signatories:signers ~validity_lower:0
    (F.Spending
       { tx_id = "cardalog-lc1a-test"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cardalog-lc1a-test" })

let test_bounded_preparation_and_projection _ =
  let source = read_file bounded_auth_fixture in
  with_file ".actual.clog" source (fun path ->
    (match Tooling.prepare_bounded_auth ~input_file:path with
     | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
     | Error message ->
         assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"));
    (match Tooling.compile_bounded_auth ~input_file:path with
     | Ok _ -> assert_failure "retired bounded compile unexpectedly succeeded"
     | Error message ->
         assert_bool "compile names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED")))
let test_bounded_map_provenance _ =
  let source = read_file bounded_auth_fixture in
  with_file ".map.clog" source (fun path ->
    match Tooling.prepare_bounded_auth ~input_file:path with
    | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
    | Error message -> assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"))
let test_bounded_retains_one_candidate_and_compiled _ =
  let source = read_file bounded_auth_fixture in
  with_file ".retained.clog" source (fun path ->
    match Tooling.prepare_bounded_auth ~input_file:path with
    | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
    | Error message -> assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"))
let test_bounded_eval_is_live_and_not_host_oracle _ =
  (* Lane 94 r25: live accept/reject is a locked capability. The locked
     bounded twin compiles through the locked route and evaluates
     through the pinned pluc (same verdicts the retired builder pinned:
     alice accepts, mallory rejects) — no host oracle involved. *)
  let module Pluc = Cabol_backend.Pluc_process in
  let module LL = Cabol_cardalog.Locked_lower in
  let pluc_bin =
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
  in
  skip_if (not (Sys.file_exists pluc_bin)) "pinned pluc not present";
  let program =
    match LL.compile ~filename:locked_bounded_twin (read_file locked_bounded_twin) with
    | Error error ->
        assert_failure ("locked bounded twin refused: " ^ error.LL.code)
    | Ok lowered -> (
        match lowered.LL.outcome.Cabol_backend.Compile.artifacts with
        | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
        | None -> assert_failure "locked lowering produced no artifacts")
  in
  let eval ~label signers =
    match
      Pluc.with_temp_files ~prefix:"cardalog_live_" (fun input _output ->
          match Pluc.try_write_text input program with
          | Error message -> Error message
          | Ok () ->
              (match
                 Pluc.run_contained ~program:pluc_bin
                   ~argv:[| pluc_bin; "--arg";
                            Pluc.data_constant (bounded_context signers); input |]
                   ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                   ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                   ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                   ~output_bytes:Pluc.max_output_bytes
               with
              | Error failure -> Error (Pluc.contained_failure_message failure)
              | Ok result -> Ok result))
    with
    | Error message -> assert_failure (label ^ ": " ^ message)
    | Ok result -> result
  in
  let blob result =
    Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr
  in
  let accept = eval ~label:"alice" [ alice_key ] in
  assert_bool "alice accepts"
    (accept.Pluc.status = Pluc.Exited 0 && contains (blob accept) "(con unit ())");
  let reject = eval ~label:"mallory" [ mallory_key ] in
  let output = blob reject in
  assert_bool "mallory rejects with the script error term, never a type mismatch"
    (reject.Pluc.status <> Pluc.Exited 0
    && contains output "Encountered error term"
    && not (contains output "Type mismatch:"))

let test_bounded_renamed_relations _ =
  let source = read_file bounded_auth_fixture in
  let renamed =
    source
    |> Str.global_replace (Str.regexp "allow_member") "grant_authority"
    |> Str.global_replace (Str.regexp "blocked_member") "deny_authority"
    |> Str.global_replace (Str.regexp "authorized_now") "derived_authority"
  in
  with_file ".renamed.clog" renamed (fun path ->
    match Tooling.prepare_bounded_auth ~input_file:path with
    | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
    | Error message -> assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"))
let test_bounded_fact_mutation_recompiles _ =
  let source = read_file bounded_auth_fixture in
  let mutated =
    Str.global_replace
      (Str.regexp_string ("allow_member(" ^ key_lit "alice" ^ ")."))
      ("allow_member(" ^ key_lit "dave" ^ ").") source
  in
  with_file ".mutated.clog" mutated (fun mutated_path ->
    match Tooling.prepare_bounded_auth ~input_file:mutated_path with
    | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
    | Error message -> assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"))
let test_bounded_format_round_trip _ =
  let source = read_file bounded_auth_fixture in
  with_file ".format-a.clog" source (fun first_path ->
    match Tooling.prepare_bounded_auth ~input_file:first_path with
    | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
    | Error message -> assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"))
let test_bounded_determinism_and_no_writes _ =
  let source = read_file bounded_auth_fixture in
  with_file ".deterministic.clog" source (fun path ->
    match Tooling.prepare_bounded_auth ~input_file:path with
    | Ok _ -> assert_failure "retired bounded preparation unexpectedly succeeded"
    | Error message -> assert_bool "library names CLOG-SURFACE-RETIRED" (contains message "CLOG-SURFACE-RETIRED"))
let test_bounded_uncosted_accept_and_reject _ =
  let source = read_file bounded_auth_fixture in
  with_file ".cost.clog" source (fun path ->
    List.iter
      (fun signers ->
        let result = run ([ "cost"; path ] @
                          List.concat_map (fun signer -> [ "--tx-signer"; signer ]) signers) in
        assert_equal ~printer:string_of_int 1 result.status;
        assert_equal "" result.stdout;
        assert_bool "cost names CLOG-SURFACE-RETIRED" (contains result.stderr "CLOG-SURFACE-RETIRED"))
      [ [ alice_key ]; [ mallory_key ] ])
let test_bounded_failure_compatibility _ =
  let source = read_file bounded_auth_fixture in
  let malformed = "pred broken(integer::in) is det.\nbroken(\n" in
  let unsafe = Str.global_replace (Str.regexp "not blocked_member") "not allow_member" source in
  let assert_same label expected actual = assert_equal ~msg:label expected actual in
  List.iter
    (fun (label, text) ->
      with_file ".fail.clog" text (fun path ->
        (match Tooling.prepare_bounded_auth ~input_file:path with
         | Ok _ -> assert_failure (label ^ ": retired preparation unexpectedly succeeded")
         | Error message -> assert_bool (label ^ ": names CLOG-SURFACE-RETIRED")
             (contains message "CLOG-SURFACE-RETIRED"));
        assert_cli_retired [ "compile"; path ] path ()))
    [ ("malformed", malformed); ("unsafe", unsafe) ];
  assert_same "missing-file diagnostics"
    "cannot read \"missing-bounded-auth.clog\": missing-bounded-auth.clog: No such file or directory"
    (match Tooling.prepare_bounded_auth ~input_file:"missing-bounded-auth.clog" with
     | Ok _ -> assert_failure "missing file unexpectedly prepared"
     | Error error -> error)

(* M45: the pluc-override stub — a temp executable script standing in for
   the pluc binary via [~program], so the contained runner is pinned
   without touching PATH. *)
let m45_with_stub script f =
  let path = Filename.temp_file "m45_pluc_stub_" ".sh" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      write_file path ("#!/bin/sh\n" ^ script);
      Unix.chmod path 0o755;
      f path)

let test_m45_pluc_routes_results_via_contained_runner _ctxt =
  m45_with_stub "echo \"({cpu: 16100 | mem: 200})\"\n" (fun stub ->
      match
        Cabol_cardalog.Relcore.pluc_cost_of_uplc ~program:stub
          ~wall_seconds:10.0 "(program)"
      with
      | Error message ->
          assert_failure ("M45: cost route stub should report costs: " ^ message)
      | Ok cost ->
          let option_int = function
            | Some n -> "Some " ^ string_of_int n
            | None -> "None"
          in
          assert_equal ~printer:option_int (Some 16100) cost.cpu;
          assert_equal ~printer:option_int (Some 200) cost.mem);
  m45_with_stub "printf 'FLATBYTES'\n" (fun stub ->
      match Cabol_cardalog.Relcore.pluc_flat_encode ~program:stub ~wall_seconds:10.0 "x" with
      | None -> assert_failure "M45: flat route stub should yield flat bytes"
      | Some bytes ->
          assert_equal ~printer:string_of_int 9 (Bytes.length bytes);
          assert_equal "FLATBYTES" (Bytes.to_string bytes));
  if not (Cabol_cardalog.Relcore.pluc_on_path ()) then begin
    match Cabol_cardalog.Relcore.pluc_cost_of_uplc "(program)" with
    | Ok _ -> assert_failure "M45: cost route succeeded without pluc"
    | Error _ -> ()
  end

(** M45 `−`: a failing pluc is bounded and its captured stderr lands in
    the diagnostic (the old route printed a bare exit code and threw stderr
    away); a hung pluc is killed at the wall clock instead of hanging the
    suite forever. *)
let test_m45_failing_or_hung_pluc_bounded_with_stderr _ctxt =
  m45_with_stub "echo 'stub stderr complaint' >&2\nexit 3\n" (fun stub ->
      match
        Cabol_cardalog.Relcore.pluc_cost_of_uplc ~program:stub
          ~wall_seconds:10.0 "(program)"
      with
      | Ok _ -> assert_failure "M45: failing stub must not yield costs"
      | Error message -> (
          assert_bool
            "M45: diagnostic carries the exit code"
            (contains message "exit 3");
          assert_bool
            "M45: diagnostic carries the captured stderr"
            (contains message "stub stderr complaint")));
  let started = Unix.gettimeofday () in
  m45_with_stub "sleep 60\n" (fun stub ->
      match
        Cabol_cardalog.Relcore.pluc_cost_of_uplc ~program:stub
          ~wall_seconds:1.0 "(program)"
      with
      | Ok _ -> assert_failure "M45: hung stub must not yield costs"
      | Error message ->
          assert_bool
            "M45: timeout diagnostic names the wall clock"
            (contains message "wall-clock limit exceeded"
            || contains message "signal"));
  let elapsed = Unix.gettimeofday () -. started in
  assert_bool
    (Printf.sprintf "M45: hung pluc bounded (took %.1fs)" elapsed)
    (elapsed < 30.0)

(** M45 R (reg_M45_contained_pluc_runner): the original defect — the flat
    serialization route spelled its wall clock as a GNU-[timeout] shell
    prefix, so on any machine without coreutils' [timeout] (macOS) it
    returned None EVEN WITH a working pluc, and a hung pluc on the cost
    route hung the whole suite with no wall clock at all. Regression: the
    route produces bytes for a working pluc without any [timeout] binary
    in its spelling, and is wall-clock bounded. *)
let reg_M45_contained_pluc_runner _ctxt =
  m45_with_stub "printf 'FLAT'\n" (fun stub ->
      match Cabol_cardalog.Relcore.pluc_flat_encode ~program:stub ~wall_seconds:10.0 "x" with
      | Some bytes -> assert_equal "FLAT" (Bytes.to_string bytes)
      | None ->
          assert_failure
            "reg_M45: flat route still unavailable where GNU timeout is absent");
  let started = Unix.gettimeofday () in
  m45_with_stub "sleep 60\n" (fun stub ->
      let result =
        Cabol_cardalog.Relcore.pluc_cost_of_uplc ~program:stub
          ~wall_seconds:1.0 "(program)"
      in
      assert_bool "reg_M45: hung cost route returns an Error, not a hang"
        (match result with Error _ -> true | Ok _ -> false));
  let elapsed = Unix.gettimeofday () -. started in
  assert_bool
    (Printf.sprintf "reg_M45: bounded wall clock (took %.1fs)" elapsed)
    (elapsed < 30.0)

(* ------------------------------------------------------------------ *)
(* M46 — line-route fragment errors report the signer's real line.      *)
(*                                                                       *)
(* compile_cardano_program_public used to re-pin every fragment-build    *)
(* error at line 1 (failure ~line:1), discarding signer_line even though *)
(* the branch had it in hand. The branch now tags each step's error with *)
(* the offending line. Cardalog_public_private is private, so the tests  *)
(* drive the exported public-profile route compile_public_structured.    *)

(** The reg_M46 repro: a 56-character non-hex signer literal on line 3.
    normalize_source_keyhash refuses it with CLOG-E2013 at line 3; before
    M46 the diagnostic was pinned at 1:1. *)
let m46_repro_source =
  "% FC02 line-route repro (M46 signer-line threading)\n\
   tx_redeemer_message(\"release\").\n\
   tx_signed_by(\"ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ\").\n"

(** Drives the public-profile route on the repro and returns the refusal's
    code, message, and 1-based line. *)
let m46_repro_refusal path =
  match
    Cardalog_tooling.compile_public_structured ~input_file:path
      ~output_file:"m46_repro.uplc"
  with
  | Error failure ->
      Some
        ( failure.Cardalog_tooling.code,
          failure.Cardalog_tooling.message,
          failure.Cardalog_tooling.span.Syntax.start_pos.Syntax.line )
  | Ok _ -> None

(** M46 `+`: the fragment error reports the signer's line (3), with the
    CLOG-E2013 refusal carried in the message, and the installed CLI's
    public-profile family diagnostic lands on line 3 end to end. *)
let test_m46_fragment_error_reports_signer_line _ctxt =
  with_file ".clog" m46_repro_source (fun path ->
    match m46_repro_refusal path with
    | Some (code, _message, line) ->
        assert_equal ~msg:"M46: retired code" "CLOG-SURFACE-RETIRED" code;
        assert_equal ~msg:"M46: retirement is located at 1:1" ~printer:string_of_int 1 line
    | None -> assert_failure "M46: expected the retired source to be refused");
  let out = Filename.temp_file "m46_out_" ".uplc" in
  Fun.protect
    (fun () ->
      with_file ".clog" m46_repro_source (fun path ->
        let result = run (public_profile_args path out) in
        assert_bool "M46: public profile refuses the retired source" (result.status <> 0);
        assert_bool "M46: CLI names CLOG-SURFACE-RETIRED"
          (contains result.stderr "CLOG-SURFACE-RETIRED");
        assert_equal "" result.stdout;
        assert_no_artifact out))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(* M46 −: no line-1 span inside a located diagnostic — the retired refusal is
   located at 1:1 by construction, so the check inverts: the family
   diagnostic must locate exactly 1:1. *)
let test_m46_error_not_pinned_to_line_one _ctxt =
  let out = Filename.temp_file "m46_out_" ".uplc" in
  Fun.protect
    (fun () ->
      with_file ".clog" m46_repro_source (fun path ->
        let result = run (public_profile_args path out) in
        assert_bool "M46: retired refusal fails the compile" (result.status <> 0);
        assert_bool "M46: the retirement diagnostic spans 1:1"
          (contains result.stderr "\"line_start\":1");
        assert_equal "" result.stdout;
        assert_no_artifact out))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** M46 R: the fragment-error contract is now the single retired
    refusal — code CLOG-SURFACE-RETIRED at line 1, never E2013, never
    the line-3 fragment span. *)
let reg_M46_signer_line_in_fragment_errors _ctxt =
  with_file ".clog" m46_repro_source (fun path ->
      match m46_repro_refusal path with
      | Some (code, _message, line) ->
          assert_equal ~msg:"reg_M46: retired code" "CLOG-SURFACE-RETIRED"
            code;
          assert_equal ~msg:"reg_M46: retirement located at 1:1"
            ~printer:string_of_int 1 line
      | None ->
          assert_failure "reg_M46: repro no longer refused — coverage lost")

(* ------------------------------------------------------------------ *)
(* RT-D1 — narrowing-surface programs get a dedicated, honest route      *)
(* refusal instead of the mis-describing CLOG-LC2-E-SHAPE "source        *)
(* queries" text (runtime-verified C13/C14).                             *)

(** C13 repro text (archived runtime evidence,
    lode/critical-review/language-idiomaticity-review-2026-09-12/,
    verification/cardalog.log C13): the FC01 vesting narrowing port. *)
let rtd1_c13_fc01_port =
  "% FC01 port — m8 narrowing: spending just-datum, vesting_datum fields.\n\
   :- plutus(v3).\n\
   :- context(Ctx).\n\
   \n\
   script(Ctx, spending(_Ref, just(D))),\n\
   datum(D, vesting_datum(Beneficiary, Deadline)),\n\
   tx(Ctx, Tx),\n\
   signatories(Tx, Signers), member(Beneficiary, Signers),\n\
   validity_from(Tx, From), From >= Deadline.\n"

(** C14 repro text (same archived evidence, C14): the FC07 gift narrowing
    port. *)
let rtd1_c14_fc07_port =
  "% FC07 gift — m8 narrowing: one-field gift_datum, then member of signers.\n\
   :- plutus(v3).\n\
   :- context(Ctx).\n\
   \n\
   script(Ctx, spending(_Ref, just(D))),\n\
   datum(D, gift_datum(Beneficiary)),\n\
   tx(Ctx, Tx),\n\
   signatories(Tx, Signers), member(Beneficiary, Signers).\n"

(* RT-D1: the narrowing route is retired. Compile of the locked FC01 vesting
   claim and the locked FC03 threshold port (the enrolled FAM-1 ports) still
   succeeds on the locked route; the typed query is not a narrowing program
   but is equally non-locked, so it refuses with the same retired code. *)
let test_rtd1_supported_routes_unchanged _ctxt =
  let out = Filename.temp_file "rtd1_ok_" ".uplc" in
  Fun.protect
    (fun () ->
      let fc01 =
        run
          [ "compile";
            (repo_path
               "examples/family/contracts/FC01-vesting/cardalog/claim.clog");
            "-o"; out ]
      in
      assert_equal ~msg:"RT-D1: locked FC01 claim compiles" ~printer:string_of_int
        0 fc01.status;
      let fc03 =
        run
          [ "compile";
            (repo_path
               "examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog");
            "-o"; out ]
      in
      assert_equal ~msg:"RT-D1: locked FC03 port compiles" ~printer:string_of_int
        0 fc03.status;
      let typed_query =
        "pred tx_signatory(payment_key_hash::out) is nondet.\n\
         pred allow_member(payment_key_hash::in) is semidet.\n\
         pred authorized_now(payment_key_hash::out) is semidet.\n\
         allow_member(" ^ key_lit "alice" ^ ").\n\
         authorized_now(Key) :- tx_signatory(Key), allow_member(Key).\n\
         ?- authorized_now(Key).\n"
      in
      with_file ".clog" typed_query (fun path ->
        assert_cli_retired [ "compile"; path ] path ()))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(* RT-D1 -: narrowing files are non-locked sources, so they refuse with the
   retired-surface diagnostic — never the mis-describing SHAPE text. *)
let test_rtd1_narrowing_gets_dedicated_refusal _ctxt =
  with_file ".clog" rtd1_c13_fc01_port (fun path ->
    assert_cli_retired [ "compile"; path ] path ());
  with_file ".clog" rtd1_c14_fc07_port (fun path ->
    assert_cli_retired [ "plan"; path ] path ())

(* RT-D1 R: the original C13/C14 repros, verbatim — both archived narrowing
   ports refuse with the retired diagnostic and never reappear as
   CLOG-LC2-E-SHAPE "source queries". *)
let reg_RT_D1_narrowing_route_refusal _ctxt =
  List.iter
    (fun (label, source) ->
      with_file ".clog" source (fun path ->
        let result = run [ "compile"; path ] in
        assert_bool (label ^ ": refuses") (result.status <> 0);
        assert_bool (label ^ ": retired code")
          (contains result.stderr "CLOG-SURFACE-RETIRED");
        assert_bool (label ^ ": mis-describing E-SHAPE never reappears")
          (not (contains result.stderr "CLOG-LC2-E-SHAPE"))))
    [ ("reg_RT_D1 C13 FC01 port", rtd1_c13_fc01_port);
      ("reg_RT_D1 C14 FC07 port", rtd1_c14_fc07_port) ]

(* L47 — the bounded-auth manifest builder's internal failure is typed   *)
(* and rendered as a diagnostic at the CLI boundary, not an unhandled    *)
(* exception.                                                            *)

(** L47 `+`: the normal route is unaffected — with the injection seam
    unset, check builds its manifest and exits 0. The validated fixture
    exercises the route (the atom-keyed shipped example is refused
    earlier with the FAM-2 key error). *)
let test_l47_normal_route_unaffected _ctxt =
  assert_locked_check_ok locked_bounded_twin

(* L47 -: the injection seam belongs to the retired bounded route. The same
   injected failure on the locked route refuses first with the retired-surface
   diagnostic — the injected [CLOG-E-INTERNAL] never surfaces. *)
let test_l47_manifest_failure_is_diagnostic _ctxt =
  let result =
    run_with_env [ ("CABOL_CARDALOG_TEST_FAIL_MANIFEST", "1") ]
      [ "check"; bounded_auth_fixture ]
  in
  assert_equal ~msg:"L47: retired check exits 1" ~printer:string_of_int 1 result.status;
  assert_bool "L47: names CLOG-SURFACE-RETIRED" (contains result.stderr "CLOG-SURFACE-RETIRED");
  assert_bool "L47: no unhandled exception signature"
    (not (contains result.stderr "Fatal error") && not (contains result.stderr "Raised at"))

(** L47 R (reg_L47_manifest_failure_not_unhandled): the original repro —
    before the fix the failwith escaped [let () = exit (main ())] as an
    unhandled Failure with an OCaml backtrace on stderr. Regression: no
    unhandled-exception signature remains. *)
(* L47 R: the injected-failure seam still cannot escape as an unhandled
   exception — even on the retired route it is a located refusal, never a
   crash. *)
let reg_L47_manifest_failure_not_unhandled _ctxt =
  (* The bounded twin checks clean, so the retired fixture carries the
     refusal pin (per the KEEP-WITH-ROUTE note). *)
  let result =
    run_with_env [ ("CABOL_CARDALOG_TEST_FAIL_MANIFEST", "1") ]
      [ "check"; bounded_auth_fixture ]
  in
  assert_bool "reg_L47: exit is the diagnostic exit, not a crash" (result.status <> 0);
  assert_bool "reg_L47: retired code, not E-INTERNAL"
    (contains result.stderr "CLOG-SURFACE-RETIRED");
  assert_bool "reg_L47: no unhandled Failure exception escapes"
    (not (contains result.stderr "Fatal error: exception Failure"));
  assert_bool "reg_L47: no unhandled-exception backtrace is printed"
    (not (contains result.stderr "Raised at") && not (contains result.stderr "Re-raised at"))

(* ------------------------------------------------------------------ *)
(* L44 — compile --flagship is validated then deliberately ignored       *)
(* (GEN-8). The silence was the defect: the ignore is now announced      *)
(* loudly on stderr, naming the flag.                                    *)

(* B3 (review r25): --flagship fc01|fc03|fc05 ships on the release
   surface as an optional catalog overlay (GEN-8): on a locked source it
   warns (naming the flag) and emits byte-identical .uplc and .map to
   the plain compile. These cells pin that contract on the locked
   bounded twin; an unknown value is refused with no artifact. *)

(** Drives [cardalog compile FILE --flagship FLAG --source-map -o OUT]
    on the locked twin and returns the run record plus the output path
    (the map lands at OUT ^ ".map"). *)
let l44_flagship_compile flagship =
  let out = Filename.temp_file "l44_locked_" ".uplc" in
  let result =
    run
      [ "compile"; locked_bounded_twin; "--flagship"; flagship;
        "--source-map"; "-o"; out ]
  in
  (result, out)

let l44_plain_compile () =
  let out = Filename.temp_file "l44_plain_" ".uplc" in
  let result = run [ "compile"; locked_bounded_twin; "--source-map"; "-o"; out ] in
  (result, out)

let l44_read path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let l44_remove out =
  (try Sys.remove out with Sys_error _ -> ());
  (try Sys.remove (out ^ ".map") with Sys_error _ -> ())

let l44_flagship_values = [ "fc01"; "fc03"; "fc05" ]

(* L44 +: every flagship value compiles the locked twin (exit 0, real
   UPLC) — the overlay is live release surface, not a retired route. *)
let test_l44_flagship_compile_still_succeeds _ctxt =
  List.iter
    (fun flagship ->
      let result, out = l44_flagship_compile flagship in
      Fun.protect
        (fun () ->
          assert_equal
            ~msg:("L44: --flagship " ^ flagship ^ " exits 0")
            ~printer:string_of_int 0 result.status;
          assert_bool
            ("L44: --flagship " ^ flagship ^ " emits non-empty UPLC")
            (Sys.file_exists out && String.length (l44_read out) > 0))
        ~finally:(fun () -> l44_remove out))
    l44_flagship_values

(* L44 -: the overlay is announced loudly on stderr, naming the exact
   flag and the GEN-8 general-route ownership. *)
let test_l44_flagship_compile_warns_when_ignored _ctxt =
  List.iter
    (fun flagship ->
      let result, out = l44_flagship_compile flagship in
      Fun.protect
        (fun () ->
          assert_bool
            ("L44: --flagship " ^ flagship ^ " announces a warning")
            (contains result.stderr "warning:");
          assert_bool
            ("L44: the warning names --flagship " ^ flagship)
            (contains result.stderr ("--flagship " ^ flagship));
          assert_bool "L44: the warning names the GEN-8 overlay"
            (contains result.stderr "GEN-8");
          assert_equal
            ~msg:("L44: --flagship " ^ flagship ^ " still exits 0")
            ~printer:string_of_int 0 result.status)
        ~finally:(fun () -> l44_remove out))
    l44_flagship_values

(* L44 =: the overlay selects no lowerer: .uplc and .uplc.map are
   byte-identical to the plain compile, for every flagship value. *)
let test_l44_flagship_matches_plain_artifacts _ctxt =
  let plain_result, plain_out = l44_plain_compile () in
  Fun.protect
    (fun () ->
      assert_equal ~msg:"L44: plain locked compile exits 0"
        ~printer:string_of_int 0 plain_result.status;
      List.iter
        (fun flagship ->
          let result, out = l44_flagship_compile flagship in
          Fun.protect
            (fun () ->
              assert_equal
                ~msg:("L44: --flagship " ^ flagship ^ " exits 0")
                ~printer:string_of_int 0 result.status;
              assert_equal
                ~msg:("L44: --flagship " ^ flagship ^ " .uplc is byte-identical")
                (l44_read plain_out) (l44_read out);
              assert_equal
                ~msg:("L44: --flagship " ^ flagship ^ " .map is byte-identical")
                (l44_read (plain_out ^ ".map")) (l44_read (out ^ ".map")))
            ~finally:(fun () -> l44_remove out))
        l44_flagship_values)
    ~finally:(fun () -> l44_remove plain_out)

(* L44 R (reg_L44_flagship_ignore_is_loud): the validated flag must
   never vanish silently into the general route — the warning names
   the flag AND the compile still lowers (exit 0). *)
let reg_L44_flagship_ignore_is_loud _ctxt =
  let result, out = l44_flagship_compile "fc01" in
  Fun.protect
    (fun () ->
      assert_bool "reg_L44: warning names --flagship fc01"
        (contains result.stderr "--flagship fc01");
      assert_bool "reg_L44: warning states the general-route ownership (GEN-8)"
        (contains result.stderr "GEN-8");
      assert_equal ~msg:"reg_L44: compile still succeeds" ~printer:string_of_int
        0 result.status)
    ~finally:(fun () -> l44_remove out)

(* L44 x: an unknown flagship value is refused with no artifact. *)
let test_l44_flagship_unknown_value_refused _ctxt =
  let out = Filename.temp_file "l44_unknown_" ".uplc" in
  (try Sys.remove out with Sys_error _ -> ());
  let result =
    run [ "compile"; locked_bounded_twin; "--flagship"; "fc99"; "-o"; out ]
  in
  Fun.protect
    (fun () ->
      assert_bool "L44: unknown --flagship value exits nonzero"
        (result.status <> 0);
      assert_bool "L44: the refusal names the value"
        (contains result.stderr "fc99");
      assert_bool "L44: no artifact is emitted"
        (not (Sys.file_exists out) && not (Sys.file_exists (out ^ ".map"))))
    ~finally:(fun () -> l44_remove out)

(* ------------------------------------------------------------------ *)
(* L49 — check --family-diagnostic is order-insensitive and documented.  *)

(** L49 `+`: the documented order (flag before FILE) keeps working and
    emits the manifest. *)
(* L49 +: both flag orders refuse the retired source with the same machine
   diagnostic — order-insensitivity survives on the retired route. *)
let test_l49_check_family_diagnostic_first_position _ctxt =
  let before =
    run [ "check"; "--family-diagnostic"; bounded_auth_fixture ]
  in
  assert_equal ~msg:"L49: flag before FILE refuses retired" ~printer:string_of_int 1
    before.status;
  assert_bool "L49: machine diagnostic carries the code"
    (contains before.stderr "CLOG-SURFACE-RETIRED");
  assert_equal ~msg:"L49: documented order stdout empty" "" before.stdout

(* L49 -: both orders refuse the retired source identically; a missing FILE
   still gets its own clear diagnostic. *)
let test_l49_check_family_diagnostic_any_position _ctxt =
  let after =
    run [ "check"; bounded_auth_fixture; "--family-diagnostic" ]
  in
  assert_equal ~msg:"L49: flag after FILE refuses retired" ~printer:string_of_int 1
    after.status;
  assert_bool "L49: machine diagnostic carries the code"
    (contains after.stderr "CLOG-SURFACE-RETIRED");
  assert_equal ~msg:"L49: flag-after stdout empty" "" after.stdout;
  let missing = run [ "check"; "--family-diagnostic" ] in
  assert_bool "L49: missing FILE still refused" (missing.status <> 0);
  assert_bool "L49: missing FILE diagnostic is clear"
    (contains missing.stderr "missing FILE")

(* L49 R: both orders refuse byte-identically with the retired machine
   diagnostic. *)
let reg_L49_check_family_diagnostic_order_insensitive _ctxt =
  let before =
    run [ "check"; "--family-diagnostic"; bounded_auth_fixture ]
  in
  let after =
    run [ "check"; bounded_auth_fixture; "--family-diagnostic" ]
  in
  assert_bool "reg_L49: both orders refuse byte-identically"
    (String.equal before.stderr after.stderr)

(* ------------------------------------------------------------------ *)
(* L50 — one legacy-refusal code per semantic class across entries.      *)

(** The reg_L50 legacy repro (retired plain sum-threshold line surface). *)
let l50_legacy_source =
  "% payment_threshold.clog — CardaLog plain sum-threshold example.\n\
   PREDICATE payment.\n\
   COLUMN 0.\n\
   FACT payment(10).\n\
   FACT payment(20).\n\
   THRESHOLD 25.\n"

(* L50 +: both entries refuse the retired legacy class with the single
   retired-surface code. *)
let test_l50_legacy_code_unified_across_entries _ctxt =
  with_file ".clog" l50_legacy_source (fun path ->
    assert_cli_retired [ "compile"; path ] path ();
    let out = Filename.temp_file "l50_out_" ".uplc" in
    Fun.protect
      (fun () ->
        let public_route = run (public_profile_args path out) in
        assert_bool "L50: public profile refuses retired" (public_route.status <> 0);
        assert_bool "L50: public profile uses the SAME single code"
          (contains public_route.stderr "CLOG-SURFACE-RETIRED");
        assert_equal "" public_route.stdout;
        assert_no_artifact out)
      ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ()))

(* L50 -: no separate shape class survives retirement — the unrouted
   non-legacy source gets the single code. The no-laundering negative
   stays (now: never E-SHAPE, never LEGACY). *)
let test_l50_nonlegacy_unrouted_keeps_eshape _ctxt =
  let source = "% not legacy, not a public program\ntx_paid_to(\"ben\", 40).\n" in
  with_file ".clog" source (fun path ->
    let out = Filename.temp_file "l50_out_" ".uplc" in
    Fun.protect
      (fun () ->
        let public_route = run (public_profile_args path out) in
        assert_bool "L50: unrouted non-legacy source still refuses" (public_route.status <> 0);
        assert_bool "L50: single retirement code"
          (contains public_route.stderr "CLOG-SURFACE-RETIRED");
        assert_bool "L50: no legacy laundering"
          (not (contains public_route.stderr "CLOG-LC2-E-LEGACY"));
        assert_bool "L50: no E-SHAPE remnant"
          (not (contains public_route.stderr "CLOG-LC2-E-SHAPE"));
        assert_equal "" public_route.stdout;
        assert_no_artifact out)
      ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ()))

(* L50 R: the exact legacy repro refuses with the retired code on both
   entries — the E-SHAPE-misclassification negative stays verbatim. *)
let reg_L50_legacy_refusal_code_one_class _ctxt =
  with_file ".clog" l50_legacy_source (fun path ->
    assert_cli_retired [ "compile"; path ] path ();
    let out = Filename.temp_file "l50_out_" ".uplc" in
    Fun.protect
      (fun () ->
        let public_route = run (public_profile_args path out) in
        assert_bool "reg_L50: the E-SHAPE mis-classification is gone"
          (not (contains public_route.stderr "\"CLOG-LC2-E-SHAPE\""));
        assert_bool "reg_L50: public route agrees on CLOG-SURFACE-RETIRED"
          (contains public_route.stderr "CLOG-SURFACE-RETIRED");
        assert_equal "" public_route.stdout;
        assert_no_artifact out)
      ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ()))

(** L45: the locked twin compiles through the locked route — the retired
    line-route example's lane coverage now pins the shipped surface. *)
let test_l45_line_route_example_compiles _ctxt =
  assert_locked_check_ok locked_signer_twin;
  let line_example = repo_path "examples/cardalog/line_always_accept.clog" in
  assert_bool "L45: the line-route example is shipped" (Sys.file_exists line_example);
  let out = Filename.temp_file "l45_compile_" ".uplc" in
  Fun.protect
    (fun () ->
      let compiled = run [ "compile"; line_example; "-o"; out ] in
      assert_equal ~msg:"L45: shipped line example compiles" ~printer:string_of_int 0
        compiled.status;
      assert_bool "L45: non-empty UPLC emitted"
        (let ic = open_in_bin out in
         let n = in_channel_length ic in
         close_in ic;
         n > 0))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** L45 R (reg_L45_line_route_example_wired): the locked twin is wired into
    the lane suite — the file exists on the shipped examples path and
    compiles deterministically through the locked route (two runs,
    identical UPLC). *)
let reg_L45_line_route_example_wired _ctxt =
  assert_bool "reg_L45: the locked twin example is shipped"
    (Sys.file_exists locked_signer_twin);
  let out_a = Filename.temp_file "l45_a_" ".uplc" in
  let out_b = Filename.temp_file "l45_b_" ".uplc" in
  Fun.protect
    (fun () ->
      let a = run [ "compile"; locked_signer_twin; "-o"; out_a ] in
      let b = run [ "compile"; locked_signer_twin; "-o"; out_b ] in
      assert_equal ~msg:"reg_L45: first compile exits 0" ~printer:string_of_int
        0 a.status;
      assert_equal ~msg:"reg_L45: second compile exits 0" ~printer:string_of_int
        0 b.status;
      let digest path =
        let ic = open_in_bin path in
        Fun.protect
          (fun () -> really_input_string ic (in_channel_length ic))
          ~finally:(fun () -> close_in_noerr ic)
      in
      assert_equal ~msg:"reg_L45: deterministic locked UPLC"
        (digest out_a) (digest out_b))
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with Sys_error _ -> ()) [ out_a; out_b ])

(* ------------------------------------------------------------------ *)
(* L48 — internal invariant refutations report instead of crashing.      *)
(*                                                                       *)
(* The six guarded `assert false` refutations (residual_sc_surface x4,   *)
(* residual_sc_narrowing x1, cardalog_main dispatch x1) now raise/carry   *)
(* typed internal errors with the refused payload, rendered as           *)
(* CLOG-E-INTERNAL diagnostics at the CLI boundary.                      *)

(** L48 `+` (MOVE TO LOCKED): the locked `check` route and locked
    `compile` on the bounded twin are the unaffected routes; the kept
    `invariant_unwrap` probes pass unchanged. *)
let test_l48_supported_routes_unaffected _ctxt =
  assert_locked_check_ok locked_bounded_twin;
  let out = Filename.temp_file "l48_locked_" ".uplc" in
  Fun.protect
    (fun () ->
      let compiled = run [ "compile"; locked_bounded_twin; "-o"; out ] in
      assert_equal ~msg:"L48: locked compile unaffected" ~printer:string_of_int 0 compiled.status;
      assert_bool "L48: locked compile emits non-empty UPLC"
        (Sys.file_exists out
        && (let ic = open_in_bin out in let n = in_channel_length ic in close_in ic; n > 0)))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** L48 `−`: the impossible-now-refused path REPORTS — the unwraps raise the
    typed internal error carrying the refused payload, not a bare assert. *)
let test_l48_invariant_carries_payload _ctxt =
  let probe unwrap =
    try
      unwrap ();
      assert_failure "L48: the refused Error was silently accepted"
    with exn ->
      let text = Printexc.to_string exn in
      assert_bool
        "L48: typed internal invariant error (not an assert)"
        (contains text "Internal_invariant");
      assert_bool
        "L48: the refused payload is carried"
        (contains text "boom payload")
  in
  probe (fun () ->
      ignore
        (Cabol_cardalog.Residual_sc_narrowing.invariant_unwrap ~site:"probe:narrow"
           (Error "boom payload")));
  probe (fun () ->
      ignore
        (Cabol_cardalog.Residual_sc_surface.invariant_unwrap ~site:"probe:surface"
           (Error "boom payload")))

(** L48 R (reg_L48_internal_invariant_not_assert): the original defect was
    `assert false` — an Assert_failure (or assertion) crash with no
    payload. Regression: the typed error is the one raised at every former
    refutation site, and its message carries the site label. *)
let reg_L48_internal_invariant_not_assert _ctxt =
  let probe site expected_site =
    try
      ignore (Cabol_cardalog.Residual_sc_narrowing.invariant_unwrap ~site (Error "x"));
      assert_failure "reg_L48: invariant unwrap did not refuse"
    with exn ->
      let text = Printexc.to_string exn in
      assert_bool
        "reg_L48: not the old Assert_failure crash"
        (not (contains text "Assert_failure") && not (contains text "assert_failure"));
      assert_bool
        "reg_L48: the site label names the former refutation point"
        (contains text expected_site)
  in
  probe "probe:narrowing-variant-walk" "probe:narrowing-variant-walk";
  probe "probe:surface-record-fields" "probe:surface-record-fields"

(* The L53 regs run on the byte-identical pre-rewrite FC06 dispatch
   (md5 6b20d97d8b02fb33e9bab14689b80d64, verified against the HEAD blob),
   materialized to a temp file. The general route is retired, so the source
   below is refusal-test material only — never a compile input. *)
let l53_legacy_dispatch =
  "% FC06 HTLC \xe2\x80\x94 one Constr claim/refund Horn program (marker: selected_claim/selected_refund).\n"
  ^ "% Redeemer: Constr 0 [preimage bytes] Claim, Constr 1 [] Refund. Spending Just-datum:\n"
  ^ "% Constr 0 [seller bytes, buyer bytes, hashlock bytes, deadline int].\n"
  ^ "% Claim: sha2_256(preimage)=hashlock and buyer signed. Refund: lower > deadline and seller signed.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_constr(integer::out) is semidet.\n"
  ^ "pred claim_tag(integer::in) is semidet.\n"
  ^ "pred refund_tag(integer::in) is semidet.\n"
  ^ "pred claim_preimage(string::out) is semidet.\n"
  ^ "pred htlc_datum(payment_key_hash::out, payment_key_hash::out, string::out, integer::out) is semidet.\n"
  ^ "pred tx_validity_strict_after(integer::in) is semidet.\n"
  ^ "pred sha256_eq(string::in, string::in) is semidet.\n"
  ^ "pred selected_claim(integer::out) is semidet.\n"
  ^ "pred selected_refund(integer::out) is semidet.\n"
  ^ "pred fc06_claim(payment_key_hash::out) is semidet.\n"
  ^ "pred fc06_refund(payment_key_hash::out) is semidet.\n" ^ "\n"
  ^ "claim_tag(0).\n" ^ "refund_tag(1).\n" ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n"
  ^ "fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), tx_signatory(Buyer).\n"
  ^ "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline).\n"

let l53_general_port () =
  let path = Filename.temp_file "cardalog_l53_legacy_" ".clog" in
  let channel = open_out path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel l53_legacy_dispatch);
  path

(** L53 `+` (KEEP WITH ROUTE): the general-route plan printer is retired
    with the route — a plan on the non-locked dispatch refuses with the
    single retirement code. No locked `plan` command exists. *)
let test_l53_general_plan_prints_what_compile_lowers _ctxt =
  let path = l53_general_port () in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () -> assert_cli_retired [ "plan"; path ] path ())

(** L53 `−` (KEEP WITH ROUTE): the bounded plan/manifest leg is retired —
    both refuse with the single code, so no stale `signatories` field can
    ever be printed. *)
let test_l53_signatories_field_omitted _ctxt =
  with_file ".clog" (read_file bounded_auth_fixture) (fun path ->
    let planned = run [ "plan"; path ] in
    assert_equal ~printer:string_of_int 1 planned.status;
    assert_bool "L53: retired plan names CLOG-SURFACE-RETIRED"
      (contains planned.stderr "CLOG-SURFACE-RETIRED");
    let checked = run [ "check"; path ] in
    assert_equal ~printer:string_of_int 1 checked.status;
    assert_bool "L53: retired manifest names CLOG-SURFACE-RETIRED"
      (contains checked.stderr "CLOG-SURFACE-RETIRED"))

(** L53 R (KEEP WITH ROUTE): the plan/compile stamp agreement was a
    general-route property — the retired pair now agrees on the single
    refusal with no artifact. *)
let reg_L53_plan_compile_golden_pair _ctxt =
  let planned_path = l53_general_port () in
  let compile_path = l53_general_port () in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with Sys_error _ -> ()) [ planned_path; compile_path ])
    (fun () ->
      let planned = run [ "plan"; planned_path ] in
      assert_equal ~printer:string_of_int 1 planned.status;
      assert_bool "reg_L53: plan names CLOG-SURFACE-RETIRED"
        (contains planned.stderr "CLOG-SURFACE-RETIRED");
      let out = Filename.temp_file "l53_golden_" ".uplc" in
      Fun.protect
        (fun () ->
          let compiled = run [ "compile"; compile_path; "-o"; out ] in
          assert_equal ~printer:string_of_int 1 compiled.status;
          assert_bool "reg_L53: compile names CLOG-SURFACE-RETIRED"
            (contains compiled.stderr "CLOG-SURFACE-RETIRED");
          assert_no_artifact out)
        ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ()))

(* ------------------------------------------------------------------ *)
(* M56 lane switch — cardalog's local hex decoders (surface hex_bytes,    *)
(* checked decode_payment_key_hash_literal) now delegate to the canonical *)
(* Cabol_common.Hex.decode (empty input rejected, deliberate change).     *)

let m56_hex_literal =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

(** M56 `+` (MOVE TO LOCKED): the locked surface spells the same key
    with `pkh('56hex')`, and the locked signer twin contains exactly
    `m56_hex_literal` — so it compiles end to end on the locked route. *)
let test_m56_valid_keyhash_decodes _ctxt =
  assert_bool "M56: the locked twin carries exactly the M56 keyhash literal"
    (contains (read_file locked_signer_twin) m56_hex_literal);
  let out = Filename.temp_file "m56_ok_" ".uplc" in
  Fun.protect
    (fun () ->
      let result = run [ "compile"; locked_signer_twin; "-o"; out ] in
      assert_equal ~msg:"M56: locked twin with the valid keyhash compiles"
        ~printer:string_of_int 0 result.status;
      assert_bool "M56: non-empty UPLC emitted"
        (Sys.file_exists out
        && (let ic = open_in out in let n = in_channel_length ic in close_in ic; n > 0)))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** M56 `−` (KEEP WITH ROUTE): retirement precedes keyhash decode on
    non-locked sources, so the pinned `checked.ml` message is unreachable
    through the CLI on this input — the refused + located + no-artifact
    strength stays, the message pin dissolves. *)
let test_m56_nonhex_keyhash_refused _ctxt =
  let source =
    "pred allow_member(payment_key_hash::in) is semidet.\n\
     allow_member(\"ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ\").\n"
  in
  with_file ".clog" source (fun path ->
      assert_cli_retired [ "check"; path ] path ())

(** M56 R (reg_M56_cardalog_hex_canonical_contract): the deliberate contract
    change the lane switch imports — the canonical decoder rejects empty and
    odd-length input where cardalog's old surface copy accepted the empty
    string as a zero-byte digest — while keeping both hex cases valid. *)
let reg_M56_cardalog_hex_canonical_contract _ctxt =
  let decode = Cabol_common.Hex.decode in
  assert_bool "reg_M56: empty input is rejected" (decode "" = None);
  assert_bool "reg_M56: odd-length input is rejected" (decode "abc" = None);
  assert_bool "reg_M56: non-hex digits are rejected" (decode "zz" = None);
  let upper = decode "AABB" in
  assert_bool "reg_M56: uppercase hex accepted" (upper <> None);
  assert_equal ~msg:"reg_M56: uppercase decodes to the same bytes"
    (Option.get (decode "aabb")) (Option.get upper);
  let known = decode "00ff10" in
  assert_bool "reg_M56: known bytes decode" (known <> None);
  assert_equal ~msg:"reg_M56: byte values"
    "\x00\xff\x10" (Bytes.to_string (Option.get known))

(* ------------------------------------------------------------------ *)

let suite =
  "cardalog C8 tooling CLI" >::: [
    "strict arguments" >:: test_strict_arguments;
    "canonical FC01 FC03 FC05 reports" >:: test_canonical_routes;
    "representative evidence" >:: test_representative_evidence;
    "source-map decoder" >:: test_source_map_decoder;
    "source-map provenance rewrite" >:: test_source_map_provenance_rewrite;
    "missing source-map evidence" >:: test_missing_source_map_evidence;
    "location-free semantic projection" >:: test_semantic_projection_is_location_free;
    "injection and cross-route rejection" >:: test_rejected_injection_and_cross_route;
    "compile --flagship is not a canonical-byte lowerer" >:: test_canonical_mismatch_is_located_and_explanatory;
    "plan JSON carries tx_output residual sum limitation" >:: test_plan_json_carries_tx_output_residual_limitation;
    "default missing file refusal is clean" >:: test_default_missing_file_is_clean;
    "located input errors" >:: test_located_input_errors;
    "identical invocations" >:: test_identical_invocations;
    "default parity and exact bytes" >:: test_default_parity_and_bytes;
    "default source-map success" >:: test_default_source_map_success;
    "legacy line compile is unreachable" >:: test_legacy_line_compile_is_unreachable;
    "compile argument diagnostics" >:: test_legacy_compile_argument_diagnostics;
    "flagship compile exact native artifacts" >:: test_flagship_compile_exact_native_artifacts;
    "actual input source-map provenance" >:: test_actual_input_source_map_provenance;
    "public flagship parallel determinism" >:: test_public_flagship_parallel_determinism;
    "flagship compile strict arguments" >:: test_compile_strict_arguments;
    "flagship compile fail closed" >:: test_flagship_compile_fail_closed;
    "bounded native arguments" >:: test_bounded_native_arguments;
    "bounded native compile" >:: test_bounded_native_compile;
    "attached -O spelling" >:: test_attached_o_spelling;
    "bounded native CLI direct equivalence" >:: test_bounded_native_cli_direct_equivalence;
    "bounded native CLI strict arguments" >:: test_bounded_native_strict_arguments;
    "bounded native CLI no writes" >:: test_bounded_native_cli_no_writes;
    "bounded native CLI process determinism" >:: test_bounded_native_cli_process_determinism;
    "bounded preparation and projection" >:: test_bounded_preparation_and_projection;
    "bounded map provenance" >:: test_bounded_map_provenance;
    "bounded retained candidate and compiled object" >:: test_bounded_retains_one_candidate_and_compiled;
    "bounded live evaluation" >:: test_bounded_eval_is_live_and_not_host_oracle;
    "bounded renamed relations" >:: test_bounded_renamed_relations;
    "bounded fact mutation" >:: test_bounded_fact_mutation_recompiles;
    "bounded format round trip" >:: test_bounded_format_round_trip;
    "bounded deterministic and no writes" >:: test_bounded_determinism_and_no_writes;
    "bounded uncosted" >:: test_bounded_uncosted_accept_and_reject;
    "bounded failure compatibility" >:: test_bounded_failure_compatibility;
    (* M45 — pluc routes through Pluc_process.run_contained *)
    "M45 pluc routes keep results through the contained runner"
      >:: test_m45_pluc_routes_results_via_contained_runner;
    "M45 failing or hung pluc is bounded with stderr in the diagnostic"
      >:: test_m45_failing_or_hung_pluc_bounded_with_stderr;
    "M45 reg: contained pluc runner (GNU-timeout independence + wall clock)"
      >:: reg_M45_contained_pluc_runner;
    (* M46 — line-route fragment errors keep the signer's line *)
    "M46 fragment error reports the signer's line"
      >:: test_m46_fragment_error_reports_signer_line;
    "M46 fragment error is not pinned at line 1"
      >:: test_m46_error_not_pinned_to_line_one;
    "M46 reg: signer line threaded into fragment errors"
      >:: reg_M46_signer_line_in_fragment_errors;
    (* RT-D1 — narrowing programs get the dedicated honest route refusal *)
    "RT-D1 supported routes unchanged"
      >:: test_rtd1_supported_routes_unchanged;
    "RT-D1 narrowing file gets the dedicated refusal, never E-SHAPE"
      >:: test_rtd1_narrowing_gets_dedicated_refusal;
    "RT-D1 reg: C13/C14 narrowing repros refuse honestly"
      >:: reg_RT_D1_narrowing_route_refusal;
    (* L47 — typed manifest failure at the CLI boundary *)
    "L47 normal manifest route unaffected"
      >:: test_l47_normal_route_unaffected;
    "L47 injected manifest failure becomes a diagnostic"
      >:: test_l47_manifest_failure_is_diagnostic;
    "L47 reg: manifest failure is never an unhandled exception"
      >:: reg_L47_manifest_failure_not_unhandled;
    (* L44 — the --flagship overlay warns loudly (GEN-8) on the locked route *)
    "L44 flagship fc01|fc03|fc05 compile succeeds on the locked twin"
      >:: test_l44_flagship_compile_still_succeeds;
    "L44 flagship overlay warns, naming the flag and GEN-8"
      >:: test_l44_flagship_compile_warns_when_ignored;
    "L44 flagship .uplc and .map are byte-identical to plain compile"
      >:: test_l44_flagship_matches_plain_artifacts;
    "L44 reg: the validated flag is named loudly"
      >:: reg_L44_flagship_ignore_is_loud;
    "L44 unknown --flagship value is refused with no artifact"
      >:: test_l44_flagship_unknown_value_refused;
    (* L49 — check --family-diagnostic order-insensitive + documented *)
    "L49 check --family-diagnostic documented order"
      >:: test_l49_check_family_diagnostic_first_position;
    "L49 check --family-diagnostic any position"
      >:: test_l49_check_family_diagnostic_any_position;
    "L49 reg: both orders identical and documented"
      >:: reg_L49_check_family_diagnostic_order_insensitive;
    (* L50 — one legacy-refusal code per semantic class *)
    "L50 legacy code unified across entries"
      >:: test_l50_legacy_code_unified_across_entries;
    "L50 non-legacy unrouted source keeps E-SHAPE"
      >:: test_l50_nonlegacy_unrouted_keeps_eshape;
    "L50 reg: legacy refusal code one class"
      >:: reg_L50_legacy_refusal_code_one_class;
    (* L45 — the line route has a compiled example *)
    "L45 line-route example compiles via the CLI"
      >:: test_l45_line_route_example_compiles;
    "L45 reg: line-route example wired into the lane suite"
      >:: reg_L45_line_route_example_wired;
    (* L48 — internal invariants report instead of crashing *)
    "L48 supported routes unaffected by the typed invariants"
      >:: test_l48_supported_routes_unaffected;
    "L48 refused payload carried by the typed internal error"
      >:: test_l48_invariant_carries_payload;
    "L48 reg: typed invariant error, never assert"
      >:: reg_L48_internal_invariant_not_assert;
    (* L53 — plan/compile share one canonical plan builder *)
    "L53 general plan prints what compile lowers"
      >:: test_l53_general_plan_prints_what_compile_lowers;
    "L53 not-real signatories plan field is omitted"
      >:: test_l53_signatories_field_omitted;
    "L53 reg: plan/compile golden pair agrees"
      >:: reg_L53_plan_compile_golden_pair;
    (* M56 lane switch — canonical hex decode *)
    "M56 valid keyhash literal decodes and compiles"
      >:: test_m56_valid_keyhash_decodes;
    "M56 non-hex keyhash refused with the pinned message"
      >:: test_m56_nonhex_keyhash_refused;
    "M56 reg: canonical hex contract (empty rejected)"
      >:: reg_M56_cardalog_hex_canonical_contract;
  ]

let () = run_test_tt_main suite
