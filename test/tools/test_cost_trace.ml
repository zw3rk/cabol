(** Cost-tracer text parser regressions for UPLC 1.1.0 native terms:
    [(constr tag fields...)] emitted by the compiler must parse and
    evaluate (previously rejected as a bare Data literal), a [case]
    over a constr value must select by tag, and both steps must be
    counted by the cost tracer so they can be priced. Capitalised
    bare Data in term position and negative tags stay rejected. *)

open OUnit2

module A = Cabol_uplc.Uplc_ast

let parse text = Uplc_text.parse_program_text text

let expect_parse_error label text =
  match
    (try
       ignore (parse text);
       `Parsed
     with Uplc_text.Parse_error _msg -> `Rejected)
  with
  | `Rejected -> ()
  | `Parsed -> assert_failure (label ^ ": expected a parse error")

let eval_int text =
  match Cabol_backend.Eval_reference.run (parse text) with
  | Cabol_backend.Eval_reference.Success
      (Cabol_backend.Eval_reference.VConst (A.Integer z)) ->
      Z.to_string z
  | other ->
      assert_failure
        (Printf.sprintf "expected an integer value, got %s"
           (Cabol_backend.Eval_reference.string_of_outcome other))

let steps_of text =
  let trace = Cabol_backend.Eval_cost.run_program (parse text) [] in
  trace.steps

let test_native_constr_evaluates _ =
  assert_equal ~msg:"constr with a field" "7"
    (eval_int
       "(program 1.1.0 (case (constr 1 (con integer 7)) \
        (lam a (con integer 0)) (lam b b)))");
  assert_equal ~msg:"constr without fields steps once" 1
    (List.assoc "constr" (steps_of "(program 1.1.0 (constr 0))"));
  assert_equal ~msg:"constr nested in application" "3"
    (eval_int
       "(program 1.1.0 [(lam x (case x (lam a (con integer 0)) \
         (lam b b))) (constr 1 (con integer 3))])")

let test_case_over_constr _ =
  let text =
    "(program 1.1.0 (case (constr 1 (con integer 7)) \
     (lam a (con integer 10)) (lam b (con integer 20))))"
  in
  assert_equal ~msg:"case selects branch by constr tag" "20" (eval_int text);
  let steps = steps_of text in
  assert_equal ~msg:"case step counted" 1 (List.assoc "case" steps);
  assert_equal ~msg:"constr step counted" 1 (List.assoc "constr" steps)

let test_case_bool_and_cost_steps _ =
  let text =
    "(program 1.1.0 (case (con bool True) (con integer 1) (con integer 2)))"
  in
  assert_equal ~msg:"case over True takes second branch" "2" (eval_int text);
  assert_equal ~msg:"case step counted" 1
    (List.assoc "case" (steps_of text))

let test_rejections _ =
  expect_parse_error "negative constr tag"
    "(program 1.1.0 (constr -1 (con integer 1)))";
  expect_parse_error "non-integer constr tag"
    "(program 1.1.0 (constr x (con integer 1)))";
  expect_parse_error "capital Constr bare Data in term position"
    "(program 1.1.0 (Constr 0 [(I 1)]))";
  expect_parse_error "unterminated constr" "(program 1.1.0 (constr 0"

let suite =
  "cost trace uplc text"
  >::: [
         "native constr evaluates and steps" >:: test_native_constr_evaluates;
         "case over constr selects by tag and steps" >:: test_case_over_constr;
         "case over bool steps" >:: test_case_bool_and_cost_steps;
         "bad constr forms rejected" >:: test_rejections;
       ]

let () = run_test_tt_main suite
