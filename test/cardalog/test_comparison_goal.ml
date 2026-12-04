open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types

let parse_ok ?(filename = "comparison.clog") source =
  match S.parse ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let declarative_ok source =
  match C.check_declarative_program (parse_ok source) with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let assert_error code source
    (check : S.program -> (C.program, C.error) result) =
  match check (parse_ok source) with
  | Ok _ -> assert_failure ("accepted invalid comparison: " ^ source)
  | Error error ->
      assert_equal ~printer:(fun value -> value) code error.code

let assert_position position line column =
  assert_equal line position.S.line;
  assert_equal column position.S.column

let find_comparison_goal program =
  let rec statements = function
    | [] -> assert_failure "comparison goal not found"
    | ({ S.node = S.Rule rule; _ } : S.statement S.located) :: _ ->
        (match
           List.find_opt
             (fun (goal : S.goal S.located) -> goal.node.comparison <> None)
             rule.body
         with
        | Some goal -> goal
        | None -> assert_failure "comparison goal not found in rule")
    | _ :: rest -> statements rest
  in
  statements program

let test_parse_pretty_and_spans _ =
  let source =
    "pred p(integer::out) is semidet.\n\n\
     p(Count) :- Count >= 2.\n"
  in
  let program = parse_ok source in
  let pretty = S.pretty program in
  assert_equal "pred p(integer::out) is semidet.\np(Count) :- Count >= 2."
    pretty;
  assert_equal pretty (S.pretty (parse_ok pretty));
  let goal = find_comparison_goal program in
  match goal.S.node.comparison with
  | Some comparison ->
      assert_equal ">="
        (match comparison.S.node.operator.node with
        | S.Greater_equal -> ">="
        | S.Less_equal -> "<=" );
      assert_position comparison.S.node.left.span.start_pos 3 13;
      assert_position comparison.S.node.left.span.end_pos 3 18;
      assert_position comparison.S.node.operator.span.start_pos 3 19;
      assert_position comparison.S.node.operator.span.end_pos 3 21;
      assert_position comparison.S.node.right.span.start_pos 3 22;
      assert_position comparison.S.node.right.span.end_pos 3 23;
      assert_equal goal.span comparison.span
  | None -> assert_failure "comparison marker missing"

let test_less_equal_parse_and_bare_less_diagnostic _ =
  let source =
    "pred p(integer::out) is semidet.\n\n\
     p(Count) :- 2 <= Count.\n"
  in
  let program = parse_ok source in
  assert_equal "pred p(integer::out) is semidet.\np(Count) :- 2 <= Count."
    (S.pretty program);
  assert_equal (S.pretty program) (S.pretty (parse_ok (S.pretty program)));
  let goal = find_comparison_goal program in
  (match goal.S.node.comparison with
   | Some comparison ->
       assert_equal S.Less_equal comparison.S.node.operator.node;
       assert_position comparison.S.node.left.span.start_pos 3 13;
       assert_position comparison.S.node.left.span.end_pos 3 14;
       assert_position comparison.S.node.operator.span.start_pos 3 15;
       assert_position comparison.S.node.operator.span.end_pos 3 17;
       assert_position comparison.S.node.right.span.start_pos 3 18;
       assert_position comparison.S.node.right.span.end_pos 3 23;
       assert_equal goal.span comparison.span
   | None -> assert_failure "less-equal comparison marker missing");
  match S.parse ~filename:"bare-less.clog"
          "pred p(integer::out) is semidet.\np(Count) :- 2 < Count.\n" with
  | Ok _ -> assert_failure "accepted bare `<`"
  | Error error ->
      assert_equal 2 error.S.span.start_pos.line;
      assert_equal 15 error.S.span.start_pos.column;
      assert_equal
        "invalid character `<`: expected the `<=` comparison operator"
        error.S.message

let test_less_equal_is_checked_and_planned _ =
  let source =
    "pred seed(integer::out) is nondet.\n\
     pred result(integer::out) is semidet.\n\
     seed(2).\n\
     result(Count) :- seed(Count), 2 <= Count.\n"
  in
  let checked = declarative_ok source in
  let bounds =
    [ { P.predicate = "seed"; maximum = Z.of_int 4 };
      { P.predicate = "result"; maximum = Z.of_int 4 } ]
  in
  let planned =
    match P.plan ~bounds checked with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  let comparison =
    match planned.P.rules with
    | [ rule ] ->
        List.find_opt
          (fun (goal : P.scheduled_goal) -> Option.is_some goal.comparison_evidence)
          rule.goals
    | _ -> assert_failure "expected one planned result rule"
  in
  match comparison with
  | Some goal ->
      assert_equal [ "Count" ] goal.binding_before;
      assert_equal [ "Count" ] goal.binding_after;
      (match goal.comparison_evidence with
       | Some evidence -> assert_equal S.Less_equal evidence.operator
       | None -> assert_failure "missing <= evidence")
  | None -> assert_failure "planner did not schedule <= comparison"

let test_checked_failures _ =
  assert_error "CLOG-E2003"
    "pred p(integer::out) is semidet.\np(X) :- X >= 1.\n"
    C.check_program;
  assert_error "CLOG-E2011"
    "pred p(integer::out) is semidet.\np(X) :- _ >= 1.\n"
    C.check_program;
  assert_error "CLOG-E2008"
    "pred p(integer::out) is semidet.\np(X) :- pair(1) >= 1.\n"
    C.check_program;
  assert_error "CLOG-E2026"
    "pred p(integer::out) is semidet.\np(X) :- not X >= 1.\n"
    C.check_program;
  assert_error "CLOG-E2004"
    "pred p(string::out) is semidet.\np(X) :- X >= 1.\n"
    C.check_program

let test_declarative_checker_is_neutral_but_planner_schedules _ =
  let source =
    "pred seed(integer::out) is nondet.\n\
     pred result(integer::out) is semidet.\n\
     seed(2).\n\
     result(Count) :- Count >= 2, count(seed(_), Count).\n"
  in
  let checked = declarative_ok source in
  let bounds =
    [ { P.predicate = "seed"; maximum = Z.of_int 4 };
      { P.predicate = "result"; maximum = Z.of_int 4 } ]
  in
  let plan =
    match P.plan ~bounds checked with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  let rule =
    match plan.P.rules with
    | [ rule ] -> rule
    | _ -> assert_failure "expected one planned rule"
  in
  let comparison =
    List.find_opt
      (fun (goal : P.scheduled_goal) -> Option.is_some goal.comparison_evidence)
      rule.goals
  in
  match comparison with
  | None -> assert_failure "planner did not schedule comparison"
  | Some goal ->
      assert_equal 0 goal.source_index;
      assert_equal [ "Count" ] goal.binding_before;
      assert_equal [ "Count" ] goal.binding_after;
      assert_bool "comparison has no aggregate evidence"
        (goal.aggregate_evidence = None);
      assert_bool "explain names and records comparison"
        (try
           ignore (Str.search_forward (Str.regexp_string "Comparison(left=Count:integer")
             (P.explain plan) 0);
           true
         with Not_found -> false)

let execution_source threshold =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred seed(integer::out) is nondet.\n\
     pred total(integer::out) is semidet.\n\
     seed(1).\n\
     seed(2).\n\
     total(Count) :- count(seed(_), Count), Count >= %s.\n"
    threshold

let bounds_for source =
  let checked = declarative_ok source in
  List.filter_map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Predicate declaration ->
          Some { P.predicate = declaration.name; maximum = Z.of_int 16 }
      | C.Fact _ | C.Rule _ | C.Query _ -> None)
    checked

let analyze source =
  match
    R.analyze_source ~filename:"comparison.clog" ~bounds:(bounds_for source)
      ~signatories:[] source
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
      result.E.relations
  with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let integer_rows result name =
  List.filter_map
    (fun (row : E.row) ->
      match row.values with
      | [ F.Integer value ] -> Some value
      | _ -> None)
    (relation result name).rows

let contains text needle =
  try ignore (Str.search_forward (Str.regexp_string needle) text 0); true
  with Not_found -> false

let test_true_equality_false_huge_negative _ =
  let huge = "92233720368547758081234567890" in
  let source =
    Printf.sprintf
      "pred tx_signatory(payment_key_hash::out) is nondet.\n\
       pred ge(integer::out) is nondet.\n\
       ge(5) :- 5 >= 5.\n\
       ge(6) :- 6 >= 5.\n\
       ge(4) :- 4 >= 5.\n\
       ge(%s) :- %s >= 5.\n\
       ge(-1) :- -1 >= -2.\n\
       ge(-2) :- -2 >= -1.\n"
      huge huge
  in
  let result = execute source in
  assert_equal
    [ Z.of_int 5; Z.of_int 6; Z.of_string huge; Z.of_int (-1) ]
    (integer_rows result "ge");
  let checks = result.E.comparison_checks in
  assert_equal 6 (List.length checks);
  assert_bool "false comparison is recorded"
    (List.exists
       (fun (check : E.comparison_check) ->
         not check.passed && Z.equal check.left (Z.of_int 4))
       checks);
  assert_bool "huge comparison remains exact"
    (List.exists
       (fun (check : E.comparison_check) ->
         check.passed && Z.equal check.left (Z.of_string huge))
       checks)

let test_less_equal_exact_and_explain _ =
  let huge = "92233720368547758081234567890" in
  let source =
    Printf.sprintf
      "pred tx_signatory(payment_key_hash::out) is nondet.\n\
       pred le(integer::out) is nondet.\n\
       le(-1) :- -1 <= 0.\n\
       le(0) :- 0 <= 0.\n\
       le(1) :- 1 <= 0.\n\
       le(%s) :- %s <= %s.\n\
       le(-%s) :- -%s <= -%s.\n\
       le(999) :- %s <= -%s.\n"
      huge huge huge huge huge huge huge huge
  in
  let result = execute source in
  assert_equal
    [ Z.of_int (-1); Z.zero; Z.of_string huge; Z.neg (Z.of_string huge) ]
    (integer_rows result "le");
  assert_bool "all <= checks retain their operator"
    (List.for_all
       (fun (check : E.comparison_check) -> check.operator = S.Less_equal)
       result.comparison_checks);
  assert_bool "false <= comparison is recorded"
    (List.exists
       (fun (check : E.comparison_check) ->
         not check.passed && Z.equal check.left (Z.of_string huge))
       result.comparison_checks);
  assert_bool "explain includes <= observation and proof row id"
    (let explanation = E.explain result in
     contains explanation "comparison-observation left=0 operator=<="
     && contains explanation "comparison:<=:left=")

let test_comparison_feeds_following_goal_head_and_provenance _ =
  let source =
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred seed(integer::out) is nondet.\n\
     pred consume(integer::in) is det.\n\
     pred total(integer::out) is semidet.\n\
     seed(1).\n\
     seed(2).\n\
     consume(2).\n\
     total(Count) :- count(seed(_), Count), Count >= 2, consume(Count).\n"
  in
  let result = execute source in
  assert_equal [ Z.of_int 2 ] (integer_rows result "total");
  assert_equal 1 (List.length result.E.comparison_checks);
  (match (relation result "total").rows with
  | [ { E.proof = E.Rule_application { goals; _ }; _ } ] ->
      assert_bool "comparison contributes a provenance witness"
        (List.exists
           (fun (goal : E.goal_witness) ->
             goal.predicate = "<comparison>"
             && Option.is_some goal.comparison_observation)
           goals)
  | _ -> assert_failure "expected one derived total row");
  let explanation = E.explain result in
  assert_bool "explain includes comparison observation"
    (try
       ignore
         (Str.search_forward (Str.regexp_string "comparison-observation") explanation 0);
       true
     with Not_found -> false)

let test_false_threshold_yields_no_solution _ =
  let result = execute (execution_source "3") in
  assert_equal [] (integer_rows result "total");
  assert_bool "false threshold is observed"
    (List.exists
       (fun (check : E.comparison_check) -> not check.passed)
       (result : E.t).comparison_checks)

(* FAM-2 (lane 91): typed key positions take 56-hex string literals,
   never free atoms. Short fixture names are zero-padded to 28 bytes. *)
let pad28 name =
  let length = String.length name in
  if length = 0 || length >= 28 then failwith "fixture key must be 1-27 bytes";
  name ^ String.make (28 - length) '\000'

let hex_of_bytes bytes =
  let buffer = Buffer.create (String.length bytes * 2) in
  String.iter
    (fun c -> Buffer.add_string buffer (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buffer

let key_lit name = "\"" ^ hex_of_bytes (pad28 name) ^ "\""

let canonical_multisig_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred required_signer(payment_key_hash::in) is semidet.\n\
   pred present(payment_key_hash::out) is nondet.\n\
   pred threshold_met(integer::out) is semidet.\n\
   required_signer("
  ^ key_lit "alice" ^ ").\n\
   required_signer("
  ^ key_lit "alice" ^ ").\n\
   required_signer("
  ^ key_lit "bob" ^ ").\n\
   required_signer("
  ^ key_lit "carol" ^ ").\n\
   present(Pkh) :- required_signer(Pkh), tx_signatory(Pkh).\n\
   threshold_met(Count) :- count(present(_), Count), Count >= 2.\n"

let execute_multisig signatories =
  match
    R.analyze_source ~filename:"fc03-comparison.clog"
      ~bounds:
        [ { P.predicate = "tx_signatory"; maximum = Z.of_int 16 };
          { P.predicate = "required_signer"; maximum = Z.of_int 16 };
          { P.predicate = "present"; maximum = Z.of_int 16 };
          { P.predicate = "threshold_met"; maximum = Z.one } ]
      ~signatories:
        (List.map
           (fun name -> T.Pub_key_hash.of_string (pad28 name))
           signatories)
      canonical_multisig_source
  with
  | Error error -> assert_failure (R.format_error error)
  | Ok analysis -> (
      match E.execute analysis with
      | Ok result -> result
      | Error error -> assert_failure (E.format_error error))

let test_canonical_multisig_relational_seam _ =
  let accepted = execute_multisig [ "mallory"; "alice"; "alice"; "bob" ] in
  assert_equal [ Z.of_int 2 ] (integer_rows accepted "threshold_met");
  assert_equal 2 (List.length (relation accepted "present").rows);
  let present_rule =
    match
      List.find_opt
        (fun (rule : P.rule_plan) -> rule.head.predicate = "present")
        accepted.analysis.rules
    with
    | Some rule -> rule
    | None -> assert_failure "missing planned present rule"
  in
  assert_equal [ (1, "tx_signatory"); (0, "required_signer") ]
    (List.map
       (fun (goal : P.scheduled_goal) ->
         (goal.source_index, goal.goal.atom.predicate))
       present_rule.goals);
  let aggregate =
    match accepted.aggregate_checks with
    | [ check ] -> check
    | _ -> assert_failure "expected one canonical present Count observation"
  in
  assert_equal "present" aggregate.relation;
  assert_equal (Z.of_int 2) aggregate.count;
  assert_bool "threshold comparison observes the Reference Count"
    (List.exists
       (fun (check : E.comparison_check) ->
         check.passed && Z.equal check.left aggregate.count
         && Z.equal check.right (Z.of_int 2))
       accepted.comparison_checks);
  let rejected = execute_multisig [ "mallory"; "alice"; "alice" ] in
  assert_equal [] (integer_rows rejected "threshold_met");
  assert_bool "duplicate actual signer does not inflate the present Set"
    (List.exists
       (fun (check : E.comparison_check) ->
         not check.passed && Z.equal check.left Z.one)
       rejected.comparison_checks)

let test_authoritative_comparison_plan_rejects_forgery _ =
  let analysis = analyze (execution_source "2") in
  let comparison_goal goal = Option.is_some goal.P.comparison_evidence in
  let forge transform =
    let planner = analysis.R.planner in
    let rules =
      List.map
        (fun (rule : P.rule_plan) ->
          { rule with
            goals =
              List.map
                (fun goal -> if comparison_goal goal then transform goal else goal)
                rule.goals })
        planner.rules
    in
    E.execute { analysis with R.planner = { planner with P.rules = rules } }
  in
  let expect_plan_error label (result : (E.t, E.error) result) =
    match result with
    | Ok _ -> assert_failure (label ^ " was accepted")
    | Error error -> assert_equal ~msg:label "CLOG-E2617" error.code
  in
  expect_plan_error "missing comparison goal"
    (let planner = analysis.R.planner in
     let rules =
       List.map
         (fun (rule : P.rule_plan) ->
           { rule with goals = List.filter (fun goal -> not (comparison_goal goal)) rule.goals })
         planner.rules
     in
     E.execute { analysis with R.planner = { planner with P.rules = rules } });
  expect_plan_error "missing comparison evidence"
    (forge (fun goal -> { goal with comparison_evidence = None }));
  expect_plan_error "forged comparison span"
    (forge (fun goal ->
       match goal.comparison_evidence with
       | None -> goal
       | Some evidence ->
           { goal with
             comparison_evidence =
               Some { evidence with right_span = evidence.left_span } }));
  expect_plan_error "forged comparison binding"
    (forge (fun goal -> { goal with binding_before = [ "forged" ] }));
  expect_plan_error "forged comparison type"
    (forge (fun goal ->
       match goal.comparison_evidence with
       | None -> goal
       | Some evidence ->
           { goal with
             comparison_evidence = Some { evidence with left_type = C.String } }));
  expect_plan_error "forged comparison operator"
    (forge (fun goal ->
       match goal.comparison_evidence with
       | None -> goal
       | Some evidence ->
           { goal with
             comparison_evidence =
               Some { evidence with operator = S.Less_equal } }));
  expect_plan_error "forged comparison placeholder atom"
    (forge (fun goal ->
       let atom = goal.goal.atom in
       { goal with goal = { goal.goal with atom = { atom with predicate = "forged" } } }));
  expect_plan_error "reordered comparison goals"
    (let planner = analysis.R.planner in
     let rules =
       List.map
         (fun (rule : P.rule_plan) -> { rule with goals = List.rev rule.goals })
         planner.rules
     in
     E.execute { analysis with R.planner = { planner with P.rules = rules } });
  let first = execute (execution_source "2") in
  let second = execute (execution_source "2") in
  assert_equal (E.explain first) (E.explain second)

let suite =
  "comparison_goal"
  >::: [
         "parse pretty spans" >:: test_parse_pretty_and_spans;
         "less equal parse and diagnostic" >:: test_less_equal_parse_and_bare_less_diagnostic;
         "less equal checked and planned" >:: test_less_equal_is_checked_and_planned;
         "checked failures" >:: test_checked_failures;
         "planner scheduling" >:: test_declarative_checker_is_neutral_but_planner_schedules;
         "exact comparisons" >:: test_true_equality_false_huge_negative;
         "less equal exact and explain" >:: test_less_equal_exact_and_explain;
         "following goal and provenance" >:: test_comparison_feeds_following_goal_head_and_provenance;
         "false threshold" >:: test_false_threshold_yields_no_solution;
         "canonical multisig relational seam"
         >:: test_canonical_multisig_relational_seam;
         "authoritative validation" >:: test_authoritative_comparison_plan_rejects_forgery;
       ]

let () = run_test_tt_main suite
