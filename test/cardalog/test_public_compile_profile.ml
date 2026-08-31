(** Complete CardaLog installed public compile-profile contract.

    The positive route set is derived from the generated production census.
    This gate pins all ten enrolled routes, exact artifacts, phase-owned
    diagnostics, semantic sensitivity, and non-semantic invariance. *)

open OUnit2
open Public_compile_test_support

let test_authoritative_route_count _ =
  assert_equal ~msg:"CardaLog production route count" 10
    (List.length enrolled_sources)

let test_all_enrolled_routes_are_silent_successes _ =
  with_temp_dir "routes" (fun root ->
      List.iteri
        (fun index (route, route_source) ->
          let route_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir route_root 0o700;
          let output = outputs route_root in
          let result = run_compile ~source:route_source output in
          assert_equal ~printer:string_of_int
            ~msg:(route ^ ": " ^ result.stderr) 0 result.status;
          assert_equal ~msg:(route ^ " stdout") "" result.stdout;
          assert_equal ~msg:(route ^ " stderr") "" result.stderr;
          assert_coherent_outputs ~source:route_source output)
        enrolled_sources)

let int_field route name fields =
  match List.assoc_opt name fields with
  | Some (`Int value) -> value
  | _ -> assert_failure (route ^ " diagnostic span needs " ^ name)

let assert_closed_failure ~route ~expected_code result output =
  assert_equal ~printer:string_of_int ~msg:(route ^ ": " ^ result.stderr) 2
    result.status;
  assert_equal ~msg:(route ^ " stdout") "" result.stdout;
  assert_no_artifacts output;
  assert_bool (route ^ " diagnostic is one LF-terminated line")
    (String.ends_with ~suffix:"\n" result.stderr
    && List.length (String.split_on_char '\n' result.stderr) = 2);
  match Yojson.Safe.from_string result.stderr with
  | `Assoc fields ->
      assert_equal ~msg:(route ^ " closed diagnostic keys")
        [ "code"; "schema"; "span" ]
        (List.map fst fields |> List.sort String.compare);
      assert_equal ~msg:(route ^ " schema")
        (Some (`String "cabol.family.diagnostic/v1"))
        (List.assoc_opt "schema" fields);
      assert_equal ~msg:(route ^ " code") (Some (`String expected_code))
        (List.assoc_opt "code" fields);
      (match List.assoc_opt "span" fields with
      | Some (`Assoc span) ->
          let start_line = int_field route "line_start" span
          and start_column = int_field route "column_start" span
          and end_line = int_field route "line_end" span
          and end_column = int_field route "column_end" span in
          assert_bool (route ^ " positive 1-based span")
            (start_line > 0 && start_column > 0 && end_line >= start_line
            && end_column > 0)
      | _ -> assert_failure (route ^ " diagnostic span must be an object"))
  | _ -> assert_failure (route ^ " family diagnostic root must be an object")

let checked_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred path(payment_key_hash::out) is semidet.\n\
   path(Key) :- tx_signatory(Key), assert(Key).\n"

let planner_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred path(payment_key_hash::out) is semidet.\n\
   path(Key) :- tx_signatory(Key), not path(Key).\n"

let recursion_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred blocked_member(payment_key_hash::in) is semidet.\n\
   pred path(payment_key_hash::out) is semidet.\n\
   custodian(cust).\n\
   path(Key) :- path(Key), tx_signatory(Key), not blocked_member(Key).\n"

let unsupported_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred weird(payment_key_hash::out) is semidet.\n\
   weird(X) :- tx_signatory(X).\n"

let invalid_cases =
  [ ("checked", checked_source, "CLOG-E2812");
    ("planner", planner_source, "CLOG-E2201");
    ("recursion", recursion_source, "CLOG-E2815");
    ("unsupported", unsupported_source, "CLOG-LC2-E-SHAPE") ]

let test_native_phase_failures_are_exact_and_artifact_free _ =
  with_temp_dir "native-failures" (fun root ->
      List.iteri
        (fun index (label, source_text, code) ->
          let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir case_root 0o700;
          let input = Filename.concat case_root (label ^ ".clog") in
          write input source_text;
          let output = outputs case_root in
          let result = run_compile ~source:input output in
          assert_closed_failure ~route:label ~expected_code:code result output;
          assert_no_publication_residue case_root)
        invalid_cases)

let test_all_enrolled_invalid_routes_are_owned _ =
  with_temp_dir "invalid-routes" (fun root ->
      List.iteri
        (fun index (route, enrolled_source) ->
          let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir case_root 0o700;
          let input = Filename.concat case_root "invalid.clog" in
          write input (read enrolled_source ^ "\n@@@\n");
          let output = outputs case_root in
          let result = run_compile ~source:input output in
          assert_equal ~printer:string_of_int
            ~msg:(route ^ ": " ^ result.stderr) 2 result.status;
          assert_equal ~msg:(route ^ " stdout") "" result.stdout;
          assert_no_artifacts output;
          assert_bool (route ^ " has one closed diagnostic")
            (String.ends_with ~suffix:"\n" result.stderr
            && List.length (String.split_on_char '\n' result.stderr) = 2);
          (match Yojson.Safe.from_string result.stderr with
          | `Assoc fields ->
              assert_equal ~msg:(route ^ " schema")
                (Some (`String "cabol.family.diagnostic/v1"))
                (List.assoc_opt "schema" fields);
              assert_bool (route ^ " code is CardaLog-owned")
                (match List.assoc_opt "code" fields with
                | Some (`String code) -> String.starts_with ~prefix:"CLOG-" code
                | _ -> false)
          | _ -> assert_failure (route ^ " diagnostic must be JSON"));
          assert_no_publication_residue case_root)
        enrolled_sources)

let test_direct_public_route_matches_installed_route _ =
  with_temp_dir "direct" (fun root ->
      List.iteri
        (fun index (route, input_file) ->
          let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir case_root 0o700;
          let output = outputs case_root in
          let direct =
            Cabol_cardalog.Cardalog_tooling.compile_public_structured
              ~input_file ~output_file:output.pretty
          in
          match direct with
          | Error failure ->
              assert_failure
                (route ^ " direct route failed: "
               ^ Cabol_cardalog.Cardalog_tooling.format_compile_failure failure)
          | Ok artifact ->
              let result = run_compile ~source:input_file output in
              assert_equal ~printer:string_of_int
                ~msg:(route ^ ": " ^ result.stderr) 0 result.status;
              assert_equal ~msg:(route ^ " direct pretty bytes")
                artifact.uplc_text (read output.pretty);
              assert_equal ~msg:(route ^ " direct compact bytes")
                artifact.compact_uplc (read output.compact);
              assert_equal ~msg:(route ^ " direct map bytes")
                artifact.source_map (read output.source_map);
              assert_equal ~msg:(route ^ " direct fingerprint")
                artifact.build_fingerprint
                (String.trim (read output.fingerprint)))
        enrolled_sources)

let test_semantic_mutation_changes_public_artifact _ =
  with_temp_dir "mutation" (fun root ->
      let original = read (route_source "FC01/claim") in
      let mutated =
        replace_once ~needle:"Lower >= 1000" ~replacement:"Lower >= 1001"
          original
      in
      let baseline = compile_text root "baseline" original
      and changed = compile_text root "changed" mutated in
      assert_bool "semantic mutation changes pretty UPLC"
        (read baseline.pretty <> read changed.pretty);
      assert_bool "semantic mutation changes fingerprint"
        (read baseline.fingerprint <> read changed.fingerprint))

let test_filename_and_comment_invariance _ =
  with_temp_dir "invariance" (fun root ->
      let original = read source in
      let first = compile_text root "first-name" original
      and second = compile_text root "second-name" original
      and commented =
        compile_text root "commented" ("% harmless public comment\n" ^ original)
      in
      List.iter
        (fun candidate ->
          assert_equal ~msg:"invariant pretty UPLC" (read first.pretty)
            (read candidate.pretty);
          assert_equal ~msg:"invariant compact UPLC" (read first.compact)
            (read candidate.compact);
          assert_equal ~msg:"invariant fingerprint" (read first.fingerprint)
            (read candidate.fingerprint))
        [ second; commented ])

let test_output_path_invariance _ =
  with_temp_dir "output-invariance" (fun root ->
      let local_source = Filename.concat root "input.clog" in
      write local_source (read source);
      let compile leaf =
        let output_root = Filename.concat root leaf in
        Unix.mkdir output_root 0o700;
        let output = outputs output_root in
        let result = run_compile ~source:local_source output in
        assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
        assert_equal "" result.stdout;
        assert_equal "" result.stderr;
        assert_coherent_outputs ~source:local_source output;
        output
      in
      let first = compile "first-output" and second = compile "second-output" in
      assert_equal ~msg:"output path preserves pretty UPLC" (read first.pretty)
        (read second.pretty);
      assert_equal ~msg:"output path preserves compact UPLC"
        (read first.compact) (read second.compact);
      assert_equal ~msg:"output path preserves fingerprint"
        (read first.fingerprint) (read second.fingerprint))

let suite =
  "cardalog-public-compile-profile"
  >::: [
         "authoritative route count" >:: test_authoritative_route_count;
         "all ten enrolled routes are silent successes"
         >:: test_all_enrolled_routes_are_silent_successes;
         "native phase failures are exact and artifact-free"
         >:: test_native_phase_failures_are_exact_and_artifact_free;
         "all enrolled invalid routes are owned"
         >:: test_all_enrolled_invalid_routes_are_owned;
         "direct route matches installed route"
         >:: test_direct_public_route_matches_installed_route;
         "semantic mutation changes public artifacts"
         >:: test_semantic_mutation_changes_public_artifact;
         "filename and comment changes preserve public artifacts"
         >:: test_filename_and_comment_invariance;
         "output path changes preserve public artifacts"
         >:: test_output_path_invariance;
       ]

let () = run_test_tt_main suite
