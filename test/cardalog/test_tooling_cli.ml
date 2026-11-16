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
let dave_key = padded_key "dave"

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

let cli_text text =
  if text = "" || text.[String.length text - 1] = '\n' then text else text ^ "\n"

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

type direct_artifact = {
  uplc : string;
  source_map : string;
  evaluate : U.data -> bool;
  pretty_bytes : int;
  source_map_bytes : int;
}

let data_i n = U.I (Z.of_int n)
let data_list values = U.DataList values

let fc01_context ~outputs ~lower =
  F.to_script_context_data ~signatories:[] ~output_addrs:outputs
    ~validity_lower:lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = Fc01_live_plan.beneficiary_key })

(* S-02: a canonical Spending ScriptInfo. These fixtures used the malformed
   [Constr 0 []], which finalized Spending routes now reject on purpose. *)
let canonical_script_info =
  U.Constr
    ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
      [ U.Constr (Z.zero, [ U.B (Bytes.of_string "cardalog-tooling"); U.I Z.zero ]);
        U.Constr (Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag, []) ] )

let fc03_context signatories =
  let empty = data_list [] in
  let txinfo =
    U.Constr
      ( Z.zero,
        [ empty; empty; empty; data_i 0; empty; empty; empty;
          F.data_teaching_valid_range ~lower:100 ();
          F.data_teaching_signatories signatories; empty; empty; empty; empty;
          empty; empty; empty ] )
  in
  U.Constr (Z.zero, [ txinfo; data_i 0; canonical_script_info ])

let fc05_context ~redeemer_int ~signatories ~outputs ~lower =
  F.to_script_context_data ~signatories ~output_addrs:outputs
    ~validity_lower:lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int; deadline_posix_ms = lower;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = Fc01_live_plan.beneficiary_key })

let direct_artifact_with ?requested_optimization flagship =
  match flagship with
  | "fc01" ->
      let plan =
        match Fc01_live_plan.build () with
        | Ok plan -> plan
        | Error error -> assert_failure (Fc01_live_plan.format_error error)
      in
      let compiled =
        match Fc01_live_cps.compile_with ?requested_optimization plan with
        | Ok compiled -> compiled
        | Error error -> assert_failure (Fc01_live_cps.format_error error)
      in
      let artifact = Fc01_live_cps.artifacts compiled in
      let metrics = Fc01_live_cps.metrics compiled in
      { uplc = artifact.uplc_text; source_map = artifact.source_map;
        evaluate = (fun data -> E.is_unit_success (Fc01_live_cps.evaluate compiled data));
        pretty_bytes = metrics.pretty_bytes; source_map_bytes = metrics.source_map_bytes }
  | "fc03" ->
      let plan =
        match Fc03_live_plan.build () with
        | Ok plan -> plan
        | Error error -> assert_failure (Fc03_live_plan.format_error error)
      in
      let compiled =
        match Fc03_live_cps.compile_with ?requested_optimization plan with
        | Ok compiled -> compiled
        | Error error -> assert_failure (Fc03_live_cps.format_error error)
      in
      let artifact = Fc03_live_cps.artifacts compiled in
      let metrics = Fc03_live_cps.metrics compiled in
      { uplc = artifact.uplc_text; source_map = artifact.source_map;
        evaluate = (fun data -> E.is_unit_success (Fc03_live_cps.evaluate compiled data));
        pretty_bytes = metrics.pretty_bytes; source_map_bytes = metrics.source_map_bytes }
  | "fc05" ->
      let plan =
        match Fc05_dispatch_plan.build () with
        | Ok plan -> plan
        | Error error -> assert_failure (Fc05_dispatch_plan.format_error error)
      in
      let compiled =
        match Fc05_dispatch_cps.compile_with ?requested_optimization plan with
        | Ok compiled -> compiled
        | Error error -> assert_failure (Fc05_dispatch_cps.format_error error)
      in
      let artifact = Fc05_dispatch_cps.artifacts compiled in
      let metrics = Fc05_dispatch_cps.metrics compiled in
      { uplc = artifact.uplc_text; source_map = artifact.source_map;
        evaluate = (fun data -> E.is_unit_success (Fc05_dispatch_cps.evaluate compiled data));
        pretty_bytes = metrics.pretty_bytes; source_map_bytes = metrics.source_map_bytes }
  | _ -> assert_failure "unknown direct flagship"

let direct_artifact flagship = direct_artifact_with flagship

let direct_contexts = function
  | "fc01" ->
      ( fc01_context ~outputs:[ "other", 9; Fc01_live_plan.beneficiary_key, 2; Fc01_live_plan.beneficiary_key, 3 ] ~lower:100,
        fc01_context ~outputs:[ Fc01_live_plan.beneficiary_key, 2; Fc01_live_plan.beneficiary_key, 2 ]
          ~lower:100 )
  | "fc03" -> fc03_context [ alice_key; padded_key "bob" ], fc03_context [ alice_key ]
  | "fc05" ->
      ( fc05_context ~redeemer_int:0 ~signatories:[ Fc05_claim_plan.beneficiary_key ]
          ~outputs:[ Fc05_claim_plan.beneficiary_key, 2; Fc05_claim_plan.beneficiary_key, 3 ] ~lower:100,
        fc05_context ~redeemer_int:7 ~signatories:[ Fc05_claim_plan.beneficiary_key ] ~outputs:[] ~lower:100 )
  | _ -> assert_failure "unknown direct flagship"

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

let test_canonical_route source flagship expected_predicate _context =
  with_file ".clog" source (fun path ->
    let json = json_root (run [ "plan"; path; "--flagship"; flagship ]) in
    assert_equal "cardalog.c8.plan.v1" (json_string "schema" json);
    assert_equal "plan" (json_string "command" json);
    assert_equal flagship (json_string "flagship" json);
    assert_equal path (json_string "input_file" json);
    assert_equal
      path
      (json_string "compiled_source_file" json);
    assert_equal
      (match flagship with "fc01" -> Fc01_live_plan.canonical_filename | "fc03" -> Fc03_live_plan.canonical_filename | _ -> Fc05_dispatch_plan.canonical_filename)
      (json_string "canonical_template_file" json);
    let checked = json_member "checked_program" json in
    let declarations = json_list "declarations" checked in
    assert_bool "canonical declarations are retained" (List.length declarations > 0);
    assert_bool "expected predicate declaration is retained"
      (List.exists (fun declaration -> json_string "name" declaration = expected_predicate) declarations);
    let facts_rules = json_member "facts_and_rules" json in
    (* L52 (defect campaign 2026-09-13): this was the vacuous
       [>= 0] — always true even when every canonical fact was dropped.
       The exact canonical fact counts are pinned per flagship (matching
       test_representative_evidence: fc01 0 facts, fc03 3, fc05 2). *)
    let expected_facts = match flagship with "fc01" -> 0 | "fc03" -> 3 | _ -> 2 in
    assert_equal ~msg:"canonical facts are retained with the exact count"
      expected_facts (List.length (json_list "facts" facts_rules));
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
  assert_equal ~msg:"mapped_site_count" ~printer:string_of_int mapped
    (json_int "mapped_site_count" source_map);
  assert_equal ~msg:"retained_unemitted_site_count" ~printer:string_of_int retained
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
    (* S1 ABI migration: the paid walk's generated-name set grew with the
       ledger decode layers (bounds/credentials/Map Value/dedup). S1
       validation re-pin: the fail-closed tag checks add five more
       generated names (txout/addr tag pairs, cred_script), 103 -> 108.
       T7 --flagship enrolled O=8 overflow names (remaining/bound/decrement)
       add 3 mapped + 2 retained-unemitted: 108/108 -> 111/110.
       DEF-B-06/B-08/B-09 CPS remediation (2026-09-27): the IN-walker
       reuse and the INSPECT scalar Data lift each add one mapped
       generated name and retire two previously retained-unemitted
       ones: 111/110 -> 113/108.
       Limit removal, 2026-10-14: the paid walk no longer emits the
       output-cap counter sites. Mapped 113 -> 110. Retained 108 -> 106.
       Lane 97 (paid-sum dedup fix, 2026-11-14): the seen-list/dup-walk
       sites are gone from the O1 lowering (BASE reproduces 110/106).
       Mapped 110 -> 99. Retained 106 -> 99. *)
    assert_source_map_counts json ~mapped:99 ~retained:99;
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
    (* ADDENDUM (defect campaign 2026-09-13, controller-authorized re-pin):
       pre-campaign base-reproduced drift — the fc03 canonical source map
       gained 3 mapped sites (81 -> 84) and 2 retained-unemitted sites
       (77 -> 79) from the 2026-09-12 compose-era changes. Re-pinned from
       the live canonical plan output, never silently regenerated.
       Limit removal, 2026-10-14: the signer walk no longer emits the
       cap counter sites. Mapped 84 -> 81. Retained 79 -> 77.
       karda-fc03-live-fused-walk-once (run 3, 2026-10-19): the shared
       signer-count helper no longer walks TxInfo a second time to reach
       the signatories, so nine generated sites of that walk are gone from
       both counts (none moved from mapped to retained). Mapped 81 -> 72.
       Retained 77 -> 68. *)
    assert_source_map_counts json ~mapped:72 ~retained:68;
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
    (* S1 ABI migration: fc05 carries the paid leg (see fc01 note). S1
       validation re-pin: fail-closed tag checks add five generated names
       (txout/addr tag pairs, cred_script), 126/123 -> 131/128.
       T7 --flagship enrolled O=8/S=8 overflow names (paid remaining/bound
       plus claim and cancel signer-bound walks) add 21 mapped + 12
       retained-unemitted: 131/128 -> 152/140.
       Limit removal, 2026-10-14: those cap counters are not emitted.
       Mapped 152 -> 131. Retained 140 -> 128.
       Lane 97 (paid-sum dedup fix, 2026-11-14): the flagship fc05 plan
       elaborates the same paid-walk sites, so it loses the same
       seen/dup sites (BASE reproduces 131/128). Mapped 131 -> 120.
       Retained 128 -> 121. *)
    assert_source_map_counts json ~mapped:120 ~retained:121;
    assert_unavailable_reason json
  in
  (* Ruling 25: evidence-count fidelity pins the O1 lowering. *)
  with_file ".clog" fc01 (fun path -> check_fc01 (json_root (run ["plan"; path; "--flagship"; "fc01"; "-O"; "1"])));
  with_file ".clog" fc03 (fun path -> check_fc03 (json_root (run ["plan"; path; "--flagship"; "fc03"; "-O"; "1"])));
  with_file ".clog" fc05 (fun path -> check_fc05 (json_root (run ["plan"; path; "--flagship"; "fc05"; "-O"; "1"])))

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
    let json = json_root (run [ "plan"; path; "--flagship"; "fc01" ]) in
    let associations = json_list "reference_associations" json in
    assert_bool "fc01 plan has reference associations"
      (List.length associations > 0);
    List.iter
      (fun association ->
        let limitations =
          json_assoc "limitations" (json_assoc "reference" association)
        in
        assert_equal "supported"
          (json_string "tx_output_residual_sum_multiplicity" limitations);
        let reason =
          json_string "tx_output_residual_sum_multiplicity_reason" limitations
        in
        assert_bool "reason names the per-row model side"
          (contains reason "one tx_output row per output index");
        assert_bool "reason names the every-output residual parity"
          (contains reason "sums every output the same way"))
      associations)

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

let test_default_parity_and_bytes _ =
  let fixture = bounded_auth_fixture in
  let prepared =
    match Tooling.prepare_bounded_auth ~input_file:fixture with
    | Ok prepared -> prepared
    | Error message -> assert_failure message
  in
  let expected =
    (Bounded_auth_cps.artifacts (Tooling.For_test.compiled prepared)).uplc_text
  in
  let expected_bytes =
    if expected = "" || expected.[String.length expected - 1] = '\n' then expected
    else expected ^ "\n"
  in
  let explain = run [ "explain"; fixture ] in
  let explain_again = run [ "explain"; fixture ] in
  assert_equal 0 explain.status;
  assert_equal "" explain.stderr;
  assert_equal explain.status explain_again.status;
  assert_equal explain.stdout explain_again.stdout;
  assert_equal explain.stderr explain_again.stderr;
  let expected_explain = cli_text (Tooling.explain_bounded_auth prepared) in
  assert_equal expected_explain explain.stdout;
  let output_one = Filename.temp_file "cardalog_default_" ".uplc" in
  let output_two = Filename.temp_file "cardalog_default_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      List.iter (fun path -> try Sys.remove path with _ -> ()) [ output_one; output_two ])
    (fun () ->
      let first = run [ "compile"; fixture; "-o"; output_one ] in
      let second = run [ "compile"; fixture; "-o"; output_two ] in
      assert_equal first.status second.status;
      assert_equal first.stdout second.stdout;
      assert_equal first.stderr second.stderr;
      assert_equal 0 first.status;
      assert_equal "stamp=[RESIDUAL-SC] ok\n" first.stdout;
      assert_equal expected_bytes (read_file output_one);
      assert_equal (read_file output_one) (read_file output_two))

let test_default_source_map_success _ =
  let fixture = bounded_auth_fixture in
  let output = Filename.temp_file "cardalog_default_map_" ".uplc" in
  let map = output ^ ".map" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) [ output; map ])
    (fun () ->
      let result = run [ "compile"; fixture; "--source-map"; "-o"; output ] in
      assert_equal 0 result.status;
      assert_equal "stamp=[RESIDUAL-SC] ok\n" result.stdout;
      assert_bool "default source-map compile writes UPLC" (Sys.file_exists output);
      assert_bool "default source-map compile writes map" (Sys.file_exists map);
      assert_bool "map names actual input file" (contains (read_file map) fixture))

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
    (fun flagship ->
      let source = match flagship with
        | "fc01" -> fc01 | "fc03" -> fc03 | "fc05" -> fc05
        | _ -> assert_failure "unknown flagship"
      in
      let direct = direct_artifact flagship in
      let output = Filename.temp_file ("cardalog_" ^ flagship ^ "_") ".uplc" in
      let output_general =
        Filename.temp_file ("cardalog_" ^ flagship ^ "_general_") ".uplc"
      in
      Fun.protect
        ~finally:(fun () ->
          List.iter (fun path -> try Sys.remove path with _ -> ())
            [ output; output ^ ".map"; output_general; output_general ^ ".map" ])
        (fun () ->
          with_file ".neutral" source (fun path ->
            let selected =
              match flagship with
              | "fc01" -> Cardalog_tooling.Fc01
              | "fc03" -> Cardalog_tooling.Fc03
              | "fc05" -> Cardalog_tooling.Fc05
              | _ -> assert_failure "unknown flagship"
            in
            let public =
              match Cardalog_tooling.compile_flagship ~input_file:path selected with
              | Ok artifact -> artifact
              | Error message -> assert_failure message
            in
            assert_equal direct.uplc public.uplc_text;
            let sources =
              json_list "sources" (Yojson.Safe.from_string public.source_map)
            in
            assert_bool (flagship ^ " public map sources are actual input")
              (sources <> []
              && List.for_all
                   (function `String source -> source = path | _ -> false)
                   sources);
            assert_equal direct.pretty_bytes (String.length direct.uplc);
            let positive, negative = direct_contexts flagship in
            assert_bool (flagship ^ " direct native positive runtime evidence")
              (direct.evaluate positive);
            assert_bool (flagship ^ " direct native negative runtime evidence")
              (not (direct.evaluate negative));
            (* GEN-8: CLI [--flagship] uses the general path, same as
               [compile FILE]. *)
            let flagged =
              run
                [ "compile"; "-o"; output; "--source-map"; path; "--flagship";
                  flagship ]
            in
            let general =
              run [ "compile"; "-o"; output_general; "--source-map"; path ]
            in
            assert_bool
              (flagship ^ " CLI --flagship must not print canonical-source mismatch")
              (not (contains flagged.stderr "canonical-source mismatch")
              && not (contains flagged.stdout "canonical-source mismatch"));
            assert_equal
              ~msg:(flagship ^ " CLI --flagship status matches compile FILE")
              general.status flagged.status;
            assert_equal general.stdout flagged.stdout;
            if flagged.status = 0 then (
              assert_equal (read_file output_general) (read_file output);
              assert_equal
                (read_file (output_general ^ ".map"))
                (read_file (output ^ ".map"))))))
    [ "fc01"; "fc03"; "fc05" ]

let test_actual_input_source_map_provenance _ =
  List.iter
    (fun (flagship, source, canonical_filename) ->
      with_file ".neutral [hostile] input" source (fun path ->
        let selected =
          match flagship with
          | "fc01" -> Cardalog_tooling.Fc01
          | "fc03" -> Cardalog_tooling.Fc03
          | "fc05" -> Cardalog_tooling.Fc05
          | _ -> assert_failure "unknown flagship"
        in
        let api =
          match Cardalog_tooling.compile_flagship ~input_file:path selected with
          | Ok artifact -> artifact
          | Error message -> assert_failure (flagship ^ ": " ^ message)
        in
        let decoded =
          match Cardalog_tooling.For_test.decode_source_map api.source_map with
          | Ok decoded -> decoded
          | Error message -> assert_failure (flagship ^ ": " ^ message)
        in
        let sources = json_list "sources" (Yojson.Safe.from_string api.source_map) in
        assert_bool (flagship ^ " map has actual input sources")
          (sources <> [] && List.for_all (function `String source -> source = path | _ -> false) sources);
        assert_bool (flagship ^ " map does not retain canonical template")
          (not (List.exists (function `String source -> source = canonical_filename | _ -> false)
                  sources));
        assert_bool (flagship ^ " decoded mapping uses actual input")
          (List.for_all (fun (mapping : Cabol_backend.Source_map_v3.named_mapping) ->
             mapping.source = path) decoded.named_mappings);
        let output = Filename.temp_file ("cardalog_" ^ flagship ^ "_provenance_") ".uplc" in
        let output_general =
          Filename.temp_file ("cardalog_" ^ flagship ^ "_general_prov_") ".uplc"
        in
        Fun.protect
          ~finally:(fun () ->
            List.iter (fun file -> try Sys.remove file with _ -> ())
              [ output; output ^ ".map"; output_general; output_general ^ ".map" ])
          (fun () ->
            let result =
              run [ "compile"; path; "--flagship"; flagship; "--source-map";
                    "-o"; output ]
            in
            let general =
              run [ "compile"; path; "--source-map"; "-o"; output_general ]
            in
            assert_bool
              (flagship ^ " CLI --flagship must not print canonical-source mismatch")
              (not (contains result.stderr "canonical-source mismatch")
              && not (contains result.stdout "canonical-source mismatch"));
            assert_equal
              ~msg:(flagship ^ " CLI --flagship status matches compile FILE")
              general.status result.status;
            if result.status = 0 then (
              assert_equal (read_file output_general) (read_file output);
              assert_equal
                (read_file (output_general ^ ".map"))
                (read_file (output ^ ".map"))));
        let source_map_without_sources map =
          match Yojson.Safe.from_string map with
          | `Assoc fields ->
              Yojson.Safe.to_string
                (`Assoc
                   (List.map
                      (fun (name, value) ->
                        if name = "sources" then name, `List [] else name, value)
                      fields))
          | _ -> assert_failure "public source map is not an object"
        in
        with_file ".same bytes [second]" source (fun second_path ->
          let second =
            match Cardalog_tooling.compile_flagship ~input_file:second_path selected with
            | Ok artifact -> artifact
            | Error message -> assert_failure (flagship ^ ": " ^ message)
          in
          assert_equal api.uplc_text second.uplc_text;
          assert_equal api.residual_mode second.residual_mode;
          assert_bool (flagship ^ " different paths change provenance")
            (api.source_map <> second.source_map);
          assert_equal (source_map_without_sources api.source_map)
            (source_map_without_sources second.source_map))))
    [ ("fc01", fc01, Fc01_live_plan.canonical_filename);
      ("fc03", fc03, Fc03_live_plan.canonical_filename);
      ("fc05", fc05, Fc05_dispatch_plan.canonical_filename) ]

let expected_source_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  { filename = span.start_pos.filename;
    line_start = span.start_pos.line; line_end = span.end_pos.line;
    col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let encoded_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c)))
    text;
  Buffer.contents buffer

let generated_name scope site role index =
  Printf.sprintf "a4g_%s_%s_%s_%d" (encoded_name scope) (encoded_name site)
    (encoded_name role) index

let stable_generated_site flagship =
  match flagship with
  | "fc01" ->
      let plan =
        match Fc01_live_plan.build () with
        | Ok plan -> plan
        | Error error -> assert_failure (Fc01_live_plan.format_error error)
      in
      generated_name Fc01_live_cps.c4i_scope "c4i_validity" "validity_range_tag" 0,
      expected_source_loc plan.spans.validity
  | "fc03" ->
      let plan =
        match Fc03_live_plan.build () with
        | Ok plan -> plan
        | Error error -> assert_failure (Fc03_live_plan.format_error error)
      in
      generated_name Fc03_live_cps.c7_scope "c7_threshold"
        "authorized_threshold_result" 0,
      expected_source_loc plan.spans.threshold_comparison
  | "fc05" ->
      let plan =
        match Fc05_dispatch_plan.build () with
        | Ok plan -> plan
        | Error error -> assert_failure (Fc05_dispatch_plan.format_error error)
      in
      generated_name Fc05_dispatch_cps.c6b_scope "c6b_dispatch"
        "redeemer_first_equals" 0,
      expected_source_loc plan.spans.dispatch
  | _ -> assert_failure "unknown flagship"

let decode_public_source_map flagship ~input_file source_map =
  match Cardalog_tooling.For_test.decode_source_map source_map with
  | Error message -> assert_failure (flagship ^ " source map rejected: " ^ message)
  | Ok decoded ->
      assert_bool (flagship ^ " source map has sources") (decoded.stats.source_count > 0);
      assert_bool (flagship ^ " source map has nonempty mappings")
        (decoded.stats.segment_count > 0);
      assert_bool (flagship ^ " source map has located mappings")
        (decoded.stats.located_segment_count > 0);
      let site_name, site_loc = stable_generated_site flagship in
      let site_loc = { site_loc with filename = input_file } in
      assert_bool (flagship ^ " stable generated site is named")
        (List.mem site_name decoded.mapped_names);
      assert_equal "mapped"
        (Cardalog_tooling.For_test.source_map_site_status decoded site_name site_loc);
      decoded

type 'a domain_result =
  | Domain_ok of 'a
  | Domain_error of exn * Printexc.raw_backtrace

type parallel_case = {
  flagship : string;
  path : string;
  sequential : Cardalog_tooling.compile_artifact;
  sequential_site : Cabol_backend.Source_map_v3.named_mapping list;
}

type 'a parallel_domain = {
  case : parallel_case;
  worker : int;
  domain : 'a Domain.t;
}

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

let spawn_parallel_domains jobs =
  let spawned = ref [] in
  try
    Array.of_list
      (List.map
         (fun (case, worker) ->
           let domain =
             Domain.spawn (fun () ->
               try
                 (* Ruling 25: parallel-determinism fidelity pins O1. *)
                 match Cardalog_tooling.compile_flagship_with
                         ~requested_optimization:Opt.O1
                         ~input_file:case.path
                         (match case.flagship with
                          | "fc01" -> Cardalog_tooling.Fc01
                          | "fc03" -> Cardalog_tooling.Fc03
                          | "fc05" -> Cardalog_tooling.Fc05
                          | _ -> assert_failure "unknown flagship") with
                 | Ok artifact -> Domain_ok artifact
                 | Error message ->
                     assert_failure (case.flagship ^ " public compile failed: " ^ message)
               with
               | exn -> Domain_error (exn, Printexc.get_raw_backtrace ()))
           in
           spawned := domain :: !spawned;
           { case; worker; domain })
         jobs)
  with exn ->
    List.iter (fun domain -> try ignore (Domain.join domain) with _ -> ()) !spawned;
    raise exn

let join_parallel_domains domains =
  Array.map
    (fun ({ domain; _ } : _ parallel_domain) ->
      try Domain.join domain with
      | exn -> Domain_error (exn, Printexc.get_raw_backtrace ()))
    domains

let record_check_error errors label f =
  try f (); errors with
  | exn ->
      (Printf.sprintf "%s: %s\n%s" label (Printexc.to_string exn)
         (Printexc.raw_backtrace_to_string (Printexc.get_raw_backtrace ())))
      :: errors

let record_check_value errors label f =
  try Some (f ()), errors with
  | exn ->
      let errors =
        (Printf.sprintf "%s: %s\n%s" label (Printexc.to_string exn)
           (Printexc.raw_backtrace_to_string (Printexc.get_raw_backtrace ())))
        :: errors
      in
      None, errors

let test_public_flagship_parallel_determinism _ =
  let compile_public flagship path =
    let selected =
      match flagship with
      | "fc01" -> Cardalog_tooling.Fc01
      | "fc03" -> Cardalog_tooling.Fc03
      | "fc05" -> Cardalog_tooling.Fc05
      | _ -> assert_failure "unknown flagship"
    in
    match Cardalog_tooling.compile_flagship_with
            ~requested_optimization:Opt.O1 ~input_file:path selected with
    | Ok artifact -> artifact
    | Error message -> assert_failure (flagship ^ " public compile failed: " ^ message)
  in
  with_parallel_sources (fun fc01_path fc03_path fc05_path ->
    let make_case flagship path =
      let direct = direct_artifact_with ~requested_optimization:Opt.O1 flagship in
      let sequential = compile_public flagship path in
      assert_equal direct.uplc sequential.uplc_text;
      let sequential_map = decode_public_source_map flagship ~input_file:path sequential.source_map in
      let site_name, _site_loc = stable_generated_site flagship in
      let sequential_site =
        List.filter
          (fun (mapping : Cabol_backend.Source_map_v3.named_mapping) ->
            mapping.name = site_name)
          sequential_map.named_mappings
      in
      assert_bool (flagship ^ " sequential stable generated site mapping is present")
        (sequential_site <> []);
      { flagship; path; sequential; sequential_site }
    in
    let cases =
      [ make_case "fc01" fc01_path;
        make_case "fc03" fc03_path;
        make_case "fc05" fc05_path ]
    in
    let jobs =
      List.flatten
        (List.map (fun case -> List.init 8 (fun worker -> case, worker)) cases)
    in
    let domains = spawn_parallel_domains jobs in
    let results = join_parallel_domains domains in
    let errors = ref [] in
    Array.iteri
      (fun index
          ({ case; worker; _ } : Cardalog_tooling.compile_artifact domain_result parallel_domain)
          ->
        match results.(index) with
        | Domain_error (exn, backtrace) ->
            errors :=
              (Printf.sprintf "%s worker %d failed: %s\n%s" case.flagship worker
                 (Printexc.to_string exn)
                 (Printexc.raw_backtrace_to_string backtrace))
              :: !errors
        | Domain_ok (artifact : Cardalog_tooling.compile_artifact) ->
            errors := record_check_error !errors
              (Printf.sprintf "%s worker %d uplc_text" case.flagship worker)
              (fun () -> assert_equal case.sequential.uplc_text artifact.uplc_text);
            errors := record_check_error !errors
              (Printf.sprintf "%s worker %d source_map" case.flagship worker)
              (fun () -> assert_equal case.sequential.source_map artifact.source_map);
            errors := record_check_error !errors
              (Printf.sprintf "%s worker %d residual_mode" case.flagship worker)
              (fun () -> assert_equal case.sequential.residual_mode artifact.residual_mode);
            let decoded, next_errors =
              record_check_value !errors
                (Printf.sprintf "%s worker %d source map decode" case.flagship worker)
                (fun () -> decode_public_source_map case.flagship ~input_file:case.path artifact.source_map)
            in
            errors := next_errors;
            (match decoded with
             | None -> ()
             | Some decoded ->
                 errors := record_check_error !errors
                   (Printf.sprintf "%s worker %d named mappings" case.flagship worker)
                   (fun () ->
                     let site_name, _site_loc = stable_generated_site case.flagship in
                     assert_equal case.sequential_site
                       (List.filter
                          (fun (mapping : Cabol_backend.Source_map_v3.named_mapping) ->
                            mapping.name = site_name)
                          decoded.named_mappings)))
      )
      domains;
    if !errors <> [] then assert_failure (String.concat "\n\n" (List.rev !errors)))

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
      let result = run [ "compile"; bounded_auth_fixture; "--source-map"; "-o"; output ] in
      assert_equal 0 result.status;
      assert_bool "native compile stamp" (contains result.stdout "stamp=[RESIDUAL-SC] ok");
      assert_bool "native UPLC exists" (Sys.file_exists output);
      assert_bool "native map exists" (Sys.file_exists map);
      assert_bool "native map has actual input filename"
        (contains (read_file map) bounded_auth_fixture);
      let prepared =
        match Tooling.prepare_bounded_auth ~input_file:bounded_auth_fixture with
        | Ok prepared -> prepared
        | Error message -> assert_failure message
      in
      let retained = Bounded_auth_cps.artifacts (Tooling.For_test.compiled prepared) in
      assert_equal (cli_text retained.uplc_text) (read_file output);
      assert_equal (cli_text (Tooling.map_bounded_auth prepared)) (read_file map);
      let baseline = run [ "compile"; bounded_auth_fixture ] in
      assert_equal baseline.stderr result.stderr)

let prepared_bounded path =
  match Tooling.prepare_bounded_auth ~input_file:path with
  | Ok prepared -> prepared
  | Error message -> assert_failure message

let direct_json text =
  try Yojson.Safe.from_string text
  with Yojson.Json_error message -> assert_failure message

let bounded_runtime_status json =
  json_string "status" (json_member "runtime" json)

let tooling_args command path =
  [ command; path ]

let native_direct command prepared signers =
  match command with
  | "check" -> Tooling.check_bounded_auth prepared, 0
  | "format" -> Tooling.format_bounded_auth prepared, 0
  | "plan" -> Tooling.plan_bounded_auth prepared, 0
  | "explain" -> Tooling.explain_bounded_auth prepared, 0
  | "eval" ->
      let direct = Tooling.eval_bounded_auth prepared signers in
      let json = direct_json direct in
      direct,
      (match bounded_runtime_status json with
       | "Accept" -> 0 | "Reject" -> 2 | "Unsupported" -> 3
       | status -> assert_failure ("unknown eval status " ^ status))
  | "cost" ->
      let direct = Tooling.cost_bounded_auth prepared signers in
      let json = direct_json direct in
      direct,
      (match bounded_runtime_status json with
       | "Accept" | "Reject" -> 0 | "Unsupported" -> 3
       | status -> assert_failure ("unknown cost status " ^ status))
  | "map" -> Tooling.map_bounded_auth prepared, 0
  | _ -> assert_failure ("unknown native command " ^ command)

let assert_native_provenance command path json =
  match command with
  | "check" | "plan" | "explain" ->
      assert_equal path (json_string "input_file" json)
  | "map" ->
      let sources =
        match json_member "sources" json with
        | `List values -> values
        | _ -> assert_failure "native map sources is not a list"
      in
      assert_bool "native map retains actual input provenance"
        (sources <> [] && List.for_all (function `String value -> value = path | _ -> false) sources)
  | "eval" | "cost" -> ()
  | "format" -> ()
  | _ -> assert_failure "unknown native provenance command"

let assert_native_runtime command signers json expected_status =
  match command with
  | "eval" | "cost" ->
      assert_equal signers
        (match json_member "signers" json with
         | `List values -> List.map (function `String value -> value | _ -> assert_failure "non-string signer") values
         | _ -> assert_failure "native signers is not a list");
      assert_equal expected_status (bounded_runtime_status json);
      if command = "cost" then begin
        assert_equal "Uncosted" (json_string "cost_status" json);
        assert_equal `Null (json_member "cpu" json);
        assert_equal `Null (json_member "memory" json);
        assert_bool "native cost has an honest reason"
          (String.length (json_string "reason" json) > 0)
      end
  | _ -> ()

let test_bounded_native_cli_direct_equivalence _ =
  let source = read_file bounded_auth_fixture in
  with_file ".cli-copy.clog" source (fun path ->
    let prepared = prepared_bounded path in
    let compile_baseline = run [ "compile"; path ] in
    assert_equal 0 compile_baseline.status;
    let cases =
      [ ("check", [], None);
        ("format", [], None);
        ("plan", [], None);
        ("explain", [], None);
        ("eval", [], Some "Reject");
        ("eval", [ alice_key ], Some "Accept");
        ("eval", [ mallory_key ], Some "Reject");
        ("cost", [], Some "Reject");
        ("cost", [ alice_key ], Some "Accept");
        ("cost", [ mallory_key ], Some "Reject");
        ("map", [], None) ]
    in
    List.iter
      (fun (command, signers, expected_runtime) ->
        let direct, expected_status = native_direct command prepared signers in
        let result = run (tooling_args command path @
                          List.concat_map (fun signer -> [ "--tx-signer"; signer ]) signers) in
        assert_equal expected_status result.status;
        assert_equal (cli_text direct) result.stdout;
        assert_equal compile_baseline.stderr result.stderr;
        (match command with
         | "format" -> assert_equal (Tooling.format_bounded_auth prepared |> cli_text) result.stdout
         | _ ->
             let json = direct_json result.stdout in
             assert_native_provenance command path json;
             (match expected_runtime with
              | Some status -> assert_native_runtime command signers json status
              | None -> ())) )
      cases;
    let repeated =
      run [ "eval"; path;
            "--tx-signer"; mallory_key; "--tx-signer"; alice_key;
            "--tx-signer"; mallory_key ]
    in
    let repeated_json = direct_json repeated.stdout in
    assert_equal 0 repeated.status;
    assert_native_runtime "eval" [ mallory_key; alice_key; mallory_key ] repeated_json "Accept";
    let repeated_reject =
      run [ "eval"; path;
            "--tx-signer"; mallory_key; "--tx-signer"; mallory_key ]
    in
    let repeated_reject_json = direct_json repeated_reject.stdout in
    assert_equal 2 repeated_reject.status;
    assert_native_runtime "eval" [ mallory_key; mallory_key ] repeated_reject_json "Reject";
    assert_equal (run (tooling_args "check" path)).stdout
      (run [ "check"; path ]).stdout)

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
      let before = directory_snapshot directory in
      let successful =
        [ [ "check"; path ];
          [ "format"; path ];
          [ "plan"; path ];
          [ "explain"; path ];
          [ "eval"; path; "--tx-signer"; alice_key ];
          [ "cost"; path; "--tx-signer"; mallory_key ];
          [ "map"; path ] ]
      in
      List.iter (fun args -> assert_bool "tooling success unexpectedly failed" ((run args).status = 0)) successful;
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
    let prepared = prepared_bounded path in
    let candidate = Tooling.For_test.candidate prepared in
    assert_equal path candidate.Bounded_auth_plan.filename;
    assert_equal source candidate.source;
    let manifest = direct_json (Tooling.check_bounded_auth prepared) in
    assert_equal path (json_string "input_file" manifest);
    assert_equal (String.length source) (json_int "source_bytes" manifest);
    assert_equal candidate.source_fingerprint (json_string "source_fingerprint" manifest);
    let compiled = Tooling.For_test.compiled prepared in
    let retained_artifact = Bounded_auth_cps.artifacts compiled in
    let projected =
      match Tooling.compile_bounded_auth ~input_file:path with
      | Ok artifact -> artifact
      | Error message -> assert_failure message
    in
    assert_equal retained_artifact.uplc_text projected.uplc_text;
    assert_equal retained_artifact.compact_uplc projected.compact_uplc;
    assert_equal retained_artifact.source_map projected.source_map;
    assert_equal retained_artifact.build_fingerprint projected.build_fingerprint;
    assert_equal (Bounded_auth_cps.residual_mode compiled) projected.residual_mode)

let test_bounded_map_provenance _ =
  let source = read_file bounded_auth_fixture in
  with_file ".map.clog" source (fun path ->
    let prepared = prepared_bounded path in
    let decoded =
      match Tooling.For_test.decode_source_map (Tooling.map_bounded_auth prepared) with
      | Ok value -> value
      | Error message -> assert_failure message
    in
    assert_equal 1 decoded.Cabol_backend.Source_map_v3.stats.source_count;
    let map_json = direct_json (Tooling.map_bounded_auth prepared) in
    let names =
      match json_member "sources" map_json with
      | `List values -> List.map (function `String value -> value | _ -> assert_failure "non-string map source") values
      | _ -> assert_failure "map sources is not an array"
    in
    assert_equal [ path ] names;
    assert_bool "map has no fixture alias" (not (List.mem bounded_auth_fixture names));
    assert_bool "map has no string placeholder" (not (List.mem "<string>" names)))

let test_bounded_retains_one_candidate_and_compiled _ =
  let source = read_file bounded_auth_fixture in
  with_file ".retained.clog" source (fun path ->
    let prepared = prepared_bounded path in
    let candidate = Tooling.For_test.candidate prepared in
    let compiled = Tooling.For_test.compiled prepared in
    let before = (Tooling.check_bounded_auth prepared, Tooling.map_bounded_auth prepared,
                  (Bounded_auth_cps.artifacts compiled).uplc_text) in
    let accept = direct_json (Tooling.eval_bounded_auth prepared [ alice_key ]) in
    let reject = direct_json (Tooling.eval_bounded_auth prepared [ mallory_key ]) in
    assert_equal "Accept" (bounded_runtime_status accept);
    assert_equal "Reject" (bounded_runtime_status reject);
    assert_bool "same candidate retained" (candidate == Tooling.For_test.candidate prepared);
    assert_bool "same compiled object retained" (compiled == Tooling.For_test.compiled prepared);
    let after = (Tooling.check_bounded_auth prepared, Tooling.map_bounded_auth prepared,
                 (Bounded_auth_cps.artifacts compiled).uplc_text) in
    assert_equal before after)

let test_bounded_eval_is_live_and_not_host_oracle _ =
  let source = read_file bounded_auth_fixture in
  with_file ".live.clog" source (fun path ->
    let prepared = prepared_bounded path in
    let compiled = Tooling.For_test.compiled prepared in
    let candidate = Tooling.For_test.candidate prepared in
    let mismatched_candidate = { candidate with eligible_keys = [ Bytes.of_string mallory_key ] } in
    let mismatched = Tooling.For_test.with_candidate prepared mismatched_candidate in
    assert_bool "mismatched preparation retains compiled object"
      (Tooling.For_test.compiled mismatched == compiled);
    assert_equal [ mallory_key ]
      (List.map Bytes.to_string (Tooling.For_test.candidate mismatched).eligible_keys);
    List.iter
      (fun (signers, expected) ->
        let direct = direct_json (Tooling.eval_bounded_auth mismatched signers) in
        assert_equal expected (bounded_runtime_status direct);
        let low_level = Bounded_auth_cps.evaluate compiled (bounded_context signers) in
        match expected, low_level with
        | "Accept", E.Success (E.VConst U.Unit) -> ()
        | "Reject", E.Failure _ -> ()
        | expected, actual ->
            assert_failure (Printf.sprintf "direct %s disagreed with retained evaluator %s"
                             expected (E.string_of_outcome actual)))
      [ ([ alice_key ], "Accept"); ([ mallory_key ], "Reject") ])

let test_bounded_renamed_relations _ =
  let source = read_file bounded_auth_fixture in
  let renamed =
    source
    |> Str.global_replace (Str.regexp "allow_member") "grant_authority"
    |> Str.global_replace (Str.regexp "blocked_member") "deny_authority"
    |> Str.global_replace (Str.regexp "authorized_now") "derived_authority"
  in
  with_file ".renamed.clog" renamed (fun path ->
    let prepared = prepared_bounded path in
    let plan = direct_json (Tooling.plan_bounded_auth prepared) in
    let relations = json_member "relations" plan in
    assert_equal "grant_authority" (json_string "allow" relations);
    assert_equal "deny_authority" (json_string "deny" relations);
    assert_equal "derived_authority" (json_string "derived" relations);
    assert_equal "Accept" (bounded_runtime_status
      (direct_json (Tooling.eval_bounded_auth prepared [ alice_key ])));
    assert_equal "Reject" (bounded_runtime_status
      (direct_json (Tooling.eval_bounded_auth prepared [ mallory_key ])));
    ignore (Tooling.check_bounded_auth prepared);
    ignore (Tooling.explain_bounded_auth prepared);
    ignore (Tooling.map_bounded_auth prepared))

let test_bounded_fact_mutation_recompiles _ =
  let source = read_file bounded_auth_fixture in
  let mutated =
    Str.global_replace
      (Str.regexp_string ("allow_member(" ^ key_lit "alice" ^ ")."))
      ("allow_member(" ^ key_lit "dave" ^ ").") source
  in
  with_file ".mutated.clog" source (fun original_path ->
    with_file ".mutated.clog" mutated (fun mutated_path ->
      let original = prepared_bounded original_path in
      let changed = prepared_bounded mutated_path in
      let original_manifest = Tooling.check_bounded_auth original in
      let changed_manifest = Tooling.check_bounded_auth changed in
      assert_bool "fact mutation changes source identity" (original_manifest <> changed_manifest);
      assert_bool "fact mutation changes compiled UPLC"
        ((Bounded_auth_cps.artifacts (Tooling.For_test.compiled original)).uplc_text <>
         (Bounded_auth_cps.artifacts (Tooling.For_test.compiled changed)).uplc_text);
      assert_equal "Accept" (bounded_runtime_status
        (direct_json (Tooling.eval_bounded_auth changed [ dave_key ])));
      assert_equal "Reject" (bounded_runtime_status
        (direct_json (Tooling.eval_bounded_auth changed [ alice_key ])));
      assert_bool "changed decision is evaluator-backed"
        (E.is_unit_success (Bounded_auth_cps.evaluate (Tooling.For_test.compiled changed)
                             (bounded_context [ dave_key ])))))

let test_bounded_format_round_trip _ =
  let source = read_file bounded_auth_fixture in
  with_file ".format-a.clog" source (fun first_path ->
    let first = prepared_bounded first_path in
    with_file ".format-b.clog" (Tooling.format_bounded_auth first) (fun second_path ->
      let second = prepared_bounded second_path in
      assert_bool "canonical format is idempotent"
        (Tooling.format_bounded_auth second = Tooling.format_bounded_auth first);
      let first_candidate = Tooling.For_test.candidate first in
      let second_candidate = Tooling.For_test.candidate second in
      assert_equal
        (Tooling.For_test.semantic_checked_program first_candidate.checked_program)
        (Tooling.For_test.semantic_checked_program second_candidate.checked_program);
      assert_equal first_candidate.allow_declaration.name second_candidate.allow_declaration.name;
      assert_equal first_candidate.deny_declaration.name second_candidate.deny_declaration.name;
      assert_equal first_candidate.derived_declaration.name second_candidate.derived_declaration.name;
      assert_equal first_candidate.bounds second_candidate.bounds;
      assert_equal
        (List.map (fun (goal : Planner.scheduled_goal) -> goal.goal.atom.predicate)
           first_candidate.scheduled_goals)
        (List.map (fun (goal : Planner.scheduled_goal) -> goal.goal.atom.predicate)
           second_candidate.scheduled_goals);
      assert_equal
        (bounded_runtime_status (direct_json (Tooling.eval_bounded_auth first [ alice_key ])))
        (bounded_runtime_status (direct_json (Tooling.eval_bounded_auth second [ alice_key ])));
      assert_equal
        (bounded_runtime_status (direct_json (Tooling.eval_bounded_auth first [ mallory_key ])))
        (bounded_runtime_status (direct_json (Tooling.eval_bounded_auth second [ mallory_key ])))))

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
        let first = prepared_bounded path in
        let second = prepared_bounded path in
        let operations prepared =
          ( Tooling.check_bounded_auth prepared,
            Tooling.format_bounded_auth prepared,
            Tooling.plan_bounded_auth prepared,
            Tooling.explain_bounded_auth prepared,
            Tooling.eval_bounded_auth prepared [ alice_key ],
            Tooling.eval_bounded_auth prepared [ mallory_key ],
            Tooling.cost_bounded_auth prepared [ alice_key ],
            Tooling.cost_bounded_auth prepared [ mallory_key ],
            Tooling.map_bounded_auth prepared )
        in
        let serial = operations first in
        let domains = Array.init 4 (fun _ -> Domain.spawn (fun () -> operations first)) in
        let parallel = Array.map Domain.join domains in
        Array.iteri
          (fun worker result ->
            assert_equal ~msg:(Printf.sprintf "bounded worker %d differs from serial baseline" worker)
              serial result)
          parallel;
        assert_equal (Tooling.check_bounded_auth first) (Tooling.check_bounded_auth second);
        assert_equal (Tooling.plan_bounded_auth first) (Tooling.plan_bounded_auth second);
        assert_equal (Tooling.explain_bounded_auth first) (Tooling.explain_bounded_auth second);
        assert_equal (Tooling.eval_bounded_auth first [ alice_key ])
          (Tooling.eval_bounded_auth second [ alice_key ]);
        assert_equal (Tooling.cost_bounded_auth first [ mallory_key ])
          (Tooling.cost_bounded_auth second [ mallory_key ]);
        assert_equal "unchanged" (read_file sentinel);
        assert_equal [ "sentinel" ] (Array.to_list (Sys.readdir directory))))

let test_bounded_uncosted_accept_and_reject _ =
  let source = read_file bounded_auth_fixture in
  with_file ".cost.clog" source (fun path ->
    let prepared = prepared_bounded path in
    List.iter
      (fun (signers, status) ->
        let json = direct_json (Tooling.cost_bounded_auth prepared signers) in
        assert_equal status (bounded_runtime_status json);
        assert_equal "Uncosted" (json_string "cost_status" json);
        assert_equal `Null (json_member "cpu" json);
        assert_equal `Null (json_member "memory" json);
        assert_bool "honest uncosted reason" (String.length (json_string "reason" json) > 0))
      [ ([ alice_key ], "Accept"); ([ mallory_key ], "Reject") ])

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
      (List.map (fun name -> "allow_member(" ^ key_lit name ^ ").")
         [ "extra1"; "extra2"; "extra3"; "extra4"; "extra5"; "extra6" ]) ^ "\n" in
  let typed = Str.global_replace (Str.regexp "allow_member(payment_key_hash::in)")
      "allow_member(integer::in)" source in
  with_file ".malformed.clog" malformed (fun malformed_path ->
    assert_same "malformed diagnostics" (current_error malformed_path malformed) (direct_error malformed_path));
  with_file ".unsafe.clog" unsafe (fun unsafe_path ->
    assert_same "unsafe NAF diagnostics" (current_error unsafe_path unsafe) (direct_error unsafe_path));
  with_file ".bound.clog" over_bound (fun bound_path ->
    (match Bounded_auth_plan.build ~filename:bound_path over_bound with
     | Error error ->
         assert_failure
           ("nine allow facts must not be teaching overflow: "
          ^ Bounded_auth_plan.format_error error)
     | Ok _ -> ());
    (match Tooling.prepare_bounded_auth ~input_file:bound_path with
     | Error error ->
         assert_failure ("nine allow facts preparation: " ^ error)
     | Ok _ -> ()));
  with_file ".typed.clog" typed (fun typed_path ->
    assert_same "checked diagnostics" (current_error typed_path typed) (direct_error typed_path));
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

(** M46 `+`: the fragment error reports the signer's line (3), with the
    CLOG-E2013 refusal carried in the message, and the installed CLI's
    public-profile family diagnostic lands on line 3 end to end. *)
let test_m46_fragment_error_reports_signer_line _ctxt =
  with_file ".clog" m46_repro_source (fun path ->
      match m46_repro_refusal path with
      | Some (_, message, line) ->
          assert_bool
            "M46: the refusal names CLOG-E2013"
            (contains message "CLOG-E2013");
          assert_equal ~msg:"M46: fragment error on the signer's line"
            ~printer:string_of_int 3 line
      | other ->
          assert_failure
            ("M46: expected the bad keyhash to be refused, got "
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
          assert_bool "M46: public profile compile refuses the bad keyhash"
            (result.status <> 0);
          assert_bool
            "M46: CLI family diagnostic spans the signer's line 3"
            (contains result.stderr "\"line_start\":3")))
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ out; compact; map; fingerprint; blueprint ])

(** M46 `−`: line-1 pinning is gone — the same repro, whose failing step is
    on line 3, must not produce any line-1 span anywhere in the CLI family
    diagnostic. *)
let test_m46_error_not_pinned_to_line_one _ctxt =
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
          assert_bool
            "M46: line-1 pinning is gone from the family diagnostic"
            (not (contains result.stderr "\"line_start\":1"));
          assert_bool
            "M46: the diagnostic still fails the compile"
            (result.status <> 0)))
    ~finally:(fun () ->
      List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
        [ out; compact; map; fingerprint; blueprint ])

(** M46 R (reg_M46_signer_line_in_fragment_errors): the exact repro, at the
    library boundary: the fragment-build error must carry the signer's line
    (3), never the historical line-1 pin. *)
let reg_M46_signer_line_in_fragment_errors _ctxt =
  with_file ".clog" m46_repro_source (fun path ->
      match m46_repro_refusal path with
      | Some (code, message, line) ->
          assert_bool
            "reg_M46: repro still refused as CLOG-E2013"
            (contains message "CLOG-E2013");
          assert_bool
            (Printf.sprintf
               "reg_M46: original line-1 pin reproduced (diagnostic at line %d)"
               line)
            (line <> 1);
          assert_equal ~msg:"reg_M46: diagnostic lands on the signer's line 3"
            ~printer:string_of_int 3 line;
          assert_bool
            "reg_M46: the wrapper keeps a surface-phase code"
            (contains code "CLOG")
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

(** RT-D1 `+`: the supported routes are unchanged — bounded-auth still
    compiles, the FC03 port still compiles on its (locked) route, and a
    genuine typed bounded-auth source query keeps its honest E-SHAPE
    refusal (only NARROWING files move to the dedicated diagnostic).
    The atom-keyed shipped example is refused earlier with the FAM-2
    key error; the validated fixture exercises the compile path. *)
let test_rtd1_supported_routes_unchanged _ctxt =
  with_file ".clog" rtd1_c13_fc01_port (fun _ -> ());
  let out = Filename.temp_file "rtd1_ok_" ".uplc" in
  Fun.protect
    (fun () ->
      let bounded =
        run [ "compile"; bounded_auth_fixture; "-o"; out ]
      in
      assert_equal ~msg:"RT-D1: bounded-auth route unchanged" ~printer:string_of_int
        0 bounded.status;
      let fc03 =
        run
          [
            "compile";
            (repo_path
               "examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog");
            "-o"; out;
          ]
      in
      assert_equal ~msg:"RT-D1: FC03 port route unchanged"
        ~printer:string_of_int 0 fc03.status;
      (* A typed bounded-auth source query is NOT a narrowing program: it
         keeps the honest typed-route E-SHAPE refusal. *)
      let typed_query =
        "pred tx_signatory(payment_key_hash::out) is nondet.\n\
         pred allow_member(payment_key_hash::in) is semidet.\n\
         pred authorized_now(payment_key_hash::out) is semidet.\n\
         allow_member(" ^ key_lit "alice" ^ ").\n\
         authorized_now(Key) :- tx_signatory(Key), allow_member(Key).\n\
         ?- authorized_now(Key).\n"
      in
      with_file ".clog" typed_query (fun path ->
          let refused = run [ "compile"; path ] in
          assert_bool "RT-D1: typed source query still refused"
            (refused.status <> 0);
          assert_bool "RT-D1: typed query keeps the typed-route code"
            (contains refused.stderr "CLOG-LC2-E-SHAPE");
          assert_bool
            "RT-D1: typed query is not mis-routed to the narrowing refusal"
            (not (contains refused.stderr "CLOG-SC-NARROW-ROUTE"))))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** RT-D1 `−`: a narrowing file gets the honest, specific refusal — the
    dedicated CLOG-SC-NARROW-ROUTE code naming the route the file needs —
    never the mis-describing E-SHAPE text. *)
let test_rtd1_narrowing_gets_dedicated_refusal _ctxt =
  with_file ".clog" rtd1_c13_fc01_port (fun path ->
      let result = run [ "compile"; path ] in
      assert_bool "RT-D1: narrowing file refuses" (result.status <> 0);
      assert_bool
        "RT-D1: refusal carries the dedicated code"
        (contains result.stderr "CLOG-SC-NARROW-ROUTE");
      assert_bool
        "RT-D1: refusal names the public --source narrowing route"
        (contains result.stderr "--source");
      assert_bool
        "RT-D1: the mis-describing E-SHAPE text is gone"
        (not (contains result.stderr "CLOG-LC2-E-SHAPE"));
      assert_bool
        "RT-D1: the source-query mis-description is gone"
        (not (contains result.stderr "source queries are outside")));
  with_file ".clog" rtd1_c14_fc07_port (fun path ->
      let result = run [ "plan"; path ] in
      assert_bool "RT-D1: plan refuses the narrowing file" (result.status <> 0);
      assert_bool
        "RT-D1: plan carries the dedicated code"
        (contains result.stderr "CLOG-SC-NARROW-ROUTE");
      assert_bool
        "RT-D1: plan never emits the mis-describing text"
        (not (contains result.stderr "source queries are outside")))

(** RT-D1 R (reg_RT_D1_narrowing_route_refusal): the original C13/C14
    repros, verbatim: both archived narrowing ports must refuse with the
    dedicated diagnostic and never reappear as CLOG-LC2-E-SHAPE "source
    queries". *)
let reg_RT_D1_narrowing_route_refusal _ctxt =
  List.iter
    (fun (label, source) ->
      with_file ".clog" source (fun path ->
          let result = run [ "compile"; path ] in
          assert_bool (label ^ ": refuses") (result.status <> 0);
          assert_bool
            (label ^ ": dedicated code")
            (contains result.stderr "CLOG-SC-NARROW-ROUTE");
          assert_bool
            (label ^ ": mis-describing E-SHAPE never reappears")
            (not (contains result.stderr "CLOG-LC2-E-SHAPE"))))
    [ ("reg_RT_D1 C13 FC01 port", rtd1_c13_fc01_port);
      ("reg_RT_D1 C14 FC07 port", rtd1_c14_fc07_port) ]

(* ------------------------------------------------------------------ *)
(* L47 — the bounded-auth manifest builder's internal failure is typed   *)
(* and rendered as a diagnostic at the CLI boundary, not an unhandled    *)
(* exception.                                                            *)

(** L47 `+`: the normal route is unaffected — with the injection seam
    unset, check builds its manifest and exits 0. The validated fixture
    exercises the route (the atom-keyed shipped example is refused
    earlier with the FAM-2 key error). *)
let test_l47_normal_route_unaffected _ctxt =
  let result = run [ "check"; bounded_auth_fixture ] in
  assert_equal ~msg:"L47: normal check exits 0" ~printer:string_of_int 0
    result.status;
  assert_bool "L47: normal check still emits the manifest"
    (contains result.stdout "cardalog.lc1a.manifest.v1")

(** L47 `−`: the manifest failure becomes a diagnostic with its own code
    (CLOG-E-INTERNAL) and a non-zero exit — never an unhandled exception. *)
let test_l47_manifest_failure_is_diagnostic _ctxt =
  let result =
    run_with_env [ ("CABOL_CARDALOG_TEST_FAIL_MANIFEST", "1") ]
      [ "check"; bounded_auth_fixture ]
  in
  assert_equal ~msg:"L47: injected failure exits 1" ~printer:string_of_int 1
    result.status;
  assert_bool
    "L47: diagnostic carries the CLOG-E-INTERNAL code"
    (contains result.stderr "CLOG-E-INTERNAL");
  assert_bool
    "L47: diagnostic carries the failure message"
    (contains result.stderr "injected manifest failure")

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
  (* The validated fixture exercises the compile path; the atom-keyed
     shipped example is refused earlier with the FAM-2 key error. *)
  let out = Filename.temp_file "l44_flagship_" ".uplc" in
  let result =
    run
      [ "compile"; bounded_auth_fixture; "--flagship"; "fc01";
        "-o"; out ]
  in
  (result, out)

(** L44 `+`: despite the ignored flag, the compile still succeeds and
    emits real UPLC through the general route. *)
let test_l44_flagship_compile_still_succeeds _ctxt =
  let result, out = l44_flagship_compile () in
  Fun.protect
    (fun () ->
      assert_equal ~msg:"L44: flagship compile exits 0"
        ~printer:string_of_int 0 result.status;
      assert_bool "L44: flagship compile emits non-empty UPLC"
        (Sys.file_exists out
        && (let ic = open_in out in
            let n = in_channel_length ic in
            close_in ic;
            n > 0)))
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

(** L44 R (reg_L44_flagship_ignore_is_loud): the original defect — the
    validated flag vanished silently into the general route. Regression:
    the warning names the flag AND the compile still lowers (exit 0). *)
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
      assert_equal ~msg:"reg_L44: compile still succeeds" ~printer:string_of_int
        0 result.status)
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(* ------------------------------------------------------------------ *)
(* L49 — check --family-diagnostic is order-insensitive and documented.  *)

(** L49 `+`: the documented order (flag before FILE) keeps working and
    emits the manifest. *)
let test_l49_check_family_diagnostic_first_position _ctxt =
  let result =
    run
      [ "check"; "--family-diagnostic"; bounded_auth_fixture ]
  in
  assert_equal ~msg:"L49: documented order exits 0" ~printer:string_of_int 0
    result.status;
  assert_bool "L49: documented order emits the manifest"
    (contains result.stdout "cardalog.lc1a.manifest.v1")

(** L49 `−`: the wrong order used to die with "unknown option
    \"--family-diagnostic\""; it now behaves identically, and a missing FILE
    still gets a clear diagnostic. *)
let test_l49_check_family_diagnostic_any_position _ctxt =
  let after =
    run
      [ "check"; bounded_auth_fixture; "--family-diagnostic" ]
  in
  assert_equal ~msg:"L49: flag after FILE exits 0" ~printer:string_of_int 0
    after.status;
  assert_bool "L49: flag after FILE emits the manifest"
    (contains after.stdout "cardalog.lc1a.manifest.v1");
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
      [ "check"; "--family-diagnostic"; bounded_auth_fixture ]
  in
  let after =
    run
      [ "check"; bounded_auth_fixture; "--family-diagnostic" ]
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

(** L50 `+`: both entries emit CLOG-LC2-E-LEGACY for the same legacy
    class — the default compile route and the public --source profile. *)
let test_l50_legacy_code_unified_across_entries _ctxt =
  with_file ".clog" l50_legacy_source (fun path ->
      let default_route = run [ "compile"; path ] in
      assert_bool "L50: default route refuses the legacy class"
        (default_route.status <> 0);
      assert_bool
        "L50: default route uses CLOG-LC2-E-LEGACY"
        (contains default_route.stderr "CLOG-LC2-E-LEGACY");
      let out = Filename.temp_file "l50_out_" ".uplc" in
      let compact = Filename.temp_file "l50_compact_" ".uplc" in
      let map = Filename.temp_file "l50_map_" ".json" in
      let fingerprint = Filename.temp_file "l50_fp_" "" in
      let blueprint = Filename.temp_file "l50_bp_" ".json" in
      Fun.protect
        (fun () ->
          let public_route =
            run
              [
                "compile"; "--source"; path; "--out"; out; "--compact-out";
                compact; "--map"; map; "--fingerprint"; fingerprint;
                "--blueprint"; blueprint; "--family-diagnostic";
              ]
          in
          assert_bool "L50: public profile refuses the legacy class"
            (public_route.status <> 0);
          assert_bool
            "L50: public profile uses the SAME CLOG-LC2-E-LEGACY code"
            (contains public_route.stderr "CLOG-LC2-E-LEGACY"))
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ out; compact; map; fingerprint; blueprint ]))

(** L50 `−`: the E-SHAPE code keeps its own class — a non-legacy,
    unrecognized source is still CLOG-LC2-E-SHAPE, never laundered into
    the legacy narrative. *)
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
          let public_route =
            run
              [
                "compile"; "--source"; path; "--out"; out; "--compact-out";
                compact; "--map"; map; "--fingerprint"; fingerprint;
                "--blueprint"; blueprint; "--family-diagnostic";
              ]
          in
          assert_bool "L50: unrouted non-legacy source still refuses"
            (public_route.status <> 0);
          assert_bool
            "L50: keeps CLOG-LC2-E-SHAPE for its own class"
            (contains public_route.stderr "CLOG-LC2-E-SHAPE");
          assert_bool
            "L50: no legacy laundering"
            (not (contains public_route.stderr "CLOG-LC2-E-LEGACY")))
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with Sys_error _ -> ())
            [ out; compact; map; fingerprint; blueprint ]))

(** L50 R (reg_L50_legacy_refusal_code_one_class): the original divergence —
    the same legacy file got CLOG-LC2-E-SHAPE on the public profile while
    the default route said CLOG-LC2-E-LEGACY. Regression: the codes agree
    on both entries for the exact repro. *)
let reg_L50_legacy_refusal_code_one_class _ctxt =
  with_file ".clog" l50_legacy_source (fun path ->
      let default_route = run [ "compile"; path ] in
      assert_bool
        "reg_L50: default route legacy code"
        (contains default_route.stderr "CLOG-LC2-E-LEGACY");
      let out = Filename.temp_file "l50_out_" ".uplc" in
      let compact = Filename.temp_file "l50_compact_" ".uplc" in
      let map = Filename.temp_file "l50_map_" ".json" in
      let fingerprint = Filename.temp_file "l50_fp_" "" in
      let blueprint = Filename.temp_file "l50_bp_" ".json" in
      Fun.protect
        (fun () ->
          let public_route =
            run
              [
                "compile"; "--source"; path; "--out"; out; "--compact-out";
                compact; "--map"; map; "--fingerprint"; fingerprint;
                "--blueprint"; blueprint; "--family-diagnostic";
              ]
          in
          assert_bool
            "reg_L50: the E-SHAPE mis-classification is gone"
            (not (contains public_route.stderr "\"CLOG-LC2-E-SHAPE\""));
          assert_bool
            "reg_L50: public route agrees on CLOG-LC2-E-LEGACY"
            (contains public_route.stderr "CLOG-LC2-E-LEGACY"))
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
  (* The validated fixture exercises the check route; the atom-keyed
     shipped example is refused earlier with the FAM-2 key error. *)
  let checked = run [ "check"; bounded_auth_fixture ] in
  assert_equal ~msg:"L48: check route unaffected" ~printer:string_of_int 0
    checked.status;
  let out = Filename.temp_file "l48_line_" ".uplc" in
  Fun.protect
    (fun () ->
      let compiled =
        run [ "compile"; repo_path "examples/cardalog/line_always_accept.clog"; "-o"; out ]
      in
      assert_equal ~msg:"L48: line-route compile unaffected"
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

(* The FC03 port moved to a locked module (FAM-1 rewrite), so plan on it
   names CLOG-LOCKED-ROUTE; the FC06 dispatch followed in the Item-4
   rewrite. The L53 general-route regs below run on the byte-identical
   pre-rewrite FC06 dispatch (md5 6b20d97d8b02fb33e9bab14689b80d64,
   verified against the HEAD blob), materialized to a temp file: it
   still takes the live general route. Interim until parity. *)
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

(** L53 `+`: the general-route plan prints exactly what compile lowers —
    the artifact identity (stamp, residual mode, byte counts, build
    fingerprint) from the same canonical builder compile prints from. *)
let test_l53_general_plan_prints_what_compile_lowers _ctxt =
  let result = run [ "plan"; (l53_general_port ()) ] in
  assert_equal ~msg:"L53: general plan exits 0" ~printer:string_of_int 0
    result.status;
  List.iter
    (fun needle ->
      assert_bool
        ("L53: plan evidence carries " ^ needle)
        (contains result.stdout needle))
    [ "file="; "route=general"; "stamp="; "residual_mode=";
      "uplc_bytes="; "compact_bytes="; "source_map_bytes=";
      "build_fingerprint=" ];
  assert_bool "L53: plan evidence is non-empty"
    (contains result.stdout "uplc_bytes=0" |> not)

(** L53 `−`: the not-real bounds.signatories plan field is omitted — the
    bounded-route plan and the check manifest no longer present the
    constant enrolled cap beside the measured allow/deny bounds. *)
let test_l53_signatories_field_omitted _ctxt =
  (* The validated fixture exercises the bounded plan (the atom-keyed
     shipped example is refused earlier with the FAM-2 key error). *)
  let planned = run [ "plan"; bounded_auth_fixture ] in
  assert_equal ~msg:"L53: bounded plan exits 0" ~printer:string_of_int 0
    planned.status;
  assert_bool "L53: plan bounds omit the not-real signatories field"
    (not (contains planned.stdout "\"signatories\""));
  assert_bool "L53: the measured bounds are retained"
    (contains planned.stdout "\"allow\"" && contains planned.stdout "\"derived\"");
  let checked = run [ "check"; bounded_auth_fixture ] in
  assert_equal ~msg:"L53: check exits 0" ~printer:string_of_int 0 checked.status;
  assert_bool "L53: manifest bounds omit the signatories field too"
    (not (contains checked.stdout "\"signatories\""))

(** L53 R (reg_L53_plan_compile_golden_pair): plan and compile agree — the
    plan's stamped artifact identity matches what compile actually writes:
    same stamp and the plan's uplc_bytes equals the byte length of the
    compiled output. *)
let reg_L53_plan_compile_golden_pair _ctxt =
  let planned = run [ "plan"; (l53_general_port ()) ] in
  assert_equal ~msg:"reg_L53: plan exits 0" ~printer:string_of_int 0
    planned.status;
  let extract prefix =
    match
      List.find_opt
        (fun line -> String.length line >= String.length prefix
                     && String.sub line 0 (String.length prefix) = prefix)
        (String.split_on_char '\n' planned.stdout)
    with
    | Some line -> String.sub line (String.length prefix)
                       (String.length line - String.length prefix)
    | None -> assert_failure ("reg_L53: plan missing " ^ prefix)
  in
  let plan_stamp = extract "stamp=" in
  let plan_bytes = int_of_string (extract "uplc_bytes=") in
  let plan_fingerprint = extract "build_fingerprint=" in
  assert_equal 32 (String.length plan_fingerprint);
  let out = Filename.temp_file "l53_golden_" ".uplc" in
  Fun.protect
    (fun () ->
      let compiled = run [ "compile"; (l53_general_port ()); "-o"; out ] in
      assert_equal ~msg:"reg_L53: compile exits 0" ~printer:string_of_int 0
        compiled.status;
      let compile_stamp =
        (String.concat "" (List.filter_map
            (fun line ->
              if String.length line >= 6 && String.sub line 0 6 = "stamp="
              then Some (String.sub line 6 (String.length line - 9))
              else None)
            (String.split_on_char '\n' compiled.stdout)))
      in
      assert_equal ~msg:"reg_L53: plan and compile agree on the stamp"
        plan_stamp compile_stamp;
      let ic = open_in_bin out in
      let n = in_channel_length ic in
      close_in ic;
      (* publish_compile_artifact newline-terminates the pretty text, so the
         file is the plan's counted UPLC plus at most one trailing newline. *)
      assert_bool
        (Printf.sprintf
           "reg_L53: plan uplc_bytes matches the lowered output (plan %d, file %d)"
           plan_bytes n)
        (n = plan_bytes || n = plan_bytes + 1))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(* ------------------------------------------------------------------ *)
(* M56 lane switch — cardalog's local hex decoders (surface hex_bytes,    *)
(* checked decode_payment_key_hash_literal) now delegate to the canonical *)
(* Cabol_common.Hex.decode (empty input rejected, deliberate change).     *)

let m56_hex_literal =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

(** M56 `+`: a valid 56-hex payment_key_hash literal decodes and compiles
    end to end through the switched decoder (the shipped shared_signer
    example is exactly this shape). *)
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
          assert_equal ~msg:"M56: valid keyhash literal compiles"
            ~printer:string_of_int 0 result.status;
          assert_bool "M56: non-empty UPLC emitted"
            (Sys.file_exists out
            && (let ic = open_in out in
                let n = in_channel_length ic in
                close_in ic;
                n > 0))))
    ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())

(** M56 `−`: a 56-character non-hex literal is refused with the pinned
    keyhash message — the switched decoder's rejection keeps the exact
    diagnostic. *)
let test_m56_nonhex_keyhash_refused _ctxt =
  let source =
    "pred allow_member(payment_key_hash::in) is semidet.\n\
     allow_member(\"ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ\").\n"
  in
  with_file ".clog" source (fun path ->
      let result = run [ "check"; path ] in
      assert_bool "M56: non-hex keyhash refused" (result.status <> 0);
      assert_bool
        "M56: the pinned keyhash message is kept"
        (contains result.stderr
           "quoted payment_key_hash literal must be exactly 56 hexadecimal \
            characters (28 bytes)"))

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
