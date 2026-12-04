open OUnit2

module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner

let parse_ok ?(filename = "aggregate.clog") source =
  match S.parse ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let checked_ok ?filename source =
  match C.check_program (parse_ok ?filename source) with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let declarative_ok ?filename source =
  match C.check_declarative_program (parse_ok ?filename source) with
  | Ok program -> program
  | Error error -> assert_failure (C.format_error error)

let checked_error ?(filename = "aggregate.clog") code source =
  match C.check_program (parse_ok ~filename source) with
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error error ->
      assert_equal code error.code;
      error

let syntax_rule program =
  match
    List.find_map
      (fun (statement : S.statement S.located) ->
        match statement.node with
        | S.Rule rule -> Some rule
        | S.Predicate _ | S.Fact _ | S.Query _ -> None)
      program
  with
  | Some rule -> rule
  | None -> assert_failure "expected a syntax rule"

let checked_rule program =
  match
    List.find_map
      (fun (statement : C.statement) ->
        match statement.form with
        | C.Rule rule -> Some rule
        | C.Predicate _ | C.Fact _ | C.Query _ -> None)
      program
  with
  | Some rule -> rule
  | None -> assert_failure "expected a checked rule"

let declaration_names program =
  List.filter_map
    (fun (statement : C.statement) ->
      match statement.form with
      | C.Predicate declaration -> Some declaration.name
      | C.Fact _ | C.Rule _ | C.Query _ -> None)
    program

let bounds program =
  List.map
    (fun predicate -> { P.predicate; maximum = Z.of_int 8 })
    (declaration_names program)

let contains text fragment =
  try
    ignore (Str.search_forward (Str.regexp_string fragment) text 0);
    true
  with Not_found -> false

(* FAM-2 (lane 91): the payment_key_hash fact position takes a 56-hex
   string literal, never a free atom. *)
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

let alice_hex_lit = "\"" ^ hex_of_bytes (pad28 "alice") ^ "\""

let aggregate_source =
  "pred role(role::out) is nondet.\n\
   pred authorized(role::in, payment_key_hash::out) is nondet.\n\
   pred role_count(role::out, integer::out) is nondet.\n\
   role(admin).\n\
   authorized(admin, "
  ^ alice_hex_lit ^ ").\n\
   role_count(Role, Count) :- role(Role), count(authorized(Role, _), Count).\n"

let test_parse_pretty_round_trip _ =
  let program = parse_ok aggregate_source in
  let pretty = S.pretty program in
  assert_bool "pretty form contains the structural count goal"
    (String.contains pretty 'c' &&
     try
       Str.search_forward
         (Str.regexp_string "count(authorized(Role, _), Count)") pretty 0 >= 0
     with Not_found -> false);
  assert_equal pretty (S.pretty (parse_ok pretty))

let test_located_aggregate_and_result_spans _ =
  let rule = syntax_rule (parse_ok ~filename:"spans.clog" aggregate_source) in
  match rule.body with
  | [ _; goal ] -> (
      assert_bool "aggregate is first-class" (Option.is_some goal.node.aggregate);
      match goal.node.aggregate with
      | Some { node = S.Count { result; _ }; span = aggregate_span } ->
          assert_equal aggregate_span goal.span;
          assert_equal 6 aggregate_span.start_pos.line;
          assert_equal 40 aggregate_span.start_pos.column;
          assert_equal 73 aggregate_span.end_pos.column;
          assert_equal 6 result.span.start_pos.line;
          assert_equal 67 result.span.start_pos.column;
           assert_equal 72 result.span.end_pos.column
      | Some { node = S.Sum _; _ } -> assert_failure "expected located Count marker"
      | None -> assert_failure "missing located Count marker")
  | _ -> assert_failure "unexpected aggregate rule body"

let test_source_order_binding_and_typed_result _ =
  let source =
    "pred role(role::out) is nondet.\n\
     pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred consume(integer::in) is det.\n\
     pred role_count(role::out, integer::out) is nondet.\n\
     role_count(Role, Count) :- role(Role), count(authorized(Role, _), Count), consume(Count).\n"
  in
  let rule = checked_rule (checked_ok source) in
  match rule.body with
  | [ first; aggregate; later ] -> (
      assert_equal "role" first.atom.predicate;
      assert_equal [] first.binding_before;
      assert_equal [ "Role" ] first.binding_after;
      assert_equal "authorized" aggregate.atom.predicate;
      assert_equal [ "Role" ] aggregate.binding_before;
      assert_equal [ "Count"; "Role" ] aggregate.binding_after;
      assert_equal "consume" later.atom.predicate;
      assert_equal [ "Count"; "Role" ] later.binding_before;
      assert_equal [ "Count"; "Role" ] later.binding_after;
      match aggregate.aggregate with
      | Some (C.Count { result; _ }) -> assert_equal C.Integer result.typ
      | Some (C.Sum _) -> assert_failure "expected checked Count marker"
      | None -> assert_failure "checked goal lost Count marker")
  | _ -> assert_failure "unexpected checked aggregate rule body"

let test_all_out_count_is_typed _ =
  let source =
    "pred event(role::out, payment_key_hash::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     total(Count) :- count(event(_, _), Count).\n"
  in
  let program = checked_ok source in
  let rule = checked_rule program in
  match rule.body with
  | [ goal ] -> (
      match goal.aggregate with
      | Some (C.Count { result; _ }) -> assert_equal C.Integer result.typ
      | Some (C.Sum _) -> assert_failure "expected checked Count marker"
      | None -> assert_failure "all-Out relation lost Count marker")
  | _ -> assert_failure "unexpected all-Out count body"

let test_unground_group_key _ =
  let source =
    "pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     total(Count) :- count(authorized(Role, _), Count).\n"
  in
  let error = checked_error "CLOG-E2023" source in
  assert_equal 3 error.span.start_pos.line

let test_named_counted_out_rejected _ =
  let source =
    "pred role(role::out) is nondet.\n\
     pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     total(Count) :- role(Role), count(authorized(Role, alice), Count).\n"
  in
  let error = checked_error "CLOG-E2022" source in
  assert_equal 4 error.span.start_pos.line

let test_negated_count_rejected _ =
  let source =
    "pred role(role::out) is nondet.\n\
     pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     total(Count) :- role(Role), not count(authorized(Role, _), Count).\n"
  in
  let error = checked_error "CLOG-E2020" source in
  assert_equal 4 error.span.start_pos.line

let test_count_result_shape_errors _ =
  let prefix =
    "pred role(role::out) is nondet.\n\
     pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred total(integer::out) is det.\n"
  in
  let cases =
    [
      ("literal", "total(Count) :- role(Role), count(authorized(Role, _), 1).", "CLOG-E2021");
      ("anonymous", "total(Count) :- role(Role), count(authorized(Role, _), _).", "CLOG-E2021");
      ( "already bound",
        "total(Count) :- role(Role), total(Count), count(authorized(Role, _), Count).",
        "CLOG-E2021" );
      ( "wrong reused type",
        "pred text(string::out) is det.\ntext(X) :- role(Role), count(authorized(Role, _), X).",
        "CLOG-E2004" );
    ]
  in
  List.iter
    (fun (label, body, code) ->
      let source =
        if String.equal label "wrong reused type" then
          "pred role(role::out) is nondet.\n\
           pred authorized(role::in, payment_key_hash::out) is nondet.\n" ^ body ^ "\n"
        else prefix ^ body ^ "\n"
      in
      let error = checked_error code source in
      assert_bool (label ^ " has a located result error")
        (error.span.start_pos.line > 0))
    cases

let test_compound_group_key_keeps_e2008 _ =
  let source =
    "pred role(role::out) is nondet.\n\
     pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred total(integer::out) is det.\n\
     total(Count) :- role(Role), count(authorized(wrapper(Role), _), Count).\n"
  in
  let error = checked_error "CLOG-E2008" source in
  assert_equal 4 error.span.start_pos.line

let test_query_count_is_deferred _ =
  let source =
    "pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     ?- count(authorized(admin, _), Count).\n"
  in
  let error = checked_error "CLOG-E2025" source in
  assert_equal 2 error.span.start_pos.line

let test_count_is_reserved_outside_aggregate_goals _ =
  let cases =
    [
      "pred count(integer::in) is det.\n";
      "count(1).\n";
      "count(X) :- known(X).\n";
      "pred result(integer::out) is det.\nresult(X) :- count(X).\n";
    ]
  in
  List.iter
    (fun source ->
      let error = checked_error "CLOG-E2012" source in
      assert_bool "reserved count error is located"
        (error.span.start_pos.line > 0))
    cases

let test_declarative_ir_keeps_marker_and_neutral_bindings _ =
  let source =
    "pred role(role::out) is nondet.\n\
     pred authorized(role::in, payment_key_hash::out) is nondet.\n\
     pred total(role::out, integer::out) is det.\n\
     total(Role, Count) :- count(authorized(Role, _), Count), role(Role).\n"
  in
  let rule = checked_rule (declarative_ok source) in
  match rule.body with
  | [ aggregate; later ] -> (
      assert_equal [] aggregate.binding_before;
      assert_equal [] aggregate.binding_after;
      assert_equal [] later.binding_before;
      assert_equal [] later.binding_after;
      match aggregate.aggregate with
      | Some (C.Count { result; _ }) -> assert_equal C.Integer result.typ
      | Some (C.Sum _) -> assert_failure "expected declarative Count marker"
      | None -> assert_failure "declarative IR lost Count marker")
  | _ -> assert_failure "unexpected declarative rule body"

let test_planner_certifies_aggregate_schedule _ =
  let program = declarative_ok aggregate_source in
  let direct_plan =
    match P.plan ~bounds:(bounds program) program with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  let scheduled_goal =
    match List.find_map
            (fun (rule : P.rule_plan) ->
              List.find_opt
                (fun (goal : P.scheduled_goal) ->
                  String.equal goal.goal.atom.predicate "authorized")
                rule.goals)
            direct_plan.rules with
    | Some goal -> goal
    | None -> assert_failure "missing scheduled Count goal"
  in
  assert_equal 1 scheduled_goal.source_index;
  assert_equal [ "Role" ] scheduled_goal.binding_before;
  assert_equal [ "Count"; "Role" ] scheduled_goal.binding_after;
  assert_bool "Count evidence is present"
    (Option.is_some scheduled_goal.aggregate_evidence);
  let source_plan =
    match
      P.plan_source ~filename:"source.clog" ~bounds:(bounds program) aggregate_source
    with
    | Ok plan -> plan
    | Error error -> assert_failure (P.format_error error)
  in
  assert_bool "planner explain renders Count evidence"
    (contains (P.explain source_plan) "Count(relation=authorized")

let suite =
  "aggregate_foundation"
  >::: [
         "parse and pretty round-trip" >:: test_parse_pretty_round_trip;
         "located aggregate and result" >:: test_located_aggregate_and_result_spans;
         "source-order binding and result" >:: test_source_order_binding_and_typed_result;
         "all-Out count" >:: test_all_out_count_is_typed;
         "unground group key" >:: test_unground_group_key;
         "named counted Out" >:: test_named_counted_out_rejected;
         "negated count" >:: test_negated_count_rejected;
         "count result shape" >:: test_count_result_shape_errors;
         "compound group key" >:: test_compound_group_key_keeps_e2008;
         "query count" >:: test_query_count_is_deferred;
         "reserved count" >:: test_count_is_reserved_outside_aggregate_goals;
         "declarative marker" >:: test_declarative_ir_keeps_marker_and_neutral_bindings;
         "planner certifies aggregate schedule" >:: test_planner_certifies_aggregate_schedule;
       ]

let () = run_test_tt_main suite
