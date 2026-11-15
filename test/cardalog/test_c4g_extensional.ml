open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."
let validity_decl = "pred tx_validity_lower(integer::out) is semidet."
let output_decl = "pred tx_output(payment_key_hash::out, integer::out) is nondet."

let pkh value = T.Pub_key_hash.of_string value

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let all_source = String.concat "\n" [ signatory_decl; validity_decl; output_decl ]

let bounds names maximum =
  List.map (fun predicate -> { P.predicate; maximum = Z.of_int maximum }) names

let all_bounds ?(maximum = 4) extra =
  bounds ([ "tx_signatory"; "tx_validity_lower"; "tx_output" ] @ extra) maximum

let analyze ?(bounds = all_bounds []) ?validity_lower ?outputs source =
  match
    R.analyze_source ~filename:"c4g.clog" ~bounds ?validity_lower ?outputs source
  with
  | Ok analysis -> analysis
  | Error error -> assert_failure (R.format_error error)

let expect_error ?(bounds = all_bounds []) ?validity_lower ?outputs source code =
  match
    R.analyze_source ~filename:"c4g.clog" ~bounds ?validity_lower ?outputs source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal ~printer:(fun value -> value) code error.R.code;
      error

let expect_execute_error analysis code =
  match E.execute analysis with
  | Ok _ -> assert_failure "forged analysis was accepted"
  | Error error -> assert_equal code error.E.code

let checked_program source =
  match S.parse ~filename:"c4g.clog" source with
  | Error error -> assert_failure (S.format_error error)
  | Ok syntax -> (
      match C.check_declarative_program syntax with
      | Ok checked -> checked
      | Error error -> assert_failure (C.format_error error))

let typed_values relation =
  List.map (fun (row : R.typed_external_row) -> row.R.values) relation.R.rows

let indexes relation =
  List.map
    (fun (row : R.typed_external_row) -> row.R.origin.R.fixture_index)
    relation.R.rows

let duplicate_indexes relation =
  List.map
    (fun (row : R.typed_external_duplicate) -> row.R.origin.R.fixture_index)
    relation.R.duplicates

let test_canonical_parse_check_plan _ =
  let source = all_source in
  let parsed =
    match S.parse ~filename:"c4g.clog" source with
    | Ok parsed -> parsed
    | Error error -> assert_failure (S.format_error error)
  in
  assert_equal 3 (List.length parsed);
  let checked = checked_program source in
  let registry =
    match R.validate_registry checked with
    | Ok registry -> registry
    | Error error -> assert_failure (R.format_error error)
  in
  assert_equal R.Tx_signatory registry.R.signatory.R.kind;
  assert_bool "validity declaration is registered"
    (Option.is_some registry.R.validity_lower);
  assert_bool "output declaration is registered" (Option.is_some registry.R.output);
  let analysis = analyze source in
  List.iter
    (fun name ->
      assert_bool ("planner has " ^ name)
        (List.exists
           (fun (predicate : P.predicate_plan) -> predicate.P.name = name)
           analysis.R.planner.P.predicates))
    [ "tx_signatory"; "tx_validity_lower"; "tx_output" ]

let test_reserved_signature_matrix _ =
  let cases =
    [ ("pred tx_validity_lower() is semidet.", "CLOG-E2520");
      ( "pred tx_validity_lower(string::out) is semidet.",
        "CLOG-E2521" );
      ("pred tx_validity_lower(integer::in) is semidet.", "CLOG-E2522");
      ("pred tx_validity_lower(integer::out) is det.", "CLOG-E2523");
      ("pred tx_validity_lower(integer::out) is nondet.", "CLOG-E2523");
      ("pred tx_validity_lower(integer::out) is multi.", "CLOG-E2523");
      ( "pred tx_validity_lower(integer::out) is semidet bag.",
        "CLOG-E2524" );
      ( "pred tx_output(payment_key_hash::out) is nondet.",
        "CLOG-E2530" );
      ( "pred tx_output(integer::out, integer::out) is nondet.",
        "CLOG-E2531" );
      ( "pred tx_output(payment_key_hash::out, string::out) is nondet.",
        "CLOG-E2531" );
      ( "pred tx_output(payment_key_hash::in, integer::out) is nondet.",
        "CLOG-E2532" );
      ( "pred tx_output(payment_key_hash::out, integer::in) is nondet.",
        "CLOG-E2532" );
      ( "pred tx_output(payment_key_hash::out, integer::out) is det.",
        "CLOG-E2533" );
      ( "pred tx_output(payment_key_hash::out, integer::out) is semidet.",
        "CLOG-E2533" );
      ( "pred tx_output(payment_key_hash::out, integer::out) is multi.",
        "CLOG-E2533" );
      ( "pred tx_output(payment_key_hash::out, integer::out) is nondet bag.",
        "CLOG-E2534" ) ]
  in
  List.iter
    (fun (declaration, code) ->
      let source = signatory_decl ^ "\n" ^ declaration in
      let error = expect_error source code in
      assert_equal "c4g.clog" error.R.span.S.start_pos.S.filename;
      assert_equal 2 error.R.span.S.start_pos.S.line;
      assert_bool "reserved signature error identifies a source column"
        (error.R.span.S.start_pos.S.column > 0))
    cases

let test_bag_and_duplicate_and_reserved_definitions _ =
  let duplicate = signatory_decl ^ "\n" ^ validity_decl ^ "\n" ^ validity_decl in
  let duplicate_error = expect_error duplicate "CLOG-E2100" in
  assert_equal 3 duplicate_error.R.span.S.start_pos.S.line;
  let checked = checked_program all_source in
  let validity =
    match List.find_opt
            (fun (statement : C.statement) ->
              match statement.C.form with
              | C.Predicate declaration -> declaration.C.name = "tx_validity_lower"
              | C.Fact _ | C.Rule _ | C.Query _ -> false)
            checked with
    | Some statement -> statement
    | None -> assert_failure "missing validity declaration"
  in
  (match R.validate_registry (checked @ [ validity ]) with
  | Ok _ -> assert_failure "duplicate checked typed declaration accepted"
  | Error error -> assert_equal "CLOG-E2525" error.R.code);
  List.iter
    (fun definition ->
      ignore
        (expect_error (all_source ^ "\n" ^ definition) "CLOG-E2508"))
    [ "tx_validity_lower(1).";
      "tx_output(P, Amount) :- helper(P, Amount)." ]

let test_near_miss_and_absent_fixture_policy _ =
  let near_miss =
    signatory_decl ^ "\npred tx_outputx(integer::out) is nondet."
  in
  let near =
    analyze ~bounds:(bounds [ "tx_signatory"; "tx_outputx" ] 3) near_miss
  in
  assert_equal 1 (List.length near.R.reserved_relations);
  let validity_error =
    expect_error ~bounds:(bounds [ "tx_signatory" ] 1)
      ~validity_lower:Z.zero signatory_decl "CLOG-E2512"
  in
  assert_contains "validity absence is named" validity_error.R.message
    "tx_validity_lower";
  let output_error =
    expect_error ~bounds:(bounds [ "tx_signatory" ] 1) ~outputs:[] signatory_decl
      "CLOG-E2512"
  in
  assert_contains "output absence is named" output_error.R.message "tx_output"

let test_typed_materialization_ledger_row_identity _ =
  (* L97 (user decision 2026-11-14, "every output counts"): tx_output admits
     one row per fixture occurrence — ledger row identity includes the output
     index, so the repeated (aa, huge) tuple yields two distinct rows (indexes
     0 and 3) and no duplicate provenance. The row ID carries the fixture
     index, so per-index rows stay collision-safe. *)
  let huge_positive = Z.of_string "999999999999999999999999999999999999999" in
  let huge_negative = Z.neg huge_positive in
  let analysis =
    analyze ~validity_lower:huge_negative
      ~outputs:[ (pkh "aa", huge_positive); (pkh "aa", Z.one); (pkh "bb", huge_positive);
                 (pkh "aa", huge_positive) ] all_source
  in
  let validity = analysis.R.validity_lower in
  assert_equal [ [ F.Integer huge_negative ] ] (typed_values validity);
  assert_equal Z.one validity.R.source_occurrence_count;
  assert_equal Z.one validity.R.admitted_count;
  let outputs = analysis.R.outputs in
  assert_equal [ Z.zero; Z.one; Z.of_int 2; Z.of_int 3 ] (indexes outputs);
  assert_equal [] (duplicate_indexes outputs);
  assert_equal [] outputs.R.duplicates;
  assert_equal (Z.of_int 4) outputs.R.source_occurrence_count;
  assert_equal (Z.of_int 4) outputs.R.admitted_count;
  assert_equal
    [ [ F.Named { type_name = "payment_key_hash"; atom = "aa" }; F.Integer huge_positive ];
      [ F.Named { type_name = "payment_key_hash"; atom = "aa" }; F.Integer Z.one ];
      [ F.Named { type_name = "payment_key_hash"; atom = "bb" }; F.Integer huge_positive ];
      [ F.Named { type_name = "payment_key_hash"; atom = "aa" }; F.Integer huge_positive ] ]
    (typed_values outputs);
  assert_bool "per-index row ID is collision-safe"
    (List.length (List.sort_uniq String.compare
                    (List.map (fun (row : R.typed_external_row) -> row.R.id)
                       outputs.R.rows)) = 4)

let test_raw_bound_and_empty_tables _ =
  (* L97: the repeated (aa, 1) output is admitted as its own per-index row
     (index 1), so all three occurrences are rows and no duplicate provenance
     is recorded; the bound still counts every raw occurrence. *)
  let equality =
    analyze ~bounds:(all_bounds ~maximum:3 [])
      ~outputs:[ (pkh "aa", Z.one); (pkh "aa", Z.one); (pkh "bb", Z.one) ] all_source
  in
  assert_equal (Z.of_int 3) equality.R.outputs.R.finite_bound;
  assert_equal [ Z.zero; Z.one; Z.of_int 2 ] (indexes equality.R.outputs);
  assert_equal [] (duplicate_indexes equality.R.outputs);
  assert_equal (Z.of_int 3) equality.R.outputs.R.admitted_count;
  let overflow_source = all_source in
  let overflow =
    expect_error ~bounds:(all_bounds ~maximum:2 [])
      ~outputs:[ (pkh "aa", Z.one); (pkh "aa", Z.one); (pkh "bb", Z.one) ]
      overflow_source "CLOG-E2511"
  in
  assert_contains "raw duplicate consumes the bound" overflow.R.message "index 2";
  let empty = analyze all_source in
  assert_equal [] empty.R.validity_lower.R.rows;
  assert_equal [] empty.R.outputs.R.rows;
  assert_equal (Z.of_int 4) empty.R.outputs.R.finite_bound

let test_reference_lookup_and_typed_proof _ =
  let source =
    all_source
    ^ "\npred copied(payment_key_hash::out, integer::out) is nondet.\n"
    ^ "copied(P, Amount) :- tx_output(P, Amount).\n"
    ^ "pred lower_copy(integer::out) is semidet.\n"
    ^ "lower_copy(Lower) :- tx_validity_lower(Lower)."
  in
  let analysis =
    analyze ~bounds:(all_bounds [ "copied"; "lower_copy" ])
      ~validity_lower:(Z.of_string "-12345678901234567890")
      ~outputs:[ (pkh "aa", Z.of_string "98765432109876543210");
                 (pkh "bb", Z.neg (Z.of_string "7")) ] source
  in
  let result =
    match E.execute analysis with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  let output_rows =
    match E.lookup_by_inputs result ~predicate:"tx_output" ~inputs:[] with
    | Ok rows -> rows
    | Error error -> assert_failure (E.format_error error)
  in
  assert_equal 2 (List.length output_rows);
  assert_equal
    [ F.Named { type_name = "payment_key_hash"; atom = "aa" };
      F.Integer (Z.of_string "98765432109876543210") ]
    (List.hd output_rows).E.values;
  let copied =
    match List.find_opt
            (fun (relation : E.relation) -> relation.E.declaration.C.name = "copied")
            result.E.relations with
    | Some relation -> relation
    | None -> assert_failure "missing copied relation"
  in
  List.iter
    (fun (row : E.row) ->
      match row.E.proof with
      | E.Rule_application { goals = [ goal ]; _ } ->
          (match goal.E.proof with
          | E.External_typed { relation; fixture_index; _ } ->
              assert_equal "tx_output" relation;
              assert_bool "typed fixture index is retained" (Z.geq fixture_index Z.zero)
          | E.Source_fact _ | E.External_signatory _ | E.Negative_absence _
          | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
              assert_failure "typed consumer lost external provenance")
      | E.Source_fact _ | E.External_signatory _ | E.External_typed _
      | E.Negative_absence _ | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
          assert_failure "copied row is not a one-goal rule derivation")
    copied.E.rows;
  let lower =
    match List.find_opt
            (fun (relation : E.relation) ->
              relation.E.declaration.C.name = "lower_copy")
            result.E.relations with
    | Some relation -> relation
    | None -> assert_failure "missing lower_copy relation"
  in
  assert_equal [ F.Integer (Z.of_string "-12345678901234567890") ]
    (match lower.E.rows with [ row ] -> row.E.values | _ -> []);
  (match lower.E.rows with
  | [ { E.proof = E.Rule_application { goals = [ goal ]; _ }; _ } ] ->
      (match goal.E.proof with
      | E.External_typed { relation; fixture_index; _ } ->
          assert_equal "tx_validity_lower" relation;
          assert_equal ~printer:Z.to_string Z.zero fixture_index
      | E.Source_fact _ | E.External_signatory _ | E.Negative_absence _
      | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
          assert_failure "validity consumer lost external provenance")
  | _ -> assert_failure "validity consumer is not a one-goal derivation")

let test_forged_typed_rows_fail_closed _ =
  let analysis =
    analyze ~outputs:[ (pkh "aa", Z.of_string "12345678901234567890") ] all_source
  in
  let row =
    match analysis.R.outputs.R.rows with
    | [ row ] -> row
    | _ -> assert_failure "missing output row"
  in
  let wrong_type =
    { row with R.values = [ F.String "forged"; F.Integer Z.one ] }
  in
  expect_execute_error
    { analysis with R.outputs = { analysis.R.outputs with R.rows = [ wrong_type ] } }
    "CLOG-E2610";
  let wrong_origin =
    { row with R.origin = { row.R.origin with R.fixture_index = Z.one } }
  in
  expect_execute_error
    { analysis with R.outputs = { analysis.R.outputs with R.rows = [ wrong_origin ] } }
    "CLOG-E2619";
  expect_execute_error
    { analysis with R.outputs = { analysis.R.outputs with R.finite_bound = Z.of_int 99 } }
    "CLOG-E2619";
  let undeclared =
    analyze ~bounds:(bounds [ "tx_signatory" ] 1) signatory_decl
  in
  expect_execute_error { undeclared with R.outputs = analysis.R.outputs }
    "CLOG-E2619";
  (* L97: tx_output admits one row per fixture occurrence, so both (aa, 1)
     rows must be present — dropping an occurrence, or swapping two rows'
     origins, is not the exact per-index materialization of the raw origins
     and fails closed. *)
  let duplicate_analysis =
    analyze ~outputs:[ (pkh "aa", Z.one); (pkh "aa", Z.one) ] all_source
  in
  let first, second =
    match duplicate_analysis.R.outputs.R.rows with
    | [ first; second ] -> first, second
    | _ -> assert_failure "missing both per-index output rows"
  in
  assert_equal [] duplicate_analysis.R.outputs.R.duplicates;
  assert_equal (Z.of_int 2) duplicate_analysis.R.outputs.R.admitted_count;
  expect_execute_error
    { duplicate_analysis with
      R.outputs = { duplicate_analysis.R.outputs with R.rows = [ first ] } }
    "CLOG-E2619";
  expect_execute_error
    { duplicate_analysis with
      R.outputs =
        { duplicate_analysis.R.outputs with
          rows =
            [ { first with R.origin = second.R.origin };
              { second with R.origin = first.R.origin } ] } }
    "CLOG-E2619"

let test_explain_is_deterministic_and_honest _ =
  let analysis =
    analyze ~validity_lower:(Z.of_int 4)
      ~outputs:[ (pkh "aa", Z.of_int 5); (pkh "aa", Z.of_int 5) ] all_source
  in
  let first = R.explain analysis in
  assert_equal first (R.explain analysis);
  (* L97: both per-index output rows are explained (fixture_index=0 and
     fixture_index=1), source_occurrences=2 are both admitted, and no
     duplicate section is printed for per-index rows. *)
  List.iter
    (fun fragment ->
      assert_bool ("explain contains " ^ fragment)
        (try ignore (Str.search_forward (Str.regexp_string fragment) first 0); true
         with Not_found -> false))
    [ "tx_validity_lower"; "tx_output"; "fixture_index=0"; "fixture_index=1";
      "source_occurrences=2"; "admitted=2"; "Sum aggregation Deferred";
      "live ScriptContext decoding Deferred"; "residual/UPLC lowering Deferred";
      "CLI/query support Deferred"; "cost accounting Deferred" ];
  assert_bool "no duplicate section for per-index rows"
    (try ignore (Str.search_forward (Str.regexp_string "retained=") first 0); false
     with Not_found -> true)

let suite =
  "c4g-extensional"
  >::: [ "canonical parse check plan" >:: test_canonical_parse_check_plan;
         "reserved signature matrix" >:: test_reserved_signature_matrix;
         "bag duplicate reserved definitions" >:: test_bag_and_duplicate_and_reserved_definitions;
         "near miss absent fixture policy" >:: test_near_miss_and_absent_fixture_policy;
         "typed materialization ledger-row identity" >:: test_typed_materialization_ledger_row_identity;
         "raw bound and empty tables" >:: test_raw_bound_and_empty_tables;
         "reference lookup typed proof" >:: test_reference_lookup_and_typed_proof;
         "forged typed rows fail closed" >:: test_forged_typed_rows_fail_closed;
         "explain deterministic and honest" >:: test_explain_is_deterministic_and_honest ]

let () = run_test_tt_main suite
