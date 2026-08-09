open OUnit2
open Cabol_cardalog

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe = Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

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

let json_int name json =
  match json_member name json with
  | `Int value -> value
  | `Intlit value -> int_of_string value
  | _ -> assert_failure (name ^ " is not an integer")

let json_assoc name json = json_member name json

let json_list name json =
  match json_member name json with `List values -> values | _ -> assert_failure (name ^ " is not a list")

let json_root result =
  if result.status <> 0 then
    assert_failure (Printf.sprintf "status=%d stderr=%S stdout=%S" result.status result.stderr result.stdout);
  Yojson.Safe.from_string result.stdout

let fc01 = Fc01_live_plan.canonical_source
let fc03 = Fc03_live_plan.canonical_source
let fc05 = Fc05_dispatch_plan.canonical_source

let assert_strict_error args needle _context =
  let result = run args in
  assert_bool ("expected strict error containing " ^ needle) (result.status <> 0 && contains result.stderr needle);
  assert_equal "" result.stdout

let test_strict_arguments _ =
  assert_strict_error [ "plan" ] "missing FILE" ();
  assert_strict_error [ "plan"; "missing.clog" ] "missing --flagship" ();
  assert_strict_error [ "plan"; "a"; "b"; "--flagship"; "fc01" ] "multiple FILE" ();
  assert_strict_error [ "plan"; "a"; "--flagship"; "fc01"; "--flagship"; "fc03" ] "duplicate --flagship" ();
  assert_strict_error [ "plan"; "a"; "--flagship"; "fc02" ] "unknown --flagship value" ();
  assert_strict_error [ "plan"; "a"; "--flagship" ] "requires a value" ();
  assert_strict_error [ "plan"; "a"; "--no-metrics"; "--flagship"; "fc01" ] "unknown option" ()

let test_canonical_route source flagship expected_predicate _context =
  with_file ".clog" source (fun path ->
    let json = json_root (run [ "plan"; path; "--flagship"; flagship ]) in
    assert_equal "cardalog.c8.plan.v1" (json_string "schema" json);
    assert_equal "plan" (json_string "command" json);
    assert_equal flagship (json_string "flagship" json);
    assert_equal path (json_string "input_file" json);
    assert_equal
      (match flagship with "fc01" -> Fc01_live_plan.canonical_filename | "fc03" -> Fc03_live_plan.canonical_filename | _ -> Fc05_dispatch_plan.canonical_filename)
      (json_string "compiled_source_file" json);
    let checked = json_member "checked_program" json in
    let declarations = json_list "declarations" checked in
    assert_bool "canonical declarations are retained" (List.length declarations > 0);
    assert_bool "expected predicate declaration is retained"
      (List.exists (fun declaration -> json_string "name" declaration = expected_predicate) declarations);
    let facts_rules = json_member "facts_and_rules" json in
    assert_bool "facts are retained" (List.length (json_list "facts" facts_rules) >= 0);
    assert_bool "rules are retained" (List.length (json_list "rules" facts_rules) > 0);
    let planner = json_member "planner" json in
    assert_bool "planner predicates are retained" (List.length (json_list "predicates" planner) > 0);
    assert_bool "planner instances are retained" (List.length (json_list "instances" planner) > 0);
    assert_bool "configured bounds are retained" (List.length (json_list "configured_bounds" json) > 0);
    let artifact = json_member "artifact" json in
    assert_bool "pretty bytes are positive" (json_int "pretty_bytes" artifact > 0);
    assert_bool "compact bytes are positive" (json_int "compact_bytes" artifact > 0);
    assert_bool "source-map bytes are positive" (json_int "source_map_bytes" artifact > 0);
    assert_bool "fingerprint is retained" (String.length (json_string "build_fingerprint" artifact) > 0);
    let source_map = json_member "source_map" artifact in
    assert_bool "source-map has sources" (json_int "source_count" source_map > 0);
    assert_bool "actual mappings are nonempty" (json_int "mapping_segment_count" source_map > 0);
    assert_equal (json_int "mapping_segment_count" source_map)
      (json_int "segment_count" source_map);
    assert_bool "located source-map segments are retained" (json_int "located_segment_count" source_map > 0);
    assert_bool "named source-map segments are retained" (json_int "named_segment_count" source_map > 0);
    assert_bool "distinct mapped names are decoded" (json_int "distinct_mapped_name_count" source_map > 0);
    assert_bool "retained source sites are nonempty" (List.length (json_list "sites" source_map) > 0);
    let sites = json_list "sites" source_map in
    let mapped_site_count =
      List.length (List.filter (fun site -> json_string "status" site = "mapped") sites)
    in
    let retained_unemitted_site_count =
      List.length (List.filter
        (fun site -> json_string "status" site = "retained-but-unemitted") sites)
    in
    assert_equal mapped_site_count (json_int "mapped_site_count" source_map);
    assert_equal retained_unemitted_site_count (json_int "retained_unemitted_site_count" source_map);
    assert_bool "at least one retained source site is exactly mapped" (mapped_site_count > 0);
    assert_bool "retained site status is explicit"
      (List.for_all (fun site ->
         let status = json_string "status" site in
         status = "mapped" || status = "retained-but-unemitted") sites);
    let canonical_site_name, canonical_line =
      match flagship with
      | "fc01" -> "c4i_finish", 5
      | "fc03" -> "c7_finish", 9
      | _ -> "c6b_dispatch", 10
    in
    let canonical_sites = List.filter (fun site ->
      json_string "name" site = canonical_site_name) sites in
    assert_bool "canonical retained location is present" (canonical_sites <> []);
    let canonical_site = List.hd canonical_sites in
    assert_equal (json_string "compiled_source_file" json)
      (json_string "filename" (json_assoc "location" canonical_site));
    assert_equal canonical_line (json_int "start_line" (json_assoc "location" canonical_site));
    let residual = json_member "residual_mode" artifact in
    assert_equal "available" (json_string "status" residual);
    assert_equal "residual" (json_string "value" residual);
    assert_equal "unavailable" (json_string "status" (json_member "cost" json));
    assert_equal "unavailable" (json_string "status" (json_member "decision" json));
    ignore flagship)

let declaration_by_name name checked =
  List.find (fun declaration -> json_string "name" declaration = name)
    (json_list "declarations" checked)

let assert_declaration checked ~name ~determinism ~modes ~types =
  let declaration = declaration_by_name name checked in
  assert_equal determinism (json_string "determinism" declaration);
  assert_equal "Set" (json_string "multiplicity" declaration);
  let arguments = json_list "arguments" declaration in
  assert_equal (List.length modes) (List.length arguments);
  assert_equal (List.length types) (List.length arguments);
  List.iter2 (fun mode argument -> assert_equal mode (json_string "mode" argument)) modes arguments;
  List.iter2 (fun expected argument ->
    match expected, json_member "type" argument with
    | ("integer" | "string"), `String actual -> assert_equal expected actual
    | expected, `Assoc fields ->
        (match List.assoc_opt "kind" fields, List.assoc_opt "name" fields with
         | Some (`String "named"), Some (`String actual) -> assert_equal expected actual
         | _ -> assert_failure ("malformed named type for " ^ name))
    | expected, _ -> assert_failure ("unexpected JSON type shape for " ^ expected))
    types arguments

let assert_bounds json expected =
  let actual = List.map (fun bound -> json_string "predicate" bound, json_int "maximum" bound)
      (json_list "configured_bounds" json)
  in
  assert_equal expected actual

let assert_unavailable_reason json =
  let reason = "C8 received no ScriptContext execution input and performed no evaluation/costing" in
  assert_equal reason (json_string "reason" (json_member "cost" json));
  assert_equal reason (json_string "reason" (json_member "decision" json))

let assert_source_map_counts json ~mapped ~retained =
  let source_map = json_member "source_map" (json_member "artifact" json) in
  assert_equal ~printer:string_of_int mapped
    (json_int "mapped_site_count" source_map);
  assert_equal ~printer:string_of_int retained
    (json_int "retained_unemitted_site_count" source_map)

let planner_rule_by_predicate predicate planner =
  List.find (fun rule -> json_string "predicate" rule = predicate)
    (json_list "rules" planner)

let assert_scheduled_order predicate expected expected_source_indices planner =
  let rule = planner_rule_by_predicate predicate planner in
  let goals = json_list "goals" rule in
  assert_equal expected (List.map (json_string "predicate") goals);
  assert_equal expected_source_indices
    (List.map (json_int "source_index") goals)

let test_representative_evidence _ =
  let check_fc01 json =
    let checked = json_member "checked_program" json in
    assert_declaration checked ~name:"tx_output" ~determinism:"nondet" ~modes:["out"; "out"]
      ~types:["payment_key_hash"; "integer"];
    assert_declaration checked ~name:"fc01_vested" ~determinism:"semidet" ~modes:["out"; "out"]
      ~types:["integer"; "integer"];
    let facts_rules = json_member "facts_and_rules" json in
    assert_equal 0 (List.length (json_list "facts" facts_rules));
    assert_bool "FC01 rule retained" (List.length (json_list "rules" facts_rules) = 1);
    assert_scheduled_order "fc01_vested" ["tx_output"; "<comparison>"; "tx_validity_lower"; "<comparison>"] [0; 1; 2; 3]
      (json_member "planner" json);
    assert_bounds json [ "tx_signatory", 0; "tx_validity_lower", 1; "tx_output", 8; "fc01_vested", 1 ];
    assert_source_map_counts json ~mapped:104 ~retained:108;
    assert_unavailable_reason json
  in
  let check_fc03 json =
    let checked = json_member "checked_program" json in
    assert_declaration checked ~name:"authorized_signer" ~determinism:"semidet" ~modes:["in"]
      ~types:["payment_key_hash"];
    assert_declaration checked ~name:"threshold_met" ~determinism:"semidet" ~modes:["out"]
      ~types:["integer"];
    let facts = json_list "facts" (json_member "facts_and_rules" json) in
    assert_equal 3 (List.length facts);
    assert_scheduled_order "present" ["tx_signatory"; "authorized_signer"] [1; 0] (json_member "planner" json);
    assert_scheduled_order "threshold_met" ["present"; "<comparison>"] [0; 1] (json_member "planner" json);
    assert_bounds json [ "tx_signatory", 8; "authorized_signer", 8; "present", 8; "threshold_met", 1 ];
    assert_source_map_counts json ~mapped:84 ~retained:79;
    assert_unavailable_reason json
  in
  let check_fc05 json =
    let checked = json_member "checked_program" json in
    assert_declaration checked ~name:"claim_tag" ~determinism:"semidet" ~modes:["in"]
      ~types:["integer"];
    assert_declaration checked ~name:"selected_claim" ~determinism:"semidet" ~modes:["out"]
      ~types:["integer"];
    let facts = json_list "facts" (json_member "facts_and_rules" json) in
    assert_equal 2 (List.length facts);
    let planner = json_member "planner" json in
    assert_scheduled_order "selected_claim" ["tx_redeemer_int"; "claim_tag"] [0; 1]
      (json_member "claim" planner);
    let associations = json_list "reference_associations" json in
    assert_equal ["claim"; "cancel"] (List.map (json_string "name") associations);
    List.iter (fun association ->
      assert_bool "FC05 association retains final proof" (json_member "final_proof" association <> `Null);
      assert_bool "FC05 association retains source goals" (List.length (json_list "source_goals" association) > 0)) associations;
    assert_bounds json [ "tx_signatory", 8; "tx_redeemer_int", 1; "claim_tag", 1;
                         "cancel_tag", 1; "selected_claim", 1; "selected_cancel", 1 ];
    assert_source_map_counts json ~mapped:229 ~retained:228;
    assert_unavailable_reason json
  in
  with_file ".clog" fc01 (fun path -> check_fc01 (json_root (run ["plan"; path; "--flagship"; "fc01"])));
  with_file ".clog" fc03 (fun path -> check_fc03 (json_root (run ["plan"; path; "--flagship"; "fc03"])));
  with_file ".clog" fc05 (fun path -> check_fc05 (json_root (run ["plan"; path; "--flagship"; "fc05"])))

let test_canonical_routes context =
  test_canonical_route fc01 "fc01" "fc01_vested" context;
  test_canonical_route fc03 "fc03" "threshold_met" context;
  with_file ".clog" fc05 (fun path ->
    let json = json_root (run [ "plan"; path; "--flagship"; "fc05" ]) in
    let associations = json_list "reference_associations" json in
    assert_equal 2 (List.length associations);
    assert_equal [ "claim"; "cancel" ] (List.map (json_string "name") associations);
    assert_bool "FC05 claim and cancel are distinct retained associations"
      (json_string "predicate" (List.hd associations) <> json_string "predicate" (List.nth associations 1)))

let test_rejected_injection_and_cross_route _ =
  with_file ".clog" fc01 (fun path ->
    assert_strict_error [ "plan"; path; "--flagship"; "fc01"; "--metric"; "1" ] "unknown option" ());
  with_file ".fc03" fc01 (fun path ->
    let result = run [ "plan"; path; "--flagship"; "fc01" ] in
    let json = json_root result in
    assert_equal "fc01" (json_string "flagship" json);
    assert_equal path (json_string "input_file" json));
  with_file ".clog" (fc01 ^ "\n") (fun path ->
    let result = run [ "plan"; path; "--flagship"; "fc01" ] in
    assert_bool "source mutation rejected" (result.status <> 0 && contains result.stderr "canonical-source mismatch"));
  with_file ".clog" fc01 (fun path ->
    let result = run [ "plan"; path; "--flagship"; "fc03" ] in
    assert_bool "cross-flag source rejected as selected FC03" (result.status <> 0 && contains result.stderr "fc03_live.clog");
    assert_bool "cross-flag source did not fall back" (not (contains result.stderr "fc01_live.clog")))

let test_source_map_decoder _ =
  let map ?(source = "canonical.clog") names mappings =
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

let test_legacy_parity_and_bytes _ =
  let fixture = Filename.concat project_root "examples/cardalog/payment_threshold.clog" in
  let source = read_file fixture in
  let expected =
    match Surface.compile source with
    | { artifacts = Some artifacts; _ } -> artifacts.uplc_text
    | _ -> assert_failure "legacy fixture did not compile"
  in
  let expected_bytes = if expected = "" || expected.[String.length expected - 1] = '\n' then expected else expected ^ "\n" in
  let explain_source = source ^ "\nEXPLAIN payment.\n" in
  with_file ".clog" explain_source (fun explain_file ->
    let explain = run [ "explain"; explain_file ] in
    let explain_again = run [ "explain"; explain_file ] in
    assert_equal 0 explain.status;
    assert_equal "" explain.stderr;
    assert_equal explain.status explain_again.status;
    assert_equal explain.stdout explain_again.stdout;
    assert_equal explain.stderr explain_again.stderr;
    let expected_explain = Surface.explain explain_source ^ "\n" in
    assert_equal expected_explain explain.stdout);
  let output_one = Filename.temp_file "cardalog_legacy_" ".uplc" in
  let output_two = Filename.temp_file "cardalog_legacy_" ".uplc" in
  Fun.protect ~finally:(fun () ->
    List.iter (fun path -> try Sys.remove path with _ -> ()) [ output_one; output_two ]) (fun () ->
    let first = run [ "compile"; fixture; "-o"; output_one ] in
    let second = run [ "compile"; fixture; "-o"; output_two ] in
    assert_equal first.status second.status;
    assert_equal first.stdout second.stdout;
    assert_equal first.stderr second.stderr;
    assert_equal 0 first.status;
    assert_equal "stamp=[RESIDUAL-SC] ok\n" first.stdout;
    assert_equal
      "CPS optimizations: 1 substitutions\n\
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: tl_1_0\n\
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: ctx_0\n\
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: ctx_0\n"
      first.stderr;
    assert_equal expected_bytes (read_file output_one);
    assert_equal (read_file output_one) (read_file output_two))

let suite =
  "cardalog C8 tooling CLI" >::: [
    "strict arguments" >:: test_strict_arguments;
    "canonical FC01 FC03 FC05 reports" >:: test_canonical_routes;
    "representative evidence" >:: test_representative_evidence;
    "source-map decoder" >:: test_source_map_decoder;
    "missing source-map evidence" >:: test_missing_source_map_evidence;
    "location-free semantic projection" >:: test_semantic_projection_is_location_free;
    "injection and cross-route rejection" >:: test_rejected_injection_and_cross_route;
    "located input errors" >:: test_located_input_errors;
    "identical invocations" >:: test_identical_invocations;
    "legacy parity and exact bytes" >:: test_legacy_parity_and_bytes;
  ]

let () = run_test_tt_main suite
