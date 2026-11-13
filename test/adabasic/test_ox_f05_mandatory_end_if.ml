open OUnit2

module A = Cabol_adabasic

let filename = "ox-f05.abas"

let contains text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  loop 0

let count_occurrences text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index count =
    if index + needle_length > text_length then count
    else if String.sub text index needle_length = needle then
      loop (index + needle_length) (count + 1)
    else loop (index + 1) count
  in
  loop 0 0

let parse source =
  match A.Syntax_parser.parse ~filename source with
  | Ok program -> program
  | Error error -> assert_failure (A.Syntax.error_to_string error)

let expect_end_if_error ~label ~line ~column source =
  match A.Syntax_parser.parse ~filename source with
  | Ok _ -> assert_failure (label ^ ": unterminated IF parsed")
  | Error error ->
      assert_equal ~msg:(label ^ ": code") A.Syntax_parser.malformed error.code;
      assert_bool (label ^ ": diagnostic names END IF")
        (contains error.message "END IF");
      assert_equal ~msg:(label ^ ": filename") filename
        error.span.start.filename;
      assert_equal ~msg:(label ^ ": line") line error.span.start.line;
      assert_equal ~msg:(label ^ ": column") column error.span.start.column

let expect_exact_public_end_if_error ~label ~line ~stop_column source =
  let assert_error route (error : A.Syntax.error) =
    assert_equal ~msg:(label ^ ": " ^ route ^ " code")
      A.Syntax_parser.malformed error.code;
    assert_equal ~msg:(label ^ ": " ^ route ^ " message")
      "IF requires END IF" error.message;
    assert_equal ~msg:(label ^ ": " ^ route ^ " filename") filename
      error.span.start.filename;
    assert_equal ~msg:(label ^ ": " ^ route ^ " start line") line
      error.span.start.line;
    assert_equal ~msg:(label ^ ": " ^ route ^ " start column") 1
      error.span.start.column;
    assert_equal ~msg:(label ^ ": " ^ route ^ " stop line") line
      error.span.stop.line;
    assert_equal ~msg:(label ^ ": " ^ route ^ " stop column") stop_column
      error.span.stop.column
  in
  (match A.Syntax_parser.parse ~filename source with
   | Ok _ -> assert_failure (label ^ ": public parser accepted terminator")
   | Error error -> assert_error "Syntax_parser" error);
  match A.Basic_check.check_source ~filename source with
  | Ok _ -> assert_failure (label ^ ": public checker accepted terminator")
  | Error error -> assert_error "Basic_check" error

let test_inline_at_eof_requires_end_if _ =
  expect_end_if_error ~label:"inline at EOF" ~line:2 ~column:1
    "PROGRAM MissingAtEof\nIF TRUE THEN ACCEPT"

let test_following_statement_is_not_a_terminator _ =
  expect_end_if_error ~label:"following statement" ~line:3 ~column:1
    "PROGRAM Followed\nIF TRUE THEN REQUIRE TRUE\nACCEPT"

let test_comments_and_strings_do_not_terminate_if _ =
  expect_end_if_error ~label:"apostrophe comment" ~line:3 ~column:1
    "PROGRAM Apostrophe\nIF TRUE THEN REQUIRE TRUE ' END IF\nACCEPT";
  expect_end_if_error ~label:"REM comment" ~line:4 ~column:1
    "PROGRAM RemComment\nIF TRUE THEN REQUIRE TRUE\nREM END IF\nACCEPT";
  expect_end_if_error ~label:"string literal" ~line:3 ~column:1
    "PROGRAM StringText\nIF TRUE THEN REJECT \"END IF\"\nACCEPT"

let test_misspelled_and_misplaced_terminators _ =
  expect_end_if_error ~label:"misspelled terminator" ~line:3 ~column:1
    "PROGRAM Misspelled\nIF TRUE THEN REQUIRE TRUE\nEND IFF\nACCEPT";
  expect_end_if_error ~label:"misplaced terminator" ~line:3 ~column:1
    "PROGRAM Misplaced\nIF TRUE THEN REQUIRE TRUE\nEND IF ACCEPT\nACCEPT"

let test_exact_retired_terminator_spellings _ =
  let source terminator =
    String.concat "\n"
      [ "PROGRAM RetiredSpelling"; "IF TRUE THEN"; "REQUIRE TRUE"; "ELSE";
        "REQUIRE TRUE"; terminator; "ACCEPT" ]
  in
  expect_exact_public_end_if_error ~label:"ENDIF" ~line:6 ~stop_column:6
    (source "ENDIF");
  expect_exact_public_end_if_error ~label:"END-IF" ~line:6 ~stop_column:4
    (source "END-IF")

let test_end_if_substrings_remain_identifiers _ =
  ignore
    (parse
       {|PROGRAM IdentifierSubstrings
DIM ENDIFValue AS Integer
ENDIFValue = 1
DIM FRIEND_IF AS Integer
FRIEND_IF = ENDIFValue
ACCEPT|})

let test_nested_missing_inner_terminator _ =
  expect_end_if_error ~label:"missing nested inner END IF" ~line:4 ~column:1
    {|PROGRAM MissingInner
IF TRUE THEN
IF TRUE THEN REQUIRE TRUE
ELSE
REQUIRE TRUE
END IF
ELSE
REJECT "outer"
END IF
ACCEPT|}

let test_nested_missing_outer_terminator _ =
  expect_end_if_error ~label:"missing nested outer END IF" ~line:8 ~column:1
    {|PROGRAM MissingOuter
FOR EACH Item IN Items
IF TRUE THEN
IF TRUE THEN REQUIRE TRUE
END IF
ELSE
REQUIRE TRUE
NEXT Item
ACCEPT|}

let test_if_inside_select_reports_missing_terminator _ =
  expect_end_if_error ~label:"missing END IF before CASE ELSE" ~line:5 ~column:1
    {|PROGRAM MissingInSelect
SELECT CASE 1
CASE 1
IF TRUE THEN REQUIRE TRUE
CASE ELSE
REQUIRE TRUE
END SELECT
ACCEPT|}

let test_structured_and_concise_forms _ =
  ignore
    (parse
       {|PROGRAM Structured
IF TRUE THEN
REQUIRE TRUE
ELSE
REJECT "false"
END IF
ACCEPT|});
  ignore
    (parse
       {|PROGRAM Concise
IF TRUE THEN REQUIRE TRUE
END IF
ACCEPT|})

let test_nested_for_select_comments_and_mixed_case _ =
  ignore
    (parse
       {|cOnTrAcT ControlFlow
tArGeT Cardano.PlutusV3
TYPE Values AS LIST OF Integer MAX 2
VALIDATOR Check SPENDING
PARAMETER Items AS Values
REM END IF in a comment is inert.
FOR EACH Item IN Items
IF TRUE THEN REQUIRE TRUE ' concise body
EnD If
NEXT Item
SELECT CASE 1
CASE 1
IF TRUE THEN
REQUIRE TRUE
ELSE
REQUIRE TRUE
END IF
CASE ELSE
REQUIRE TRUE
END SELECT
ACCEPT
END VALIDATOR
END CONTRACT|});
  let nested =
    parse
      {|PROGRAM Nested
IF TRUE THEN
IF FALSE THEN
REQUIRE TRUE
ELSE
REQUIRE TRUE
END IF
ELSE
REJECT "outer"
END IF
ACCEPT|}
  in
  match nested.items with
  | A.Syntax_ast.Statement outer :: _ ->
      assert_equal 2 outer.span.start.line;
      assert_equal 1 outer.span.start.column;
      assert_equal 10 outer.span.stop.line;
      assert_equal 7 outer.span.stop.column;
      (match outer.node with
       | A.Syntax_ast.If (_, then_block, _) ->
           (match then_block.items with
            | [ A.Syntax_ast.Statement inner ] ->
                assert_equal 3 inner.span.start.line;
                assert_equal 1 inner.span.start.column;
                assert_equal 7 inner.span.stop.line;
                assert_equal 7 inner.span.stop.column
            | _ -> assert_failure "expected one nested IF")
       | _ -> assert_failure "expected outer IF")
  | _ -> assert_failure "expected nested IF program"

let test_concise_spans_include_real_terminator _ =
  let program =
    parse
      "PROGRAM Spans\nIF TRUE THEN REQUIRE TRUE\nEnD If\nACCEPT"
  in
  match program.items with
  | A.Syntax_ast.Statement statement :: _ ->
      assert_equal 2 statement.span.start.line;
      assert_equal 1 statement.span.start.column;
      assert_equal 3 statement.span.stop.line;
      assert_equal 7 statement.span.stop.column;
      (match statement.node with
       | A.Syntax_ast.If (condition, then_block, else_block) ->
           assert_equal 2 condition.span.start.line;
           assert_equal 4 condition.span.start.column;
           assert_equal 2 condition.span.stop.line;
           assert_equal 8 condition.span.stop.column;
           (match then_block.items with
            | [ A.Syntax_ast.Statement body ] ->
                assert_equal 2 body.span.start.line;
                assert_equal 14 body.span.start.column;
                assert_equal 2 body.span.stop.line;
                assert_equal 26 body.span.stop.column;
                assert_equal body.span then_block.span
            | _ -> assert_failure "expected concise IF body");
           assert_equal [] else_block.items
       | _ -> assert_failure "expected concise IF")
  | _ -> assert_failure "expected concise IF statement"

let test_formatter_roundtrip_and_idempotence _ =
  let source =
    {|PROGRAM Roundtrip
IF TRUE THEN REQUIRE TRUE
END IF
IF FALSE THEN
REQUIRE TRUE
ELSE
REQUIRE TRUE
END IF
ACCEPT|}
  in
  let formatted = A.Syntax_format.format (parse source) in
  assert_bool "formatter retains concise IF body"
    (contains formatted "IF TRUE THEN REQUIRE TRUE\nEND IF");
  assert_equal ~msg:"formatter emits one END IF per IF" 2
    (count_occurrences formatted "END IF");
  let reparsed = parse formatted in
  assert_equal formatted (A.Syntax_format.format reparsed)

(* LD-A4 (lane 89): ELSE is optional; END IF stays mandatory. An omitted
   ELSE is an empty else arm — execution continues after END IF. *)

let test_optional_else_parses_checks_and_roundtrips _ =
  let program =
    parse
      {|PROGRAM NoElse
IF TRUE THEN
REQUIRE TRUE
END IF
ACCEPT|}
  in
  (match program.items with
   | [ A.Syntax_ast.Statement statement; A.Syntax_ast.Statement _ ] ->
       (match statement.node with
        | A.Syntax_ast.If (_, then_block, else_block) ->
            assert_equal 1 (List.length then_block.items);
            assert_equal [] else_block.items
        | _ -> assert_failure "expected IF")
   | _ -> assert_failure "expected IF then ACCEPT");
  (* LD-A2 (lane 89): the omitted-ELSE check half runs as a CONTRACT with
     a SPENDING CONTEXT so the general route owns the IF body; the
     context-free PROGRAM shape has no lowering and check refuses it. *)
  (match
     A.Basic_check.check_source ~filename
       {|CONTRACT NoElseCheck
TARGET Cardano.PlutusV3
VALIDATOR V
SPENDING CONTEXT Ctx
DIM X AS INTEGER
IF TRUE THEN
X = 1
END IF
ACCEPT
END VALIDATOR
END CONTRACT|}
   with
   | Ok _ -> ()
   | Error error -> assert_failure (A.Syntax.error_to_string error));
  let formatted = A.Syntax_format.format program in
  assert_bool "formatter emits no ELSE for an omitted ELSE"
    (not (contains formatted "ELSE"));
  assert_equal formatted (A.Syntax_format.format (parse formatted))

let test_no_else_continues_after_end_if _ =
  (* X is assigned only on the THEN path; after END IF it is not
     definitely assigned, so REQUIRE X is use-before-assign. *)
  (match
     A.Basic_check.check_source ~filename
       {|PROGRAM NoElseFlow
DIM X AS INTEGER
IF TRUE THEN
X = 1
END IF
REQUIRE X = 1
ACCEPT|}
   with
   | Ok _ -> assert_failure "omitted ELSE must not definitely assign"
   | Error error ->
       assert_equal ~msg:"no-ELSE use-before-assign code" "ABAS-E2205"
         error.code);
  (* The explicit-ELSE twin assigning on both paths still checks — as a
     CONTRACT with a SPENDING CONTEXT so the general route owns the
     DIM/IF body (LD-A2: the context-free shape has no lowering). *)
  (match
     A.Basic_check.check_source ~filename
       {|CONTRACT BothBranchesFlow
TARGET Cardano.PlutusV3
VALIDATOR V
SPENDING CONTEXT Ctx
DIM X AS INTEGER
IF TRUE THEN
X = 1
ELSE
X = 2
END IF
REQUIRE X = 1
ACCEPT
END VALIDATOR
END CONTRACT|}
   with
   | Ok _ -> ()
   | Error error -> assert_failure (A.Syntax.error_to_string error))

let test_missing_end_if_without_else_still_refused _ =
  (* EOF after a non-terminal arm: END IF is still mandatory. *)
  (match
     A.Syntax_parser.parse ~filename
       "PROGRAM MissingEndIf\nIF TRUE THEN\nREQUIRE TRUE\nACCEPT"
   with
   | Ok _ -> assert_failure "missing END IF parsed without ELSE"
   | Error error ->
       assert_equal ~msg:"no-ELSE missing END IF code" A.Syntax_parser.malformed
         error.code;
       assert_equal ~msg:"no-ELSE missing END IF message" "IF requires END IF"
         error.message);
  (* A mismatched terminator names the missing END IF and the optional ELSE. *)
  (match
     A.Syntax_parser.parse ~filename
       "PROGRAM MissingEndIf\nIF TRUE THEN\nREQUIRE TRUE\nEND SELECT\n"
   with
   | Ok _ -> assert_failure "mismatched terminator parsed without ELSE"
   | Error error ->
       assert_equal ~msg:"no-ELSE mismatched terminator code"
         A.Syntax_parser.malformed error.code;
       assert_equal ~msg:"no-ELSE mismatched terminator message"
         "IF requires END IF (ELSE is optional)" error.message;
       assert_equal ~msg:"no-ELSE mismatched terminator line" 4
         error.span.start.line)

let test_empty_then_without_else_still_refused _ =
  match
    A.Syntax_parser.parse ~filename "PROGRAM EmptyThen\nIF TRUE THEN\nEND IF\nACCEPT"
  with
  | Ok _ -> assert_failure "empty THEN parsed without ELSE"
  | Error error ->
      assert_equal ~msg:"empty THEN code" A.Syntax_parser.malformed error.code;
      assert_equal ~msg:"empty THEN message" "IF THEN requires a non-empty block"
        error.message

let suite =
  "ox-f05-mandatory-end-if" >::: [
    "inline IF at EOF requires END IF" >:: test_inline_at_eof_requires_end_if;
    "following statement cannot terminate IF"
      >:: test_following_statement_is_not_a_terminator;
    "comment and string END IF text is inert"
      >:: test_comments_and_strings_do_not_terminate_if;
    "misspelled and misplaced END IF"
      >:: test_misspelled_and_misplaced_terminators;
    "exact ENDIF and END-IF public negatives"
      >:: test_exact_retired_terminator_spellings;
    "END IF substrings remain identifiers"
      >:: test_end_if_substrings_remain_identifiers;
    "nested inner IF requires END IF" >:: test_nested_missing_inner_terminator;
    "nested outer IF requires END IF" >:: test_nested_missing_outer_terminator;
    "IF inside SELECT requires END IF"
      >:: test_if_inside_select_reports_missing_terminator;
    "structured and concise IF positives" >:: test_structured_and_concise_forms;
    "nested FOR SELECT comments and mixed-case IF"
      >:: test_nested_for_select_comments_and_mixed_case;
    "concise IF exact spans" >:: test_concise_spans_include_real_terminator;
    "IF formatter round-trip and idempotence"
      >:: test_formatter_roundtrip_and_idempotence;
    "optional ELSE parses checks and round-trips"
      >:: test_optional_else_parses_checks_and_roundtrips;
    "omitted ELSE continues after END IF"
      >:: test_no_else_continues_after_end_if;
    "missing END IF without ELSE refused"
      >:: test_missing_end_if_without_else_still_refused;
    "empty THEN without ELSE refused"
      >:: test_empty_then_without_else_still_refused;
  ]

let () = run_test_tt_main suite
