open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types

let signatory_decl = "pred tx_signatory(payment_key_hash::out) is nondet."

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

let pkh name = T.Pub_key_hash.of_string (pad28 name)
let key_lit name = "\"" ^ hex_of_bytes (pad28 name) ^ "\""

let parse_ok source =
  match S.parse ~filename:"sum-focused.clog" source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let checked_declarative source =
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

let bounds_for ?(maximum = 16) source =
  List.map
    (fun predicate -> { P.predicate; maximum = Z.of_int maximum })
    (declaration_names (checked_declarative source))

let analyze ?(maximum = 16) ?outputs source =
  match
    R.analyze_source ~filename:"sum-focused.clog"
      ~bounds:(bounds_for ~maximum source) ?outputs source
  with
  | Ok analysis -> analysis
  | Error error -> assert_failure (R.format_error error)

let execute ?(maximum = 16) ?outputs source =
  match E.execute (analyze ~maximum ?outputs source) with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

let expect_checked_error source code =
  match C.check_program (parse_ok source) with
  | Ok _ -> assert_failure ("accepted invalid Sum source: " ^ source)
  | Error error -> assert_equal code error.code

let expect_checked_errors cases =
  List.iter
    (fun (label, source, code) ->
      match C.check_program (parse_ok source) with
      | Ok _ -> assert_failure (label ^ " was accepted")
      | Error error -> assert_equal ~msg:label code error.code)
    cases

let expect_planner_error source code =
  match P.plan_source ~filename:"sum-focused.clog"
          ~bounds:(bounds_for source) source with
  | Ok _ -> assert_failure ("accepted invalid Sum plan: " ^ source)
  | Error error -> assert_equal code error.code

let relation (result : E.t) name =
  match
    List.find_opt
      (fun (relation : E.relation) -> relation.declaration.name = name)
      result.relations
  with
  | Some relation -> relation
  | None -> assert_failure ("missing relation " ^ name)

let integer_rows result name =
  List.filter_map
    (fun (row : E.row) ->
      match row.values with
      | [ F.Integer value ] -> Some value
      | [ F.Named _; F.Integer value ] -> Some value
      | _ -> None)
    (relation result name).rows

let named_integer_rows result name =
  List.filter_map
    (fun (row : E.row) ->
      match row.values with
      | [ F.Named named; F.Integer value ] -> Some (named.atom, value)
      | _ -> None)
    (relation result name).rows

let show_named_rows rows =
  String.concat ";"
    (List.map (fun (name, value) -> name ^ ":" ^ Z.to_string value) rows)

let assert_text needle text =
  assert_bool ("missing explanation fragment: " ^ needle)
    (try
       ignore (Str.search_forward (Str.regexp_string needle) text 0);
       true
     with Not_found -> false)

let basic_source aggregate_rule =
  String.concat "\n"
    [ signatory_decl;
      "pred role(role::out) is nondet.";
      "pred item(role::in, integer::out) is nondet.";
      "pred total(role::out, integer::out) is nondet.";
      "role(alice).";
      "role(bob).";
      "role(carol).";
      "item(alice, 5).";
      "item(alice, 5).";
      "item(alice, 7).";
      "item(bob, -2).";
      aggregate_rule ]

let test_parse_pretty_and_located_markers _ =
  let source =
    basic_source
      "total(Role, Total) :- role(Role), sum(item(Role, Amount), Amount, Total)."
  in
  let pretty = S.pretty (parse_ok source) in
  assert_equal pretty (S.pretty (parse_ok pretty));
  let sum_goal =
    match
      List.find_map
        (fun (statement : S.statement S.located) ->
          match statement.node with
          | S.Rule rule ->
              List.find_opt
                (fun (goal : S.goal S.located) -> goal.node.aggregate <> None)
                rule.body
          | S.Predicate _ | S.Fact _ | S.Query _ -> None)
        (parse_ok source)
    with
    | Some goal -> goal
    | None -> assert_failure "missing located Sum goal"
  in
  (match sum_goal.node.aggregate with
   | Some { node = S.Sum { name; value; result }; span } ->
       assert_equal "sum" name.node;
       (match value.node with
        | S.Variable "Amount" -> ()
        | _ -> assert_failure "wrong located Sum value term");
       (match result.node with
        | S.Variable "Total" -> ()
        | _ -> assert_failure "wrong located Sum result term");
       assert_equal span sum_goal.span;
       assert_bool "Sum marker has a distinct located value span"
         (value.span <> result.span)
   | Some { node = S.Count _; _ } | None ->
       assert_failure "expected located Sum marker");
  let checked = checked_declarative source in
  match
    List.find_opt
      (fun (statement : C.statement) ->
        match statement.form with C.Rule _ -> true
        | C.Predicate _ | C.Fact _ | C.Query _ -> false)
      checked
  with
  | Some { C.form = C.Rule rule; _ } ->
      (match List.rev rule.body with
       | sum_goal :: _ ->
           assert_equal [] sum_goal.binding_before;
           assert_equal [] sum_goal.binding_after;
           (match sum_goal.aggregate with
            | Some (C.Sum { value; result; _ }) ->
                assert_equal C.Integer value.typ;
                assert_equal C.Integer result.typ
            | Some (C.Count _) | None -> assert_failure "checked Sum marker missing")
       | _ -> assert_failure "unexpected checked Sum body")
  | _ -> assert_failure "unexpected checked Sum rule"

let test_empty_singleton_multiple_and_set_duplicate _ =
  let source =
    basic_source
      "total(Role, Total) :- role(Role), sum(item(Role, Amount), Amount, Total)."
  in
  let result = execute source in
  assert_equal
    [ ("alice", Z.of_int 12); ("bob", Z.of_int (-2)); ("carol", Z.zero) ]
    (named_integer_rows result "total");
  match result.aggregate_checks with
  | [ first; _second; third ] ->
      (match first.operation with
       | P.Sum _ -> ()
       | P.Count -> assert_failure "expected Sum observation");
      assert_equal (Z.of_int 2) first.match_count;
      assert_equal (Z.of_int 12) first.result;
      assert_equal Z.zero third.result
  | _ -> assert_failure "expected one Sum observation per role"

let test_extensional_bag_duplicates_and_filter_identity _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred role(role::out) is nondet.";
        "pred bag(role::in, integer::out) is nondet bag.";
        "pred total(role::out, integer::out) is nondet.";
        "role(alice).";
        "role(bob).";
        "bag(alice, 4).";
        "bag(alice, 4).";
        "bag(bob, 4).";
        "total(Role, Total) :- role(Role), sum(bag(Role, Amount), Amount, Total)." ]
  in
  let result = execute source in
  let rows = named_integer_rows result "total" in
  assert_bool ("unexpected Bag Sum rows: " ^ show_named_rows rows)
    (rows = [ ("alice", Z.of_int 8); ("bob", Z.of_int 4) ]);
  assert_equal ~printer:string_of_int 3 (List.length (relation result "bag").rows)

let test_c4g_paid_to_sum_and_external_proofs _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred tx_output(payment_key_hash::out, integer::out) is nondet.";
        "pred beneficiary(payment_key_hash::out) is nondet.";
        "pred paid(payment_key_hash::out, integer::out) is nondet.";
        "beneficiary(" ^ key_lit "aa" ^ ").";
        "beneficiary(" ^ key_lit "bb" ^ ").";
        "paid(P, Total) :- beneficiary(P), sum(tx_output(P, Amount), Amount, Total)." ]
  in
  let result =
    execute ~outputs:[ (pkh "aa", Z.of_int 5); (pkh "aa", Z.of_int 7);
                       (pkh "bb", Z.of_int 7); (pkh "cc", Z.of_int 7) ] source
  in
  assert_equal [ (pad28 "aa", Z.of_int 12); (pad28 "bb", Z.of_int 7) ]
    (named_integer_rows result "paid");
  (match result.aggregate_checks with
   | [ _first; check ] ->
       (match check.operation with
        | P.Sum { value_column; value_type; _ } ->
            assert_equal 1 value_column;
            assert_equal C.Integer value_type
        | P.Count -> assert_failure "expected Sum operation");
       (match check.matched with
        | { matched_proof = E.External_typed { relation; _ }; _ } :: _ ->
            assert_equal "tx_output" relation
        | _ -> assert_failure "Sum lost the C4g typed external proof")
   | _ -> assert_failure "expected one deduplicated paid Sum observation");
  assert_text "sum-observation relation=tx_output" (E.explain result);
  assert_text "selector_column=1" (E.explain result)

let test_sum_reorders_after_producer_and_feeds_call _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred role(role::out) is nondet.";
        "pred item(role::in, integer::out) is nondet.";
        "pred consume(integer::in) is det.";
        "pred total(role::out, integer::out) is det.";
        "role(admin).";
        "item(admin, 3).";
        "item(admin, 4).";
        "consume(7).";
        "total(Role, Total) :- sum(item(Role, Amount), Amount, Total), role(Role), consume(Total)." ]
  in
  let analysis = analyze source in
  let plan =
    match List.find_opt (fun (rule : P.rule_plan) -> rule.head.predicate = "total")
            analysis.planner.rules with
    | Some rule -> rule
    | None -> assert_failure "missing total Sum plan"
  in
  (match plan.goals with
   | [ producer; aggregate; call ] ->
       assert_equal 1 producer.source_index;
       assert_equal 0 aggregate.source_index;
       assert_equal [ "Role" ] aggregate.binding_before;
       assert_equal [ "Role"; "Total" ] aggregate.binding_after;
       assert_equal 2 call.source_index
   | _ -> assert_failure "unexpected reordered Sum schedule");
  let result = execute source in
  assert_equal [ ("admin", Z.of_int 7) ] (named_integer_rows result "total");
  assert_bool "Sum result did not feed the following call"
    (List.exists (fun (check : E.call_check) -> check.predicate = "consume")
       result.call_checks)

let test_sum_comparison_equal_and_exceed _ =
  let source needed =
    String.concat "\n"
      [ signatory_decl;
        "pred item(integer::out) is nondet.";
        "pred total(integer::out) is det.";
        "item(5).";
        "item(7).";
        Printf.sprintf "total(Total) :- sum(item(Amount), Amount, Total), Total >= %d." needed ]
  in
  let equal = execute (source 12) in
  assert_equal [ Z.of_int 12 ] (integer_rows equal "total");
  let exceed = execute (source 13) in
  assert_equal [] (integer_rows exceed "total");
  assert_bool "failed typed comparison is observed"
    (List.exists (fun (check : E.comparison_check) -> not check.passed)
       exceed.comparison_checks)

let test_sum_checked_shape_rejections _ =
  let prefix =
    String.concat "\n"
      [ signatory_decl;
        "pred item(integer::out) is nondet.";
        "pred total(integer::out) is det." ]
  in
  let source lines = String.concat "\n" (prefix :: lines) in
  expect_checked_errors
    [ ("literal aggregate selector",
       source [ "total(Total) :- sum(item(1), 1, Total)." ],
       "CLOG-E2021");
      ("anonymous aggregate selector",
       source [ "total(Total) :- sum(item(_), _, Total)." ],
       "CLOG-E2021");
      ("anonymous result",
       source [ "total(Total) :- sum(item(Amount), Amount, _)." ],
       "CLOG-E2021");
      ("literal result",
       source [ "total(Total) :- sum(item(Amount), Amount, 0)." ],
       "CLOG-E2021");
      ("selector-equal result",
       source [ "total(Total) :- sum(item(Amount), Amount, Amount)." ],
       "CLOG-E2021");
      ("pre-bound result",
       String.concat "\n"
         [ signatory_decl;
           "pred item(integer::out) is nondet.";
           "pred known(integer::out) is nondet.";
           "pred total(integer::out) is det.";
           "known(0).";
           "total(Total) :- known(Total), sum(item(Amount), Amount, Total)." ],
       "CLOG-E2021");
      ("fresh non-selector target column",
       String.concat "\n"
         [ signatory_decl;
           "pred item(integer::out, integer::out) is nondet.";
           "pred total(integer::out) is det.";
           "total(Total) :- sum(item(Amount, Other), Amount, Total)." ],
       "CLOG-E2003");
      ("aggregate-local selector in later goal",
       String.concat "\n"
         [ signatory_decl;
           "pred item(integer::out) is nondet.";
           "pred consume(integer::in) is det.";
           "pred total(integer::out) is det.";
           "total(Total) :- sum(item(Amount), Amount, Total), consume(Amount)." ],
       "CLOG-E2021");
      ("aggregate-local selector in comparison",
       String.concat "\n"
         [ signatory_decl;
           "pred item(integer::out) is nondet.";
           "pred total(integer::out) is det.";
           "total(Total) :- sum(item(Amount), Amount, Total), Total >= Amount." ],
       "CLOG-E2021") ]

let test_huge_z_sum _ =
  let positive = "999999999999999999999999999999999999999999999999" in
  let negative = "-888888888888888888888888888888888888888888888888" in
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred item(integer::out) is nondet.";
        "pred total(integer::out) is det.";
        "item(" ^ positive ^ ").";
        "item(" ^ negative ^ ").";
        "total(Total) :- sum(item(Amount), Amount, Total)." ]
  in
  let result = execute source in
  assert_equal [ Z.of_string "111111111111111111111111111111111111111111111111" ]
    (integer_rows result "total")

let test_sum_shape_and_reservation_fail_closed _ =
  let prefix =
    signatory_decl ^ "\n\
     pred item(integer::out) is nondet.\n\
     pred total(integer::out) is det.\n"
  in
  expect_checked_error
    (prefix ^ "total(Total) :- sum(item(1), Amount, Total).\n") "CLOG-E2022";
  expect_checked_error
    (prefix ^ "total(Total) :- sum(item(Amount), _, Total).\n") "CLOG-E2021";
  expect_checked_error
    (signatory_decl ^ "\npred item(integer::out, integer::out) is nondet.\n" ^
     "pred total(integer::out) is det.\n" ^
     "total(Total) :- sum(item(Amount, Amount), Amount, Total).\n")
    "CLOG-E2022";
  expect_checked_error
    (signatory_decl ^ "\npred item(string::out) is nondet.\n" ^
     "pred total(integer::out) is det.\n" ^
     "total(Total) :- sum(item(Amount), Amount, Total).\n") "CLOG-E2022";
  expect_checked_error
    (signatory_decl ^ "\npred item(role::in, integer::out) is nondet.\n" ^
     "pred total(integer::out) is det.\n" ^
     "total(Total) :- sum(item(Role, Amount), Amount, Total).\n") "CLOG-E2003";
  expect_checked_error
    (signatory_decl ^ "\npred item(integer::out) is nondet.\n" ^
     "pred total(integer::out) is det.\n" ^
     "total(Total) :- sum(item(wrapper(X)), X, Total).\n") "CLOG-E2008";
  let compound =
    signatory_decl ^ "\npred item(role::in, integer::out) is nondet.\n" ^
    "pred total(integer::out) is det.\n" ^
    "total(Total) :- sum(item(wrapper(X), X), X, Total).\n"
  in
  expect_checked_error compound "CLOG-E2008";
  expect_checked_error
    (prefix ^ "total(Total) :- not sum(item(Amount), Amount, Total).\n") "CLOG-E2020";
  expect_checked_error "pred sum(integer::out) is det.\n" "CLOG-E2012";
  expect_checked_error "sum(1).\n" "CLOG-E2012";
  expect_checked_error "sum(X) :- known(X).\n" "CLOG-E2012";
  expect_checked_error
    (signatory_decl ^ "\npred item(integer::out) is nondet.\n" ^
     "?- sum(item(Amount), Amount, Total).\n") "CLOG-E2025";
  expect_checked_error
    (signatory_decl ^ "\npred item(integer::out) is nondet.\n" ^
     "pred total(integer::out) is det.\n" ^
     "total(Total) :- sum(item(Amount), Amount, Total), T >= 1.\n")
    "CLOG-E2003"

let test_sum_dependency_and_bound_rejections _ =
  let recursive =
    signatory_decl ^ "\npred p(integer::out) is nondet.\n" ^
    "p(Total) :- sum(p(Amount), Amount, Total).\n"
  in
  expect_planner_error recursive "CLOG-E2414";
  let exact =
    signatory_decl ^ "\npred item(integer::out) is nondet.\n" ^
    "pred total(integer::out) is det.\nitem(1).\nitem(2).\n" ^
    "total(Total) :- sum(item(Amount), Amount, Total).\n"
  in
  let result = execute ~maximum:2 exact in
  assert_equal [ Z.of_int 3 ] (integer_rows result "total");
  let over =
    exact ^ "item(3).\n"
  in
  (match R.analyze_source ~filename:"sum-focused.clog"
           ~bounds:(bounds_for ~maximum:2 over) over with
   | Ok _ -> assert_failure "admitted Sum target exceeded its finite row bound"
   | Error error -> assert_equal "CLOG-E2304" error.R.code)

let test_sum_runtime_external_bound_fails_closed _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred tx_output(payment_key_hash::out, integer::out) is nondet.";
        "pred total(integer::out) is det.";
        "total(Total) :- sum(tx_output(_, Amount), Amount, Total)." ]
  in
  let analysis = analyze ~maximum:1 ~outputs:[ (pkh "aa", Z.one) ] source in
  let values =
    [ F.Named { type_name = "payment_key_hash"; atom = "bb" };
      F.Integer (Z.of_int 2) ]
  in
  let origin : R.typed_external_origin =
    { relation = R.Tx_output; fixture_index = Z.one; fixture_values = values }
  in
  let extra : R.typed_external_row =
    { id = "forged-overflow"; values; origin }
  in
  let outputs =
    { analysis.outputs with source_occurrence_count = Z.of_int 2;
      admitted_count = Z.of_int 2; rows = analysis.outputs.rows @ [ extra ] }
  in
  match E.execute { analysis with R.outputs = outputs } with
  | Ok _ -> assert_failure "forged Sum target overflow was accepted at runtime"
  | Error error -> assert_equal "CLOG-E2618" error.code

let test_sum_derived_bag_rejected _ =
  let source =
    String.concat "\n"
      [ signatory_decl;
        "pred bag(integer::out) is nondet bag.";
        "pred source(integer::out) is nondet.";
        "pred total(integer::out) is det.";
        "source(1).";
        "bag(1).";
        "bag(X) :- source(X).";
        "total(Total) :- sum(bag(Amount), Amount, Total)." ]
  in
  expect_planner_error source "CLOG-E2420"

let forged_sum_source =
  String.concat "\n"
    [ signatory_decl;
      "pred item(integer::out) is nondet.";
      "pred total(integer::out) is det.";
      "item(1).";
      "item(2).";
      "total(Total) :- sum(item(Amount), Amount, Total)." ]

let has_sum_goal (rule : P.rule_plan) =
  List.exists
    (fun (goal : P.scheduled_goal) ->
      match goal.goal.aggregate with Some (C.Sum _) -> true | _ -> false)
    rule.goals

let rewrite_sum_rules rewrite rules =
  List.map
    (fun (rule : P.rule_plan) ->
      if has_sum_goal rule then
        { rule with
          goals =
            List.map
              (fun (goal : P.scheduled_goal) ->
                if
                  match goal.goal.aggregate with
                  | Some (C.Sum _) -> true
                  | Some (C.Count _) | None -> false
                then rewrite goal
                else goal)
              rule.goals }
      else rule)
    rules

let rewrite_sum_evidence rewrite (goal : P.scheduled_goal) =
  match goal.aggregate_evidence with
  | Some evidence ->
      { goal with aggregate_evidence = Some (rewrite evidence) }
  | None -> goal

let rewrite_sum_operation rewrite (goal : P.scheduled_goal) =
  match goal.aggregate_evidence with
  | Some evidence ->
      (match evidence.operation with
       | P.Sum
           { value_name; value_selector; value_span; value_target_span;
             value_column; value_type } ->
           { goal with
             aggregate_evidence =
               Some
                 { evidence with
                   operation =
                     rewrite ~value_name ~value_selector ~value_span
                       ~value_target_span ~value_column ~value_type } }
       | P.Count -> goal)
  | None -> goal

let rewrite_sum_planner rewrite (planner : P.t) =
  { planner with P.rules = rewrite_sum_rules rewrite planner.rules }

let expect_forged_sum_plan_error label transform =
  let analysis = analyze forged_sum_source in
  let expected_span =
    match analysis.R.checked_program with
    | statement :: _ -> statement.span
    | [] -> assert_failure "valid forged Sum source has no checked statements"
  in
  let forged =
    { analysis with
      R.planner = transform analysis.R.planner }
  in
  match E.execute forged with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error ->
      assert_equal ~msg:label "CLOG-E2617" error.code;
      assert_equal ~msg:(label ^ " location") expected_span error.span

let test_forged_sum_plan_evidence_fails_closed _ =
  let mutations =
    [ ("operation changed to Count",
       rewrite_sum_planner (fun goal ->
           match goal.aggregate_evidence with
           | Some evidence ->
               { goal with
                 aggregate_evidence =
                   Some { evidence with P.operation = P.Count } }
           | None -> goal));
      ("selector name changed",
       rewrite_sum_planner
         (rewrite_sum_operation
            (fun ~value_name:_ ~value_selector ~value_span ~value_target_span
                ~value_column ~value_type ->
              P.Sum
                { value_name = "Forged"; value_selector; value_span;
                  value_target_span; value_column; value_type })));
      ("selector source span changed",
       rewrite_sum_planner
         (rewrite_sum_operation
            (fun ~value_name ~value_selector ~value_span:_ ~value_target_span
                ~value_column ~value_type ->
              P.Sum
                { value_name;
                  value_selector = { value_selector with span = value_target_span };
                  value_span = value_target_span; value_target_span; value_column;
                  value_type })));
      ("selector target span changed",
       rewrite_sum_planner
         (rewrite_sum_operation
            (fun ~value_name ~value_selector ~value_span ~value_target_span:_
                ~value_column ~value_type ->
              P.Sum
                { value_name; value_selector; value_span;
                  value_target_span = value_span; value_column; value_type })));
      ("selector column changed",
       rewrite_sum_planner
         (rewrite_sum_operation
            (fun ~value_name ~value_selector ~value_span ~value_target_span
                ~value_column ~value_type ->
              P.Sum
                { value_name; value_selector; value_span; value_target_span;
                  value_column = value_column + 1; value_type })));
      ("selector type changed",
       rewrite_sum_planner
         (rewrite_sum_operation
            (fun ~value_name ~value_selector ~value_span ~value_target_span
                ~value_column ~value_type:_ ->
              P.Sum
                { value_name; value_selector; value_span; value_target_span;
                  value_column; value_type = C.String })));
      ("binding before changed",
       rewrite_sum_planner (fun goal -> { goal with binding_before = [ "Forged" ] }));
      ("binding after changed",
       rewrite_sum_planner (fun goal -> { goal with binding_after = [] }));
      ("finite bound changed",
       rewrite_sum_planner
         (rewrite_sum_evidence (fun evidence ->
              { evidence with finite_bound = Z.zero })));
      ("predicate identity changed",
       rewrite_sum_planner
         (rewrite_sum_evidence (fun evidence ->
              { evidence with predicate_plan_identity = "forged" }))) ]
  in
  List.iter
    (fun (label, transform) -> expect_forged_sum_plan_error label transform)
    mutations

let test_forged_sum_source_evidence_fails_closed _ =
  expect_forged_sum_plan_error "aggregate source index changed"
    (rewrite_sum_planner (fun goal -> { goal with source_index = 99 }));
  expect_forged_sum_plan_error "aggregate rule removed" (fun planner ->
      { planner with P.rules = List.filter (fun rule -> not (has_sum_goal rule)) planner.rules })

let test_explain_is_stable_and_selector_complete _ =
  let source =
    basic_source
      "total(Role, Total) :- role(Role), sum(item(Role, Amount), Amount, Total)."
  in
  let result = execute source in
  let first = E.explain result in
  assert_equal first (E.explain result);
  assert_text "operation=Sum" first;
  assert_text "match_count=2" first;
  assert_text "matched-row row_id=" first;
  assert_text "source-proof predicate=item" first

let suite =
  "sum_execution"
  >::: [ "parse pretty and located markers" >:: test_parse_pretty_and_located_markers;
         "empty singleton multiple set duplicate" >:: test_empty_singleton_multiple_and_set_duplicate;
         "bag duplicates and filters" >:: test_extensional_bag_duplicates_and_filter_identity;
         "C4g paid-to external proofs" >:: test_c4g_paid_to_sum_and_external_proofs;
         "reorder and following call" >:: test_sum_reorders_after_producer_and_feeds_call;
         "typed comparison" >:: test_sum_comparison_equal_and_exceed;
         "checked shape rejections" >:: test_sum_checked_shape_rejections;
         "huge Z arithmetic" >:: test_huge_z_sum;
         "shape and reservation failures" >:: test_sum_shape_and_reservation_fail_closed;
         "dependency and finite bound" >:: test_sum_dependency_and_bound_rejections;
         "runtime external bound" >:: test_sum_runtime_external_bound_fails_closed;
         "derived Bag rejection" >:: test_sum_derived_bag_rejected;
         "forged Sum plan evidence" >:: test_forged_sum_plan_evidence_fails_closed;
         "forged Sum source evidence" >:: test_forged_sum_source_evidence_fails_closed;
         "stable explain selector evidence" >:: test_explain_is_stable_and_selector_complete ]

let () = run_test_tt_main suite
