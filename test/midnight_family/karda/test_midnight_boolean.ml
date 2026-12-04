module S = Cabol_karda.Midnight_syntax
module K = Cabol_karda.Midnight_check
module C = Cabol_midnight.Checked_input

let fail message = failwith message
let assert_true condition message = if not condition then fail message

let read_fixture () =
  let channel = open_in_bin "test/midnight_family/karda/boolean_transition.karda" in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let replace_once text before after =
  let rec locate index =
    if index + String.length before > String.length text then None
    else if String.sub text index (String.length before) = before then Some index
    else locate (index + 1)
  in
  match locate 0 with
  | None -> fail ("fixture fragment not found: " ^ before)
  | Some index ->
      String.sub text 0 index ^ after
      ^ String.sub text (index + String.length before)
          (String.length text - index - String.length before)

let parse text =
  match S.parse ~filename:"transition.karda" text with
  | Ok program -> program
  | Error errors -> fail (String.concat "; " (List.map (fun d -> d.S.code ^ ": " ^ d.message) errors))

let checked text =
  match K.check (parse text) with
  | K.Checked checked -> checked
  | K.Invalid errors -> fail (String.concat "; " (List.map (fun d -> d.C.code ^ ": " ^ d.message) errors))
  | K.Outside_subset -> fail "the approved Boolean source fell outside the Karda subset"

let rejected text =
  match S.parse ~filename:"transition.karda" text with
  | Error _ -> true
  | Ok program -> (match K.check program with K.Invalid _ -> true | _ -> false)

let test_reference_and_typed_ids () =
  let source = read_fixture () in
  assert_true (S.claims_source ~filename:"transition.karda" ~source)
    "the Midnight source selector missed the approved q metadata";
  assert_true (not (S.claims_source ~filename:"cardano.karda" ~source:"imports:`PlutusV3;"))
    "the Midnight selector claimed a Cardano source";
  assert_true (S.claims_source ~filename:"incomplete.karda" ~source:"imports:`MidnightV1;")
    "an explicit Midnight import without a valid entry fell through to Cardano";
  let invalid_initial = replace_once source "`accepting;0b;transitionLogic" "`accepting;7;transitionLogic" in
  assert_true (S.claims_source ~filename:"transition.karda" ~source:invalid_initial)
    "the selector let an invalid claimed initializer fall through to Cardano";
  let checked = checked source in
  let contract = C.contract checked in
  assert_true (contract.frontend = "karda") "frontend identity changed";
  assert_true (contract.target = C.Midnight_zkir_v1) "target changed";
  assert_true (contract.span.filename = "transition.karda") "source filename was lost";
  assert_true (List.length contract.declarations = 2) "declaration count changed";
  let entry = List.hd contract.entries in
  assert_true (entry.name = "transition" && entry.result_type = C.Unit)
    "exported unit entry changed";
  match entry.effects with
  | [ C.Require { condition = C.Not (C.Equal (C.Reference (current, _), C.Reference (proposed, _), _), _); _ };
      C.Write_public { target; value = C.Reference (value, _); _ };
      C.Return_unit _ ] ->
      assert_true (current = { C.frontend = "karda"; ordinal = 0 }) "current was not bound to the ledger declaration";
      assert_true (proposed = { C.frontend = "karda"; ordinal = 1 }) "proposed was not bound to the public argument";
      assert_true (target = current && value = proposed) "write target or value reference changed"
  | _ -> fail "source effects did not retain reject guard, one write, and unit return"

let test_renamed_names_and_boolean_operators () =
  let source = read_fixture ()
      |> fun s -> replace_once s "transitionLogic" "policy"
      |> fun s -> replace_once s "transitionLogic" "policy"
      |> fun s -> replace_once s "transition:MidnightV1" "toggle:MidnightV1"
      |> fun s -> replace_once s "`transition;transition" "`toggle;toggle"
      |> fun s -> replace_once s "current" "oldState"
      |> fun s -> replace_once s "current" "oldState"
      |> fun s -> replace_once s "proposed" "nextState"
      |> fun s -> replace_once s "proposed" "nextState"
      |> fun s -> replace_once s "proposed" "nextState"
      |> fun s -> replace_once s "oldState<>nextState" "oldState=nextState|0b" in
  let contract = C.contract (checked source) in
  assert_true ((List.hd contract.entries).name = "toggle") "renamed binding was not retained";
  match (List.hd contract.entries).effects with
  | C.Require { condition = C.Or (C.Equal _, C.Boolean_literal (false, _), _); _ } :: _ -> ()
  | _ -> fail "q Boolean equality/OR expression was not preserved"

let test_invalid_references_bindings_and_writes () =
  let source = read_fixture () in
  let cases = [
    "unknown reference", replace_once source "current<>proposed" "missing<>proposed";
    "write to wrong ledger", replace_once source "write[`accepting;proposed]" "write[`other;proposed]";
    "export mismatch", replace_once source "export[`transition;transition]" "export[`wrong;transition]";
    "native name collision", replace_once source "`accepting;0b;transitionLogic" "`transition;0b;transitionLogic";
    "second write", replace_once source "MidnightV1.write[`accepting;proposed]" "MidnightV1.write[`accepting;proposed];\n  MidnightV1.write[`accepting;proposed]";
    "wrong initial type", replace_once source "`accepting;0b;transitionLogic" "`accepting;7;transitionLogic";
  ] in
  List.iter (fun (label, text) -> assert_true (rejected text) (label ^ " was accepted")) cases

let test_spans_and_trailing_tokens () =
  let source = read_fixture () in
  let program = parse source in
  assert_true (program.S.lambda.span.line_start = 3) "lambda source line was not retained";
  assert_true (rejected (source ^ "junk")) "trailing q tokens were silently ignored"

let () =
  test_reference_and_typed_ids ();
  test_renamed_names_and_boolean_operators ();
  test_invalid_references_bindings_and_writes ();
  test_spans_and_trailing_tokens ();
  print_endline "Karda Midnight Boolean syntax/checker: typed transition and rejection controls passed"
