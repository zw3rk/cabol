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

let reference_path = "examples/midnight/privacy_bulletin_board.cabol"
let reference = read reference_path

let adapter source =
  Cabol_midnight.Cabol_privacy_adapter.of_ir (lower source reference_path)

let checked_contract source =
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Checked checked ->
      Cabol_midnight.Privacy_input.contract checked
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      fail
        ("expected checked privacy input, got: "
        ^ String.concat "; " (List.map (fun d -> d.Cabol_midnight.Privacy_input.code) diagnostics))
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
      fail "expected source to be within the privacy adapter subset"

let ledger_cells contract =
  List.filter
    (fun (declaration : Cabol_midnight.Privacy_input.declaration) ->
      declaration.storage = Cabol_midnight.Privacy_input.Public_ledger)
    contract.Cabol_midnight.Privacy_input.declarations

let test_reference () =
  let contract = checked_contract reference in
  check (contract.Cabol_midnight.Privacy_input.frontend = "cabol") "frontend identity lost";
  check (List.length contract.declarations = 7) "reference declaration count changed";
  check (List.length contract.entries = 2) "reference entry count changed";
  check (contract.span.filename = reference_path) "contract source filename was not preserved";
  check (List.length (ledger_cells contract) = 3) "reference ledger cell count changed";
  let names = List.map (fun (entry : Cabol_midnight.Privacy_input.entry) -> entry.name)
    contract.entries in
  check (names = [ "POST-MESSAGE"; "CLEAR-MESSAGE" ]) "reference entry names were not preserved";
  let post = List.hd contract.entries in
  let clear = List.nth contract.entries 1 in
  check (List.length post.arguments = 1) "POST-MESSAGE lost its message argument";
  check (clear.arguments = []) "CLEAR-MESSAGE gained an argument";
  let fetches entry =
    List.filter (function Cabol_midnight.Privacy_input.Fetch_witness _ -> true | _ -> false)
      entry.Cabol_midnight.Privacy_input.effects in
  check (List.length (fetches post) = 1) "POST-MESSAGE lost its ordered witness fetch";
  check (List.length (fetches clear) = 1) "CLEAR-MESSAGE lost its ordered witness fetch";
  let writes entry =
    List.filter (function Cabol_midnight.Privacy_input.Write_public _ -> true | _ -> false)
      entry.Cabol_midnight.Privacy_input.effects in
  check (List.length (writes post) = 3) "POST-MESSAGE lost an ordered disclosure write";
  check (List.length (writes clear) = 3) "CLEAR-MESSAGE lost an ordered disclosure write";
  List.iter (fun (entry : Cabol_midnight.Privacy_input.entry) ->
    check (entry.span.filename = reference_path && entry.span.line_start > 0)
      "entry source location was not preserved") contract.entries

let test_renamed_reference () =
  let renamed =
    reference
    |> fun s -> replace_all s "PRIVACY-BULLETIN-BOARD" "PRIVATE-NOTICE-BOARD"
    |> fun s -> replace_all s "BOARD-STATUS" "NOTICE-STATUS"
    |> fun s -> replace_all s "STATUS-VACANT" "STATUS-EMPTY"
    |> fun s -> replace_all s "STATUS-OCCUPIED" "STATUS-FULL"
  in
  let contract = checked_contract renamed in
  check (List.length contract.entries = 2) "renamed reference entry count changed";
  check (List.length (ledger_cells contract) = 3) "renamed reference ledger count changed"

let test_undisclosed_write_is_invalid () =
  let source =
    replace_once reference "           MOVE 1 TO BOARD-STATUS WITH DISCLOSURE."
      "           MOVE 1 TO BOARD-STATUS."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      check (diagnostics <> []) "undisclosed ledger write omitted diagnostics"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "undisclosed ledger write was admitted"
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
      fail "undisclosed ledger write fell back as an unsupported feature"

let test_unenrolled_callback_is_outside () =
  let source = replace_all reference "GET-LOCAL-WITNESS" "GET-OTHER-WITNESS" in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_privacy_adapter.Invalid _ ->
      fail "unenrolled callback was claimed by the privacy adapter"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "unenrolled callback reached the typed privacy input"

let test_tainted_display_is_outside () =
  let source =
    replace_once reference "           EXIT-CIRCUIT." "           DISPLAY DERIVED-KEY.\n           EXIT-CIRCUIT."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_privacy_adapter.Invalid _ ->
      fail "tainted display was claimed by the privacy adapter"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "tainted display reached the typed privacy input"

let test_initialized_witness_is_outside () =
  let source =
    replace_once reference "           05  SECRET-KEY           OCTET-VECTOR LENGTH 32."
      "           05  SECRET-KEY           OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_privacy_adapter.Invalid _ ->
      fail "initialized witness was claimed by the privacy adapter"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "initialized witness reached the typed privacy input"

let test_wrong_reference_is_invalid () =
  let source =
    replace_once reference "           MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE."
      "           MOVE MISSING-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      check (diagnostics <> []) "invalid source omitted diagnostics"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "unresolved privacy reference was admitted"
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
      fail "unresolved reference fell back as an unsupported feature"

let () =
  test_reference ();
  test_renamed_reference ();
  test_undisclosed_write_is_invalid ();
  test_unenrolled_callback_is_outside ();
  test_tainted_display_is_outside ();
  test_initialized_witness_is_outside ();
  test_wrong_reference_is_invalid ();
  print_endline "CABOL privacy adapter: checked reference, renamed reference, invalid writes/references and outside-subset cases passed"
