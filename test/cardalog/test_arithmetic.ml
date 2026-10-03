(* M-L (gap-closure 2026-10-03) — cardalog integer arithmetic builtins
   (mul/div/mod), WO-M-L.

   Every new builtin ships the three evidence classes the work order
   requires: (a) positive semantic tests including the explicit sign
   behavior (truncating division toward zero; remainder with the dividend's
   sign — the UPLC divideInteger/remainderInteger pair), (b) the
   division-by-zero law on both halves — check-time refusal of a literal
   zero divisor (CLOG-E2913/E2914) and the fail-closed runtime rejection
   (CLOG-E2918) — never a default value, and (c) located diagnostics for
   malformed uses (negation CLOG-E2910, unground operand CLOG-E2911,
   non-fresh result CLOG-E2912, reserved name CLOG-E2915, source-query
   deferral CLOG-E2916).

   Semantics run through the real pipeline: Syntax.parse -> Checked ->
   Planner (arithmetic evidence + scheduling) -> Reference_executor, with
   the derived rows and the observed arithmetic evidence asserted on
   concrete values. *)

open OUnit2

module R = Cabol_cardalog.Cardano_relations
module E = Cabol_cardalog.Reference_executor
module P = Cabol_cardalog.Planner
module S = Cabol_cardalog.Syntax
module F = Cabol_cardalog.Fact_catalog
module C = Cabol_cardalog.Checked

let declared_bounds source =
  (* Every declaration needs a finite bound, and a bound may not name an
     undeclared predicate — so derive the bound list from the source. *)
  let names =
    match S.parse ~filename:"ml.clog" source with
    (* Sources that intentionally fail elsewhere keep parsing here; the
       located diagnostic under test comes from the analyzed route. *)
    | Error _ -> []
    | Ok program ->
        List.filter_map
          (fun (statement : S.statement S.located) ->
            match statement.S.node with
            | S.Predicate declaration ->
                Some
                  { P.predicate = declaration.S.name.S.node;
                    maximum = Z.of_int 8 }
            | S.Fact _ | S.Rule _ | S.Query _ -> None)
          program
  in
  let seen = Hashtbl.create 8 in
  List.filter
    (fun (bound : P.finite_bound) ->
      if Hashtbl.mem seen bound.P.predicate then false
      else (
        Hashtbl.add seen bound.P.predicate ();
        true))
    names

let analyze ?(filename = "ml.clog") source =
  match R.analyze_source ~filename ~bounds:(declared_bounds source) source with
  | Ok value -> value
  | Error error -> assert_failure (R.format_error error)

let expect_error source code =
  match
    R.analyze_source ~filename:"ml.clog" ~bounds:(declared_bounds source) source
  with
  | Ok _ -> assert_failure ("accepted source: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "diagnostic code for %S" source) code
        error.R.code;
      error

let assert_span_is line column error =
  let span =
    match error with
    | `R error -> error.R.span
    | `C error -> error.C.span
  in
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int line
    span.S.start_pos.S.line;
  assert_equal ~msg:"diagnostic start column" ~printer:string_of_int column
    span.S.start_pos.S.column

let execute analysis =
  match E.execute analysis with
  | Ok result -> result
  | Error error -> assert_failure (E.format_error error)

let expect_execute_error source code =
  let analysis = analyze source in
  match E.execute analysis with
  | Ok _ -> assert_failure ("accepted at runtime: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "runtime diagnostic for %S" source) code
        error.E.code;
      error

let rows_of result name =
  match
    List.find_opt
      (fun (relation : E.relation) ->
        String.equal relation.declaration.C.name name)
      result.E.relations
  with
  | Some relation -> List.map (fun (row : E.row) -> row.E.values) relation.E.rows
  | None -> assert_failure ("missing relation " ^ name)

let integer_rows result name =
  List.map
    (fun (values : F.value list) ->
      match values with
      | [ F.Integer n ] -> Z.to_string n
      | other -> assert_failure
          (Printf.sprintf "relation %s: unexpected tuple shape %s" name
             (String.concat "," (List.map F.string_of_value other))))
    (rows_of result name)

let assert_contains label haystack needle =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let parse_ok source =
  match S.parse ~filename:"ml.clog" source with
  | Ok program -> program
  | Error error -> assert_failure (S.format_error error)

let expect_check_error source code =
  match C.check_program (parse_ok source) with
  | Ok _ -> assert_failure ("checked source: " ^ source)
  | Error error ->
      assert_equal ~msg:(Printf.sprintf "checked diagnostic for %S" source) code
        error.C.code;
      error

(* ------------------------------------------------------------------ *)
(* {1 (a) Positive semantics — concrete values through the executor} *)

(* The work order's headline shape: derive a variable by arithmetic, then
   compare it. price * qty >= fee floor. *)
let fee_program =
  {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred price(integer::out) is nondet.
pred qty(integer::out) is nondet.
pred fee(integer::out) is semidet.
price(500).
qty(3).
fee(Fee) :- price(P), qty(Q), mul(P, Q, Fee), Fee >= 1000.
|}

let test_mul_derives_and_compares _ =
  let analysis = analyze fee_program in
  let result = execute analysis in
  assert_equal [ "1500" ] (integer_rows result "fee");
  (* The executed evidence records the concrete evaluation. *)
  assert_equal 1 (List.length result.E.arithmetic_checks);
  (match result.E.arithmetic_checks with
   | [ check ] ->
       assert_equal ~msg:"operator" "mul"
         (S.string_of_arithmetic_operator check.E.operator);
       assert_equal ~msg:"left" "500" (Z.to_string check.E.left);
       assert_equal ~msg:"right" "3" (Z.to_string check.E.right);
       assert_equal ~msg:"result" "1500" (Z.to_string check.E.result);
       assert_equal ~msg:"result_name" "Fee" check.E.result_name
   | _ -> assert_failure "expected exactly one arithmetic check");
  (* The planner certify line appears only when arithmetic is scheduled. *)
  assert_contains "planner explain arithmetic line"
    (P.explain analysis.R.planner)
    "mul/div/mod evaluation scheduling: Supported"

let test_mul_comparison_too_high_fails_the_clause _ =
  let source =
    Str.global_replace (Str.regexp "Fee >= 1000") "Fee >= 2000" fee_program
  in
  let result = execute (analyze source) in
  (* Ordinary clause failure: the comparison drops the only derivation, so
     the derived relation is empty — the rejection path, not an error. *)
  assert_equal [] (integer_rows result "fee")

let test_mul_positive_product _ =
  let result =
    execute
      (analyze
         {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred product(integer::out) is semidet.
product(P) :- mul(6, 7, P).
|})
  in
  assert_equal [ "42" ] (integer_rows result "product")

let test_mul_negative_operand _ =
  let source =
    {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred product(integer::out) is semidet.
product(P) :- mul(-6, 7, P).
|}
  in
  let result = execute (analyze source) in
  assert_equal [ "-42" ] (integer_rows result "product")

(* The explicit div sign table. UPLC divideInteger truncates toward zero,
   so -7 div 2 is -3 (NOT the floor -4). One rule per case, each deriving
   the quotient into a relation asserted on its concrete value. *)
let div_cases =
  [
    ("7", "2", "3");
    ("-7", "2", "-3");
    ("7", "-2", "-3");
    ("-7", "-2", "3");
  ]

let test_div_truncates_toward_zero _ =
  List.iter
    (fun (left, right, expected) ->
      let source =
        Printf.sprintf
          {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred quotient(integer::out) is semidet.
quotient(Q) :- div(%s, %s, Q).
|}
          left right
      in
      let result = execute (analyze source) in
      assert_equal ~msg:(Printf.sprintf "div(%s, %s)" left right)
        [ expected ] (integer_rows result "quotient"))
    div_cases

(* The explicit mod sign table: the remainder of the truncating division,
   so the sign follows the DIVIDEND (UPLC remainderInteger), and
   (A div B)*B + (A mod B) = A holds on every row below:
     7  = 3*2 + 1;  -7 = -3*2 + -1;  7 = -3*-2 + 1;  -7 = 3*-2 + -1. *)
let mod_cases =
  [
    ("7", "2", "1");
    ("-7", "2", "-1");
    ("7", "-2", "1");
    ("-7", "-2", "-1");
  ]

let test_mod_sign_follows_the_dividend _ =
  List.iter
    (fun (left, right, expected) ->
      let source =
        Printf.sprintf
          {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred remainder(integer::out) is semidet.
remainder(R) :- mod(%s, %s, R).
|}
          left right
      in
      let result = execute (analyze source) in
      assert_equal ~msg:(Printf.sprintf "mod(%s, %s)" left right)
        [ expected ] (integer_rows result "remainder"))
    mod_cases

(* Arithmetic composed with the sum aggregate: the aggregate result Total
   feeds the mul operands, the product feeds the head — the count-rule
   partition of the executor executes the arithmetic goal too. *)
let doubled_sum_program =
  {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred role(string::out) is nondet.
pred item(string::in, integer::out) is nondet.
pred doubled(string::out, integer::out) is nondet.
role("alice").
item("alice", 5).
item("alice", 7).
doubled(Role, Fee) :- role(Role), sum(item(Role, Amount), Amount, Total), mul(Total, 2, Fee).
|}

let test_arithmetic_composes_with_sum_aggregate _ =
  let result = execute (analyze doubled_sum_program) in
  match rows_of result "doubled" with
  | [ [ F.String "alice"; F.Integer fee ] ] ->
      assert_equal ~msg:"doubled total" "24" (Z.to_string fee)
  | other ->
      assert_failure
        (Printf.sprintf "unexpected doubled rows: %s"
           (String.concat ";" (List.map (fun (values : F.value list) ->
              String.concat "," (List.map F.string_of_value values)) other)))

(* The value reads back from the derived relation exactly as the work
   order's use case describes: a variable derived by arithmetic and later
   consumed (here by an Output value comparison in another rule). *)
let chained_program =
  {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred base(integer::out) is nondet.
pred half(integer::out) is semidet.
pred small(integer::out) is semidet.
base(41).
half(H) :- base(B), mul(B, 2, D), div(D, 2, H).
small(S) :- half(S), S <= 100.
|}

let test_chained_arithmetic_reads_back _ =
  let result = execute (analyze chained_program) in
  assert_equal [ "41" ] (integer_rows result "half");
  assert_equal [ "41" ] (integer_rows result "small")

(* ------------------------------------------------------------------ *)
(* {1 (b) The division-by-zero law — both halves} *)

let zero_denominator_program verb =
  Printf.sprintf
    {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred depth(integer::out) is nondet.
pred broken(integer::out) is semidet.
depth(0).
broken(Q) :- depth(D), %s(10, D, Q).
|}
    verb

(* A zero divisor that only appears at RUNTIME (bound from a fact) fails
   the whole execution closed with a located diagnostic — it never yields a
   default value, never a partial program, and never silently drops the
   goal as an ordinary clause failure. *)
let test_runtime_division_by_zero_fails_closed _ =
  let error = expect_execute_error (zero_denominator_program "div") "CLOG-E2918" in
  assert_contains "message names division" error.E.message "division by zero";
  (* Located at the divisor term. *)
  assert_equal ~msg:"diagnostic start line" ~printer:string_of_int 6
    error.E.span.S.start_pos.S.line

let test_runtime_modulo_by_zero_fails_closed _ =
  let error = expect_execute_error (zero_denominator_program "mod") "CLOG-E2918" in
  assert_contains "message names modulo" error.E.message "modulo by zero"

(* The static half: a LITERAL zero divisor is refused at check time, before
   any plan or execution exists. *)
let test_literal_zero_division_refused_at_check_time _ =
  let error =
    expect_error
      {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred quotient(integer::out) is semidet.
quotient(Q) :- div(10, 0, Q).
|}
      "CLOG-E2913"
  in
  assert_contains "message says check time" error.R.message "check time";
  (* Located at the literal 0. *)
  assert_span_is 4 24 (`R error)

let test_literal_zero_modulo_refused_at_check_time _ =
  let error =
    expect_error
      {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred remainder(integer::out) is semidet.
remainder(R) :- mod(10, 0, R).
|}
      "CLOG-E2914"
  in
  assert_span_is 4 25 (`R error)

(* ------------------------------------------------------------------ *)
(* {1 (c) Located diagnostics for malformed uses} *)

let test_negated_arithmetic_is_rejected _ =
  let error =
    expect_check_error
      {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred quotient(integer::out) is semidet.
quotient(Q) :- not div(10, 2, Q).
|}
      "CLOG-E2910"
  in
  assert_span_is 4 16 (`C error)

(* CLG-07: arithmetic comes after grounding. An unbound operand has no
   schedule and the checker rejects it with a located diagnostic (bound
   first by an earlier goal so the failing operand is unambiguous). *)
let test_unground_operand_is_rejected _ =
  let error =
    expect_check_error
      {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred product(integer::out) is semidet.
pred price(integer::out) is nondet.
price(5).
product(X) :- price(P), mul(P, Q, X), X >= 0.
|}
      "CLOG-E2911"
  in
  assert_contains "message names the variable" error.C.message "`Q`";
  assert_span_is 6 32 (`C error)

let test_non_fresh_result_is_rejected _ =
  let error =
    expect_check_error
      {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred twice(integer::out) is semidet.
twice(P) :- mul(2, 3, P), mul(4, 5, P).
|}
      "CLOG-E2912"
  in
  (* Located at the SECOND result position, which is where freshness breaks. *)
  assert_span_is 4 37 (`C error)

let test_literal_result_is_rejected _ =
  expect_check_error
    {|
pred tx_signatory(payment_key_hash::out) is nondet.
pred product(integer::out) is semidet.
product(P) :- mul(2, 3, 6), P >= 0.
|}
    "CLOG-E2912"
  |> ignore

(* The count/sum reservation precedent: the builtin names are not ordinary
   predicate names. *)
let test_reserved_builtin_name_declaration_is_rejected _ =
  let error =
    expect_check_error
      "pred mul(integer::in, integer::in, integer::out) is det."
      "CLOG-E2915"
  in
  assert_contains "message names the builtin" error.C.message "`mul`"

let test_reserved_builtin_fact_is_rejected _ =
  expect_check_error "mod(1)." "CLOG-E2915" |> ignore

(* Source queries keep the aggregate deferral law: evaluation goals belong
   in rule bodies on this surface. *)
let test_arithmetic_in_source_query_is_deferred _ =
  let error =
    expect_check_error "?- mul(2, 3, X)." "CLOG-E2916"
  in
  assert_contains "message defers to rule bodies" error.C.message "rule bodies"

(* ------------------------------------------------------------------ *)
(* {1 Syntax: round-trip and parse diagnostics} *)

let test_arithmetic_pretty_round_trips _ =
  let source =
    "pred h(integer::out) is semidet.\n\
     h(H) :- mul(2, 3, P), div(P, 2, H), mod(P, 2, R).\n"
  in
  let pretty = S.pretty (parse_ok source) in
  assert_equal ~msg:"pretty round-trips" pretty (S.pretty (parse_ok pretty));
  assert_contains "renders mul" pretty "mul(2, 3, P)";
  assert_contains "renders div" pretty "div(P, 2, H)";
  assert_contains "renders mod" pretty "mod(P, 2, R)"

let test_wrong_arity_is_a_located_parse_error _ =
  match S.parse ~filename:"ml.clog" "p(X) :- mul(2, 3)." with
  | Ok _ -> assert_failure "accepted arity-2 mul"
  | Error error ->
      assert_contains "error names the exact form" error.S.message
        "mul(Left, Right, Result)";
      assert_equal ~msg:"parse error line" ~printer:string_of_int 1
        error.S.span.S.start_pos.S.line

(* ------------------------------------------------------------------ *)
(* {1 Explain views} *)

let test_executor_explain_renders_arithmetic_evidence _ =
  let result = execute (analyze fee_program) in
  let explanation = E.explain result in
  assert_contains "arithmetic-check line" explanation
    "arithmetic-check operator=mul left=500 right=3 result=1500";
  assert_contains "arithmetic-observation line" explanation
    "arithmetic-observation operator=mul left=500 right=3 result=1500"

(* ------------------------------------------------------------------ *)

let suite =
  "cardalog-arithmetic"
  >::: [
         "mul derives a variable that a later comparison consumes"
           >:: test_mul_derives_and_compares;
         "comparison above the product fails the clause (reject path)"
           >:: test_mul_comparison_too_high_fails_the_clause;
         "mul positive product" >:: test_mul_positive_product;
         "mul negative operand" >:: test_mul_negative_operand;
         "div truncates toward zero (explicit sign table)"
           >:: test_div_truncates_toward_zero;
         "mod sign follows the dividend (explicit sign table)"
           >:: test_mod_sign_follows_the_dividend;
         "arithmetic composes with the sum aggregate"
           >:: test_arithmetic_composes_with_sum_aggregate;
         "chained mul/div reads back through derived relations"
           >:: test_chained_arithmetic_reads_back;
         "runtime division by zero fails closed (CLOG-E2918)"
           >:: test_runtime_division_by_zero_fails_closed;
         "runtime modulo by zero fails closed (CLOG-E2918)"
           >:: test_runtime_modulo_by_zero_fails_closed;
         "literal-zero division refused at check time (CLOG-E2913)"
           >:: test_literal_zero_division_refused_at_check_time;
         "literal-zero modulo refused at check time (CLOG-E2914)"
           >:: test_literal_zero_modulo_refused_at_check_time;
         "negated arithmetic rejected (CLOG-E2910)"
           >:: test_negated_arithmetic_is_rejected;
         "unground operand rejected (CLOG-E2911)"
           >:: test_unground_operand_is_rejected;
         "non-fresh result rejected (CLOG-E2912)"
           >:: test_non_fresh_result_is_rejected;
         "literal result rejected (CLOG-E2912)" >:: test_literal_result_is_rejected;
         "reserved builtin name declaration rejected (CLOG-E2915)"
           >:: test_reserved_builtin_name_declaration_is_rejected;
         "reserved builtin fact rejected (CLOG-E2915)"
           >:: test_reserved_builtin_fact_is_rejected;
         "arithmetic in a source query deferred (CLOG-E2916)"
           >:: test_arithmetic_in_source_query_is_deferred;
         "arithmetic goals pretty-print and round-trip"
           >:: test_arithmetic_pretty_round_trips;
         "wrong arity is a located parse error"
           >:: test_wrong_arity_is_a_located_parse_error;
         "executor explain renders arithmetic evidence"
           >:: test_executor_explain_renders_arithmetic_evidence;
       ]

let () = run_test_tt_main suite
