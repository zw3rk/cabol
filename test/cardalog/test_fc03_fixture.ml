open OUnit2

module T = Cabol_kernel.Types
module P = Cabol_cardalog.Fc03_fixture_plan
module C = Cabol_cardalog.Fc03_fixture_cps
module E = Cabol_backend.Eval_reference

let pkh value = T.Pub_key_hash.of_string value

(* FAM-2 (lane 91 r7): the fixture bridge emits validated double-quoted
   key spellings, so every compiling test uses 28-byte keys (one
   distinct byte value per label). The one-byte/binary spellings the
   retired route accepted survive only in the codec roundtrips and in
   the single raw-spelling refusal pin below. *)
let k28 byte = String.make 28 byte
let (a28, b28, c28, x28, z28) = (k28 'a', k28 'b', k28 'c', k28 'x', k28 'z')
let nreq28 = k28 'n'
let bin28 = String.init 28 (function 0 -> Char.chr 0 | 1 -> Char.chr 255 | _ -> 'x')

let fixture ?(required = [ a28 ]) ?(actual = [ a28 ]) ?(threshold = Z.one) () =
  match P.make_fixture
      ~required:(List.map pkh required)
      ~actual:(List.map pkh actual) ~threshold () with
  | Ok fixture -> fixture
  | Error error -> assert_failure (P.format_error error)

let compile ?(required = [ a28 ]) ?(actual = [ a28 ]) ?(threshold = Z.one) () =
  let fixture = fixture ~required ~actual ~threshold () in
  match C.compile_fixture fixture with
  | Ok compiled -> compiled
  | Error error -> assert_failure (C.format_error error)

let test_minimal_accept _ =
  let compiled = compile () in
  if not (E.is_unit_success compiled.evaluation) then begin
    assert_failure (E.string_of_outcome compiled.evaluation)
  end;
  let () =
    match compiled.outcome.artifacts with
    | Some artifacts ->
        assert_equal
          (Some Cabol_backend.Backend_artifacts.Fixture_residual)
          artifacts.residual_mode;
        assert_bool "hand residual does not emit a fake source map"
          (artifacts.source_map_v3 = None)
    | None -> assert_failure "FC03 compile produced no artifacts"
  in
  assert_equal "cardalog" compiled.input.language_id;
  assert_equal "0.0.0" compiled.input.language_version;
  assert_equal [ "ctx" ] compiled.program.params;
  assert_equal [] compiled.input.source_files;
  assert_equal None compiled.input.source_map_locs;
  (match compiled.input.purpose with
  | Some Cabol_kernel.Script_context.Spending -> ()
  | _ -> assert_failure "FC03 fixture residual is not a spending validator");
  (match compiled.input.field_strategy with
  | Cabol_backend.Backend_input.No_fields -> ()
  | Cabol_backend.Backend_input.Cabol_fields _ ->
      assert_failure "FC03 fixture residual unexpectedly uses fields")

let test_reject_and_duplicate_set _ =
  let compiled = compile ~required:[ a28; a28; b28 ] ~actual:[ a28 ]
      ~threshold:(Z.of_int 2) () in
  assert_bool "threshold rejection is a runtime Failure"
    (E.is_failure compiled.evaluation);
  assert_equal ~printer:Z.to_string (Z.of_int 1) compiled.plan.reference_count;
  assert_equal false compiled.plan.reference_accepted;
  assert_equal 3 (List.length compiled.plan.required_rows);
  assert_equal 1
    (List.length
       (List.filter (fun (row : P.source_row) -> row.duplicate_of <> None)
          compiled.plan.required_rows))

let assert_accepts ~required ~actual ~threshold expected =
  let compiled = compile ~required ~actual ~threshold () in
  let label =
    Printf.sprintf "required=%s actual=%s threshold=%s"
      (String.concat "," required) (String.concat "," actual)
      (Z.to_string threshold)
  in
  if expected <> E.is_unit_success compiled.evaluation then
    assert_failure
      (label ^ " Eval_reference got " ^ E.string_of_outcome compiled.evaluation);
  if expected <> compiled.plan.reference_accepted then
    assert_failure (label ^ " Reference got " ^ string_of_bool compiled.plan.reference_accepted);
  compiled

let test_distinct_matrix_and_authorized_pairs _ =
  let zero =
    assert_accepts ~required:[ a28; b28; c28 ] ~actual:[]
      ~threshold:Z.zero true
  in
  assert_equal ~printer:Z.to_string Z.zero zero.plan.reference_count;
  ignore
    (assert_accepts ~required:[ a28; b28; c28 ] ~actual:[]
       ~threshold:Z.one false);
  let one =
    assert_accepts ~required:[ a28; b28; c28 ] ~actual:[ a28 ]
      ~threshold:(Z.of_int 2) false
  in
  assert_equal ~printer:Z.to_string Z.one one.plan.reference_count;
  ignore
    (assert_accepts ~required:[ a28; b28; c28 ] ~actual:[ a28 ]
       ~threshold:Z.one true);
  List.iter
    (fun actual ->
      let pair =
        assert_accepts ~required:[ a28; b28; c28 ] ~actual
          ~threshold:(Z.of_int 2) true
      in
      assert_equal ~printer:Z.to_string (Z.of_int 2)
        pair.plan.reference_count)
    [ [ a28; b28 ]; [ a28; c28 ]; [ b28; a28 ]; [ b28; c28 ];
      [ c28; a28 ]; [ c28; b28 ] ];
  let three =
    assert_accepts ~required:[ a28; b28; c28 ]
      ~actual:[ a28; b28; c28 ] ~threshold:(Z.of_int 3) true
  in
  assert_equal ~printer:Z.to_string (Z.of_int 3) three.plan.reference_count;
  ignore
    (assert_accepts ~required:[ a28; b28; c28 ]
       ~actual:[ a28; b28; c28 ] ~threshold:(Z.of_int 4) false)

let test_duplicate_actual_nonrequired_and_orders _ =
  List.iter
    (fun actual ->
      ignore
        (assert_accepts ~required:[ a28; b28 ] ~actual
           ~threshold:(Z.of_int 2) true))
    [ [ x28; a28; x28; b28 ]; [ b28; x28; a28; b28 ];
      [ a28; a28; b28; b28 ] ];
  let compiled = compile ~required:[ a28; b28 ]
      ~actual:[ x28; a28; x28; b28; b28 ] ~threshold:(Z.of_int 3) () in
  assert_bool "non-required actual and duplicate actual reject"
    (E.is_failure compiled.evaluation);
  assert_equal 5 (List.length compiled.plan.actual_rows);
  assert_equal 2
    (List.length
       (List.filter (fun (row : P.source_row) -> row.duplicate_of <> None)
          compiled.plan.actual_rows))

let test_empty_zero_equality_and_exceed _ =
  ignore (assert_accepts ~required:[] ~actual:[] ~threshold:Z.zero true);
  ignore
    (assert_accepts ~required:[ a28; b28 ] ~actual:[ a28; b28 ]
       ~threshold:(Z.of_int 2) true);
  ignore
    (assert_accepts ~required:[ a28; b28 ] ~actual:[ a28; b28 ]
       ~threshold:(Z.of_int 3) false)

let expect_plan_error label result code =
  match result with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error -> assert_equal ~msg:label code error.P.code

let test_exact_fixture_bounds_and_huge_z _ =
  let limits =
    { P.default_limits with
      max_required_occurrences = Z.of_int 2;
      max_actual_occurrences = Z.of_int 2;
      max_present_occurrences = Z.of_int 2;
      max_threshold = Z.of_int 2;
      max_byte_length = Z.of_int 28 }
  in
  let exact =
    P.make_fixture ~limits ~required:[ pkh a28; pkh b28 ]
      ~actual:[ pkh a28; pkh b28 ] ~threshold:(Z.of_int 2) ()
  in
  (match exact with
  | Error error -> assert_failure (P.format_error error)
  | Ok fixture ->
      match C.compile_fixture fixture with
      | Ok compiled -> assert_bool "exact finite bounds compile" (E.is_unit_success compiled.evaluation)
      | Error error -> assert_failure (C.format_error error));
  expect_plan_error "required occurrence bound"
    (P.make_fixture ~limits ~required:[ pkh a28; pkh b28; pkh c28 ]
       ~actual:[] ~threshold:Z.zero ()) "CLOG-E2708";
  expect_plan_error "actual occurrence bound"
    (P.make_fixture ~limits ~required:[] ~actual:[ pkh a28; pkh b28; pkh c28 ]
       ~threshold:Z.zero ()) "CLOG-E2708";
  expect_plan_error "byte bound"
    (P.make_fixture
       ~limits:{ limits with max_byte_length = Z.one }
       ~required:[ pkh "ab" ] ~actual:[] ~threshold:Z.zero ()) "CLOG-E2703";
  expect_plan_error "huge threshold"
    (P.make_fixture ~limits ~required:[] ~actual:[]
       ~threshold:(Z.of_string "999999999999999999999999999999") ()) "CLOG-E2710";
  let present_too_small =
    fixture
      ~required:[ a28; b28 ] ~actual:[ a28; b28 ] ~threshold:Z.one ()
  in
  let present_too_small =
    { present_too_small with
      P.limits =
        { present_too_small.limits with max_present_occurrences = Z.one } }
  in
  expect_plan_error "derived present bound"
    (C.compile_fixture present_too_small) "CLOG-E2615";
  let code_too_small =
    fixture ~required:[] ~actual:[] ~threshold:Z.zero ()
  in
  let code_too_small =
    { code_too_small with
      P.limits = { code_too_small.limits with max_code_size = Z.one } }
  in
  expect_plan_error "canonical source code bound"
    (P.build code_too_small) "CLOG-E2716"

let test_strict_canonical_encoding _ =
  List.iter
    (fun value ->
      match P.decode_source_atom value with
      | Ok _ -> assert_failure ("malformed atom accepted: " ^ value)
      | Error error -> assert_bool "malformed atom is structured" (error.P.code <> ""))
    [ "pkh_0"; "pkh_AA"; "pkh_gg"; "pkh-00"; "PKH_00"; "pkh_00x1"; "pkh_" ];
  let bytes = String.init 5 (function
    | 0 -> Char.chr 0
    | 1 -> Char.chr 255
    | 2 -> 'p'
    | 3 -> 'k'
    | _ -> '_')
  in
  let raw = pkh bytes in
  match P.encode_source_atom raw with
  | Error error -> assert_failure (P.format_error error)
  | Ok encoded ->
      assert_equal "pkh_00ff706b5f" encoded;
      (match P.decode_source_atom encoded with
      | Ok decoded -> assert_bool "canonical encoding roundtrips" (T.Pub_key_hash.equal raw decoded)
      | Error error -> assert_failure (P.format_error error))

let test_reference_provenance_and_explain _ =
  let compiled = compile ~required:[ a28; a28; b28 ]
      ~actual:[ x28; a28; a28; b28 ] ~threshold:(Z.of_int 2) () in
  let plan = compiled.plan in
  assert_equal (Z.of_int 2) plan.reference_count;
  assert_bool "reference accepts" plan.reference_accepted;
  assert_equal 1 (List.length plan.reference.aggregate_checks);
  let explanation = P.explain plan in
  List.iter
    (fun needle ->
      assert_bool ("explain contains " ^ needle)
        (try
           ignore (Str.search_forward (Str.regexp_string needle) explanation 0);
           true
         with Not_found -> false))
    [ "fc03-required occurrence=0"; "fc03-actual occurrence=0";
      "external-proof"; "source-proof predicate=required_signer";
      "aggregate-check relation=present"; "comparison-check" ]

let test_authoritative_normal_path_and_source_admission _ =
  let fixture = fixture ~required:[ a28; a28; b28 ]
      ~actual:[ a28; b28 ] ~threshold:(Z.of_int 2) () in
  let candidate =
    match P.build fixture with
    | Ok candidate -> candidate
    | Error error -> assert_failure (P.format_error error)
  in
  (match Cabol_cardalog.Syntax.parse ~filename:candidate.filename candidate.source with
  | Error error -> assert_failure (Cabol_cardalog.Syntax.format_error error)
  | Ok syntax ->
      (match Cabol_cardalog.Checked.check_declarative_program syntax with
      | Ok _ -> ()
      | Error error -> assert_failure (Cabol_cardalog.Checked.format_error error)));
  let present_rule =
    List.find_opt
      (fun (rule : Cabol_cardalog.Planner.rule_plan) -> rule.head.predicate = "present")
      candidate.analysis.planner.rules
  in
  (match present_rule with
  | Some rule ->
      assert_equal [ (1, "tx_signatory"); (0, "required_signer") ]
        (List.map
           (fun (goal : Cabol_cardalog.Planner.scheduled_goal) ->
             goal.source_index, goal.goal.atom.predicate)
           rule.goals)
  | None -> assert_failure "normal path did not plan present rule");
  let catalog =
    List.find_opt
      (fun (catalog : Cabol_cardalog.Fact_catalog.predicate_catalog) ->
        catalog.predicate = "required_signer")
      candidate.analysis.planner.catalog.predicates
  in
  (match catalog with
  | Some catalog ->
      assert_equal (Z.of_int 3) catalog.source_occurrence_count;
      assert_equal (Z.of_int 2) catalog.admitted_count;
      assert_equal 1 (List.length catalog.deduplications)
  | None -> assert_failure "required_signer catalog missing");
  assert_equal 2 (List.length candidate.analysis.signatories.rows);
  assert_equal 0 (List.length candidate.analysis.signatories.duplicates)

let test_residual_builtins_and_changed_rows _ =
  let accepted = compile ~required:[ a28; b28 ] ~actual:[ a28; b28 ]
      ~threshold:(Z.of_int 2) () in
  let rejected = compile ~required:[ a28; b28 ] ~actual:[ a28; c28 ]
      ~threshold:(Z.of_int 2) () in
  let text =
    match accepted.outcome.artifacts with
    | Some artifacts -> String.lowercase_ascii artifacts.uplc_text
    | None -> assert_failure "accepted fixture lacks artifacts"
  in
  List.iter
    (fun needle ->
      assert_bool ("UPLC contains " ^ needle)
        (try
           ignore (Str.search_forward (Str.regexp_string needle) text 0);
           true
         with Not_found -> false))
    [ "equalsbytestring"; "nulllist"; "headlist"; "taillist";
      "addinteger"; "lessthanequalsinteger"; "unit"; "error" ];
  assert_bool "same-shaped changed raw rows change Eval_reference"
    (E.is_unit_success accepted.evaluation <> E.is_unit_success rejected.evaluation)

let test_candidate_forgery_rejected_before_lowering _ =
  let fixture = fixture ~required:[ a28; b28 ] ~actual:[ a28; b28 ] () in
  let candidate =
    match P.build fixture with
    | Ok candidate -> candidate
    | Error error -> assert_failure (P.format_error error)
  in
  let forged_source = { candidate with P.source = "forged" } in
  let reject label forged =
    match P.validate ~fixture forged with
    | Ok () -> assert_failure (label ^ " was accepted")
    | Error error -> assert_equal ~msg:label "CLOG-E2717" error.P.code
  in
  reject "forged source" forged_source;
  reject "missing bounds" { candidate with P.bounds = [] };
  reject "reordered bounds" { candidate with P.bounds = List.rev candidate.bounds };
  reject "missing raw actual rows" { candidate with P.actual_rows = [] };
  reject "forged count evidence" { candidate with P.reference_count = Z.zero };
  reject "forged retained fixture threshold"
    { candidate with
      P.fixture = { candidate.fixture with threshold = Z.zero } };
  let forged_actual_raw =
    match candidate.actual_rows with
    | row :: rest ->
        { candidate with
          P.actual_rows = { row with raw = pkh "forged" } :: rest }
    | [] -> candidate
  in
  reject "forged raw actual row" forged_actual_raw;
  let forged_span =
    match candidate.required_rows with
    | row :: rest ->
        { candidate with
          P.required_rows = List.rev ({ row with span = row.span } :: rest) }
    | [] -> candidate
  in
  reject "reordered source rows" forged_span;
  let forged_rules =
    let planner = candidate.analysis.planner in
    { candidate with
      P.analysis =
        { candidate.analysis with
          planner = { planner with rules = List.rev planner.rules } } }
  in
  reject "reordered authoritative rules" forged_rules;
  let forged_goal_order =
    let planner = candidate.analysis.planner in
    let rules =
      List.map
        (fun (rule : Cabol_cardalog.Planner.rule_plan) ->
          if List.length rule.goals > 1 then
            { rule with goals = List.rev rule.goals }
          else rule)
        planner.rules
    in
    { candidate with
      P.analysis =
        { candidate.analysis with planner = { planner with rules } } }
  in
  reject "reordered authoritative goals" forged_goal_order;
  let forged_rule_span =
    let planner = candidate.analysis.planner in
    let rules =
      match planner.rules with
      | rule :: rest ->
          let end_pos = rule.span.end_pos in
          { rule with
            span =
              { rule.span with
                end_pos = { end_pos with column = end_pos.column + 1 } } }
          :: rest
      | [] -> []
    in
    { candidate with
      P.analysis =
        { candidate.analysis with planner = { planner with rules } } }
  in
  reject "forged rule span" forged_rule_span;
  let forged_types =
    let checked_program =
      List.map
        (fun (statement : Cabol_cardalog.Checked.statement) ->
          match statement.form with
          | Cabol_cardalog.Checked.Predicate declaration
            when declaration.name = "required_signer" ->
              { statement with
                form = Cabol_cardalog.Checked.Predicate
                    { declaration with multiplicity = Cabol_cardalog.Checked.Bag } }
          | _ -> statement)
        candidate.analysis.checked_program
    in
    { candidate with
      P.analysis = { candidate.analysis with checked_program } }
  in
  reject "forged declaration multiplicity" forged_types;
  let forged_mode =
    let checked_program =
      List.map
        (fun (statement : Cabol_cardalog.Checked.statement) ->
          match statement.form with
          | Cabol_cardalog.Checked.Predicate declaration
            when declaration.name = "required_signer" ->
              let arguments =
                List.map
                  (fun (argument : Cabol_cardalog.Checked.declaration_argument) ->
                    { argument with mode = Cabol_cardalog.Checked.Out })
                  declaration.arguments
              in
              { statement with
                form = Cabol_cardalog.Checked.Predicate
                    { declaration with arguments } }
          | _ -> statement)
        candidate.analysis.checked_program
    in
    { candidate with
      P.analysis = { candidate.analysis with checked_program } }
  in
  reject "forged declaration mode" forged_mode;
  let forged_threshold_evidence =
    let planner = candidate.analysis.planner in
    let rules =
      List.map
        (fun (rule : Cabol_cardalog.Planner.rule_plan) ->
          let goals =
            List.map
              (fun (goal : Cabol_cardalog.Planner.scheduled_goal) ->
                match goal.comparison_evidence with
                | None -> goal
                | Some evidence ->
                    { goal with
                      comparison_evidence =
                        Some
                          { evidence with
                            right_type = Cabol_cardalog.Checked.String } })
              rule.goals
          in
          { rule with goals })
        planner.rules
    in
    { candidate with
      P.analysis =
        { candidate.analysis with planner = { planner with rules } } }
  in
  reject "forged threshold comparison evidence" forged_threshold_evidence;
  (match C.compile ~fixture forged_source with
  | Ok _ -> assert_failure "forged source was lowered"
  | Error error -> assert_equal "CLOG-E2717" error.P.code);
  (match P.validate ~fixture candidate with
  | Ok () -> ()
  | Error error -> assert_failure (P.format_error error))

let test_binary_strict_encoding _ =
  let bytes =
    String.init 4
      (function 0 -> Char.chr 0 | 1 -> Char.chr 255 | _ -> 'x')
  in
  let raw = pkh bytes in
  match P.encode_source_atom raw, P.decode_source_atom "pkh_00ff7878" with
  | Ok encoded, Ok decoded ->
      assert_equal "pkh_00ff7878" encoded;
      assert_bool "binary decode is exact" (T.Pub_key_hash.equal raw decoded);
      (* The codec roundtrip above keeps the 4-byte binary spelling;
         the compile below uses 28-byte keys carrying NUL/0xFF bytes so
         the bridge emits validated spellings. *)
      let compiled =
        compile ~required:[ bin28; z28 ]
          ~actual:[ nreq28; bin28; bin28 ] ~threshold:Z.one ()
      in
      assert_equal ~printer:Z.to_string Z.one compiled.plan.reference_count;
      assert_bool "raw NUL/non-UTF8 key matches in residual UPLC"
        (E.is_unit_success compiled.evaluation)
  | Error error, _ | _, Error error -> assert_failure (P.format_error error)

let test_deterministic_artifacts _ =
  let first = compile ~required:[ a28; b28 ] ~actual:[ b28; a28 ] () in
  let second = compile ~required:[ a28; b28 ] ~actual:[ b28; a28 ] () in
  let first_artifacts =
    match first.outcome.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "first deterministic compile has no artifacts"
  in
  let second_artifacts =
    match second.outcome.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "second deterministic compile has no artifacts"
  in
  assert_equal first_artifacts.uplc_text second_artifacts.uplc_text;
  assert_equal first_artifacts.build_fingerprint second_artifacts.build_fingerprint;
  assert_equal first.program second.program;
  assert_equal first.input second.input

(* FAM-2: the one raw-spelling pin. One-byte keys are not validated
   key spellings, so the bridge source refuses at check with
   CLOG-E2013 on both the plan and the CPS path. Every other test in
   this suite uses 28-byte keys and asserts behaviour. *)
let test_raw_spelling_refused _ =
  let check label result code =
    match result with
    | Ok _ -> assert_failure (label ^ " built despite the raw key spelling")
    | Error error -> assert_equal ~msg:label code error.P.code
  in
  let raw_fixture =
    match P.make_fixture ~required:[ pkh "a" ] ~actual:[ pkh "a" ]
            ~threshold:Z.one () with
    | Ok fixture -> fixture
    | Error error -> assert_failure (P.format_error error)
  in
  check "raw spelling plan build" (P.build raw_fixture) "CLOG-E2013";
  check "raw spelling fixture compile" (C.compile_fixture raw_fixture)
    "CLOG-E2013"

let suite =
  "fc03_fixture"
  >::: [ "minimal accept" >:: test_minimal_accept;
         "reject and duplicate Set" >:: test_reject_and_duplicate_set;
         "binary strict encoding" >:: test_binary_strict_encoding;
         "deterministic artifacts" >:: test_deterministic_artifacts;
         "distinct matrix and authorized pairs" >:: test_distinct_matrix_and_authorized_pairs;
         "duplicate actual and order" >:: test_duplicate_actual_nonrequired_and_orders;
         "empty zero equality exceed" >:: test_empty_zero_equality_and_exceed;
         "exact bounds and huge Z" >:: test_exact_fixture_bounds_and_huge_z;
         "strict canonical corpus" >:: test_strict_canonical_encoding;
         "authoritative normal path" >:: test_authoritative_normal_path_and_source_admission;
         "raw spelling refused" >:: test_raw_spelling_refused;
         "reference provenance" >:: test_reference_provenance_and_explain;
         "residual builtins and changed rows" >:: test_residual_builtins_and_changed_rows;
         "candidate forgery" >:: test_candidate_forgery_rejected_before_lowering ]

let () = run_test_tt_main suite
