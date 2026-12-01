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

let pure_unit_path = "pure-unit.cabol"
let pure_unit_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. UNIT-CHECK.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n    COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\nPROCEDURE DIVISION.\nENTRY-POINT DONE.\n    EXIT-CIRCUIT.\nEND CONTRACT UNIT-CHECK.\n"

let adapter source =
  Cabol_midnight.Cabol_privacy_adapter.of_ir (lower source reference_path)

let checked_contract source =
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Checked checked ->
      Cabol_midnight.Privacy_input.contract checked
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      fail
        ("expected checked privacy input, got: "
        ^ String.concat "; " (List.map (fun d ->
            Printf.sprintf "%s:%d:%d [%s] %s" d.Cabol_midnight.Privacy_input.span.filename
              d.span.line_start d.span.col_start d.code d.message) diagnostics))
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

let test_tainted_display_preserves_ir_error () =
  let source =
    replace_once reference "           EXIT-CIRCUIT." "           DISPLAY DERIVED-KEY.\n           EXIT-CIRCUIT."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
      fail "DISPLAY IR error was downgraded to an unsupported-slice result"
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      check (List.exists (fun d -> d.Cabol_midnight.Privacy_input.code = "MIDNIGHT-PRIVACY-001") diagnostics)
        ("tainted DISPLAY did not preserve its original IR diagnostic: " ^
         String.concat "; " (List.map (fun (d : Cabol_midnight.Privacy_input.diagnostic) -> d.code ^ ": " ^ d.message) diagnostics))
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

let witness_call = "           CALL \"GET-LOCAL-WITNESS\"\n               RETURNING SECRET-KEY."

let test_enrolled_callback_args_are_invalid () =
  (* CALL ... USING ... reaches the enrolled callback with arguments: the
     bridge claims it and fails it instead of falling back as unsupported. *)
  let source =
    replace_once reference witness_call
      "           CALL \"GET-LOCAL-WITNESS\" USING BOARD-STATUS\n               RETURNING SECRET-KEY."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      check (diagnostics <> []) "malformed enrolled callback omitted diagnostics"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "enrolled callback with arguments was admitted"
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
      fail "enrolled callback with arguments fell back as an unsupported feature"

let test_enrolled_callback_missing_return_is_invalid () =
  let source =
    replace_once reference witness_call "           CALL \"GET-LOCAL-WITNESS\"."
  in
  match adapter source with
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      check (diagnostics <> []) "callback without RETURNING omitted diagnostics"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "callback without RETURNING was admitted"
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
      fail "callback without RETURNING fell back as an unsupported feature"

let test_ir_errors_are_invalid () =
  (* Existing IR Error diagnostics are preserved, never erased. *)
  let open Cabol_midnight.Midnight_ir in
  let ir = lower reference reference_path in
  match ir.circuits with
  | [] -> fail "reference lowered to no circuits"
  | circuit :: _ ->
      let error : Cabol_midnight.Midnight_ir.diagnostic =
        { severity = Cabol_midnight.Midnight_ir.Error; code = "MIDNIGHT-TEST-ERROR";
          message = "injected lowering error"; loc = circuit.loc } in
      (match Cabol_midnight.Cabol_privacy_adapter.of_ir { ir with diagnostics = [ error ] } with
      | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
          check
            (List.exists
               (fun (d : Cabol_midnight.Privacy_input.diagnostic) ->
                 d.code = "MIDNIGHT-TEST-ERROR")
               diagnostics)
            "existing IR error was not preserved"
      | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
          fail "IR carrying errors was admitted"
      | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
          fail "IR carrying errors fell back as an unsupported feature")

let test_pure_unit_source_stays_outside () =
  match Cabol_midnight.Cabol_privacy_adapter.of_ir (lower pure_unit_source pure_unit_path) with
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
      fail
        ("pure unit source was claimed by privacy lowering: "
        ^ String.concat "; " (List.map (fun d -> d.Cabol_midnight.Privacy_input.code) diagnostics))
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "pure unit source reached the privacy contract boundary"

let test_pure_unit_ir_errors_remain_invalid () =
  let ir = lower pure_unit_source pure_unit_path in
  match ir.circuits with
  | [] -> fail "pure unit source lowered to no circuits"
  | circuit :: _ ->
      let error : Cabol_midnight.Midnight_ir.diagnostic =
        { severity = Cabol_midnight.Midnight_ir.Error;
          code = "MIDNIGHT-UNIT-TEST-ERROR";
          message = "injected lowering error";
          loc = circuit.loc }
      in
      (match Cabol_midnight.Cabol_privacy_adapter.of_ir { ir with diagnostics = [ error ] } with
      | Cabol_midnight.Cabol_privacy_adapter.Invalid diagnostics ->
          check
            (List.exists
               (fun (d : Cabol_midnight.Privacy_input.diagnostic) ->
                 d.code = "MIDNIGHT-UNIT-TEST-ERROR")
               diagnostics)
            "pure unit lowering error was not preserved"
      | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
          fail "pure unit IR carrying errors was admitted"
      | Cabol_midnight.Cabol_privacy_adapter.Outside_subset ->
          fail "pure unit IR carrying errors fell back as unsupported")

let test_exact_bytes_end_to_end () =
  (* Exact init and clear bytes survive the bridge: SPACES arrives as the
     empty message (native zero fill) and LOW-VALUES as 32 zero bytes. *)
  let contract = checked_contract reference in
  let find name =
    List.find
      (fun (declaration : Cabol_midnight.Privacy_input.declaration) ->
        declaration.name = name)
      contract.Cabol_midnight.Privacy_input.declarations
  in
  let initializer_text name =
    match (find name).Cabol_midnight.Privacy_input.initial_value with
    | Cabol_midnight.Privacy_input.Bytes_lit text -> text
    | _ -> fail ("declaration " ^ name ^ " lost its bytes initializer")
  in
  check
    (initializer_text "AUTHOR-PUBLIC-KEY" = String.make 32 '\000')
    "author key init is not 32 zero bytes";
  check (initializer_text "DOMAIN-SEPARATOR" = "bboard:pk:") "domain separator init changed";
  check (initializer_text "CURRENT-MESSAGE" = "") "message init is not the empty SPACES value";
  let clear = List.nth contract.Cabol_midnight.Privacy_input.entries 1 in
  let writes =
    List.filter_map
      (function
        | Cabol_midnight.Privacy_input.Write_public r -> Some (r.target, r.value)
        | _ -> None)
      clear.Cabol_midnight.Privacy_input.effects
  in
  check (List.length writes = 3) "CLEAR-MESSAGE lost an ordered disclosure write";
  let is_uint_zero = function
    | Cabol_midnight.Privacy_input.Uint_lit (0, _) -> true
    | _ -> false
  in
  let is_zero_message = function
    | Cabol_midnight.Privacy_input.Bytes_lit (text, _) -> text = String.make 64 '\000'
    | _ -> false
  in
  let is_zero_key = function
    | Cabol_midnight.Privacy_input.Bytes_lit (text, _) -> text = String.make 32 '\000'
    | _ -> false
  in
  let value_of name =
    match List.assoc_opt (find name).Cabol_midnight.Privacy_input.id writes with
    | Some value -> value
    | None -> fail ("CLEAR-MESSAGE lost its write to " ^ name)
  in
  check (is_uint_zero (value_of "BOARD-STATUS")) "status reset is not 0";
  check (is_zero_message (value_of "CURRENT-MESSAGE")) "message reset is not 64 zero bytes";
  check (is_zero_key (value_of "AUTHOR-PUBLIC-KEY")) "author reset is not 32 zero bytes"

let test_uint_linkage_is_outside () =
  (* The typed boundary admits no unsigned public arguments (no runtime
     narrower-bound check exists), and the bridge must not turn such a
     source into a new rejection: it stays on the existing CABOL route. *)
  let to_uint_linkage (decl : Cabol_midnight.Midnight_ir.declaration) =
    match decl.Cabol_midnight.Midnight_ir.storage with
    | Cabol_midnight.Midnight_ir.Linkage ->
        let value_type : Cabol_midnight.Midnight_ir.value_type =
          { picture = Some "9"; usage = None; compact_type = "Uint<64>" } in
        { decl with Cabol_midnight.Midnight_ir.value_type = value_type }
    | _ -> decl in
  let ir = lower reference reference_path in
  let uint_ir =
    { ir with Cabol_midnight.Midnight_ir.declarations = List.map to_uint_linkage ir.Cabol_midnight.Midnight_ir.declarations } in
  match Cabol_midnight.Cabol_privacy_adapter.of_ir uint_ir with
  | Cabol_midnight.Cabol_privacy_adapter.Outside_subset -> ()
  | Cabol_midnight.Cabol_privacy_adapter.Invalid _ ->
      fail "unsigned linkage argument was claimed and rejected instead of staying on the existing route"
  | Cabol_midnight.Cabol_privacy_adapter.Checked _ ->
      fail "unsigned linkage argument reached the typed privacy input"

let () =
  test_reference ();
  test_renamed_reference ();
  test_undisclosed_write_is_invalid ();
  test_unenrolled_callback_is_outside ();
  test_tainted_display_preserves_ir_error ();
  test_initialized_witness_is_outside ();
  test_wrong_reference_is_invalid ();
  test_enrolled_callback_args_are_invalid ();
  test_enrolled_callback_missing_return_is_invalid ();
  test_ir_errors_are_invalid ();
  test_pure_unit_source_stays_outside ();
  test_pure_unit_ir_errors_remain_invalid ();
  test_exact_bytes_end_to_end ();
  test_uint_linkage_is_outside ();
  print_endline "CABOL privacy adapter: checked reference, renamed reference, invalid writes/references/callbacks, preserved IR errors and exact bytes passed"
