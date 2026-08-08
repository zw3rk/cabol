open OUnit2
open Cabol_karda

module U = Yojson.Safe.Util

let project_root =
  let rec find directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else find parent
  in
  find (Filename.dirname Sys.executable_name)

let karda_exe = Filename.concat project_root "_build/default/src/karda/karda_main.exe"

let fc01_source =
  "credentials: credential' tx.outputs.address\n\
   matches: credentials = datum.beneficiary\n\
   selected: tx.outputs.value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum.amount\n\
   unlocked: tx.validity.from >= datum.deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx.signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let fc05_source =
  "credentials: credential' tx.outputs.address\n\
matches: credentials = datum.beneficiary\n\
selected: tx.outputs.value where matches\n\
paid: +/ selected\n\
paid_lovelace: lovelace' paid\n\
beneficiary_signed: datum.beneficiary in tx.signatories\n\
custodian_signed: datum.custodian in tx.signatories\n\
paid_enough: paid_lovelace >= datum.amount\n\
unlocked: tx.validity.from >= datum.deadline\n\
claim_ok: beneficiary_signed & unlocked & paid_enough\n\
claim_action: redeemer.action = \"CLAIM\"\n\
cancel_action: redeemer.action = \"CANCEL\"\n\
claim_selected: claim_action & claim_ok\n\
cancel_selected: cancel_action & custodian_signed\n\
authorized: claim_selected | cancel_selected\n\
require[\"vault action unauthorized\"] authorized"

let write_source source suffix =
  let path = Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-k5a-%d%s.karda" (Unix.getpid ()) suffix) in
  let channel = open_out_bin path in
  output_string channel source;
  close_out channel;
  path

let current_input_path () =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "karda-k5a-%d-input.karda" (Unix.getpid ()))

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () ->
      let length = in_channel_length channel in
      let bytes = Bytes.create length in
      really_input channel bytes 0 length;
      Bytes.to_string bytes)

let quote = Filename.quote

let run ?(source = "") command arguments =
  let source_path = write_source source "-input" in
  let stdout_path = source_path ^ ".stdout" in
  let stderr_path = source_path ^ ".stderr" in
  let arguments =
    match arguments with
    | _ :: rest -> source_path :: rest
    | [] -> []
  in
  let args = String.concat " " (List.map quote arguments) in
  let command_line =
    String.concat " " [ quote karda_exe; quote command; args;
                        ">"; quote stdout_path; "2>"; quote stderr_path ]
  in
  let status = Sys.command command_line in
  let stdout = read_file stdout_path in
  let stderr = read_file stderr_path in
  List.iter (fun path -> try Sys.remove path with _ -> ())
    [ source_path; stdout_path; stderr_path ];
  (status, stdout, stderr)

let assert_contains label needle text =
  assert_bool (label ^ " missing " ^ needle)
    (let n = String.length needle in
     let m = String.length text in
     let rec loop index =
       index + n <= m
       && (String.sub text index n = needle || loop (index + 1))
     in
     n = 0 || loop 0)

let assert_exit label expected (status, _stdout, _stderr) =
  assert_equal ~printer:string_of_int ~msg:label expected status

let required_json label key json =
  match U.member key json with
  | `Null -> assert_failure (label ^ " missing or null key " ^ key)
  | value -> value

let required_string label key json =
  try U.to_string (required_json label key json) with
  | Yojson.Safe.Util.Type_error (message, _) -> assert_failure (label ^ ": " ^ message)

let required_int label key json =
  try U.to_int (required_json label key json) with
  | Yojson.Safe.Util.Type_error (message, _) -> assert_failure (label ^ ": " ^ message)

let assert_positive_int label value =
  assert_bool label (value > 0)

let assert_available_size label json key =
  let size = required_json label key json in
  assert_equal "available" (required_string label "status" size);
  assert_positive_int (label ^ " bytes") (required_int label "bytes" size)

let assert_unavailable_size label json key reason =
  let size = required_json label key json in
  assert_equal "unavailable" (required_string label "status" size);
  assert_equal reason (required_string label "reason" size)

let assert_site label name filename line_start line_end col_start col_end sites =
  let site =
    match List.find_opt
            (fun value -> required_string label "name" value = name) sites with
    | Some value -> value
    | None -> assert_failure (label ^ " missing site " ^ name)
  in
  assert_equal name (required_string label "name" site);
  let loc = required_json label "loc" site in
  assert_equal filename (required_string label "filename" loc);
  assert_equal line_start (required_int label "line_start" loc);
  assert_equal line_end (required_int label "line_end" loc);
  assert_equal col_start (required_int label "col_start" loc);
  assert_equal col_end (required_int label "col_end" loc)

let assert_json_report label stdout expected_flagship expected_config_keys =
  let json = try Yojson.Safe.from_string stdout with Yojson.Json_error error ->
    assert_failure (label ^ " invalid JSON: " ^ error) in
  List.iter (fun key -> ignore (required_json label key json))
    [ "flagship"; "file"; "configuration"; "typed"; "pre_fusion";
      "post_fusion"; "materialization"; "fusion"; "source_map";
      "artifact"; "cost"; "decision"; "symbolic_cost" ];
  assert_equal expected_flagship (required_string label "flagship" json);
  let configuration = required_json label "configuration" json in
  List.iter (fun key -> ignore (required_json label key configuration)) expected_config_keys;
  let expected_values = match expected_flagship with
    | "fc01" -> [ ("guard_id", "cli-fc01-outputs"); ("maximum", "8");
                  ("beneficiary", "cli-fc01-beneficiary"); ("minimum", "5");
                  ("deadline", "10") ]
    | "fc03" -> [ ("guard_id", "cli-fc03-signers"); ("maximum", "8");
                  ("threshold", "2") ]
    | "fc05" -> [ ("output_guard_id", "cli-fc05-outputs");
                  ("signer_guard_id", "cli-fc05-signers");
                  ("output_maximum", "8"); ("signer_maximum", "8");
                  ("beneficiary", "cli-fc05-beneficiary");
                  ("custodian", "cli-fc05-custodian"); ("minimum", "5");
                  ("deadline", "10") ]
    | _ -> []
  in
  List.iter (fun (key, value) ->
    assert_equal value (required_string label key configuration)) expected_values;
  (match expected_flagship with
   | "fc03" ->
       assert_equal [ "alice"; "bob"; "carol" ]
         (required_json label "authorized" configuration |> U.to_list
          |> List.map (U.to_string))
   | _ -> ());
  let typed = required_json label "typed" json in
  assert_bool (label ^ " axis shapes")
    (List.length (required_json label "axis_shapes" typed |> U.to_list) > 0);
  assert_bool (label ^ " bounds")
    (List.length (required_json label "bounds" typed |> U.to_list) > 0);
  assert_bool (label ^ " pre-fusion")
    (List.length (required_json label "pre_fusion" json |> U.to_list) > 0);
  let post_fusion = required_json label "post_fusion" json in
  let sites = required_json label "sites" post_fusion |> U.to_list in
  assert_bool (label ^ " post-fusion")
    (List.length sites > 0);
  assert_equal sites (required_json label "mapped_sites"
                        (required_json label "source_map" json) |> U.to_list);
  let source_map = required_json label "source_map" json in
  let source_map_status = required_json label "status" source_map in
  assert_equal "present" (required_string label "status" source_map_status);
  let source_map_bytes = required_int label "byte_size" source_map_status in
  assert_positive_int (label ^ " source-map byte size") source_map_bytes;
  assert_positive_int (label ^ " source-map source count")
    (required_int label "source_count" source_map_status);
  assert_positive_int (label ^ " source-map name count")
    (required_int label "name_count" source_map_status);
  assert_positive_int (label ^ " source-map mapping segments")
    (required_int label "mapping_segment_count" source_map_status);
  assert_equal "named-language" (required_string label "granularity" source_map);
  assert_equal ~printer:(fun value -> value) ~msg:(label ^ " granularity basis")
    "retained source_map_locs.loc_map sites include Array IR language binding sites"
    (required_string label "granularity_basis" source_map);
  let filename = required_string label "file" json in
  (match expected_flagship with
   | "fc01" ->
       assert_site label "selected" filename 3 3 10 40 sites;
       assert_site label "projection-fused" filename 1 5 13 29 sites;
       assert_site label "matches" filename 2 2 9 40 sites
   | "fc03" ->
       assert_site label "signed-live-fused" filename 2 2 8 36 sites;
       assert_site label "votes-count-fused" filename 3 4 7 15 sites;
       assert_site label "enough" filename 5 5 8 18 sites
   | "fc05" ->
       assert_site label "redeemer-projection-fused" filename 11 12 14 41 sites;
       assert_site label "claim-action-branch" filename 11 11 14 39 sites;
       assert_site label "dispatch-fused" filename 13 15 16 44 sites
   | _ -> assert_failure "unknown flagship in source-site assertions");
  let cost = required_json label "cost" json in
  assert_equal "uncosted" (required_string label "status" cost);
  assert_equal "no ScriptContext execution input supplied"
    (required_string label "reason" cost);
  let decision = required_json label "decision" json in
  assert_equal "unavailable" (required_string label "status" decision);
  assert_equal "no ScriptContext execution input supplied"
    (required_string label "reason" decision);
  let artifact = required_json label "artifact" json in
  assert_equal "residual" (required_string label "residual_mode" artifact);
  assert_positive_int (label ^ " pretty bytes")
    (required_int label "pretty_bytes" artifact);
  assert_available_size label artifact "compact";
  assert_available_size label artifact "map";
  assert_equal source_map_bytes
    (required_int label "bytes" (required_json label "map" artifact));
  let deferred = "not attempted by K5a tooling; artifact-only serialization is deferred" in
  assert_unavailable_size label artifact "flat" deferred;
  assert_unavailable_size label artifact "double_cbor" deferred;
  assert_bool (label ^ " fingerprint")
    (String.length (required_string label "fingerprint" artifact) > 0)

let canonical_commands =
  [ ("fc01", fc01_source,
     [ "--flagship"; "fc01"; "--guard-id"; "cli-fc01-outputs";
       "--maximum"; "8"; "--beneficiary"; "cli-fc01-beneficiary";
       "--minimum"; "5"; "--deadline"; "10" ],
     [ "guard_id"; "maximum"; "beneficiary"; "minimum"; "deadline" ]);
    ("fc03", fc03_source,
     [ "--flagship"; "fc03"; "--guard-id"; "cli-fc03-signers";
       "--maximum"; "8" ], [ "guard_id"; "maximum"; "authorized"; "threshold" ]);
    ("fc05", fc05_source,
     [ "--flagship"; "fc05"; "--output-guard-id"; "cli-fc05-outputs";
       "--signer-guard-id"; "cli-fc05-signers"; "--output-maximum"; "8";
       "--signer-maximum"; "8"; "--beneficiary"; "cli-fc05-beneficiary";
       "--custodian"; "cli-fc05-custodian"; "--minimum"; "5"; "--deadline"; "10" ],
     [ "output_guard_id"; "signer_guard_id"; "output_maximum";
       "signer_maximum"; "beneficiary"; "custodian"; "minimum"; "deadline" ]) ]

let test_parser_errors _ctx =
  let cases =
    [ ([], "missing FILE");
      ([ "a.karda" ], "missing required option --flagship");
      ([ "a.karda"; "b.karda" ], "multiple FILE");
      ([ "a.karda"; "--flagship"; "fc01"; "--flagship"; "fc01" ], "duplicate option --flagship");
      ([ "a.karda"; "--flagship"; "wat" ], "unknown flagship");
      ([ "a.karda"; "--flagship"; "fc01" ], "missing required option --guard-id");
      ([ "a.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--guard-id"; "y" ], "duplicate option --guard-id");
      ([ "a.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--maximum"; "nope" ], "requires a decimal integer");
      ([ "a.karda"; "--flagship"; "fc01"; "--guard-id" ], "requires a value");
      ([ "a.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--bogus"; "y" ], "unknown option --bogus") ]
  in
  List.iter
    (fun (arguments, expected) ->
      let status, _stdout, stderr = run "plan" arguments in
      assert_equal ~printer:string_of_int ~msg:expected 1 status;
      assert_contains expected expected stderr)
    cases

let test_cross_flag_errors _ctx =
  let cases =
    [ (fc01_source, [ "cross.karda"; "--flagship"; "fc01"; "--output-guard-id"; "x" ], "--output-guard-id");
      (fc03_source, [ "cross.karda"; "--flagship"; "fc03"; "--beneficiary"; "x" ], "--beneficiary");
      (fc05_source, [ "cross.karda"; "--flagship"; "fc05"; "--guard-id"; "x" ], "--guard-id") ]
  in
  List.iter
    (fun (source, arguments, option) ->
      let status, _stdout, stderr = run ~source "plan" arguments in
      assert_equal 1 status;
      assert_contains "cross-flag option" option stderr;
      assert_contains "cross-flag flagship" "not valid for flagship" stderr)
    cases

let test_canonical_reports _ctx =
  List.iter
    (fun (name, source, arguments, keys) ->
      List.iter (fun command ->
        let input_path = current_input_path () in
        let status, stdout, stderr =
          run ~source command (("fixture-" ^ name) :: arguments) in
        assert_equal ~printer:string_of_int ~msg:(command ^ " " ^ name ^ " exit") 0 status;
        assert_equal ~printer:(fun value -> value)
          ~msg:(command ^ " " ^ name ^ " stderr")
          (match name with
           | "fc03" -> ""
           | _ -> "CPS optimizations: 1 substitutions\n") stderr;
        match command with
        | "plan" -> assert_json_report name stdout name keys
        | "audit-normalize" ->
                List.iter (fun evidence -> assert_contains (name ^ " text") evidence stdout)
                  [ "flagship="; "configuration="; "pre_fusion"; "post_fusion";
                    "source_map="; "artifact=fingerprint";
                    "cost=status:uncosted";
                    "no ScriptContext execution input supplied";
                    "not attempted by K5a tooling; artifact-only serialization is deferred" ];
                List.iter (fun evidence ->
                  assert_contains (name ^ " exact site text") evidence stdout)
                  (match name with
                   | "fc01" -> [ "post_fusion site=\"selected\" loc=\"" ^ input_path ^ ":3:10-3:40" ]
                   | "fc03" -> [ "post_fusion site=\"signed-live-fused\" loc=\"" ^ input_path ^ ":2:8-2:36" ]
                   | "fc05" -> [ "post_fusion site=\"redeemer-projection-fused\" loc=\"" ^ input_path ^ ":11:14-12:41" ]
                   | _ -> []);
                List.iter (fun evidence -> assert_contains (name ^ " config text") evidence stdout)
                  (match name with
                   | "fc01" -> [ "cli-fc01-outputs"; "cli-fc01-beneficiary"; "minimum" ]
                   | "fc03" -> [ "cli-fc03-signers"; "threshold" ]
                   | "fc05" -> [ "cli-fc05-outputs"; "cli-fc05-signers";
                                 "cli-fc05-beneficiary"; "cli-fc05-custodian" ]
                   | _ -> [])
            | _ -> assert_failure "unknown test command")
        [ "plan"; "audit-normalize" ])
    canonical_commands

let test_determinism _ctx =
  List.iter
    (fun (_name, source, arguments, _keys) ->
      List.iter (fun command ->
        let arguments = "deterministic.karda" :: arguments in
        let first = run ~source command arguments in
        let second = run ~source command arguments in
        assert_exit (command ^ " deterministic") 0 first;
        assert_equal (let _, stdout, _ = first in stdout)
          (let _, stdout, _ = second in stdout);
        assert_equal (let _, _, stderr = first in stderr)
          (let _, _, stderr = second in stderr))
        [ "plan"; "audit-normalize" ])
    canonical_commands

let test_anti_inference_and_located_errors _ctx =
  let status, _stdout, stderr =
    run ~source:fc01_source "plan"
      [ "misleading-fc03-name.karda"; "--flagship"; "fc01"; "--guard-id"; "x";
        "--maximum"; "8"; "--beneficiary"; "b"; "--minimum"; "5";
        "--deadline"; "10" ]
  in
  (* The filename is not consulted; this deliberately uses an ordinary
     explicit FC01 configuration despite its FC03-looking name. *)
  assert_equal 0 status;
  assert_equal "CPS optimizations: 1 substitutions\n" stderr;
  let wrong_status, _wrong_stdout, wrong_stderr =
    run ~source:fc01_source "plan"
      [ "looks-like-fc01.karda"; "--flagship"; "fc03"; "--guard-id"; "x";
        "--maximum"; "8" ]
  in
  assert_equal 1 wrong_status;
  assert_contains "wrong flagship module error" "KARD-E" wrong_stderr;
  let malformed_status, _stdout, malformed_stderr =
    run ~source:{|credentials: credential' tx.outputs.address
require[|} "plan"
      [ "bad.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--maximum"; "8";
        "--beneficiary"; "b"; "--minimum"; "5"; "--deadline"; "10" ]
  in
  assert_equal 1 malformed_status;
  assert_contains "malformed source code" "KARD-E2000" malformed_stderr;
  assert_contains "malformed source span" "line 2, column" malformed_stderr;
  let shape_status, _stdout, shape_stderr =
    run ~source:(String.concat "\n"
      [ "authorized: [\"alice\"; \"bob\"]";
        "signed: authorized in tx.signatories"; "votes: int' signed";
        "count: +/ votes"; "enough: count >= 0";
        "require[\"x\"] enough" ]) "plan"
      [ "shape.karda"; "--flagship"; "fc03"; "--guard-id"; "x";
        "--maximum"; "8" ]
  in
  assert_equal 1 shape_status;
  assert_contains "canonical shape/type code" "KARD-E2212" shape_stderr;
  assert_contains "canonical shape/type span" "line 5, column 9-line 5, column 19"
    shape_stderr

let test_legacy_compile_parity _ctx =
  let source = "TABLE t\nROW alice 10\nROW bob 20\nTHRESHOLD 25\n" in
  let path = write_source source "-legacy" in
  let output = path ^ ".uplc" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun file -> try Sys.remove file with _ -> ()) [ path; output ])
    (fun () ->
      let parsed = Surface.parse source in
      let direct =
        match parsed with
        | Error error -> assert_failure error
        | Ok program -> Surface.compile program
      in
      let expected = match direct.artifacts with
        | Some artifacts -> artifacts.Cabol_backend.Backend_artifacts.uplc_text
        | None -> assert_failure "legacy direct compile produced no artifact" in
      let status, stdout, stderr =
        run ~source "compile" [ path; "-o"; output ] in
      assert_equal 0 status;
      assert_equal "stamp=[HOST-FOLD] ok\n" stdout;
      assert_equal
        "CPS optimizations: 1 substitutions\n\
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: tl_22_0\n\
warning: [BE-UPLC-STRUCT-W] [pre-opt] Unused binding: ctx_0\n\
warning: [BE-UPLC-STRUCT-W] [post-opt] Unused binding: ctx_0\n"
        stderr;
      let actual = read_file output in
      let expected_file =
        if String.length expected > 0 && expected.[String.length expected - 1] = '\n'
        then expected else expected ^ "\n"
      in
      assert_equal expected_file actual;
      ())

let test_legacy_eval_and_cost_parity _ctx =
  let source = "TABLE t\nROW alice 10\nROW bob 20\nTHRESHOLD 25\n" in
  let parsed = match Surface.parse source with
    | Ok value -> value
    | Error error -> assert_failure error in
  let compiled = Surface.compile parsed in
  let artifacts = match compiled.artifacts with
    | Some value -> value
    | None -> assert_failure "legacy eval/cost compile produced no artifact" in
  let expected_summary = Surface.eval_summary
      ~reject_message:("karda: " ^ parsed.Surface.table_name ^ " below threshold") parsed in
  let expected_outcome =
    Cabol_backend.Eval_reference.string_of_outcome
      (Cabol_backend.Eval_reference.evaluate_validator artifacts)
  in
  let eval_status, eval_stdout, eval_stderr =
    run ~source "eval" [ "legacy-eval.karda" ] in
  assert_equal 0 eval_status;
  assert_equal (expected_summary ^ expected_outcome ^ "\n") eval_stdout;
  assert_equal "CPS optimizations: 1 substitutions\n" eval_stderr;
  let cost_status, cost_stdout, cost_stderr =
    run ~source "cost" [ "legacy-cost.karda" ] in
  assert_equal 0 cost_status;
  if Array_core.pluc_on_path () then
    (assert_equal "CPS optimizations: 1 substitutions\n" cost_stderr;
     match Array_core.pluc_cost_of_uplc ~apply:"(con unit ())" artifacts.uplc_text with
     | Error error -> assert_failure error
     | Ok cost ->
         assert_equal (Array_core.string_of_pluc_cost cost ^ "\n") cost_stdout)
  else
    (assert_equal "" cost_stdout;
     assert_equal
       ("CPS optimizations: 1 substitutions\n" ^
        "karda cost: pluc not on PATH; skipping cost report\n") cost_stderr)

let suite =
  "tooling-cli" >::: [
    "parser errors" >:: test_parser_errors;
    "cross-flag errors" >:: test_cross_flag_errors;
    "canonical reports" >:: test_canonical_reports;
    "determinism" >:: test_determinism;
    "anti-inference and located errors" >:: test_anti_inference_and_located_errors;
    "legacy compile parity" >:: test_legacy_compile_parity;
    "legacy eval and cost parity" >:: test_legacy_eval_and_cost_parity ]

let () = run_test_tt_main suite
