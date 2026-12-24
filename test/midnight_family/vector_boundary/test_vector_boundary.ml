let fail message = failwith message
let check condition message = if not condition then fail message
let source_path = "test/midnight_family/vector_boundary/bounded_vector_working_return.cabol"
let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))
let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let required message = function Some value -> value | None -> fail message
let replace_once source before after =
  let source_length = String.length source and before_length = String.length before in
  let rec find index =
    if index + before_length > source_length then fail "source replacement target was not found"
    else if String.sub source index before_length = before then index
    else find (index + 1)
  in
  let index = find 0 in
  String.sub source 0 index ^ after ^
  String.sub source (index + before_length) (source_length - index - before_length)

let prepare_source source =
  let program = match Cabol_parser.Parse.parse_string ~filename:source_path source with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  Cabol_midnight.Product_service.prepare_legacy (Cabol_midnight.Midnight_ir.lower_program program)
let native_ir_candidate source compact_name =
  let program = match Cabol_parser.Parse.parse_string ~filename:source_path source with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      (Cabol_midnight.Midnight_ir.lower_program program) in
  let circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  List.find (fun row -> member "compactName" row = Some (`String compact_name)) circuits
let exec_source source =
  let program = match Cabol_parser.Parse.parse_string ~filename:source_path source with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  Cabol_midnight.Exec_ir_emit.to_yojson
    (Cabol_midnight.Midnight_ir.lower_program program)
let test_fixed_vector_input_to_scalar_ledger () =
  let source = read_file source_path in
  let prepared = match prepare_source source with
    | Ok prepared -> prepared
    | Error errors -> fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors)) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
  let abi = Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared) in
  let declaration = member "declarationAbi" abi |> required "ABI declaration block is missing" in
  let entry = member "entries" declaration |> Option.fold ~none:[] ~some:list |> List.hd in
  let abi_entries = member "entries" declaration |> Option.fold ~none:[] ~some:list in
  let public_arg = member "publicArgs" entry |> Option.fold ~none:[] ~some:list |> List.hd in
  check (member "occursCount" public_arg = Some (`Int 2))
    "ABI public input omitted the fixed vector length";
  List.iter (fun name ->
    let row = List.find (fun row -> member "sourceName" row = Some (`String name)) abi_entries in
    let argument = member "publicArgs" row |> Option.fold ~none:[] ~some:list |> List.hd in
    check (member "compactType" argument = Some (`String "Vector<Uint<64>>") &&
      member "occursCount" argument = Some (`Int 2))
      ("ABI vector boundary changed for " ^ name))
    ["SET-SECOND"; "SET-FIRST-DIRECT-RETURN"; "SET-FIRST-RETURN-LEDGER"];
  let linkage = member "storage" declaration |> Option.fold ~none:[] ~some:list
    |> List.find (fun row -> member "storage" row = Some (`String "linkage")) in
  check (member "occursCount" linkage = Some (`Int 2))
    "ABI linkage boundary omitted the fixed vector length";
  let descriptors = member "descriptors" exec |> Option.fold ~none:[] ~some:list in
  let vector = List.find (fun d -> member "compactType" d = Some (`String "Vector<Uint<64>>")) descriptors in
  check (member "kind" vector = Some (`String "vector")) "vector descriptor kind was lost";
  check (member "length" vector = Some (`Int 2)) "vector boundary is not fixed to length two";
  let element = member "element" vector |> required "vector element descriptor is missing" in
  check (member "compactType" element = Some (`String "Uint<64>")) "vector element descriptor is not Uint64";
  let circuits = member "circuits" exec |> Option.fold ~none:[] ~some:list in
  let circuit = List.find (fun row -> member "compactName" row = Some (`String "set_first")) circuits in
  let second = List.find (fun row -> member "compactName" row = Some (`String "set_second")) circuits in
  let direct_return = List.find (fun row -> member "compactName" row = Some (`String "set_first_direct_return")) circuits in
  let read_after_write = List.find (fun row -> member "compactName" row = Some (`String "set_first_return_ledger")) circuits in
  let public_input = member "publicInputs" circuit |> Option.fold ~none:[] ~some:list |> List.hd in
  check (member "descriptor" public_input = member "id" vector) "public input did not bind the fixed vector descriptor";
  let body = member "body" circuit |> Option.fold ~none:[] ~some:list in
  let indexed = List.find_opt (fun row ->
    let expression = member "expr" row |> Option.value ~default:`Null in
    member "kind" expression = Some (`String "index-access")) body in
  let indexed = required "vector index access was not emitted" indexed in
  let expr = member "expr" indexed |> required "index expression is missing" in
  check (member "length" expr = Some (`Int 2)) "index access did not carry the fixed vector bound";
  let index = member "index" expr |> required "index wire reference is missing" in
  let index_wire = member "wire" index |> required "index wire id is missing" in
  let index_row = List.find_opt (fun row -> member "into" row = Some index_wire) body
    |> required "index input wire has no producer" in
  let index_expr = member "expr" index_row |> required "index producer expression is missing" in
  check (member "value" index_expr = Some (`String "0")) "source one-based index 1 did not lower to zero-based 0";
  check (not (List.exists (fun row -> member "step" row = Some (`String "if")) body))
    "statically in-range index retained an unnecessary failure branch";
  let assign = List.find_opt (fun row -> member "step" row = Some (`String "assign")) body
    |> required "working-local assignment was not emitted" in
  check (member "valueWire" assign = member "into" indexed)
    "working local was not assigned from the selected vector element";
  let write = List.find_opt (fun row -> member "step" row = Some (`String "query-write")) body
    |> required "scalar ledger write was not emitted" in
  let write_wire = member "valueWire" write |> required "ledger write value wire is missing" in
  (* Reference-copy elimination (Exec_ir_emit) may bind the write
     directly to the assign target wire; otherwise the write value
     is produced by a reference copy of that target. Either shape
     binds the write to the working local selected from the vector. *)
  check (Some write_wire = member "targetWire" assign
         || (let write_value = List.find_opt (fun row -> member "into" row = Some write_wire) body
             |> required "ledger write value wire has no producer" in
             let write_expr = member "expr" write_value |> required "ledger write value expression is missing" in
             member "wire" write_expr = member "targetWire" assign))
    "ledger write is not bound to the working local selected from the vector";
  let return = List.find_opt (fun row -> member "step" row = Some (`String "return")) body
    |> required "working-local return was not emitted" in
  check (member "wire" return = Some write_wire) "return is not bound to the value written to the ledger";
  let direct_return_body = member "body" direct_return |> Option.fold ~none:[] ~some:list in
  let direct_return_row = List.find_opt (fun row -> member "step" row = Some (`String "return")) direct_return_body
    |> required "direct vector element return was not emitted" in
  let direct_return_wire = member "wire" direct_return_row |> required "direct vector return wire is missing" in
  check (List.exists (fun row -> member "into" row = Some direct_return_wire &&
    let expr = member "expr" row |> Option.value ~default:`Null in
    member "kind" expr = Some (`String "index-access")) direct_return_body)
    "direct vector element return is not bound to its static index access";
  let read_after_write_body = member "body" read_after_write |> Option.fold ~none:[] ~some:list in
  let read_after_write_write = List.find_opt (fun row -> member "step" row = Some (`String "query-write")) read_after_write_body
    |> required "scalar write before ledger read is missing" in
  let read_after_write_write_wire = member "valueWire" read_after_write_write
    |> required "scalar write input wire is missing" in
  check (List.exists (fun row -> member "step" row = Some (`String "query-read")) read_after_write_body)
    "same-cell scalar ledger read-after-write transcript query was omitted";
  let read_after_write = List.find_opt (fun row -> member "step" row = Some (`String "return")) read_after_write_body
    |> required "scalar ledger read-after-write return was not emitted" in
  check (member "wire" read_after_write <> Some read_after_write_write_wire)
    "read-after-write result was collapsed into the assigned value instead of a ledger read";
  let second_body = member "body" second |> Option.fold ~none:[] ~some:list in
  let second_index = List.find_opt (fun row ->
    let expression = member "expr" row |> Option.value ~default:`Null in
    member "kind" expression = Some (`String "index-access")) second_body
    |> required "second vector index access was not emitted" in
  let second_expr = member "expr" second_index |> required "second index expression is missing" in
  let second_index_wire = member "wire" (member "index" second_expr |> required "second index wire is missing")
    |> required "second index wire id is missing" in
  let second_literal = List.find_opt (fun row -> member "into" row = Some second_index_wire) second_body
    |> required "second index input wire has no producer" |> member "expr"
    |> required "second index producer expression is missing" in
  check (member "value" second_literal = Some (`String "1"))
    "source one-based index 2 did not lower to zero-based 1";
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      (Cabol_midnight.Product_service.ir prepared) in
  let native_circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  let ready = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_file_rows native_circuits
    |> List.map (fun (name, _, _) -> name) in
  check (List.mem "set_first" ready) "fixed vector input candidate was rejected by native source checks";
  check (List.mem "set_second" ready) "second fixed vector input candidate was rejected by native source checks";
  check (List.mem "set_first_direct_return" ready) "direct fixed vector element return was rejected by native source checks";
  check (List.mem "set_first_return_ledger" ready) "same-cell scalar read-after-write was rejected by native source checks";
  check (List.mem "read_counter" ready) "scalar ledger readback entry was rejected by native source checks";
  let read_after_write_source =
    "MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING COUNTER." in
  let assert_native_read_after_write_refused label replacement =
    let candidate = replace_once source read_after_write_source replacement in
    let row = native_ir_candidate candidate "set_first_return_ledger" in
    check (member "officialIrSourceJsonCandidateReady" row = Some (`Bool false)
      && (member "officialIrSourceJsonCandidateBlockers" row
          |> Option.fold ~none:[] ~some:list
          |> List.mem (`String "official-irsource-query-order-interleaved")))
      (label ^ " read-after-write was incorrectly admitted by native IR checks")
  in
  assert_native_read_after_write_refused "working-local capture"
    ("MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    MOVE COUNTER TO SELECTED.\n"
     ^ "    GOBACK RETURNING SELECTED.");
  assert_native_read_after_write_refused "computed result"
    ("MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    COMPUTE SELECTED = COUNTER + 1.\n"
     ^ "    GOBACK RETURNING SELECTED.");
  assert_native_read_after_write_refused "branch-selected write"
    ("IF VALUES(1) = 0\n      MOVE VALUES(1) TO COUNTER WITH DISCLOSURE\n"
     ^ "    ELSE\n      MOVE VALUES(2) TO COUNTER WITH DISCLOSURE\n"
     ^ "    END-IF.\n    GOBACK RETURNING COUNTER.");
  let boolean_return_source = {|IDENTIFICATION DIVISION.
CONTRACT-ID. BOOLEAN-RETURN-PROBE.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
    COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01 FLAG PIC BOOLEAN VALUE FALSE.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 NEXT-FLAG PIC BOOLEAN.
PROCEDURE DIVISION.
ENTRY-POINT SET-FLAG USING NEXT-FLAG.
    MOVE NEXT-FLAG TO FLAG WITH DISCLOSURE.
    GOBACK RETURNING FLAG.
END CONTRACT BOOLEAN-RETURN-PROBE.|} in
  let boolean_candidate = native_ir_candidate boolean_return_source "set_flag" in
  check (member "officialIrSourceJsonCandidateReady" boolean_candidate = Some (`Bool false)
    && (member "officialIrSourceJsonCandidateBlockers" boolean_candidate
        |> Option.fold ~none:[] ~some:list
        |> List.mem (`String "official-irsource-query-order-interleaved")))
    "Boolean read-after-write return bypassed the native query-order gate";
  let first_index = "MOVE VALUES(1) TO SELECTED." in
  let out_of_range = replace_once source first_index "MOVE VALUES(3) TO SELECTED." in
  (match prepare_source out_of_range with
   | Error _ -> ()
   | Ok _ -> fail "statically out-of-range vector index was admitted");
  let dynamic_index = replace_once source first_index "MOVE VALUES(SELECTED) TO SELECTED." in
  (match prepare_source dynamic_index with
   | Error _ -> ()
   | Ok _ -> fail "dynamic vector index was admitted");
  let direct_entry =
    "ENTRY-POINT SET-FIRST-DIRECT-RETURN USING VALUES.\n    MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING VALUES(1)." in
  let assert_impure_index_refused label replacement =
    let candidate = replace_once source direct_entry replacement in
    let exec = exec_source candidate in
    let notes = member "notes" exec |> Option.fold ~none:[] ~some:list in
    check (member "status" exec = Some (`String "partial") &&
      List.exists (fun note ->
        member "code" note = Some (`String "exec-ir-shared-impure-row") &&
        (match member "detail" note with
         | Some (`String detail) -> String.starts_with ~prefix:"set_first_direct_return:" detail
         | _ -> false)) notes)
      (label ^ " index expression was incorrectly treated as pure: " ^
       Yojson.Safe.to_string (`Assoc ["status", Option.value (member "status" exec) ~default:`Null;
         "notes", `List notes]))
  in
  assert_impure_index_refused "dynamic"
    "ENTRY-POINT SET-FIRST-DIRECT-RETURN USING VALUES.\n    MOVE VALUES(SELECTED) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING VALUES(SELECTED).";
  assert_impure_index_refused "out-of-range"
    "ENTRY-POINT SET-FIRST-DIRECT-RETURN USING VALUES.\n    MOVE VALUES(3) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING VALUES(3).";
  assert_impure_index_refused "non-public"
    "ENTRY-POINT SET-FIRST-DIRECT-RETURN.\n    MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING VALUES(1).";
  let with_second_cell = replace_once source "01 COUNTER PIC 9 VALUE 0."
      "01 COUNTER PIC 9 VALUE 0.\n01 OTHER-COUNTER PIC 9 VALUE 0." in
  let cross_cell = replace_once with_second_cell
      "MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING COUNTER."
      "MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING OTHER-COUNTER." in
  (match prepare_source cross_cell with
   | Error _ -> ()
   | Ok _ -> fail "cross-cell scalar read-after-write was admitted");
  let interleaved = replace_once with_second_cell
      "MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING COUNTER."
      "MOVE VALUES(1) TO COUNTER WITH DISCLOSURE.\n    MOVE VALUES(2) TO OTHER-COUNTER WITH DISCLOSURE.\n    GOBACK RETURNING COUNTER." in
  (match prepare_source interleaved with
   | Error _ -> ()
   | Ok _ -> fail "interleaved scalar read-after-write was admitted")

let test_shared_frontend_vector_lowering () =
  let module B = Cabol_midnight.Bounded_vector_input in
  let span : Cabol_midnight.Bounded_vector_input.span = { filename = "bounded-vector.test"; line_start = 1; col_start = 0;
    line_end = 1; col_end = 1 } in
  let source : B.contract = { frontend = "test"; name = "BoundedVector";
    target = B.Midnight_zkir_v1; ledger_name = "Counter"; ledger_span = span;
    vector_name = "Values"; vector_span = span;
    entries = [
      { name = "Set-First"; operation = B.Set_from_vector { index = B.First; result = B.Selected_local };
        write_target = Some "Counter"; return_name = "SelectedValue";
        vector_operand = Some "Values"; vector_length = Some 2; span };
      { name = "Set-Second"; operation = B.Set_from_vector { index = B.Second; result = B.Selected_local };
        write_target = Some "Counter"; return_name = "SelectedValue";
        vector_operand = Some "Values"; vector_length = Some 2; span };
      { name = "Direct-First"; operation = B.Set_from_vector { index = B.First; result = B.Selected_element };
        write_target = Some "Counter"; return_name = "Values";
        vector_operand = Some "Values"; vector_length = Some 2; span };
      { name = "Read-After-Write"; operation = B.Set_from_vector { index = B.First; result = B.Ledger_read };
        write_target = Some "Counter"; return_name = "Counter";
        vector_operand = Some "Values"; vector_length = Some 2; span };
      { name = "Read-Counter"; operation = B.Read_ledger;
        write_target = None; return_name = "Counter";
        vector_operand = None; vector_length = None; span };
    ]; span } in
  let rendered_collision = { source with entries = [
    { name = "set-first"; operation = B.Read_ledger;
      write_target = None; return_name = "Counter";
      vector_operand = None; vector_length = None; span };
    { name = "set_first"; operation = B.Read_ledger;
      write_target = None; return_name = "Counter";
      vector_operand = None; vector_length = None; span };
  ] } in
  (match B.check rendered_collision with
   | Error _ -> ()
   | Ok _ -> fail "shared seam admitted names that collide after Compact rendering");
  let rendered_declaration_collision = { source with
    ledger_name = "counter-name"; vector_name = "counter_name" } in
  (match B.check rendered_declaration_collision with
   | Error _ -> ()
   | Ok _ -> fail "shared seam admitted declaration names that collide after Compact rendering");
  let blank_entry = { source with entries = [
    { name = " "; operation = B.Read_ledger;
      write_target = None; return_name = "Counter";
      vector_operand = None; vector_length = None; span } ] } in
  (match B.check blank_entry with
   | Error _ -> ()
   | Ok _ -> fail "shared seam admitted a blank source entry name");
  (* Referenced-name seam negatives: a frontend that discards the write
     target, return name, vector operand, or per-entry vector length
     must be rejected here even if its local parser forgot to check. *)
  let set_entry write_target return_name vector_operand vector_length : B.entry =
    { name = "Set-First"; operation = B.Set_from_vector { index = B.First; result = B.Selected_local };
      write_target; return_name; vector_operand; vector_length; span } in
  let seam_negatives = [
    ("wrong write target", set_entry (Some "MissingCounter") "SelectedValue" (Some "Values") (Some 2));
    ("missing write target", set_entry None "SelectedValue" (Some "Values") (Some 2));
    ("undeclared vector operand", set_entry (Some "Counter") "SelectedValue" (Some "Missing") (Some 2));
    ("missing vector operand", set_entry (Some "Counter") "SelectedValue" None (Some 2));
    ("wrong vector length", set_entry (Some "Counter") "SelectedValue" (Some "Values") (Some 3));
    ("missing vector length", set_entry (Some "Counter") "SelectedValue" (Some "Values") None);
    ("return names whole vector", set_entry (Some "Counter") "Values" (Some "Values") (Some 2));
    ("blank return name", set_entry (Some "Counter") "" (Some "Values") (Some 2));
  ] in
  List.iter (fun (label, entry) ->
    match B.check { source with entries = [entry] } with
    | Error _ -> ()
    | Ok _ -> fail ("shared seam admitted " ^ label)) seam_negatives;
  let direct_entry return_name : B.entry =
    { name = "Direct-First"; operation = B.Set_from_vector { index = B.First; result = B.Selected_element };
      write_target = Some "Counter"; return_name;
      vector_operand = Some "Values"; vector_length = Some 2; span } in
  (match B.check { source with entries = [direct_entry "Missing"] } with
   | Error _ -> ()
   | Ok _ -> fail "shared seam admitted an undeclared direct return name");
  let read_entry write_target return_name : B.entry =
    { name = "Read-Counter"; operation = B.Read_ledger;
      write_target; return_name; vector_operand = None; vector_length = None; span } in
  (match B.check { source with entries = [read_entry None "Missing"] } with
   | Error _ -> ()
   | Ok _ -> fail "shared seam admitted an undeclared read return name");
  (match B.check { source with entries = [read_entry (Some "Counter") "Counter"] } with
   | Error _ -> ()
   | Ok _ -> fail "shared seam admitted a read-only entry carrying a write target");
  let checked = match B.check source with
    | Ok checked -> checked
    | Error diagnostics -> fail (String.concat "; " (List.map (fun (d : B.diagnostic) -> d.message) diagnostics)) in
  let entries = member "entries" (B.provenance checked) |> Option.fold ~none:[] ~some:list in
  let position name =
    let entry = List.find (fun row -> member "name" row = Some (`String name)) entries in
    member "selectedVectorPosition" entry in
  check (position "Set-First" = Some (`Int 0) &&
    position "Set-Second" = Some (`Int 1) &&
    position "Read-Counter" = Some `Null)
    "shared provenance lost zero-based selected vector positions";
  let prepared = match Cabol_midnight.Product_service.prepare_bounded_vector checked with
    | Ok prepared -> prepared
    | Error diagnostics -> fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.message) diagnostics)) in
  let abi = Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared) in
  let declaration = member "declarationAbi" abi |> required "shared vector ABI is missing" in
  let descriptors = member "descriptors" (Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared))
    |> Option.fold ~none:[] ~some:list in
  let vector = List.find (fun d -> member "compactType" d = Some (`String "Vector<Uint<64>>")) descriptors in
  check (member "length" vector = Some (`Int 2)) "shared adapter changed the vector length";
  let circuits = member "circuits" (Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared))
    |> Option.fold ~none:[] ~some:list in
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0 (Cabol_midnight.Product_service.ir prepared) in
  let native_circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  let ready = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_file_rows native_circuits
    |> List.map (fun (name, _, _) -> name) in
  List.iter (fun name ->
    check (List.exists (fun row -> member "compactName" row = Some (`String name)) circuits)
      ("shared adapter omitted circuit " ^ name);
    check (List.mem name ready) ("shared adapter candidate was blocked: " ^ name))
    ["set_first"; "set_second"; "direct_first"; "read_after_write"; "read_counter"];
  let storage = member "storage" declaration |> Option.fold ~none:[] ~some:list in
  check (List.exists (fun row -> member "compactName" row = Some (`String "values") &&
    member "occursCount" row = Some (`Int 2)) storage)
    "shared frontend ABI omitted the exact two-element vector"

let test_adabasic_bounded_vector_source () =
  let path = "test/midnight_family/vector_boundary/bounded_vector_working_return.abas" in
  let source = read_file path in
  let checked = match Cabol_adabasic.Midnight_bounded_vector.check_source ~filename:path ~source with
    | Ok checked -> checked
    | Error diagnostics -> fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.message) diagnostics)) in
  check (Cabol_adabasic.Midnight_bounded_vector.claims_source ~filename:path ~source)
    "AdaBasic bounded vector source was not selected";
  check (not (Cabol_adabasic.Midnight_bounded_vector.claims_source ~filename:path
    ~source:"REM VECTOR<UINT64, 2> is only a comment\n"))
    "AdaBasic bounded-vector source selection matched a comment";
  let cases = [
    ("VECTOR<UINT64, 2>", "VECTOR<UINT64, 3>", "wrong vector length");
    ("Values(1)", "Values(0)", "out-of-range static index");
    ("Values(1)", "Values(Index)", "dynamic index");
    ("AS UINT64 INITIAL", "AS BYTES32 INITIAL", "wrong scalar ledger type");
    ("RETURN Values(1)", "RETURN Values(3)", "out-of-range direct return");
    ("RETURN Values(1)", "RETURN Values(2)", "mismatched direct return index");
    ("RETURN Counter", "RETURN Values", "vector-valued result");
    ("LEDGER Counter AS UINT64 INITIAL 0",
     "LEDGER Counter AS VECTOR<UINT64, 2> INITIAL 0", "vector ledger storage");
    ("LEDGER Counter AS UINT64 INITIAL 0",
     "LEDGER Counter AS UINT64 INITIAL 0\nWITNESS Secret AS VECTOR<UINT64, 2>", "vector witness");
    ("ARGUMENT Values AS VECTOR<UINT64, 2>",
     "ARGUMENT Other AS VECTOR<UINT64, 2>", "inconsistent vector declaration name");
    ("VALIDATOR SetFirst", "VALIDATOR RETURN", "non-identifier validator name");
  ] in
  ignore checked;
  List.iter (fun (before, after, label) ->
    let malformed = replace_once source before after in
    match Cabol_adabasic.Midnight_bounded_vector.check_source ~filename:path ~source:malformed with
    | Error _ -> ()
    | Ok _ -> fail ("AdaBasic admitted " ^ label)) cases;
  (match Cabol_adabasic.Midnight_bounded_vector.check_source ~filename:path
    ~source:(source ^ "\nTRAILING-TOKEN\n") with
   | Error _ -> ()
   | Ok _ -> fail "AdaBasic admitted tokens after END CONTRACT")

let test_pascard_bounded_vector_source () =
  let path = "test/midnight_family/vector_boundary/bounded_vector_working_return.pas" in
  let source = read_file path in
  let checked = match Cabol_pascard.Midnight_bounded_vector.check_source ~filename:path ~source with
    | Ok checked -> checked
    | Error diagnostics -> fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.message) diagnostics)) in
  check (Cabol_pascard.Midnight_bounded_vector.claims_source ~filename:path ~source)
    "PasCard bounded vector source was not selected";
  check (not (Cabol_pascard.Midnight_bounded_vector.claims_source ~filename:path
    ~source:"// Vector<Uint64, 2> is only a comment\nprogram Ordinary; EndProgram."))
    "PasCard bounded-vector source selection matched a comment";
  ignore checked;
  let cases = [
    ("Vector<Uint64, 2>", "Vector<Uint64, 3>", "wrong vector length");
    ("values[1]", "values[0]", "out-of-range static index");
    ("values[1]", "values[position]", "dynamic index");
    ("Vector<Uint64, 2>", "Vector<Bytes32, 2>", "wrong vector element type");
    ("return values[1]", "return values[3]", "out-of-range direct return");
    ("return values[1]", "return values[2]", "mismatched direct return index");
    ("return counter", "return values", "vector-valued result");
    ("ledger counter: Uint64 := 0;", "ledger counter: Vector<Uint64, 2> := 0;", "vector ledger storage");
    ("ledger counter: Uint64 := 0;",
     "ledger counter: Uint64 := 0;\nwitness secret: Vector<Uint64, 2>;", "vector witness");
    ("params values: Vector<Uint64, 2>;", "params other: Vector<Uint64, 2>;",
     "inconsistent vector declaration name");
    ("Vector<Uint64, 2>", "Bogus<Uint64, 2>", "wrong vector type constructor");
    ("ledger counter: Uint64 := 0;", "ledger counter: Uint64<Uint64, 2> := 0;",
     "generic scalar ledger type");
  ] in
  List.iter (fun (before, after, label) ->
    let malformed = replace_once source before after in
    match Cabol_pascard.Midnight_bounded_vector.check_source ~filename:path ~source:malformed with
    | Error _ -> ()
    | Ok _ -> fail ("PasCard admitted " ^ label)) cases;
  let missing_param_for_write = replace_once source
    "params values: Vector<Uint64, 2>;" "params;" in
  (match Cabol_pascard.Midnight_bounded_vector.check_source ~filename:path ~source:missing_param_for_write with
   | Error _ -> ()
   | Ok _ -> fail "PasCard admitted vector write without a parameter in that circuit");
  let param_dropped_by_readonly = replace_once source
    "circuit readCounter;\nparams;"
    "circuit readCounter;\nparams values: Vector<Uint64, 2>;" in
  (match Cabol_pascard.Midnight_bounded_vector.check_source ~filename:path ~source:param_dropped_by_readonly with
   | Error _ -> ()
   | Ok _ -> fail "PasCard silently dropped a vector parameter from a read-only circuit");
  (match Cabol_pascard.Midnight_bounded_vector.check_source ~filename:path
    ~source:(source ^ " TRAILING-TOKEN") with
   | Error _ -> ()
   | Ok _ -> fail "PasCard admitted tokens after EndProgram")

let assert_v3_ir label ir =
  let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major:3 ir in
  let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
  check (rows <> []) (label ^ ": v3 circuits");
  let candidates = List.filter_map (fun row ->
    member "officialIrSourceJsonCandidate" row) rows in
  check (candidates <> []) (label ^ ": v3 candidates");
  List.iter (fun candidate ->
    (match member "version" candidate with
     | Some (`Assoc fields) ->
         check (List.assoc_opt "major" fields = Some (`Int 3)) (label ^ ": v3 major");
         check (List.assoc_opt "minor" fields = Some (`Int 0)) (label ^ ": v3 minor")
     | _ -> fail (label ^ ": v3 version envelope"))) candidates;
  let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files
      ~ir_major:3 ir in
  check (files <> []) (label ^ ": v3 candidate files");
  List.iter (fun (name, path, content) ->
    let suffix = ".ir-source-v3.zkir" in
    let n = String.length path and m = String.length suffix in
    check (n >= m && String.sub path (n - m) m = suffix)
      (label ^ ": v3 path " ^ path);
    let candidate_json = try Yojson.Safe.from_string content with _ ->
      fail (label ^ ": v3 candidate is not JSON: " ^ name) in
    (match member "version" candidate_json with
     | Some (`Assoc fields) ->
         check (List.assoc_opt "major" fields = Some (`Int 3))
           (label ^ ": v3 candidate major " ^ name);
         check (List.assoc_opt "minor" fields = Some (`Int 0))
           (label ^ ": v3 candidate minor " ^ name)
     | _ -> fail (label ^ ": v3 candidate version " ^ name));
    match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
    | Ok bytes ->
        let header = "midnight:ir-source[v3-generic]:" in
        check (String.length bytes >= String.length header &&
          String.sub bytes 0 (String.length header) = header)
          (label ^ ": bzkir header " ^ name)
    | Error error ->
        fail (label ^ ": bzkir serialize " ^ name ^ ": " ^
          error.Cabol_midnight.Zkir_binary_emit.code ^ ":" ^ error.detail))
    files

let prepare_bounded_v3 label checked =
  match Cabol_midnight.Product_service.prepare_bounded_vector ~ir_major:3 checked with
  | Ok prepared ->
      let report = Cabol_midnight.Product_service.source_check_json prepared in
      check (member "sourceChecked" report = Some (`Bool true))
        (label ^ ": sourceChecked");
      assert_v3_ir label (Cabol_midnight.Product_service.ir prepared)
  | Error diagnostics ->
      fail (label ^ ": v3 bounded-vector preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics))

let test_zkir_v3_bounded_vector_all_languages () =
  (* CABOL: the reference contract has no Bounded_vector checker; its real
     pipeline is parse/lower, so v3 is asserted on the lowered IR directly. *)
  let cabol_path = "test/midnight_family/vector_boundary/bounded_vector_working_return.cabol" in
  let cabol_source = read_file cabol_path in
  let cabol_program = match Cabol_parser.Parse.parse_string ~filename:cabol_path cabol_source with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  assert_v3_ir "cabol" (Cabol_midnight.Midnight_ir.lower_program cabol_program);
  let abas_path = "test/midnight_family/vector_boundary/bounded_vector_working_return.abas" in
  let abas_checked =
    match Cabol_adabasic.Midnight_bounded_vector.check_source
        ~filename:abas_path ~source:(read_file abas_path) with
    | Ok checked -> checked
    | Error diagnostics -> fail ("abas v3 admission failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  prepare_bounded_v3 "abas" abas_checked;
  let pas_path = "test/midnight_family/vector_boundary/bounded_vector_working_return.pas" in
  let pas_checked =
    match Cabol_pascard.Midnight_bounded_vector.check_source
        ~filename:pas_path ~source:(read_file pas_path) with
    | Ok checked -> checked
    | Error diagnostics -> fail ("pas v3 admission failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.message) diagnostics)) in
  prepare_bounded_v3 "pas" pas_checked;
  let karda_path = "test/midnight_family/vector_boundary/bounded_vector_working_return.karda" in
  let karda_checked =
    match Cabol_karda.Midnight_vector_check.check_source
        ~filename:karda_path ~source:(read_file karda_path) with
    | Ok checked -> checked
    | Error diagnostics -> fail ("karda v3 admission failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)) in
  prepare_bounded_v3 "karda" karda_checked;
  let clog_path = "test/midnight_family/vector_boundary/bounded_vector_working_return.clog" in
  let clog_checked =
    match Cabol_cardalog.Midnight_vector_check.check_source
        ~filename:clog_path ~source:(read_file clog_path) with
    | Ok checked -> checked
    | Error diagnostics -> fail ("clog v3 admission failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)) in
  prepare_bounded_v3 "clog" clog_checked

let () =
  test_fixed_vector_input_to_scalar_ledger ();
  test_shared_frontend_vector_lowering ();
  test_adabasic_bounded_vector_source ();
  test_pascard_bounded_vector_source ();
  test_zkir_v3_bounded_vector_all_languages ()
