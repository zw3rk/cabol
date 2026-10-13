open OUnit2
open Cabol_adabasic

let approved = {|CONTRACT BooleanLedgerTransition
TARGET MidnightZkirV1
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "STATE IS UNCHANGED"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|}

let renamed = {|CONTRACT StateFlip
TARGET MidnightZkirV1
LEDGER IsOpen AS BOOLEAN INITIAL TRUE
VALIDATOR Flip
    ARGUMENT NextOpen AS BOOLEAN
    IF IsOpen = NextOpen THEN
        REJECT "NO CHANGE"
    ELSE
        WRITE IsOpen := NextOpen
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|}

let replace_once ~sub ~by source =
  let source_len = String.length source and sub_len = String.length sub in
  let rec find i =
    if i + sub_len > source_len then assert_failure ("substring not found: " ^ sub)
    else if String.sub source i sub_len = sub then
      String.sub source 0 i ^ by ^ String.sub source (i + sub_len) (source_len - i - sub_len)
    else find (i + 1)
  in
  find 0

let parse_ok source = match Midnight_syntax.parse ~filename:"sample.abas" source with
  | Ok p -> p
  | Error e -> assert_failure (Midnight_syntax.error_to_string e)

let parse_error source = match Midnight_syntax.parse ~filename:"bad.abas" source with
  | Error e -> e
  | Ok _ -> assert_failure "expected located syntax rejection"

let test_approved _ =
  let p = parse_ok approved in
  assert_equal "BooleanLedgerTransition" p.contract_name.spelling;
  assert_equal "MidnightZkirV1" p.target.spelling;
  assert_equal "Accepting" p.ledger.name.spelling;
  assert_equal "BOOLEAN" p.ledger.value_type.spelling;
  assert_equal "Proposed" p.argument_name.spelling;
  assert_equal 1 (List.length p.body);
  match (List.hd p.body).node with
  | Midnight_syntax.If (_, [reject], [write; ret]) ->
      (match reject.node with Midnight_syntax.Reject _ -> () | _ -> assert_failure "expected reject arm");
      (match write.node with Midnight_syntax.Write (name, _) -> assert_equal "Accepting" name.spelling | _ -> assert_failure "expected ledger write");
      (match ret.node with Midnight_syntax.Return_unit -> () | _ -> assert_failure "expected unit return")
  | _ -> assert_failure "expected located IF with both arms"


let test_nested_require _ =
  let nested = replace_once ~sub:"WRITE Accepting := Proposed\n        RETURN UNIT"
      ~by:"REQUIRE Proposed\n        IF Accepting = Proposed THEN\n            REJECT \"NESTED\"\n        ELSE\n            WRITE Accepting := Proposed\n            RETURN UNIT\n        END IF" approved in
  let p = parse_ok nested in
  match (List.hd p.body).node with
  | Midnight_syntax.If (_, _, [require; inner]) ->
      (match require.node with Midnight_syntax.Require _ -> () | _ -> assert_failure "expected REQUIRE");
      (match inner.node with Midnight_syntax.If _ -> () | _ -> assert_failure "expected nested IF");
      assert_equal 9 (require.span.Syntax.start.line)
  | _ -> assert_failure "expected nested control flow"

let test_renamed _ =
  let p = parse_ok renamed in
  assert_equal "IsOpen" p.ledger.name.spelling;
  match (List.hd p.body).node with
  | Midnight_syntax.If (cond, _, _) ->
      (match cond.Syntax_ast.node with
       | Syntax_ast.Binary (Syntax_ast.Equal, {node=Syntax_ast.Identifier a; _}, {node=Syntax_ast.Identifier b; _}) ->
           assert_equal "IsOpen" a.Syntax_ast.spelling; assert_equal "NextOpen" b.Syntax_ast.spelling
       | _ -> assert_failure "expected parsed identifier equality")
  | _ -> assert_failure "expected IF"

let test_non_boolean_type_retained _ =
  let p = parse_ok (replace_once ~sub:"AS BOOLEAN INITIAL" ~by:"AS NUMBER INITIAL" approved) in
  assert_equal "NUMBER" p.ledger.value_type.spelling

let test_malformed_type _ =
  let e = parse_error (replace_once ~sub:"AS BOOLEAN INITIAL" ~by:"AS 42 INITIAL" approved) in
  assert_equal "bad.abas" e.Syntax.span.start.filename;
  assert_bool "line is located" (e.Syntax.span.start.line > 0)

let test_bad_token _ =
  let e = parse_error (replace_once ~sub:"WRITE Accepting := Proposed" ~by:"WRITE Accepting : Proposed" approved) in
  assert_bool "error has a message" (String.length e.Syntax.message > 0)

let test_trailing _ =
  let e = parse_error (approved ^ "BOGUS\n") in
  assert_bool "trailing line rejected" (e.Syntax.span.start.line > 0)

let test_duplicate_unit_token _ =
  let e = parse_error (replace_once ~sub:"RETURN UNIT" ~by:"RETURN UNIT UNIT" approved) in
  assert_bool "duplicate unit token rejected" (String.length e.Syntax.message > 0)

let test_unsupported _ =
  ignore (parse_error (replace_once ~sub:"WRITE Accepting := Proposed" ~by:"SET Accepting TO Proposed" approved))

let suite = "adabasic-midnight-syntax" >::: [
  "approved" >:: test_approved;
  "renamed-equivalent" >:: test_renamed;
  "nested-require" >:: test_nested_require;
  "non-boolean-type-retained" >:: test_non_boolean_type_retained;
  "malformed-type-token" >:: test_malformed_type;
  "malformed-write-token" >:: test_bad_token;
  "trailing-input" >:: test_trailing;
  "duplicate-unit-token" >:: test_duplicate_unit_token;
  "unknown-statement-fails-closed" >:: test_unsupported;
]

let () = run_test_tt_main suite
