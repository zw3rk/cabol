let fail message = failwith message
let check condition message = if not condition then fail message

(* Dune runs test binaries with a build directory as cwd (_build/default for
   custom test actions, the test's own build dir otherwise), so repo-relative
   fixtures cannot assume a workspace-root cwd. Anchor reads at the workspace
   root instead: honor DUNE_SOURCEROOT when it points at a checkout, else walk
   up from the cwd to the directory containing dune-project. Display names
   stay repo-relative; only the OS-level open is anchored. *)
let workspace_root () =
  let is_root dir = Sys.file_exists (Filename.concat dir "dune-project") in
  match Sys.getenv_opt "DUNE_SOURCEROOT" with
  | Some dir when is_root dir -> dir
  | _ ->
      let rec walk dir =
        if is_root dir then dir
        else
          let parent = Filename.dirname dir in
          if parent = dir then Sys.getcwd () else walk parent
      in
      walk (Sys.getcwd ())

let repo_file rel =
  let candidate = Filename.concat (workspace_root ()) rel in
  if Sys.file_exists candidate then candidate else rel

let fixture = "test/golden/midnight/map_read_js/map_read_js.cabol"
let read_file path =
  let channel = open_in_bin (repo_file path) in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))
let read_json path = Yojson.Safe.from_file (repo_file path)
let parse_ir ?(filename = fixture) ?(source = read_file fixture) () =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error error -> fail (Cabol_parser.Parse.format_error error)
  | Ok program -> Cabol_midnight.Midnight_ir.lower_program program
let checked ir =
  match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
  | Cabol_midnight.Cabol_map_adapter.Checked checked -> checked
  | Cabol_midnight.Cabol_map_adapter.Invalid diagnostics ->
      fail ("map input rejected: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Map_input.code) diagnostics))
  | Cabol_midnight.Cabol_map_adapter.Outside_subset -> fail "fixture fell outside map input slice"

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let str = function `String s -> s | _ -> ""
let circuits exec = member "circuits" exec |> Option.fold ~none:[] ~some:list
let body circuit = member "body" circuit |> Option.fold ~none:[] ~some:list
let step row = member "step" row |> Option.fold ~none:"" ~some:str

let test_authentic_cabol_roundtrip () =
  let original_ir = parse_ir () in
  let input = checked original_ir in
  let contract = Cabol_midnight.Map_input.contract input in
  check (contract.frontend = "cabol") "CABOL frontend provenance was lost";
  check (contract.target = Cabol_midnight.Map_input.Midnight_zkir_v1) "target was not checked/preserved";
  check (List.length contract.entries = 2) "fixture entries were not retained";
  let prepared = match Cabol_midnight.Product_service.prepare_map input with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("public map preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
  (match Cabol_midnight.Product_service.map_capability prepared with
   | Some cap -> check (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
       "C1 map capability did not survive the public product route"
   | None -> fail "public product route omitted its admitted C1 map capability");
  let expected_exec = read_json "test/golden/midnight/map_read_js/contract.midnight-exec.json.golden" in
  check (exec = expected_exec)
    "typed CABOL route changed the established C1 execution/native shape";
  let native_of ir = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0 ir in
  check (native_of (Cabol_midnight.Product_service.ir prepared) = native_of original_ir)
    "typed CABOL lowering changed the official native IR candidate";
  let descriptors = member "descriptors" exec |> Option.fold ~none:[] ~some:list in
  let uint64 = List.find (fun d -> member "compactType" d = Some (`String "Uint<64>")) descriptors in
  check (member "max" uint64 = Some (`String "18446744073709551615"))
    "native public Uint<64> descriptor was narrowed to the CABOL picture";
  let cs = circuits exec in
  check (List.length cs = 2) "legacy lowering lost a map circuit";
  let insert = List.find (fun c -> member "sourceName" c = Some (`String "INSERT-AND-READ")) cs in
  let read = List.find (fun c -> member "sourceName" c = Some (`String "READ-BALANCE")) cs in
  let inserted_steps = List.map step (body insert) in
  check (List.filter (fun s -> s = "query-map-insert") inserted_steps |> List.length = 1)
    ("disclosed insertion did not lower through the authentic legacy path: " ^ String.concat "," inserted_steps ^ "
" ^ Yojson.Safe.pretty_to_string exec);
  check (List.filter (fun row -> step row = "query-map-read") (body insert) |> List.length = 1)
    "insert circuit did not read back the inserted value";
  check (List.filter (fun row -> step row = "query-map-read") (body read) |> List.length = 1)
    "read-only circuit did not remain a single map read";
  let abi = Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared) in
  let legacy_abi = Yojson.Safe.from_string (Cabol_midnight.Backend.product_abi original_ir) in
  let abi_without_provenance = match abi with
    | `Assoc fields -> `Assoc (List.remove_assoc "frontendProvenance" fields)
    | _ -> `Null in
  check (abi_without_provenance = legacy_abi)
    "typed lowering changed source-derived ABI metadata beyond added provenance";
  let provenance = member "frontendProvenance" abi |> Option.value ~default:`Null in
  check (member "format" provenance = Some (`String "cabol-midnight-map-input-v1"))
    "typed format ID is absent from provenance";
  let entries = member "entries" provenance |> Option.fold ~none:[] ~some:list in
  check (List.map (fun e -> member "body" e |> Option.fold ~none:[] ~some:list |> List.length) entries = [2; 1]
         || List.map (fun e -> member "body" e |> Option.fold ~none:[] ~some:list |> List.length) entries = [1; 2])
    "typed provenance omitted operation trees";
  let rec has_expression_spans = function
    | `Assoc fields ->
        let node = List.mem_assoc "kind" fields in
        (not node || List.mem_assoc "span" fields)
        && List.for_all (fun (_, value) -> has_expression_spans value) fields
    | `List values -> List.for_all has_expression_spans values
    | _ -> true
  in
  check (has_expression_spans provenance) "typed provenance omitted source spans on nested expressions"

let test_invalid_nested_expression_span_is_reported () =
  let module I = Cabol_midnight.Map_input in
  let original = I.contract (checked (parse_ir ())) in
  let bad_span = { I.filename = ""; line_start = 0; col_start = 4; line_end = 0; col_end = 10 } in
  let entries = List.map (fun (entry : I.entry) ->
    if entry.name <> "READ-BALANCE" then entry else
      let effects = List.map (function
        | I.Return_uint64 { value = I.Map_read read; span } ->
            I.Return_uint64 { value = I.Map_read { read with span = bad_span }; span }
        | statement -> statement) entry.effects in
      { entry with effects }) original.entries in
  let malformed = { original with entries } in
  match I.check malformed with
  | Ok _ -> fail "invalid nested map-read span was admitted"
  | Error diagnostics ->
      let error = List.find (fun (d : I.diagnostic) -> d.code = "MIDNIGHT-SPAN") diagnostics in
      check (error.span = bad_span) "nested expression span diagnostic lost its original location"

let test_refuses_discarded_legacy_metadata () =
  let ir = parse_ir () in
  let map = List.find (fun (d : Cabol_midnight.Midnight_ir.declaration) -> d.map_of <> None) ir.declarations in
  let changed = { map with value = Some (Cabol_common.Ast.OpInteger 1) } in
  let ir = { ir with declarations = List.map (fun (d : Cabol_midnight.Midnight_ir.declaration) -> if d.compact_name = map.compact_name then changed else d) ir.declarations } in
  match Cabol_midnight.Cabol_map_adapter.of_ir ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
  | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
  | _ -> fail "map initializer was silently discarded"

let test_target_and_return_shape_are_refused () =
  let ir = parse_ir () in
  let map = List.find (fun (d : Cabol_midnight.Midnight_ir.declaration) -> d.map_of <> None) ir.declarations in
  let repeated = { map with occurs = Some (1, None) } in
  let ir_occurs = { ir with declarations = List.map (fun (d : Cabol_midnight.Midnight_ir.declaration) ->
    if d.compact_name = map.compact_name then repeated else d) ir.declarations } in
  (match Cabol_midnight.Cabol_map_adapter.of_ir ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir_occurs with
   | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
   | _ -> fail "map OCCURS metadata was silently discarded");
  (match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:(Cabol_midnight.Map_input.Unsupported_target "unknown") ir with
   | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
   | _ -> fail "unsupported target was accepted");
  let first = List.hd ir.circuits in
  let ir = { ir with circuits = { first with return_type = "[]" } :: List.tl ir.circuits } in
  match Cabol_midnight.Cabol_map_adapter.of_ir ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
  | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
  | _ -> fail "incompatible circuit return type was silently normalized"

let test_cabol_adapter_refuses_inconsistent_projection () =
  let module M = Cabol_midnight.Midnight_ir in
  let ir = parse_ir () in
  let circuit = List.find (fun (c : M.circuit) -> c.public_args <> []) ir.circuits in
  let argument = List.find (fun (d : M.declaration) -> d.value_type.compact_type = "Uint<64>") circuit.public_args in
  let altered_argument = { argument with value_type = {
    M.picture = Some "X(32)"; usage = Some Cabol_common.Ast.OctetVector; compact_type = "Bytes<32>" } } in
  (match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
   | Cabol_midnight.Cabol_map_adapter.Checked _ -> ()
   | _ -> fail "baseline CABOL public argument projection was not accepted");
  let altered_circuit = { circuit with public_args = List.map (fun (d : M.declaration) ->
    if d.compact_name = argument.compact_name then altered_argument else d) circuit.public_args } in
  let altered_ir = { ir with circuits = List.map (fun (c : M.circuit) ->
    if c.compact_name = circuit.compact_name then altered_circuit else c) ir.circuits } in
  (match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 altered_ir with
   | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
   | _ -> fail "public argument projection with inconsistent type was accepted");
  let byte_arg = List.find (fun (d : M.declaration) -> d.storage = M.Linkage) ir.declarations in
  let unsupported = { byte_arg with value_type = { byte_arg.value_type with usage = None } } in
  let malformed_ir = { ir with declarations = List.map (fun (d : M.declaration) ->
    if d.compact_name = byte_arg.compact_name then unsupported else d) ir.declarations } in
  match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 malformed_ir with
  | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
  | _ -> fail "unsupported CABOL declaration metadata escaped subset refusal"

let test_entry_scoped_source_names_get_distinct_native_names () =
  let module I = Cabol_midnight.Map_input in
  let span line = { I.filename = "scoped.cabol"; line_start = line; col_start = 0; line_end = line; col_end = 20 } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = { I.id = id 0; name = "BALANCES"; value_type = I.Map_bytes32_uint64;
    storage = I.Public_ledger; initial_value = I.Empty_map;
    source_metadata = None; span = span 1 } in
  let key1 = { I.id = id 1; name = "KEY"; value_type = I.Bytes32; storage = I.Public_argument;
    initial_value = I.No_initial_value;
    source_metadata = Some { I.group_path = []; picture = Some "X(32)"; usage = Some "OCTET-VECTOR" }; span = span 2 } in
  let key2 = { I.id = id 2; name = "KEY"; value_type = I.Bytes32; storage = I.Public_argument;
    initial_value = I.No_initial_value;
    source_metadata = Some { I.group_path = []; picture = Some "X(32)"; usage = Some "OCTET-VECTOR" }; span = span 3 } in
  let key3 = { I.id = id 5; name = "KEY__P1"; value_type = I.Bytes32; storage = I.Public_argument;
    initial_value = I.No_initial_value; source_metadata = None; span = span 4 } in
  let entry (key : I.declaration) ordinal line = {
    I.id = id ordinal; name = "READ-" ^ string_of_int ordinal; arguments = [key.I.id];
    effects = [I.Return_uint64 { value = I.Map_read { map = map.I.id;
      key = I.Reference (key.I.id, span line); span = span line }; span = span line }];
    result_type = I.Uint64; span = span line } in
  let source = { I.frontend = "test"; name = "SCOPED"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = []; declarations = [map; key1; key2; key3];
    entries = [entry key1 3 4; entry key2 4 5; entry key3 6 6]; span = span 1 } in
  match I.check source with
  | Error _ -> fail "scoped public argument names were rejected"
  | Ok checked ->
      let prepared = match Cabol_midnight.Product_service.prepare_map checked with
        | Ok prepared -> prepared
        | Error _ -> fail "scoped input did not survive public map preparation" in
      let lowered = Cabol_midnight.Product_service.ir prepared in
      let names = List.map (fun c -> (List.hd c.Cabol_midnight.Midnight_ir.public_args).compact_name) lowered.circuits in
      check (List.length (List.sort_uniq String.compare names) = 3)
        "entry-scoped references were lowered to one colliding native name";
      check ((List.hd (List.hd lowered.circuits).public_args).source_name = "KEY")
        "original public argument name was not retained";
      let same_entry = { source with entries = [{ (entry key1 7 7) with arguments = [key1.I.id; key2.I.id] }] } in
      match I.check same_entry with
      | Error diagnostics -> check (List.exists (fun (d : I.diagnostic) -> d.code = "MIDNIGHT-ARGUMENT-NAME") diagnostics)
          "same-entry duplicate normalized arguments lacked a targeted diagnostic"
      | Ok _ -> fail "same-entry duplicate normalized argument names were admitted"

let test_default_metadata_keeps_full_uint64_native_eligibility () =
  let module I = Cabol_midnight.Map_input in
  let span = { I.filename = "default.cabol"; line_start = 1; col_start = 0; line_end = 1; col_end = 24 } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = { I.id = id 0; name = "BALANCES"; value_type = I.Map_bytes32_uint64;
    storage = I.Public_ledger; initial_value = I.Empty_map; source_metadata = None; span } in
  let key = { I.id = id 1; name = "KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let amount = { I.id = id 2; name = "AMOUNT"; value_type = I.Uint64;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let read = I.Map_read { map = map.I.id; key = ref_ key; span } in
  let entry = { I.id = id 3; name = "INSERT"; arguments = [key.I.id; amount.I.id];
    effects = [I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ amount; span };
      I.Return_uint64 { value = read; span }]; result_type = I.Uint64; span } in
  let input = { I.frontend = "test"; name = "DEFAULT-METADATA"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = []; declarations = [map; key; amount]; entries = [entry]; span } in
  match I.check input with
  | Error diagnostics -> fail ("default metadata was rejected: " ^ String.concat "; " (List.map (fun d -> d.I.code) diagnostics))
  | Ok checked ->
      (match Cabol_midnight.Product_service.prepare_map checked with
       | Error diagnostics -> fail ("default metadata was not native eligible: " ^ String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics))
       | Ok prepared ->
           let lowered = Cabol_midnight.Product_service.ir prepared in
           let amount = List.find (fun (d : Cabol_midnight.Midnight_ir.declaration) -> d.source_name = "AMOUNT") lowered.declarations in
           check (amount.value_type.picture = None && amount.value_type.usage = None)
             "generic Uint64 input acquired a narrowing source picture";
           let exec = Cabol_midnight.Exec_ir_emit.to_yojson lowered in
           let descriptors = member "descriptors" exec |> Option.fold ~none:[] ~some:list in
           check (List.exists (fun d -> member "max" d = Some (`String "18446744073709551615")) descriptors)
             "default metadata narrowed the public Uint64 range")

let test_accounting_source_checked_roundtrip () =
  let module I = Cabol_midnight.Map_input in
  let module M = Cabol_midnight.Midnight_ir in
  let filename = "test/midnight_family/fixtures/map_accounting.cabol" in
  let original = parse_ir ~filename ~source:(read_file filename) () in
  let input = checked original in
  let source = I.contract input in
  check (List.length source.entries = 4) "accounting source lost entries";
  List.iter (fun (name, operation) ->
    let entry = List.find (fun (e : I.entry) -> e.name = name) source.entries in
    match entry.effects with
    | [I.Adjust_disclosed update; I.Return_uint64 _] ->
        check (update.operation = operation) "credit/debit operation was reversed";
        check (update.span.filename = filename) "adjustment lost original source filename";
        (match update.amount with I.Reference _ -> () | _ -> fail "public amount became a computed value")
    | _ -> fail "source arithmetic did not enter the checked adjustment boundary")
    ["CREDIT", I.Credit; "DEBIT", I.Debit];
  let lowered = match Cabol_midnight.Product_service.prepare_map input with
    | Ok prepared -> Cabol_midnight.Product_service.ir prepared
    | Error diagnostics -> fail ("accounting preparation failed: " ^
        String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.message) diagnostics)) in
  List.iter (fun (name, operation, operator) ->
    let entry = List.find (fun (c : M.circuit) -> c.source_name = name) lowered.circuits in
    match entry.body with
    | [M.MapInsert update; M.Return _] ->
        check (update.operation = operation && update.disclosure) "lowering changed disclosed adjustment semantics";
        check (String.contains update.value.compact operator) "lowering omitted the checked arithmetic expression";
        check (String.starts_with ~prefix:"(balances.lookup(" update.value.compact)
          "adjustment does not compute from the actual old map value"
    | _ -> fail "adjustment did not use the shared map lowering")
    ["CREDIT", M.Map_add, '+'; "DEBIT", M.Map_subtract, '-'];
  let provenance = I.provenance input in
  check (member "frontend" provenance = Some (`String "cabol")) "accounting provenance lost frontend"

let test_adjustment_rejects_unbound_or_wrong_key_amount () =
  let module I = Cabol_midnight.Map_input in
  let filename = "test/midnight_family/fixtures/map_accounting.cabol" in
  let source = I.contract (checked (parse_ir ~filename ~source:(read_file filename) ())) in
  let malformed change = { source with entries = List.map (fun (entry : I.entry) ->
    if entry.name <> "CREDIT" then entry else { entry with effects = change entry.effects }) source.entries } in
  let refuses contract = match I.check contract with
    | Error _ -> () | Ok _ -> fail "invalid adjustment amount/key was admitted" in
  refuses (malformed (function
    | [I.Adjust_disclosed update; tail] ->
        [I.Adjust_disclosed { update with amount = update.key }; tail]
    | _ -> fail "missing credit fixture"));
  refuses (malformed (function
    | [I.Adjust_disclosed update; I.Return_uint64 result] ->
        [I.Adjust_disclosed update;
         I.Return_uint64 { result with value = I.Map_read {
           map = update.map; key = update.amount; span = update.span } }]
    | _ -> fail "missing credit fixture"));
  (* Literal entries have only the key argument. Keep this shape valid so an
     argument-list error cannot mask a broken decimal/range check. *)
  let literal_entry value = { source with entries = List.map (fun (entry : I.entry) ->
    if entry.name <> "CREDIT" then entry else
      match entry.effects with
      | [I.Adjust_disclosed update; tail] ->
          { entry with arguments = [List.hd entry.arguments]; effects =
            [I.Adjust_disclosed { update with amount = I.Uint64_literal (value, update.span) }; tail] }
      | _ -> fail "missing credit fixture") source.entries } in
  List.iter (fun value -> match I.check (literal_entry value) with
    | Error diagnostics -> check (List.exists (fun (d : I.diagnostic) -> d.code = "MIDNIGHT-UINT64") diagnostics)
        "invalid decimal was refused without its Uint64 diagnostic"
    | Ok _ -> fail "invalid Uint64 adjustment literal was admitted")
    ["-1"; "18446744073709551616"; "01"];
  List.iter (fun value -> match I.check (literal_entry value) with
    | Ok _ -> ()
    | Error diagnostics -> fail ("valid Uint64 adjustment literal rejected: " ^
        String.concat "; " (List.map (fun (d : I.diagnostic) -> d.code) diagnostics)))
    ["0"; "18446744073709551615"]


let test_field_data_insert_roundtrip () =
  let module I = Cabol_midnight.Map_input in
  let filename = "test/golden/midnight/map_data_insert/map_data_insert.cabol" in
  let source = read_file filename in
  let program = match Cabol_parser.Parse.parse_string ~filename source with
    | Error error -> fail (Cabol_parser.Parse.format_error error)
    | Ok program -> program in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  (match ir.Cabol_midnight.Midnight_ir.circuits with
   | [ circuit ] ->
       check (circuit.return_type = "[]") "Field insert circuit must return Unit []"
   | _ -> fail "MAP-DATA-INSERT must lower to a single circuit");
  let input = checked ir in
  let contract = I.contract input in
  check (List.length contract.entries = 1) "Field insert must have a single entry";
  let entry = List.hd contract.entries in
  check (entry.result_type = I.Unit) "Map<Bytes32, Field> entry must return Unit";
  let rec strip_aux = function
    | `Assoc fields ->
        `Assoc (List.filter_map (fun (k, v) ->
          if k = "frontendProvenance" then None
          else Some (k, strip_aux v)) fields)
    | `List xs -> `List (List.map strip_aux xs)
    | x -> x in
  let strip_provenance = strip_aux in
  let prepared_default = match Cabol_midnight.Product_service.prepare_map input with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("Field insert default preparation failed: " ^
        String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  let lowered_default = Cabol_midnight.Product_service.ir prepared_default in
  let expected_exec = read_json "test/golden/midnight/map_data_insert/contract.midnight-exec.json.golden" in
  check (Cabol_midnight.Exec_ir_emit.to_yojson lowered_default = expected_exec)
    "typed CABOL Field route changed the established execution shape";
  let native_of ~ir_major ir =
    Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0 ~ir_major ir in
  check (native_of ~ir_major:2 lowered_default = native_of ~ir_major:2 ir)
    "typed CABOL Field lowering changed the official native IR candidate";
  check (native_of ~ir_major:3 lowered_default = native_of ~ir_major:3 ir)
    "typed CABOL Field lowering changed the official native IR candidate for ir_major 3";
  let legacy_prepared = match Cabol_midnight.Product_service.prepare_legacy ir with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("Field legacy preparation failed: " ^
        String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  (* The typed route preserves the original EXIT-CIRCUIT statement span via
     Exit_circuit, so sourceMapSpans must match exactly; only
     frontendProvenance is excluded from this parity check. *)
  let abi_stripped = strip_provenance (Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared_default)) in
  let abi_leg = strip_provenance (Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text legacy_prepared)) in
  check (abi_stripped = abi_leg)
    "typed Field lowering changed source-derived ABI metadata beyond added provenance";
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major input with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Field insert preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> check (member "id" cap = Some (`String "c1-map-bytes32-field-v1"))
         ("Field capability mismatch for ir_major=" ^ string_of_int ir_major)
     | None -> fail "Field route omitted its c1-map-bytes32-field-v1 capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    let cs = circuits exec in
    check (List.length cs = 1) "Field exec must have a single circuit";
    let circuit = List.hd cs in
    (match member "returnType" circuit with
     | Some (`String "[]") -> ()
     | _ -> fail ("Field exec returnType must be [] for ir_major=" ^ string_of_int ir_major));
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    check (rows <> []) ("Field zkir circuits missing for ir_major=" ^ string_of_int ir_major);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    check (candidates <> []) ("Field zkir candidates missing for ir_major=" ^ string_of_int ir_major);
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           check (List.assoc_opt "major" fields = Some (`Int ir_major))
             ("Field zkir major mismatch for ir_major=" ^ string_of_int ir_major)
       | _ -> fail "Field zkir version envelope missing");
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            check (List.exists (fun instruction -> member "op" instruction = Some (`String "impact")) instructions)
              ("Field zkir missing impact for ir_major=" ^ string_of_int ir_major)
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    check (files <> []) ("Field zkir candidate files missing for ir_major=" ^ string_of_int ir_major);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          check (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header)
            ("Field bzkir header mismatch for ir_major=" ^ string_of_int ir_major)
      | Error error -> fail ("Field bzkir serialize failed: " ^ error.Cabol_midnight.Zkir_binary_emit.code ^ ":" ^ error.detail))
      files)
    [2; 3]

let test_field_rejects_adjust_and_uint64 () =
  let module I = Cabol_midnight.Map_input in
  let span = { I.filename = "field-negative.cabol"; line_start = 1; col_start = 0; line_end = 1; col_end = 10 } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = { I.id = id 0; name = "REGISTRY"; value_type = I.Map_bytes32_field;
    storage = I.Public_ledger; initial_value = I.Empty_map; source_metadata = None; span } in
  let key = { I.id = id 1; name = "KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let value = { I.id = id 2; name = "VALUE"; value_type = I.Field;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let amount = { I.id = id 3; name = "AMOUNT"; value_type = I.Uint64;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let insert = I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ value; span } in
  let valid = { I.frontend = "test"; name = "FIELD-VALID"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = []; declarations = [map; key; value];
    entries = [{ I.id = id 4; name = "STORE"; arguments = [key.I.id; value.I.id];
      effects = [insert]; result_type = I.Unit; span }]; span } in
  (match I.check valid with
   | Ok _ -> ()
   | Error diagnostics -> fail ("valid Field insert rejected: " ^ String.concat "; " (List.map (fun d -> d.I.code) diagnostics)));
  let adjust = I.Adjust_disclosed { map = map.I.id; key = ref_ key; amount = ref_ value;
    operation = I.Credit; span } in
  let with_adjust = { valid with entries = [{ (List.hd valid.entries) with effects = [adjust] }] } in
  (match I.check with_adjust with
   | Error _ -> ()
   | Ok _ -> fail "Field Adjust_disclosed was admitted");
  let uint64_insert = I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ amount; span } in
  let with_uint64 = { valid with declarations = [map; key; amount];
    entries = [{ (List.hd valid.entries) with arguments = [key.I.id; amount.I.id]; effects = [uint64_insert] }] } in
  (match I.check with_uint64 with
   | Error _ -> ()
   | Ok _ -> fail "Field insert with Uint64 value was admitted")

let test_field_adapter_malformed_outside_subset () =
  let module M = Cabol_midnight.Midnight_ir in
  let filename = "test/golden/midnight/map_data_insert/map_data_insert.cabol" in
  let base = parse_ir ~filename ~source:(read_file filename) () in
  let as_outside label ir =
    match Cabol_midnight.Cabol_map_adapter.of_ir
        ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
    | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
    | _ -> fail ("malformed Field IR admitted: " ^ label) in
  let circuit = List.hd base.M.circuits in
  let one_arg = { circuit with M.public_args = [List.hd circuit.M.public_args] } in
  as_outside "wrong argument count" { base with M.circuits = [one_arg] };
  let uint64_value =
    List.map (fun (d : M.declaration) ->
      if d.M.value_type.M.compact_type = "Field" then
        { d with M.value_type = { d.M.value_type with M.compact_type = "Uint<64>"; M.usage = None } }
      else d) base.M.declarations in
  as_outside "Uint64 value argument" { base with M.declarations = uint64_value };
  let lookup_ret = M.Return
    { value = M.expression "REGISTRY(ACCOUNT-KEY)" "registry.lookup(account_key)";
      value_type = "Field"; loc = circuit.M.loc } in
  let with_read = { circuit with M.body = circuit.M.body @ [lookup_ret] } in
  as_outside "read in body" { base with M.circuits = [with_read] };
  let with_extra_exit =
    { circuit with M.body = circuit.M.body @ [M.ExitCircuit circuit.M.loc] } in
  as_outside "extra exit statement in body" { base with M.circuits = [with_extra_exit] }

let test_uint64_standalone_insert_roundtrip () =
  let module I = Cabol_midnight.Map_input in
  let module M = Cabol_midnight.Midnight_ir in
  let filename = "test/golden/midnight/map_insert_abi/map_insert_abi.cabol" in
  let source = read_file filename in
  let program = match Cabol_parser.Parse.parse_string ~filename source with
    | Error error -> fail (Cabol_parser.Parse.format_error error)
    | Ok program -> program in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  (match ir.M.circuits with
   | [ circuit ] ->
       check (circuit.M.return_type = "[]") "Uint64 standalone insert circuit must return Unit []"
   | _ -> fail "MAP-INSERT-ABI must lower to a single circuit");
  let input = checked ir in
  let contract = I.contract input in
  check (List.length contract.entries = 1) "Uint64 standalone insert must have a single entry";
  let entry = List.hd contract.entries in
  check (entry.I.result_type = I.Unit) "Map<Bytes32, Uint64> standalone insert entry must return Unit";
  (match entry.I.effects with
   | [I.Insert_disclosed _; I.Exit_circuit _] -> ()
   | [I.Insert_disclosed _] -> ()
   | _ -> fail "Uint64 standalone insert did not lower to disclosed insert plus exit");
  let prepared_default = match Cabol_midnight.Product_service.prepare_map input with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("Uint64 standalone default preparation failed: " ^
        String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  check (Cabol_midnight.Product_service.ir prepared_default = ir)
    "typed CABOL Uint64 standalone lowering changed the native IR";
  let expected_exec = read_json "test/golden/midnight/map_insert_abi/contract.midnight-exec.json.golden" in
  check (Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared_default) = expected_exec)
    "typed CABOL Uint64 standalone route changed the established execution shape";
  let native_of ~ir_major ir =
    Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_minor:0 ~ir_major ir in
  check (native_of ~ir_major:2 (Cabol_midnight.Product_service.ir prepared_default) = native_of ~ir_major:2 ir)
    "typed CABOL Uint64 standalone lowering changed the official native IR candidate";
  check (native_of ~ir_major:3 (Cabol_midnight.Product_service.ir prepared_default) = native_of ~ir_major:3 ir)
    "typed CABOL Uint64 standalone lowering changed the official native IR candidate for ir_major 3";
  let legacy_prepared = match Cabol_midnight.Product_service.prepare_legacy ir with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("Uint64 standalone legacy preparation failed: " ^
        String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
  let rec strip_provenance = function
    | `Assoc fields ->
        `Assoc (List.filter_map (fun (k, v) ->
          if k = "frontendProvenance" then None
          else Some (k, strip_provenance v)) fields)
    | `List xs -> `List (List.map strip_provenance xs)
    | x -> x in
  let abi_stripped = strip_provenance (Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared_default)) in
  let abi_leg = strip_provenance (Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text legacy_prepared)) in
  check (abi_stripped = abi_leg)
    "typed Uint64 standalone lowering changed source-derived ABI metadata beyond added provenance";
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major input with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Uint64 standalone preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code ^ ":" ^ d.message) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> check (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
         ("Uint64 standalone capability mismatch for ir_major=" ^ string_of_int ir_major)
     | None -> fail "Uint64 standalone route omitted its c1-map-bytes32-uint64-v1 capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    let cs = circuits exec in
    check (List.length cs = 1) "Uint64 standalone exec must have a single circuit";
    let circuit = List.hd cs in
    (match member "returnType" circuit with
     | Some (`String "[]") -> ()
     | _ -> fail ("Uint64 standalone exec returnType must be [] for ir_major=" ^ string_of_int ir_major));
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    check (rows <> []) ("Uint64 standalone zkir circuits missing for ir_major=" ^ string_of_int ir_major);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    check (candidates <> []) ("Uint64 standalone zkir candidates missing for ir_major=" ^ string_of_int ir_major);
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           check (List.assoc_opt "major" fields = Some (`Int ir_major))
             ("Uint64 standalone zkir major mismatch for ir_major=" ^ string_of_int ir_major)
       | _ -> fail "Uint64 standalone zkir version envelope missing");
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            check (List.exists (fun instruction -> member "op" instruction = Some (`String "impact")) instructions)
              ("Uint64 standalone zkir missing impact for ir_major=" ^ string_of_int ir_major)
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    check (files <> []) ("Uint64 standalone zkir candidate files missing for ir_major=" ^ string_of_int ir_major);
    (if ir_major = 2 then
      let v20_files =
        Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files
          ~ir_minor:0 ~ir_major:2 (Cabol_midnight.Product_service.ir prepared)
      in
      match List.find_opt (fun (name, _, _) -> name = "update_balance") v20_files with
      | None -> fail "Uint64 standalone zkir candidate for update_balance missing"
      | Some (_, _, content) ->
          let golden = read_json "test/golden/midnight/map_insert_abi/zkir.update_balance.zkir.golden" in
          check (Yojson.Safe.from_string content = golden)
            "typed CABOL Uint64 standalone lowering changed the official zkir candidate");
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          check (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header)
            ("Uint64 standalone bzkir header mismatch for ir_major=" ^ string_of_int ir_major)
      | Error error -> fail ("Uint64 standalone bzkir serialize failed: " ^ error.Cabol_midnight.Zkir_binary_emit.code ^ ":" ^ error.detail))
      files)
    [2; 3]


let test_uint64_multi_entry_combined () =
  let module I = Cabol_midnight.Map_input in
  let span = { I.filename = "combined.cabol"; line_start = 1; col_start = 0; line_end = 1; col_end = 10 } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = { I.id = id 0; name = "BALANCES"; value_type = I.Map_bytes32_uint64;
    storage = I.Public_ledger; initial_value = I.Empty_map; source_metadata = None; span } in
  let key = { I.id = id 1; name = "KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let value = { I.id = id 2; name = "VALUE"; value_type = I.Uint64;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let update = { I.id = id 3; name = "UPDATE-BALANCE"; arguments = [key.I.id; value.I.id];
    effects = [I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ value; span }];
    result_type = I.Unit; span } in
  let insert_and_read = { I.id = id 4; name = "INSERT-AND-READ"; arguments = [key.I.id; value.I.id];
    effects = [I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ value; span };
      I.Return_uint64 { value = I.Map_read { map = map.I.id; key = ref_ key; span }; span }];
    result_type = I.Uint64; span } in
  let read = { I.id = id 5; name = "READ-BALANCE"; arguments = [key.I.id];
    effects = [I.Return_uint64 { value = I.Map_read { map = map.I.id; key = ref_ key; span }; span }];
    result_type = I.Uint64; span } in
  let contract = { I.frontend = "test"; name = "COMBINED"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = []; declarations = [map; key; value];
    entries = [update; insert_and_read; read]; span } in
  let input = match I.check contract with
    | Ok input -> input
    | Error diagnostics -> fail ("combined contract rejected: " ^
        String.concat "; " (List.map (fun d -> d.I.code) diagnostics)) in
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major input with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("combined preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> check (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
         ("combined capability mismatch for ir_major=" ^ string_of_int ir_major);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let shapes = List.sort String.compare (List.filter_map (fun row ->
           match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
         check (shapes = ["insert-present-read"; "insert-unit"; "present-read"])
           ("combined queryShapes mismatch for ir_major=" ^ string_of_int ir_major)
     | None -> fail "combined route omitted its c1-map-bytes32-uint64-v1 capability");
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    check (rows <> []) ("combined zkir circuits missing for ir_major=" ^ string_of_int ir_major);
    check (List.length rows = 3) ("combined zkir must hold three circuits for ir_major=" ^ string_of_int ir_major);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    check (List.length candidates = 3) ("combined zkir candidates missing for ir_major=" ^ string_of_int ir_major);
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
    check (List.length files = 3) ("combined zkir candidate files missing for ir_major=" ^ string_of_int ir_major);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          check (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header)
            ("combined bzkir header mismatch for ir_major=" ^ string_of_int ir_major)
      | Error error -> fail ("combined bzkir serialize failed: " ^ error.Cabol_midnight.Zkir_binary_emit.code ^ ":" ^ error.detail))
      files)
    [2; 3]

let field_decls span =
  let module I = Cabol_midnight.Map_input in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let map = { I.id = id 0; name = "REGISTRY"; value_type = I.Map_bytes32_field;
    storage = I.Public_ledger; initial_value = I.Empty_map; source_metadata = None; span } in
  let key = { I.id = id 1; name = "KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let value = { I.id = id 2; name = "VALUE"; value_type = I.Field;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  (map, key, value)

let test_field_present_read_insert_read_and_combined () =
  let module I = Cabol_midnight.Map_input in
  let span = { I.filename = "field-shapes.cabol"; line_start = 1; col_start = 0; line_end = 1; col_end = 10 } in
  let (map, key, value) = field_decls span in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let read = I.Map_read { map = map.I.id; key = ref_ key; span } in
  let store = { I.id = { I.frontend = "test"; ordinal = 3 }; name = "STORE-REGISTRY";
    arguments = [key.I.id; value.I.id];
    effects = [I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ value; span }];
    result_type = I.Unit; span } in
  let insert_and_read = { I.id = { I.frontend = "test"; ordinal = 4 }; name = "INSERT-AND-READ";
    arguments = [key.I.id; value.I.id];
    effects = [I.Insert_disclosed { map = map.I.id; key = ref_ key; value = ref_ value; span };
      I.Return_field { value = read; span }];
    result_type = I.Field; span } in
  let read_entry = { I.id = { I.frontend = "test"; ordinal = 5 }; name = "READ-REGISTRY";
    arguments = [key.I.id];
    effects = [I.Return_field { value = read; span }];
    result_type = I.Field; span } in
  let contract_of decls entries = { I.frontend = "test"; name = "FIELD-SHAPES"; target = I.Midnight_zkir_v1;
    map = map.I.id; additional_maps = []; declarations = decls;
    entries; span } in
  let check_shapes label decls entries expected =
    match I.check (contract_of decls entries) with
    | Error diagnostics -> fail (label ^ " rejected: " ^
        String.concat "; " (List.map (fun d -> d.I.code) diagnostics))
    | Ok input ->
        let prepared = match Cabol_midnight.Product_service.prepare_map input with
          | Ok prepared -> prepared
          | Error diagnostics -> fail (label ^ " preparation failed: " ^
              String.concat "; " (List.map (fun d -> d.Cabol_midnight.Checked_input.code) diagnostics)) in
        (match Cabol_midnight.Product_service.map_capability prepared with
         | Some cap ->
             check (member "id" cap = Some (`String "c1-map-bytes32-field-v1")) (label ^ ": capability id mismatch");
             check (member "valueWidth" cap = Some (`Int 32)) (label ^ ": valueWidth must be 32");
             let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
             let shapes = List.sort String.compare (List.filter_map (fun row ->
               match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
             check (shapes = expected) (label ^ ": queryShapes mismatch: " ^ String.concat "," shapes)
         | None -> fail (label ^ ": field capability missing"));
        let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
        let cs = circuits exec in
        check (List.length cs = List.length expected) (label ^ ": exec circuit count mismatch");
        List.iter (fun circuit ->
          match member "sourceName" circuit with
          | Some (`String "READ-REGISTRY") | Some (`String "INSERT-AND-READ") ->
              check (member "returnType" circuit = Some (`String "Field")) (label ^ ": Field returnType lost");
              (match member "returnDescriptor" circuit with
               | Some (`String _) -> ()
               | _ -> fail (label ^ ": Field returnDescriptor missing"))
          | _ ->
              check (member "returnType" circuit = Some (`String "[]")) (label ^ ": Unit returnType lost")) cs in
  check_shapes "field present-read" [map; key] [read_entry] ["present-read"];
  check_shapes "field insert-present-read" [map; key; value] [insert_and_read] ["insert-present-read"];
  check_shapes "field insert-unit" [map; key; value] [store] ["insert-unit"];
  check_shapes "field combined" [map; key; value] [store; insert_and_read; read_entry]
    ["insert-present-read"; "insert-unit"; "present-read"]

let test_field_cabol_three_shapes_roundtrip () =
  let parse source name =
    match Cabol_parser.Parse.parse_string ~filename:(name ^ ".cabol") source with
    | Error error -> fail (Cabol_parser.Parse.format_error error)
    | Ok program -> Cabol_midnight.Midnight_ir.lower_program program in
  let field_contract label source expected_entries =
    let ir = parse source label in
    match Cabol_midnight.Cabol_map_adapter.of_ir
        ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 ir with
    | Cabol_midnight.Cabol_map_adapter.Checked checked ->
        let contract = Cabol_midnight.Map_input.contract checked in
        check (List.length contract.entries = List.length expected_entries)
          (label ^ ": entry count mismatch");
        List.iter (fun (name, result_type, ops) ->
          let entry = List.find (fun (e : Cabol_midnight.Map_input.entry) -> e.name = name)
            contract.entries in
          check (entry.result_type = result_type) (label ^ " " ^ name ^ ": result type mismatch");
          check (List.length entry.effects = ops) (label ^ " " ^ name ^ ": effect count mismatch"))
          expected_entries;
        checked
    | Cabol_midnight.Cabol_map_adapter.Invalid diagnostics ->
        fail (label ^ " rejected: " ^ String.concat "; "
          (List.map (fun d -> d.Cabol_midnight.Map_input.code) diagnostics))
    | Cabol_midnight.Cabol_map_adapter.Outside_subset -> fail (label ^ " fell outside map subset") in
  let read_only = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-READ-ONLY.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT READ-REGISTRY USING ACCOUNT-KEY.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT FIELD-READ-ONLY.
|} in
  let insert_and_read = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-INSERT-READ.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  PAYLOAD USAGE DATA.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT INSERT-AND-READ USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT FIELD-INSERT-READ.
|} in
  let multi = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-MULTI.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  PAYLOAD USAGE DATA.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
PROCEDURE DIVISION.
ENTRY-POINT STORE-REGISTRY USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK.
ENTRY-POINT INSERT-AND-READ USING ACCOUNT-KEY PAYLOAD.
    MOVE PAYLOAD TO REGISTRY(ACCOUNT-KEY) WITH DISCLOSURE.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
ENTRY-POINT READ-REGISTRY USING ACCOUNT-KEY.
    GOBACK RETURNING REGISTRY(ACCOUNT-KEY).
END CONTRACT FIELD-MULTI.
|} in
  let via_move = {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-MOVE-READ.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
LEDGER-STORAGE SECTION.
01  REGISTRY MAP-OF BYTESTRING TO DATA.
LINKAGE SECTION.
01  RUN-INPUTS.
    05  PAYLOAD USAGE DATA.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
    05  RESULT USAGE DATA.
PROCEDURE DIVISION.
ENTRY-POINT READ-VIA-MOVE USING ACCOUNT-KEY.
    MOVE REGISTRY(ACCOUNT-KEY) TO RESULT.
    GOBACK RETURNING RESULT.
END CONTRACT FIELD-MOVE-READ.
|} in
  let module I = Cabol_midnight.Map_input in
  ignore (field_contract "field present-read" read_only
    ["READ-REGISTRY", I.Field, 1]);
  ignore (field_contract "field insert-present-read" insert_and_read
    ["INSERT-AND-READ", I.Field, 2]);
  ignore (field_contract "field multi" multi
    ["STORE-REGISTRY", I.Unit, 2; "INSERT-AND-READ", I.Field, 2; "READ-REGISTRY", I.Field, 1]);
  (* MOVE-to-local followed by GOBACK RETURNING the local stays outside the
     subset, exactly like the C1 Map<Bytes<32>, Uint<64>> path. *)
  (match Cabol_midnight.Cabol_map_adapter.of_ir
      ~target:Cabol_midnight.Map_input.Midnight_zkir_v1 (parse via_move "via-move") with
  | Cabol_midnight.Cabol_map_adapter.Outside_subset -> ()
  | _ -> fail "field MOVE-to-local read was admitted")

let test_field_shape_rejections () =
  let module I = Cabol_midnight.Map_input in
  let span = { I.filename = "field-negative.cabol"; line_start = 1; col_start = 0; line_end = 1; col_end = 10 } in
  let id ordinal = { I.frontend = "test"; ordinal } in
  let field_map = { I.id = id 0; name = "REGISTRY"; value_type = I.Map_bytes32_field;
    storage = I.Public_ledger; initial_value = I.Empty_map; source_metadata = None; span } in
  let uint_map = { I.id = id 0; name = "BALANCES"; value_type = I.Map_bytes32_uint64;
    storage = I.Public_ledger; initial_value = I.Empty_map; source_metadata = None; span } in
  let key = { I.id = id 1; name = "KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let key2 = { I.id = id 5; name = "OTHER-KEY"; value_type = I.Bytes32;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let field_value = { I.id = id 2; name = "VALUE"; value_type = I.Field;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let uint_value = { I.id = id 2; name = "VALUE"; value_type = I.Uint64;
    storage = I.Public_argument; initial_value = I.No_initial_value; source_metadata = None; span } in
  let ref_ (d : I.declaration) = I.Reference (d.I.id, span) in
  let refuses label contract =
    match I.check contract with
    | Error _ -> ()
    | Ok _ -> fail (label ^ " was admitted") in
  (* Return_uint64 on a Map<Bytes<32>, Field> ledger. *)
  refuses "Return_uint64 on Field ledger"
    { I.frontend = "test"; name = "FIELD-U64"; target = I.Midnight_zkir_v1;
      map = field_map.I.id; additional_maps = [];
      declarations = [field_map; key; field_value];
      entries = [{ I.id = id 3; name = "READ"; arguments = [key.I.id];
        effects = [I.Return_uint64 { value = I.Map_read { map = field_map.I.id;
          key = ref_ key; span }; span }];
        result_type = I.Uint64; span }]; span };
  (* Return_field on a Map<Bytes<32>, Uint<64>> ledger. *)
  refuses "Return_field on Uint64 ledger"
    { I.frontend = "test"; name = "UINT-FIELD"; target = I.Midnight_zkir_v1;
      map = uint_map.I.id; additional_maps = [];
      declarations = [uint_map; key; uint_value];
      entries = [{ I.id = id 3; name = "READ"; arguments = [key.I.id];
        effects = [I.Insert_disclosed { map = uint_map.I.id; key = ref_ key;
          value = ref_ uint_value; span };
          I.Return_field { value = I.Map_read { map = uint_map.I.id;
            key = ref_ key; span }; span }];
        result_type = I.Uint64; span }]; span };
  (* insert-present-read with a mismatched read key. *)
  refuses "Field insert-present-read with mismatched read key"
    { I.frontend = "test"; name = "FIELD-MISMATCH"; target = I.Midnight_zkir_v1;
      map = field_map.I.id; additional_maps = [];
      declarations = [field_map; key; key2; field_value];
      entries = [{ I.id = id 3; name = "INSERT-AND-READ";
        arguments = [key.I.id; field_value.I.id; key2.I.id];
        effects = [I.Insert_disclosed { map = field_map.I.id; key = ref_ key;
          value = ref_ field_value; span };
          I.Return_field { value = I.Map_read { map = field_map.I.id;
            key = ref_ key2; span }; span }];
        result_type = I.Field; span }]; span };
  (* insert-present-read with reversed [Field; Bytes32] argument order. *)
  refuses "Field insert-present-read with reversed argument order"
    { I.frontend = "test"; name = "FIELD-REVERSED"; target = I.Midnight_zkir_v1;
      map = field_map.I.id; additional_maps = [];
      declarations = [field_map; key; field_value];
      entries = [{ I.id = id 3; name = "INSERT-AND-READ";
        arguments = [field_value.I.id; key.I.id];
        effects = [I.Insert_disclosed { map = field_map.I.id; key = ref_ key;
          value = ref_ field_value; span };
          I.Return_field { value = I.Map_read { map = field_map.I.id;
            key = ref_ key; span }; span }];
        result_type = I.Field; span }]; span };
  (* Checked arithmetic (read-modify-write) on a Map<Bytes<32>, Field> ledger. *)
  refuses "Adjust_disclosed on Field ledger"
    { I.frontend = "test"; name = "FIELD-RMW"; target = I.Midnight_zkir_v1;
      map = field_map.I.id; additional_maps = [];
      declarations = [field_map; key; field_value];
      entries = [{ I.id = id 3; name = "CREDIT";
        arguments = [key.I.id; field_value.I.id];
        effects = [I.Adjust_disclosed { map = field_map.I.id; key = ref_ key;
          amount = ref_ field_value; operation = I.Credit; span };
          I.Return_field { value = I.Map_read { map = field_map.I.id;
            key = ref_ key; span }; span }];
        result_type = I.Field; span }]; span }

let () =
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  test_uint64_multi_entry_combined ();
  test_field_present_read_insert_read_and_combined ();
  test_field_cabol_three_shapes_roundtrip ();
  test_field_shape_rejections ();
  test_authentic_cabol_roundtrip ();
  test_invalid_nested_expression_span_is_reported ();
  test_refuses_discarded_legacy_metadata ();
  test_target_and_return_shape_are_refused ();
  test_cabol_adapter_refuses_inconsistent_projection ();
  test_entry_scoped_source_names_get_distinct_native_names ();
  test_default_metadata_keeps_full_uint64_native_eligibility ();
  test_accounting_source_checked_roundtrip ();
  test_adjustment_rejects_unbound_or_wrong_key_amount ();
  test_field_data_insert_roundtrip ();
  test_field_rejects_adjust_and_uint64 ();
  test_field_adapter_malformed_outside_subset ();
  test_uint64_standalone_insert_roundtrip ()
