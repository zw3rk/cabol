open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module F = Cabol_cardalog.Fact_catalog

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."
let redeemer_decl = "pred tx_redeemer_int(integer::out) is semidet."
let source = signatory_decl ^ "\n" ^ redeemer_decl

let bounds ?(extra = []) ?(include_redeemer = true) maximum =
  let redeemer_bounds =
    if include_redeemer then
      [ { P.predicate = "tx_redeemer_int"; maximum = Z.of_int maximum } ]
    else []
  in
  { P.predicate = "tx_signatory"; maximum = Z.of_int maximum }
  :: redeemer_bounds @ extra

let analyze ?redeemer_int ?(include_redeemer = true) ?(maximum = 3)
    ?(extra_bounds = []) text =
  match
    R.analyze_source ~filename:"c6a-redeemer.clog"
      ~bounds:(bounds ~include_redeemer ~extra:extra_bounds maximum) ?redeemer_int text
  with
  | Ok analysis -> analysis
  | Error error -> assert_failure (R.format_error error)

let expect_error ?redeemer_int ?(include_redeemer = true) ?(maximum = 3)
    ?(extra_bounds = []) text code =
  match
    R.analyze_source ~filename:"c6a-redeemer.clog"
      ~bounds:(bounds ~include_redeemer ~extra:extra_bounds maximum) ?redeemer_int text
  with
  | Ok _ -> assert_failure ("accepted source: " ^ text)
  | Error error ->
      assert_equal code error.R.code;
      assert_equal "c6a-redeemer.clog" error.R.span.S.start_pos.S.filename;
      error

let checked_program text =
  match S.parse ~filename:"c6a-redeemer.clog" text with
  | Error error -> assert_failure (S.format_error error)
  | Ok syntax_program -> (
      match C.check_declarative_program syntax_program with
      | Ok checked -> checked
      | Error error -> assert_failure (C.format_error error))

let redeemer_checked_declaration text =
  match checked_program text with
  | [ { C.form = C.Predicate declaration; _ } ] -> declaration
  | _ -> assert_failure "expected one checked redeemer declaration"

let redeemer_row (analysis : R.t) =
  match analysis.R.redeemer_int.R.rows with
  | [ row ] -> row
  | _ -> assert_failure "expected exactly one redeemer row"

let redeemer_plan (analysis : R.t) =
  match
    List.find_opt
      (fun (predicate : P.predicate_plan) ->
        predicate.P.name = "tx_redeemer_int")
      analysis.R.planner.P.predicates
  with
  | Some plan -> plan
  | None -> assert_failure "missing redeemer planner predicate"

let assert_contains label text fragment =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string fragment) text 0);
       true
     with Not_found -> false)

let assert_rejected label result =
  match result with
  | Ok () -> assert_failure (label ^ " was accepted")
  | Error _ -> ()

let validate analysis =
  match R.validate_external_tables analysis with
  | Ok () -> ()
  | Error error -> assert_failure (R.format_error error)

let test_parse_checked_and_planner_identity _ =
  let parsed =
    match S.parse ~filename:"c6a-redeemer.clog" source with
    | Ok program -> program
    | Error error -> assert_failure (S.format_error error)
  in
  let pretty = S.pretty parsed in
  assert_equal source pretty;
  (match S.parse ~filename:"c6a-redeemer.clog" pretty with
  | Ok reparsed -> assert_equal parsed reparsed
  | Error error -> assert_failure (S.format_error error));
  assert_contains "pretty retains exact redeemer spelling" pretty redeemer_decl;
  let declaration = redeemer_checked_declaration redeemer_decl in
  assert_equal "tx_redeemer_int" declaration.C.name;
  assert_equal [ C.Integer ]
    (List.map (fun (argument : C.declaration_argument) -> argument.C.typ)
       declaration.C.arguments);
  assert_equal [ C.Out ]
    (List.map (fun (argument : C.declaration_argument) -> argument.C.mode)
       declaration.C.arguments);
  assert_equal C.Semidet declaration.C.determinism;
  assert_equal C.Set declaration.C.multiplicity;
  let analysis = analyze source in
  let plan = redeemer_plan analysis in
  assert_equal "tx_redeemer_int" plan.P.name;
  assert_equal C.Semidet plan.P.determinism;
  assert_equal C.Set plan.P.multiplicity;
  assert_equal Z.zero plan.P.source_occurrence_count;
  assert_equal Z.zero plan.P.admitted_count;
  assert_equal analysis.R.redeemer_int.R.finite_bound plan.P.finite_bound

let test_fixture_rows_are_typed_external_and_deterministic _ =
  List.iter
    (fun value ->
      let analysis = analyze ~redeemer_int:(Z.of_int value) source in
      let row = redeemer_row analysis in
      let plan = redeemer_plan analysis in
      assert_equal Z.zero plan.P.source_occurrence_count;
      assert_equal Z.zero plan.P.admitted_count;
      assert_equal (Z.of_int 1) analysis.R.redeemer_int.R.source_occurrence_count;
      assert_equal (Z.of_int 1) analysis.R.redeemer_int.R.admitted_count;
      assert_equal Z.zero row.R.origin.R.fixture_index;
      assert_equal R.Tx_redeemer_int row.R.origin.R.relation;
      assert_equal [ F.Integer (Z.of_int value) ] row.R.values;
      assert_equal row.R.values row.R.origin.R.fixture_values;
      assert_equal
        (Printf.sprintf "external:tx_redeemer_int:index=0:tuple=(integer(%d))" value)
        row.R.id;
      let rebuilt = analyze ~redeemer_int:(Z.of_int value) source in
      assert_equal analysis.R.redeemer_int rebuilt.R.redeemer_int;
      validate analysis)
    [ 0; 1 ]

let test_empty_and_fixture_declaration_policy _ =
  let empty = analyze ~include_redeemer:false signatory_decl in
  assert_equal Z.zero empty.R.redeemer_int.R.finite_bound;
  assert_equal Z.zero empty.R.redeemer_int.R.source_occurrence_count;
  assert_equal [] empty.R.redeemer_int.R.rows;
  assert_equal [] empty.R.redeemer_int.R.duplicates;
  let declared_empty = analyze ~maximum:4 source in
  assert_equal (Z.of_int 4) declared_empty.R.redeemer_int.R.finite_bound;
  assert_equal [] declared_empty.R.redeemer_int.R.rows;
  let error =
    expect_error ~include_redeemer:false ~redeemer_int:Z.one signatory_decl
      "CLOG-E2546"
  in
  assert_contains "fixture absence names declaration requirement" error.R.message
    "tx_redeemer_int"

let test_declaration_validation_and_reserved_definitions _ =
  let cases =
    [ ("pred tx_redeemer_int() is semidet.", "CLOG-E2540");
      ("pred tx_redeemer_int(string::out) is semidet.", "CLOG-E2541");
      ("pred tx_redeemer_int(integer::in) is semidet.", "CLOG-E2542");
      ("pred tx_redeemer_int(integer::out) is det.", "CLOG-E2543");
      ("pred tx_redeemer_int(integer::out) is nondet.", "CLOG-E2543");
      ("pred tx_redeemer_int(integer::out) is multi.", "CLOG-E2543");
      ("pred tx_redeemer_int(integer::out) is semidet bag.", "CLOG-E2544") ]
  in
  List.iter
    (fun (declaration, code) ->
      let error = expect_error (signatory_decl ^ "\n" ^ declaration) code in
      assert_equal 2 error.R.span.S.start_pos.S.line;
      assert_bool "validation error identifies a source column"
        (error.R.span.S.start_pos.S.column > 0))
    cases;
  let wrong_case =
    expect_error
      (signatory_decl ^ "\npred Tx_redeemer_int(integer::out) is semidet.")
      "CLOG-E2100"
  in
  assert_bool "wrong-case error is located" (wrong_case.R.span.S.start_pos.S.column > 0);
  let fact_error =
    expect_error
      (source ^ "\ntx_redeemer_int(7).") "CLOG-E2508"
  in
  assert_contains "reserved fact error" fact_error.R.message "source Fact";
  let rule_error =
    expect_error
      (source ^ "\npred helper(integer::out) is nondet.\n"
       ^ "tx_redeemer_int(A) :- helper(A).") "CLOG-E2508"
  in
  assert_contains "reserved rule head error" rule_error.R.message "source Rule head"

let test_bound_zero_and_unknown_integer _ =
  ignore (expect_error ~maximum:0 ~redeemer_int:Z.one source "CLOG-E2511");
  let analysis = analyze ~maximum:1 ~redeemer_int:(Z.of_int 7) source in
  let row = redeemer_row analysis in
  assert_equal [ F.Integer (Z.of_int 7) ] row.R.values;
  validate analysis

let test_forged_typed_table_fails_closed _ =
  let analysis = analyze ~maximum:2 ~redeemer_int:Z.zero source in
  let row = redeemer_row analysis in
  let expect_forged label table =
    assert_rejected label (R.validate_external_tables { analysis with R.redeemer_int = table })
  in
  expect_forged "forged value"
    { analysis.R.redeemer_int with
      R.rows = [ { row with R.values = [ F.Integer (Z.of_int 8) ] } ] };
  expect_forged "forged origin relation"
    { analysis.R.redeemer_int with
      R.rows = [ { row with R.origin = { row.R.origin with R.relation = R.Tx_output } } ] };
  expect_forged "forged origin tuple"
    { analysis.R.redeemer_int with
      R.rows =
        [ { row with
            R.origin =
              { row.R.origin with R.fixture_values = [ F.Integer Z.one ] } } ] };
  expect_forged "forged origin index"
    { analysis.R.redeemer_int with
      R.rows =
        [ { row with
            R.origin = { row.R.origin with R.fixture_index = Z.one } } ] };
  expect_forged "forged row id"
    { analysis.R.redeemer_int with R.rows = [ { row with R.id = "forged" } ] };
  expect_forged "forged table kind"
    { analysis.R.redeemer_int with R.kind = R.Tx_output };
  expect_forged "forged table bound"
    { analysis.R.redeemer_int with R.finite_bound = Z.of_int 99 };
  expect_forged "forged table source occurrence count"
    { analysis.R.redeemer_int with R.source_occurrence_count = Z.zero };
  expect_forged "forged table count"
    { analysis.R.redeemer_int with R.admitted_count = Z.zero };
  expect_forged "forged duplicate origin"
    { analysis.R.redeemer_int with
      R.duplicates =
        [ { R.origin = { row.R.origin with R.fixture_index = Z.one };
            retained_row_id = row.R.id } ] }

let test_reference_executor_external_typed_witness _ =
  let selected_source =
    source ^ "\npred selected(integer::out) is semidet.\n"
    ^ "selected(A) :- tx_redeemer_int(A)."
  in
  let result =
    match
      E.execute (analyze ~maximum:2 ~redeemer_int:(Z.of_int 7)
                   ~extra_bounds:[ { P.predicate = "selected"; maximum = Z.of_int 2 } ]
                   selected_source)
    with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  match E.lookup_by_inputs result ~predicate:"selected" ~inputs:[] with
  | Error error -> assert_failure (E.format_error error)
  | Ok [ { E.proof = E.Rule_application { goals = [ goal ]; _ }; _ } ] -> (
      match goal.E.proof with
      | E.External_typed { relation; row_id; fixture_index } ->
          assert_equal "tx_redeemer_int" relation;
          assert_equal Z.zero fixture_index;
          assert_equal (redeemer_row result.E.cardano_analysis).R.id row_id
      | E.Source_fact _ | E.External_signatory _ | E.Negative_absence _
      | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
          assert_failure "redeemer proof was not generic External_typed")
  | Ok _ -> assert_failure "expected one selected rule witness"

let test_explain_provenance_and_limitations _ =
  let analysis = analyze ~redeemer_int:(Z.of_int 7) source in
  let explanation = R.explain analysis in
  let row = redeemer_row analysis in
  assert_contains "explain names redeemer fixture row" explanation
    "external ledger-origin fixture row relation=tx_redeemer_int";
  assert_contains "explain names row identity" explanation row.R.id;
  assert_contains "explain names fixture index" explanation "fixture_index=0";
  assert_contains "explain records supported identity" explanation
    "tx_redeemer_int_fixture_row_identity=Supported";
  assert_contains "explain defers ScriptContext decoding" explanation
    "ScriptContext decoding Deferred";
  assert_contains "explain defers lowering" explanation
    "residual/UPLC lowering Deferred"

let suite =
  "redeemer-relation"
  >::: [ "parse checked planner identity" >:: test_parse_checked_and_planner_identity;
         "fixture rows" >:: test_fixture_rows_are_typed_external_and_deterministic;
         "empty and fixture policy" >:: test_empty_and_fixture_declaration_policy;
         "declaration validation" >:: test_declaration_validation_and_reserved_definitions;
         "bound and unknown integer" >:: test_bound_zero_and_unknown_integer;
         "forged typed table" >:: test_forged_typed_table_fails_closed;
         "reference external typed witness" >:: test_reference_executor_external_typed_witness;
         "explain provenance limitations" >:: test_explain_provenance_and_limitations ]

let () = run_test_tt_main suite
