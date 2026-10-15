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
let test_fixed_vector_input_to_scalar_ledger () =
  let source = read_file source_path in
  let prepared = match prepare_source source with
    | Ok prepared -> prepared
    | Error errors -> fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors)) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
  let abi = Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared) in
  let declaration = member "declarationAbi" abi |> required "ABI declaration block is missing" in
  let entry = member "entries" declaration |> Option.fold ~none:[] ~some:list |> List.hd in
  let public_arg = member "publicArgs" entry |> Option.fold ~none:[] ~some:list |> List.hd in
  check (member "occursCount" public_arg = Some (`Int 2))
    "ABI public input omitted the fixed vector length";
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
  let write_value = List.find_opt (fun row -> member "into" row = Some write_wire) body
    |> required "ledger write value wire has no producer" in
  let write_expr = member "expr" write_value |> required "ledger write value expression is missing" in
  check (member "wire" write_expr = member "targetWire" assign)
    "ledger write is not bound to the working local selected from the vector";
  let return = List.find_opt (fun row -> member "step" row = Some (`String "return")) body
    |> required "working-local return was not emitted" in
  check (member "wire" return = Some write_wire) "return is not bound to the value written to the ledger";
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
  check (List.mem "read_counter" ready) "scalar ledger readback entry was rejected by native source checks";
  let first_index = "MOVE VALUES(1) TO SELECTED." in
  let out_of_range = replace_once source first_index "MOVE VALUES(3) TO SELECTED." in
  (match prepare_source out_of_range with
   | Error _ -> ()
   | Ok _ -> fail "statically out-of-range vector index was admitted");
  let dynamic_index = replace_once source first_index "MOVE VALUES(SELECTED) TO SELECTED." in
  (match prepare_source dynamic_index with
   | Error _ -> ()
   | Ok _ -> fail "dynamic vector index was admitted")

let () = test_fixed_vector_input_to_scalar_ledger ()
