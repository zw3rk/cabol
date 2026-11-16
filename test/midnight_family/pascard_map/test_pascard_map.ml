(* PasCard public map source admission: one initially empty
   Map<Bytes32, Uint64> cell, a disclosed same-key insert/read entry and
   a read-only entry, each returning the exact Uint64 read. Mirrors the
   Boolean/privacy syntax-test style: plain asserts over real
   parse/check plus the public shared prepare_map route (actual ABI,
   exec and native eligibility), never source-text guards. *)

let fail message = failwith message
let assert_true condition message = if not condition then fail message

module F = Cabol_midnight_frontend.Frontend_cli
module Map = Cabol_midnight.Map_input
module MapPrivacy = Cabol_midnight.Map_privacy_input
module Privacy = Cabol_midnight.Privacy_input

let fixture = "test/midnight_family/fixtures/map_balance.pas"
let accounting_fixture = "test/midnight_family/fixtures/map_accounting.pas"
let private_accounting_fixture = "test/midnight_family/fixtures/map_private_accounting.pas"
let guarded_transfer_fixture = "test/midnight_family/fixtures/map_private_transfer.pas"
let guarded_cross_transfer_fixture = "test/midnight_family/fixtures/map_private_cross_cell_transfer.pas"

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let base_source = read_file fixture
let accounting_source = read_file accounting_fixture
let private_accounting_source = read_file private_accounting_fixture
let guarded_transfer_source = read_file guarded_transfer_fixture
let guarded_cross_transfer_source = read_file guarded_cross_transfer_fixture

let replace_once text old replacement =
  let old_length = String.length old in
  let rec find index =
    if index + old_length > String.length text then None
    else if String.sub text index old_length = old then Some index
    else find (index + 1)
  in
  match find 0 with
  | None -> fail ("fixture fragment not found: " ^ old)
  | Some index ->
      String.sub text 0 index ^ replacement
      ^ String.sub text (index + old_length) (String.length text - index - old_length)

let replace_all text old replacement =
  let old_length = String.length old in
  if old_length = 0 then fail "empty replacement pattern";
  let buffer = Buffer.create (String.length text) in
  let rec scan index =
    if index + old_length > String.length text then (
      Buffer.add_substring buffer text index (String.length text - index);
      Buffer.contents buffer)
    else if String.sub text index old_length = old then (
      Buffer.add_string buffer replacement;
      scan (index + old_length))
    else (
      Buffer.add_char buffer text.[index];
      scan (index + 1))
  in
  scan 0

let check_source_named ~filename text =
  match Cabol_pascard.Midnight_map_check.check_source ~filename ~source:text with
  | Ok checked -> checked
  | Error errors ->
      fail (String.concat "; " (List.map (fun e -> e.Cabol_midnight.Checked_input.code ^ ": " ^ e.message) errors))

let check_source text = check_source_named ~filename:"map_balance.pas" text

let check_codes text =
  match Cabol_pascard.Midnight_map_check.check_source ~filename:"map_balance.pas" ~source:text with
  | Ok _ -> fail ("invalid map source was accepted: " ^ text)
  | Error errors -> List.map (fun e -> e.Cabol_midnight.Checked_input.code) errors

let check_composition text =
  match Cabol_pascard.Midnight_map_check.check_composition_source
      ~filename:private_accounting_fixture ~source:text with
  | Ok checked -> checked
  | Error errors ->
      fail (String.concat "; " (List.map (fun e -> e.Cabol_midnight.Checked_input.code ^ ": " ^ e.message) errors))

let composition_codes text =
  match Cabol_pascard.Midnight_map_check.check_composition_source
      ~filename:private_accounting_fixture ~source:text with
  | Ok _ -> fail "invalid private map source was accepted"
  | Error errors -> List.map (fun e -> e.Cabol_midnight.Checked_input.code) errors

let test_private_map_composition () =
  let checked = check_composition private_accounting_source in
  let contract = MapPrivacy.contract checked in
  assert_true (contract.privacy.Privacy.frontend = "pascard")
    "private composition lost PasCard privacy provenance";
  let map_contract = contract.map in
  let debit = List.find (fun (entry : Cabol_midnight.Map_input.entry) -> entry.name = "debit")
      map_contract.entries in
  assert_true (List.length debit.arguments = 2) "private debit lost its key/amount ABI";
  let renamed = private_accounting_source
    |> fun text -> replace_once text "circuit debit;" "circuit withdraw;"
    |> fun text -> replace_all text "accountKey" "ownerKey"
    |> fun text -> replace_all text "secretKey" "ownerSecret"
    |> fun text -> replace_all text "derivedKey" "authorizedKey" in
  ignore (check_composition renamed);
  let duplicated_guard = replace_once private_accounting_source
      "require derivedKey = accountKey;"
      "require derivedKey = accountKey;\n  require derivedKey = accountKey;" in
  assert_true (composition_codes duplicated_guard <> []) "duplicate authorization guard was accepted";
  let late_guard = replace_once private_accounting_source
      "  require derivedKey = accountKey;\n  MidnightV1.debit"
      "  MidnightV1.debit(balances, accountKey, amount) with disclosure;\n  require derivedKey = accountKey;\n  MidnightV1.debit" in
  assert_true (composition_codes late_guard <> []) "late authorization guard was accepted";
  let init_guard = replace_once private_accounting_source
      "  MidnightV1.insert(balances, accountKey, amount) with disclosure;"
      "  secretKey := MidnightV1.getLocalWitness();\n  MidnightV1.insert(balances, accountKey, amount) with disclosure;" in
  assert_true (composition_codes init_guard <> []) "privacy prelude on initialize was accepted"

let check_spans text =
  match Cabol_pascard.Midnight_map_check.check_source ~filename:"map_balance.pas" ~source:text with
  | Ok _ -> fail "invalid map source was accepted"
  | Error errors -> List.map (fun e -> e.Cabol_midnight.Checked_input.span) errors

let prepare checked =
  match Cabol_midnight.Product_service.prepare_map checked with
  | Ok prepared -> prepared
  | Error diagnostics ->
      fail ("public map preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics))

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let str = function `String s -> s | _ -> ""
let circuits exec = member "circuits" exec |> Option.fold ~none:[] ~some:list
let body circuit = member "body" circuit |> Option.fold ~none:[] ~some:list
let step row = member "step" row |> Option.fold ~none:"" ~some:str

let test_reference_and_spans () =
  let checked = check_source base_source in
  let contract = Map.contract checked in
  assert_true (contract.frontend = "pascard") "frontend provenance changed";
  assert_true (contract.target = Map.Midnight_zkir_v1) "Midnight target changed";
  assert_true (contract.name = "BalanceLedger") "contract name was not retained";
  assert_true (contract.span.filename = "map_balance.pas" && contract.span.col_start = 0)
    "source filename or zero-based source column was not preserved";
  assert_true (List.length contract.declarations = 4) "declaration count changed";
  let ledger = List.find (fun (d : Map.declaration) -> d.storage = Map.Public_ledger) contract.declarations in
  assert_true (ledger.name = "balances" && ledger.value_type = Map.Map_bytes32_uint64)
    "ledger map declaration changed";
  assert_true (ledger.initial_value = Map.Empty_map) "absent initializer did not mean the empty map";
  assert_true (ledger.source_metadata = None) "generic frontend must not synthesize source metadata";
  assert_true (contract.map = ledger.id) "contract map binding changed";
  assert_true (List.length contract.entries = 2) "entry count changed";
  let insert = List.find (fun (e : Map.entry) -> e.name = "insertAndRead") contract.entries in
  let read = List.find (fun (e : Map.entry) -> e.name = "readBalance") contract.entries in
  assert_true (insert.result_type = Map.Uint64 && read.result_type = Map.Uint64)
    "map entries must return the exact Uint64 read";
  (match insert.effects with
  | [ Map.Insert_disclosed disclosed; Map.Return_uint64 ret ] ->
      (match disclosed.key, disclosed.value, ret.value with
      | Map.Reference (insert_key, _), Map.Reference (value_id, _),
        Map.Map_read read_back ->
          assert_true (disclosed.map = ledger.id && read_back.map = ledger.id)
            "insert/read left the declared map";
          let read_key = match read_back.key with Map.Reference (id, _) -> id | _ -> fail "read key was not a reference" in
          assert_true (insert_key = read_key)
            "insert and read keys resolve to different declaration IDs";
          assert_true (insert.arguments = [ insert_key; value_id ])
            "insert entry arguments are not its key and value IDs";
          let key_decl = List.find (fun (d : Map.declaration) -> d.id = insert_key) contract.declarations in
          let value_decl = List.find (fun (d : Map.declaration) -> d.id = value_id) contract.declarations in
          assert_true (key_decl.value_type = Map.Bytes32 && value_decl.value_type = Map.Uint64)
            "key/value type identity changed"
      | _ -> fail "insert entry keys/values are not public parameter references")
  | _ -> fail "insert entry did not retain disclosed-insert then same-key read");
  (match read.effects with
  | [ Map.Return_uint64 ret ] -> (
      match ret.value with
      | Map.Map_read read_back ->
          assert_true (read_back.map = ledger.id) "read left the declared map";
          let read_key = match read_back.key with Map.Reference (id, _) -> id | _ -> fail "read key was not a reference" in
          assert_true (read.arguments = [ read_key ]) "read entry argument is not its key ID"
      | _ -> fail "read entry value is not a map read")
  | _ -> fail "read entry did not remain a single map read")

let test_accounting_adjustments () =
  let checked = check_source_named ~filename:accounting_fixture accounting_source in
  let contract = Map.contract checked in
  assert_true (List.length contract.entries = 4) "accounting contract lost one of four entries";
  let entry name = List.find (fun (e : Map.entry) -> e.name = name) contract.entries in
  List.iter (fun (name, operation) ->
    let adjustment = entry name in
    match adjustment.effects with
    | [Map.Adjust_disclosed { operation = actual; map; key = Map.Reference (key, key_span);
                               amount = Map.Reference (amount, amount_span); span };
       Map.Return_uint64 { value = Map.Map_read { map = read_map;
         key = Map.Reference (read_key, read_span); _ }; _ }] ->
        assert_true (actual = operation) (name ^ " selected the wrong adjustment");
        assert_true (map = contract.map && read_map = contract.map)
          (name ^ " escaped the declared ledger cell");
        assert_true (key = read_key && adjustment.arguments = [key; amount])
          (name ^ " did not use its declared key/amount parameters");
        assert_true (key_span.filename = accounting_fixture && amount_span.filename = accounting_fixture
          && span.filename = accounting_fixture && read_span.filename = accounting_fixture)
          (name ^ " lost source spans")
    | _ -> fail (name ^ " did not lower to typed adjustment/read"))
    ["credit", Map.Credit; "debit", Map.Debit];
  let reversed = replace_once accounting_source
      "params accountKey: Bytes32; amount: Uint64;"
      "params amount: Uint64; accountKey: Bytes32;" in
  assert_true (check_codes reversed <> [])
    "reversed key/amount declaration order was silently accepted"

let test_reversed_params_refused_and_read_span () =
  (* Source declaration order is preserved: value-first params no longer
     silently reorder to [key; value], so the shared boundary refuses the
     unsupported shape through the real parse/check route. *)
  let reversed =
    replace_once base_source "params accountKey: Bytes32; newBalance: Uint64;"
      "params newBalance: Uint64; accountKey: Bytes32;" in
  let codes = check_codes reversed in
  assert_true (List.mem "MIDNIGHT-MAP-KEY" codes)
    ("reversed params lacked shared-boundary refusal (got: " ^ String.concat "," codes ^ ")");
  (* The returned read keeps its own occurrence span: distinct from the
     insert key span while resolving to the same declaration ID. *)
  let contract = Map.contract (check_source base_source) in
  let insert = List.find (fun (e : Map.entry) -> e.name = "insertAndRead") contract.entries in
  (match insert.effects with
  | [ Map.Insert_disclosed disclosed; Map.Return_uint64 ret ] -> (
      match disclosed.key, ret.value with
      | Map.Reference (insert_key, insert_span), Map.Map_read read_back -> (
          match read_back.key with
          | Map.Reference (read_key, read_span) ->
              assert_true (insert_key = read_key)
                "insert and read keys resolve to different declaration IDs";
              assert_true (insert_span <> read_span)
                "returned read lost its own occurrence span"
          | _ -> fail "read key was not a reference")
      | _ -> fail "insert entry keys are not public parameter references")
  | _ -> fail "insert entry did not retain disclosed-insert then same-key read");
  assert_true (insert.arguments <> [])
    "insert entry arguments were lost"

let test_prepare_and_native_eligibility () =
  let prepared = prepare (check_source base_source) in
  (match Cabol_midnight.Product_service.map_capability prepared with
  | Some cap -> assert_true (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
      "C1 map capability did not survive the public product route"
  | None -> fail "public product route omitted its admitted C1 map capability");
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
  let find_entry name =
    let found = List.find_opt (fun c -> member "sourceName" c = Some (`String name)) (circuits exec) in
    match found with Some circuit -> circuit | None -> fail ("exec circuit missing: " ^ name)
  in
  let inserted_steps = List.map step (body (find_entry "insertAndRead")) in
  assert_true (List.filter (fun s -> s = "query-map-insert") inserted_steps |> List.length = 1)
    "disclosed insertion did not lower through the authentic shared path";
  assert_true (List.filter (fun s -> s = "query-map-read") inserted_steps |> List.length = 1)
    "insert circuit did not read back the inserted value";
  let read_steps = List.map step (body (find_entry "readBalance")) in
  assert_true (List.filter (fun s -> s = "query-map-read") read_steps |> List.length = 1)
    "read-only circuit did not remain a single map read";
  let descriptors = member "descriptors" exec |> Option.fold ~none:[] ~some:list in
  assert_true (List.exists (fun d -> member "max" d = Some (`String "18446744073709551615")) descriptors)
    "public Uint64 descriptor lost the full unsigned64 range";
  let abi = Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared) in
  let provenance = member "frontendProvenance" abi |> Option.value ~default:`Null in
  assert_true (member "format" provenance = Some (`String "cabol-midnight-map-input-v1"))
    "typed format ID is absent from provenance";
  let check_report = Cabol_midnight.Product_service.source_check_json prepared in
  assert_true (member "proofVerified" check_report = Some (`String "not-requested"))
    "absence semantics need no proof claim: proofs stay root's later runtime work"

let test_renamed_contract_entries_and_cell () =
  let renamed =
    base_source
    |> fun text -> replace_all text "BalanceLedger" "TenantLedger"
    |> fun text -> replace_all text "insertAndRead" "storeAndFetch"
    |> fun text -> replace_all text "readBalance" "fetchOnly"
    |> fun text -> replace_all text "balances" "vault"
    |> fun text -> replace_all text "accountKey" "walletKey"
    |> fun text -> replace_all text "newBalance" "creditAmount"
  in
  let contract = Map.contract (check_source renamed) in
  assert_true (contract.name = "TenantLedger") "renamed contract was not retained";
  let ledger = List.find (fun (d : Map.declaration) -> d.storage = Map.Public_ledger) contract.declarations in
  assert_true (ledger.name = "vault") "renamed cell was not retained";
  let insert = List.find (fun (e : Map.entry) -> e.name = "storeAndFetch") contract.entries in
  (match insert.effects with
  | [ Map.Insert_disclosed disclosed; Map.Return_uint64 ret ] -> (
      let insert_key = match disclosed.key with Map.Reference (id, _) -> id | _ -> fail "renamed key was not a reference" in
      match ret.value with
      | Map.Map_read read_back -> (
          match read_back.key with
          | Map.Reference (read_key, _) ->
              assert_true (insert_key = read_key) "renamed keys resolve by name instead of ID"
          | _ -> fail "renamed read key was not a reference")
      | _ -> fail "renamed insert entry lost its read-back")
  | _ -> fail "renamed insert entry changed shape");
  ignore (prepare (check_source renamed))

let test_args_repeated_across_scopes () =
  (* Same spellings in both entries stay independently scoped: distinct
     IDs with collision-free native names. *)
  let checked = check_source base_source in
  let contract = Map.contract checked in
  let keys = List.filter_map (fun (d : Map.declaration) ->
    if d.storage = Map.Public_argument && d.value_type = Map.Bytes32 then Some d else None) contract.declarations in
  assert_true (List.length keys = 2) "expected one Bytes32 key per entry";
  (match keys with
  | [ first; second ] ->
      assert_true (first.name = "accountKey" && second.name = "accountKey")
        "repeated scope spellings were not retained";
      assert_true (first.id <> second.id) "repeated scope spellings share one declaration ID";
      let native_first = Map.native_name checked first.id in
      let native_second = Map.native_name checked second.id in
      assert_true (native_first <> native_second)
        ("repeated scope spellings share one native name: " ^ native_first)
  | _ -> fail "key scope shape changed");
  (* Same-entry duplicates refuse with a targeted diagnostic. *)
  let duplicate =
    replace_once base_source "params accountKey: Bytes32;"
      "params accountKey: Bytes32; ACCOUNTKEY: Bytes32;" in
  let codes = check_codes duplicate in
  assert_true (List.mem "PASCARD-MAP-ARGUMENT-NAME" codes)
    "same-entry duplicate scoped aliases lacked a targeted diagnostic"

let test_readonly_single_entry () =
  (* Any nonempty set of supported entries is legal, including one. *)
  let only_read =
    replace_once base_source
      "circuit insertAndRead;\nparams accountKey: Bytes32; newBalance: Uint64;\nbegin\n  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;\n  return MidnightV1.read(balances, accountKey)\nend;\ncircuit readBalance;"
      "circuit readBalance;" in
  let contract = Map.contract (check_source only_read) in
  assert_true (List.length contract.entries = 1) "single read-only entry was not admitted";
  let prepared = prepare (check_source only_read) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
  assert_true (List.length (circuits exec) = 1) "single read-only entry did not lower to one circuit"

let test_repeated_supported_shapes () =
  let doubled =
    replace_once base_source "circuit readBalance;"
      "circuit secondInsert;\nparams accountKey: Bytes32; newBalance: Uint64;\nbegin\n  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;\n  return MidnightV1.read(balances, accountKey)\nend;\ncircuit readBalance;" in
  let contract = Map.contract (check_source doubled) in
  assert_true (List.length contract.entries = 3) "repeated insert shapes were not admitted";
  ignore (prepare (check_source doubled))

let test_width_and_constant_refusals () =
  let full_max_value =
    replace_once base_source "MidnightV1.insert(balances, accountKey, newBalance)"
      "MidnightV1.insert(balances, accountKey, 18446744073709551615)" in
  let codes = check_codes full_max_value in
  assert_true (List.mem "PASCARD-MAP-VALUE" codes)
    "full-range Uint64 literal did not report the constant refusal";
  assert_true (not (List.mem "PASCARD-MAP-WIDTH" codes))
    "full-range Uint64 literal misreported width";
  let overflow_value =
    replace_once base_source "MidnightV1.insert(balances, accountKey, newBalance)"
      "MidnightV1.insert(balances, accountKey, 18446744073709551616)" in
  assert_true (List.mem "PASCARD-MAP-WIDTH" (check_codes overflow_value))
    "literal above the full unsigned64 range lacked a width diagnostic";
  let literal_key =
    replace_once base_source "return MidnightV1.read(balances, accountKey)"
      "return MidnightV1.read(balances, 7)" in
  assert_true (List.mem "PASCARD-MAP-KEY" (check_codes literal_key))
    "literal key lacked a key diagnostic";
  let div_value =
    replace_once base_source "MidnightV1.insert(balances, accountKey, newBalance)"
      "MidnightV1.insert(balances, accountKey, newBalance div 2)" in
  assert_true (check_codes div_value <> [])
    "div-computed value was accepted";
  let mod_key =
    replace_once base_source "return MidnightV1.read(balances, accountKey)"
      "return MidnightV1.read(balances, accountKey mod 3)" in
  assert_true (check_codes mod_key <> [])
    "mod-computed key was accepted"

let test_rejections () =
  let cases = [
    "target", replace_once base_source "target MidnightZkirV1" "target CardanoUplcV3",
      "PASCARD-MAP-TARGET";
    "ledger type", replace_once base_source "ledger balances: Map<Bytes32, Uint64>;"
      "ledger balances: Boolean;",
      "PASCARD-MAP-TYPE";
    "ledger initializer", replace_once base_source "ledger balances: Map<Bytes32, Uint64>;"
      "ledger balances: Map<Bytes32, Uint64> := EmptyMap;",
      "PASCARD-MAP-INITIALIZER";
    "param type", replace_once base_source "params accountKey: Bytes32;"
      "params accountKey: Integer;",
      "PASCARD-MAP-TYPE";
    "swapped key type", replace_once base_source "return MidnightV1.read(balances, accountKey)"
      "return MidnightV1.read(balances, newBalance)",
      "PASCARD-MAP-TYPE";
    "missing disclosure", replace_once base_source
      "MidnightV1.insert(balances, accountKey, newBalance) with disclosure;"
      "MidnightV1.insert(balances, accountKey, newBalance);",
      "PASCARD-MAP-DISCLOSURE";
    "different read key", (base_source
      |> fun text -> replace_once text "params accountKey: Bytes32; newBalance: Uint64;"
           "params accountKey: Bytes32; newBalance: Uint64; otherKey: Bytes32;"
      |> fun text -> replace_once text
           "MidnightV1.insert(balances, accountKey, newBalance) with disclosure;\n  return MidnightV1.read(balances, accountKey)"
           "MidnightV1.insert(balances, accountKey, newBalance) with disclosure;\n  return MidnightV1.read(balances, otherKey)"),
      "PASCARD-MAP-KEY";
    "private callback", replace_once base_source
      "  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;"
      "  MidnightV1.getLocalWitness();",
      "PASCARD-MAP-CALL";
    "assignment", replace_once base_source
      "  return MidnightV1.read(balances, accountKey)\nend."
      "  derived := MidnightV1.read(balances, accountKey);\nend.",
      "PASCARD-MAP-STATEMENT";
    "unknown call", replace_once base_source
      "  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;"
      "  MidnightV1.write(balances, newBalance) with disclosure;",
      "PASCARD-MAP-CALL";
    "extra query", replace_once base_source
      "  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;"
      "  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;\n  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;",
      "PASCARD-MAP-OPERATIONS";
    "unreturned read", replace_once base_source
      "  return MidnightV1.read(balances, accountKey)"
      "  MidnightV1.read(balances, accountKey);\n  return MidnightV1.read(balances, accountKey)",
      "PASCARD-MAP-OPERATIONS";
    "unknown reference", replace_once base_source "accountKey, newBalance" "accountKey, missingValue",
      "PASCARD-MAP-UNKNOWN-REFERENCE";
    "shadowed ledger", replace_once base_source "params accountKey: Bytes32; newBalance: Uint64;"
      "params balances: Bytes32; newBalance: Uint64;",
      "PASCARD-MAP-NAME-COLLISION";
    "bare return", replace_once base_source
      "  return MidnightV1.read(balances, accountKey)\nend."
      "  return accountKey\nend.",
      "PASCARD-MAP-RETURN";
  ] in
  List.iter (fun (label, text, code) ->
    let codes = check_codes text in
    assert_true (List.mem code codes)
      (label ^ " lacked diagnostic " ^ code ^ " (got: " ^ String.concat "," codes ^ ")")) cases;
  let syntax_cases = [
    "branch", replace_once base_source "  return MidnightV1.read(balances, accountKey)"
      "  if accountKey = accountKey then return MidnightV1.read(balances, accountKey)";
    "witness", replace_once base_source "ledger balances: Map<Bytes32, Uint64>;"
      "witness secretKey: Bytes32;\nledger balances: Map<Bytes32, Uint64>;";
    "const", replace_once base_source "target MidnightZkirV1;"
      "target MidnightZkirV1;\nconst Domain = \"x\";";
    "trailing", base_source ^ " trailing";
  ] in
  List.iter (fun (label, text) ->
    assert_true (check_codes text <> []) (label ^ " was accepted")) syntax_cases

let test_original_spans () =
  let undisclosed =
    replace_once base_source
      "MidnightV1.insert(balances, accountKey, newBalance) with disclosure;"
      "MidnightV1.insert(balances, accountKey, newBalance);" in
  let spans = check_spans undisclosed in
  assert_true (spans <> []) "undisclosed insert reported no span";
  List.iter (fun span ->
    assert_true (span.Cabol_midnight.Checked_input.filename = "map_balance.pas")
      "diagnostic lost its original source filename";
    assert_true (span.Cabol_midnight.Checked_input.line_start = 7)
      "undisclosed-insert diagnostic left its original source line") spans

let transfer_fixture = "test/midnight_family/fixtures/map_transfer.pas"
let cross_transfer_fixture = "test/midnight_family/fixtures/map_cross_cell_transfer.pas"
let transfer_source = read_file transfer_fixture
let cross_transfer_source = read_file cross_transfer_fixture

let test_disclosed_transfer_shapes () =
  let checked = check_source_named ~filename:transfer_fixture transfer_source in
  (match Cabol_midnight.Product_service.prepare_map checked with
   | Ok _ -> () | Error diagnostics -> fail ("C4 shared preparation failed: " ^
       String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)));
  let contract = Map.contract checked in
  let transfer = List.find (fun (entry : Map.entry) -> entry.name = "Transfer") contract.entries in
  (match transfer.effects with
   | [Map.Transfer_disclosed { map; source_key = Map.Reference (source, _);
       target_key = Map.Reference (target, _); amount = Map.Reference (amount, _); _ };
      Map.Return_uint64 { value = Map.Map_read { map = read_map; key = Map.Reference (read_key, _); _ }; _ }] ->
       assert_true (map = contract.map && read_map = contract.map) "same-cell transfer escaped its map";
       assert_true (source = List.nth transfer.arguments 0 && target = List.nth transfer.arguments 1
         && amount = List.nth transfer.arguments 2 && read_key = target)
         "same-cell transfer lost source/target/amount declaration identities"
   | _ -> fail "C4 did not lower to guarded transfer and target read");
  let renamed = transfer_source
    |> fun source -> replace_all source "Balances" "Vault"
    |> fun source -> replace_all source "SourceKey" "Origin"
    |> fun source -> replace_all source "TargetKey" "Receiver"
    |> fun source -> replace_all source "TransferAmount" "Delta"
    |> fun source -> replace_once source "circuit Transfer" "circuit MoveFunds" in
  ignore (check_source_named ~filename:transfer_fixture renamed);
  let bad_guard = replace_once transfer_source "SourceKey <> TargetKey" "TargetKey <> SourceKey" in
  assert_true (check_codes bad_guard <> []) "swapped C4 guard refused";
  let late_guard = replace_once transfer_source
    "  require SourceKey <> TargetKey;
  MidnightV1.debit"
    "  MidnightV1.debit" |> fun source -> replace_once source
      "  MidnightV1.credit" "  require SourceKey <> TargetKey;
  MidnightV1.credit" in
  assert_true (check_codes late_guard <> []) "late C4 guard refused";
  let wrong_credit = replace_once transfer_source
    "MidnightV1.credit(Balances, TargetKey, TransferAmount)"
    "MidnightV1.credit(Balances, SourceKey, TransferAmount)" in
  assert_true (check_codes wrong_credit <> []) "wrong C4 target key refused";
  let extra_guard = replace_once transfer_source "require SourceKey <> TargetKey;"
    "require SourceKey <> TargetKey; require SourceKey <> TargetKey;" in
  assert_true (check_codes extra_guard <> []) "extra C4 guard refused";
  let extra_write = replace_once transfer_source "  return MidnightV1.read(Balances, TargetKey)"
    "  MidnightV1.credit(Balances, TargetKey, TransferAmount) with disclosure;\n  return MidnightV1.read(Balances, TargetKey)" in
  assert_true (check_codes extra_write <> []) "extra C4 write refused";
  let different_amount = transfer_source
    |> fun source -> replace_once source "params SourceKey: Bytes32; TargetKey: Bytes32; TransferAmount: Uint64;"
         "params SourceKey: Bytes32; TargetKey: Bytes32; TransferAmount: Uint64; OtherAmount: Uint64;"
    |> fun source -> replace_once source "MidnightV1.credit(Balances, TargetKey, TransferAmount)"
         "MidnightV1.credit(Balances, TargetKey, OtherAmount)" in
  assert_true (check_codes different_amount <> []) "different C4 write amount refused";
  let cross = check_source_named ~filename:cross_transfer_fixture cross_transfer_source in
  (match Cabol_midnight.Product_service.prepare_map cross with
   | Ok _ -> () | Error diagnostics -> fail ("C5 shared preparation failed: " ^
       String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)));
  let cross_contract = Map.contract cross in
  assert_true (List.length cross_contract.additional_maps = 1) "C5 target map missing";
  let move = List.find (fun (entry : Map.entry) -> entry.name = "MoveToReserve") cross_contract.entries in
  (match move.effects with
   | [Map.Cross_cell_transfer_disclosed { source_map; target_map; key = Map.Reference (key, _);
        amount = Map.Reference (amount, _); _ };
      Map.Return_uint64 { value = Map.Map_read { map = read_map; key = Map.Reference (read_key, _); _ }; _ }] ->
       assert_true (source_map = cross_contract.map && target_map = List.hd cross_contract.additional_maps
         && read_map = target_map && key = read_key && key = List.hd move.arguments
         && amount = List.nth move.arguments 1) "C5 did not preserve cell/key/amount identities"
   | _ -> fail "C5 did not lower to cross-cell transfer and receiver read");
  let swapped = replace_once cross_transfer_source
    "MidnightV1.debit(balances, AccountKey, Amount) with disclosure;
  MidnightV1.credit(reserves, AccountKey, Amount)"
    "MidnightV1.debit(reserves, AccountKey, Amount) with disclosure;
  MidnightV1.credit(balances, AccountKey, Amount)" in
  assert_true (check_codes swapped <> []) "swapped C5 cells refused";
  let undeclared = replace_once cross_transfer_source "MidnightV1.credit(reserves, AccountKey, Amount)"
    "MidnightV1.credit(unknown, AccountKey, Amount)" in
  assert_true (check_codes undeclared <> []) "undeclared C5 target refused";
  let extra_write = replace_once cross_transfer_source "  return MidnightV1.read(reserves, AccountKey)"
    "  MidnightV1.credit(reserves, AccountKey, Amount) with disclosure;\n  return MidnightV1.read(reserves, AccountKey)" in
  assert_true (check_codes extra_write <> []) "extra C5 write refused";
  let different_amount = cross_transfer_source
    |> fun source -> replace_once source "circuit MoveToReserve;\nparams AccountKey: Bytes32; Amount: Uint64;"
         "circuit MoveToReserve;\nparams AccountKey: Bytes32; Amount: Uint64; OtherAmount: Uint64;"
    |> fun source -> replace_once source "MidnightV1.credit(reserves, AccountKey, Amount)"
         "MidnightV1.credit(reserves, AccountKey, OtherAmount)" in
  assert_true (check_codes different_amount <> []) "different C5 write amount refused";
  let unexpected_guard = replace_once cross_transfer_source "  MidnightV1.debit(balances, AccountKey, Amount)"
    "  require AccountKey <> AccountKey;\n  MidnightV1.debit(balances, AccountKey, Amount)" in
  assert_true (check_codes unexpected_guard <> []) "unexpected C5 guard refused"

let test_guarded_transfer_composition () =
  let checked = check_composition guarded_transfer_source in
  let contract = MapPrivacy.contract checked in
  let transfer = List.find (fun (entry : Map.entry) -> entry.name = "Transfer") contract.map.entries in
  (match transfer.effects with
   | [Map.Transfer_disclosed { map; source_key = Map.Reference (source, _);
       target_key = Map.Reference (target, _); amount = Map.Reference (amount, _); _ };
      Map.Return_uint64 { value = Map.Map_read { map = read_map;
        key = Map.Reference (read_key, _); _ }; _ }] ->
       assert_true (map = contract.map.map && read_map = map && source = List.nth transfer.arguments 0
         && target = List.nth transfer.arguments 1 && amount = List.nth transfer.arguments 2
         && read_key = target) "C7 did not preserve guarded source/target/amount identities"
   | _ -> fail "C7 did not lower to guarded atomic transfer and target read");
  let wrong_source = replace_once guarded_transfer_source
    "require DerivedKey = SourceKey;" "require DerivedKey = TargetKey;" in
  assert_true (composition_codes wrong_source <> []) "C7 owner/source key mismatch accepted";
  let prepared = match Cabol_midnight.Product_service.prepare_map_privacy checked with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("C7 preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)) in
  let capability = Cabol_midnight.Product_service.map_capability prepared |> Option.value ~default:`Null in
  assert_true (capability |> function `Assoc fields ->
    List.assoc_opt "id" fields = Some (`String "c7-map-guarded-transfer-bytes32-uint64-v1")
    | _ -> false) "C7 capability missing";

  let cross_checked = check_composition guarded_cross_transfer_source in
  let cross_contract = MapPrivacy.contract cross_checked in
  let move = List.find (fun (entry : Map.entry) -> entry.name = "MoveToReserve") cross_contract.map.entries in
  (match move.effects with
   | [Map.Cross_cell_transfer_disclosed { source_map; target_map; key = Map.Reference (key, _);
       amount = Map.Reference (amount, _); _ };
      Map.Return_uint64 { value = Map.Map_read { map = read_map;
        key = Map.Reference (read_key, _); _ }; _ }] ->
       assert_true (source_map = cross_contract.map.map && target_map = List.hd cross_contract.map.additional_maps
         && read_map = target_map && key = List.hd move.arguments && key = read_key
         && amount = List.nth move.arguments 1) "C8 did not preserve cell/key/amount identities"
   | _ -> fail "C8 did not lower to guarded cross-cell transfer and target read");
  let wrong_owner = replace_once guarded_cross_transfer_source
    "require DerivedKey = OwnerKey;" "require DerivedKey = MoveAmount;" in
  assert_true (composition_codes wrong_owner <> []) "C8 owner/key mismatch accepted";
  let cross_prepared = match Cabol_midnight.Product_service.prepare_map_privacy cross_checked with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("C8 preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)) in
  let cross_capability = Cabol_midnight.Product_service.map_capability cross_prepared |> Option.value ~default:`Null in
  assert_true (cross_capability |> function `Assoc fields ->
    List.assoc_opt "id" fields = Some (`String "c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1")
    | _ -> false) "C8 capability missing"

let test_frontend_cli_routes_c1_through_c5 () =
  let map_source : F.map_source = {
    claims_source = Cabol_pascard.Midnight_map_check.claims_source;
    check_source = Cabol_pascard.Midnight_map_check.check_source } in
  let composition_source : F.composition_source = {
    claims_source = Cabol_pascard.Midnight_map_check.claims_composition_source;
    check_source = Cabol_pascard.Midnight_map_check.check_composition_source } in
  let fallback ~filename ~source =
    match Cabol_pascard.Midnight_syntax.parse ~filename source with
    | Ok program -> Cabol_pascard.Midnight_check.check program
    | Error _ -> Error [] in
  List.iter (fun path ->
    let status = F.run ~composition_source ~map_source ~check_source:fallback ["check"; path] in
    assert_true (status = 0) ("public PasCard CLI route failed: " ^ path))
    [fixture; accounting_fixture; private_accounting_fixture; transfer_fixture; cross_transfer_fixture]

let test_private_map_rejects_cross_half_shadowing () =
  let witness_shadow = replace_all private_accounting_source "secretKey" "amount" in
  assert_true (List.mem "PASCARD-C3-DECLARATION-COLLISION" (composition_codes witness_shadow))
    "privacy witness cannot shadow public amount";
  let derived_amount_shadow = replace_all private_accounting_source "derivedKey" "amount" in
  assert_true (List.mem "PASCARD-C3-DECLARATION-COLLISION" (composition_codes derived_amount_shadow))
    "derived privacy local cannot shadow public amount";
  let derived_key_shadow = replace_all private_accounting_source "derivedKey" "accountKey" in
  assert_true (List.mem "PASCARD-C3-DECLARATION-COLLISION" (composition_codes derived_key_shadow))
    "derived privacy local cannot shadow public key"

let test_selection () =
  let claims text = Cabol_pascard.Midnight_map_check.claims_source ~filename:"selector.pas" ~source:text in
  let claims_composition text = Cabol_pascard.Midnight_map_check.claims_composition_source
    ~filename:"selector.pas" ~source:text in
  assert_true (claims base_source) "approved map source missed map dispatch";
  assert_true (claims_composition private_accounting_source) "C3 did not select composition checking";
  assert_true (claims_composition guarded_transfer_source) "C7 did not select composition checking";
  assert_true (claims_composition guarded_cross_transfer_source) "C8 did not select composition checking";
  assert_true (not (claims_composition transfer_source)) "C4 transfer was stolen by C3 composition";
  assert_true (not (claims_composition cross_transfer_source)) "C5 transfer was stolen by C3 composition";
  assert_true (claims (replace_once base_source "target MidnightZkirV1" "target Wrong"))
    "wrong-target map source skipped located map checking";
  assert_true (claims (replace_once base_source "ledger balances: Map<Bytes32, Uint64>;" "ledger balances: Boolean;"))
    "bad-ledger map source with insert/read calls skipped located map checking";
  assert_true (not (claims {|program BooleanTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
|})) "Boolean source was stolen by map dispatch";
  assert_true (not (claims {|program PrivacyBulletinBoard;
target MidnightZkirV1;
ledger boardStatus: Boolean := False;
witness secretKey: Bytes32;
circuit post;
params passingMessage: Bytes64;
begin
  secretKey := MidnightV1.getLocalWitness();
  MidnightV1.write(boardStatus, True) with disclosure;
  return unit
end.
|})) "privacy source was stolen by map dispatch";
  assert_true (not (claims "program Example; params ledger: Boolean; begin require(ledger); accept end."))
    "ordinary source was selected for the native map route";
  assert_true (claims (base_source ^ " \"unterminated"))
    "lex-broken map source lost map dispatch"

let assert_v3_prepared label prepared =
  let report = Cabol_midnight.Product_service.source_check_json prepared in
  assert_true (member "sourceChecked" report = Some (`Bool true))
    (label ^ ": sourceChecked");
  let report_circuits = member "circuits" report |> Option.fold ~none:[] ~some:list in
  assert_true (report_circuits <> []) (label ^ ": source check circuits");
  let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major:3
      (Cabol_midnight.Product_service.ir prepared) in
  let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
  assert_true (rows <> []) (label ^ ": v3 circuits");
  let candidates = List.filter_map (fun row ->
    member "officialIrSourceJsonCandidate" row) rows in
  assert_true (candidates <> []) (label ^ ": v3 candidates");
  List.iter (fun candidate ->
    match member "version" candidate with
    | Some (`Assoc fields) ->
        assert_true (List.assoc_opt "major" fields = Some (`Int 3))
          (label ^ ": v3 major");
        assert_true (List.assoc_opt "minor" fields = Some (`Int 0))
          (label ^ ": v3 minor")
    | _ -> fail (label ^ ": v3 version envelope")) candidates;
  let has_impact = List.exists (fun candidate ->
    match member "instructions" candidate with
    | Some (`List instructions) ->
        List.exists (fun instruction ->
          member "op" instruction = Some (`String "impact")) instructions
    | _ -> false) candidates in
  assert_true has_impact (label ^ ": v3 impact");
  let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files
      ~ir_major:3 (Cabol_midnight.Product_service.ir prepared) in
  assert_true (files <> []) (label ^ ": v3 candidate files");
  List.iter (fun (name, path, content) ->
    let suffix = ".ir-source-v3.zkir" in
    let n = String.length path and m = String.length suffix in
    assert_true (n >= m && String.sub path (n - m) m = suffix)
      (label ^ ": v3 path " ^ path);
    match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
    | Ok bytes ->
        let header = "midnight:ir-source[v3-generic]:" in
        assert_true (String.length bytes >= String.length header &&
          String.sub bytes 0 (String.length header) = header)
          (label ^ ": bzkir header " ^ name)
    | Error error ->
        fail (label ^ ": bzkir serialize " ^ name ^ ": " ^
          error.Cabol_midnight.Zkir_binary_emit.code ^ ":" ^ error.detail))
    files

let test_zkir_v3_map_and_composition () =
  let map_prepared = match Cabol_midnight.Product_service.prepare_map
      ~ir_major:3 (check_source base_source) with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("v3 map preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  assert_v3_prepared "map" map_prepared;
  let composition_prepared =
    match Cabol_midnight.Product_service.prepare_map_privacy
        ~ir_major:3 (check_composition private_accounting_source) with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("v3 composition preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  assert_v3_prepared "composition" composition_prepared


let field_store_source = {|program FieldStore;
target MidnightZkirV1;

ledger registry: Map<Bytes32, Field>;

circuit store;
params accountKey: Bytes32; newCommitment: Field;
begin
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
end.
|}

let test_field_store () =
  let checked = check_source_named ~filename:"field_store.pas" field_store_source in
  let contract = Map.contract checked in
  let ledger = List.find (fun (d : Map.declaration) -> d.storage = Map.Public_ledger) contract.declarations in
  assert_true (ledger.value_type = Map.Map_bytes32_field) "Field ledger type lost";
  let entry = List.find (fun (e : Map.entry) -> e.name = "store") contract.entries in
  assert_true (entry.result_type = Map.Unit) "Field entry must return Unit";
  (match entry.effects with
   | [Map.Insert_disclosed _] -> ()
   | _ -> fail "Field store did not lower to standalone disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Field store preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> assert_true (member "id" cap = Some (`String "c1-map-bytes32-field-v1"))
         ("Field capability ir_major=" ^ string_of_int ir_major)
     | None -> fail "Field route omitted capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    let cs = circuits exec in
    assert_true (List.length cs = 1) "Field exec single circuit";
    assert_true (member "returnType" (List.hd cs) = Some (`String "[]"))
      ("Field returnType ir_major=" ^ string_of_int ir_major);
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_true (rows <> []) "Field zkir circuits";
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_true (candidates <> []) "Field zkir candidates";
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_true (List.assoc_opt "major" fields = Some (`Int ir_major)) "Field zkir major"
       | _ -> fail "Field zkir version");
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_true (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
              "Field zkir impact"
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    assert_true (files <> []) "Field candidate files";
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_true (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header) "Field bzkir header"
      | Error error -> fail ("Field bzkir: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let test_field_store_negative () =
  let undisclosed = replace_once field_store_source
    "MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;"
    "MidnightV1.insert(registry, accountKey, newCommitment);" in
  assert_true (List.mem "PASCARD-MAP-DISCLOSURE" (check_codes undisclosed))
    "Field undisclosed insert refused";
  let wrong_value = replace_once field_store_source
    "params accountKey: Bytes32; newCommitment: Field;"
    "params accountKey: Bytes32; newCommitment: Uint64;" in
  assert_true (List.mem "PASCARD-MAP-TYPE" (check_codes wrong_value))
    "Field wrong value refused"

let field_present_read_source = {|program FieldFetch;
target MidnightZkirV1;

ledger registry: Map<Bytes32, Field>;

circuit fetch;
params accountKey: Bytes32;
begin
  return MidnightV1.read(registry, accountKey)
end.
|}

let field_insert_read_source = {|program FieldStoreFetch;
target MidnightZkirV1;

ledger registry: Map<Bytes32, Field>;

circuit storeAndFetch;
params accountKey: Bytes32; newCommitment: Field;
begin
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
  return MidnightV1.read(registry, accountKey)
end.
|}

let field_combined_source = {|program FieldCombined;
target MidnightZkirV1;

ledger registry: Map<Bytes32, Field>;

circuit store;
params accountKey: Bytes32; newCommitment: Field;
begin
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
end;
circuit storeAndFetch;
params accountKey: Bytes32; newCommitment: Field;
begin
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
  return MidnightV1.read(registry, accountKey)
end;
circuit fetch;
params accountKey: Bytes32;
begin
  return MidnightV1.read(registry, accountKey)
end.
|}

let check_field_prepared label source expected_shapes =
  let checked = check_source_named ~filename:(label ^ ".pas") source in
  let contract = Map.contract checked in
  let ledger = List.find (fun (d : Map.declaration) -> d.storage = Map.Public_ledger)
    contract.declarations in
  assert_true (ledger.value_type = Map.Map_bytes32_field) (label ^ ": ledger cell type");
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail (label ^ " preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap ->
         assert_true (member "id" cap = Some (`String "c1-map-bytes32-field-v1"))
           (label ^ " capability ir_major=" ^ string_of_int ir_major);
         assert_true (member "valueWidth" cap = Some (`Int 32))
           (label ^ " valueWidth ir_major=" ^ string_of_int ir_major);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let shapes = List.sort String.compare (List.filter_map (fun row ->
           match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
         assert_true (shapes = List.sort String.compare expected_shapes)
           (label ^ " queryShapes ir_major=" ^ string_of_int ir_major)
     | None -> fail (label ^ " route omitted capability"));
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    assert_true (List.length (circuits exec) = List.length expected_shapes)
      (label ^ " exec circuit count");
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_true (rows <> []) (label ^ " zkir circuits");
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_true (candidates <> []) (label ^ " zkir candidates");
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_true (List.assoc_opt "major" fields = Some (`Int ir_major))
             (label ^ " zkir major")
       | _ -> fail (label ^ " zkir version"));
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_true (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
              (label ^ " zkir impact")
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    assert_true (files <> []) (label ^ " candidate files");
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_true (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header)
            (label ^ " bzkir header ir_major=" ^ string_of_int ir_major)
      | Error error -> fail (label ^ " bzkir: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3];
  checked

let test_field_present_read () =
  let checked = check_field_prepared "field_present_read" field_present_read_source ["present-read"] in
  let contract = Map.contract checked in
  let fetch = List.find (fun (e : Map.entry) -> e.name = "fetch") contract.entries in
  assert_true (fetch.result_type = Map.Field) "Field present-read must return Field";
  assert_true (List.length fetch.arguments = 1) "Field present-read takes one key argument";
  (match fetch.effects with
   | [Map.Return_field { value = Map.Map_read { map; key; _ }; _ }] ->
       assert_true (map = contract.map) "Field present-read left the declared map";
       (match key with
        | Map.Reference (id, _) -> assert_true (id = List.hd fetch.arguments)
            "Field read key is not the entry key argument"
        | _ -> fail "Field read key was not a reference")
   | _ -> fail "Field present-read did not lower to a single typed map read")

let test_field_insert_present_read () =
  let checked = check_field_prepared "field_insert_read" field_insert_read_source ["insert-present-read"] in
  let contract = Map.contract checked in
  let entry = List.find (fun (e : Map.entry) -> e.name = "storeAndFetch") contract.entries in
  assert_true (entry.result_type = Map.Field) "Field insert-present-read must return Field";
  (match entry.effects with
   | [Map.Insert_disclosed { map; key = Map.Reference (insert_key, _);
       value = Map.Reference (value_id, _); _ };
      Map.Return_field { value = Map.Map_read { map = read_map;
        key = Map.Reference (read_key, _); _ }; _ }] ->
       assert_true (map = contract.map && read_map = contract.map)
         "Field insert-present-read left the declared map";
       assert_true (insert_key = read_key) "Field insert and read keys differ";
       assert_true (entry.arguments = [insert_key; value_id])
         "Field insert-present-read arguments are not its key and value IDs"
   | _ -> fail "Field insert-present-read did not lower to disclosed insert then typed read")

let test_field_combined () =
  let checked = check_field_prepared "field_combined" field_combined_source
    ["insert-unit"; "insert-present-read"; "present-read"] in
  let contract = Map.contract checked in
  assert_true (List.length contract.entries = 3) "Field combined contract must hold three entries";
  let find name = List.find (fun (e : Map.entry) -> e.name = name) contract.entries in
  assert_true ((find "store").result_type = Map.Unit) "Field combined store must return Unit";
  assert_true ((find "storeAndFetch").result_type = Map.Field) "Field combined storeAndFetch must return Field";
  assert_true ((find "fetch").result_type = Map.Field) "Field combined fetch must return Field";
  (match (find "store").effects with
   | [Map.Insert_disclosed _] -> ()
   | _ -> fail "Field combined store did not lower to a single disclosed insert");
  (match (find "storeAndFetch").effects with
   | [Map.Insert_disclosed _; Map.Return_field _] -> ()
   | _ -> fail "Field combined storeAndFetch did not lower to insert then typed read");
  (match (find "fetch").effects with
   | [Map.Return_field _] -> ()
   | _ -> fail "Field combined fetch did not lower to a single typed read")

let test_field_negative () =
  let mismatched = field_insert_read_source
    |> fun text -> replace_once text "params accountKey: Bytes32; newCommitment: Field;"
         "params accountKey: Bytes32; newCommitment: Field; otherKey: Bytes32;"
    |> fun text -> replace_once text "return MidnightV1.read(registry, accountKey)"
         "return MidnightV1.read(registry, otherKey)" in
  assert_true (List.mem "PASCARD-MAP-KEY" (check_codes mismatched))
    "Field mismatched insert/read key lacked a key diagnostic";
  let wrong_value = replace_once field_insert_read_source
    "params accountKey: Bytes32; newCommitment: Field;"
    "params accountKey: Bytes32; newCommitment: Uint64;" in
  assert_true (List.mem "PASCARD-MAP-TYPE" (check_codes wrong_value))
    "Field Uint64 value lacked a type diagnostic";
  let two_param_read = replace_once field_present_read_source
    "params accountKey: Bytes32;"
    "params accountKey: Bytes32; extra: Field;" in
  assert_true (List.mem "PASCARD-MAP-ARGUMENT" (check_codes two_param_read))
    "Field two-parameter present-read lacked an argument diagnostic";
  let credit = replace_once field_insert_read_source
    "MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;"
    "MidnightV1.credit(registry, accountKey, newCommitment) with disclosure;" in
  assert_true (check_codes credit <> []) "Field credit adjustment was accepted";
  let debit = replace_once field_insert_read_source
    "MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;"
    "MidnightV1.debit(registry, accountKey, newCommitment) with disclosure;" in
  assert_true (check_codes debit <> []) "Field debit adjustment was accepted";
  let second_cell = replace_once field_present_read_source
    "ledger registry: Map<Bytes32, Field>;"
    "ledger registry: Map<Bytes32, Field>;\nledger extra: Map<Bytes32, Field>;" in
  assert_true (check_codes second_cell <> []) "Field second ledger cell was accepted";
  let witness = replace_once field_present_read_source
    "ledger registry: Map<Bytes32, Field>;"
    "witness secretKey: Bytes32;\nledger registry: Map<Bytes32, Field>;" in
  assert_true (check_codes witness <> []) "Field witness composition was accepted"


(* Witness-guarded Map<Bytes32, Field> (C3): the guarded circuit carries the
   witness/hash/key prelude while unguarded helpers reuse the same effect
   shapes, so the checker locates the guarded entry by circuit name.
   publicInputs[0] of the guarded entry is always the guarded Bytes32 key. *)

let field_guarded_insert_unit_alone_source = {|program GuardedFieldStore;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger registry: Map<Bytes32, Field>;
witness secretKey: Bytes32;
circuit storeGuarded;
params accountKey: Bytes32; newCommitment: Field;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
end.
|}

let field_guarded_insert_unit_source = {|program GuardedFieldStore;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger registry: Map<Bytes32, Field>;
witness secretKey: Bytes32;
circuit storeGuarded;
params accountKey: Bytes32; newCommitment: Field;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
end;
circuit fetch;
params accountKey: Bytes32;
begin
  return MidnightV1.read(registry, accountKey)
end;
circuit storeAndFetch;
params accountKey: Bytes32; newCommitment: Field;
begin
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
  return MidnightV1.read(registry, accountKey)
end.
|}

let field_guarded_present_read_source = {|program GuardedFieldFetch;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger registry: Map<Bytes32, Field>;
witness secretKey: Bytes32;
circuit fetchGuarded;
params accountKey: Bytes32;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  return MidnightV1.read(registry, accountKey)
end;
circuit seed;
params accountKey: Bytes32; newCommitment: Field;
begin
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
end.
|}

let field_guarded_insert_present_read_source = {|program GuardedFieldStoreFetch;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger registry: Map<Bytes32, Field>;
witness secretKey: Bytes32;
circuit storeAndFetchGuarded;
params accountKey: Bytes32; newCommitment: Field;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
  return MidnightV1.read(registry, accountKey)
end;
circuit fetch;
params accountKey: Bytes32;
begin
  return MidnightV1.read(registry, accountKey)
end.
|}

let field_guarded_two_guarded_source = {|program GuardedFieldDouble;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger registry: Map<Bytes32, Field>;
witness secretKey: Bytes32;
circuit storeGuarded;
params accountKey: Bytes32; newCommitment: Field;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  MidnightV1.insert(registry, accountKey, newCommitment) with disclosure;
end;
circuit fetchGuarded;
params accountKey: Bytes32;
var secondDerived: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  secondDerived := PersistentHash(BoardDomain, secretKey);
  require secondDerived = accountKey;
  return MidnightV1.read(registry, accountKey)
end.
|}

let field_guarded_debit_source = {|program GuardedFieldDebit;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger registry: Map<Bytes32, Field>;
witness secretKey: Bytes32;
circuit debitGuarded;
params accountKey: Bytes32; newCommitment: Field;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  MidnightV1.debit(registry, accountKey, newCommitment) with disclosure;
  return MidnightV1.read(registry, accountKey)
end.
|}

let check_field_guarded_prepared label source expected_circuits =
  let claims_composition text = Cabol_pascard.Midnight_map_check.claims_composition_source
    ~filename:(label ^ ".pas") ~source:text in
  assert_true (claims_composition source) (label ^ ": composition claimed");
  let checked = match Cabol_pascard.Midnight_map_check.check_composition_source
      ~filename:(label ^ ".pas") ~source with
    | Ok checked -> checked
    | Error errors -> fail (label ^ ": composition rejected: " ^ String.concat "; "
        (List.map (fun e -> e.Cabol_midnight.Checked_input.code ^ ":" ^ e.message) errors)) in
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map_privacy ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail (label ^ " preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap ->
         assert_true (member "id" cap = Some (`String "c3-map-guarded-bytes32-field-v1"))
           (label ^ " capability id ir_major=" ^ string_of_int ir_major);
         assert_true (member "valueWidth" cap = Some (`Int 32))
           (label ^ " valueWidth ir_major=" ^ string_of_int ir_major);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let actual = List.sort compare (List.filter_map (fun row ->
           match member "compactName" row, member "queryShape" row with
           | Some (`String name), Some (`String shape) -> Some (name, shape)
           | _ -> None) rows) in
         assert_true (actual = List.sort compare expected_circuits)
           (label ^ " circuits ir_major=" ^ string_of_int ir_major)
     | None -> fail (label ^ " route omitted capability"));
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_true (rows <> []) (label ^ " zkir circuits ir_major=" ^ string_of_int ir_major);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_true (candidates <> []) (label ^ " zkir candidates ir_major=" ^ string_of_int ir_major);
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_true (List.assoc_opt "major" fields = Some (`Int ir_major))
             (label ^ " zkir major ir_major=" ^ string_of_int ir_major)
       | _ -> fail (label ^ " zkir version"));
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_true (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
              (label ^ " zkir impact")
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    assert_true (files <> []) (label ^ " candidate files ir_major=" ^ string_of_int ir_major);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_true (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header)
            (label ^ " bzkir header ir_major=" ^ string_of_int ir_major)
      | Error error -> fail (label ^ " bzkir: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let test_field_guarded_insert_unit () =
  check_field_guarded_prepared "field_guarded_insert_unit_alone"
    field_guarded_insert_unit_alone_source [("storeguarded", "guarded-insert-unit")];
  check_field_guarded_prepared "field_guarded_insert_unit"
    field_guarded_insert_unit_source
    [("storeguarded", "guarded-insert-unit");
     ("fetch", "present-read");
     ("storeandfetch", "insert-present-read")]

let test_field_guarded_present_read () =
  check_field_guarded_prepared "field_guarded_present_read"
    field_guarded_present_read_source
    [("fetchguarded", "guarded-present-read");
     ("seed", "insert-unit")]

let test_field_guarded_insert_present_read () =
  check_field_guarded_prepared "field_guarded_insert_present_read"
    field_guarded_insert_present_read_source
    [("storeandfetchguarded", "guarded-insert-present-read");
     ("fetch", "present-read")]

let test_field_guarded_cli_check () =
  let path = Filename.temp_file "field_guarded_cli" ".pas" in
  Fun.protect ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ())) (fun () ->
    let channel = open_out_bin path in
    Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel field_guarded_insert_present_read_source);
    let map_source : F.map_source = {
      claims_source = Cabol_pascard.Midnight_map_check.claims_source;
      check_source = Cabol_pascard.Midnight_map_check.check_source } in
    let composition_source : F.composition_source = {
      claims_source = Cabol_pascard.Midnight_map_check.claims_composition_source;
      check_source = Cabol_pascard.Midnight_map_check.check_composition_source } in
    let fallback ~filename ~source =
      match Cabol_pascard.Midnight_syntax.parse ~filename source with
      | Ok program -> Cabol_pascard.Midnight_check.check program
      | Error _ -> Error [] in
    let status = F.run ~composition_source ~map_source ~check_source:fallback ["check"; path] in
    assert_true (status = 0) "guarded Field CLI check must accept the composed source")

let test_field_guarded_negative () =
  let wrong_domain = replace_once field_guarded_insert_unit_source
    "\"bboard:pk:\"" "\"bboard:xx:\"" in
  assert_true (List.mem "PASCARD-C3-GUARD" (composition_codes wrong_domain))
    "Field wrong domain separator refused";
  let wrong_key = replace_once field_guarded_insert_unit_source
    "require derivedKey = accountKey;" "require derivedKey = newCommitment;" in
  assert_true (composition_codes wrong_key <> []) "Field guard against the value parameter refused";
  let reversed = replace_once field_guarded_insert_unit_source
    "params accountKey: Bytes32; newCommitment: Field;"
    "params newCommitment: Field; accountKey: Bytes32;" in
  assert_true (List.mem "PASCARD-C3-KEY" (composition_codes reversed))
    "Field reversed key/value parameters refused on the guarded entry";
  assert_true (List.mem "PASCARD-C3-ENTRY" (composition_codes field_guarded_two_guarded_source))
    "Field double-guarded contract refused";
  assert_true (composition_codes field_guarded_debit_source <> [])
    "Field guarded debit adjustment refused";
  let uint64_guarded_insert = replace_once private_accounting_source
    "MidnightV1.debit(balances, accountKey, amount) with disclosure;"
    "MidnightV1.insert(balances, accountKey, amount) with disclosure;" in
  assert_true (List.mem "PASCARD-C3-ENTRY" (composition_codes uint64_guarded_insert))
    "Uint64 guarded insert still refused"

let uint64_standalone_source = {|program BalanceLedger;
target MidnightZkirV1;
ledger balances: Map<Bytes32, Uint64>;
circuit updateBalance;
params accountKey: Bytes32; newBalance: Uint64;
begin
  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;
end.
|}

let test_uint64_standalone_insert () =
  let checked = check_source_named ~filename:"update_balance.pas" uint64_standalone_source in
  let contract = Map.contract checked in
  let entry = List.find (fun (e : Map.entry) -> e.name = "updateBalance") contract.entries in
  assert_true (entry.result_type = Map.Unit) "Uint64 standalone entry must return Unit";
  (match entry.effects with
   | [Map.Insert_disclosed _] -> ()
   | _ -> fail "Uint64 standalone insert did not lower to a single disclosed insert");
  let with_return_unit =
    replace_once uint64_standalone_source "end." "  return unit\nend." in
  let checked_return_unit = check_source_named ~filename:"update_balance_unit.pas" with_return_unit in
  let entry_return_unit =
    List.find (fun (e : Map.entry) -> e.name = "updateBalance")
      (Map.contract checked_return_unit).entries in
  assert_true (entry_return_unit.result_type = Map.Unit)
    "Uint64 standalone entry with explicit return unit must return Unit";
  (match entry_return_unit.effects with
   | [Map.Insert_disclosed _] -> ()
   | _ -> fail "Uint64 standalone insert with return unit did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Uint64 standalone preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> assert_true (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
         ("Uint64 capability ir_major=" ^ string_of_int ir_major);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         assert_true (List.length rows = 1) ("Uint64 capability circuits ir_major=" ^ string_of_int ir_major);
         assert_true (member "queryShape" (List.hd rows) = Some (`String "insert-unit"))
           ("Uint64 queryShape ir_major=" ^ string_of_int ir_major)
     | None -> fail "Uint64 standalone route omitted capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    let cs = circuits exec in
    assert_true (List.length cs = 1) "Uint64 standalone exec single circuit";
    assert_true (member "returnType" (List.hd cs) = Some (`String "[]"))
      ("Uint64 returnType ir_major=" ^ string_of_int ir_major);
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_true (rows <> []) "Uint64 zkir circuits";
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_true (candidates <> []) "Uint64 zkir candidates";
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_true (List.assoc_opt "major" fields = Some (`Int ir_major)) "Uint64 zkir major"
       | _ -> fail "Uint64 zkir version");
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_true (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
              "Uint64 zkir impact"
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    assert_true (files <> []) "Uint64 candidate files";
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_true (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header) "Uint64 bzkir header"
      | Error error -> fail ("Uint64 bzkir: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let uint64_multi_entry_source = {|program BalanceLedger;
target MidnightZkirV1;
ledger balances: Map<Bytes32, Uint64>;
circuit updateBalance;
params accountKey: Bytes32; newBalance: Uint64;
begin
  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;
end;
circuit insertAndRead;
params accountKey: Bytes32; newBalance: Uint64;
begin
  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit readBalance;
params accountKey: Bytes32;
begin
  return MidnightV1.read(balances, accountKey)
end.
|}

let test_uint64_multi_entry_combined () =
  let checked = check_source_named ~filename:"combined.pas" uint64_multi_entry_source in
  let contract = Map.contract checked in
  assert_true (List.length contract.entries = 3) "combined contract must hold three entries";
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("combined preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> assert_true (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
         ("combined capability ir_major=" ^ string_of_int ir_major);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let shapes = List.sort String.compare (List.filter_map (fun row ->
           match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
         assert_true (shapes = ["insert-present-read"; "insert-unit"; "present-read"])
           ("combined queryShapes ir_major=" ^ string_of_int ir_major)
     | None -> fail "combined route omitted capability"))
    [2; 3]

let () =
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  test_uint64_standalone_insert ();
  test_uint64_multi_entry_combined ();
  test_field_store ();
  test_field_store_negative ();
  test_field_present_read ();
  test_field_insert_present_read ();
  test_field_combined ();
  test_field_negative ();
  test_field_guarded_insert_unit ();
  test_field_guarded_present_read ();
  test_field_guarded_insert_present_read ();
  test_field_guarded_cli_check ();
  test_field_guarded_negative ();
  test_reference_and_spans ();
  test_accounting_adjustments ();
  test_reversed_params_refused_and_read_span ();
  test_prepare_and_native_eligibility ();
  test_renamed_contract_entries_and_cell ();
  test_args_repeated_across_scopes ();
  test_readonly_single_entry ();
  test_repeated_supported_shapes ();
  test_width_and_constant_refusals ();
  test_rejections ();
  test_original_spans ();
  test_selection ();
  test_private_map_composition ();
  test_frontend_cli_routes_c1_through_c5 ();
  test_disclosed_transfer_shapes ();
  test_guarded_transfer_composition ();
  test_private_map_rejects_cross_half_shadowing ();
  test_zkir_v3_map_and_composition ();
  print_endline "PasCard Midnight map: typed Map<Bytes32,Uint64> admission and rejection controls passed"
