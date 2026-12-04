open OUnit2

open Cabol_adabasic

(* Lane 99 r8 (class (iii)): the evaluation-semantics entry. These FOR
   EACH sources spell uncompilable bodies (public check refuses them with
   compile's E2401 triple), so iteration traces drive the evaluator on
   the typed program without claiming public-check acceptance. *)
let source_checked source =
  match Basic_check.check_source_for_eval ~filename:"bounded-for-each.abas" source with
  | Ok contract -> contract
  | Error error -> assert_failure (Basic_check.error_to_string error)

let evaluate source values =
  Basic_eval.evaluate_validator (source_checked source) ~validator:"Check" values

let assert_accepted = function
  | Ok { Basic_eval.decision = Basic_eval.Accepted; _ } -> ()
  | Ok { decision = Basic_eval.Rejected message; _ } ->
      assert_failure ("expected ACCEPT, got REJECT: " ^ message)
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let assert_rejected message = function
  | Ok { Basic_eval.decision = Basic_eval.Rejected actual; _ } ->
      assert_equal message actual
  | Ok _ -> assert_failure "expected REJECT"
  | Error error -> assert_failure (Basic_eval.error_to_string error)

let assert_error_code code = function
  | Error error -> assert_equal code error.Basic_eval.code
  | Ok _ -> assert_failure ("expected evaluator error " ^ code)

let list_value ?(type_name = "Values") ?(max_size = 8) elements =
  Basic_eval.List
    { type_name; elements; max_size = Z.of_int max_size }

let int n = Basic_eval.Integer (Z.of_int n)

let canonical_body =
  "CONTRACT PositiveValues\n\
   TARGET Cardano.PlutusV3\n\
   TYPE Values AS LIST OF Integer MAX 8\n\
   VALIDATOR Check SPENDING\n\
   PARAMETER Items AS Values\n\
   FOR EACH Item IN Items\n\
   REQUIRE Item > 0\n\
   NEXT item\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let trace_labels execution =
  List.map
    (function
      | Basic_eval.Statement { id; label; _ } ->
          Printf.sprintf "s%d:%s" id label
      | Basic_eval.Function_enter { name; _ } -> "enter:" ^ name
      | Basic_eval.Function_return { name; _ } -> "return:" ^ name)
    execution.Basic_eval.trace

let test_mixed_case_and_format_roundtrip _ =
  let source =
    String.concat "\n"
      [ "cOnTrAcT PositiveValues"; "tArGeT Cardano.PlutusV3";
        "tYpE Values aS lIsT oF Integer mAx 8";
        "vAlIdAtOr Check sPeNdInG"; "pArAmEtEr Items aS Values";
        "fOr EaCh Item iN Items"; "rEqUiRe Item > 0"; "nExT iTeM";
        "aCcEpT"; "eNd VaLiDaToR"; "eNd CoNtRaCt"; "" ]
  in
  let parsed =
    match Syntax_parser.parse ~filename:"mixed.abas" source with
    | Ok program -> program
    | Error error -> assert_failure (Syntax.error_to_string error)
  in
  let formatted = Syntax_format.format parsed in
  let formatted_lines = String.split_on_char '\n' formatted in
  assert_bool "formatter emits canonical FOR EACH line"
    (List.mem "  FOR EACH Item IN Items" formatted_lines);
  assert_bool "formatter emits canonical NEXT line"
    (List.mem "  NEXT Item" formatted_lines);
  let reparsed =
    match Syntax_parser.parse ~filename:"formatted.abas" formatted with
    | Ok program -> program
    | Error error -> assert_failure (Syntax.error_to_string error)
  in
  assert_equal formatted (Syntax_format.format reparsed);
  assert_accepted (evaluate source [ list_value [ int 1; int 2 ] ])

let test_zero_one_and_max_iterations_have_deterministic_traces _ =
  let expected = function
    | [] -> [ "s0:for-each-empty"; "s2:accept" ]
    | [ _ ] ->
        [ "s0:for-each-iteration-1"; "s1:require-continue"; "s2:accept" ]
    | _ ->
        [ "s0:for-each-iteration-1"; "s1:require-continue";
          "s0:for-each-iteration-2"; "s1:require-continue"; "s2:accept" ]
  in
  let values = [ []; [ int 3 ]; [ int 1; int 2 ] ] in
  List.iter
    (fun elements ->
      match evaluate canonical_body [ list_value elements ] with
      | Error error -> assert_failure (Basic_eval.error_to_string error)
      | Ok execution ->
          assert_equal ~printer:(String.concat ",") (expected elements)
            (trace_labels execution);
          assert_equal execution
            (match evaluate canonical_body [ list_value elements ] with
             | Ok repeated -> repeated
             | Error error -> assert_failure (Basic_eval.error_to_string error)))
    values;
  let max_elements = List.init 8 (fun index -> int (index + 1)) in
  assert_accepted (evaluate canonical_body [ list_value max_elements ])

let test_first_failure_halts_iteration_and_outer_tail _ =
  let result = evaluate canonical_body [ list_value [ int 0; int 1 ] ] in
  assert_rejected Basic_eval.require_failed_message result;
  match result with
  | Ok execution ->
      assert_equal
        [ "s0:for-each-iteration-1"; "s1:require-reject" ]
        (trace_labels execution)
  | Error _ -> assert_failure "REQUIRE should reject, not error"

let terminal_body_source terminal =
  String.concat "\n"
    [ "CONTRACT Terminals"; "TARGET Cardano.PlutusV3";
      "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
      "PARAMETER Items AS Values"; "FOR EACH Item IN Items"; terminal;
      "NEXT Item"; "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let test_body_accept_reject_and_empty_fallthrough _ =
  let accepts = terminal_body_source "ACCEPT" in
  assert_accepted (evaluate accepts [ list_value [] ]);
  (match evaluate accepts [ list_value [ int 1; int 2 ] ] with
   | Ok { decision = Basic_eval.Accepted; trace } ->
       assert_equal [ "s0:for-each-iteration-1"; "s1:accept" ]
         (trace_labels { Basic_eval.decision = Basic_eval.Accepted; trace })
   | Ok _ -> assert_failure "body ACCEPT should accept"
   | Error error -> assert_failure (Basic_eval.error_to_string error));
  let rejects = terminal_body_source "REJECT \"body\"" in
  assert_accepted (evaluate rejects [ list_value [] ]);
  (match evaluate rejects [ list_value [ int 1 ] ] with
   | Ok { decision = Basic_eval.Rejected message; _ } ->
       assert_equal "body" message
   | Ok _ -> assert_failure "body REJECT should reject"
   | Error error -> assert_failure (Basic_eval.error_to_string error))

let test_nested_if_and_select_body _ =
  let source =
    String.concat "\n"
      [ "CONTRACT Nested"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Items AS Values"; "FOR EACH Item IN Items";
        "IF Item > 0 THEN"; "SELECT CASE Item"; "CASE 1";
        "REQUIRE TRUE"; "CASE ELSE"; "REQUIRE TRUE"; "END SELECT";
        "ELSE"; "REQUIRE TRUE"; "END IF"; "NEXT Item"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_accepted (evaluate source [ list_value [ int 1; int 2 ] ])

let test_nested_loop_trace _ =
  let source =
    String.concat "\n"
      [ "CONTRACT NestedTrace"; "TARGET Cardano.PlutusV3";
        "TYPE OuterValues AS LIST OF Integer MAX 2";
        "TYPE InnerValues AS LIST OF Integer MAX 2";
        "VALIDATOR Check SPENDING";
        "PARAMETER OuterItems AS OuterValues";
        "PARAMETER InnerItems AS InnerValues";
        "FOR EACH Outer IN OuterItems"; "FOR EACH Inner IN InnerItems";
        "REQUIRE TRUE"; "NEXT Inner"; "NEXT Outer"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  let values =
    [ list_value ~type_name:"OuterValues" ~max_size:2 [ int 10; int 20 ];
      list_value ~type_name:"InnerValues" ~max_size:2 [ int 1; int 2 ] ]
  in
  let expected =
    [ "s0:for-each-iteration-1"; "s1:for-each-iteration-1";
      "s2:require-continue"; "s1:for-each-iteration-2";
      "s2:require-continue"; "s0:for-each-iteration-2";
      "s1:for-each-iteration-1"; "s2:require-continue";
      "s1:for-each-iteration-2"; "s2:require-continue"; "s3:accept" ]
  in
  match evaluate source values with
  | Error error -> assert_failure (Basic_eval.error_to_string error)
  | Ok execution ->
      assert_equal ~printer:(String.concat ",") expected (trace_labels execution);
      assert_equal execution
        (match evaluate source values with
         | Ok repeated -> repeated
         | Error error -> assert_failure (Basic_eval.error_to_string error))

let source_error source =
  match Basic_check.check_source ~filename:"error.abas" source with
  | Ok _ -> assert_failure "expected source checking error"
  | Error error -> error

let test_immutable_scope_and_unreachable_diagnostics _ =
  let immutable =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Items AS Values"; "FOR EACH Item IN Items";
        "Item = 2"; "NEXT Item"; "ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  assert_equal ~printer:(fun value -> value) Basic_check.immutable_assignment
    (source_error immutable).code;
  let shadowed =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Items AS Values"; "FOR EACH Item IN Items";
        "DIM Item AS Integer"; "REQUIRE TRUE"; "NEXT Item"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_equal ~printer:(fun value -> value) Basic_check.shadowed_binding
    (source_error shadowed).code;
  let after_next =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Items AS Values"; "FOR EACH Item IN Items";
        "REQUIRE TRUE"; "NEXT Item"; "REQUIRE Item > 0"; "ACCEPT";
        "END VALIDATOR"; "END CONTRACT"; "" ]
  in
  assert_equal ~printer:(fun value -> value) Basic_check.undefined_name
    (source_error after_next).code;
  let local_after_next =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Items AS Values"; "FOR EACH Item IN Items";
        "DIM Local AS Integer"; "Local = 1"; "REQUIRE TRUE";
        "NEXT Item"; "REQUIRE Local > 0"; "ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  assert_equal ~printer:(fun value -> value) Basic_check.undefined_name
    (source_error local_after_next).code;
  let unreachable =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Items AS Values"; "FOR EACH Item IN Items"; "ACCEPT";
        "REQUIRE TRUE"; "NEXT Item"; "ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  assert_equal ~printer:(fun value -> value) "ABAS-E2104"
    (source_error unreachable).code

let parse_error source =
  match Syntax_parser.parse ~filename:"syntax.abas" source with
  | Ok _ -> assert_failure "expected syntax error"
  | Error error -> error

let malformed_source loop_lines =
  String.concat "\n"
    ([ "CONTRACT C"; "TARGET Cardano.PlutusV3";
       "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
       "PARAMETER Items AS Values" ]
     @ loop_lines
     @ [ "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ])

let test_structural_closers_and_iterable_errors _ =
  let wrong_iterable =
    String.concat "\n"
      [ "CONTRACT C"; "TARGET Cardano.PlutusV3";
        "TYPE Values AS LIST OF Integer MAX 8"; "VALIDATOR Check SPENDING";
        "PARAMETER Value AS Integer"; "FOR EACH Item IN Value";
        "REQUIRE TRUE"; "NEXT Item"; "ACCEPT"; "END VALIDATOR";
        "END CONTRACT"; "" ]
  in
  assert_equal Basic_check.invalid_for_each_iterable
    (source_error wrong_iterable).code;
  let malformed = malformed_source [ "FOR Item IN Items"; "REQUIRE TRUE"; "NEXT Item" ] in
  assert_equal Syntax_parser.malformed (parse_error malformed).code;
  let empty = malformed_source [ "FOR EACH Item IN Items"; "NEXT Item" ] in
  assert_equal Syntax_parser.malformed (parse_error empty).code;
  let missing = malformed_source [ "FOR EACH Item IN Items"; "REQUIRE TRUE" ] in
  assert_equal Syntax_parser.malformed (parse_error missing).code;
  let mismatched =
    malformed_source [ "FOR EACH Item IN Items"; "REQUIRE TRUE"; "NEXT Other" ]
  in
  assert_equal Syntax_parser.malformed (parse_error mismatched).code;
  let extra =
    malformed_source [ "FOR EACH Item IN Items"; "REQUIRE TRUE"; "NEXT Item Extra" ]
  in
  assert_equal Syntax_parser.malformed (parse_error extra).code

let span =
  let position = { Syntax.filename = "handcrafted.abas"; line = 1; column = 1 } in
  { Syntax.start = position; stop = position }

let typ_ref name = { Basic_core.name; span }
let expr typ node : Basic_core.expr = { Basic_core.node; typ; span }
let statement id node : Basic_core.statement = { id; span; node }
let binding name typ kind =
  { Basic_core.declared_name = name; typ; kind; span;
    origin = Basic_core.Origin_dynamic }

let hand_contract types parameters body =
  { Basic_core.name = "Hand"; target = Basic_core.PlutusV3;
    type_declarations = types; functions = [];
    validators = [ { name = "Check"; purpose = Some Basic_core.Spending;
                     parameters; context = None; body; span } ]; span }

let test_malformed_core_loop_metadata_fails_closed _ =
  let declaration =
    Basic_core.List_declaration
      { list_name = "Values"; element_type = Basic_core.Integer;
        max_size = Z.of_int 8; span }
  in
  let list_type = Basic_core.List (typ_ref "Values", Basic_core.Integer, Z.of_int 8) in
  let items = binding "Items" list_type Basic_core.Parameter in
  let iterable = expr list_type (Basic_core.Name items) in
  let body = [ statement 1 (Basic_core.Require (expr Basic_core.Boolean
                    (Basic_core.Bool true))) ] in
  let malformed_loop kind element_type body =
    let loop_binding = binding "Item" element_type kind in
    let loop = statement 0 (Basic_core.For_each (loop_binding, iterable, body)) in
    hand_contract [ declaration ] [ items ] [ loop; statement 2 Basic_core.Accept ]
  in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator (malformed_loop Basic_core.Dim Basic_core.Integer body)
       ~validator:"Check" [ list_value [ int 1 ] ]);
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator
       (malformed_loop Basic_core.Loop_variable Basic_core.Boolean body)
       ~validator:"Check" [ list_value [ int 1 ] ]);
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator
       (malformed_loop Basic_core.Loop_variable Basic_core.Integer [])
       ~validator:"Check" [ list_value [ int 1 ] ]);
  let wrong_iterable =
    expr (Basic_core.List (typ_ref "Values", Basic_core.Boolean, Z.of_int 8))
      (Basic_core.Name items)
  in
  let loop_binding = binding "Item" Basic_core.Integer Basic_core.Loop_variable in
  let loop = statement 0 (Basic_core.For_each (loop_binding, wrong_iterable, body)) in
  assert_error_code Basic_eval.malformed_core
    (Basic_eval.evaluate_validator
       (hand_contract [ declaration ] [ items ] [ loop; statement 2 Basic_core.Accept ])
       ~validator:"Check" [ list_value [ int 1 ] ])

let test_exact_nominal_list_injection _ =
  assert_accepted (evaluate canonical_body [ list_value [ int 1 ] ]);
  assert_error_code Basic_eval.invalid_injected_value
    (evaluate canonical_body [ list_value ~type_name:"Other" [ int 1 ] ]);
  assert_error_code Basic_eval.invalid_injected_value
    (evaluate canonical_body [ list_value ~max_size:7 [ int 1 ] ]);
  assert_error_code Basic_eval.invalid_injected_value
    (evaluate canonical_body [ list_value (List.init 9 (fun index -> int index)) ]);
  assert_error_code Basic_eval.invalid_injected_value
    (evaluate canonical_body [ list_value [ Basic_eval.Boolean true ] ])

let suite =
  "bounded-for-each"
  >::: [ "mixed-case-and-format" >:: test_mixed_case_and_format_roundtrip;
         "iteration-traces" >:: test_zero_one_and_max_iterations_have_deterministic_traces;
         "first-failure" >:: test_first_failure_halts_iteration_and_outer_tail;
         "body-terminals" >:: test_body_accept_reject_and_empty_fallthrough;
         "nested-body" >:: test_nested_if_and_select_body;
         "nested-loop-trace" >:: test_nested_loop_trace;
         "scope-and-diagnostics" >:: test_immutable_scope_and_unreachable_diagnostics;
         "syntax-errors" >:: test_structural_closers_and_iterable_errors;
         "malformed-core" >:: test_malformed_core_loop_metadata_fails_closed;
         "exact-injection" >:: test_exact_nominal_list_injection ]

let () = run_test_tt_main suite
