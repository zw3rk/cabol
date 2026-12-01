let fail message = failwith message
let check condition message = if not condition then fail message
let fixture = "test/midnight_family/fixtures/map_transfer.cabol"
let member key = function `Assoc fields -> List.assoc_opt key fields | _ -> None
let list = function `List xs -> xs | _ -> []
let string = function `String s -> s | _ -> ""

let () =
  let program = match Cabol_parser.Parse.parse_and_validate_file fixture with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  let issues = Cabol_validation.Type_checker.check_program program in
  check (issues = []) "authentic transfer fixture failed CABOL type checking";
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  check (not (List.exists (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
    d.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics))
    "authentic transfer fixture failed Midnight lowering";
  let swapped_program = match Cabol_parser.Parse.parse_and_validate_file
      "test/midnight_family/fixtures/map_transfer_swapped_keys.cabol" with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  check (Cabol_validation.Type_checker.check_program swapped_program = [])
    "swapped-key transfer mutation failed CABOL type checking";
  let swapped_ir = Cabol_midnight.Midnight_ir.lower_program swapped_program in
  check (match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 swapped_ir with
    | Cabol_midnight.Cabol_map_adapter.Checked _ -> false
    | Cabol_midnight.Cabol_map_adapter.Invalid _
    | Cabol_midnight.Cabol_map_adapter.Outside_subset -> true)
    "source swap was incorrectly normalized to the guard's source/target keys";
  let checked = match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
    | Cabol_midnight.Cabol_map_adapter.Checked checked -> checked
    | Cabol_midnight.Cabol_map_adapter.Invalid errors ->
        fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Map_input.code
          ^ ":" ^ d.message) errors))
    | Cabol_midnight.Cabol_map_adapter.Outside_subset ->
        fail "authentic transfer fixture fell outside checked map input" in
  let contract = Cabol_midnight.Map_input.contract checked in
  let transfer = List.find (fun (e : Cabol_midnight.Map_input.entry) ->
    String.uppercase_ascii e.name = "TRANSFER") contract.entries in
  (match transfer.effects with
   | [Cabol_midnight.Map_input.Transfer_disclosed { same_key_rejection; _ };
      Cabol_midnight.Map_input.Return_uint64 _] ->
       check (same_key_rejection.code = "MAP-XFER-001") "source rejection code was lost";
       check (same_key_rejection.message = "SOURCE AND TARGET MUST DIFFER")
         "source equal-key rejection was lost"
   | _ -> fail "transfer did not lower to one checked atomic input statement");
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  let prepared = match Cabol_midnight.Product_service.prepare_map checked with
    | Ok prepared -> prepared
    | Error errors -> fail (String.concat "; " (List.map (fun d ->
        d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors)) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared) in
  let circuits = member "circuits" exec |> Option.fold ~none:[] ~some:list in
  let circuit = List.find (fun c -> member "compactName" c = Some (`String "transfer")) circuits in
  let body = member "body" circuit |> Option.fold ~none:[] ~some:list in
  let steps = List.map (fun row -> member "step" row |> Option.fold ~none:"" ~some:string) body in
  let index step =
    let rec find i = function
      | [] -> fail ("transfer lacks exec step " ^ step)
      | current :: rest -> if current = step then i else find (i + 1) rest in
    find 0 steps in
  let first_write = index "query-map-insert" in
  let reads = List.mapi (fun i step -> i, step) steps
    |> List.filter_map (fun (i, step) -> if step = "query-map-read" then Some i else None) in
  check (List.length reads = 3) "transfer must read both old keys and the target result";
  check (List.for_all (fun read -> read < first_write) (List.filter (fun r -> r <> List.hd (List.rev reads)) reads))
    "both preflight map reads must precede the first write";
  let last_binary = List.fold_left max (-1)
    (List.mapi (fun i row -> i, member "expr" row) body
     |> List.filter_map (fun (i, expr) -> match expr with
        | Some (`Assoc fields) when List.mem_assoc "operatorKind" fields -> Some i
        | _ -> None)) in
  check (last_binary < first_write) "both checked arithmetic results must precede writes";
  let writes = List.mapi (fun i step -> i, step) steps
    |> List.filter_map (fun (i, step) -> if step = "query-map-insert" then Some i else None) in
  check (List.length writes = 2) "transfer must emit exactly two ordered writes";
  check (List.hd (List.rev reads) > List.hd (List.rev writes))
    "fresh target result read must follow both writes";
  let capability = Cabol_midnight.Product_service.map_capability prepared
    |> Option.value ~default:`Null in
  check (member "id" capability = Some (`String "c4-map-transfer-bytes32-uint64-v1"))
    "C4 capability was not retained by public product preparation";
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      (Cabol_midnight.Product_service.ir prepared) in
  let native_circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  let native_transfer = List.find (fun c -> member "compactName" c = Some (`String "transfer")) native_circuits in
  check (member "officialIrSourceJsonCandidateBlockers" native_transfer = Some (`List []))
    "atomic transfer lacks a complete direct-zkir source candidate";
  check (member "officialZkir" native = Some (`Bool false))
    "unvalidated transfer candidate was incorrectly promoted to official ZKIR"
