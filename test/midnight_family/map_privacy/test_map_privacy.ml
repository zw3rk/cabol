let fail message = failwith message
let check condition message = if not condition then fail message

let fixture = "test/midnight_family/fixtures/map_private_accounting.cabol"

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let string = function `String s -> s | _ -> ""

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error error -> fail (Cabol_parser.Parse.format_error error)

let lower_source ~filename source =
  let program = parse_source ~filename source in
  let issues = Cabol_validation.Type_checker.check_program program in
  check (issues = []) (filename ^ " failed CABOL type checking");
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  check (not (List.exists (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
    d.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics))
    (filename ^ " failed Midnight lowering");
  ir

let guard_prelude = {|
    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.
    IF DERIVED-KEY NOT EQUAL ACCOUNT-KEY
        REJECT-TRANSACTION
            BECAUSE "NOT THE ACCOUNT OWNER"
            CODE "MAP-AUTH-001"
    END-IF.|}

let field_storage = {|
DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
WITNESS-STORAGE SECTION.
01  SECRET-KEY             OCTET-VECTOR LENGTH 32.
01  DERIVED-KEY            OCTET-VECTOR LENGTH 32.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY        OCTET-VECTOR LENGTH 32.
    05  PAYLOAD USAGE DATA.
|}

let guarded_insert_present_read = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-FIELD-INSERT-READ.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
|} ^ field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INSERT-READ USING ACCOUNT-KEY PAYLOAD.
|} ^ guard_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-INSERT-READ.
|}

let guarded_insert_unit = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-FIELD-INSERT-UNIT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
|} ^ field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-STORE USING ACCOUNT-KEY PAYLOAD.
|} ^ guard_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT GUARDED-FIELD-INSERT-UNIT.
|}

let guarded_present_read = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-FIELD-PRESENT-READ.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
WITNESS-STORAGE SECTION.
01  SECRET-KEY             OCTET-VECTOR LENGTH 32.
01  DERIVED-KEY            OCTET-VECTOR LENGTH 32.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY        OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-READ USING ACCOUNT-KEY.
|} ^ guard_prelude ^ {|
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-PRESENT-READ.
|}

let guarded_multi = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-FIELD-MULTI.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
|} ^ field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INSERT-READ USING ACCOUNT-KEY PAYLOAD.
|} ^ guard_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
ENTRY-POINT STORE-REGISTRY USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK.
ENTRY-POINT READ-REGISTRY USING ACCOUNT-KEY.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT GUARDED-FIELD-MULTI.
|}

(* Guarded plain disclosed insert/read on Map<Bytes<32>, Uint<64>>: the C1
   shape without Adjust/Transfer/Cross-cell must keep refusing composition. *)
let uint64_guarded_plain_insert = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-UINT-PLAIN.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".
LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.
WITNESS-STORAGE SECTION.
01  SECRET-KEY             OCTET-VECTOR LENGTH 32.
01  DERIVED-KEY            OCTET-VECTOR LENGTH 32.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY        OCTET-VECTOR LENGTH 32.
    05  AMOUNT              PIC 9.
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-INIT USING ACCOUNT-KEY AMOUNT.
|} ^ guard_prelude ^ {|
    MOVE AMOUNT TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).
END CONTRACT GUARDED-UINT-PLAIN.
|}

let replace_once ~before ~after source =
  let before_length = String.length before in
  let source_length = String.length source in
  let rec find index =
    if index + before_length > source_length then None
    else if String.sub source index before_length = before then Some index
    else find (index + 1) in
  match find 0 with
  | None -> fail "fixture text not found for wrong-domain mutation"
  | Some index ->
      String.sub source 0 index ^ after
      ^ String.sub source (index + before_length)
          (source_length - index - before_length)

let field_wrong_domain =
  replace_once ~before:"\"bboard:pk:\"" ~after:"\"xboard:pk:\""
    guarded_insert_present_read

let field_reversed_insert_unit = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GUARDED-FIELD-REVERSED.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
|} ^ field_storage ^ {|
PROCEDURE DIVISION.
ENTRY-POINT GUARDED-STORE USING PAYLOAD ACCOUNT-KEY.
|} ^ guard_prelude ^ {|
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.
END CONTRACT GUARDED-FIELD-REVERSED.
|}

let adapter_checked label ir =
  match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
  | Cabol_midnight.Cabol_map_privacy_adapter.Checked checked -> checked
  | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors ->
      fail (label ^ " unexpectedly invalid: "
        ^ String.concat "; " (List.map (fun d -> d.Cabol_midnight.Map_privacy_input.code
          ^ ":" ^ d.message) errors))
  | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
      fail (label ^ " fell outside typed composition route")

let adapter_invalid_codes label ir =
  match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
  | Cabol_midnight.Cabol_map_privacy_adapter.Invalid errors ->
      List.map (fun d -> d.Cabol_midnight.Map_privacy_input.code) errors
  | Cabol_midnight.Cabol_map_privacy_adapter.Checked _ ->
      fail (label ^ " was admitted but must refuse")
  | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset ->
      fail (label ^ " fell outside the subset but must fail closed as Invalid")

let adapter_not_checked label ir =
  match Cabol_midnight.Cabol_map_privacy_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
  | Cabol_midnight.Cabol_map_privacy_adapter.Checked _ ->
      fail (label ^ " was admitted but must refuse")
  | Cabol_midnight.Cabol_map_privacy_adapter.Invalid _
  | Cabol_midnight.Cabol_map_privacy_adapter.Outside_subset -> ()

let prepare_map_privacy label checked =
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  match Cabol_midnight.Product_service.prepare_map_privacy checked with
  | Ok prepared -> prepared
  | Error errors -> fail (label ^ " refused by product route: "
      ^ String.concat "; " (List.map (fun d ->
          d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) errors))

let assert_capability label prepared expected_id expected_shapes =
  let capability = Cabol_midnight.Product_service.map_capability prepared
    |> Option.value ~default:`Null in
  check (member "id" capability = Some (`String expected_id))
    (label ^ " produced the wrong map capability");
  check (member "cell" capability = Some (`Int 0))
    (label ^ " capability cell is not 0");
  check (member "keyWidth" capability = Some (`Int 32))
    (label ^ " capability keyWidth is not 32");
  check (member "valueWidth" capability = Some (`Int 32))
    (label ^ " capability valueWidth is not 32");
  let rows = member "circuits" capability |> Option.fold ~none:[] ~some:list in
  let shapes = List.map (fun r -> member "queryShape" r
    |> Option.fold ~none:"" ~some:string) rows in
  check (shapes = expected_shapes)
    (label ^ " produced queryShapes [" ^ String.concat "," shapes ^ "]")

let assert_native_ready label prepared =
  List.iter (fun ir_major ->
    let native = Cabol_midnight.Direct_zkir_emit.official_text_json
        ~ir_minor:0 ~ir_major (Cabol_midnight.Product_service.ir prepared) in
    let circuits = member "circuits" native |> Option.fold ~none:[] ~some:list in
    check (circuits <> []) (label ^ " emitted no native circuits");
    List.iter (fun circuit ->
      let name = member "compactName" circuit |> Option.fold ~none:"?" ~some:string in
      check (member "officialIrSourceJsonCandidateBlockers" circuit = Some (`List []))
        (label ^ " circuit " ^ name ^ " lacks a complete direct-zkir source candidate")) circuits;
    check (member "officialZkir" native = Some (`Bool false))
      (label ^ " unvalidated candidate was promoted to official ZKIR"))
    [2; 3]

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

let compact expected =
  Cabol_midnight.Midnight_ir.compact_name_of_identifier expected

let test_guarded_field_positive () =
  let check_shape label source entry_name expected_shapes =
    let ir = lower_source ~filename:(label ^ ".cabol") source in
    let checked = adapter_checked label ir in
    let protected = Cabol_midnight.Map_privacy_input.protected_map_entry_names checked in
    check (protected = [compact entry_name])
      (label ^ " protected unexpected entries [" ^ String.concat "," protected ^ "]");
    let prepared = prepare_map_privacy label checked in
    assert_capability label prepared "c3-map-guarded-bytes32-field-v1" expected_shapes;
    assert_native_ready label prepared in
  check_shape "guarded-insert-present-read" guarded_insert_present_read
    "GUARDED-INSERT-READ" ["guarded-insert-present-read"];
  check_shape "guarded-insert-unit" guarded_insert_unit
    "GUARDED-STORE" ["guarded-insert-unit"];
  check_shape "guarded-present-read" guarded_present_read
    "GUARDED-READ" ["guarded-present-read"];
  let ir = lower_source ~filename:"guarded-multi.cabol" guarded_multi in
  let checked = adapter_checked "guarded-multi" ir in
  let protected = Cabol_midnight.Map_privacy_input.protected_map_entry_names checked in
  check (protected = [compact "GUARDED-INSERT-READ"])
    "guarded-multi protected unexpected entries";
  let prepared = prepare_map_privacy "guarded-multi" checked in
  assert_capability "guarded-multi" prepared "c3-map-guarded-bytes32-field-v1"
    ["guarded-insert-present-read"; "insert-unit"; "present-read"];
  assert_native_ready "guarded-multi" prepared

let test_guarded_field_negative () =
  (* Plain disclosed insert/read on Map<Bytes<32>, Uint<64>> with a witness
     guard must keep failing composition with MIDNIGHT-COMPOSITION-MAP-ENTRY. *)
  let ir = lower_source ~filename:"uint64-guarded-plain.cabol" uint64_guarded_plain_insert in
  let codes = adapter_invalid_codes "uint64-guarded-plain" ir in
  check (List.mem "MIDNIGHT-COMPOSITION-MAP-ENTRY" codes)
    "unguarded-shape Uint64 insert kept no MAP-ENTRY rejection";
  (* Wrong domain constant refuses. *)
  let ir = lower_source ~filename:"field-wrong-domain.cabol" field_wrong_domain in
  let codes = adapter_invalid_codes "field-wrong-domain" ir in
  check (codes <> [])
    "wrong-domain guard admitted without diagnostics";
  (* Guarded insert-unit with the Field value first refuses: publicInputs[0]
     must always be the guarded key. *)
  let ir = lower_source ~filename:"field-reversed.cabol" field_reversed_insert_unit in
  adapter_not_checked "field-reversed-insert-unit" ir

let () =
  test_source_route ();
  test_guarded_field_positive ();
  test_guarded_field_negative ();
  print_endline "Map privacy: C3 Uint64 route, guarded Field C1 shapes, multi-entry and negative controls passed"
