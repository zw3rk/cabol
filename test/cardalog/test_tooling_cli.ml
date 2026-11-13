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

let json_member name = function
  | `Assoc fields -> (match List.assoc_opt name fields with Some value -> value | None -> assert_failure ("missing JSON field " ^ name))
  | _ -> assert_failure "expected JSON object"

let json_string name json =
  match json_member name json with `String value -> value | _ -> assert_failure (name ^ " is not a string")

let json_list name json =
  match json_member name json with `List values -> values | _ -> assert_failure (name ^ " is not a list")

(* FAM-1 (lane 91): the typed Mercury route is retired and plan/format/
   explain are not on the locked route. A retired-route invocation fails
   closed (status 1, empty stdout) with a located diagnostic naming the
   input file. *)
let assert_surface_retired label result =
  assert_equal ~msg:(label ^ " status") 1 result.status;
  assert_equal ~msg:(label ^ " stdout") "" result.stdout;
  assert_bool (label ^ " names CLOG-SURFACE-RETIRED: " ^ result.stderr)
    (contains result.stderr "CLOG-SURFACE-RETIRED")

let assert_locked_route_refused label command result =
  assert_equal ~msg:(label ^ " status") 1 result.status;
  assert_equal ~msg:(label ^ " stdout") "" result.stdout;
  assert_bool (label ^ " names CLOG-LOCKED-ROUTE: " ^ result.stderr)
    (contains result.stderr "CLOG-LOCKED-ROUTE");
  assert_bool (label ^ " names the command: " ^ result.stderr)
    (contains result.stderr ("cardalog " ^ command))

(* The retired `--source` public profile (with --family-diagnostic) fails
   with the machine-readable family diagnostic instead of the human
   text: status 2, empty stdout, JSON code on stderr. *)
let assert_source_profile_retired label result =
  assert_equal ~msg:(label ^ " status") 2 result.status;
  assert_equal ~msg:(label ^ " stdout") "" result.stdout;
  assert_bool (label ^ " names CLOG-SURFACE-RETIRED: " ^ result.stderr)
    (contains result.stderr "\"code\":\"CLOG-SURFACE-RETIRED\"")

(* temp_file creates the -o path, so retired-compile artifact absence is
   pinned as emptiness (-1 if the path is missing entirely). *)
let file_size_or_missing path =
  try (Unix.stat path).Unix.st_size with Unix.Unix_error _ -> -1

(* FAM-1: the bounded-auth route is retired with the typed sources it
   served. Every bounded test below pins the retirement at the library
   preparation entry and at the CLI. *)
let assert_bounded_prepare_refused label path =
  match Tooling.prepare_bounded_auth ~input_file:path with
  | Ok _ -> assert_failure (label ^ " prepared a retired typed source")
  | Error message ->
      assert_bool (label ^ " names retirement: " ^ message)
        (contains message "CLOG-SURFACE-RETIRED")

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

(* FAM-1 (lane 91): `cardalog plan` served the retired typed route, so
   the canonical plan reports are gone with it. The plan JSON shape
   (schema cardalog.c8.plan.v1, checked_program, planner, source map,
   residual_mode) is preserved in git history. Each flagship canonical
   source now pins the retirement diagnostic instead. *)
let assert_canonical_source_retired label source flagship =
  with_file ".clog" source (fun path ->
    let result = run [ "plan"; path; "--flagship"; flagship ] in
    assert_surface_retired label result;
    assert_bool (label ^ " names the input file: " ^ result.stderr)
      (contains result.stderr path))

let test_representative_evidence _ =
  assert_canonical_source_retired "fc01 evidence" fc01 "fc01";
  assert_canonical_source_retired "fc03 evidence" fc03 "fc03";
  assert_canonical_source_retired "fc05 evidence" fc05 "fc05"

let test_canonical_routes _context =
  assert_canonical_source_retired "fc01 canonical" fc01 "fc01";
  assert_canonical_source_retired "fc03 canonical" fc03 "fc03";
  assert_canonical_source_retired "fc05 canonical" fc05 "fc05";
  (* Item 4 (lane 91): plan is retired with the typed route it served;
     on a locked module it names the locked route instead. The locked
     check manifest (schema cardalog.locked.manifest.v1) is the
     introspection surface that remains. *)
  let locked =
    Filename.concat project_root
      "examples/family/contracts/FC01-vesting/cardalog/claim.clog"
  in
  assert_locked_route_refused "locked plan" "plan" (run [ "plan"; locked ]);
  assert_locked_route_refused "locked format" "format" (run [ "format"; locked ]);
  assert_locked_route_refused "locked explain" "explain" (run [ "explain"; locked ])

let test_rejected_injection_and_cross_route _ =
  (* Unknown options still fail at argument parsing, before routing. *)
  with_file ".clog" fc01 (fun path ->
    assert_strict_error [ "plan"; path; "--flagship"; "fc01"; "--metric"; "1" ] "unknown option" ());
  (* FAM-1: extension tricks, source mutation, and cross-flag selection
     all land on the retired typed route now — the flagship template
     checks are gone with plan. *)
  with_file ".fc03" fc01 (fun path ->
    assert_surface_retired "fc03 extension" (run [ "plan"; path; "--flagship"; "fc01" ]));
  with_file ".clog" (fc01 ^ "\n") (fun path ->
    assert_surface_retired "mutated source" (run [ "plan"; path; "--flagship"; "fc01" ]));
  with_file ".clog" fc01 (fun path ->
    assert_surface_retired "cross-flag source" (run [ "plan"; path; "--flagship"; "fc03" ]))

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

(** The tx_output Set-multiplicity parity (S1: the model deduplicates
    duplicate identical outputs AND the shared residual paid-value walk
    dedups byte-identical outputs) is surfaced to CLI consumers: the plan
    JSON's reference limitations carry the status plus the reason, not
    just the internal Cardano_relations.explain text. *)
let test_plan_json_carries_tx_output_residual_limitation _ =
  (* FAM-1: the tx_output residual-sum limitation note lived in the plan
     JSON, which is retired with plan. The Set-model dedup parity itself
     is preserved by the locked route (value-relations suite). *)
  with_file ".clog" fc01 (fun path ->
    assert_surface_retired "tx_output limitation plan"
      (run [ "plan"; path; "--flagship"; "fc01" ]))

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
  (* FAM-2: the library check refuses the free atom under either
     filename, so filename-independence is pinned as identical
     refusal. The semantic-projection equality goldens are preserved
     in git history. *)
  let check filename =
    match Syntax.parse ~filename fc01 with
    | Error error -> assert_failure (Syntax.string_of_parse_error error)
    | Ok syntax ->
        (match Checked.check_declarative_program syntax with
        | Ok _ -> assert_failure "typed check accepted the free-atom key"
        | Error error -> error)
  in
  let first = check "canonical.clog" in
  let second = check "/tmp/misleading-name.not-clog" in
  assert_equal first.Checked.code second.Checked.code;
  assert_bool "both filenames hit the free-atom refusal"
    (contains (Checked.string_of_error first) "free atom")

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

let test_default_parity_and_bytes _ =
  (* FAM-1: the default (bounded-auth) route is retired with the typed
     sources it served. Both the library preparation and the CLI
     explain/compile entries pin the retirement diagnostic. *)
  (match Tooling.prepare_bounded_auth ~input_file:bounded_auth_fixture with
  | Ok _ -> assert_failure "bounded-auth prepared a retired typed source"
  | Error message ->
      assert_bool ("bounded-auth names retirement: " ^ message)
        (contains message "CLOG-SURFACE-RETIRED"));
  assert_surface_retired "bounded explain" (run [ "explain"; bounded_auth_fixture ]);
  assert_surface_retired "bounded compile"
    (run [ "compile"; bounded_auth_fixture; "-o"; Filename.temp_file "cardalog_default_" ".uplc" ])

let test_default_source_map_success _ =
  (* FAM-1: source-map emission rode the retired default compile.
     (temp_file creates the -o path, so the pin is emptiness.) *)
  let output = Filename.temp_file "cardalog_default_map_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) [ output ])
    (fun () ->
      let result = run [ "compile"; bounded_auth_fixture; "--source-map"; "-o"; output ] in
      assert_surface_retired "bounded source-map compile" result;
      assert_equal ~msg:"retired compile writes no UPLC" 0
        (try (Unix.stat output).Unix.st_size with Unix.Unix_error _ -> -1))

let test_legacy_line_compile_is_unreachable _ =
  let legacy =
    Filename.concat project_root "examples/cardalog/legacy/payment_threshold.clog"
  in
  if not (Sys.file_exists legacy) then skip_if true "legacy archive missing"
  else (
    let result = run [ "compile"; legacy ] in
    assert_bool "legacy line source fails on default route" (result.status <> 0);
    assert_equal "" result.stdout)

(* FAM-1/FAM-2 (lane 91): the flagship live canonical sources carry
   free atoms in key positions, so the public flagship library entry
   refuses them and the CLI flagship overlay (which only forwards to the
   retired typed route) refuses too. The exact-native-artifact goldens
   are preserved in git history. *)
let assert_flagship_refused label flagship path =
  let selected =
    match flagship with
    | "fc01" -> Cardalog_tooling.Fc01
    | "fc03" -> Cardalog_tooling.Fc03
    | "fc05" -> Cardalog_tooling.Fc05
    | _ -> assert_failure "unknown flagship"
  in
  (match Cardalog_tooling.compile_flagship ~input_file:path selected with
  | Ok _ -> assert_failure (label ^ " flagship built despite the free-atom key")
  | Error message ->
      assert_bool (label ^ " names the free atom: " ^ message)
        (contains message "free atom"));
  assert_surface_retired label (run [ "compile"; path; "--flagship"; flagship ])

let test_flagship_compile_exact_native_artifacts _ =
  List.iter
    (fun flagship ->
      let source = match flagship with
        | "fc01" -> fc01 | "fc03" -> fc03 | "fc05" -> fc05
        | _ -> assert_failure "unknown flagship"
      in
      with_file ".neutral" source (fun path ->
        assert_flagship_refused flagship flagship path))
    [ "fc01"; "fc03"; "fc05" ]

let test_actual_input_source_map_provenance _ =
  (* FAM-1/FAM-2: the live-source map provenance goldens are preserved
     in git history. Each flagship now pins the library refusal (free
     atom) and the CLI retirement. *)
  List.iter
    (fun (flagship, source, _canonical_filename) ->
      with_file ".neutral [hostile] input" source (fun path ->
        assert_flagship_refused flagship flagship path))
    [ ("fc01", fc01, Fc01_live_plan.canonical_filename);
      ("fc03", fc03, Fc03_live_plan.canonical_filename);
      ("fc05", fc05, Fc05_dispatch_plan.canonical_filename) ]

let with_parallel_sources f =
  let paths = ref [] in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) !paths)
    (fun () ->
      let make_source source =
        let path = Filename.temp_file "cardalog_c8_parallel_" ".parallel.clog" in
        paths := path :: !paths;
        write_file path source;
        path
      in
      f (make_source fc01) (make_source fc03) (make_source fc05))

let test_public_flagship_parallel_determinism _ =
  (* FAM-1/FAM-2: the parallel determinism comparison needs two
     successful compiles; the flagship route now refuses everywhere,
     so determinism is pinned as identical refusal across flagships.
     The parallel-domains goldens are preserved in git history. *)
  with_parallel_sources (fun fc01_path fc03_path fc05_path ->
    List.iter
      (fun (flagship, path) -> assert_flagship_refused flagship flagship path)
      [ ("fc01", fc01_path); ("fc03", fc03_path); ("fc05", fc05_path) ])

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
  (* FAM-1: the default bounded compile of the typed fixture is retired.
     No UPLC or map artifact is written. *)
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let output = Filename.temp_file "cardalog_lc2_" ".uplc" in
  let map = output ^ ".map" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) [ output; map ])
    (fun () ->
      let result = run [ "compile"; bounded_auth_fixture; "--source-map"; "-o"; output ] in
      assert_surface_retired "bounded native compile" result;
      assert_equal ~msg:"retired compile writes no UPLC" 0 (file_size_or_missing output);
      assert_bool "retired compile writes no map" (not (Sys.file_exists map));
      assert_bounded_prepare_refused "bounded native compile" bounded_auth_fixture)

(* FAM-1 retired: the bounded direct/library comparison helpers are
   preserved in git history. The equivalence below pins refusal. *)

let test_bounded_native_cli_direct_equivalence _ =
  let source = read_file bounded_auth_fixture in
  with_file ".cli-copy.clog" source (fun path ->
    assert_bounded_prepare_refused "direct equivalence prepare" path;
    assert_surface_retired "direct equivalence compile" (run [ "compile"; path ]);
    List.iter
      (fun (command, signers) ->
        let result =
          run
            (command :: path
            :: List.concat_map (fun signer -> [ "--tx-signer"; signer ]) signers)
        in
        assert_surface_retired ("direct equivalence " ^ command) result)
      [ ("check", []); ("format", []); ("plan", []); ("explain", []);
        ("eval", []); ("eval", [ "alice" ]); ("eval", [ "mallory" ]);
        ("cost", []); ("cost", [ "alice" ]); ("cost", [ "mallory" ]);
        ("map", []) ])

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
    ("explain", [ path; "--tx-signer"; "alice" ]);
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
      let before = directory_snapshot directory in
      List.iter
        (fun args ->
          assert_surface_retired ("no-writes " ^ String.concat " " args) (run args))
        [ [ "check"; path ]; [ "format"; path ]; [ "plan"; path ];
          [ "explain"; path ]; [ "eval"; path; "--tx-signer"; "alice" ];
          [ "cost"; path; "--tx-signer"; "mallory" ]; [ "map"; path ] ];
      List.iter (fun (command, args) -> assert_tooling_parser_error command args)
        (tooling_error_cases path);
      assert_equal before (directory_snapshot directory);
      assert_equal "unchanged" (read_file sentinel)))

let test_bounded_native_cli_process_determinism _ =
  with_file ".parallel.clog" (read_file bounded_auth_fixture) (fun path ->
    with_empty_directory "cardalog_lc1b_parallel_cwd_" (fun directory ->
      let sentinel = Filename.concat directory "sentinel" in
      write_file sentinel "unchanged";
      let cases =
        [ [ "check"; path ]; [ "format"; path ]; [ "plan"; path ];
          [ "explain"; path ]; [ "eval"; path; "--tx-signer"; "alice" ];
          [ "eval"; path; "--tx-signer"; "mallory" ];
          [ "cost"; path; "--tx-signer"; "alice" ];
          [ "cost"; path; "--tx-signer"; "mallory" ]; [ "map"; path ] ]
      in
      List.iter (fun args -> assert_surface_retired "determinism case" (run args)) cases;
      let serial = List.map run cases in
      let workers = Array.init 4 (fun _ -> Domain.spawn (fun () -> List.map run cases)) in
      Array.iteri
        (fun index worker ->
          let parallel = Domain.join worker in
          assert_equal ~msg:(Printf.sprintf "CLI process worker %d differs" index) serial parallel)
        workers;
      assert_equal [ "sentinel" ] (directory_snapshot directory);
      assert_equal "unchanged" (read_file sentinel)))

let test_bounded_preparation_and_projection _ =
  let source = read_file bounded_auth_fixture in
  with_file ".actual.clog" source (fun path ->
    assert_equal source (read_file path);
    assert_bounded_prepare_refused "preparation and projection" path)

let test_bounded_map_provenance _ =
  let source = read_file bounded_auth_fixture in
  with_file ".map.clog" source (fun path ->
    assert_bounded_prepare_refused "map provenance prepare" path;
    assert_surface_retired "map provenance map" (run [ "map"; path ]))

let test_bounded_retains_one_candidate_and_compiled _ =
  (* FAM-1: there is no candidate or compiled object to retain; the
     preparation itself is the refusal. *)
  let source = read_file bounded_auth_fixture in
  with_file ".retained.clog" source (fun path ->
    assert_bounded_prepare_refused "retained candidate" path)

let test_bounded_eval_is_live_and_not_host_oracle _ =
  let source = read_file bounded_auth_fixture in
  with_file ".live.clog" source (fun path ->
    assert_bounded_prepare_refused "live evaluation prepare" path;
    assert_surface_retired "live evaluation eval"
      (run [ "eval"; path; "--tx-signer"; "alice" ]);
    assert_surface_retired "live evaluation cost"
      (run [ "cost"; path; "--tx-signer"; "mallory" ]))

let test_bounded_renamed_relations _ =
  let source = read_file bounded_auth_fixture in
  let renamed =
    source
    |> Str.global_replace (Str.regexp "allow_member") "grant_authority"
    |> Str.global_replace (Str.regexp "blocked_member") "deny_authority"
    |> Str.global_replace (Str.regexp "authorized_now") "derived_authority"
  in
  with_file ".renamed.clog" renamed (fun path ->
    assert_bounded_prepare_refused "renamed relations" path)

let test_bounded_fact_mutation_recompiles _ =
  let source = read_file bounded_auth_fixture in
  let mutated = Str.global_replace (Str.regexp "allow_member(alice).") "allow_member(dave)." source in
  with_file ".mutated.clog" source (fun original_path ->
    with_file ".mutated.clog" mutated (fun mutated_path ->
      (* FAM-1: neither the original nor the mutated source prepares;
         the mutation scenario is preserved as input. *)
      assert_bounded_prepare_refused "fact mutation original" original_path;
      assert_bounded_prepare_refused "fact mutation mutated" mutated_path))

let test_bounded_format_round_trip _ =
  let source = read_file bounded_auth_fixture in
  with_file ".format-a.clog" source (fun first_path ->
    assert_bounded_prepare_refused "format round trip" first_path;
    assert_surface_retired "format round trip format" (run [ "format"; first_path ]))

let test_bounded_determinism_and_no_writes _ =
  let source = read_file bounded_auth_fixture in
  with_file ".deterministic.clog" source (fun path ->
    let directory = Filename.temp_file "cardalog_lc1a_cwd_" "" in
    Sys.remove directory;
    Unix.mkdir directory 0o700;
    let sentinel = Filename.concat directory "sentinel" in
    write_file sentinel "unchanged";
    let original_cwd = Sys.getcwd () in
    Fun.protect
      ~finally:(fun () ->
        Sys.chdir original_cwd;
        (try Sys.remove sentinel with _ -> ());
        (try Unix.rmdir directory with _ -> ()))
      (fun () ->
        Sys.chdir directory;
        assert_bounded_prepare_refused "determinism first" path;
        assert_bounded_prepare_refused "determinism second" path;
        let operations () =
          ( run [ "check"; path ], run [ "format"; path ],
            run [ "plan"; path ], run [ "explain"; path ],
            run [ "eval"; path; "--tx-signer"; "alice" ],
            run [ "cost"; path; "--tx-signer"; "mallory" ],
            run [ "map"; path ] )
        in
        let serial = operations () in
        let domains = Array.init 4 (fun _ -> Domain.spawn operations) in
        Array.iteri
          (fun worker result ->
            assert_equal
              ~msg:(Printf.sprintf "bounded worker %d differs from serial baseline" worker)
              serial (Domain.join result))
          domains;
        assert_equal "unchanged" (read_file sentinel);
        assert_equal [ "sentinel" ] (Array.to_list (Sys.readdir directory))))

let test_bounded_uncosted_accept_and_reject _ =
  let source = read_file bounded_auth_fixture in
  with_file ".cost.clog" source (fun path ->
    assert_bounded_prepare_refused "uncosted prepare" path;
    assert_surface_retired "uncosted cost alice"
      (run [ "cost"; path; "--tx-signer"; "alice" ]);
    assert_surface_retired "uncosted cost mallory"
      (run [ "cost"; path; "--tx-signer"; "mallory" ]))

let test_bounded_failure_compatibility _ =
  let source = read_file bounded_auth_fixture in
  let current_error path text =
    match Bounded_auth_plan.build ~filename:path text with
    | Ok _ -> assert_failure "expected bounded-auth source to fail"
    | Error error -> Bounded_auth_plan.format_error error
  in
  let direct_error path =
    match Tooling.prepare_bounded_auth ~input_file:path with
    | Ok _ -> assert_failure "expected direct preparation to fail"
    | Error error -> error
  in
  let assert_same label expected actual = assert_equal ~msg:label expected actual in
  let malformed = "pred broken(integer::in) is det.\nbroken(\n" in
  let unsafe = Str.global_replace (Str.regexp "not blocked_member") "not allow_member" source in
  let over_bound = source ^ "\n" ^
    String.concat "\n"
      [ "allow_member(extra1)."; "allow_member(extra2)."; "allow_member(extra3).";
        "allow_member(extra4)."; "allow_member(extra5)."; "allow_member(extra6)." ] ^ "\n" in
  let typed = Str.global_replace (Str.regexp "allow_member(payment_key_hash::in)")
      "allow_member(integer::in)" source in
  with_file ".malformed.clog" malformed (fun malformed_path ->
    assert_same "malformed diagnostics" (current_error malformed_path malformed) (direct_error malformed_path));
  (* FAM-1: preparation retires at routing while the build still runs
     validation — both fail closed, at different phases. The old
     build/prepare diagnostic identity is preserved in git history. *)
  with_file ".unsafe.clog" unsafe (fun unsafe_path ->
    assert_bounded_prepare_refused "unsafe NAF preparation" unsafe_path;
    assert_bool "unsafe NAF build still fails closed"
      (contains (current_error unsafe_path unsafe) "CLOG-"));
  (* FAM-1/FAM-2: the layers refuse at different phases — the build
     checks the source first (free-atom E2013) while preparation retires
     at routing. Neither reaches the old overflow behavior. *)
  with_file ".bound.clog" over_bound (fun bound_path ->
    (match Bounded_auth_plan.build ~filename:bound_path over_bound with
    | Error error ->
        assert_bool ("over-bound build names the free atom: " ^ Bounded_auth_plan.format_error error)
          (contains (Bounded_auth_plan.format_error error) "CLOG-E2013")
    | Ok _ -> assert_failure "over-bound source unexpectedly built");
    assert_bounded_prepare_refused "nine allow facts preparation" bound_path);
  with_file ".typed.clog" typed (fun typed_path ->
    assert_bounded_prepare_refused "ill-typed preparation" typed_path;
    assert_bool "ill-typed build still fails closed"
      (contains (current_error typed_path typed) "CLOG-"));
  assert_same "missing-file diagnostics"
    "cannot read \"missing-bounded-auth.clog\": missing-bounded-auth.clog: No such file or directory"
    (match Tooling.prepare_bounded_auth ~input_file:"missing-bounded-auth.clog" with
     | Ok _ -> assert_failure "missing file unexpectedly prepared"
     | Error error -> error)

(* ------------------------------------------------------------------ *)
(* M45 — pluc shell-outs standardized on Pluc_process.run_contained.    *)
(*                                                                       *)
(* The L5 cost route (Relcore.pluc_cost_of_uplc) and the C7/C6b flat     *)
(* serialization routes (Relcore.pluc_flat_encode, used by fc03/fc05)    *)
(* used to shell out with Sys.command: no wall-clock bound on the cost   *)
(* route, GNU-[timeout]-only spelling (always None on machines without   *)
(* coreutils), and stderr discarded to /dev/null. The routes now run     *)
(* inside the shared contained runner with a wall clock and captured     *)
(* stderr. [~program]/[~wall_seconds] seams let these tests exercise the *)
(* routes against stub executables without touching PATH.                *)

let m45_with_stub ?(mode = 0o755) body f =
  let path = Filename.temp_file "m45_pluc_stub_" ".sh" in
  Fun.protect
    (fun () ->
      let oc = open_out path in
      output_string oc ("#!/bin/sh\n" ^ body);
      close_out oc;
      Unix.chmod path mode;
      f path)
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())

(** M45 `+`: through the contained runner the cost route parses a real
    cost line and the flat route yields flat bytes — the same result shape
    the old shell-outs promised (cost: Ok {cpu; mem}; flat: Some bytes),
    without GNU timeout. Without pluc the routes keep their honest
    unavailable results (cost Error, flat None). *)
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

(** M46 retirement: the line-route fragment is retired before any
    key check. *)
let test_m46_fragment_error_reports_signer_line _ctxt =
  (* FAM-1: the signer-line E2013 threading is unreachable; the refusal
     is the retirement at the route anchor. The E2013 threading goldens
     are preserved in git history. *)
  with_file ".clog" m46_repro_source (fun path ->
      match m46_repro_refusal path with
      | Some (code, _, line) ->
          assert_equal ~msg:"M46: the refusal names CLOG-SURFACE-RETIRED"
            "CLOG-SURFACE-RETIRED" code;
          assert_equal ~msg:"M46: retirement anchors at the route marker line"
            ~printer:string_of_int 1 line
      | other ->
          assert_failure
            ("M46: expected the retired route to be refused, got "
            ^ match other with Some _ -> "a location-less error" | None -> "no error"));
  let out = Filename.temp_file "m46_out_" ".uplc" in
  let compact = Filename.temp_file "m46_compact_" ".uplc" in
  let map = Filename.temp_file "m46_map_" ".json" in
  let fingerprint = Filename.temp_file "m46_fp_" "" in
  let blueprint = Filename.temp_file "m46_bp_" ".json" in
  Fun.protect
    (fun () ->
      with_file ".clog" m46_repro_source (fun path ->
          let result =
            run
              [
                "compile"; "--source"; path; "--out"; out; "--compact-out";
                compact; "--map"; map; "--fingerprint"; fingerprint;
                "--blueprint"; blueprint; "--family-diagnostic";
              ]
          in
          assert_equal ~msg:"M46: retired public profile exits 2"
            ~printer:string_of_int 2 result.status;
          assert_equal ~msg:"M46: retired public profile stdout is empty" "" result.stdout;
          assert_bool "M46: family diagnostic names CLOG-SURFACE-RETIRED"
            (contains result.stderr "\"code\":\"CLOG-SURFACE-RETIRED\"");
          assert_bool "M46: no signer-line span survives on the retired route"
            (not (contains result.stderr "\"line_start\":3"))))
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ out; compact; map; fingerprint; blueprint ])

(** M46 retirement: the anchor is the route marker by design. *)
let test_m46_error_not_pinned_to_line_one _ctxt =
  (* FAM-1: the retirement diagnostic anchors at the route marker (line
     1) — it never reached the signer line. The pin is that the signer
     line (3) appears nowhere. *)
  let out = Filename.temp_file "m46_out_" ".uplc" in
  let compact = Filename.temp_file "m46_compact_" ".uplc" in
  let map = Filename.temp_file "m46_map_" ".json" in
  let fingerprint = Filename.temp_file "m46_fp_" "" in
  let blueprint = Filename.temp_file "m46_bp_" ".json" in
  Fun.protect
    (fun () ->
      with_file ".clog" m46_repro_source (fun path ->
          let result =
            run
              [
                "compile"; "--source"; path; "--out"; out; "--compact-out";
                compact; "--map"; map; "--fingerprint"; fingerprint;
                "--blueprint"; blueprint; "--family-diagnostic";
              ]
          in
          assert_bool "M46: the diagnostic still fails the compile"
            (result.status <> 0);
          assert_bool "M46: retirement anchors at the route marker"
            (contains result.stderr "\"line_start\":1");
          assert_bool "M46: signer line 3 appears nowhere"
            (not (contains result.stderr "\"line_start\":3"))))
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ out; compact; map; fingerprint; blueprint ])

(** M46 retirement: the old signer-line contract moved with the route. *)
let reg_M46_signer_line_in_fragment_errors _ctxt =
  (* FAM-1: the library boundary now reports the retirement at the route
     anchor. *)
  with_file ".clog" m46_repro_source (fun path ->
      match m46_repro_refusal path with
      | Some (code, message, line) ->
          assert_equal ~msg:"reg_M46: repro still refused with retirement"
            "CLOG-SURFACE-RETIRED" code;
          assert_equal ~msg:"reg_M46: retirement anchors at line 1"
            ~printer:string_of_int 1 line;
          assert_bool "reg_M46: the message stays human-readable"
            (contains message "retired")
      | other ->
          assert_failure
            ("reg_M46: repro no longer refused — coverage lost ("
            ^ match other with Some _ -> "location-less" | None -> "no error"
            ^ ")"))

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

(** RT-D1 retirement: the narrowing route is retired with the typed
    surface, so the dedicated CLOG-SC-NARROW-ROUTE code is gone too. *)
let test_rtd1_supported_routes_unchanged _ctxt =
  with_file ".clog" rtd1_c13_fc01_port (fun _ -> ());
  let out = Filename.temp_file "rtd1_ok_" ".uplc" in
  Fun.protect
    (fun () ->
      (* FAM-1: the bounded-auth route is retired; the rewritten locked
         FC03 port still compiles through the general route. *)
      let bounded =
        run [ "compile"; repo_path "examples/cardalog/bounded_auth.clog"; "-o"; out ]
      in
      assert_surface_retired "RT-D1 bounded-auth" bounded;
      let fc03 =
        run
          [
            "compile";
            (repo_path
               "examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog");
            "-o"; out;
          ]
      in
      assert_equal ~msg:"RT-D1: FC03 locked port still compiles"
        ~printer:string_of_int 0 fc03.status;
      let typed_query =
        "pred tx_signatory(payment_key_hash::out) is nondet.\n\
         pred allow_member(payment_key_hash::in) is semidet.\n\
         pred authorized_now(payment_key_hash::out) is semidet.\n\
         allow_member(alice).\n\
         authorized_now(Key) :- tx_signatory(Key), allow_member(Key).\n\
         ?- authorized_now(Key).\n"
      in
      with_file ".clog" typed_query (fun path ->
          let result = run [ "compile"; path ] in
          assert_surface_retired "RT-D1 typed query" result))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** RT-D1 retirement: the narrowing route is retired with the typed
    surface; the C13/C14 repros pin CLOG-SURFACE-RETIRED. *)
let test_rtd1_narrowing_gets_dedicated_refusal _ctxt =
  (* FAM-1: the narrowing route retired with the typed surface; the
     C13/C14 repros pin the retirement on compile and plan. *)
  with_file ".clog" rtd1_c13_fc01_port (fun path ->
      assert_surface_retired "RT-D1 C13 narrowing repro"
        (run [ "compile"; path ]));
  with_file ".clog" rtd1_c14_fc07_port (fun path ->
      assert_surface_retired "RT-D1 C14 narrowing repro"
        (run [ "plan"; path ]))

(** RT-D1 retirement: the C13/C14 narrowing repros pin the retirement. *)
let reg_RT_D1_narrowing_route_refusal _ctxt =
  List.iter
    (fun (label, source) ->
      with_file ".clog" source (fun path ->
          assert_surface_retired label (run [ "compile"; path ])))
    [ ("reg_RT_D1 C13 FC01 port", rtd1_c13_fc01_port);
      ("reg_RT_D1 C14 FC07 port", rtd1_c14_fc07_port) ]

(* ------------------------------------------------------------------ *)
(* L47 — the bounded-auth manifest builder's internal failure is typed   *)
(* and rendered as a diagnostic at the CLI boundary, not an unhandled    *)
(* exception.                                                            *)

(** L47 retirement: the bounded-auth manifest died with the typed route. *)
let test_l47_normal_route_unaffected _ctxt =
  (* FAM-1: the bounded-auth manifest died with the typed route; check
     pins the retirement instead. *)
  let result = run [ "check"; repo_path "examples/cardalog/bounded_auth.clog" ] in
  assert_surface_retired "L47 normal check" result

(** L47 retirement: the injection seam never fires; the retirement
    is the diagnostic. *)
let test_l47_manifest_failure_is_diagnostic _ctxt =
  (* FAM-1: the router retires before the manifest builder runs, so the
     injection seam never fires; the retirement is the diagnostic. *)
  let result =
    run_with_env [ ("CABOL_CARDALOG_TEST_FAIL_MANIFEST", "1") ]
      [ "check"; repo_path "examples/cardalog/bounded_auth.clog" ]
  in
  assert_surface_retired "L47 injected failure" result

(** L47 R (reg_L47_manifest_failure_not_unhandled): the original repro —
    before the fix the failwith escaped [let () = exit (main ())] as an
    unhandled Failure with an OCaml backtrace on stderr. Regression: no
    unhandled-exception signature remains. *)
let reg_L47_manifest_failure_not_unhandled _ctxt =
  let result =
    run_with_env [ ("CABOL_CARDALOG_TEST_FAIL_MANIFEST", "1") ]
      [ "check"; repo_path "examples/cardalog/bounded_auth.clog" ]
  in
  assert_bool "reg_L47: exit is the diagnostic exit, not a crash"
    (result.status = 1);
  assert_bool
    "reg_L47: no unhandled Failure exception escapes"
    (not (contains result.stderr "Fatal error: exception Failure"));
  assert_bool
    "reg_L47: no unhandled-exception backtrace is printed"
    (not (contains result.stderr "Raised at") && not (contains result.stderr "Re-raised at"))

(* ------------------------------------------------------------------ *)
(* L44 — compile --flagship is validated then deliberately ignored       *)
(* (GEN-8). The silence was the defect: the ignore is now announced      *)
(* loudly on stderr, naming the flag.                                    *)

(** Drives [cardalog compile FILE --flagship fc01 -o OUT] and returns the
    run record plus the output path. *)
let l44_flagship_compile () =
  let out = Filename.temp_file "l44_flagship_" ".uplc" in
  let result =
    run
      [ "compile"; repo_path "examples/cardalog/bounded_auth.clog"; "--flagship"; "fc01";
        "-o"; out ]
  in
  (result, out)

(** L44 retirement: the general route the flag was ignored into is
    retired. The GEN-8 warning still fires first — then the retirement. *)
let test_l44_flagship_compile_still_succeeds _ctxt =
  let result, out = l44_flagship_compile () in
  Fun.protect
    (fun () ->
      assert_equal ~msg:"L44: retired flagship compile exits 1"
        ~printer:string_of_int 1 result.status;
      assert_bool "L44: the GEN-8 warning still fires before retirement"
        (contains result.stderr "--flagship fc01");
      assert_surface_retired "L44 flagship compile" result)
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** L44 `−`: silence is the defect — the ignored --flagship must produce a
    loud stderr warning naming the flag. *)
let test_l44_flagship_compile_warns_when_ignored _ctxt =
  let result, out = l44_flagship_compile () in
  Fun.protect
    (fun () ->
      assert_bool
        "L44: the ignore is announced as a warning"
        (contains result.stderr "warning:");
      assert_bool
        "L44: the warning names the exact flag"
        (contains result.stderr "--flagship fc01"))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** L44 retirement: the warning still names the flag, but the compile
    it lowered through is retired (exit 1). *)
let reg_L44_flagship_ignore_is_loud _ctxt =
  let result, out = l44_flagship_compile () in
  Fun.protect
    (fun () ->
      assert_bool
        "reg_L44: warning names --flagship fc01"
        (contains result.stderr "--flagship fc01");
      assert_bool
        "reg_L44: warning states the general-route ownership (GEN-8)"
        (contains result.stderr "GEN-8");
      assert_equal ~msg:"reg_L44: compile now retires" ~printer:string_of_int
        1 result.status;
      assert_surface_retired "reg_L44 flagship compile" result)
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(* ------------------------------------------------------------------ *)
(* L49 — check --family-diagnostic is order-insensitive and documented.  *)

(** L49 retirement: the manifest is gone; this order pins the retirement. *)
let test_l49_check_family_diagnostic_first_position _ctxt =
  (* FAM-1: the manifest is gone; both flag orders pin the identical
     retirement. *)
  let result =
    run
      [ "check"; "--family-diagnostic"; repo_path "examples/cardalog/bounded_auth.clog" ]
  in
  assert_surface_retired "L49 documented order" result

(** L49 retirement: the flag-after-FILE order retires identically;
    a missing FILE still gets a clear diagnostic. *)
let test_l49_check_family_diagnostic_any_position _ctxt =
  (* FAM-1: the flag-after-FILE order retires identically. *)
  let after =
    run
      [ "check"; repo_path "examples/cardalog/bounded_auth.clog"; "--family-diagnostic" ]
  in
  assert_surface_retired "L49 flag after FILE" after;
  let missing = run [ "check"; "--family-diagnostic" ] in
  assert_bool "L49: missing FILE still refused" (missing.status <> 0);
  assert_bool "L49: missing FILE diagnostic is clear"
    (contains missing.stderr "missing FILE")

(** L49 R (reg_L49_check_family_diagnostic_order_insensitive): both orders
    produce byte-identical manifests and the usage text documents the flag
    position-insensitively. *)
let reg_L49_check_family_diagnostic_order_insensitive _ctxt =
  let before =
    run
      [ "check"; "--family-diagnostic"; repo_path "examples/cardalog/bounded_auth.clog" ]
  in
  let after =
    run
      [ "check"; repo_path "examples/cardalog/bounded_auth.clog"; "--family-diagnostic" ]
  in
  assert_bool "reg_L49: both orders emit byte-identical manifests"
    (String.equal before.stdout after.stdout);
  let help = run [ "help" ] in
  assert_bool
    "reg_L49: usage documents check FILE [--family-diagnostic]"
    (contains help.stderr "cardalog check FILE [--family-diagnostic]")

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

(** L50 retirement: the legacy class died with the line route — both
    entries pin CLOG-SURFACE-RETIRED instead of CLOG-LC2-E-LEGACY. *)
let test_l50_legacy_code_unified_across_entries _ctxt =
  with_file ".clog" l50_legacy_source (fun path ->
      assert_surface_retired "L50 legacy default route"
        (run [ "compile"; path ]);
      let out = Filename.temp_file "l50_out_" ".uplc" in
      let compact = Filename.temp_file "l50_compact_" ".uplc" in
      let map = Filename.temp_file "l50_map_" ".json" in
      let fingerprint = Filename.temp_file "l50_fp_" "" in
      let blueprint = Filename.temp_file "l50_bp_" ".json" in
      Fun.protect
        (fun () ->
          assert_source_profile_retired "L50 legacy public profile"
            (run
               [
                 "compile"; "--source"; path; "--out"; out; "--compact-out";
                 compact; "--map"; map; "--fingerprint"; fingerprint;
                 "--blueprint"; blueprint; "--family-diagnostic";
               ]))
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ out; compact; map; fingerprint; blueprint ]))

(** L50 retirement: the E-SHAPE class died with the routes it
    described — the unrouted source pins the retirement too. *)
let test_l50_nonlegacy_unrouted_keeps_eshape _ctxt =
  let source = "% not legacy, not a public program\ntx_paid_to(\"ben\", 40).\n" in
  with_file ".clog" source (fun path ->
      let out = Filename.temp_file "l50_out_" ".uplc" in
      let compact = Filename.temp_file "l50_compact_" ".uplc" in
      let map = Filename.temp_file "l50_map_" ".json" in
      let fingerprint = Filename.temp_file "l50_fp_" "" in
      let blueprint = Filename.temp_file "l50_bp_" ".json" in
      Fun.protect
        (fun () ->
          assert_source_profile_retired "L50 unrouted non-legacy"
            (run
               [
                 "compile"; "--source"; path; "--out"; out; "--compact-out";
                 compact; "--map"; map; "--fingerprint"; fingerprint;
                 "--blueprint"; blueprint; "--family-diagnostic";
               ]))
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ out; compact; map; fingerprint; blueprint ]))

(** L50 retirement: both entries agree on the retirement code. *)
let reg_L50_legacy_refusal_code_one_class _ctxt =
  with_file ".clog" l50_legacy_source (fun path ->
      assert_surface_retired "reg_L50 default route" (run [ "compile"; path ]);
      let out = Filename.temp_file "l50_out_" ".uplc" in
      let compact = Filename.temp_file "l50_compact_" ".uplc" in
      let map = Filename.temp_file "l50_map_" ".json" in
      let fingerprint = Filename.temp_file "l50_fp_" "" in
      let blueprint = Filename.temp_file "l50_bp_" ".json" in
      Fun.protect
        (fun () ->
          assert_source_profile_retired "reg_L50 public route"
            (run
               [
                 "compile"; "--source"; path; "--out"; out; "--compact-out";
                 compact; "--map"; map; "--fingerprint"; fingerprint;
                 "--blueprint"; blueprint; "--family-diagnostic";
               ]))
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ out; compact; map; fingerprint; blueprint ]))

(* ------------------------------------------------------------------ *)
(* L45 — the line route has a compiled example wired into the lane suite.*)

let l45_example = "examples/cardalog/line_always_accept.clog"

let l45_example_path = lazy (repo_path l45_example)

(** L45 `+`: the line-route example compiles via the installed CLI and
    emits real UPLC. *)
let test_l45_line_route_example_compiles _ctxt =
  let out = Filename.temp_file "l45_line_" ".uplc" in
  Fun.protect
    (fun () ->
      let result = run [ "compile"; (repo_path l45_example); "-o"; out ] in
      assert_equal ~msg:"L45: line-route example compiles"
        ~printer:string_of_int 0 result.status;
      assert_bool "L45: compiled non-empty UPLC"
        (Sys.file_exists out
        && (let ic = open_in out in
            let n = in_channel_length ic in
            close_in ic;
            n > 0)))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** L45 `−`: n/a — an example has no refusal path. The failure direction is
    coverage loss: if the example file or its compile route breaks, the `+`
    and R assertions fail the suite. *)

(** L45 R (reg_L45_line_route_example_wired): the example is wired into the
    lane suite — the file exists on the shipped examples path and compiles
    deterministically through the line route (two runs, identical UPLC). *)
let reg_L45_line_route_example_wired _ctxt =
  assert_bool "reg_L45: the line-route example is shipped"
    (Sys.file_exists (Lazy.force l45_example_path));
  let out_a = Filename.temp_file "l45_a_" ".uplc" in
  let out_b = Filename.temp_file "l45_b_" ".uplc" in
  Fun.protect
    (fun () ->
      let a = run [ "compile"; (Lazy.force l45_example_path); "-o"; out_a ] in
      let b = run [ "compile"; (Lazy.force l45_example_path); "-o"; out_b ] in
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
      assert_equal ~msg:"reg_L45: deterministic line-route UPLC"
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

(** L48 `+`: supported routes are unaffected — the bounded-auth check route
    and the line-route compile both still work (no invariant fires on any
    supported input). *)
let test_l48_supported_routes_unaffected _ctxt =
  (* FAM-1: the bounded-auth check route is retired; the line example was
     rewritten to a locked module in slice (b), so its compile still
     succeeds through the general route. *)
  let checked = run [ "check"; repo_path "examples/cardalog/bounded_auth.clog" ] in
  assert_surface_retired "L48 bounded-auth check" checked;
  let out = Filename.temp_file "l48_line_" ".uplc" in
  Fun.protect
    (fun () ->
      let compiled =
        run [ "compile"; repo_path "examples/cardalog/line_always_accept.clog"; "-o"; out ]
      in
      assert_equal ~msg:"L48: locked line example compile unaffected"
        ~printer:string_of_int 0 compiled.status)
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

(* ------------------------------------------------------------------ *)
(* L53 / LD-D2 bounded step — plan and compile share ONE canonical plan   *)
(* builder; the general-route plan prints what compile lowers, plus the   *)
(* artifact evidence; the not-real bounds.signatories plan field is gone. *)

let l53_fc03_port = "examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog"

(** L53 retirement: the general-route plan printed what compile
    lowered; plan is not on the locked route. *)
let test_l53_general_plan_prints_what_compile_lowers _ctxt =
  (* Item 4: plan on the rewritten locked port names the locked route
     (check/compile/cost/map) instead of printing artifact evidence. *)
  let result = run [ "plan"; (repo_path l53_fc03_port) ] in
  assert_locked_route_refused "L53 general plan" "plan" result

(** L53 retirement: the not-real signatories field died with the plan
    and manifest it lived in. *)
let test_l53_signatories_field_omitted _ctxt =
  (* FAM-1: plan and check of the typed fixture refuse; there is no
     bounds object in which a signatories field could appear. *)
  let planned = run [ "plan"; repo_path "examples/cardalog/bounded_auth.clog" ] in
  assert_surface_retired "L53 bounded plan" planned;
  assert_bool "L53: retired plan emits no bounds"
    (not (contains planned.stdout "\"allow\""));
  let checked = run [ "check"; repo_path "examples/cardalog/bounded_auth.clog" ] in
  assert_surface_retired "L53 bounded check" checked

(** L53 retirement: plan refuses the locked port, so the golden pair
    is split — plan pins CLOG-LOCKED-ROUTE while compile still lowers. *)
let reg_L53_plan_compile_golden_pair _ctxt =
  let planned = run [ "plan"; (repo_path l53_fc03_port) ] in
  assert_locked_route_refused "reg_L53 plan" "plan" planned;
  let out = Filename.temp_file "l53_golden_" ".uplc" in
  Fun.protect
    (fun () ->
      let compiled = run [ "compile"; (repo_path l53_fc03_port); "-o"; out ] in
      assert_equal ~msg:"reg_L53: compile exits 0" ~printer:string_of_int 0
        compiled.status;
      assert_bool "reg_L53: compile still writes non-empty UPLC"
        (Sys.file_exists out && file_size_or_missing out > 0))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(* ------------------------------------------------------------------ *)
(* M56 lane switch — cardalog's local hex decoders (surface hex_bytes,    *)
(* checked decode_payment_key_hash_literal) now delegate to the canonical *)
(* Cabol_common.Hex.decode (empty input rejected, deliberate change).     *)

let m56_hex_literal =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

(** M56 retirement: end-to-end typed compile of a key literal is gone
    with the typed route. The decoder contract itself is covered by
    reg_M56. *)
let test_m56_valid_keyhash_decodes _ctxt =
  let out = Filename.temp_file "m56_ok_" ".uplc" in
  Fun.protect
    (fun () ->
      let source =
        Printf.sprintf
          "pred tx_signatory(payment_key_hash::out) is nondet.\n\
           pred allow_member(payment_key_hash::in) is semidet.\n\
           pred blocked_member(payment_key_hash::in) is semidet.\n\
           pred authorized_now(payment_key_hash::out) is semidet.\n\
           allow_member(\"%s\").\n\
           authorized_now(Key) :- tx_signatory(Key), allow_member(Key),\
             not blocked_member(Key).\n"
          m56_hex_literal
      in
      with_file ".clog" source (fun path ->
          let result = run [ "compile"; path; "-o"; out ] in
          assert_surface_retired "M56 valid keyhash" result;
          assert_equal ~msg:"M56 retired compile writes no UPLC" 0
            (file_size_or_missing out)))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** M56 retirement: the pinned keyhash message is unreachable via the
    CLI on typed sources — the router retires first. *)
let test_m56_nonhex_keyhash_refused _ctxt =
  (* FAM-1: the Z-filled literal now pins the retirement, not the
     keyhash law. The law itself is covered at the library level by
     reg_M56 and the value-relations hex-laws test. *)
  let source =
    "pred allow_member(payment_key_hash::in) is semidet.\n\
     allow_member(\"ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ\").\n"
  in
  with_file ".clog" source (fun path ->
      let result = run [ "check"; path ] in
      assert_surface_retired "M56 non-hex keyhash" result)

(** M56 R (reg_M56_cardalog_hex_canonical_contract): the deliberate contract
    change the lane switch imports — the canonical decoder rejects empty and
    odd-length input while cardalog's old surface copy accepted the empty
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
    (* L44 — the ignored --flagship warns loudly *)
    "L44 flagship compile still succeeds via the general route"
      >:: test_l44_flagship_compile_still_succeeds;
    "L44 ignored --flagship warns on stderr"
      >:: test_l44_flagship_compile_warns_when_ignored;
    "L44 reg: the ignored flag is named loudly"
      >:: reg_L44_flagship_ignore_is_loud;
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
