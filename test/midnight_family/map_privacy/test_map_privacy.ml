let fail message = failwith message
let check condition message = if not condition then fail message

let fixture = "test/midnight_family/fixtures/map_private_accounting.cabol"

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let string = function `String s -> s | _ -> ""

let test_source_route () =
  let program = match Cabol_parser.Parse.parse_and_validate_file fixture with
    | Ok program -> program
    | Error error -> fail (Cabol_parser.Parse.format_error error) in
  let issues = Cabol_validation.Type_checker.check_program program in
  check (issues = []) "authentic private map fixture failed CABOL type checking";
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  check (not (List.exists (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
    d.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics))
    "authentic private map fixture failed Midnight lowering";
  let checked = match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
    | Cabol_midnight.Cabol_map_privacy_adapter.Checked checked -> checked
    | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors ->
        fail (String.concat "; " (List.map (fun d -> d.Cabol_midnight.Map_privacy_input.code
          ^ ":" ^ d.message) errors))
    | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
        fail "authentic private map fixture fell outside typed composition route" in
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  let prepared = match Cabol_midnight.Product_service.prepare_map_privacy checked with
    | Ok prepared -> prepared
    | Error errors -> fail (String.concat "; " (List.map (fun d ->
        d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors)) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared) in
  let circuits = member "circuits" exec |> Option.fold ~none:[] ~some:list in
  let debit = List.find (fun c -> member "sourceName" c = Some (`String "DEBIT")) circuits in
  let body = member "body" debit |> Option.fold ~none:[] ~some:list in
  let steps = List.map (fun row -> member "step" row |> Option.fold ~none:"" ~some:string) body in
  let position step =
    let rec find i = function
      | [] -> fail ("DEBIT lacks exec step " ^ step)
      | current :: rest -> if current = step then i else find (i + 1) rest in
    find 0 steps in
  check (position "witness" < position "eval") "witness/hash guard was not emitted first";
  check (position "if" < position "query-map-read") "key mismatch guard does not precede map access";
  check (position "query-map-read" < position "query-map-insert") "old map read does not precede update";
  check (position "query-map-insert" < List.length steps - 1) "map update lacks a trailing result read";
  check (List.length (List.filter ((=) "query-map-read") steps) = 2)
    "DEBIT must use separate old-state and post-update reads";
  let abi = Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared) in
  let provenance = member "frontendProvenance" abi |> Option.value ~default:`Null in
  check (member "format" provenance = Some (`String "cabol-midnight-map-privacy-input-v1"))
    "composite typed provenance was not attached to public product output";
  let capability = Cabol_midnight.Product_service.map_capability prepared
    |> Option.value ~default:`Null in
  check (member "id" capability = Some (`String "c3-map-guarded-rmw-bytes32-uint64-v1"))
    "C3 capability was not retained by the public product route";
  let native = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0
      (Cabol_midnight.Product_service.ir prepared) in
  let native_circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
  let native_debit = List.find (fun c -> member "compactName" c = Some (`String "debit")) native_circuits in
  check (member "officialIrSourceJsonCandidateBlockers" native_debit = Some (`List []))
    "guarded DEBIT lacks a complete direct-zkir source candidate";
  check (member "officialZkir" native = Some (`Bool false))
    "an unvalidated source candidate was incorrectly promoted to official ZKIR"

let () = test_source_route ()
