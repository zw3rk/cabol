open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Relcore

let parse ?(filename = "planner.clog") source =
  match S.parse ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let checked ?filename source =
  match C.check_program (parse ?filename source) with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let bounds names =
  List.map (fun predicate -> { P.predicate; maximum = Z.of_int 17 }) names

let names program =
  List.filter_map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Predicate declaration -> Some declaration.name
      | C.Fact _ | C.Rule _ | C.Query _ -> None)
    program

let planned ?(filename = "planner.clog") source =
  let program = checked ~filename source in
  match P.plan ~bounds:(bounds (names program)) program with
  | Ok plan -> (program, plan)
  | Error error -> assert_failure (P.format_error error)

let planned_program program =
  match P.plan ~bounds:(bounds (names program)) program with
  | Ok plan -> plan
  | Error error -> assert_failure (P.format_error error)

let assert_error code error =
  assert_equal ~printer:(fun value -> value) code error.P.code

let assert_span expected actual =
  assert_equal ~printer:S.string_of_span expected actual

let find_rule program name =
  List.find_map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Rule rule when String.equal rule.head.predicate name -> Some rule
      | C.Predicate _ | C.Fact _ | C.Rule _ | C.Query _ -> None)
    program

let only_rule program name =
  match find_rule program name with
  | Some rule -> rule
  | None -> assert_failure ("missing rule " ^ name)

let predicate plan name =
  match List.find (fun item -> String.equal item.P.name name) plan.P.predicates with
  | item -> item

let contains text fragment =
  try
    ignore (Str.search_forward (Str.regexp_string fragment) text 0);
    true
  with Not_found -> false

let assert_contains text fragment =
  assert_bool ("explain missing `" ^ fragment ^ "`") (contains text fragment)

let test_acyclic_graph_and_spans _ =
  let source =
    "pred source(integer::out) is det.\n\
     pred use(integer::in) is semidet.\n\
     pred result(integer::out) is multi.\n\
     result(X) :- source(X), use(X).\n"
  in
  let program, plan = planned source in
  let rule = only_rule program "result" in
  let source_goal, use_goal = (List.nth rule.body 0, List.nth rule.body 1) in
  assert_equal
    [
      {
        P.caller = "result";
        callee = "source";
        polarity = P.Positive;
        goal_span = source_goal.span;
      };
      {
        P.caller = "result";
        callee = "use";
        polarity = P.Positive;
        goal_span = use_goal.span;
      };
    ]
    plan.dependencies;
  assert_equal [ "result"; "source"; "use" ]
    (List.map (fun item -> item.P.name) plan.predicates);
  assert_equal [ 0; 0; 0 ]
    (List.map (fun item -> item.P.stratum) plan.predicates);
  assert_equal 0 (predicate plan "result").scc_id;
  assert_equal 1 (predicate plan "source").scc_id;
  assert_equal 2 (predicate plan "use").scc_id;
  List.iter
    (fun edge ->
      assert_equal "planner.clog" edge.P.goal_span.start_pos.filename;
      assert_equal 4 edge.P.goal_span.start_pos.line)
    plan.dependencies

let test_positive_recursion_is_deferred _ =
  let source =
    "pred p(integer::out) is det.\n\
     pred q(integer::out) is semidet.\n\
     pred r(integer::out) is multi.\n\
     p(X) :- p(X).\n\
     q(X) :- r(X).\n\
     r(X) :- q(X).\n"
  in
  let _program, plan = planned source in
  assert_equal P.Positive_recursion_deferred (predicate plan "p").recursion;
  assert_equal P.Positive_recursion_deferred (predicate plan "q").recursion;
  assert_equal (predicate plan "q").scc_id (predicate plan "r").scc_id;
  assert_equal (predicate plan "p").scc_id (predicate plan "p").scc_id;
  assert_equal 0 (predicate plan "p").stratum

let test_negative_dependency_stratifies _ =
  let source =
    "pred seed(integer::out) is det.\n\
     pred blocked(integer::in) is semidet.\n\
     pred result(integer::in) is semidet.\n\
     result(X) :- seed(X), not blocked(X).\n"
  in
  let _program, plan = planned source in
  assert_equal 0 (predicate plan "blocked").stratum;
  assert_equal 0 (predicate plan "seed").stratum;
  assert_equal 1 (predicate plan "result").stratum;
  assert_equal
    [ P.Negative; P.Positive ]
    (List.map (fun edge -> edge.P.polarity) plan.dependencies)

let test_direct_negative_cycle_span _ =
  let source =
    "pred seed(integer::out) is det.\n\
     pred p(integer::in) is semidet.\n\
     p(X) :- seed(X), not p(X).\n"
  in
  let program = checked ~filename:"negative-self.clog" source in
  let rule = only_rule program "p" in
  let error =
    match P.plan ~bounds:(bounds (names program)) program with
    | Ok _ -> assert_failure "negative self-cycle unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2201" error;
  assert_span (List.nth rule.body 1).span error.span

let test_mixed_negative_cycle_is_deterministic _ =
  let source =
    "pred seed(integer::out) is det.\n\
     pred p(integer::in) is semidet.\n\
     pred q(integer::in) is semidet.\n\
     p(X) :- seed(X), not q(X).\n\
     q(X) :- seed(X), not p(X).\n"
  in
  let program = checked ~filename:"negative-mixed.clog" source in
  let p_rule = only_rule program "p" in
  let error =
    match P.plan ~bounds:(bounds (names program)) program with
    | Ok _ -> assert_failure "mixed negative cycle unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2201" error;
  assert_span (List.nth p_rule.body 1).span error.span

let test_statement_reordering_is_immutable _ =
  let source =
    "pred source(integer::out) is det.\n\
     pred use(integer::in) is semidet.\n\
     pred result(integer::out) is multi.\n\
     result(X) :- source(X), use(X).\n"
  in
  let program, original = planned source in
  let reordered = List.rev program in
  let reordered_plan = planned_program reordered in
  assert_equal original.dependencies reordered_plan.dependencies;
  assert_equal original.sccs reordered_plan.sccs;
  assert_equal original.predicates reordered_plan.predicates;
  assert_equal original.rules reordered_plan.rules;
  assert_equal (P.explain original) (P.explain reordered_plan)

let test_reversed_body_schedules_by_goal_signature _ =
  let source =
    "pred produce(integer::out) is det.\n\
     pred consume(integer::in) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- produce(X), consume(X).\n"
  in
  let program = checked source in
  let original_rule = only_rule program "result" in
  let reversed_rule = { original_rule with body = List.rev original_rule.body } in
  let transformed =
    List.map
      (fun (statement : C.statement) ->
        match statement.form with
        | C.Rule rule when String.equal rule.head.predicate "result" ->
            { statement with form = C.Rule reversed_rule }
        | C.Predicate _ | C.Fact _ | C.Rule _ | C.Query _ -> statement)
      program
  in
  let plan = planned_program transformed in
  let scheduled = (List.hd plan.P.rules).goals in
  assert_equal [ "produce"; "consume" ]
    (List.map (fun item -> item.P.goal.atom.predicate) scheduled);
  assert_equal [ 1; 0 ] (List.map (fun item -> item.P.source_index) scheduled);
  assert_equal [ []; [ "X" ] ]
    (List.map (fun item -> item.P.binding_before) scheduled);
  assert_equal [ [ "X" ]; [ "X" ] ]
    (List.map (fun item -> item.P.binding_after) scheduled)

let test_missing_producer_points_to_input _ =
  let source =
    "pred produce(integer::out) is det.\n\
     pred consume(integer::in) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- produce(X), consume(X).\n"
  in
  let program = checked ~filename:"missing-producer.clog" source in
  let rule = only_rule program "result" in
  let consumer = List.nth rule.body 1 in
  let body = [ consumer ] in
  let transformed =
    List.map
      (fun (statement : C.statement) ->
        match statement.form with
        | C.Rule current when String.equal current.head.predicate "result" ->
            { statement with form = C.Rule { current with body } }
        | C.Predicate _ | C.Fact _ | C.Rule _ | C.Query _ -> statement)
      program
  in
  let error =
    match P.plan ~bounds:(bounds (names transformed)) transformed with
    | Ok _ -> assert_failure "consumer without producer unexpectedly scheduled"
    | Error error -> error
  in
  assert_error "CLOG-E2301" error;
  assert_span (List.hd consumer.atom.arguments).span error.span

let test_bounds_and_fallback_spans _ =
  let source =
    "pred alpha(integer::out) is det.\n\
     pred beta(integer::out) is det.\n"
  in
  let program = checked ~filename:"bounds.clog" source in
  let all_bounds = bounds (names program) in
  let missing =
    match P.plan ~bounds:[ List.hd all_bounds ] program with
    | Ok _ -> assert_failure "missing bound unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2302" missing;
  assert_span
    (List.nth program 1).span
    missing.span;
  let duplicate =
    match
      P.plan
        ~bounds:
          [
            { P.predicate = "alpha"; maximum = Z.of_int 1 };
            { P.predicate = "alpha"; maximum = Z.of_int 2 };
            { P.predicate = "beta"; maximum = Z.zero };
          ]
        program
    with
    | Ok _ -> assert_failure "duplicate bound unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2303" duplicate;
  let negative =
    match
      P.plan
        ~bounds:
          [
            { P.predicate = "alpha"; maximum = Z.of_int (-1) };
            { P.predicate = "beta"; maximum = Z.zero };
          ]
        program
    with
    | Ok _ -> assert_failure "negative bound unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2303" negative;
  let unknown =
    match
      P.plan
        ~bounds:
          [
            { P.predicate = "alpha"; maximum = Z.zero };
            { P.predicate = "beta"; maximum = Z.zero };
            { P.predicate = "unknown"; maximum = Z.zero };
          ]
        program
    with
    | Ok _ -> assert_failure "unknown bound unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2303" unknown;
  assert_equal "bounds.clog" unknown.span.start_pos.filename;
  let successful =
    match
      P.plan
        ~bounds:
          [
            { P.predicate = "alpha"; maximum = Z.zero };
            {
              P.predicate = "beta";
              maximum = Z.of_string "92233720368547758081234567890";
            };
          ]
        program
    with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  assert_equal Z.zero (predicate successful "alpha").finite_bound;
  let beyond_machine_range = Z.of_string "92233720368547758081234567890" in
  assert_equal beyond_machine_range (predicate successful "beta").finite_bound;
  assert_contains (P.explain successful) (Z.to_string beyond_machine_range)

let test_transformed_undeclared_goal_is_located _ =
  let source =
    "pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- produce(X).\n"
  in
  let program = checked ~filename:"undeclared-goal.clog" source in
  let rule = only_rule program "result" in
  let goal = List.hd rule.body in
  let bad_atom = { goal.atom with predicate = "missing" } in
  let bad_goal = { goal with atom = bad_atom } in
  let transformed =
    List.map
      (fun (statement : C.statement) ->
        match statement.form with
        | C.Rule current when String.equal current.head.predicate "result" ->
            { statement with form = C.Rule { current with body = [ bad_goal ] } }
        | C.Predicate _ | C.Fact _ | C.Rule _ | C.Query _ -> statement)
      program
  in
  let error =
    match P.plan ~bounds:(bounds (names transformed)) transformed with
    | Ok _ -> assert_failure "undeclared transformed goal unexpectedly accepted"
    | Error error -> error
  in
  assert_error "CLOG-E2202" error;
  assert_span goal.atom.span error.span

let test_explain_is_complete_and_deterministic _ =
  let source =
    "pred det_pred(integer::out) is det.\n\
     pred semi_pred(integer::in) is semidet.\n\
     pred multi_pred(integer::out) is multi.\n\
     pred nondet_pred(integer::out) is nondet.\n\
     pred blocked(integer::in) is semidet.\n\
     pred result(integer::out) is det.\n\
     pred loop(integer::out) is multi.\n\
     result(X) :- multi_pred(X), not blocked(X).\n\
     loop(X) :- loop(X).\n"
  in
  let _program, plan = planned source in
  let explanation = P.explain plan in
  assert_equal explanation (P.explain plan);
  List.iter
    (assert_contains explanation)
    [
      "bound=17";
      "det=Det";
      "det=Semidet";
      "det=Multi";
      "det=Nondet";
      "Positive";
      "Negative";
      "Positive_recursion_deferred";
      "semantic relation multiplicity (set/bag): Deferred";
      "semantic stable row identity: Deferred";
      "semantic duplicate-derivation analysis: Deferred";
      "result -> multi_pred polarity=Positive";
      "result -> blocked polarity=Negative";
      "result span=";
      "schedule=";
      "multi_pred/Positive";
      "blocked/Negative";
    ]

let test_repeated_programs_have_no_state_leakage _ =
  let first_source = "pred first(integer::out) is det.\n" in
  let second_source = "pred second(string::in) is semidet.\n" in
  let first = planned first_source |> snd in
  let second = planned second_source |> snd in
  assert_equal [ "first" ] (List.map (fun item -> item.P.name) first.predicates);
  assert_equal [ "second" ]
    (List.map (fun item -> item.P.name) second.predicates);
  let failed_program =
    checked
      "pred failed(integer::out) is det.\n\
       pred consumer(integer::in) is det.\n\
       failed(X) :- failed(X), consumer(X).\n"
  in
  let failed_rule = only_rule failed_program "failed" in
  let failed_program =
    List.map
      (fun (statement : C.statement) ->
        match statement.form with
        | C.Rule rule when String.equal rule.head.predicate "failed" ->
            {
              statement with
              form = C.Rule { failed_rule with body = [ List.nth rule.body 1 ] };
            }
        | C.Predicate _ | C.Fact _ | C.Rule _ | C.Query _ -> statement)
      failed_program
  in
  let failed =
    match P.plan ~bounds:(bounds (names failed_program)) failed_program with
    | Ok _ -> assert_failure "transformed blocked program unexpectedly planned"
    | Error error -> error
  in
  assert_error "CLOG-E2301" failed;
  let third = planned "pred third(integer::out) is det.\n" |> snd in
  assert_equal [ "third" ] (List.map (fun item -> item.P.name) third.predicates)

let test_legacy_characterizations_remain _ =
  let reversed =
    match
      C.check_program
        (parse
           "pred produce(integer::out) is det.\n\
            pred consume(integer::in) is det.\n\
            consume(X) :- consume(X), produce(X).\n")
    with
    | Ok _ -> assert_failure "reversed source order unexpectedly checked"
    | Error error -> error
  in
  assert_equal "CLOG-E2003" reversed.code;
  let relcore_plan = R.explain_plan [ R.rule_signer_role ] in
  assert_equal relcore_plan (R.explain_plan [ R.rule_signer_role ]);
  let compiled =
    Cabol_cardalog.Surface.compile "FACT payment(1).\nTHRESHOLD 1.\n"
  in
  assert_bool "legacy Surface.compile artifacts present"
    (Option.is_some compiled.artifacts)

let suite =
  "planner"
  >::: [
         "acyclic graph and spans" >:: test_acyclic_graph_and_spans;
         "positive recursion deferred" >:: test_positive_recursion_is_deferred;
         "negative dependency strata" >:: test_negative_dependency_stratifies;
         "direct negative cycle span" >:: test_direct_negative_cycle_span;
         "mixed negative cycle" >:: test_mixed_negative_cycle_is_deterministic;
         "statement reordering" >:: test_statement_reordering_is_immutable;
         "goal-signature scheduling" >:: test_reversed_body_schedules_by_goal_signature;
         "missing producer span" >:: test_missing_producer_points_to_input;
         "bounds and fallback spans" >:: test_bounds_and_fallback_spans;
         "transformed undeclared goal" >:: test_transformed_undeclared_goal_is_located;
         "complete explain" >:: test_explain_is_complete_and_deterministic;
         "state isolation" >:: test_repeated_programs_have_no_state_leakage;
         "legacy characterizations" >:: test_legacy_characterizations_remain;
       ]

let () = run_test_tt_main suite
