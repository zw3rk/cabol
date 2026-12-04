(* L2a (residual-closure 2026-10-05) — the CLG-11 bounded aggregates land on
   the locked check route: `count/2` and `sum/3`.

   Evidence classes:

   (a) check-positive minimal locked modules for both builtins in the
       sanctioned register shapes — the counted target is a finite helper
       relation (user facts, an imported relation, or a helper walking a
       bounded import), the aggregate runs before the single policy
       comparison, and the manifest records each aggregate as
       (goal, counted relation, line, column);
   (b) value-level evidence: the aggregate SEMANTICS the locked shapes
       sanction are the reference-executed count/2 and sum/3 of the typed
       route — concrete counts (0/2 over facts) and keyed sums (concrete
       output fixtures) execute to real integers on the reference executor,
       and the locked route accepts exactly those shapes as locked modules;
   (c) located refusals for unbounded/mis-moded uses: aggregate over a
       reserved builtin (parse), aggregate over an aggregate-defined
       relation (CLOG-E3021), non-fresh or anonymous results (CLOG-E3019),
       sum values not fresh / not at an integer Out column / absent from
       the counted goal (CLOG-E3020), aggregate-local variables do not
       leak into the outer body (CLOG-E3009), and the reserved names are
       not user-definable (CLOG-E3006). Malformed aggregate shapes (wrong
       arities, non-variable result) refuse at parse with located spans. *)

open OUnit2

module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core
module S = Cabol_cardalog.Syntax
module C = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module F = Cabol_cardalog.Fact_catalog
module T = Cabol_kernel.Types

(* {1 Position helpers — every refusal asserts its exact source position} *)

let lines_of source = String.split_on_char '\n' source

let line_text source line =
  match List.nth_opt (lines_of source) (line - 1) with
  | Some text -> text
  | None -> failwith (Printf.sprintf "no line %d in source" line)

(* First 1-based column of [needle] on [line]. *)
let column_of source line needle =
  let text = line_text source line in
  match Str.search_forward (Str.regexp_string needle) text 0 with
  | exception Not_found ->
      failwith (Printf.sprintf "`%s` not on line %d: %s" needle line text)
  | position -> position + 1

(* Last 1-based column of [needle] on [line] — for variables that occur
   more than once (the aggregate's result is the rightmost occurrence). *)
let column_of_last source line needle =
  let text = line_text source line in
  let rec scan from last =
    match Str.search_forward (Str.regexp_string needle) text from with
    | exception Not_found -> (
        match last with
        | Some position -> position + 1
        | None -> failwith (Printf.sprintf "`%s` not on line %d: %s" needle line text))
    | position -> scan (position + 1) (Some position)
  in
  scan 0 None

(* The first body line of the probe entry (the line after its head). *)
let entry_body_line source =
  let rec scan index = function
    | [] -> failwith "no probe entry head in source"
    | text :: rest ->
        if String.starts_with ~prefix:"probe(script_context" (String.trim text) then
          index + 1
        else scan (index + 1) rest
  in
  scan 1 (lines_of source)

(* {1 Locked-route harness} *)

let hex56 seed = String.concat "" (List.init 56 (fun _ -> seed))

let decls_and_helpers =
  ":- predicate(owner/1).\n\
   :- argument(owner/1, 1, payment_key_hash, out).\n\
   :- determinism(owner/1, nondet).\n\
   :- predicate(threshold/1).\n\
   :- argument(threshold/1, 1, integer, out).\n\
   :- determinism(threshold/1, semidet).\n"

let pkh_fact seed = "owner(pkh('" ^ hex56 seed ^ "')).\n"

let helper_facts =
  pkh_fact "a" ^ pkh_fact "b" ^ pkh_fact "c" ^ "threshold(3).\n"

(* A locked module whose ENTRY body is [body]; optional declarations and
   helper clauses precede the entry. The entry head is the schema-checked
   spending path, so TxInfo is bound in the body. *)
let module_with ?(decls = "") ?(helpers = "") body =
  ":- module(l2a_agg_probe, [probe/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
\n\
   :- plutus(v3).\n\
   :- export_validator(probe/1).\n" ^ decls ^ helpers
  ^ "probe(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))) :-\n    "
  ^ body ^ ".\n"

let check_ok ?(filename = "l2a-agg.clog") source =
  match LS.check_program ~filename source with
  | Ok summary -> summary
  | Error error ->
      assert_failure (Printf.sprintf "expected acceptance, got %s" (LS.format_error error))

let expect_refusal ?(filename = "l2a-agg.clog") code line column source =
  match LS.check_program ~filename source with
  | Ok _summary ->
      assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error ->
      assert_equal ~msg:"refusal code" code error.LC.code;
      assert_equal ~msg:"refusal line" line error.LC.span.S.start_pos.S.line;
      assert_equal ~msg:"refusal column" column error.LC.span.S.start_pos.S.column;
      assert_equal ~msg:"refusal filename" filename error.LC.span.S.start_pos.S.filename;
      error

let expect_parse_refusal ?(filename = "l2a-agg.clog") line column source =
  match LS.check_program ~filename source with
  | Ok _summary -> assert_failure "expected a parse-shape refusal, got acceptance"
  | Error error ->
      assert_equal ~msg:"parse refusal code" "CLOG-LC2-E-PARSE" error.LC.code;
      assert_equal ~msg:"parse refusal kind" `Parse error.LC.kind;
      assert_equal ~msg:"parse refusal line" line error.LC.span.S.start_pos.S.line;
      assert_equal ~msg:"parse refusal column" column error.LC.span.S.start_pos.S.column;
      ()


let assert_contains label needle text =
  assert_bool label
    (try ignore (Str.search_forward (Str.regexp_string needle) text 0); true
     with Not_found -> false)

(* {1 (a) Check-positive: the sanctioned shapes} *)

let test_count_over_helper_facts_accepted _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts "count(owner(_), Count)"
  in
  let summary = check_ok source in
  let body = entry_body_line source in
  assert_equal
    [ ("count", "owner/1", body, 5) ]
    summary.LS.aggregates

let test_threshold_compare_after_count_accepted _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts
      "threshold(Required),\n    count(owner(_), Count),\n    Required <= Count"
  in
  let summary = check_ok source in
  let body = entry_body_line source in
  assert_equal
    [ ("count", "owner/1", body + 1, 5) ]
    summary.LS.aggregates

let test_count_and_sum_over_imported_relation_accepted _ =
  (* The CU-040 shape: a bound key at the payee column filters both the
     counted and the summed enumerations; the sum's value sits at the
     integer Out column. *)
  let source =
    module_with
      "tx_output(Owner, _Any),\n    count(tx_output(Owner, _), OwnerOutputCount),\n    1 <= OwnerOutputCount,\n    sum(tx_output(Owner, Paid), Paid, TotalToOwner),\n    TotalToOwner >= 5"
  in
  let summary = check_ok source in
  assert_equal
    [ ("count", "tx_output/2"); ("sum", "tx_output/2") ]
    (List.map (fun (goal, relation, _line, _column) -> (goal, relation)) summary.LS.aggregates)

let test_traversal_bound_used_by_aggregate_inner_call _ =
  (* The bound's relation is called ONLY inside the counted goal — the
     bound is used (LD-D2), and the enumeration stays bounded by the
     imported signatories walk. *)
  let present_decls =
    ":- predicate(present/2).\n\
     :- argument(present/2, 1, tx_info, in).\n\
     :- argument(present/2, 2, payment_key_hash, out).\n\
     :- determinism(present/2, nondet).\n"
  in
  let present_helper = "present(TxInfo, Key) :- tx_signer(TxInfo, Key).\n" in
  let source =
    ":- module(l2a_agg_bound, [probe/1]).\n\
     :- use_module(cardano_plutus_v3).\n\
\n\
     :- plutus(v3).\n\
     :- export_validator(probe/1).\n\
     :- traversal_bound(tx_signer/2, signatories_of(1)).\n"
    ^ present_decls ^ present_helper
    ^ "probe(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, nothing))) :-\n    count(present(TxInfo, _), SignedCount).\n"
  in
  let summary = check_ok source in
  assert_equal
    [ ("count", "present/2") ]
    (List.map (fun (goal, relation, _line, _column) -> (goal, relation)) summary.LS.aggregates)

(* {1 (b) Value-level: the sanctioned shapes are the reference-executed
       aggregates of the typed route} *)

let typed_parse_ok source =
  match S.parse ~filename:"l2a-typed.clog" source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let typed_execute ?outputs source =
  let program = typed_parse_ok source in
  let checked =
    match C.check_declarative_program program with
    | Ok checked -> checked
    | Error error -> assert_failure (C.format_error error)
  in
  let declaration_names =
    List.filter_map
      (fun (statement : C.statement) ->
        match statement.form with
        | C.Predicate declaration -> Some declaration.name
        | C.Fact _ | C.Rule _ | C.Query _ -> None)
      checked
  in
  let bounds =
    List.map
      (fun predicate -> { P.predicate; maximum = Z.of_int 16 })
      declaration_names
  in
  let analysis =
    match R.analyze_source ~filename:"l2a-typed.clog" ~bounds ?outputs source with
    | Ok analysis -> analysis
    | Error error -> assert_failure (R.format_error error)
  in
  match E.execute analysis with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

let typed_integer_rows result name =
  let relation =
    match
      List.find_opt
        (fun (relation : E.relation) -> String.equal relation.declaration.C.name name)
        result.E.relations
    with
    | Some relation -> relation
    | None -> assert_failure ("missing relation " ^ name)
  in
  List.sort (fun left right -> Z.compare left right)
    (List.filter_map
       (fun (row : E.row) ->
         match row.values with
         | [ F.Integer value ] -> Some value
         | [ F.Named _; F.Integer value ] -> Some value
         | _ -> None)
       relation.rows)

let test_reference_count_executes_concrete_totals _ =
  let source =
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred item(role::in, integer::out) is nondet.\n\
     pred role(role::out) is nondet.\n\
     pred total(role::out, integer::out) is nondet.\n\
     role(empty).\n\
     role(full).\n\
     item(full, 1).\n\
     item(full, 2).\n\
     total(Role, Count) :- role(Role), count(item(Role, _), Count).\n"
  in
  let result = typed_execute source in
  assert_equal [ Z.of_int 0; Z.of_int 2 ] (typed_integer_rows result "total")

let test_reference_keyed_sum_executes_concrete_outputs _ =
  let source =
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
     pred paid(payment_key_hash::out, integer::out) is nondet.\n\
     paid(Party, Total) :- tx_output(Party, Paid), sum(tx_output(Party, Amount), Amount, Total).\n"
  in
  let outputs =
    [ (T.Pub_key_hash.of_string (hex56 "a"), Z.of_int 5);
      (T.Pub_key_hash.of_string (hex56 "a"), Z.of_int 7);
      (T.Pub_key_hash.of_string (hex56 "b"), Z.of_int 7) ]
  in
  let result = typed_execute ~outputs source in
  assert_equal [ Z.of_int 7; Z.of_int 12 ] (typed_integer_rows result "paid")

(* {1 (c) Located refusals: unbounded/mis-moded uses} *)

let test_count_result_may_not_be_anonymous _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts "count(owner(_), _)"
  in
  let body = entry_body_line source in
  let error =
    expect_refusal "CLOG-E3019" body (column_of_last source body "_)") source
  in
  assert_contains "names the aggregate result law" "named variable" error.LC.message

let test_count_result_may_not_be_bound_before _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts
      "threshold(Count),\n    count(owner(_), Count)"
  in
  let body = entry_body_line source + 1 in
  let error = expect_refusal "CLOG-E3019" body (column_of source body "Count") source in
  assert_contains "names the freshness law" "already bound" error.LC.message

let test_count_over_aggregate_defined_relation_refused _ =
  let tally_decls =
    ":- predicate(item/1).\n\
     :- argument(item/1, 1, integer, out).\n\
     :- determinism(item/1, nondet).\n\
     :- predicate(tally/1).\n\
     :- argument(tally/1, 1, integer, out).\n\
     :- determinism(tally/1, semidet).\n"
  in
  let tally_helpers = "item(1).\nitem(2).\ntally(N) :- count(item(_), N).\n" in
  let source =
    module_with ~decls:tally_decls ~helpers:tally_helpers "count(tally(_), Total)"
  in
  let body = entry_body_line source in
  let error = expect_refusal "CLOG-E3021" body (column_of source body "tally") source in
  assert_contains "names the double-aggregate target" "tally/1" error.LC.message

let test_aggregate_over_aggregate_builtin_refused_at_parse _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts
      "count(count(owner(_), Inner), Total)"
  in
  let body = entry_body_line source in
  expect_parse_refusal body (column_of source body "count(owner") source

let test_aggregate_over_arithmetic_builtin_refused_at_parse _ =
  let source = module_with "sum(mul(2, 3, Product), Product, Total)" in
  let body = entry_body_line source in
  expect_parse_refusal body (column_of source body "mul(") source

let test_count_unknown_relation_refused _ =
  let source = module_with "count(nosuch(_), Total)" in
  let body = entry_body_line source in
  ignore (expect_refusal "CLOG-E3008" body (column_of source body "nosuch") source)

let test_sum_value_must_occur_in_the_counted_goal _ =
  let source = module_with "sum(owner(_), Value, Total)" in
  let body = entry_body_line source in
  let error = expect_refusal "CLOG-E3020" body (column_of source body "Value") source in
  assert_contains "names the absent value" "does not occur" error.LC.message

let test_sum_value_must_sit_at_an_integer_out_column _ =
  let source = module_with "sum(tx_signer(TxInfo, Key), Key, Total)" in
  let body = entry_body_line source in
  (* The value selector is the SECOND Key on the line (the sum's argument);
     the first sits inside tx_signer. *)
  let error = expect_refusal "CLOG-E3020" body (column_of_last source body "Key") source in
  assert_contains "names the non-integer column" "payment_key_hash" error.LC.message

let test_sum_value_may_not_be_bound_before _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts
      "threshold(Value),\n    sum(tx_output(Who, Value), Value, Total)"
  in
  let body = entry_body_line source + 1 in
  let error = expect_refusal "CLOG-E3020" body (column_of_last source body "Value") source in
  assert_contains "names the freshness law" "already bound" error.LC.message

let test_sum_total_must_differ_from_its_value _ =
  let source = module_with "sum(tx_output(Who, Paid), Paid, Paid)" in
  let body = entry_body_line source in
  let error = expect_refusal "CLOG-E3019" body (column_of_last source body "Paid") source in
  assert_contains "names the distinct-total law" "distinct" error.LC.message

let test_sum_total_may_not_be_bound_before _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts
      "threshold(Total),\n    sum(tx_output(Who, Paid), Paid, Total)"
  in
  let body = entry_body_line source + 1 in
  let error = expect_refusal "CLOG-E3019" body (column_of_last source body "Total") source in
  assert_contains "names the freshness law" "already bound" error.LC.message

let test_aggregate_local_variables_do_not_leak _ =
  (* The sum's per-row value is aggregate-local: only the total binds
     outward, so a later comparison over `Paid` is unbound-before. *)
  let source =
    module_with "sum(tx_output(Who, Paid), Paid, Total),\n    Paid >= 1"
  in
  let body = entry_body_line source + 1 in
  let error = expect_refusal "CLOG-E3009" body (column_of source body "Paid") source in
  assert_contains "names the leaked variable" "Paid" error.LC.message

let test_reserved_names_are_not_user_definable _ =
  let source =
    module_with ~decls:decls_and_helpers
      ~helpers:(helper_facts ^ "count(zap, 1).\n")
      "threshold(N)"
  in
  (* The fact clause under the reserved builtin name refuses at its head. *)
  let reserved_line = entry_body_line source - 2 in
  let error = expect_refusal "CLOG-E3006" reserved_line 1 source in
  assert_contains "names the reserved builtin" "reserved" error.LC.message

(* {1 Malformed aggregate shapes refuse at parse, located} *)

let test_count_missing_result_refuses_at_parse _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts "count(owner(_))"
  in
  let body = entry_body_line source in
  (* The missing-result point is the `)` after the counted goal. *)
  expect_parse_refusal body (column_of_last source body ").") source

let test_sum_missing_total_refuses_at_parse _ =
  let source = module_with "sum(tx_output(Who, Paid), Paid)" in
  let body = entry_body_line source in
  expect_parse_refusal body (column_of_last source body ").") source

let test_count_non_variable_result_refuses_at_parse _ =
  let source =
    module_with ~decls:decls_and_helpers ~helpers:helper_facts "count(owner(_), 3)"
  in
  let body = entry_body_line source in
  expect_parse_refusal body (column_of source body "3)") source

(* {1 Suite} *)

let () =
  run_test_tt_main
    ("L2a locked-route aggregates (count-2 and sum-3)" >::: [
        "count over helper facts accepted" >:: test_count_over_helper_facts_accepted;
        "threshold compare after count accepted"
        >:: test_threshold_compare_after_count_accepted;
        "count and sum over imported relation accepted"
        >:: test_count_and_sum_over_imported_relation_accepted;
        "traversal bound used by aggregate inner call"
        >:: test_traversal_bound_used_by_aggregate_inner_call;
        "reference count executes concrete totals"
        >:: test_reference_count_executes_concrete_totals;
        "reference keyed sum executes concrete outputs"
        >:: test_reference_keyed_sum_executes_concrete_outputs;
        "count result may not be anonymous" >:: test_count_result_may_not_be_anonymous;
        "count result may not be bound before" >:: test_count_result_may_not_be_bound_before;
        "count over aggregate-defined relation refused"
        >:: test_count_over_aggregate_defined_relation_refused;
        "aggregate over aggregate builtin refused at parse"
        >:: test_aggregate_over_aggregate_builtin_refused_at_parse;
        "aggregate over arithmetic builtin refused at parse"
        >:: test_aggregate_over_arithmetic_builtin_refused_at_parse;
        "count unknown relation refused" >:: test_count_unknown_relation_refused;
        "sum value must occur in the counted goal"
        >:: test_sum_value_must_occur_in_the_counted_goal;
        "sum value must sit at an integer Out column"
        >:: test_sum_value_must_sit_at_an_integer_out_column;
        "sum value may not be bound before" >:: test_sum_value_may_not_be_bound_before;
        "sum total must differ from its value" >:: test_sum_total_must_differ_from_its_value;
        "sum total may not be bound before" >:: test_sum_total_may_not_be_bound_before;
        "aggregate-local variables do not leak" >:: test_aggregate_local_variables_do_not_leak;
        "reserved names are not user-definable" >:: test_reserved_names_are_not_user_definable;
        "count missing result refuses at parse" >:: test_count_missing_result_refuses_at_parse;
        "sum missing total refuses at parse" >:: test_sum_missing_total_refuses_at_parse;
        "count non-variable result refuses at parse"
        >:: test_count_non_variable_result_refuses_at_parse;
      ])
