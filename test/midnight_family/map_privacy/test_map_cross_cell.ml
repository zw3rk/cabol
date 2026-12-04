let fail message = failwith message
let check condition message = if not condition then fail message
let fixture = "test/midnight_family/fixtures/map_cross_cell_transfer.cabol"
let member key = function `Assoc fields -> List.assoc_opt key fields | _ -> None
let list = function `List xs -> xs | _ -> []
let string = function `String s -> s | _ -> ""

let () =
  let program = match Cabol_parser.Parse.parse_and_validate_file fixture with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  check (Cabol_validation.Type_checker.check_program program = [])
    "authentic cross-cell fixture failed CABOL type checking";
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  check (not (List.exists (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
    d.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics))
    "authentic cross-cell fixture failed Midnight lowering";
  let checked = match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
    | Cabol_midnight.Cabol_map_adapter.Checked checked -> checked
    | Cabol_midnight.Cabol_map_adapter.Invalid errors ->
        fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Map_input.code
          ^ ":" ^ d.message) errors))
    | Cabol_midnight.Cabol_map_adapter.Outside_subset ->
        fail "authentic cross-cell fixture fell outside checked map input" in
  let contract = Cabol_midnight.Map_input.contract checked in
  check (List.length contract.additional_maps = 1)
    "checked cross-cell contract must retain exactly one additional ledger cell";
  let transfer = List.find (fun (e : Cabol_midnight.Map_input.entry) ->
    String.uppercase_ascii e.name = "MOVE-TO-RESERVE") contract.entries in
  (match transfer.effects with
   | [Cabol_midnight.Map_input.Cross_cell_transfer_disclosed { source_map; target_map; _ };
      Cabol_midnight.Map_input.Return_uint64 _] ->
       check (source_map = contract.map && target_map = List.hd contract.additional_maps)
         "cross-cell transfer did not preserve ordered source/target map identities"
   | _ -> fail "transfer did not lower to checked cross-cell input statement");
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  let prepared = match Cabol_midnight.Product_service.prepare_map checked with
    | Ok prepared -> prepared
    | Error errors -> fail (String.concat "; " (List.map (fun d ->
        d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors)) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared) in
  let circuits = member "circuits" exec |> Option.fold ~none:[] ~some:list in
  let circuit = List.find (fun c ->
    member "compactName" c = Some (`String "move_to_reserve")) circuits in
  let body = member "body" circuit |> Option.fold ~none:[] ~some:list in
  let steps = List.map (fun row ->
    member "step" row |> Option.fold ~none:"" ~some:string) body in
  let positions step = List.mapi (fun i current -> i, current) steps
    |> List.filter_map (fun (i, current) -> if current = step then Some i else None) in
  let reads = positions "query-map-read" and writes = positions "query-map-insert" in
  check (List.length reads = 3) "cross-cell transfer must have two preflight reads and one result read";
  check (List.length writes = 2) "cross-cell transfer must have exactly two writes";
  let first_write = List.hd writes in
  check (List.for_all (fun i -> i < first_write) (List.filter ((>) (List.hd (List.rev reads))) reads))
    "both old map reads must precede the first write";
  let arithmetic = List.mapi (fun i row -> i, member "expr" row) body
    |> List.filter_map (fun (i, expr) -> match expr with
       | Some (`Assoc fields) when List.mem_assoc "operatorKind" fields -> Some i
       | _ -> None) in
  check (List.length arithmetic = 2 && List.for_all ((>) first_write) arithmetic)
    "both checked arithmetic outputs must precede the first write";
  check (List.hd (List.rev reads) > List.hd (List.rev writes))
    "fresh target read must follow both writes";
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      (Cabol_midnight.Product_service.ir prepared) in
  let native_circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  let native_transfer = List.find (fun c ->
    member "compactName" c = Some (`String "move_to_reserve")) native_circuits in
  check (member "officialIrSourceJsonCandidateBlockers" native_transfer = Some (`List []))
    "cross-cell transfer has an unbound native map source/value candidate";
  check (member "officialZkir" native = Some (`Bool false))
    "unvalidated cross-cell candidate was incorrectly promoted to official ZKIR"
