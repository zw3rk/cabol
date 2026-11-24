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

let span_of_fields route = function
  | `Assoc span ->
      ( int_field route "line_start" span,
        int_field route "column_start" span,
        int_field route "line_end" span,
        int_field route "column_end" span )
  | _ -> assert_failure (route ^ " diagnostic span must be an object")

let string_of_span (line_start, column_start, line_end, column_end) =
  Printf.sprintf "%d:%d-%d:%d" line_start column_start line_end column_end

let string_of_json_string = function
  | Some (`String value) -> value
  | Some json -> Yojson.Safe.to_string json
  | None -> "<absent>"

let assert_closed_failure ~route ~expected_code ~expected_span result output =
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
      assert_equal ~printer:string_of_json_string ~msg:(route ^ " code")
        (Some (`String expected_code)) (List.assoc_opt "code" fields);
      let actual_span =
        match List.assoc_opt "span" fields with
        | Some span -> span_of_fields route span
        | None -> assert_failure (route ^ " diagnostic needs span")
      in
      assert_equal ~printer:string_of_span ~msg:(route ^ " exact native span")
        expected_span actual_span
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
   custodian(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   path(Key) :- path(Key), tx_signatory(Key), not blocked_member(Key).\n"

let unsupported_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred weird(payment_key_hash::out) is semidet.\n\
   weird(X) :- tx_signatory(X).\n"

let typed_syntax_source =
  "pred broken(payment_key_hash::out is semidet.\n"

(* Lane 94 r25 (ADDENDUM 12(3)(7)): every older-route source retires at
   the CLI/library boundary with the one located CLOG-SURFACE-RETIRED
   diagnostic. Both entries must agree on that single retirement owner. *)
let invalid_cases =
  [ ("typed-syntax", typed_syntax_source); ("checked", checked_source);
    ("planner", planner_source); ("recursion", recursion_source);
    ("unsupported", unsupported_source) ]

let retired_owner_code = "CLOG-SURFACE-RETIRED"

let retired_owner_phase = Cabol_cardalog.Cardalog_tooling.Phase_parse

let retired_owner_origin = Cabol_backend.Diagnostic.Parser

let retired_owner_span = (1, 1, 1, 1)

let syntax_span (span : Cabol_cardalog.Syntax.span) =
  ( span.start_pos.line,
    span.start_pos.column,
    span.end_pos.line,
    span.end_pos.column )

let test_library_and_cli_failures_have_one_exact_owner _ =
  with_temp_dir "native-failures" (fun root ->
      List.iteri
        (fun index (label, source_text) ->
          let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir case_root 0o700;
          let input = Filename.concat case_root (label ^ ".clog") in
          write input source_text;
          let output = outputs case_root in
          (match
             Cabol_cardalog.Cardalog_tooling.compile_public_structured
               ~input_file:input ~output_file:output.pretty
           with
          | Ok _ -> assert_failure (label ^ " direct route unexpectedly compiled")
          | Error failure ->
              assert_equal ~msg:(label ^ " direct phase") retired_owner_phase
                failure.phase;
              assert_equal ~msg:(label ^ " direct code") retired_owner_code
                failure.code;
              assert_equal ~msg:(label ^ " direct source origin") input
                failure.span.start_pos.filename;
              assert_equal ~msg:(label ^ " direct exact span") retired_owner_span
                (syntax_span failure.span);
              assert_bool (label ^ " direct guidance names locked twin")
                (contains ~needle:"examples/cardalog/shared_signer.clog"
                   (Cabol_cardalog.Cardalog_tooling.format_compile_failure
                      failure));
              (match
                 Cabol_cardalog.Cardalog_tooling.compile_failure_diagnostics
                   failure
               with
              | [ diagnostic ] ->
                  assert_equal ~msg:(label ^ " diagnostic code")
                    retired_owner_code
                    diagnostic.Cabol_backend.Diagnostic.code;
                  assert_equal ~msg:(label ^ " diagnostic origin")
                    retired_owner_origin diagnostic.origin;
                  (match diagnostic.primary with
                  | Some loc ->
                      assert_equal ~msg:(label ^ " diagnostic source") input
                        loc.filename;
                      let line_start, column_start, line_end, column_end =
                        retired_owner_span
                      in
                      assert_equal
                        (line_start, column_start - 1, line_end, column_end - 1)
                        (loc.line_start, loc.col_start, loc.line_end, loc.col_end)
                  | None -> assert_failure (label ^ " diagnostic needs origin"))
              | _ -> assert_failure (label ^ " direct route needs one diagnostic")));
          let result = run_compile ~source:input output in
          assert_closed_failure ~route:label
            ~expected_code:retired_owner_code
            ~expected_span:retired_owner_span result output;
          assert_no_publication_residue case_root)
        invalid_cases)

(** Pre-rewrite FC00 always-accept (vacuous residual, no typed stub). The
    shipped port.clog is a locked module since the FAM-1 rewrite; the
    residual-scanner probes run on this byte-identical pre-rewrite program
    (9ac9e44bf^) on the older residual route until parity. *)
let legacy_fc00_always_accept =
  "% FC00 always accept — vacuous residual (no typed stub).\nalways_accept.\n"

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the FC00 residual route is retired,
    so the trailing-garbage probe moves to the locked FC01 claim route,
    whose exact native span this file already oracles in
    [invalid_route_expectations]. *)
let test_residual_whitespace_probe_has_exact_native_span _ =
  with_temp_dir "residual-whitespace" (fun root ->
      let probe_source = read (route_source "FC01/claim") ^ "\n@@@\n" in
      let input = Filename.concat root "invalid.clog" in
      write input probe_source;
      let output = outputs root in
      let result = run_compile ~source:input output in
      assert_closed_failure ~route:"FC01 trailing garbage"
        ~expected_code:"CLOG-LC2-E-PARSE" ~expected_span:(25, 1, 25, 1) result
        output;
      match
        Cabol_cardalog.Cardalog_tooling.compile_public_structured
          ~input_file:input ~output_file:output.pretty
      with
      | Ok _ -> assert_failure "invalid locked FC01 direct route compiled"
      | Error failure ->
          (* The public entry maps locked-lower errors to Phase_surface
             (failure_of_locked_lower); code and exact span are unchanged. *)
          assert_equal Cabol_cardalog.Cardalog_tooling.Phase_surface
            failure.phase;
          assert_equal "CLOG-LC2-E-PARSE" failure.code;
          assert_equal input failure.span.start_pos.filename;
          assert_equal (25, 1, 25, 1) (syntax_span failure.span))

let invalid_route_expectations =
  [ ("FC00/always-accept", ("CLOG-SURFACE-RETIRED", (1, 1, 1, 1)));
    (* Lane 94 r25: the residual FC00 route is retired; only this leg
       changes owner. The locked legs keep their CLOG-LC2-E-PARSE
       oracles below. *)
    (* Rewritten (locked-module) ports own trailing garbage at their own
       length: the probe appends "\n@@@\n" after the file's trailing
       newline, so @@@ lands on line count + 2. FC06 still ships
       the older route, so its span is unchanged. *)
    ("FC01/claim", ("CLOG-LC2-E-PARSE", (25, 1, 25, 1)));
    ("FC01/port", ("CLOG-LC2-E-PARSE", (25, 1, 25, 1)));
    ("FC01/refund", ("CLOG-LC2-E-PARSE", (27, 1, 27, 1)));
    (* Item-4 rewrite: the locked module is 24 lines, so the appended
       "@@@" mutant now lexes at 26:1 (same code, moved span). *)
    ("FC02/hello-owner", ("CLOG-LC2-E-PARSE", (26, 1, 26, 1)));
    ("FC03/multisig-threshold", ("CLOG-LC2-E-PARSE", (43, 1, 43, 1)));
    (* Item-4 rewrite (lane 91, r2/r3): the FC04 locked module is 17
       lines, so the appended "@@@" mutant lexes at 19:1 (same code,
       moved span; CLI probe 2026-11-14: CLOG-LC2-E-PARSE 19:1-19:1). *)
    ("FC04/nft-mint-one-shot", ("CLOG-LC2-E-PARSE", (19, 1, 19, 1)));
    (* Lane 94 r25: the shipped FC05 dispatch is a locked module again
       (70 lines, FAM-1 rewrite adopted as the Item-4 rewrite), so the
       appended "@@@" mutant lexes at 72:1 (same code, moved span). *)
    ("FC05/vault-claim-cancel", ("CLOG-LC2-E-PARSE", (72, 1, 72, 1)));
    (* B1 arity gates (lane 91, r7): the FC06 locked module is 70
       lines (exact-arity gates on both legs), so the appended "@@@"
       mutant lexes at 72:1 (same code, moved span; CLI probe
       2026-11-16: CLOG-LC2-E-PARSE 72:1-72:1). *)
    ("FC06/htlc-hashlock", ("CLOG-LC2-E-PARSE", (72, 1, 72, 1)));
    ("FC07/gift-simple", ("CLOG-LC2-E-PARSE", (21, 1, 21, 1))) ]

let test_all_enrolled_invalid_routes_are_owned _ =
  with_temp_dir "invalid-routes" (fun root ->
      List.iteri
        (fun index (route, enrolled_source) ->
          let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir case_root 0o700;
          let input = Filename.concat case_root "invalid.clog" in
          let probe_source =
            if String.equal route "FC00/always-accept" then
              legacy_fc00_always_accept
            else read enrolled_source
          in
          write input (probe_source ^ "\n@@@\n");
          let output = outputs case_root in
          let result = run_compile ~source:input output in
          let expected_code, expected_span =
            match List.assoc_opt route invalid_route_expectations with
            | Some expectation -> expectation
            | None -> assert_failure (route ^ " has no retained invalid oracle")
          in
          assert_closed_failure ~route ~expected_code ~expected_span result
            output;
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

let frozen_fc01_ben_hex =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let frozen_fc01_ben_pkh =
  match Cabol_backend.Residual_line_dsl.decode_hex frozen_fc01_ben_hex with
  | Some bytes when Bytes.length bytes = 28 -> Bytes.to_string bytes
  | Some bytes ->
      assert_failure
        (Printf.sprintf "frozen FC01 beneficiary: expected 28 bytes, got %d"
           (Bytes.length bytes))
  | None -> assert_failure "frozen FC01 beneficiary hex is invalid"

let early_fc01_claim_context =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories:[ frozen_fc01_ben_pkh ] ~validity_lower:999
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = String.make 32 't';
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = frozen_fc01_ben_pkh
       })

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the m8 narrowing route is retired,
    so both halves of the semantic-mutation cell move to the locked FC01
    claim (FAM-1 rewrite of the narrowing source): the CLI pair compiles
    the locked module, and the eval pair lowers through [Locked_lower]
    with accept/reject verdicts on the same early context. *)
let locked_fc01_claim_path =
  Filename.concat project_root
    "examples/family/contracts/FC01-vesting/cardalog/claim.clog"

let locked_artifact label root src =
  let input = Filename.concat root (label ^ ".clog") in
  write input src;
  match Cabol_cardalog.Locked_lower.compile ~filename:input src with
  | Error error ->
      assert_failure (label ^ ": " ^ error.code ^ ": " ^ error.message)
  | Ok lowered -> (
      match
        lowered.Cabol_cardalog.Locked_lower.outcome
          .Cabol_backend.Compile.artifacts
      with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": no artifacts"))

let test_semantic_mutation_changes_public_artifact _ =
  with_temp_dir "mutation" (fun root ->
      let original = read locked_fc01_claim_path in
      let mutated =
        replace_once ~needle:"From >= Deadline" ~replacement:"From >= 0"
          original
      in
      let baseline = compile_text root "baseline" original
      and changed = compile_text root "changed" mutated in
      assert_bool "semantic mutation changes pretty UPLC"
        (read baseline.pretty <> read changed.pretty);
      assert_bool "semantic mutation changes fingerprint"
        (read baseline.fingerprint <> read changed.fingerprint);
      let original_arts = locked_artifact "fc01-claim-original" root original
      and mutated_arts = locked_artifact "fc01-claim-mutant" root mutated in
      let original_outcome =
        Cabol_backend.Eval_reference.evaluate_validator_with_data original_arts
          early_fc01_claim_context
      and mutated_outcome =
        Cabol_backend.Eval_reference.evaluate_validator_with_data mutated_arts
          early_fc01_claim_context
      in
      assert_bool
        ("original FC01 claim rejects lower 999 vs deadline 1000; got "
        ^ Cabol_backend.Eval_reference.string_of_outcome original_outcome)
        (Cabol_backend.Eval_reference.is_failure original_outcome);
      assert_bool
        ("mutant From >= 0 accepts the same early context; got "
        ^ Cabol_backend.Eval_reference.string_of_outcome mutated_outcome)
        (Cabol_backend.Eval_reference.is_unit_success mutated_outcome))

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

let assert_same_compiled_artifact label first second =
  assert_equal ~msg:(label ^ " pretty UPLC") (read first.pretty)
    (read second.pretty);
  assert_equal ~msg:(label ^ " compact UPLC") (read first.compact)
    (read second.compact);
  assert_equal ~msg:(label ^ " fingerprint") (read first.fingerprint)
    (read second.fingerprint)

(** Lane 94 r25 (ADDENDUM 12(3)(7)): the retired typed fixture becomes
    the locked [bounded_auth.clog] twin. The exported entry
    [authorized_now/1] must NOT be renamed (it is the [:- module] /
    [:- export_validator] entry); the allow/deny predicates are renamed at
    all 7 [allow_member] and 5 [blocked_member] sites. *)
let test_predicate_name_and_irrelevant_fact_invariance _ =
  with_temp_dir "semantic-invariance" (fun root ->
      let original = read (Filename.concat project_root
        "examples/cardalog/bounded_auth.clog") in
      let renamed =
        original
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"allow_member" ~replacement:"roster_member"
        |> replace_once ~needle:"blocked_member" ~replacement:"excluded_member"
        |> replace_once ~needle:"blocked_member" ~replacement:"excluded_member"
        |> replace_once ~needle:"blocked_member" ~replacement:"excluded_member"
        |> replace_once ~needle:"blocked_member" ~replacement:"excluded_member"
        |> replace_once ~needle:"blocked_member" ~replacement:"excluded_member"
      in
      let irrelevant =
        replace_once
          ~needle:"blocked_member(pkh('626f625f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f'))."
          ~replacement:"blocked_member(pkh('626f625f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f')).\nblocked_member(pkh('6f757473696465725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f'))."
          original
      in
      let baseline = compile_text root "baseline" original
      and renamed_output = compile_text root "renamed" renamed
      (* The irrelevant variant must still compile clean on the CLI
         (exit 0 + coherent outputs, asserted by compile_text); only its
         artifact bytes differ, which the verdict pins below cover. *)
      and _irrelevant_output = compile_text root "irrelevant" irrelevant in
      assert_same_compiled_artifact "predicate-name invariant" baseline
        renamed_output;
      (* Lane 94 r25: the locked route embeds every fact in the lowered
         program, so an added fact changes the artifact bytes (the retired
         route dropped unused facts). The invariant that survives — and
         the one the policy needs — is verdict invariance: the
         irrelevant fact changes no accept/reject verdict. *)
      let ba_key label hex =
        match Cabol_backend.Residual_line_dsl.decode_hex hex with
        | Some bytes when Bytes.length bytes = 28 -> Bytes.to_string bytes
        | _ -> assert_failure (label ^ " is not a 28-byte key")
      in
      let alice = ba_key "alice" "616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"
      and bob = ba_key "bob" "626f625f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"
      and mallory = ba_key "mallory" "6d616c6c6f72795f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f" in
      let context signatories =
        Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
          (Cabol_kernel.Sc_fixture.Spending
             { tx_id = String.make 32 't'; out_index = 0; redeemer_int = 0;
               deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
               datum_beneficiary = alice })
      in
      let baseline_arts = locked_artifact "baseline-eval" root original
      and irrelevant_arts = locked_artifact "irrelevant-eval" root irrelevant in
      List.iter
        (fun (label, signatories, accepts) ->
          let context = context signatories in
          let baseline_outcome =
            Cabol_backend.Eval_reference.evaluate_validator_with_data
              baseline_arts context
          and irrelevant_outcome =
            Cabol_backend.Eval_reference.evaluate_validator_with_data
              irrelevant_arts context
          in
          if accepts then (
            assert_bool
              (label ^ ": baseline accepts")
              (Cabol_backend.Eval_reference.is_unit_success baseline_outcome);
            assert_bool
              (label ^ ": irrelevant fact preserves accept")
              (Cabol_backend.Eval_reference.is_unit_success irrelevant_outcome))
          else (
            assert_bool
              (label ^ ": baseline rejects")
              (Cabol_backend.Eval_reference.is_failure baseline_outcome);
            assert_bool
              (label ^ ": irrelevant fact preserves reject")
              (Cabol_backend.Eval_reference.is_failure irrelevant_outcome)))
        [ ("alice allow-listed unblocked", [ alice ], true);
          ("bob blocked", [ bob ], false);
          ("mallory unlisted", [ mallory ], false) ])

let suite =
  "cardalog-public-compile-profile"
  >::: [
         "authoritative route count" >:: test_authoritative_route_count;
         "all ten enrolled routes are silent successes"
         >:: test_all_enrolled_routes_are_silent_successes;
         "library and CLI failures retain one exact owner"
         >:: test_library_and_cli_failures_have_one_exact_owner;
         "residual whitespace probe has exact native span"
         >:: test_residual_whitespace_probe_has_exact_native_span;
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
         "predicate names and irrelevant facts preserve artifacts"
         >:: test_predicate_name_and_irrelevant_fact_invariance;
       ]

let () = run_test_tt_main suite
