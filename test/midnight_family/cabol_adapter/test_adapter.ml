let fail message = failwith message
let check condition message = if not condition then fail message

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let replace_once source before after =
  let before_length = String.length before in
  let source_length = String.length source in
  let rec find index =
    if index + before_length > source_length then None
    else if String.sub source index before_length = before then Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> fail ("fixture text not found: " ^ before)
  | Some index ->
      String.sub source 0 index ^ after
      ^ String.sub source (index + before_length) (source_length - index - before_length)

let replace_all source before after =
  Str.global_replace (Str.regexp_string before) after source

let lower source filename =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error error -> fail (Cabol_parser.Parse.format_error error)
  | Ok program -> Cabol_midnight.Midnight_ir.lower_program program

let reference_path = "test/midnight_product/boolean/boolean_transition.cabol"
let reference = read reference_path

let adapter source =
  Cabol_midnight.Cabol_boolean_adapter.of_ir (lower source reference_path)

let checked_contract source =
  match adapter source with
  | Cabol_midnight.Cabol_boolean_adapter.Checked checked ->
      Cabol_midnight.Checked_input.contract checked
  | Cabol_midnight.Cabol_boolean_adapter.Invalid diagnostics ->
      fail
        ("expected checked CABOL input, got: "
        ^ String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics))
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset ->
      fail "expected source to be within the Boolean adapter subset"

let test_reference () =
  let contract = checked_contract reference in
  check (contract.Cabol_midnight.Checked_input.frontend = "cabol") "frontend identity lost";
  check (List.length contract.declarations = 2) "reference declaration count changed";
  check (List.length contract.entries = 1) "reference entry count changed";
  check (contract.span.filename = reference_path) "contract source filename was not preserved";
  let entry = List.hd contract.entries in
  check (entry.span.filename = reference_path && entry.span.line_start > 0)
    "entry source location was not preserved";
  check
    (List.exists
       (function
         | Cabol_midnight.Checked_input.Write_public write ->
             write.span.filename = reference_path && write.span.line_start > 0
         | _ -> false)
       entry.effects)
    "write source location was not preserved"

let rec evaluate_boolean values = function
  | Cabol_midnight.Checked_input.Boolean_literal (value, _) -> value
  | Cabol_midnight.Checked_input.Reference (id, _) -> List.assoc id values
  | Cabol_midnight.Checked_input.Equal (left, right, _) ->
      evaluate_boolean values left = evaluate_boolean values right
  | Cabol_midnight.Checked_input.Not (expression, _) ->
      not (evaluate_boolean values expression)
  | Cabol_midnight.Checked_input.And (left, right, _) ->
      evaluate_boolean values left && evaluate_boolean values right
  | Cabol_midnight.Checked_input.Or (left, right, _) ->
      evaluate_boolean values left || evaluate_boolean values right

let test_nested_not_binary_precedence_from_source () =
  let source =
    replace_once reference "IF ACCEPTING EQUAL PROPOSED"
      "IF NOT ACCEPTING AND (PROPOSED OR ACCEPTING)"
  in
  let contract = checked_contract source in
  let ledger_id =
    List.find
      (fun (declaration : Cabol_midnight.Checked_input.declaration) ->
        declaration.storage = Cabol_midnight.Checked_input.Public_ledger)
      contract.declarations
    |> fun declaration -> declaration.id
  in
  let argument_id =
    List.find
      (fun (declaration : Cabol_midnight.Checked_input.declaration) ->
        declaration.storage = Cabol_midnight.Checked_input.Public_argument)
      contract.declarations
    |> fun declaration -> declaration.id
  in
  let entry = List.hd contract.entries in
  let condition = match entry.effects with
    | Cabol_midnight.Checked_input.If { condition; _ } :: _ -> condition
    | _ -> fail "nested NOT/AND/OR condition did not reach checked input" in
  (match condition with
   | Cabol_midnight.Checked_input.And
       (Cabol_midnight.Checked_input.Not
          (Cabol_midnight.Checked_input.Reference (id, _), _),
        Cabol_midnight.Checked_input.Or
          (Cabol_midnight.Checked_input.Reference (left_id, _),
           Cabol_midnight.Checked_input.Reference (right_id, _), _), _) ->
       check (id = ledger_id && left_id = argument_id && right_id = ledger_id)
         "nested CABOL Boolean references changed identity"
   | _ -> fail "CABOL NOT did not bind inside the top-level AND/OR structure");
  check
    (not (evaluate_boolean [ledger_id, false; argument_id, false] condition))
    "NOT ledger AND (argument OR ledger) evaluated true for false/false"

let test_boolean_initial_defaults_from_source () =
  let initial source =
    let contract = checked_contract source in
    List.find
      (fun (declaration : Cabol_midnight.Checked_input.declaration) ->
        declaration.storage = Cabol_midnight.Checked_input.Public_ledger)
      contract.declarations
    |> fun declaration -> declaration.initial_value
  in
  let defaulted =
    replace_once reference "01  ACCEPTING PIC BOOLEAN VALUE FALSE."
      "01  ACCEPTING PIC BOOLEAN."
  in
  check (initial defaulted = Some false)
    "CABOL's omitted Boolean ledger initializer did not retain its false default";
  let low_values =
    replace_once reference "01  ACCEPTING PIC BOOLEAN VALUE FALSE."
      "01  ACCEPTING PIC BOOLEAN VALUE LOW-VALUES."
  in
  check (initial low_values = Some false)
    "CABOL LOW-VALUES Boolean initializer did not retain its false default";
  let rejects_initializer initializer_text =
    let source =
      replace_once reference "01  ACCEPTING PIC BOOLEAN VALUE FALSE."
        ("01  ACCEPTING PIC BOOLEAN VALUE " ^ initializer_text ^ ".")
    in
    match adapter source with
    | Cabol_midnight.Cabol_boolean_adapter.Invalid _ -> true
    | Cabol_midnight.Cabol_boolean_adapter.Outside_subset
    | Cabol_midnight.Cabol_boolean_adapter.Checked _ -> false
  in
  check (rejects_initializer "0")
    "numeric initializer was silently defaulted as a Boolean";
  check (rejects_initializer "\"FALSE\"")
    "text initializer was silently defaulted as a Boolean"

let test_renamed_unguarded_write () =
  let renamed =
    reference
    |> fun s -> replace_all s "BOOLEAN-LEDGER-TRANSITION" "BOOLEAN-TOGGLE"
    |> fun s -> replace_all s "ACCEPTING" "ENABLED"
    |> fun s -> replace_all s "PROPOSED" "NEXT-STATE"
    |> fun s -> replace_once s
         "    IF ENABLED EQUAL NEXT-STATE\n        REJECT-TRANSACTION BECAUSE \"STATE IS UNCHANGED\"\n            CODE \"BOOL-UNCHANGED\"\n    END-IF.\n"
         ""
  in
  let contract = checked_contract renamed in
  let ledger =
    List.find
      (fun (declaration : Cabol_midnight.Checked_input.declaration) ->
        declaration.storage = Cabol_midnight.Checked_input.Public_ledger)
      contract.declarations
  in
  check (ledger.name = "ENABLED") "renamed ledger identity was not preserved";
  check
    (not
       (List.exists
          (function
            | Cabol_midnight.Checked_input.Require _
            | Cabol_midnight.Checked_input.Reject_if _ -> true
            | _ -> false)
          (List.hd contract.entries).effects))
    "adapter imposed a universal same-value guard"

let test_wrong_reference_is_invalid () =
  let source =
    replace_once reference "MOVE PROPOSED TO ACCEPTING"
      "MOVE MISSING-VALUE TO ACCEPTING"
  in
  match adapter source with
  | Cabol_midnight.Cabol_boolean_adapter.Invalid diagnostics ->
      check (diagnostics <> []) "invalid source omitted diagnostics"
  | Cabol_midnight.Cabol_boolean_adapter.Checked _ ->
      fail "unresolved Boolean reference was admitted"
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset ->
      fail "unresolved reference fell back as an unsupported feature"

let test_collision_is_invalid () =
  let source = replace_all reference "PROPOSED" "ACCEPTING" in
  match adapter source with
  | Cabol_midnight.Cabol_boolean_adapter.Invalid diagnostics ->
      check (diagnostics <> []) "collision omitted diagnostics"
  | Cabol_midnight.Cabol_boolean_adapter.Checked _ ->
      fail "canonical declaration-name collision was admitted"
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset ->
      fail "canonical name collision fell back as an unsupported feature"

let test_nonboolean_is_outside () =
  let source =
    replace_once reference "01  ACCEPTING PIC BOOLEAN VALUE FALSE."
      "01  ACCEPTING PIC 9 VALUE 0."
    |> fun source -> replace_once source "05 PROPOSED PIC BOOLEAN." "05 PROPOSED PIC 9."
  in
  match adapter source with
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_boolean_adapter.Invalid _ ->
      fail "non-Boolean compatibility case was claimed by the adapter"
  | Cabol_midnight.Cabol_boolean_adapter.Checked _ ->
      fail "non-Boolean contract reached the Boolean adapter"

let test_privacy_is_outside () =
  let source =
    replace_once reference
      "LINKAGE SECTION."
      "WITNESS-STORAGE SECTION.\n01  SECRET PIC BOOLEAN VALUE FALSE.\n\nLINKAGE SECTION."
  in
  match adapter source with
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_boolean_adapter.Invalid _ ->
      fail "witness-bearing contract was claimed by the public-only adapter"
  | Cabol_midnight.Cabol_boolean_adapter.Checked _ ->
      fail "witness-bearing contract reached the public-only adapter"

let test_multiple_writes_is_outside () =
  let source =
    replace_once reference "    EXIT-CIRCUIT."
      "    MOVE PROPOSED TO ACCEPTING WITH DISCLOSURE.\n    EXIT-CIRCUIT."
  in
  match adapter source with
  | Cabol_midnight.Cabol_boolean_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_boolean_adapter.Invalid _ ->
      fail "multiple-write capability was claimed by the first-wave adapter"
  | Cabol_midnight.Cabol_boolean_adapter.Checked _ ->
      fail "multiple writes reached the first-wave adapter"

let () =
  test_reference ();
  test_nested_not_binary_precedence_from_source ();
  test_boolean_initial_defaults_from_source ();
  test_renamed_unguarded_write ();
  test_wrong_reference_is_invalid ();
  test_collision_is_invalid ();
  test_nonboolean_is_outside ();
  test_privacy_is_outside ();
  test_multiple_writes_is_outside ();
  print_endline "CABOL Boolean adapter: checked reference, renamed unguarded write, invalid references/collisions and outside-subset cases passed"
