open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types

let parse_ok source =
  match S.parse ~filename:"count-focused.clog" source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let checked_ok source =
  match C.check_declarative_program (parse_ok source) with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let declaration_names program =
  List.filter_map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Predicate declaration -> Some declaration.name
      | C.Fact _ | C.Rule _ | C.Query _ -> None)
    program

let bounds_for source =
  List.map
    (fun predicate -> { P.predicate; maximum = Z.of_int 16 })
    (declaration_names (checked_ok source))

let analyze source =
  match
    R.analyze_source ~filename:"count-focused.clog"
      ~bounds:(bounds_for source) ~signatories:[] source
  with
  | Ok analysis -> analysis
  | Error error -> assert_failure (R.format_error error)

let execute source =
  match E.execute (analyze source) with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

let relation (result : E.t) name =
  match
    List.find_opt
      (fun (relation : E.relation) -> relation.declaration.name = name)
      result.relations
  with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let count_rows result name =
  let rows = (relation result name).rows in
  List.filter_map
    (fun (row : E.row) ->
      match row.values with
      | [ F.Integer value ] -> Some value
      | _ -> None)
    rows

let named_integer_rows result name =
  List.filter_map
    (fun (row : E.row) ->
      match row.values with
      | [ F.Named named; F.Integer count ] -> Some (named.atom, count)
      | _ -> None)
    (relation result name).rows

let count_source body =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n" ^ body

let assert_count expected result name =
  assert_equal expected (count_rows result name)

let assert_text label needle text =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) text 0);
       true
     with Not_found -> false)

let assert_text_absent label needle text =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) text 0);
       false
     with Not_found -> true)

let test_zero_one_many _ =
  let source =
    count_source
      "pred item(role::in, integer::out) is nondet.\n\
       pred role(role::out) is nondet.\n\
       pred total(role::out, integer::out) is nondet.\n\
       role(empty).\n\
       role(full).\n\
       item(full, 1).\n\
       item(full, 2).\n\
       total(Role, Count) :- role(Role), count(item(Role, _), Count).\n"
  in
  let result = execute source in
  assert_equal [ ("empty", Z.zero); ("full", Z.of_int 2) ]
    (named_integer_rows result "total");
  assert_equal 2 (List.length result.aggregate_checks);
  List.iter
    (fun (check : E.aggregate_check) -> assert_equal Z.one check.yielded_solutions)
    result.aggregate_checks

let test_typed_grouped_keys_do_not_collide _ =
  let source =
    count_source
      "pred item(integer::in, string::in, integer::out) is nondet.\n\
       pred key(integer::out, string::out) is nondet.\n\
       pred group(integer::out, string::out, integer::out) is nondet.\n\
       key(1, \"1\").\n\
       key(1, \"2\").\n\
       key(2, \"1\").\n\
       item(1, \"1\", 10).\n\
       item(1, \"2\", 11).\n\
       item(2, \"1\", 12).\n\
       group(I, S, Count) :- key(I, S), count(item(I, S, _), Count).\n"
  in
  let result = execute source in
  let rows =
    List.filter_map
      (fun (row : E.row) ->
        match row.values with
        | [ F.Integer i; F.String s; F.Integer count ] -> Some (i, s, count)
        | _ -> None)
      (relation result "group").rows
  in
  assert_equal
    [ (Z.one, "1", Z.one); (Z.one, "2", Z.one); (Z.of_int 2, "1", Z.one) ]
    rows

let test_derived_set_duplicate_derivations_count_once _ =
  let source =
    count_source
      "pred raw(integer::out) is nondet.\n\
       pred target(integer::out) is nondet.\n\
       pred total(integer::out) is det.\n\
       raw(7).\n\
       target(X) :- raw(X).\n\
       target(X) :- raw(X).\n\
       total(Count) :- count(target(_), Count).\n"
  in
  let result = execute source in
  assert_count [ Z.one ] result "total";
  assert_equal 1 (List.length (relation result "target").rows);
  match (relation result "total").rows with
  | [ { proof = E.Rule_application { goals; _ }; _ } ] ->
      assert_bool "Count contributes a scheduled witness" (List.length goals = 1)
  | _ -> assert_failure "expected one total row"

let test_extensional_bag_duplicates_count_separately _ =
  let source =
    count_source
      "pred bag(integer::out) is nondet bag.\n\
       pred total(integer::out) is det.\n\
       bag(1).\n\
       bag(1).\n\
       total(Count) :- count(bag(_), Count).\n"
  in
  let result = execute source in
  assert_count [ Z.of_int 2 ] result "total";
  assert_equal 2 (List.length (relation result "bag").rows)

let test_count_feeds_following_goal_and_head _ =
  let source =
    count_source
      "pred item(integer::out) is nondet.\n\
       pred consume(integer::in) is det.\n\
       pred total(integer::out) is det.\n\
       item(1).\n\
       item(2).\n\
       consume(2).\n\
       total(Count) :- count(item(_), Count), consume(Count).\n"
  in
  let result = execute source in
  assert_count [ Z.of_int 2 ] result "total";
  assert_equal 1 (List.length result.aggregate_checks);
  (match result.call_checks with
  | [ check ] ->
      assert_equal "consume" check.predicate;
      assert_equal Z.one check.match_count;
      assert_bool "following Det call passed" check.passed
  | _ -> assert_failure "following ordinary Count-rule call was not observed")

let test_count_before_key_producer_is_reordered _ =
  let source =
    count_source
      "pred role(role::out) is nondet.\n\
       pred item(role::in, integer::out) is nondet.\n\
       pred total(role::out, integer::out) is nondet.\n\
       role(admin).\n\
       item(admin, 1).\n\
       item(admin, 2).\n\
       total(Role, Count) :- count(item(Role, _), Count), role(Role).\n"
  in
  let analysis = analyze source in
  let count_goal =
    match
      List.find_map
        (fun (rule : P.rule_plan) ->
          List.find_opt
            (fun (goal : P.scheduled_goal) -> goal.goal.aggregate <> None)
            rule.goals)
        analysis.planner.rules
    with
    | Some goal -> goal
    | None -> assert_failure "missing Count schedule"
  in
  assert_equal 0 count_goal.source_index;
  assert_equal [ "Role" ] count_goal.binding_before;
  assert_equal [ "Count"; "Role" ] count_goal.binding_after;
  let result =
    match E.execute analysis with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  assert_equal [ ("admin", Z.of_int 2) ] (named_integer_rows result "total")

let test_exact_bound_and_admitted_exceed _ =
  let body =
    "pred item(integer::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     item(1).\n\
     item(2).\n\
     total(Count) :- count(item(_), Count).\n"
  in
  let source = count_source body in
  let result = execute source in
  assert_count [ Z.of_int 2 ] result "total";
  let program = checked_ok source in
  let names = declaration_names program in
  let too_small =
    List.map
      (fun predicate ->
        { P.predicate; maximum = if predicate = "item" then Z.one else Z.of_int 16 })
      names
  in
  match R.analyze_source ~filename:"bound.clog" ~bounds:too_small ~signatories:[] source with
  | Ok _ -> assert_failure "admitted rows above finite bound were accepted"
  | Error error -> assert_equal "CLOG-E2304" error.code

let test_huge_z_bound_is_not_narrowed _ =
  let source = count_source
      "pred item(integer::out) is nondet.\n\
       pred total(integer::out) is det.\n\
       total(Count) :- count(item(_), Count).\n"
  in
  let program = checked_ok source in
  let huge = Z.of_string "92233720368547758081234567890" in
  let bounds =
    List.map
      (fun predicate -> { P.predicate; maximum = huge })
      (declaration_names program)
  in
  let plan =
    match P.plan ~bounds program with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  assert_bool "huge bound survives explain"
    (try
       ignore (Str.search_forward (Str.regexp_string (Z.to_string huge))
                 (P.explain plan) 0);
       true
     with Not_found -> false);
  let result =
    match R.analyze_source ~filename:"huge.clog" ~bounds ~signatories:[] source with
    | Error error -> assert_failure (R.format_error error)
    | Ok analysis -> (
        match E.execute analysis with
        | Ok result -> result
        | Error error -> assert_failure (E.format_error error))
  in
  assert_count [ Z.zero ] result "total"

let test_provenance_and_explain_are_deterministic _ =
  let source = count_source
      "pred item(integer::out) is nondet.\n\
       pred total(integer::out) is det.\n\
       item(1).\n\
       total(Count) :- count(item(_), Count).\n"
  in
  let first = execute source in
  let second = execute source in
  let explanation = E.explain first in
  assert_equal explanation (E.explain second);
  assert_text "Count proof is auditable" "aggregate-check relation=item" explanation;
  assert_text "Count observation is under its rule goal"
    "count-observation relation=item key=() result=Count count=1 multiplicity=Set bound=16"
    explanation;
  assert_text "Count matched row ID is rendered" "matched-row row_id=" explanation;
  assert_text "Count matched proof is rendered" "source-proof predicate=item" explanation;
  assert_text_absent "synthetic empty relation proof is not rendered"
    "rule-proof predicate=item" explanation;
  match first.aggregate_checks with
  | [ check ] ->
      assert_equal "item" check.relation;
      assert_equal [] check.key;
      assert_equal C.Set check.multiplicity;
      assert_equal (Z.of_int 16) check.finite_bound;
      assert_equal 0 check.aggregate_source_index;
      assert_equal Z.one check.yielded_solutions;
      assert_equal 1 (List.length check.matched);
      (match check.matched with
      | [ (row : E.count_match) ] ->
          assert_bool "matched row has stable identity"
            (String.length row.matched_row_id > 0);
          (match row.matched_proof with
          | E.Source_fact { predicate; _ } -> assert_equal "item" predicate
          | E.External_signatory _ | E.External_typed _ | E.Negative_absence _
          | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
              assert_failure "Count matched proof was not the source fact")
      | _ -> assert_failure "expected one exact Count match")
  | _ -> assert_failure "expected one deterministic Count observation"

let forged_count_source =
  count_source "pred item(integer::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     item(1).\n\
     total(Count) :- count(item(_), Count).\n"

let expect_forged_plan_error transform =
  let analysis = analyze forged_count_source in
  let planner = transform analysis.planner in
  let forged = { analysis with R.planner = planner } in
  match E.execute forged with
  | Ok _ -> assert_failure "forged planner-certified Count state was accepted"
  | Error error ->
      assert_equal "CLOG-E2617" error.code;
      assert_equal "count-focused.clog" error.span.start_pos.filename

let rewrite_count_rules rewrite rules =
  List.map
    (fun (rule : P.rule_plan) ->
      if List.exists
           (fun (goal : P.scheduled_goal) -> Option.is_some goal.goal.aggregate)
           rule.goals
      then rewrite rule
      else rule)
    rules

let test_forged_count_plan_evidence_fails_closed _ =
  expect_forged_plan_error (fun (planner : P.t) ->
      { planner with
        P.rules =
          List.filter
            (fun (rule : P.rule_plan) ->
              not
                (List.exists
                   (fun (goal : P.scheduled_goal) ->
                     Option.is_some goal.goal.aggregate)
                   rule.goals))
            planner.rules });
  expect_forged_plan_error (fun (planner : P.t) ->
      { planner with
        P.rules =
          rewrite_count_rules
            (fun (rule : P.rule_plan) ->
              { rule with
                goals =
                  List.map
                    (fun (goal : P.scheduled_goal) ->
                      { goal with aggregate_evidence = None })
                    rule.goals })
            planner.rules });
  expect_forged_plan_error (fun (planner : P.t) ->
      { planner with
        P.rules =
          rewrite_count_rules
            (fun (rule : P.rule_plan) ->
              { rule with
                goals =
                  List.map
                    (fun (goal : P.scheduled_goal) ->
                      match goal.aggregate_evidence with
                      | None -> goal
                      | Some evidence ->
                          { goal with
                            aggregate_evidence =
                              Some { evidence with finite_bound = Z.zero } })
                    rule.goals })
            planner.rules })

let test_forged_count_binding_and_source_evidence_fail_closed _ =
  expect_forged_plan_error (fun (planner : P.t) ->
      { planner with
        P.rules =
          rewrite_count_rules
            (fun (rule : P.rule_plan) ->
              { rule with
                goals =
                  List.map
                    (fun (goal : P.scheduled_goal) ->
                      { goal with binding_before = [ "Forged" ] })
                    rule.goals })
            planner.rules });
  expect_forged_plan_error (fun (planner : P.t) ->
      { planner with
        P.rules =
          rewrite_count_rules
            (fun (rule : P.rule_plan) ->
              { rule with
                goals =
                  List.map
                    (fun (goal : P.scheduled_goal) ->
                      { goal with source_index = 99 })
                    rule.goals })
            planner.rules })

let test_count_rule_det_call_violation_fails_closed _ =
  let zero_source =
    count_source "pred item(integer::out) is nondet.\n\
       pred lookup(integer::in) is det.\n\
       pred total(integer::out) is det.\n\
       item(1).\n\
       lookup(2).\n\
       total(Count) :- count(item(_), Count), lookup(Count).\n"
  in
  (match E.execute (analyze zero_source) with
  | Ok _ -> assert_failure "zero-match Det call after Count was accepted"
  | Error error ->
      assert_equal "CLOG-E2616" error.code;
      assert_equal "count-focused.clog" error.span.start_pos.filename);
  let many_source =
    count_source "pred item(integer::out) is nondet.\n\
       pred lookup(integer::in) is det bag.\n\
       pred total(integer::out) is det.\n\
       item(1).\n\
       lookup(1).\n\
       lookup(1).\n\
       total(Count) :- count(item(_), Count), lookup(Count).\n"
  in
  match E.execute (analyze many_source) with
  | Ok _ -> assert_failure "multiple-match Det call after Count was accepted"
  | Error error -> assert_equal "CLOG-E2616" error.code

let planner_error code source =
  let program = checked_ok source in
  match P.plan ~bounds:(bounds_for source) program with
  | Ok _ -> assert_failure ("accepted forbidden planner shape: " ^ code)
  | Error error -> assert_equal code error.code

let test_derived_bag_and_terminal_consumers_fail_closed _ =
  planner_error "CLOG-E2420"
    (count_source
       "pred bag(integer::out) is nondet bag.\n\
        pred total(integer::out) is det.\n\
        pred source(integer::out) is nondet.\n\
        bag(1).\n\
        source(1).\n\
        bag(X) :- source(X).\n\
        total(Count) :- count(bag(_), Count).\n");
  planner_error "CLOG-E2416"
    (count_source
       "pred item(integer::out) is nondet.\n\
        pred total(integer::out) is det.\n\
        pred consumer(integer::in) is det.\n\
        item(1).\n\
        total(Count) :- count(item(_), Count).\n\
        consumer(X) :- total(X).\n")

let test_count_cycle_and_forged_runtime_over_bound_fail_closed _ =
  planner_error "CLOG-E2414"
    (count_source
       "pred item(integer::out) is nondet.\n\
        pred total(integer::out) is det.\n\
        item(X) :- item(X).\n\
        total(Count) :- count(item(_), Count).\n");
  let source = count_source
      "pred total(integer::out) is det.\n\
       total(Count) :- count(tx_signatory(_), Count).\n"
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.zero };
      { P.predicate = "total"; maximum = Z.of_int 16 } ]
  in
  let analysis =
    match R.analyze_source ~filename:"over-bound.clog" ~bounds ~signatories:[] source with
    | Ok analysis -> analysis
    | Error error -> assert_failure (R.format_error error)
  in
  let forged_signatory : R.external_row =
    { R.id = "forged";
      value = F.Named { type_name = "payment_key_hash"; atom = "x" };
      origin =
        { R.relation = R.Tx_signatory; fixture_index = Z.of_int 17;
          opaque_value = T.Pub_key_hash.of_string "x" } }
  in
  let forged =
    { analysis with
      R.signatories = { analysis.signatories with R.rows = [ forged_signatory ] } }
  in
  match E.execute forged with
  | Ok _ -> assert_failure "forged runtime over-bound was accepted"
  | Error error -> assert_equal "CLOG-E2618" error.code

let test_planner_explain_schema_is_stable _ =
  let source = count_source
      "pred item(role::in, integer::out) is nondet.\n\
       pred total(integer::out) is det.\n\
       item(admin, 1).\n\
       total(Count) :- count(item(admin, _), Count).\n"
  in
  let plan =
    match P.plan_source ~filename:"explain.clog" ~bounds:(bounds_for source) source with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  let explanation = P.explain plan in
  assert_bool "schema and multiplicity are rendered"
    (try
       ignore (Str.search_forward (Str.regexp_string "schema=role::in,integer::out")
                 explanation 0);
       ignore (Str.search_forward (Str.regexp_string "multiplicity=Set") explanation 0);
       ignore (Str.search_forward (Str.regexp_string "bound=16") explanation 0);
       true
     with Not_found -> false);
  assert_equal explanation (P.explain plan)

let suite =
  "count_execution"
  >::: [
         "zero one many" >:: test_zero_one_many;
         "typed grouped keys" >:: test_typed_grouped_keys_do_not_collide;
         "derived Set duplicate derivations" >:: test_derived_set_duplicate_derivations_count_once;
         "extensional Bag duplicates" >:: test_extensional_bag_duplicates_count_separately;
         "Count feeds following goal and head" >:: test_count_feeds_following_goal_and_head;
         "Count source-order reordering" >:: test_count_before_key_producer_is_reordered;
         "finite bound equality and exceed" >:: test_exact_bound_and_admitted_exceed;
         "huge Z bound" >:: test_huge_z_bound_is_not_narrowed;
         "provenance determinism" >:: test_provenance_and_explain_are_deterministic;
         "forged Count plan evidence" >:: test_forged_count_plan_evidence_fails_closed;
         "forged Count binding/source evidence" >::
           test_forged_count_binding_and_source_evidence_fail_closed;
         "Count-rule Det violation" >:: test_count_rule_det_call_violation_fails_closed;
         "derived Bag and terminal consumer" >:: test_derived_bag_and_terminal_consumers_fail_closed;
         "cycle and runtime over-bound" >:: test_count_cycle_and_forged_runtime_over_bound_fail_closed;
         "planner explain schema" >:: test_planner_explain_schema_is_stable;
       ]

let () = run_test_tt_main suite
