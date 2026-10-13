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


let check_ok source =
  match Midnight_check.check_source ~filename:"sample.abas" ~source with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : Cabol_midnight.Checked_input.diagnostic) ->
        Printf.sprintf "%s: %s" d.code d.message) diagnostics in
      assert_failure (String.concat "\n" messages)

let check_error source =
  match Midnight_check.check_source ~filename:"bad.abas" ~source with
  | Error diagnostics -> diagnostics
  | Ok _ -> assert_failure "expected AdaBasic Midnight type/admission rejection"

let has_code code diagnostics =
  List.exists (fun (d : Cabol_midnight.Checked_input.diagnostic) -> d.code = code) diagnostics

let test_checked_adapter _ =
  let checked = check_ok approved in
  (match Cabol_midnight.Product_service.prepare_checked checked with
   | Ok _ -> ()
   | Error diagnostics -> assert_failure (String.concat "; "
       (List.map (fun (d : Cabol_midnight.Checked_input.diagnostic) -> d.message) diagnostics)));
  let contract = Cabol_midnight.Checked_input.contract checked in
  assert_equal "adabasic" contract.frontend;
  assert_equal Cabol_midnight.Checked_input.Midnight_zkir_v1 contract.target;
  assert_equal 1 (List.length contract.entries);
  assert_equal (Some false) (List.hd contract.declarations).initial_value

let test_source_selection _ =
  let claims source = Midnight_syntax.claims_source ~filename:"selector.abas" ~source in
  assert_bool "explicit source target" (claims approved);
  assert_bool "wrong source target still enters located native checking"
    (claims (replace_once ~sub:"TARGET MidnightZkirV1" ~by:"TARGET Wrong" approved));
  assert_bool "ordinary Cardano variable named ledger"
    (not (claims "PROGRAM Main\nDIM ledger AS BOOLEAN\nledger = FALSE\nEND PROGRAM\n"))

let test_wrong_types_and_initializer _ =
  let wrong_ledger_type = replace_once ~sub:"AS BOOLEAN INITIAL" ~by:"AS INTEGER INITIAL" approved in
  assert_bool "non-Boolean ledger type rejected" (has_code "ABAS-MIDNIGHT-TYPE" (check_error wrong_ledger_type));
  let wrong_argument_type = replace_once ~sub:"ARGUMENT Proposed AS BOOLEAN" ~by:"ARGUMENT Proposed AS INTEGER" approved in
  assert_bool "non-Boolean argument type rejected" (has_code "ABAS-MIDNIGHT-TYPE" (check_error wrong_argument_type));
  let wrong_initializer = replace_once ~sub:"INITIAL FALSE" ~by:"INITIAL 0" approved in
  assert_bool "integer initializer rejected" (has_code "ABAS-MIDNIGHT-INITIALIZER" (check_error wrong_initializer));
  List.iter (fun initial ->
    let source = replace_once ~sub:"INITIAL FALSE" ~by:("INITIAL " ^ initial) approved in
    assert_bool ("both initializer operands checked: " ^ initial)
      (has_code "ABAS-MIDNIGHT-INITIALIZER" (check_error source)))
    ["FALSE AND MISSING"; "TRUE OR 42"];
  let integer_write = replace_once ~sub:"WRITE Accepting := Proposed" ~by:"WRITE Accepting := 1" approved in
  assert_bool "integer write expression rejected" (has_code "ABAS-MIDNIGHT-EXPRESSION" (check_error integer_write))

let test_unresolved_and_duplicate_names _ =
  let unresolved = replace_once ~sub:"Accepting = Proposed" ~by:"Missing = Proposed" approved in
  let unresolved_diagnostics = check_error unresolved in
  assert_bool "unresolved expression name rejected" (has_code "ABAS-MIDNIGHT-UNRESOLVED" unresolved_diagnostics);
  let unresolved_diagnostic = List.find (fun (d : Cabol_midnight.Checked_input.diagnostic) -> d.code = "ABAS-MIDNIGHT-UNRESOLVED") unresolved_diagnostics in
  assert_equal "bad.abas" unresolved_diagnostic.span.filename;
  assert_equal 6 unresolved_diagnostic.span.line_start;
  assert_equal 7 unresolved_diagnostic.span.col_start;
  let duplicate = replace_once ~sub:"ARGUMENT Proposed AS BOOLEAN" ~by:"ARGUMENT accepting AS BOOLEAN" approved in
  assert_bool "case-insensitive duplicate rejected" (has_code "ABAS-MIDNIGHT-DUPLICATE-NAME" (check_error duplicate))

let test_target_and_write_controls _ =
  let wrong_target = replace_once ~sub:"TARGET MidnightZkirV1" ~by:"TARGET Cardano" approved in
  assert_bool "wrong target rejected" (has_code "ABAS-MIDNIGHT-TARGET" (check_error wrong_target));
  let wrong_write_target = replace_once ~sub:"WRITE Accepting := Proposed" ~by:"WRITE Proposed := Proposed" approved in
  assert_bool "argument write rejected" (has_code "ABAS-MIDNIGHT-WRITE-TARGET" (check_error wrong_write_target));
  let second_write = replace_once ~sub:"WRITE Accepting := Proposed" ~by:"WRITE Accepting := Proposed\n        WRITE Accepting := Proposed" approved in
  assert_bool "second write rejected" (has_code "MIDNIGHT-SECOND-WRITE" (check_error second_write));
  let fallthrough = replace_once ~sub:"        RETURN UNIT\n" ~by:"" approved in
  assert_bool "successful fallthrough rejected" (has_code "MIDNIGHT-FALLTHROUGH" (check_error fallthrough))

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
  "typed-adapter" >:: test_checked_adapter;
  "source-selection" >:: test_source_selection;
  "wrong-types-and-initializer" >:: test_wrong_types_and_initializer;
  "unresolved-and-duplicate-names" >:: test_unresolved_and_duplicate_names;
  "target-write-and-flow-controls" >:: test_target_and_write_controls;
]

let () = run_test_tt_main suite
