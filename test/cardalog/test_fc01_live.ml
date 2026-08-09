open OUnit2

module Plan = Cabol_cardalog.Fc01_live_plan
module Cps = Cabol_cardalog.Fc01_live_cps
module S = Cabol_cardalog.Syntax
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
module FC = Cabol_cardalog.Fact_catalog
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture

let get_plan () =
  match Plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Plan.format_error error)

let get_compiled () =
  match Cps.compile (get_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Cps.format_error error)

let assert_c4i_error label = function
  | Ok () -> assert_failure (label ^ " was accepted")
  | Error (error : Plan.error) ->
      assert_bool (label ^ " was not a located C4i error")
        (String.length error.code = 10
         && String.sub error.code 0 9 = "CLOG-E273"
         && error.code.[9] >= '0' && error.code.[9] <= '9'
         && error.span.start_pos.filename = Plan.canonical_filename)

let find_predicate plan name =
  match
    List.find_opt
      (fun (predicate : P.predicate_plan) -> predicate.name = name)
      plan.Plan.analysis.planner.predicates
  with
  | Some predicate -> predicate
  | None -> assert_failure ("missing predicate plan " ^ name)

let test_source_round_trip_and_reference _ =
  let plan = get_plan () in
  (match S.parse ~filename:Plan.canonical_filename plan.source with
   | Error error -> assert_failure (S.format_error error)
   | Ok syntax -> assert_equal plan.source (S.pretty syntax));
  assert_equal Plan.canonical_filename plan.filename;
  assert_equal 0 (Z.to_int plan.bounds.tx_signatory);
  assert_equal (Z.of_int 8) plan.bounds.tx_output;
  let sum =
    match plan.reference.aggregate_checks with
    | [ sum ] -> sum
    | _ -> assert_failure "expected exactly one FC01 Sum observation"
  in
  assert_equal (Z.of_int 5) sum.result;
  assert_equal (Z.of_int 2) sum.match_count;
  let assert_match (matched : R.count_match) (fixture_index, amount) =
      match matched.matched_proof with
      | R.External_typed { relation = "tx_output"; row_id; fixture_index = actual } ->
          assert_equal ~printer:Z.to_string fixture_index actual;
          assert_equal matched.matched_row_id row_id;
          (match
             List.find_opt
               (fun (row : CR.typed_external_row) -> String.equal row.id row_id)
               plan.analysis.outputs.rows
           with
           | Some row ->
               assert_equal
                 [ Cabol_cardalog.Fact_catalog.Named
                     { type_name = "payment_key_hash"; atom = "ben" };
                   Cabol_cardalog.Fact_catalog.Integer (Z.of_int amount) ]
                 row.values;
               assert_equal ~printer:Z.to_string fixture_index
                 row.origin.fixture_index
           | None -> assert_failure "FC01 Sum proof row is absent from typed outputs")
      | _ -> assert_failure "FC01 Sum matched a non-external tx_output origin"
  in
  (match sum.matched with
   | [ first; second ] ->
       assert_match first (Z.one, 2);
       assert_match second (Z.of_int 2, 3)
   | _ -> assert_failure "FC01 Sum matches are not the exact two typed rows");
  let vested_relation =
    match
      List.filter
        (fun (relation : R.relation) -> relation.declaration.name = "fc01_vested")
        plan.reference.relations
    with
    | [ relation ] -> relation
    | _ -> assert_failure "expected exactly one fc01_vested reference relation"
  in
  (match vested_relation.rows with
   | [ row ] ->
       assert_equal [ FC.Integer (Z.of_int 5); FC.Integer (Z.of_int 100) ] row.values;
       (match row.proof with
        | R.Rule_application { predicate; rule_span; goals } ->
            assert_equal "fc01_vested" predicate;
            assert_equal plan.spans.finish rule_span;
            (match goals with
             | [ sum; payout; validity; validity_comparison ] ->
                 assert_equal (0, 0, plan.paid_sum_goal.goal.span)
                   (sum.scheduled_index, sum.source_index, sum.goal_span);
                 assert_equal (1, 1, plan.payout_comparison.comparison_span)
                   (payout.scheduled_index, payout.source_index, payout.goal_span);
                 assert_equal (2, 2, plan.validity_goal.goal.span)
                   (validity.scheduled_index, validity.source_index,
                    validity.goal_span);
                 assert_equal (3, 3, plan.validity_comparison.comparison_span)
                   (validity_comparison.scheduled_index,
                    validity_comparison.source_index,
                    validity_comparison.goal_span)
             | _ -> assert_failure "fc01_vested proof witnesses are not exact")
        | R.Source_fact _ | R.External_signatory _ | R.External_typed _ ->
            assert_failure "fc01_vested result lacks a Rule_application proof")
   | _ -> assert_failure "expected exactly one fc01_vested reference row");
  assert_equal 2 (List.length plan.reference.comparison_checks);
  List.iter
    (fun (check : R.comparison_check) -> assert_bool "comparison passed" check.passed)
    plan.reference.comparison_checks;
  assert_equal 5 (Z.to_int plan.minimum);
  assert_equal 100 (Z.to_int plan.deadline);
  assert_equal 8 (Z.to_int plan.max_outputs);
  assert_equal 0 (Z.to_int (find_predicate plan "tx_signatory").finite_bound);
  assert_equal 1 (Z.to_int (find_predicate plan "tx_validity_lower").finite_bound);
  assert_equal 8 (Z.to_int (find_predicate plan "tx_output").finite_bound);
  assert_equal 1 (Z.to_int (find_predicate plan "fc01_vested").finite_bound)

let test_forged_candidate_matrix _ =
  let plan = get_plan () in
  let reject label candidate = assert_c4i_error label (Plan.validate candidate) in
  reject "source"
    { plan with source = plan.source ^ "\n" };
  reject "bound"
    { plan with bounds = { plan.bounds with tx_output = Z.of_int 7 } };
  reject "planner"
    { plan with
      analysis = { plan.analysis with planner = { plan.analysis.planner with rules = [] } } };
  reject "aggregate evidence"
    { plan with paid_sum = { plan.paid_sum with finite_bound = Z.of_int 7 } };
  reject "selector column"
    { plan with
      paid_sum =
        { plan.paid_sum with
          operation =
            (match plan.paid_sum.operation with
             | P.Sum sum -> P.Sum { sum with value_column = 0 }
             | P.Count -> P.Count) } };
  reject "selector span"
    { plan with
      paid_sum =
        { plan.paid_sum with
          aggregate_span =
            { plan.paid_sum.aggregate_span with
              end_pos =
                { plan.paid_sum.aggregate_span.end_pos with column = 1 } } } };
  reject "beneficiary" { plan with beneficiary = "other" };
  reject "minimum" { plan with minimum = Z.of_int 6 };
  reject "deadline" { plan with deadline = Z.of_int 101 };
  reject "reference result"
    { plan with
      reference =
        { plan.reference with
          aggregate_checks =
            List.map
              (fun (check : R.aggregate_check) -> { check with result = Z.of_int 4 })
              plan.reference.aggregate_checks } };
  reject "reference origin"
    { plan with
      analysis =
        { plan.analysis with
          outputs =
            { plan.analysis.outputs with
              rows =
                List.map
                  (fun (row : CR.typed_external_row) ->
                    { row with
                      origin =
                        { row.origin with fixture_index = Z.of_int 7 } })
                  plan.analysis.outputs.rows } } };
  reject "source index"
    { plan with
      paid_sum_goal = { plan.paid_sum_goal with source_index = 1 } };
  reject "validity scheduled predicate"
    { plan with
      validity_goal =
        { plan.validity_goal with
          goal =
            { plan.validity_goal.goal with
              atom =
                { plan.validity_goal.goal.atom with predicate = "tx_output" } } } };
  reject "final reference row"
    { plan with
      reference =
        { plan.reference with
          relations =
            List.map
              (fun (relation : R.relation) ->
                if relation.declaration.name = "fc01_vested" then
                  { relation with
                    rows =
                      List.map
                        (fun (row : R.row) ->
                          { row with
                            values =
                              [ FC.Integer (Z.of_int 4); FC.Integer (Z.of_int 100) ] })
                        relation.rows }
                else relation)
              plan.reference.relations } };
  reject "forged immutable beneficiary" { plan with beneficiary = "other" };
  let forged_span =
    { S.start_pos = { filename = "attacker-controlled.clog"; line = 900; column = 700 };
      end_pos = { filename = "attacker-controlled.clog"; line = 900; column = 701 } }
  in
  (match Plan.validate { plan with spans = { plan.spans with finish = forged_span } } with
   | Ok () -> assert_failure "forged finish span was accepted"
   | Error error -> assert_equal plan.spans.finish error.span);
  (match
     Plan.validate
       { plan with
         filename = "attacker-controlled.clog";
         spans = { plan.spans with finish = forged_span } }
   with
   | Ok () -> assert_failure "forged filename was accepted"
   | Error error -> assert_equal plan.spans.finish error.span);
  assert_equal "ben" (get_plan ()).beneficiary

let data_i n = U.I (Z.of_int n)
let data_list values = U.DataList values
let empty = data_list []

let context ~outputs ~lower =
  let valid = F.data_teaching_valid_range ~lower () in
  let txinfo =
    U.Constr
      ( Z.zero,
        [ empty; empty; data_list outputs; data_i 0; empty; empty; empty; valid;
          empty; empty; empty; empty; empty; empty; empty; empty ] )
  in
  U.Constr (Z.zero, [ txinfo; data_i 0; U.Constr (Z.zero, []) ])

let output address lovelace =
  F.data_teaching_txout ~address ~lovelace ()

let positive_context () =
  context
    ~outputs:[ output "other" 9; output "ben" 2; output "ben" 3 ] ~lower:100

let artifact compiled =
  Cps.artifacts compiled

let contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let encoded_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c))) text;
  Buffer.contents buffer

let generated_name_count locs role =
  List.length
    (List.filter (fun name -> contains name (encoded_name role)) locs.use_site_names)

let stable_names locs expected =
  List.filter (fun (name, _) -> List.mem name expected) locs.loc_map
  |> List.map fst

let test_same_artifact_live_matrix _ =
  let compiled = get_compiled () in
  let artifacts = artifact compiled in
  let cases =
    [ ("positive", positive_context (), true);
      ( "underpayment", context ~outputs:[ output "ben" 2; output "ben" 2 ] ~lower:100,
        false );
      ("wrong recipient", context ~outputs:[ output "other" 9 ] ~lower:100, false);
      ( "early validity",
        context
          ~outputs:[ output "other" 9; output "ben" 2; output "ben" 3 ] ~lower:99,
        false );
      ( "ninth output",
        context
          ~outputs:
            [ output "ben" 1; output "ben" 1; output "ben" 1; output "ben" 1;
              output "ben" 1; output "ben" 1; output "ben" 1; output "ben" 1;
              U.I Z.zero ] ~lower:100,
        false ) ]
  in
  List.iter
    (fun (label, data, expected) ->
      assert_equal artifacts.build_fingerprint
        (Cps.metrics compiled).build_fingerprint;
      let outcome = Cps.evaluate compiled data in
      assert_equal ~msg:label expected (E.is_unit_success outcome))
    cases;
  let again = artifact (get_compiled ()) in
  assert_equal artifacts.uplc_text again.uplc_text;
  assert_equal artifacts.compact_uplc again.compact_uplc;
  assert_equal artifacts.source_map again.source_map;
  assert_equal artifacts.build_fingerprint again.build_fingerprint;
  assert_equal
    (Cps.program_text compiled)
    (Cps.program_text (get_compiled ()))

let test_compiled_association_is_opaque _ =
  let compiled = get_compiled () in
  let associated_plan = Cps.plan compiled in
  assert_equal "ben" associated_plan.beneficiary;
  let forged_plan = { associated_plan with beneficiary = "attacker" } in
  assert_c4i_error "forged associated plan" (Plan.validate forged_plan);
  (match Cps.compile forged_plan with
   | Ok _ -> assert_failure "forged plan unexpectedly produced a compiled artifact"
   | Error _ -> ());
  assert_equal "ben" (Cps.plan compiled).beneficiary;
  assert_bool "compiled artifact remains associated with its own plan"
    (E.is_unit_success (Cps.evaluate compiled (positive_context ())))

let test_anti_theater_and_source_map _ =
  let compiled = get_compiled () in
  let artifacts = artifact compiled in
  let metadata = Cps.metadata compiled in
  let plan = Cps.plan compiled in
  let uplc = String.lowercase_ascii artifacts.uplc_text in
  List.iter
    (fun needle -> assert_bool ("missing live residual operation " ^ needle)
       (contains uplc needle))
    [ "unconstrdata"; "unlistdata"; "unbdata"; "headlist"; "taillist";
      "nulllist"; "equalsbytestring"; "addinteger"; "subtractinteger";
      "lessthanequalsinteger"; "ifthenelse" ];
  assert_equal "CardaLog-C4i-FC01-live" metadata.program_name;
  assert_equal [ "ctx" ] metadata.program_params;
  assert_equal [ (Plan.canonical_filename, Some Plan.canonical_source) ]
    metadata.source_files;
  assert_equal "cardalog" metadata.language_id;
  assert_equal "0.0.0" metadata.language_version;
  assert_bool "No_fields metadata" metadata.no_fields;
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata.purpose;
  assert_bool "fixture other row is not embedded"
    (not (contains uplc "#6f74686572"));
  assert_bool "beneficiary credential is compiled"
    (contains uplc "#62656e");
  let map = artifacts.source_map in
  assert_bool "FC01 source map missing or empty" (map <> "");
  assert_bool "source map names canonical input" (contains map Plan.canonical_filename);
  assert_bool "source map mappings are nonempty"
    (not (contains map "\"mappings\": \"\""));
  assert_bool "source map has deterministic C4i generated scope"
    (contains map "x63x61x72x64x61x6cx6fx67x2dx63x34x69");
  let expected_loc (span : S.span) : Cabol_common.Ast.loc =
    { filename = span.start_pos.filename;
      line_start = span.start_pos.line;
      line_end = span.end_pos.line;
      col_start = max 0 (span.start_pos.column - 1);
      col_end = max 0 (span.end_pos.column - 1) }
  in
  let locs =
    match Cps.source_map_locs compiled with
    | Some locs -> locs
    | None -> assert_failure "compiled input lost source-map locs"
  in
  assert_equal "fc01_live.uplc" locs.output_file;
  assert_bool "C4i generated use-site names are nonempty"
    (locs.use_site_names <> []);
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  assert_equal 1 (generated_name_count locs "context_unconstr_k");
  assert_equal
    [ "c4i_paid_loop"; "c4i_output_projection"; "c4i_beneficiary_filter";
      "c4i_paid_sum"; "c4i_paid_threshold"; "c4i_paid_overflow";
      "c4i_validity"; "c4i_finish" ]
    (stable_names locs
       [ "c4i_paid_loop"; "c4i_output_projection"; "c4i_beneficiary_filter";
         "c4i_paid_sum"; "c4i_paid_threshold"; "c4i_paid_overflow";
         "c4i_validity"; "c4i_finish" ]);
  let again = get_compiled () in
  let again_locs =
    match Cps.source_map_locs again with
    | Some locs -> locs
    | None -> assert_failure "repeat compile lost source-map locs"
  in
  assert_equal locs.use_site_names again_locs.use_site_names;
  assert_equal locs.loc_map again_locs.loc_map;
  List.iter
    (fun (name, span) ->
      match List.assoc_opt name locs.loc_map with
      | Some loc -> assert_equal (expected_loc span) loc
      | None -> assert_failure ("source map loc table lacks " ^ name))
    [ ("c4i_finish", plan.spans.finish);
      ("c4i_paid_loop", plan.spans.paid_loop);
      ("c4i_output_projection", plan.spans.projection);
      ("c4i_beneficiary_filter", plan.spans.filter);
      ("c4i_paid_sum", plan.spans.sum);
      ("c4i_paid_threshold", plan.spans.payout_threshold);
      ("c4i_paid_overflow", plan.spans.overflow);
      ("c4i_validity", plan.spans.validity) ]

let test_measured_metrics _ =
  let compiled = get_compiled () in
  let metrics = Cps.metrics compiled in
  Printf.printf "C4i sizes: pretty=%d compact=%d source-map=%d\n%!"
    metrics.pretty_bytes metrics.compact_bytes metrics.source_map_bytes;
  assert_bool "pretty ceiling" (metrics.pretty_bytes <= 120000);
  assert_bool "compact ceiling" (metrics.compact_bytes <= 40000);
  assert_bool "source map ceiling" (metrics.source_map_bytes <= 100000)

let test_pluc_cost_when_available _ =
  if not (Cabol_cardalog.Relcore.pluc_on_path ()) then
    Printf.printf "C4i pluc cost: skipped (pluc absent)\n%!"
  else
    let compiled = get_compiled () in
    let serialized =
      Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data
        (positive_context ())
    in
    let serialized =
      List.fold_left
        (fun text (lower, upper) ->
          Str.global_replace (Str.regexp_string lower) upper text)
        serialized
        [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
          ("(i", "(I"); ("(b", "(B") ]
    in
    match
      Cps.pluc_cost ~apply:serialized compiled
    with
    | Error message -> assert_failure ("pluc cost failed: " ^ message)
    | Ok { Cabol_cardalog.Relcore.cpu = Some cpu; mem = Some mem } ->
        Printf.printf "C4i pluc cost: cpu=%d mem=%d\n%!" cpu mem;
        assert_bool "cpu > 0" (cpu > 0);
        assert_bool "memory > 0" (mem > 0)
    | Ok cost ->
        assert_failure
          ("pluc cost missing cpu/memory: " ^
           Cabol_cardalog.Relcore.string_of_pluc_cost cost)

let suite =
  "fc01_live"
  >::: [ "source and reference" >:: test_source_round_trip_and_reference;
         "forged candidate matrix" >:: test_forged_candidate_matrix;
         "compiled association" >:: test_compiled_association_is_opaque;
         "live artifact matrix" >:: test_same_artifact_live_matrix;
         "anti-theater and source map" >:: test_anti_theater_and_source_map;
         "measured metrics" >:: test_measured_metrics;
         "pluc cost" >:: test_pluc_cost_when_available ]

let () = run_test_tt_main suite
