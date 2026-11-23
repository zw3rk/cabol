open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module RT = Cabol_cardalog.Reference_runtime
module P = Cabol_cardalog.Planner
module F = Cabol_cardalog.Fact_catalog
module C = Cabol_cardalog.Checked
module T = Cabol_kernel.Types
module Tool = Cabol_cardalog.Cardalog_tooling.For_test

let tx = "pred tx_signatory(payment_key_hash::out) is nondet."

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

let analyze ?(bounds = [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 } ])
    ?(signatories = []) source =
  match
    R.analyze_source ~filename:"c4b.clog" ~bounds
      ~signatories:(List.map (fun name -> T.Pub_key_hash.of_string (pad28 name)) signatories) source
  with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let execute ?bounds ?signatories source =
  match E.execute (analyze ?bounds ?signatories source) with
  | Ok value -> value
  | Error error -> assert_failure (E.format_error error)

let expect_error ?(bounds = [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 } ])
    source code =
  match E.execute (analyze ~bounds source) with
  | Ok _ -> assert_failure ("accepted: " ^ source)
  | Error error -> assert_equal code error.E.code

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let relation result name =
  match List.find_opt
      (fun (relation : E.relation) -> String.equal relation.declaration.name name)
      result.E.relations with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let test_external_lookup_and_proof _ =
  let result = execute ~signatories:[ "aa"; "bb" ] tx in
  let rows =
    match E.lookup_by_inputs result ~predicate:"tx_signatory" ~inputs:[] with
    | Ok rows -> rows
    | Error error -> assert_failure (E.format_error error)
  in
  assert_equal 2 (List.length rows);
  List.iter
    (fun (row : E.row) ->
      match row.proof with
      | E.External_signatory { fixture_index; _ } ->
          assert_bool "external index is exact" (Z.geq fixture_index Z.zero)
      | E.Computed_sum _ | E.Validity_strict_before _ ->
          assert_failure "external lookup returned a computed proof"
      | E.Source_fact _ | E.External_typed _ | E.Negative_absence _
      | E.Rule_application _ ->
          assert_failure "external lookup returned a source proof")
    rows

let test_source_and_external_are_separate _ =
  let source =
    tx ^ "\npred ordinary(payment_key_hash::out) is nondet.\nordinary("
    ^ key_lit "alice" ^ ")."
  in
  let result =
    execute ~signatories:[ "alice" ]
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "ordinary"; maximum = Z.of_int 3 } ] source
  in
  let ordinary = relation result "ordinary" in
  let tx_relation = relation result "tx_signatory" in
  assert_equal 1 (List.length ordinary.rows);
  assert_equal 1 (List.length tx_relation.rows);
  (match ordinary.rows with
  | [ { proof = E.Source_fact _; _ } ] -> ()
  | _ -> assert_failure "ordinary fact lost Source_fact proof");
  (match tx_relation.rows with
  | [ { proof = E.External_signatory _; _ } ] -> ()
  | _ -> assert_failure "signatory lost External_signatory proof")

let test_lookup_validation _ =
  let source =
    tx ^ "\npred p(integer::in) is nondet.\np(1)."
  in
  let result =
    execute ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                      { P.predicate = "p"; maximum = Z.of_int 3 } ] source
  in
  (match E.lookup_by_inputs result ~predicate:"p" ~inputs:[] with
  | Ok _ -> assert_failure "wrong lookup arity accepted"
  | Error error -> assert_equal "CLOG-E2607" error.code);
  (match E.lookup_by_inputs result ~predicate:"p"
           ~inputs:[ F.String "1" ] with
  | Ok _ -> assert_failure "wrong lookup type accepted"
  | Error error -> assert_equal "CLOG-E2608" error.code)

let test_rejections _ =
  expect_error (tx ^ "\n?- tx_signatory(X).") "CLOG-E2601";
  let negated =
    tx ^ "\npred r(string::out) is nondet.\nr(\"x\").\n\
           pred q(string::in) is nondet.\nq(\"x\").\n\
           pred p(string::out) is nondet.\n\
           p(X) :- r(X), not q(X)."
  in
  ignore
    (execute
       ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                 { P.predicate = "q"; maximum = Z.of_int 3 };
                 { P.predicate = "r"; maximum = Z.of_int 3 };
                 { P.predicate = "p"; maximum = Z.of_int 3 } ]
       negated);
  let recursive =
    tx ^ "\npred p(integer::out) is nondet.\np(1).\np(X) :- p(X)."
  in
  expect_error ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                         { P.predicate = "p"; maximum = Z.of_int 3 } ]
    recursive "CLOG-E2603";
  let bag =
    tx ^ "\npred q(integer::out) is nondet.\npred p(integer::out) is nondet bag.\
           q(1).\np(X) :- q(X)."
  in
  expect_error ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                         { P.predicate = "p"; maximum = Z.of_int 3 };
                         { P.predicate = "q"; maximum = Z.of_int 3 } ]
    bag "CLOG-E2605"

let test_ground_negation_red _ =
  let source =
    tx
    ^ "\npred person(string::out) is multi.\n"
    ^ "pred blocked(string::in) is semidet.\n"
    ^ "pred safe(string::out) is multi.\n"
    ^ "person(\"alice\").\nperson(\"bob\").\nblocked(\"bob\").\nblocked(\"bob\").\n"
    ^ "safe(X) :- person(X), not blocked(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "person"; maximum = Z.of_int 3 };
      { P.predicate = "blocked"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let plan name =
    match List.find_opt (fun (p : P.predicate_plan) -> p.name = name)
            analysis.R.planner.predicates with
    | Some plan -> plan
    | None -> assert_failure ("missing predicate plan " ^ name)
  in
  assert_equal 0 (plan "person").stratum;
  assert_equal 0 (plan "blocked").stratum;
  assert_equal 1 (plan "safe").stratum;
  match E.execute analysis with
  | Error error -> assert_failure (E.format_error error)
  | Ok result ->
      match (relation result "safe").rows with
      | [ row ] -> assert_equal [ F.String "alice" ] row.values
      | rows -> assert_failure (Printf.sprintf "expected one safe row, found %d" (List.length rows))

let test_negation_witness_and_planner_reordering _ =
  let source =
    tx
    ^ "\npred person(string::out) is multi.\n"
    ^ "pred blocked(string::in) is semidet.\n"
    ^ "pred safe(string::out) is multi.\n"
    ^ "person(\"alice\").\nperson(\"bob\").\nblocked(\"bob\").\n"
    ^ "safe(X) :- not blocked(X), person(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "person"; maximum = Z.of_int 3 };
      { P.predicate = "blocked"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let rule =
    match List.find_opt (fun (rule : P.rule_plan) -> rule.head.predicate = "safe")
            analysis.R.planner.rules with
    | Some rule -> rule
    | None -> assert_failure "missing safe rule plan"
  in
  assert_equal [ 1; 0 ] (List.map (fun goal -> goal.P.source_index) rule.goals);
  assert_equal [ "person"; "blocked" ]
    (List.map (fun (goal : P.scheduled_goal) -> goal.goal.atom.predicate) rule.goals);
  (match List.rev rule.goals with
  | [ negative; _ ] -> assert_equal negative.binding_before negative.binding_after
  | _ -> assert_failure "safe schedule has the wrong number of goals");
  let first =
    match E.execute analysis with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  let second =
    match E.execute analysis with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  assert_equal (E.explain first) (E.explain second);
  assert_equal 1 (List.length (relation first "blocked").rows);
  match (relation first "safe").rows with
  | [ row ] ->
      assert_equal [ F.String "alice" ] row.values;
      (match row.proof with
      | E.Rule_application { goals; _ } ->
          (match goals with
          | [ positive; negative ] ->
              assert_equal "person" positive.predicate;
              assert_equal 1 positive.source_index;
              assert_equal "blocked" negative.predicate;
              assert_equal 0 negative.source_index;
              assert_equal 1 negative.scheduled_index;
              (match negative.proof with
              | E.Negative_absence
                  { predicate; grounded_tuple; source_index; scheduled_index;
                    goal_span; finite_bound; caller_stratum; callee_stratum;
                    inspected_row_ids } ->
                  assert_equal "blocked" predicate;
                  assert_equal [ F.String "alice" ] grounded_tuple;
                  assert_equal 0 source_index;
                  assert_equal 1 scheduled_index;
                  assert_equal negative.goal_span goal_span;
                  assert_equal (Z.of_int 3) finite_bound;
                  assert_equal 1 caller_stratum;
                  assert_equal 0 callee_stratum;
                  assert_equal
                    (List.map (fun (row : E.row) -> row.id) (relation first "blocked").rows)
                    inspected_row_ids
              | E.Source_fact _ | E.External_signatory _ | E.External_typed _
              | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
                assert_failure "absence witness was not explicit")
          | _ -> assert_failure "safe proof has the wrong witness count")
      | E.Source_fact _ | E.External_signatory _ | E.External_typed _
      | E.Negative_absence _ | E.Computed_sum _ | E.Validity_strict_before _ ->
        assert_failure "safe row lacks a rule proof")
  | rows -> assert_failure (Printf.sprintf "expected one safe row, found %d" (List.length rows))

let rec json_negative_absence = function
  | `Assoc fields ->
      (match List.assoc_opt "kind" fields with
      | Some (`String "negative_absence") -> Some fields
      | _ -> List.find_map (fun (_, value) -> json_negative_absence value) fields)
  | `List values -> List.find_map json_negative_absence values
  | `String _ | `Int _ | `Intlit _ | `Bool _ | `Float _ | `Null | `Tuple _ | `Variant _ -> None

let test_negation_json_witness _ =
  let source =
    tx
    ^ "\npred person(string::out) is multi.\n"
    ^ "pred blocked(string::in) is semidet.\n"
    ^ "pred safe(string::out) is multi.\n"
    ^ "person(\"alice\").\nsafe(X) :- not blocked(X), person(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "person"; maximum = Z.of_int 3 };
      { P.predicate = "blocked"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 } ]
  in
  let result = execute ~bounds source in
  let fields =
    match json_negative_absence (Tool.reference_json result) with
    | Some fields -> fields
    | None -> assert_failure "JSON omitted negative absence witness"
  in
  (match List.assoc_opt "predicate" fields with
  | Some (`String "blocked") -> ()
  | _ -> assert_failure "JSON absence predicate is not exact");
  (match List.assoc_opt "grounded_tuple" fields with
  | Some (`String tuple) -> assert_contains "JSON grounded tuple" tuple "string(hex:616c696365)"
  | _ -> assert_failure "JSON absence tuple is not typed");
  (match List.assoc_opt "inspected_row_ids" fields with
  | Some (`List []) -> ()
  | _ -> assert_failure "JSON empty inspected-row identity is not exact")

let test_negation_fixed_point_precedes_higher_stratum _ =
  let source =
    tx
    ^ "\npred z_seed(string::out) is multi.\n"
    ^ "pred a_lower(string::in) is multi.\n"
    ^ "pred safe(string::out) is multi.\n"
    ^ "z_seed(\"alice\").\n"
    ^ "a_lower(X) :- z_seed(X).\n"
    ^ "safe(X) :- z_seed(X), not a_lower(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "z_seed"; maximum = Z.of_int 3 };
      { P.predicate = "a_lower"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let result =
    match E.execute analysis with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  assert_equal 0 (List.length (relation result "safe").rows);
  assert_equal 1 (List.length (relation result "a_lower").rows)

let test_negation_empty_and_typed_ground_membership _ =
  let huge = "-1234567890123456789012345678901234567890" in
  let source =
    tx
    ^ "\npred seed(integer::out, string::out) is multi.\n"
    ^ "pred pair(integer::in, string::in) is semidet.\n"
    ^ "pred same(integer::in, integer::in) is semidet.\n"
    ^ "pred empty_pred(integer::in) is semidet.\n"
    ^ "pred safe(integer::out, string::out) is multi.\n"
    ^ "pred ground_safe(string::out) is multi.\n"
    ^ "pred repeated_safe(integer::out) is multi.\n"
    ^ "pred empty_safe(string::out) is multi.\n"
    ^ "seed(" ^ huge ^ ", \"wanted\").\nseed(1, \"other\").\n"
    ^ "pair(1, \"other\").\nsame(1, 1).\n"
    ^ "safe(I, S) :- seed(I, S), not pair(I, S).\n"
    ^ "ground_safe(S) :- seed(I, S), not empty_pred(999).\n"
    ^ "repeated_safe(I) :- seed(I, S), not same(I, I).\n"
    ^ "empty_safe(S) :- seed(I, S), not empty_pred(I)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "seed"; maximum = Z.of_int 3 };
      { P.predicate = "pair"; maximum = Z.of_int 3 };
      { P.predicate = "same"; maximum = Z.of_int 3 };
      { P.predicate = "empty_pred"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 };
      { P.predicate = "ground_safe"; maximum = Z.of_int 3 };
      { P.predicate = "repeated_safe"; maximum = Z.of_int 3 };
      { P.predicate = "empty_safe"; maximum = Z.of_int 3 } ]
  in
  let result =
    match E.execute (analyze ~bounds source) with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  let safe_values = List.map (fun (row : E.row) -> row.values) (relation result "safe").rows in
  assert_equal
    [ [ F.Integer (Z.of_string huge); F.String "wanted" ] ] safe_values;
  assert_equal
    [ [ F.String "wanted" ]; [ F.String "other" ] ]
    (List.map (fun (row : E.row) -> row.values) (relation result "ground_safe").rows);
  assert_equal
    [ [ F.Integer (Z.of_string huge) ] ]
    (List.map (fun (row : E.row) -> row.values) (relation result "repeated_safe").rows);
  assert_equal 2 (List.length (relation result "empty_safe").rows);
  (match (relation result "safe").rows with
  | row :: _ ->
      (match row.proof with
      | E.Rule_application { goals = [ _; negative ]; _ } ->
          (match negative.proof with
          | E.Negative_absence { grounded_tuple; inspected_row_ids; _ } ->
              assert_equal [ F.Integer (Z.of_string huge); F.String "wanted" ] grounded_tuple;
              assert_equal
                (List.map (fun (row : E.row) -> row.id) (relation result "pair").rows)
                inspected_row_ids
          | E.Source_fact _ | E.External_signatory _ | E.External_typed _
          | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
            assert_failure "typed absence witness missing")
      | _ -> assert_failure "typed safe proof has the wrong shape")
  | _ -> assert_failure "typed safe row missing");
  (match (relation result "empty_safe").rows with
  | row :: _ ->
      (match row.proof with
      | E.Rule_application { goals = [ _; negative ]; _ } ->
          (match negative.proof with
          | E.Negative_absence { inspected_row_ids = []; _ } -> ()
          | E.Negative_absence _ -> assert_failure "empty relation inspected unexpected rows"
          | E.Source_fact _ | E.External_signatory _ | E.External_typed _
          | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
            assert_failure "empty absence witness missing")
      | _ -> assert_failure "empty relation proof has the wrong shape")
  | _ -> assert_failure "empty relation witness row missing")

let test_negation_authority_forgery_fails_closed _ =
  let source =
    tx
    ^ "\npred person(string::out) is multi.\n"
    ^ "pred blocked(string::in) is semidet.\n"
    ^ "pred safe(string::out) is multi.\n"
    ^ "person(\"alice\").\nsafe(X) :- not blocked(X), person(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "person"; maximum = Z.of_int 3 };
      { P.predicate = "blocked"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let rewrite_negative f (planner : P.t) =
    { planner with
      P.rules =
        List.map
          (fun (rule : P.rule_plan) ->
            { rule with
              goals =
                List.map
                  (fun (goal : P.scheduled_goal) ->
                    if goal.goal.negated then f goal else goal)
                  rule.goals })
          planner.rules }
  in
  let expect label planner =
    match E.execute { analysis with R.planner = planner } with
    | Ok _ -> assert_failure (label ^ " forgery was accepted")
    | Error error -> assert_equal ~msg:label "CLOG-E2617" error.code
  in
  expect "binding"
    (rewrite_negative (fun goal -> { goal with binding_before = [] }) analysis.R.planner);
  expect "source index"
    (rewrite_negative (fun goal -> { goal with source_index = 99 }) analysis.R.planner);
  expect "goal span"
    (rewrite_negative
       (fun goal ->
         { goal with
           goal =
             { goal.goal with
               span =
                 { goal.goal.span with
                   start_pos =
                     { goal.goal.span.start_pos with
                       column = goal.goal.span.start_pos.column + 1 } } } })
       analysis.R.planner);
  expect "polarity"
    { analysis.R.planner with
      dependencies =
        List.map
          (fun (edge : P.dependency) ->
            if edge.caller = "safe" && edge.callee = "blocked" then
              { edge with polarity = P.Positive }
            else edge)
          analysis.R.planner.dependencies };
  expect "stratum"
    { analysis.R.planner with
      predicates =
        List.map
          (fun (predicate : P.predicate_plan) ->
            if predicate.name = "blocked" then { predicate with stratum = 1 }
            else predicate)
          analysis.R.planner.predicates };
  expect "finite bound"
    { analysis.R.planner with
      predicates =
        List.map
          (fun (predicate : P.predicate_plan) ->
            if predicate.name = "blocked" then
              { predicate with finite_bound = Z.of_int 99 }
            else predicate)
          analysis.R.planner.predicates }

let test_negation_aggregate_composition_is_deferred _ =
  let source =
    tx
    ^ "\npred item(integer::out) is nondet.\nitem(1).\n"
    ^ "pred total(integer::out) is nondet.\n"
    ^ "pred blocked(integer::in) is semidet.\n"
    ^ "pred safe(integer::out) is multi.\n"
    ^ "total(Count) :- count(item(_), Count).\n"
    ^ "safe(X) :- item(X), not blocked(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "item"; maximum = Z.of_int 3 };
      { P.predicate = "total"; maximum = Z.of_int 3 };
      { P.predicate = "blocked"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let negated_span =
    match
      List.find_map
        (fun (rule : P.rule_plan) ->
          List.find_map
            (fun (goal : P.scheduled_goal) ->
              if goal.goal.negated then Some goal.goal.span else None)
            rule.goals)
        analysis.R.planner.rules
    with
    | Some span -> span
    | None -> assert_failure "aggregate test has no negated goal"
  in
  match E.execute analysis with
  | Ok _ -> assert_failure "aggregate plus negation was accepted"
  | Error error ->
      assert_equal "CLOG-E2602" error.code;
      assert_equal negated_span error.span;
      assert_contains "aggregate/negation deferral message" error.message
        "mixed executable negation with Count/Sum remains deferred"

let test_signatory_consumer_rule _ =
  let source =
    tx ^ "\npred signer(payment_key_hash::out) is nondet.\n\
           signer(X) :- tx_signatory(X)."
  in
  let result =
    execute ~signatories:[ "aa"; "bb" ]
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "signer"; maximum = Z.of_int 3 } ] source
  in
  let signer = relation result "signer" in
  assert_equal 2 (List.length signer.rows);
  List.iter
    (fun (row : E.row) ->
      match row.proof with
      | E.Rule_application { goals; _ } ->
          (match goals with
          | [ goal ] ->
              assert_equal 0 goal.scheduled_index;
              assert_equal 0 goal.source_index;
              (match goal.proof with
              | E.External_signatory _ -> ()
              | E.Source_fact _ | E.External_typed _ | E.Negative_absence _
              | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
                assert_failure "signer witness is not externally proven")
          | _ -> assert_failure "signer rule has the wrong witness count")
      | E.Source_fact _ | E.External_signatory _ | E.External_typed _ | E.Negative_absence _ | E.Computed_sum _ | E.Validity_strict_before _ ->
          assert_failure "signer row is not rule-derived")
    signer.rows

let test_planner_order_drives_execution _ =
  let source =
    tx ^ "\npred consume(integer::in) is det.\nconsume(1).\n\
           pred produce(integer::out) is det.\nproduce(1).\n\
           pred result(integer::out) is nondet.\n\
           result(X) :- consume(X), produce(X)."
  in
  let result =
    execute ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                      { P.predicate = "consume"; maximum = Z.of_int 3 };
                      { P.predicate = "produce"; maximum = Z.of_int 3 };
                      { P.predicate = "result"; maximum = Z.of_int 3 } ] source
  in
  let result_relation = relation result "result" in
  assert_equal 1 (List.length result_relation.rows);
  match result_relation.rows with
  | [ row ] -> (match row.proof with
  | E.Rule_application { goals; _ } ->
      assert_equal [ 1; 0 ] (List.map (fun goal -> goal.E.source_index) goals);
      assert_equal [ "produce"; "consume" ]
        (List.map (fun (goal : E.goal_witness) -> goal.predicate) goals)
  | E.Source_fact _ | E.External_signatory _ | E.External_typed _
  | E.Negative_absence _ | E.Computed_sum _ | E.Validity_strict_before _ ->
    assert_failure "result row did not use its rule proof")
  | _ -> assert_failure "result relation has the wrong row count"

let test_exact_tagged_values_do_not_collide _ =
  let source =
    tx ^ "\npred ints(integer::out) is nondet.\nints(1).\n\
           pred strings(string::out) is nondet.\nstrings(\"1\").\n\
           pred names(role::out) is nondet.\nnames(alice).\n\
           pred int_copy(integer::out) is nondet.\nint_copy(X) :- ints(X).\n\
           pred string_copy(string::out) is nondet.\nstring_copy(X) :- strings(X).\n\
           pred name_copy(role::out) is nondet.\nname_copy(X) :- names(X)."
  in
  let result =
    execute ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                      { P.predicate = "ints"; maximum = Z.of_int 3 };
                      { P.predicate = "strings"; maximum = Z.of_int 3 };
                      { P.predicate = "names"; maximum = Z.of_int 3 };
                      { P.predicate = "int_copy"; maximum = Z.of_int 3 };
                      { P.predicate = "string_copy"; maximum = Z.of_int 3 };
                      { P.predicate = "name_copy"; maximum = Z.of_int 3 } ] source
  in
  let one name =
    match (relation result name).rows with
    | [ row ] -> row.values
    | _ -> assert_failure ("unexpected row count for " ^ name)
  in
  assert_equal [ F.Integer Z.one ] (one "int_copy");
  assert_equal [ F.String "1" ] (one "string_copy");
  assert_equal [ F.Named { type_name = "role"; atom = "alice" } ] (one "name_copy")

let test_identical_rules_retain_one_primary_and_one_discard _ =
  let source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
           pred result(integer::out) is nondet.\n\
           result(X) :- seed(X).\nresult(X) :- seed(X)."
  in
  let bounds = [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                 { P.predicate = "seed"; maximum = Z.of_int 3 };
                 { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let first = execute ~bounds source in
  let second = execute ~bounds source in
  let row =
    match (relation first "result").rows with
    | [ row ] -> row
    | _ -> assert_failure "identical rules produced the wrong row count"
  in
  assert_equal 1 (List.length row.discarded_derivations);
  (match row.proof with
  | E.Rule_application { goals; _ } ->
      (match goals with
      | [ goal ] -> assert_equal "seed" goal.predicate
      | _ -> assert_failure "primary proof has the wrong witness count")
  | E.Source_fact _ | E.External_signatory _ | E.External_typed _
  | E.Negative_absence _ | E.Computed_sum _ | E.Validity_strict_before _ ->
    assert_failure "primary proof was not the first rule proof");
  assert_equal (E.explain first) (E.explain second);
  assert_equal 1
    (List.length
       (match (relation second "result").rows with
       | [ row ] -> row.discarded_derivations
       | _ -> []))

let test_derived_bound_equality_and_exceed _ =
  let equal_source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
           pred result(integer::out) is nondet.\nresult(X) :- seed(X)."
  in
  ignore
    (execute
       ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                 { P.predicate = "seed"; maximum = Z.of_int 3 };
                 { P.predicate = "result"; maximum = Z.one } ] equal_source);
  let exceed_source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\nseed(2).\n\
           pred result(integer::out) is nondet.\nresult(X) :- seed(X)."
  in
  match
    E.execute
      (analyze
         ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                   { P.predicate = "seed"; maximum = Z.of_int 3 };
                   { P.predicate = "result"; maximum = Z.one } ] exceed_source)
  with
  | Ok _ -> assert_failure "derived bound exceed unexpectedly passed"
  | Error error ->
      assert_equal ~printer:(fun value -> value) "CLOG-E2615" error.code;
      assert_equal ~printer:string_of_int 6 error.span.start_pos.line

let test_multiple_rules_and_provenance _ =
  let source =
    tx ^ "\npred source(integer::out) is nondet.\nsource(1).\nsource(2).\n\
           pred left(integer::out) is nondet.\n\
           left(X) :- source(X).\n\
           pred right(integer::out) is nondet.\n\
           right(X) :- source(X)."
  in
  let result =
    execute
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "source"; maximum = Z.of_int 3 };
                { P.predicate = "left"; maximum = Z.of_int 3 };
                { P.predicate = "right"; maximum = Z.of_int 3 } ] source
  in
  List.iter
    (fun name ->
      let rows = (relation result name).rows in
      assert_equal 2 (List.length rows);
      List.iter
        (fun (row : E.row) ->
          match row.proof with
          | E.Rule_application { goals; _ } ->
              (match goals with
              | [ goal ] ->
                  (match goal.proof with
                  | E.Source_fact _ -> ()
                  | E.External_signatory _ | E.External_typed _ | E.Negative_absence _
                  | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
                    assert_failure "derived provenance was not source fact")
              | _ -> assert_failure "derived rule has the wrong witness count")
          | E.Source_fact _ | E.External_signatory _ | E.External_typed _ | E.Negative_absence _ | E.Computed_sum _ | E.Validity_strict_before _ ->
              assert_failure "derived relation row has no rule proof")
        rows)
    [ "left"; "right" ]

let test_forged_external_rows_fail_closed _ =
  let analysis = analyze ~signatories:[ "aa" ] tx in
  let signatory =
    match analysis.R.signatories.rows with
    | row :: _ -> { row with R.value = F.String "forged" }
    | [] -> assert_failure "analysis did not materialize external signer"
  in
  let forged_signatories = { analysis.R.signatories with R.rows = [ signatory ] } in
  let forged = { analysis with R.signatories = forged_signatories } in
  match E.execute forged with
  | Ok _ -> assert_failure "forged external row was accepted"
  | Error error -> assert_equal "CLOG-E2610" error.code

(* WORK ORDER determinism item: observed-call determinism validation.
   Det     -> exactly 1
   Semidet -> at most 1
   Multi   -> at least 1
   Nondet  -> any count
   Validation happens only for concrete observed calls; never observed
   predicates are not checked. *)

let det_bounds ?(extra = []) () =
  [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 } ] @ extra

let det_result_relation result =
  match List.find_opt
          (fun (relation : E.relation) ->
            String.equal relation.declaration.name "result")
      result.E.relations with
  | Some relation -> relation
  | None -> assert_failure "missing derived result relation"

let test_det_one_solution_passes _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred lookup(integer::in) is det.\nlookup(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), lookup(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [
               { P.predicate = "seed"; maximum = Z.of_int 3 };
               { P.predicate = "lookup"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 };
             ] ())
      source
  in
  let result_relation = det_result_relation result in
  assert_equal 1 (List.length result_relation.rows);
  let lookup_checks =
    List.filter
      (fun (check : E.call_check) ->
        String.equal check.predicate "lookup")
      result.E.call_checks
  in
  assert_equal 1 (List.length lookup_checks);
  (match lookup_checks with
  | [ check ] ->
      assert_bool "det one-solution check passed" check.passed;
      assert_equal (Z.of_int 1) check.match_count;
      assert_equal C.Det check.determinism
  | _ -> assert_failure "det one-solution call was not deduplicated")

let expect_det_error ?(extra = []) source code =
  match
    E.execute
      (analyze
         ~bounds:(det_bounds ~extra ())
         source)
  with
  | Ok _ -> assert_failure ("det source accepted: " ^ source)
  | Error error -> assert_equal ~printer:(fun v -> v) code error.code

let test_det_zero_solutions_fails _ =
  (* lookup(1) but seed(2) — the observed key [2] matches zero rows, which
     violates Det (requires exactly 1). *)
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n\
       pred lookup(integer::in) is det.\nlookup(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), lookup(X)."
  in
  expect_det_error
    ~extra:
      [
        { P.predicate = "seed"; maximum = Z.of_int 3 };
        { P.predicate = "lookup"; maximum = Z.of_int 3 };
        { P.predicate = "result"; maximum = Z.of_int 3 };
      ]
    source "CLOG-E2616"

let test_det_two_solutions_fails _ =
  (* pair(1,10) and pair(1,20): observed key [1] matches two rows, which
     violates Det (requires exactly 1). *)
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred pair(integer::in, integer::out) is det.\npair(1, 10).\npair(1, 20).\n\
       pred result(integer::out) is nondet.\n\
       result(Y) :- seed(X), pair(X, Y)."
  in
  expect_det_error
    ~extra:
      [
        { P.predicate = "seed"; maximum = Z.of_int 3 };
        { P.predicate = "pair"; maximum = Z.of_int 3 };
        { P.predicate = "result"; maximum = Z.of_int 3 };
      ]
    source "CLOG-E2616"

let negation_call_bounds =
  [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
    { P.predicate = "seed"; maximum = Z.of_int 3 };
    { P.predicate = "lookup"; maximum = Z.of_int 3 };
    { P.predicate = "blocked"; maximum = Z.of_int 3 };
    { P.predicate = "result"; maximum = Z.of_int 3 } ]

let negation_goal_span analysis predicate =
  match
    List.find_map
      (fun (rule : P.rule_plan) ->
        if rule.head.predicate <> "result" then None
        else
          List.find_map
            (fun (goal : P.scheduled_goal) ->
              if goal.goal.atom.predicate = predicate then Some goal.goal.span else None)
            rule.goals)
      analysis.R.planner.rules
  with
  | Some span -> span
  | None -> assert_failure ("missing scheduled " ^ predicate ^ " goal")

let test_det_zero_inside_negation_is_located _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n"
    ^ "pred lookup(integer::in, integer::out) is det.\nlookup(1, 10).\n"
    ^ "pred blocked(integer::in) is semidet.\n"
    ^ "pred result(integer::out) is nondet.\n"
    ^ "result(Y) :- seed(X), lookup(X, Y), not blocked(X)."
  in
  let analysis = analyze ~bounds:negation_call_bounds source in
  let expected_span = negation_goal_span analysis "lookup" in
  match E.execute analysis with
  | Ok _ -> assert_failure "det zero-solution call inside negation unexpectedly passed"
  | Error error ->
      assert_equal "CLOG-E2616" error.code;
      assert_equal expected_span error.span

let test_det_two_inside_negation_is_located _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n"
    ^ "pred lookup(integer::in, integer::out) is det.\nlookup(1, 10).\nlookup(1, 20).\n"
    ^ "pred blocked(integer::in) is semidet.\n"
    ^ "pred result(integer::out) is nondet.\n"
    ^ "result(Y) :- seed(X), lookup(X, Y), not blocked(X)."
  in
  let analysis = analyze ~bounds:negation_call_bounds source in
  let expected_span = negation_goal_span analysis "lookup" in
  match E.execute analysis with
  | Ok _ -> assert_failure "det two-solution call inside negation unexpectedly passed"
  | Error error ->
      assert_equal "CLOG-E2616" error.code;
      assert_equal expected_span error.span

let test_valid_positive_call_and_absent_negation_keep_evidence _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n"
    ^ "pred lookup(integer::in, integer::out) is det.\nlookup(1, 10).\n"
    ^ "pred blocked(integer::in) is semidet.\n"
    ^ "pred result(integer::out) is nondet.\n"
    ^ "result(Y) :- seed(X), lookup(X, Y), not blocked(X)."
  in
  let result = execute ~bounds:negation_call_bounds source in
  assert_equal [ [ F.Integer (Z.of_int 10) ] ]
    (List.map (fun (row : E.row) -> row.values) (relation result "result").rows);
  match
    List.filter
      (fun (check : E.call_check) -> check.predicate = "lookup")
      result.call_checks
  with
  | [ check ] ->
      assert_equal [ F.Integer Z.one ] check.inputs;
      assert_equal Z.one check.match_count;
      assert_equal C.Det check.determinism;
      assert_bool "deterministic positive call evidence passed" check.passed
  | checks ->
      assert_failure
        (Printf.sprintf "expected one lookup call check, found %d" (List.length checks))

let test_matching_negation_kills_only_its_substitution _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\nseed(2).\n"
    ^ "pred lookup(integer::in, integer::out) is det.\nlookup(1, 10).\nlookup(2, 20).\n"
    ^ "pred blocked(integer::in) is semidet.\nblocked(1).\n"
    ^ "pred result(integer::out) is nondet.\n"
    ^ "result(Y) :- seed(X), lookup(X, Y), not blocked(X)."
  in
  let result = execute ~bounds:negation_call_bounds source in
  assert_equal [ [ F.Integer (Z.of_int 20) ] ]
    (List.map (fun (row : E.row) -> row.values) (relation result "result").rows);
  let checks =
    List.filter
      (fun (check : E.call_check) -> check.predicate = "lookup")
      result.call_checks
  in
  assert_equal ~msg:"matching NAF retains both positive call checks" 2
    (List.length checks);
  List.iter
    (fun (check : E.call_check) ->
      assert_bool "matching NAF did not fabricate a positive-call failure" check.passed;
      assert_equal Z.one check.match_count)
    checks;
  assert_bool "positive check for matching NAF key retained"
    (List.exists
       (fun (check : E.call_check) -> check.inputs = [ F.Integer Z.one ])
       checks);
  assert_bool "positive check for surviving NAF key retained"
    (List.exists
       (fun (check : E.call_check) -> check.inputs = [ F.Integer (Z.of_int 2) ])
       checks)

let test_nondet_zero_solutions_passes _ =
  (* nondet predicate with zero matching rows for the observed key: Nondet
     allows any count, so this passes (no result derived). *)
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n\
       pred sink(integer::in) is nondet.\nsink(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), sink(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [
               { P.predicate = "seed"; maximum = Z.of_int 3 };
               { P.predicate = "sink"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 };
             ] ())
      source
  in
  let result_relation = det_result_relation result in
  assert_equal ~printer:string_of_int 0 (List.length result_relation.rows);
  let sink_checks =
    List.filter
      (fun (check : E.call_check) ->
        String.equal check.predicate "sink")
      result.E.call_checks
  in
  assert_bool "nondet zero-solution call was observed"
    (List.length sink_checks >= 1);
  List.iter
    (fun (check : E.call_check) ->
      assert_bool "nondet zero-solution check passed" check.passed;
      assert_equal (Z.of_int 0) check.match_count;
      assert_equal C.Nondet check.determinism)
    sink_checks

let test_unequal_second_join_key_derives_no_row _ =
  let source =
    tx
    ^ "\npred consumer(integer::in) is nondet.\nconsumer(2).\n\
       pred producer(integer::out) is nondet.\nproducer(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- consumer(X), producer(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [ { P.predicate = "consumer"; maximum = Z.of_int 3 };
               { P.predicate = "producer"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 } ]
           ())
      source
  in
  assert_equal 0 (List.length (det_result_relation result).rows)

let test_semidet_zero_one_two _ =
  let zero_source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(2).\n\
       pred lookup(integer::in) is semidet.\nlookup(1).\n\
       pred result(integer::out) is nondet.\nresult(X) :- seed(X), lookup(X)."
  in
  let common_bounds =
    [ { P.predicate = "seed"; maximum = Z.of_int 3 };
      { P.predicate = "lookup"; maximum = Z.of_int 3 };
      { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let zero = execute ~bounds:(det_bounds ~extra:common_bounds ()) zero_source in
  assert_equal 0 (List.length (det_result_relation zero).rows);
  let one_source = String.concat "\n"
      [ tx; "pred seed(integer::out) is nondet."; "seed(1).";
        "pred lookup(integer::in) is semidet."; "lookup(1).";
        "pred result(integer::out) is nondet.";
        "result(X) :- seed(X), lookup(X)." ]
  in
  ignore (execute ~bounds:(det_bounds ~extra:common_bounds ()) one_source);
  let two_source = String.concat "\n"
      [ tx; "pred seed(integer::out) is nondet."; "seed(1).";
        "pred lookup(integer::in, integer::out) is semidet.";
        "lookup(1, 10)."; "lookup(1, 20).";
        "pred result(integer::out) is nondet.";
        "result(Y) :- seed(X), lookup(X, Y)." ]
  in
  match
    E.execute
      (analyze ~bounds:(det_bounds ~extra:common_bounds ()) two_source)
  with
  | Ok _ -> assert_failure "semidet two-solution call unexpectedly passed"
  | Error error -> assert_equal "CLOG-E2616" error.code

let test_multi_one_many_zero _ =
  let run rows expected_error =
    let source =
      tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
             pred lookup(integer::in, integer::out) is multi.\n" ^ rows
      ^ "pred result(integer::out) is nondet.\nresult(Y) :- seed(X), lookup(X, Y)."
    in
    match
      E.execute
        (analyze
           ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                     { P.predicate = "seed"; maximum = Z.of_int 3 };
                     { P.predicate = "lookup"; maximum = Z.of_int 3 };
                     { P.predicate = "result"; maximum = Z.of_int 3 } ] source)
    with
    | Ok result ->
        (match expected_error with
        | None ->
            assert_bool "multi call produced no result"
              (List.length (relation result "result").rows > 0)
        | Some _ -> assert_failure "multi zero-solution call unexpectedly passed")
    | Error error ->
        (match expected_error with
        | Some code -> assert_equal code error.code
        | None -> assert_failure (E.format_error error))
  in
  run "lookup(1, 10).\n" None;
  run "lookup(1, 10).\nlookup(1, 20).\n" None;
  run "lookup(2, 10).\n" (Some "CLOG-E2616")

let test_nondet_many_solutions_passes _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred lookup(integer::in, integer::out) is nondet.\n\
       lookup(1, 10).\nlookup(1, 20).\n\
       pred result(integer::out) is nondet.\nresult(Y) :- seed(X), lookup(X, Y)."
  in
  let result =
    execute
      ~bounds:
        [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
          { P.predicate = "seed"; maximum = Z.of_int 3 };
          { P.predicate = "lookup"; maximum = Z.of_int 3 };
          { P.predicate = "result"; maximum = Z.of_int 3 } ]
      source
  in
  assert_equal 2 (List.length (relation result "result").rows)

let test_run_rules_orders_interleaved_strata _ =
  let source =
    tx
    ^ "\npred z_seed(string::out) is multi.\n"
    ^ "pred a_lower(string::in) is multi.\n"
    ^ "pred safe(string::out) is multi.\n"
    ^ "pred safe_copy(string::out) is multi.\n"
    ^ "z_seed(\"alice\").\n"
    ^ "a_lower(X) :- z_seed(X).\n"
    ^ "safe(X) :- z_seed(X), not a_lower(X).\n"
    ^ "safe_copy(X) :- z_seed(X), not a_lower(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "z_seed"; maximum = Z.of_int 3 };
      { P.predicate = "a_lower"; maximum = Z.of_int 3 };
      { P.predicate = "safe"; maximum = Z.of_int 3 };
      { P.predicate = "safe_copy"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let rule_for predicate =
    match
      List.find_opt
        (fun (rule : P.rule_plan) -> rule.head.predicate = predicate)
        analysis.R.planner.rules
    with
    | Some rule -> rule
    | None -> assert_failure ("missing rule " ^ predicate)
  in
  let relations =
    match RT.build_relations analysis with
    | Ok relations -> relations
    | Error error -> assert_failure (E.format_error error)
  in
  let interleaved =
    [ rule_for "safe"; rule_for "a_lower"; rule_for "safe_copy" ]
  in
  let final_relations, _comparisons, _arithmetics =
    match RT.run_rules analysis.R.planner relations interleaved with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  let row_values predicate =
    match RT.declaration_for_relation final_relations predicate with
    | Some relation -> List.map (fun (row : RT.row) -> row.values) relation.rows
    | None -> assert_failure ("missing relation " ^ predicate)
  in
  assert_equal [ [ F.String "alice" ] ] (row_values "a_lower");
  assert_equal [] (row_values "safe");
  assert_equal [] (row_values "safe_copy")

let test_run_rules_preserves_positive_rule_order _ =
  let source =
    tx
    ^ "\npred left(string::out) is multi.\nleft(\"left\").\n"
    ^ "pred right(string::out) is multi.\nright(\"right\").\n"
    ^ "pred result(string::out) is multi.\n"
    ^ "result(X) :- left(X).\nresult(X) :- right(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "left"; maximum = Z.of_int 3 };
      { P.predicate = "right"; maximum = Z.of_int 3 };
      { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let analysis = analyze ~bounds source in
  let result_rules =
    List.filter
      (fun (rule : P.rule_plan) -> rule.head.predicate = "result")
      analysis.R.planner.rules
  in
  assert_equal 2 (List.length result_rules);
  let relations =
    match RT.build_relations analysis with
    | Ok relations -> relations
    | Error error -> assert_failure (E.format_error error)
  in
  let final_relations, _comparisons, _arithmetics =
    match RT.run_rules analysis.R.planner relations (List.rev result_rules) with
    | Ok result -> result
    | Error error -> assert_failure (E.format_error error)
  in
  match RT.declaration_for_relation final_relations "result" with
  | Some relation ->
      assert_equal
        [ [ F.String "right" ]; [ F.String "left" ] ]
        (List.map (fun (row : RT.row) -> row.values) relation.rows)
  | None -> assert_failure "missing result relation"

let test_call_checks_are_per_key_and_deterministic _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\nseed(2).\n\
       pred lookup(integer::in, integer::out) is semidet.\n\
       lookup(1, 10).\nlookup(2, 20).\n\
       pred result(integer::out) is nondet.\nresult(Y) :- seed(X), lookup(X, Y)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "seed"; maximum = Z.of_int 3 };
      { P.predicate = "lookup"; maximum = Z.of_int 3 };
      { P.predicate = "result"; maximum = Z.of_int 3 } ]
  in
  let result = execute ~bounds source in
  let checks =
    List.filter (fun (check : E.call_check) -> check.predicate = "lookup")
      result.call_checks
  in
  assert_equal 2 (List.length checks);
  List.iter
    (fun (check : E.call_check) ->
      assert_bool "per-key check failed" check.passed)
    checks;
  assert_equal (E.explain result) (E.explain (execute ~bounds source))

let test_call_check_duplicate_from_bag_is_one _ =
  let source =
    tx
    ^ "\npred bag_seed(integer::out) is nondet bag.\n\
       bag_seed(1).\nbag_seed(1).\n\
       pred lookup(integer::in) is semidet.\nlookup(1).\n\
       pred result(integer::out) is nondet.\nresult(X) :- bag_seed(X), lookup(X)."
  in
  let result =
    execute
      ~bounds:
        [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
          { P.predicate = "bag_seed"; maximum = Z.of_int 3 };
          { P.predicate = "lookup"; maximum = Z.of_int 3 };
          { P.predicate = "result"; maximum = Z.of_int 3 } ]
      source
  in
  let checks =
    List.filter (fun (check : E.call_check) -> check.predicate = "lookup")
      result.call_checks
  in
  assert_equal 1 (List.length checks)

let test_fixed_point_consumer_waits_for_producer _ =
  let source =
    tx
    ^ "\npred source(integer::out) is det.\nsource(7).\n\
       pred consumer(integer::out) is det.\nconsumer(X) :- producer(X).\n\
       pred producer(integer::out) is det.\nproducer(X) :- source(X)."
  in
  let bounds =
    [ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
      { P.predicate = "source"; maximum = Z.of_int 3 };
      { P.predicate = "consumer"; maximum = Z.of_int 3 };
      { P.predicate = "producer"; maximum = Z.of_int 3 } ]
  in
  let result = execute ~bounds source in
  assert_equal [ "consumer"; "producer" ]
    (List.map (fun (rule : P.rule_plan) -> rule.head.predicate)
       result.analysis.rules);
  match (relation result "consumer").rows with
  | [ { values = [ F.Integer value ]; proof = E.Rule_application { goals; _ }; _ } ] ->
      assert_equal (Z.of_int 7) value;
      (match goals with
      | [ consumer_goal ] ->
          assert_equal "producer" consumer_goal.predicate;
          (match consumer_goal.proof with
          | E.Rule_application { goals; _ } ->
              (match goals with
              | [ producer_goal ] ->
                  assert_equal "source" producer_goal.predicate;
                  (match producer_goal.proof with
                  | E.Source_fact _ -> ()
                  | E.External_signatory _ | E.External_typed _ | E.Negative_absence _
                  | E.Rule_application _ | E.Computed_sum _ | E.Validity_strict_before _ ->
                    assert_failure "producer proof did not reach the source fact")
              | _ -> assert_failure "producer witness is missing")
          | E.Source_fact _ | E.External_signatory _ | E.External_typed _ | E.Negative_absence _ | E.Computed_sum _ | E.Validity_strict_before _ ->
              assert_failure "consumer witness was not producer-derived")
      | _ -> assert_failure "consumer witness is missing")
  | _ -> assert_failure "fixed-point consumer row or proof is missing"

let test_unobserved_det_is_not_globally_rejected _ =
  let source =
    tx ^ "\npred unused(integer::in) is det.\nunused(1)."
  in
  let result =
    execute
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "unused"; maximum = Z.of_int 3 } ]
      source
  in
  assert_equal [] result.call_checks

let test_forged_scheduled_state_fails_closed _ =
  let source =
    tx ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
           pred result(integer::out) is nondet.\nresult(X) :- seed(X)."
  in
  let analysis = analyze
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 3 };
                { P.predicate = "seed"; maximum = Z.of_int 3 };
                { P.predicate = "result"; maximum = Z.of_int 3 } ]
      source
  in
  let forged_rule =
    match analysis.R.planner.P.rules with
    | [ (rule : P.rule_plan) ] ->
        (match rule.goals with
        | [ goal ] ->
            let bad_goal : P.scheduled_goal =
              { goal with binding_before = [ "forged" ] }
            in
            { rule with goals = [ bad_goal ] }
        | _ -> assert_failure "unexpected scheduled goal count")
    | _ -> assert_failure "unexpected rule count"
  in
  let forged_planner =
    { analysis.R.planner with P.rules = [ forged_rule ] }
  in
  let forged = { analysis with R.planner = forged_planner } in
  match E.execute forged with
  | Ok _ -> assert_failure "forged scheduled state was accepted"
  | Error error -> assert_equal "CLOG-E2611" error.code

let test_call_checks_recorded_in_explain _ =
  let source =
    tx
    ^ "\npred seed(integer::out) is nondet.\nseed(1).\n\
       pred lookup(integer::in) is det.\nlookup(1).\n\
       pred result(integer::out) is nondet.\n\
       result(X) :- seed(X), lookup(X)."
  in
  let result =
    execute
      ~bounds:
        (det_bounds
           ~extra:
             [
               { P.predicate = "seed"; maximum = Z.of_int 3 };
               { P.predicate = "lookup"; maximum = Z.of_int 3 };
               { P.predicate = "result"; maximum = Z.of_int 3 };
             ] ())
      source
  in
  let explanation = E.explain result in
  assert_contains "explain records call-check" explanation "call-check";
  assert_contains "explain records determinism" explanation "determinism=det";
  assert_contains "explain records match count" explanation "match_count=1";
  assert_contains "explain records passed flag" explanation "passed=true"

let test_explain_contains_evidence _ =
  let result = execute ~signatories:[ "aa" ] tx in
  let explanation = E.explain result in
  assert_contains "explain documents bounds" explanation "bound predicate=tx_signatory";
  assert_contains "explain renders external proof" explanation "external-proof";
  assert_contains "explain claims observed-call determinism supported" explanation
    "observed-call determinism validation Supported"

let suite =
  "reference_executor"
  >::: [ "external lookup and proof" >:: test_external_lookup_and_proof;
         "source and external provenance" >:: test_source_and_external_are_separate;
         "lookup validation" >:: test_lookup_validation;
         "validation rejections" >:: test_rejections;
         "ground negation" >:: test_ground_negation_red;
         "negation witness and reordering" >:: test_negation_witness_and_planner_reordering;
         "negation JSON witness" >:: test_negation_json_witness;
         "negation stratum fixed point" >:: test_negation_fixed_point_precedes_higher_stratum;
         "typed ground negation" >:: test_negation_empty_and_typed_ground_membership;
         "negation authority forgery" >:: test_negation_authority_forgery_fails_closed;
         "negation aggregate deferral" >:: test_negation_aggregate_composition_is_deferred;
         "signatory consumer rule" >:: test_signatory_consumer_rule;
         "planner order drives execution" >:: test_planner_order_drives_execution;
         "exact tagged values" >:: test_exact_tagged_values_do_not_collide;
         "identical rules" >:: test_identical_rules_retain_one_primary_and_one_discard;
         "derived bounds" >:: test_derived_bound_equality_and_exceed;
         "multiple rules and provenance" >:: test_multiple_rules_and_provenance;
         "forged external rows" >:: test_forged_external_rows_fail_closed;
         "det one-solution passes" >:: test_det_one_solution_passes;
         "det zero-solutions fails" >:: test_det_zero_solutions_fails;
         "det two-solutions fails" >:: test_det_two_solutions_fails;
         "det zero inside negation is located" >:: test_det_zero_inside_negation_is_located;
         "det two inside negation is located" >:: test_det_two_inside_negation_is_located;
         "positive call evidence survives absent negation"
           >:: test_valid_positive_call_and_absent_negation_keep_evidence;
         "matching negation kills only its substitution"
           >:: test_matching_negation_kills_only_its_substitution;
         "nondet zero-solutions passes" >:: test_nondet_zero_solutions_passes;
         "unequal second join key" >:: test_unequal_second_join_key_derives_no_row;
         "semidet zero one two" >:: test_semidet_zero_one_two;
         "multi one many zero" >:: test_multi_one_many_zero;
         "nondet many-solutions passes" >:: test_nondet_many_solutions_passes;
         "run_rules orders interleaved strata" >:: test_run_rules_orders_interleaved_strata;
         "run_rules preserves positive order" >:: test_run_rules_preserves_positive_rule_order;
         "call checks per key" >:: test_call_checks_are_per_key_and_deterministic;
         "call check bag dedup" >:: test_call_check_duplicate_from_bag_is_one;
         "forged scheduled state" >:: test_forged_scheduled_state_fails_closed;
         "fixed-point consumer" >:: test_fixed_point_consumer_waits_for_producer;
         "unobserved det" >:: test_unobserved_det_is_not_globally_rejected;
         "call checks in explain" >:: test_call_checks_recorded_in_explain;
         "explain evidence" >:: test_explain_contains_evidence ]

let () = run_test_tt_main suite
