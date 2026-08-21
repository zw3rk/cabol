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

let source_plan ?(filename = "planner-source.clog") predicate_names source =
  match
    P.plan_source ~filename ~bounds:(bounds predicate_names) source
  with
  | Ok plan -> plan
  | Error error -> assert_failure (P.format_error error)

let source_error ?(filename = "planner-source.clog") predicate_names source =
  match
    P.plan_source ~filename ~bounds:(bounds predicate_names) source
  with
  | Ok _ -> assert_failure "expected source planning error"
  | Error error -> error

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

let syntax_rule_located ?(filename = "planner.clog") source =
  match
    List.find_map
      (fun (statement : S.statement S.located) ->
        match statement.node with
        | S.Rule _ -> Some statement
        | S.Predicate _ | S.Fact _ | S.Query _ -> None)
      (parse ~filename source)
  with
  | Some statement -> statement
  | None -> assert_failure "missing syntax rule"

let syntax_rule ?(filename = "planner.clog") source =
  match (syntax_rule_located ~filename source).node with
  | S.Rule rule -> rule
  | S.Predicate _ | S.Fact _ | S.Query _ -> assert_failure "missing syntax rule"

let planned_rule plan name =
  match List.find (fun rule -> String.equal rule.P.head.predicate name) plan.P.rules with
  | rule -> rule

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

let test_source_consumer_before_producer _ =
  let source =
    "pred consume(integer::in) is det.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- consume(X), produce(X).\n"
  in
  let plan =
    source_plan ~filename:"consumer-first-source.clog"
      [ "consume"; "produce"; "result" ] source
  in
  let rule = planned_rule plan "result" in
  assert_equal [ "produce"; "consume" ]
    (List.map (fun goal -> goal.P.goal.atom.predicate) rule.goals);
  assert_equal [ 1; 0 ] (List.map (fun goal -> goal.P.source_index) rule.goals);
  assert_equal [ []; [ "X" ] ]
    (List.map (fun goal -> goal.P.binding_before) rule.goals);
  assert_equal [ [ "X" ]; [ "X" ] ]
    (List.map (fun goal -> goal.P.binding_after) rule.goals)

let test_source_producer_first_has_same_declarative_meaning _ =
  let consumer_first =
    "pred consume(integer::in) is det.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- consume(X), produce(X).\n"
  in
  let producer_first =
    "pred consume(integer::in) is det.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- produce(X), consume(X).\n"
  in
  let first =
    source_plan [ "consume"; "produce"; "result" ] consumer_first
  in
  let second =
    source_plan [ "consume"; "produce"; "result" ] producer_first
  in
  let dependency_shape plan =
    List.map
      (fun edge -> (edge.P.caller, edge.P.callee, edge.P.polarity))
      plan.P.dependencies
  in
  let predicate_shape plan =
    List.map
      (fun item ->
        (item.P.name, item.P.determinism, item.P.scc_id, item.P.stratum,
         item.P.finite_bound))
      plan.P.predicates
  in
  let scc_shape plan =
    List.map (fun scc -> (scc.P.members, scc.P.stratum)) plan.P.sccs
  in
  let schedule_shape plan =
    let rule = planned_rule plan "result" in
    List.map
      (fun goal ->
        (goal.P.goal.atom.predicate, goal.P.binding_before, goal.P.binding_after))
      rule.P.goals
  in
  assert_equal (dependency_shape first) (dependency_shape second);
  assert_equal (predicate_shape first) (predicate_shape second);
  assert_equal (scc_shape first) (scc_shape second);
  assert_equal (schedule_shape first) (schedule_shape second)

let test_source_mode_failures_are_planner_errors _ =
  let missing_source =
    "pred consume(integer::in) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- consume(X).\n"
  in
  let missing_rule = syntax_rule ~filename:"planner-source.clog" missing_source in
  let missing_term =
    (List.hd (List.hd missing_rule.body).node.atom.node.arguments).span
  in
  let missing =
    source_error [ "consume"; "result" ] missing_source
  in
  assert_error "CLOG-E2301" missing;
  assert_span missing_term missing.span;
  let unsafe_source =
    "pred known(integer::in) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- known(1).\n"
  in
  let unsafe_rule = syntax_rule ~filename:"planner-source.clog" unsafe_source in
  let unsafe_head = (List.hd unsafe_rule.head.node.arguments).span in
  let unsafe = source_error [ "known"; "result" ] unsafe_source in
  assert_error "CLOG-E2301" unsafe;
  assert_span unsafe_head unsafe.span

let test_source_queries_remain_strict _ =
  let consumer_first =
    "pred consume(integer::in) is det.\n\
     pred produce(integer::out) is det.\n\
     ?- consume(X), produce(X).\n"
  in
  let query_term source =
    match
      List.find_map
        (fun (statement : S.statement S.located) ->
          match statement.node with
          | S.Query (goal :: _) ->
              Some (List.hd goal.node.atom.node.arguments).span
          | S.Predicate _ | S.Fact _ | S.Rule _ | S.Query [] -> None)
        (parse ~filename:"strict-query.clog" source)
    with
    | Some span -> span
    | None -> assert_failure "missing query term"
  in
  let consumer_error =
    source_error ~filename:"strict-query.clog" [ "consume"; "produce" ]
      consumer_first
  in
  assert_error "CLOG-E2003" consumer_error;
  assert_span (query_term consumer_first) consumer_error.span;
  let unsafe_negative =
    "pred blocked(integer::in) is semidet.\n\
     ?- not blocked(X).\n"
  in
  let negative_error =
    source_error ~filename:"strict-query.clog" [ "blocked" ] unsafe_negative
  in
  assert_error "CLOG-E2006" negative_error;
  assert_span (query_term unsafe_negative) negative_error.span

let test_source_pipeline_preserves_checked_validation _ =
  let undeclared_source =
    "pred result(integer::out) is det.\n\
     result(X) :- missing(X).\n"
  in
  let undeclared_rule = syntax_rule ~filename:"source-validation.clog" undeclared_source in
  let undeclared_predicate =
    (List.hd undeclared_rule.body).node.atom.node.predicate.span
  in
  let undeclared =
    source_error ~filename:"source-validation.clog" [ "result" ]
      undeclared_source
  in
  assert_error "CLOG-E2001" undeclared;
  assert_span undeclared_predicate undeclared.span;
  let arity_source =
    "pred p(integer::in, integer::in) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- p(X, X).\n"
  in
  let arity_program = parse ~filename:"source-validation.clog" arity_source in
  let malformed_arity_program =
    List.map
      (fun (statement : S.statement S.located) ->
        match statement.node with
        | S.Rule rule when String.equal rule.head.node.predicate.node "result" ->
            let goal = List.hd rule.body in
            let atom = goal.node.atom in
            let malformed_goal =
              {
                goal with
                node =
                  {
                    goal.node with
                    atom =
                      {
                        atom with
                        node =
                          {
                            atom.node with
                            arguments = [ List.hd atom.node.arguments ];
                          };
                      };
                  };
              }
            in
            { statement with node = S.Rule { rule with body = [ malformed_goal ] } }
        | S.Predicate _ | S.Fact _ | S.Rule _ | S.Query _ -> statement)
      arity_program
  in
  let arity_error =
    match C.check_declarative_program malformed_arity_program with
    | Ok _ -> assert_failure "declarative checker accepted malformed arity"
    | Error error -> error
  in
  assert_equal "CLOG-E2002" arity_error.C.code;
  let arity_rule = syntax_rule ~filename:"source-validation.clog" arity_source in
  assert_span
    (List.hd arity_rule.body).node.atom.node.predicate.span
    arity_error.span;
  let type_source =
    "pred p(string::in) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- p(1).\n"
  in
  let type_rule = syntax_rule ~filename:"source-validation.clog" type_source in
  let type_error =
    source_error ~filename:"source-validation.clog" [ "p"; "result" ] type_source
  in
  assert_error "CLOG-E2002" type_error;
  assert_span
    (List.hd (List.hd type_rule.body).node.atom.node.arguments).span
    type_error.span

let test_source_negative_goals_are_scheduled_by_groundness _ =
  let source =
    "pred blocked(integer::in, integer::in) is semidet.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- not blocked(X, Y), produce(X), produce(Y).\n"
  in
  let plan = source_plan [ "blocked"; "produce"; "result" ] source in
  let rule = planned_rule plan "result" in
  assert_equal [ "produce"; "produce"; "blocked" ]
    (List.map (fun goal -> goal.P.goal.atom.predicate) rule.goals);
  assert_equal [ []; [ "X" ]; [ "X"; "Y" ] ]
    (List.map (fun goal -> goal.P.binding_before) rule.goals);
  let impossible_source =
    "pred blocked(integer::in, integer::in) is semidet.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- not blocked(X, Y), produce(Y).\n"
  in
  let impossible_rule =
    syntax_rule ~filename:"planner-source.clog" impossible_source
  in
  let negative_term =
    (List.hd (List.hd impossible_rule.body).node.atom.node.arguments).span
  in
  let impossible =
    source_error [ "blocked"; "produce"; "result" ] impossible_source
  in
  assert_error "CLOG-E2301" impossible;
  assert_span negative_term impossible.span;
  let out_negative_source =
    "pred produce(integer::out) is det.\n\
     pred blocked(integer::out) is semidet.\n\
     pred result(integer::out) is det.\n\
     result(X) :- produce(X), not blocked(X).\n"
  in
  let out_negative =
    source_error [ "produce"; "blocked"; "result" ] out_negative_source
  in
  assert_error "CLOG-E2301" out_negative;
  assert_span
    (let rule = syntax_rule ~filename:"planner-source.clog" out_negative_source in
     (List.hd (List.nth rule.body 1).node.atom.node.arguments).span)
    out_negative.span

let test_source_rule_before_declarations_preserves_locations _ =
  let filename = "late-declarations.clog" in
  let source =
    "result(X) :- produce(X), consume(X).\n\
     pred consume(integer::in) is semidet.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is multi.\n"
  in
  let plan =
    source_plan ~filename [ "consume"; "produce"; "result" ] source
  in
  let syntax_statement = syntax_rule_located ~filename source in
  let syntax_rule =
    match syntax_statement.node with
    | S.Rule rule -> rule
    | S.Predicate _ | S.Fact _ | S.Query _ -> assert_failure "missing syntax rule"
  in
  let rule = planned_rule plan "result" in
  assert_equal syntax_statement.span rule.P.span;
  assert_equal [ "produce"; "consume" ]
    (List.map (fun goal -> goal.P.goal.atom.predicate) rule.P.goals);
  List.iter
    (fun goal ->
      assert_equal
        (List.nth syntax_rule.body goal.P.source_index).span
        goal.P.goal.span)
    rule.P.goals;
  List.iter
    (fun edge ->
      assert_bool "dependency span is not an original goal span"
        (List.exists
           (fun (goal : S.goal S.located) -> goal.span = edge.P.goal_span)
           syntax_rule.body))
    plan.P.dependencies;
  let declaration_span name =
    match
      List.find_map
        (fun (statement : S.statement S.located) ->
          match statement.node with
          | S.Predicate declaration
            when String.equal declaration.name.node name -> Some statement.span
          | S.Predicate _ | S.Fact _ | S.Rule _ | S.Query _ -> None)
        (parse ~filename source)
    with
    | Some span -> span
    | None -> assert_failure ("missing declaration " ^ name)
  in
  assert_equal (declaration_span "consume")
    (predicate plan "consume").P.declaration_span;
  assert_equal (declaration_span "produce")
    (predicate plan "produce").P.declaration_span;
  assert_equal (declaration_span "result")
    (predicate plan "result").P.declaration_span;
  assert_equal C.Semidet (predicate plan "consume").P.determinism;
  assert_equal C.Det (predicate plan "produce").P.determinism;
  assert_equal C.Multi (predicate plan "result").P.determinism

let test_source_bounds_preserve_z_and_existing_errors _ =
  let source =
    "pred alpha(integer::out) is det.\n\
     pred beta(integer::out) is det.\n"
  in
  let huge = Z.of_string "92233720368547758081234567890" in
  let successful =
    match
      P.plan_source ~bounds:
        [
          { P.predicate = "alpha"; maximum = Z.zero };
          { P.predicate = "beta"; maximum = huge };
        ]
        source
    with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  assert_equal Z.zero (predicate successful "alpha").P.finite_bound;
  assert_equal huge (predicate successful "beta").P.finite_bound;
  let error_with bounds =
    match P.plan_source ~bounds source with
    | Ok _ -> assert_failure "expected bounds error"
    | Error error -> error
  in
  assert_error "CLOG-E2302"
    (error_with [ { P.predicate = "alpha"; maximum = Z.zero } ]);
  assert_error "CLOG-E2303"
    (error_with
       [
         { P.predicate = "alpha"; maximum = Z.zero };
         { P.predicate = "beta"; maximum = Z.zero };
         { P.predicate = "unknown"; maximum = Z.zero };
       ]);
  assert_error "CLOG-E2303"
    (error_with
       [
         { P.predicate = "alpha"; maximum = Z.of_int (-1) };
         { P.predicate = "beta"; maximum = Z.zero };
       ]);
  assert_error "CLOG-E2303"
    (error_with
       [
         { P.predicate = "alpha"; maximum = Z.zero };
         { P.predicate = "alpha"; maximum = Z.of_int 1 };
         { P.predicate = "beta"; maximum = Z.zero };
       ])

let test_source_tie_break_and_explain _ =
  let source =
    "pred consume(integer::out) is det.\n\
     pred seed(integer::out) is det.\n\
     pred result(integer::in) is det.\n\
     result(X) :- consume(X), seed(Y).\n"
  in
  let plan = source_plan [ "consume"; "seed"; "result" ] source in
  let rule = planned_rule plan "result" in
  assert_equal [ "consume"; "seed" ]
    (List.map (fun goal -> goal.P.goal.atom.predicate) rule.P.goals);
  assert_equal [ 0; 1 ] (List.map (fun goal -> goal.P.source_index) rule.P.goals);
  let explanation = P.explain plan in
  assert_contains explanation
    "scheduler tie-break: among independently runnable goals, the earliest original source index wins";
  assert_contains explanation "0:consume/Positive"

let test_legacy_checker_still_rejects_consumer_first _ =
  let filename = "legacy-consumer-first.clog" in
  let source =
    "pred consume(integer::in) is det.\n\
     pred produce(integer::out) is det.\n\
     pred result(integer::out) is det.\n\
     result(X) :- consume(X), produce(X).\n"
  in
  let syntax = parse ~filename source in
  let consumer_term =
    let rule = syntax_rule ~filename source in
    (List.hd (List.hd rule.body).node.atom.node.arguments).span
  in
  match C.check_program syntax with
  | Ok _ -> assert_failure "legacy checker accepted consumer-first source"
  | Error error ->
      assert_equal "CLOG-E2003" error.C.code;
      assert_span consumer_term error.span

let test_source_pipeline_is_reentrant_and_parse_errors_are_stable _ =
  let first_source = "pred first(integer::out) is det.\n" in
  let second_source = "pred second(string::in) is semidet.\n" in
  let first =
    source_plan [ "first" ] first_source
  in
  let failure =
    source_error [ "missing"; "result" ]
      "pred missing(integer::in) is det.\n\
       pred result(integer::out) is det.\n\
       result(X) :- missing(X).\n"
  in
  let second = source_plan [ "second" ] second_source in
  let first_again = source_plan [ "first" ] first_source in
  assert_equal (P.explain first) (P.explain first_again);
  assert_error "CLOG-E2301" failure;
  assert_equal [ "second" ]
    (List.map (fun item -> item.P.name) second.P.predicates);
  let parse_failure =
    source_error ~filename:"bad-source.clog" []
      "pred broken(integer::in) is det\n"
  in
  assert_error "CLOG-E2100" parse_failure;
  assert_equal "bad-source.clog" parse_failure.P.span.start_pos.filename

let test_explain_documents_normal_source_pipeline _ =
  let plan =
    source_plan [ "produce" ]
      "pred produce(integer::out) is det.\n"
  in
  let explanation = P.explain plan in
  assert_contains explanation
    "source pipeline available: Planner.plan_source = Syntax.parse -> \
     Checked.check_declarative_program -> Planner.plan";
  assert_bool "explain still claims transformed IR is required"
    (not (contains explanation "transformed located IR"))
  ;
  let direct_explanation =
    let _program, direct_plan = planned "pred produce(integer::out) is det.\n" in
    P.explain direct_plan
  in
  assert_contains direct_explanation
    "source pipeline available: Planner.plan_source = Syntax.parse -> \
     Checked.check_declarative_program -> Planner.plan";
  assert_bool "direct plan claims source provenance"
    (not (contains direct_explanation "pipeline: Syntax.parse"))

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
      "semantic relation multiplicity (extensional source-fact SET/BAG admission only): Supported";
      "det bag semantics: declaration metadata plus extensional source-fact admission only; planner does not validate determinism against bag solution counts, execute rules, or analyze duplicate rule derivations";
      "semantic rule-solution multiplicity: Deferred";
      "semantic stable row identity (broad transaction/semantic identity): Deferred";
      "semantic source-fact row identity (location-bound/stable only for unchanged source): Supported";
      "semantic transaction/ledger row identity: Deferred";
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

(** MINUS: a declared finite bound of 9 is not teaching overflow. *)
let test_finite_bound_nine_is_not_teaching_overflow _ =
  let source =
    "pred alpha(integer::out) is det.\n\
     pred beta(integer::out) is det.\n"
  in
  match
    P.plan_source
      ~bounds:
        [ { P.predicate = "alpha"; maximum = Z.of_int 9 };
          { P.predicate = "beta"; maximum = Z.of_int 9 } ]
      source
  with
  | Error error -> assert_failure (P.format_error error)
  | Ok plan ->
      assert_equal ~printer:Z.to_string (Z.of_int 9)
        (predicate plan "alpha").P.finite_bound;
      assert_equal ~printer:Z.to_string (Z.of_int 9)
        (predicate plan "beta").P.finite_bound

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
         "source consumer before producer" >:: test_source_consumer_before_producer;
         "source producer-first equivalence"
           >:: test_source_producer_first_has_same_declarative_meaning;
         "source mode failures" >:: test_source_mode_failures_are_planner_errors;
         "source queries remain strict" >:: test_source_queries_remain_strict;
         "source checked validation" >:: test_source_pipeline_preserves_checked_validation;
         "source negative scheduling"
           >:: test_source_negative_goals_are_scheduled_by_groundness;
         "source declarations after rule"
           >:: test_source_rule_before_declarations_preserves_locations;
         "source bounds" >:: test_source_bounds_preserve_z_and_existing_errors;
         "source tie-break" >:: test_source_tie_break_and_explain;
         "legacy checker source order"
           >:: test_legacy_checker_still_rejects_consumer_first;
         "source reentrancy" >:: test_source_pipeline_is_reentrant_and_parse_errors_are_stable;
         "source explain" >:: test_explain_documents_normal_source_pipeline;
         "complete explain" >:: test_explain_is_complete_and_deterministic;
         "state isolation" >:: test_repeated_programs_have_no_state_leakage;
         "legacy characterizations" >:: test_legacy_characterizations_remain;
         "finite bound 9 is not teaching overflow"
         >:: test_finite_bound_nine_is_not_teaching_overflow;
       ]

let () = run_test_tt_main suite
