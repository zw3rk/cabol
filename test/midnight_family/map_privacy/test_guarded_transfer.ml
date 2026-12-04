let fail message = failwith message
let check condition message = if not condition then fail message
let member key = function `Assoc fields -> List.assoc_opt key fields | _ -> None
let list = function `List values -> values | _ -> []
let string = function `String value -> value | _ -> ""

let check_fixture fixture entry_name capability_id expected_if_count =
  let program = match Cabol_parser.Parse.parse_and_validate_file fixture with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  check (Cabol_validation.Type_checker.check_program program = [])
    (fixture ^ " failed CABOL type checking");
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  check (not (List.exists (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
    d.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics))
    (fixture ^ " failed Midnight lowering");
  let checked = match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
    | Cabol_midnight.Cabol_map_privacy_adapter.Checked checked -> checked
    | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors ->
        fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Map_privacy_input.code
          ^ ":" ^ d.message) errors))
    | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
        fail (fixture ^ " fell outside guarded transfer composition") in
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  let prepared = match Cabol_midnight.Product_service.prepare_map_privacy checked with
    | Ok prepared -> prepared
    | Error errors -> fail (String.concat "; " (List.map (fun d ->
        d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors)) in
  let capability = Cabol_midnight.Product_service.map_capability prepared
    |> Option.value ~default:`Null in
  check (member "id" capability = Some (`String capability_id))
    (fixture ^ " produced the wrong guarded transfer capability");
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared) in
  let circuits = member "circuits" exec |> Option.fold ~none:[] ~some:list in
  let circuit = List.find (fun row ->
    member "compactName" row = Some (`String entry_name)) circuits in
  let body = member "body" circuit |> Option.fold ~none:[] ~some:list in
  let steps = List.map (fun row -> member "step" row |> Option.fold ~none:"" ~some:string) body in
  let positions step = List.mapi (fun index current -> index, current) steps
    |> List.filter_map (fun (index, current) -> if current = step then Some index else None) in
  let first step = match positions step with index :: _ -> index | [] -> fail (entry_name ^ " lacks " ^ step) in
  let reads = positions "query-map-read" and writes = positions "query-map-insert" in
  check (List.length (positions "witness") = 1) "guarded transfer needs one enrolled witness";
  check (List.length (positions "if") = expected_if_count) "guarded transfer rejection order changed";
  check (first "witness" < first "if" && first "if" < first "query-map-read")
    "ownership hash guard must precede every map access";
  check (List.length reads = 3 && List.length writes = 2)
    "atomic transfer must contain two preflight reads, two writes and one target read";
  let first_write = List.hd writes in
  check (List.for_all (fun index -> index < first_write)
    (List.filter (fun index -> index <> List.hd (List.rev reads)) reads))
    "both old values must be read before either transfer write";
  let arithmetic = List.mapi (fun index row -> index, member "expr" row) body
    |> List.filter_map (fun (index, expression) -> match expression with
       | Some (`Assoc fields) ->
           (match List.assoc_opt "operatorKind" fields with
            | Some (`String ("add" | "subtract")) -> Some index
            | _ -> None)
       | _ -> None) in
  check (List.length arithmetic = 2 && List.for_all (fun index -> index < first_write) arithmetic)
    "both checked transfer arithmetic results must precede either write";
  check (List.hd (List.rev reads) > List.hd (List.rev writes))
    "target result must be read after both ordered writes";
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      (Cabol_midnight.Product_service.ir prepared) in
  let native_circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  let native_entry = List.find (fun row ->
    member "compactName" row = Some (`String entry_name)) native_circuits in
  check (member "officialIrSourceJsonCandidateBlockers" native_entry = Some (`List []))
    "guarded atomic transfer must have a complete native source candidate";
  check (member "officialZkir" native = Some (`Bool false))
    "unvalidated guarded transfer candidate was promoted to official ZKIR"

let () =
  check_fixture "test/midnight_family/fixtures/map_private_transfer.cabol"
    "transfer" "c7-map-guarded-transfer-bytes32-uint64-v1" 2;
  check_fixture "test/midnight_family/fixtures/map_private_cross_cell_transfer.cabol"
    "move_to_reserve" "c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1" 1
