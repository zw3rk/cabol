let fail message = failwith message
let assert_true condition message = if not condition then fail message

open Cabol_midnight.Checked_input

let source = {|program BooleanTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
|}

let replace_once text old replacement =
  let old_length = String.length old in
  let rec find index =
    if index + old_length > String.length text then None
    else if String.sub text index old_length = old then Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> fail ("fixture fragment not found: " ^ old)
  | Some index ->
      String.sub text 0 index ^ replacement
      ^ String.sub text (index + old_length) (String.length text - index - old_length)

let replace_all text old replacement =
  Str.global_replace (Str.regexp_string old) replacement text

let parse text =
  match Cabol_pascard.Midnight_syntax.parse ~filename:"transition.pas" text with
  | Ok program -> program
  | Error errors ->
      fail (String.concat "; " (List.map (fun e -> e.Cabol_pascard.Midnight_syntax.code ^ ": " ^ e.message) errors))

let check_source text =
  match Cabol_pascard.Midnight_check.check (parse text) with
  | Ok checked -> checked
  | Error errors ->
      fail (String.concat "; " (List.map (fun e -> e.Cabol_midnight.Checked_input.code ^ ": " ^ e.message) errors))

let invalid_source text =
  match Cabol_pascard.Midnight_syntax.parse ~filename:"transition.pas" text with
  | Error _ -> true
  | Ok program ->
      (match Cabol_pascard.Midnight_check.check program with
       | Error _ -> true
       | Ok _ -> false)

let test_reference_and_spans () =
  let checked = check_source source in
  let contract = Cabol_midnight.Checked_input.contract checked in
  assert_true (contract.frontend = "pascard") "frontend provenance changed";
  assert_true (contract.target = Cabol_midnight.Checked_input.Midnight_zkir_v1)
    "Midnight target changed";
  assert_true (contract.span.filename = "transition.pas" && contract.span.col_start = 0)
    "source filename or zero-based source column was not preserved";
  assert_true (List.length contract.declarations = 2) "declaration count changed";
  let entry = List.hd contract.entries in
  assert_true (entry.name = "transition" && entry.result_type = Cabol_midnight.Checked_input.Unit)
    "unit circuit entry changed";
  match entry.effects with
  | [ Require { condition = Not (Equal (_, _, _), _); _ }; Write_public _; Return_unit _ ] -> ()
  | _ -> fail "source effects did not retain require/write/unit-return order"

let test_nested_expression_columns_and_truncated_initializer () =
  let nested =
    replace_once source "require(accepting <> proposed)"
      "require(((accepting <> proposed)))"
  in
  let checked = check_source nested in
  let entry = List.hd (Cabol_midnight.Checked_input.contract checked).entries in
  (match entry.effects with
   | Require { condition = Not (Equal (_, _, span), _); _ } :: _ ->
       assert_true (span.col_start = 10)
         "nested parentheses shifted the Boolean expression's source column"
   | _ -> fail "nested Boolean expression changed shape");
  let truncated = replace_once source "accepting: Boolean := False"
      "accepting: Boolean := " in
  assert_true (invalid_source truncated)
    "truncated initializer did not produce a syntax rejection"

let test_renamed_boolean_operators () =
  let renamed =
    source
    |> fun text -> replace_once text "BooleanTransition" "ToggleLedger"
    |> fun text -> replace_once text "transition" "toggle"
    |> fun text -> replace_all text "accepting" "currentValue"
    |> fun text -> replace_all text "proposed" "nextValue"
    |> fun text -> replace_once text "require(currentValue <> nextValue)"
         "require(not currentValue or nextValue and currentValue)"
  in
  let checked = check_source renamed in
  let contract = Cabol_midnight.Checked_input.contract checked in
  assert_true ((List.hd contract.entries).name = "toggle") "renamed entry was not retained";
  match (List.hd contract.entries).effects with
  | Require { condition = Or (Not (Reference (not_id, _), _), And (_, _, _), _); _ } :: _ ->
      assert_true (not_id.frontend = "pascard") "typed reference lost declaration identity"
  | _ -> fail "PasCard Boolean precedence or declaration references changed"

let test_rejections () =
  let cases = [
    "integer initializer",
      replace_once source "accepting: Boolean := False" "accepting: Boolean := 0";
    "integer parameter",
      replace_once source "proposed: Boolean" "proposed: Integer";
    "unknown reference",
      replace_once source "accepting <> proposed" "accepting <> missingValue";
    "wrong write target",
      replace_once source "write(accepting, proposed)" "write(proposed, proposed)";
    "missing return",
      replace_once source "  return unit\n" "";
    "target mismatch",
      replace_once source "target MidnightZkirV1" "target CardanoUplcV3";
    "multiple writes",
      replace_once source "  return unit" "  MidnightV1.write(accepting, proposed);\n  return unit";
  ] in
  List.iter (fun (label, text) ->
    assert_true (invalid_source text) (label ^ " was accepted")) cases

let test_comments_and_trailing_tokens () =
  let commented = "// frontend comment\n" ^ source in
  ignore (check_source commented);
  assert_true (invalid_source (source ^ " trailing"))
    "trailing source tokens were silently ignored"

let test_selection () =
  let claims text = Cabol_pascard.Midnight_syntax.claims_source ~filename:"selector.pas" ~source:text in
  assert_true (claims source) "explicit native source target was missed";
  assert_true (claims (replace_once source "target MidnightZkirV1" "target Wrong"))
    "wrong native-shaped source target skipped located checking";
  assert_true (not (claims "program Example; params ledger: Boolean; begin require(ledger); accept end."))
    "ordinary parameter named ledger selected native route"

let () =
  test_reference_and_spans ();
  test_renamed_boolean_operators ();
  test_rejections ();
  test_comments_and_trailing_tokens ();
  test_selection ();
  test_nested_expression_columns_and_truncated_initializer ();
  print_endline "PasCard Midnight syntax/checker: source, typed Boolean effects and rejection controls passed"
