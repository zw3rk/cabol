open OUnit2
module MC = Cabol_adabasic.Midnight_map_check
module AA = Cabol_adabasic.Adabasic
module BC = Cabol_adabasic.Midnight_check
module M = Cabol_midnight.Map_input
module CI = Cabol_midnight.Checked_input
module PS = Cabol_midnight.Product_service
module F = Cabol_midnight_frontend.Frontend_cli

let fixture_path = "test/midnight_family/fixtures/map_balance.abas"
let accounting_path = "test/midnight_family/fixtures/map_accounting.abas"
let boolean_path = "test/midnight_family/fixtures/boolean_transition.abas"
let privacy_path = "test/midnight_family/fixtures/privacy_bulletin_board.abas"
let composition_path = "test/midnight_family/fixtures/map_private_accounting.abas"
let transfer_path = "test/midnight_family/fixtures/map_transfer.abas"
let cross_transfer_path = "test/midnight_family/fixtures/map_cross_cell_transfer.abas"
let guarded_transfer_path = "test/midnight_family/fixtures/map_private_transfer.abas"
let guarded_cross_transfer_path = "test/midnight_family/fixtures/map_private_cross_cell_transfer.abas"

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let replace_once source before after =
  let before_length = String.length before in
  let source_length = String.length source in
  let rec find index =
    if index + before_length > source_length then
      assert_failure ("fixture text not found: " ^ before)
    else if String.sub source index before_length = before then
      String.sub source 0 index ^ after
      ^ String.sub source (index + before_length)
          (source_length - index - before_length)
    else find (index + 1)
  in
  find 0

let replace_all source before after =
  if before = "" then invalid_arg "replace_all requires nonempty text";
  let buffer = Buffer.create (String.length source) in
  let rec scan index =
    if index >= String.length source then ()
    else if index + String.length before <= String.length source
            && String.sub source index (String.length before) = before then (
      Buffer.add_string buffer after;
      scan (index + String.length before))
    else (
      Buffer.add_char buffer source.[index];
      scan (index + 1))
  in
  scan 0;
  Buffer.contents buffer

let fixture = lazy (read fixture_path)
let composition_fixture = lazy (read composition_path)
let transfer_fixture = lazy (read transfer_path)
let cross_transfer_fixture = lazy (read cross_transfer_path)
let guarded_transfer_fixture = lazy (read guarded_transfer_path)
let guarded_cross_transfer_fixture = lazy (read guarded_cross_transfer_path)

let check_composition_prepared source =
  match MC.check_composition_source ~filename:composition_path ~source with
  | Error diagnostics ->
      let messages = List.map (fun (d : CI.diagnostic) ->
        Printf.sprintf "%s: %s" d.CI.code d.CI.message) diagnostics in
      assert_failure (String.concat "\n" messages)
  | Ok checked ->
      (match PS.prepare_map_privacy checked with
       | Ok prepared -> prepared
       | Error diagnostics ->
           let messages = List.map (fun (d : CI.diagnostic) ->
             Printf.sprintf "%s: %s" d.CI.code d.CI.message) diagnostics in
           assert_failure (String.concat "\n" messages))

let check_composition_ok source = ignore (check_composition_prepared source)

let check_composition_error source =
  match MC.check_composition_source ~filename:composition_path ~source with
  | Error diagnostics -> diagnostics
  | Ok _ -> assert_failure "expected AdaBasic map/privacy composition refusal"

let check_ok ?(filename = fixture_path) source =
  match MC.check_source ~filename ~source with
  | Ok checked -> checked
  | Error diagnostics ->
      let messages = List.map (fun (d : CI.diagnostic) ->
        Printf.sprintf "%s: %s" d.CI.code d.CI.message) diagnostics in
      assert_failure (String.concat "\n" messages)

let check_error ?(filename = "bad.abas") source =
  match MC.check_source ~filename ~source with
  | Error diagnostics -> diagnostics
  | Ok _ -> assert_failure "expected AdaBasic map rejection"

let has_code code diagnostics =
  List.exists (fun (d : CI.diagnostic) -> String.equal d.CI.code code) diagnostics

let find_entry contract name =
  List.find (fun (e : M.entry) -> e.M.name = name)
    (M.contract contract).M.entries

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let str = function `String s -> s | _ -> ""
let circuits exec = member "circuits" exec |> Option.fold ~none:[] ~some:list
let body circuit = member "body" circuit |> Option.fold ~none:[] ~some:list
let step row = member "step" row |> Option.fold ~none:"" ~some:str

(* The approved fixture with every name replaced: admission follows
   resolved typed declarations, never fixture spellings. Argument names
   recur across entries with distinct declaration IDs. *)
let renamed = {|CONTRACT Vault
TARGET MidnightZkirV1
LEDGER Store AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR PutAndGet
    ARGUMENT Id AS BYTES32
    ARGUMENT Amount AS UINT64
    WRITE Store(Id) := Amount WITH DISCLOSURE
    RETURN Store(Id)
END VALIDATOR
VALIDATOR Get
    ARGUMENT Id AS BYTES32
    RETURN Store(Id)
END VALIDATOR
END CONTRACT
|}

let readonly_single = {|CONTRACT Solo
TARGET MidnightZkirV1
LEDGER Cells AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR Fetch
    ARGUMENT K AS BYTES32
    RETURN Cells(K)
END VALIDATOR
END CONTRACT
|}

(* Any nonempty set of supported shapes is legal, including repeats. *)
let repeated_shapes = {|CONTRACT Multi
TARGET MidnightZkirV1
LEDGER Tab AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR FirstPut
    ARGUMENT K AS BYTES32
    ARGUMENT V AS UINT64
    WRITE Tab(K) := V WITH DISCLOSURE
    RETURN Tab(K)
END VALIDATOR
VALIDATOR SecondPut
    ARGUMENT K AS BYTES32
    ARGUMENT V AS UINT64
    WRITE Tab(K) := V WITH DISCLOSURE
    RETURN Tab(K)
END VALIDATOR
VALIDATOR FirstGet
    ARGUMENT K AS BYTES32
    RETURN Tab(K)
END VALIDATOR
VALIDATOR SecondGet
    ARGUMENT K AS BYTES32
    RETURN Tab(K)
END VALIDATOR
END CONTRACT
|}

let ordinary_program = {|PROGRAM Main
DIM flag AS BOOLEAN
flag = FALSE
END PROGRAM
|}

let test_fixture_complete _ =
  let checked = check_ok (Lazy.force fixture) in
  let contract = M.contract checked in
  assert_equal "adabasic" contract.M.frontend;
  assert_equal M.Midnight_zkir_v1 contract.M.target;
  assert_equal "BalanceMap" contract.M.name;
  assert_equal 4 (List.length contract.M.declarations);
  assert_equal 2 (List.length contract.M.entries);
  let map_decl = List.find (fun (d : M.declaration) ->
    d.M.storage = M.Public_ledger) contract.M.declarations in
  assert_equal "Balances" map_decl.M.name;
  assert_equal M.Map_bytes32_uint64 map_decl.M.value_type;
  assert_equal M.Empty_map map_decl.M.initial_value;
  assert_equal None map_decl.M.source_metadata;
  let args = List.filter (fun (d : M.declaration) ->
    d.M.storage = M.Public_argument) contract.M.declarations in
  assert_equal 3 (List.length args);
  List.iter (fun (d : M.declaration) ->
    assert_equal M.No_initial_value d.M.initial_value;
    assert_equal None d.M.source_metadata) args;
  let key_decls = List.filter (fun (d : M.declaration) ->
    d.M.name = "AccountKey") args in
  assert_equal 2 (List.length key_decls);
  assert_bool "cross-entry key names share one ID"
    ((List.nth key_decls 0).M.id <> (List.nth key_decls 1).M.id);
  let insert = find_entry checked "InsertAndRead" in
  let read = find_entry checked "ReadBalance" in
  assert_equal M.Uint64 insert.M.result_type;
  assert_equal M.Uint64 read.M.result_type;
  assert_equal 2 (List.length insert.M.arguments);
  assert_equal 1 (List.length read.M.arguments);
  assert_bool "insert and read entries share argument IDs"
    ((List.hd insert.M.arguments) <> (List.hd read.M.arguments));
  (match insert.M.effects with
   | [M.Insert_disclosed { map; key; value; _ };
      M.Return_uint64 { value = M.Map_read { map = read_map; key = read_key; _ }; _ }] ->
       assert_equal map_decl.M.id map;
       assert_equal map_decl.M.id read_map;
       let insert_key = match key with
         | M.Reference (id, _) -> id
         | _ -> assert_failure "insert key must be an argument reference" in
       let insert_value = match value with
         | M.Reference (id, _) -> id
         | _ -> assert_failure "insert value must be an argument reference" in
       let ret_key = match read_key with
         | M.Reference (id, _) -> id
         | _ -> assert_failure "read key must be an argument reference" in
       (* Same insert and read keys resolve by declaration ID. *)
       assert_equal insert_key ret_key;
       assert_equal (List.nth insert.M.arguments 0) insert_key;
       assert_equal (List.nth insert.M.arguments 1) insert_value
   | _ -> assert_failure "insert entry must disclose-insert then same-key read");
  (match read.M.effects with
   | [M.Return_uint64 { value = M.Map_read { map; key; _ }; _ }] ->
       assert_equal map_decl.M.id map;
       (match key with
        | M.Reference (id, _) -> assert_equal (List.hd read.M.arguments) id
        | _ -> assert_failure "read key must be an argument reference")
   | _ -> assert_failure "read entry must hold a single map read");
  assert_equal fixture_path contract.M.span.M.filename;
  List.iter (fun (d : M.declaration) ->
    assert_equal ~msg:("span file: " ^ d.M.name) fixture_path d.M.span.M.filename;
    assert_bool ("span lines: " ^ d.M.name) (d.M.span.M.line_start >= 1))
    contract.M.declarations

let test_accounting_adjustments _ =
  let source = read accounting_path in
  let checked = check_ok ~filename:accounting_path source in
  let contract = M.contract checked in
  let initialize = find_entry checked "Initialize" in
  let credit = find_entry checked "Credit" in
  let debit = find_entry checked "Debit" in
  let read_entry = find_entry checked "ReadBalance" in
  (match initialize.M.effects with
   | [M.Insert_disclosed _; M.Return_uint64 _] -> ()
   | _ -> assert_failure "initialize keeps the disclosed insert/read shape");
  (match credit.M.effects with
   | [M.Adjust_disclosed { operation = M.Credit; map; key = M.Reference (key, _);
                            amount = M.Reference (amount, _); span };
      M.Return_uint64 { value = M.Map_read { map = read_map; key = M.Reference (read_key, _); _ }; _ }] ->
       assert_equal contract.M.map map;
       assert_equal contract.M.map read_map;
       assert_equal key read_key;
       assert_equal [key; amount] credit.M.arguments;
       assert_equal accounting_path span.M.filename
   | _ -> assert_failure "credit lowers to a same-key typed adjustment/read");
  (match debit.M.effects with
   | [M.Adjust_disclosed { operation = M.Debit; key = M.Reference (key, _);
                            amount = M.Reference (amount, _); _ };
      M.Return_uint64 { value = M.Map_read { key = M.Reference (read_key, _); _ }; _ }] ->
       assert_equal key read_key;
       assert_equal [key; amount] debit.M.arguments
   | _ -> assert_failure "debit lowers to a same-key typed adjustment/read");
  assert_equal 1 (List.length read_entry.M.arguments);
  assert_equal 4 (List.length contract.M.entries);
  let wrong_key = replace_once source
      "Balances(AccountKey) + Amount" "Balances(Amount) + Amount" in
  assert_bool "typed Uint64 key in the old-value lookup is rejected"
    (check_error ~filename:accounting_path wrong_key <> []);
  let reverse_credit = replace_once source
      "Balances(AccountKey) + Amount" "Amount + Balances(AccountKey)" in
  assert_bool "arithmetic with amount on the left is outside the typed map form"
    (check_error ~filename:accounting_path reverse_credit <> [])

let test_renamed_general _ =
  let checked = check_ok ~filename:"renamed.abas" renamed in
  let contract = M.contract checked in
  assert_equal "Vault" contract.M.name;
  assert_equal 2 (List.length contract.M.entries);
  assert_equal 4 (List.length contract.M.declarations);
  let put = find_entry checked "PutAndGet" in
  let get = find_entry checked "Get" in
  assert_equal 2 (List.length put.M.arguments);
  assert_equal 1 (List.length get.M.arguments);
  assert_bool "renamed cross-entry keys keep distinct IDs"
    ((List.hd put.M.arguments) <> (List.hd get.M.arguments))

let test_readonly_single_entry _ =
  let checked = check_ok ~filename:"solo.abas" readonly_single in
  let contract = M.contract checked in
  assert_equal 1 (List.length contract.M.entries);
  let fetch = find_entry checked "Fetch" in
  assert_equal 1 (List.length fetch.M.arguments);
  (match fetch.M.effects with
   | [M.Return_uint64 _] -> ()
   | _ -> assert_failure "single read entry must hold one map read")

let test_repeated_shapes _ =
  let checked = check_ok ~filename:"multi.abas" repeated_shapes in
  let contract = M.contract checked in
  assert_equal 4 (List.length contract.M.entries);
  assert_equal 7 (List.length contract.M.declarations);
  List.iter (fun name ->
    let entry = find_entry checked name in
    match entry.M.effects with
    | [M.Insert_disclosed _; M.Return_uint64 _] -> ()
    | _ -> assert_failure ("repeated insert shape lost: " ^ name))
    ["FirstPut"; "SecondPut"];
  List.iter (fun name ->
    let entry = find_entry checked name in
    match entry.M.effects with
    | [M.Return_uint64 _] -> ()
    | _ -> assert_failure ("repeated read shape lost: " ^ name))
    ["FirstGet"; "SecondGet"]

let test_prepare_map_native_eligibility _ =
  let checked = check_ok (Lazy.force fixture) in
  let prepared = match PS.prepare_map checked with
    | Ok prepared -> prepared
    | Error diagnostics ->
        assert_failure ("public map preparation failed: " ^ String.concat "; "
          (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
  (match PS.map_capability prepared with
   | Some cap ->
       assert_equal ~msg:"C1 map capability id"
         (Some (`String "c1-map-bytes32-uint64-v1")) (member "id" cap)
   | None -> assert_failure "public product route omitted its C1 map capability");
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson (PS.ir prepared) in
  let descriptors = member "descriptors" exec |> Option.fold ~none:[] ~some:list in
  assert_bool "public Uint64 descriptor keeps the full unsigned64 range"
    (List.exists (fun d -> member "max" d = Some (`String "18446744073709551615"))
       descriptors);
  let names = List.map (fun c -> member "sourceName" c) (circuits exec) in
  assert_bool "insert entry name survives lowering"
    (List.mem (Some (`String "InsertAndRead")) names);
  assert_bool "read entry name survives lowering"
    (List.mem (Some (`String "ReadBalance")) names);
  let insert = List.find (fun c ->
    member "sourceName" c = Some (`String "InsertAndRead")) (circuits exec) in
  let read = List.find (fun c ->
    member "sourceName" c = Some (`String "ReadBalance")) (circuits exec) in
  let inserted = List.map step (body insert) in
  assert_equal 1 (List.filter (fun s -> s = "query-map-insert") inserted
    |> List.length) ~msg:"disclosed insertion lowers through the shared path";
  assert_equal 1 (List.filter (fun s -> s = "query-map-read") inserted
    |> List.length) ~msg:"insert circuit reads back the inserted value";
  assert_equal 1 (List.filter (fun row -> step row = "query-map-read") (body read)
    |> List.length) ~msg:"read-only circuit stays a single map read";
  let abi = Yojson.Safe.from_string (PS.abi_text prepared) in
  let provenance = member "frontendProvenance" abi |> Option.value ~default:`Null in
  assert_equal (Some (`String M.map_type_format_id)) (member "format" provenance);
  assert_equal (Some (`String "adabasic")) (member "frontend" provenance)

let test_public_cli_check _ =
  let map_source : F.map_source = {
    claims_source = MC.claims_source;
    check_source = MC.check_source;
  } in
  let status = F.run ~map_source
    ~check_source:BC.check_source ["check"; fixture_path] in
  assert_equal 0 status ~msg:"public CLI check must accept the map fixture"

let test_frontend_cli_route_c1_through_c5 _ =
  let map_source : F.map_source = { claims_source = MC.claims_source; check_source = MC.check_source } in
  let composition_source : F.composition_source = {
    claims_source = MC.claims_composition_source; check_source = MC.check_composition_source } in
  let cases = [
    fixture_path; accounting_path; composition_path; transfer_path; cross_transfer_path
  ] in
  List.iter (fun path ->
    let status = F.run ~composition_source ~map_source
      ~check_source:BC.check_source ["check"; path] in
    assert_equal 0 status ~msg:("public frontend CLI source route: " ^ path)) cases

let test_target _ =
  let source = replace_once (Lazy.force fixture)
    "TARGET MidnightZkirV1" "TARGET Cardano" in
  assert_bool "wrong target refused"
    (has_code "ABAS-MAP-TARGET" (check_error source));
  assert_bool "wrong-target map source still claimed"
    (MC.claims_source ~filename:"selector.abas" ~source)

let test_ledger_and_argument_types _ =
  let source = Lazy.force fixture in
  let boolean_ledger = replace_once source
    "MAP<BYTES32, UINT64>" "BOOLEAN" in
  assert_bool "non-map ledger type refused"
    (has_code "ABAS-MAP-TYPE" (check_error boolean_ledger));
  let wide_value = replace_once source
    "MAP<BYTES32, UINT64>" "MAP<BYTES32, BYTES64>" in
  assert_bool "non-Uint64 map value refused"
    (has_code "ABAS-MAP-TYPE" (check_error wide_value));
  let wide_key = replace_once source
    "MAP<BYTES32, UINT64>" "MAP<UINT64, UINT64>" in
  assert_bool "non-Bytes32 map key refused"
    (has_code "ABAS-MAP-TYPE" (check_error wide_key));
  let integer_arg = replace_once source
    "ARGUMENT NewBalance AS UINT64" "ARGUMENT NewBalance AS INTEGER" in
  assert_bool "numeric argument type refused"
    (has_code "ABAS-MAP-TYPE" (check_error integer_arg));
  let wide_arg = replace_once source
    "ARGUMENT AccountKey AS BYTES32" "ARGUMENT AccountKey AS BYTES64" in
  assert_bool "non-Bytes32 key argument refused"
    (has_code "ABAS-MAP-TYPE" (check_error wide_arg))

let test_initial _ =
  let source = replace_once (Lazy.force fixture)
    "INITIAL EMPTY-MAP" "INITIAL FALSE" in
  assert_bool "non-empty initial refused"
    (has_code "ABAS-MAP-INITIALIZER" (check_error source))

let test_multiple_cells _ =
  let source = replace_once (Lazy.force fixture)
    "VALIDATOR InsertAndRead"
    "LEDGER Extra AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP\nVALIDATOR InsertAndRead" in
  assert_bool "second ledger cell without one cross-cell transfer refused"
    (has_code "MIDNIGHT-CROSS-CELL-BUNDLE" (check_error source))

let test_missing_disclosure _ =
  let source = replace_once (Lazy.force fixture)
    "WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE"
    "WRITE Balances(AccountKey) := NewBalance" in
  let diagnostics = check_error source in
  assert_bool "missing WITH DISCLOSURE refused"
    (has_code "ABAS-MAP-DISCLOSURE" diagnostics);
  (* A claimed-but-bad map source reports the map diagnostic: the map
     route owns it instead of falling back to Boolean or privacy. *)
  assert_bool "bad map source claimed by the map selector"
    (MC.claims_source ~filename:"bad.abas" ~source)

let test_wrong_same_key _ =
  let source = replace_once (Lazy.force fixture)
    "    RETURN Balances(AccountKey)"
    "    RETURN Balances(NewBalance)" in
  assert_bool "value-typed read key refused"
    (has_code "ABAS-MAP-KEY" (check_error source))

let test_constant_key_and_value _ =
  let source = Lazy.force fixture in
  let constant_key = replace_once source
    "    RETURN Balances(AccountKey)"
    "    RETURN Balances(\"not-a-key\")" in
  assert_bool "constant key refused without host casts"
    (has_code "ABAS-MAP-KEY" (check_error constant_key));
  let integer_value = replace_once source
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE"
    "    WRITE Balances(AccountKey) := 5 WITH DISCLOSURE" in
  assert_bool "integer literal value refused without host casts"
    (has_code "ABAS-MAP-VALUE" (check_error integer_value))

let test_private_calls _ =
  let source = Lazy.force fixture in
  let witness_value = replace_once source
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE"
    "    WRITE Balances(AccountKey) := GET-LOCAL-WITNESS() WITH DISCLOSURE" in
  assert_bool "witness call value refused"
    (has_code "ABAS-MAP-VALUE" (check_error witness_value));
  let dim_line = replace_once source
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE"
    "    DIM S AS BYTES32 = GET-LOCAL-WITNESS()" in
  assert_bool "witness binding refused from the map grammar"
    (has_code "ABAS-MAP-PRIVACY" (check_error dim_line))

let test_extra_query _ =
  let source = replace_once (Lazy.force fixture)
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE\n    RETURN Balances(AccountKey)"
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE\n    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE\n    RETURN Balances(AccountKey)" in
  assert_bool "second insert refused"
    (has_code "ABAS-MAP-OPERATIONS" (check_error source))

let test_branches_refused _ =
  let source = replace_once (Lazy.force fixture)
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE"
    "    IF TRUE THEN\n        WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE\n    END IF" in
  assert_bool "branch refused from the map grammar"
    (has_code "ABAS-MAP-E001" (check_error source))

let test_wrong_cell _ =
  let source = Lazy.force fixture in
  let write_cell = replace_once source
    "    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE"
    "    WRITE Other(AccountKey) := NewBalance WITH DISCLOSURE" in
  assert_bool "write to unknown cell refused"
    (has_code "ABAS-MAP-WRITE-TARGET" (check_error write_cell));
  let read_cell = replace_once source
    "VALIDATOR ReadBalance\n    ARGUMENT AccountKey AS BYTES32\n    RETURN Balances(AccountKey)"
    "VALIDATOR ReadBalance\n    ARGUMENT AccountKey AS BYTES32\n    RETURN Other(AccountKey)" in
  assert_bool "read of unknown cell refused"
    (has_code "ABAS-MAP-READ-TARGET" (check_error read_cell))

let test_duplicates _ =
  let source = Lazy.force fixture in
  let dup_arg = replace_once source
    "    ARGUMENT NewBalance AS UINT64" "    ARGUMENT AccountKey AS UINT64" in
  assert_bool "same-entry duplicate argument refused"
    (has_code "ABAS-MAP-DUPLICATE-NAME" (check_error dup_arg));
  let shadow = replace_once source
    "    ARGUMENT NewBalance AS UINT64" "    ARGUMENT Balances AS UINT64" in
  assert_bool "argument shadowing the map cell refused"
    (has_code "ABAS-MAP-DUPLICATE-NAME" (check_error shadow));
  let dup_entry = replace_once source
    "VALIDATOR ReadBalance" "VALIDATOR InsertAndRead" in
  assert_bool "duplicate validator refused"
    (has_code "ABAS-MAP-DUPLICATE-NAME" (check_error dup_entry))

let test_no_validators _ =
  let source = {|CONTRACT Empty
TARGET MidnightZkirV1
LEDGER Tab AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
END CONTRACT
|} in
  assert_bool "empty entry set refused"
    (has_code "ABAS-MAP-E001" (check_error ~filename:"empty.abas" source))

let test_spans _ =
  let source = replace_once (Lazy.force fixture)
    "    RETURN Balances(AccountKey)" "    RETURN Balances(Nobody)" in
  let diagnostics = check_error source in
  let unresolved = List.find (fun (d : CI.diagnostic) ->
    String.equal d.CI.code "ABAS-MAP-UNRESOLVED") diagnostics in
  assert_equal "bad.abas" unresolved.CI.span.CI.filename;
  assert_equal 8 unresolved.CI.span.CI.line_start

(* The lowered read keeps the full Balances(AccountKey) expression through
   the closing paren, not just the key span. *)
let test_map_read_span_covers_cell_call _ =
  let checked = check_ok (Lazy.force fixture) in
  let read = find_entry checked "ReadBalance" in
  (match read.M.effects with
   | [M.Return_uint64 { value = M.Map_read { key; span; _ }; _ }] ->
       let key_span = match key with
         | M.Reference (_, key_span) -> key_span
         | _ -> assert_failure "read key must be an argument reference" in
       assert_equal fixture_path span.M.filename ~msg:"read expression file";
       assert_equal 12 span.M.line_start ~msg:"read expression line";
       assert_equal 12 span.M.line_end ~msg:"read expression end line";
       assert_equal span.M.line_start key_span.M.line_start
         ~msg:"read and key share their line";
       assert_equal 11 span.M.col_start ~msg:"read starts at the cell name";
       assert_equal (key_span.M.col_end + 1) span.M.col_end
         ~msg:"read runs through the closing paren";
       assert_bool "read span strictly wider than the key span"
         (span.M.col_start < key_span.M.col_start)
   | _ -> assert_failure "read entry must hold a single map read")

(* Astra regression: a valid Cardano source whose squashed text contains
   MAP< inside ROADMAP< must stay on the Cardano route. The map selector
   must not claim it, and the genuine Cardano checker must admit it.
   The COMPUTE bind keeps the body a Batch-2-owned parameterized
   arithmetic plan: a bare REQUIRE-only legs body is ABAS-E2401, so the
   trap identifiers (RoadMap, Bitmap) and the `<` comparison legs live in
   a shape the Cardano route genuinely compiles. *)
let cardano_roadmap = {|CONTRACT RoadMapProbe
TARGET Cardano.PlutusV3
VALIDATOR Check SPENDING CONTEXT Ctx
  PARAMETER RoadMap AS Integer
  PARAMETER Bitmap AS Integer
  DIM Twice AS Integer = RoadMap + RoadMap
  REQUIRE RoadMap < 3
  REQUIRE Bitmap <= 3
  ACCEPT
END VALIDATOR
END CONTRACT
|}

let test_cardano_roadmap_stays_cardano _ =
  assert_bool "Cardano RoadMap source not claimed by the map selector"
    (not (MC.claims_source ~filename:"roadmap.abas" ~source:cardano_roadmap));
  (match AA.compile ~filename:"roadmap.abas" cardano_roadmap with
   | Ok { Cabol_backend.Compile.artifacts = Some _; _ } -> ()
   | Ok { Cabol_backend.Compile.diagnostics; _ } | Error diagnostics ->
       assert_failure ("Cardano route refused the RoadMap source: "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string diagnostics)))

let test_claims_source _ =
  let claims = MC.claims_source ~filename:"selector.abas" in
  assert_bool "map fixture claimed"
    (claims ~source:(Lazy.force fixture));
  assert_bool "renamed map source claimed"
    (claims ~source:renamed);
  assert_bool "Boolean single-ledger source not claimed"
    (not (claims ~source:(read boolean_path)));
  assert_bool "privacy source not claimed"
    (not (claims ~source:(read privacy_path)));
  assert_bool "ordinary program not claimed"
    (not (claims ~source:ordinary_program))

(* Markers confined to a comment or a quoted message are not code:
   Boolean-shaped sources carrying them stay unclaimed. *)
let test_comment_and_string_not_claimed _ =
  let claims = MC.claims_source ~filename:"selector.abas" in
  let comment = {|CONTRACT CommentProbe
TARGET MidnightZkirV1
' Map markers live only in this comment: MAP<BYTES32, UINT64> EMPTY-MAP
REM MAP<BYTES32, UINT64> is a comment word here too
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "STATE IS UNCHANGED"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|} in
  assert_bool "comment markers not claimed" (not (claims ~source:comment));
  let quoted = {|CONTRACT StringProbe
TARGET MidnightZkirV1
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = "MAP<BYTES32, UINT64> EMPTY-MAP quoted only" THEN
        REJECT "NO"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|} in
  assert_bool "quoted-message markers not claimed" (not (claims ~source:quoted))

(* A lexer failure keeps the source claimed so it surfaces as a located
   ABAS-E-* map error, never a Boolean fallback. *)
let test_lex_error_claimed _ =
  let source = replace_once (Lazy.force fixture)
    "LEDGER Balances AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP"
    "LEDGER Balances AS MAP<BYTES32, UINT64> INITIAL \"EMPTY-MAP" in
  assert_bool "lex-broken map source still claimed"
    (MC.claims_source ~filename:"selector.abas" ~source);
  assert_bool "unterminated string is a located lexer map error"
    (has_code "ABAS-E-UNTERMINATED-STRING" (check_error source))

let test_composition_order_and_cardinality _ =
  let source = Lazy.force composition_fixture in
  check_composition_ok source;
  let guard = "    REQUIRE DerivedKey = AccountKey ELSE REJECT \"NOT THE ACCOUNT OWNER\"\n" in
  let duplicate = replace_once source guard (guard ^ guard) in
  assert_bool "duplicate key guard refused"
    (check_composition_error duplicate <> []);
  let without_guard = replace_once source guard "" in
  let late_guard = replace_once without_guard
    "    WRITE Balances(AccountKey) := Balances(AccountKey) - Amount WITH DISCLOSURE\n"
    ("    WRITE Balances(AccountKey) := Balances(AccountKey) - Amount WITH DISCLOSURE\n" ^ guard) in
  assert_bool "guard after a public write refused"
    (check_composition_error late_guard <> []);
  let other_entry = replace_once source
    "VALIDATOR Initialize\n    ARGUMENT AccountKey AS BYTES32\n"
    ("VALIDATOR Initialize\n    ARGUMENT AccountKey AS BYTES32\n"
     ^ "    DIM OtherSecret AS BYTES32 = GET-LOCAL-WITNESS()\n") in
  assert_bool "privacy prelude on an unprotected entry refused"
    (check_composition_error other_entry <> []);
  let shadow_amount = replace_all source "LocalSecret" "Amount" in
  assert_bool "witness name cannot shadow public amount"
    (has_code "ABAS-C3-DECLARATION-COLLISION" (check_composition_error shadow_amount));
  let shadow_key = replace_all source "DerivedKey" "AccountKey" in
  assert_bool "derived local cannot shadow public key"
    (has_code "ABAS-C3-DECLARATION-COLLISION" (check_composition_error shadow_key))

let test_composition_renamed_bindings _ =
  let source = Lazy.force composition_fixture
    |> fun source -> replace_all source "Debit" "Charge"
    |> fun source -> replace_all source "AccountKey" "OwnerBytes"
    |> fun source -> replace_all source "DomainSeparator" "OwnerDomain"
    |> fun source -> replace_all source "LocalSecret" "OwnerWitness"
    |> fun source -> replace_all source "DerivedKey" "OwnerHash" in
  check_composition_ok source

let check_transfer_ok path source =
  let checked = check_ok ~filename:path source in
  (match PS.prepare_map checked with
   | Ok _ -> ()
   | Error diagnostics ->
       let messages = List.map (fun (d : CI.diagnostic) ->
         Printf.sprintf "%s: %s" d.CI.code d.CI.message) diagnostics in
       assert_failure (String.concat "\n" messages));
  checked

let check_transfer_error path source =
  match MC.check_source ~filename:path ~source with
  | Error diagnostics -> diagnostics
  | Ok _ -> assert_failure "invalid map transfer source was accepted"

let test_same_cell_transfer _ =
  let source = Lazy.force transfer_fixture in
  let checked = check_transfer_ok transfer_path source in
  let contract = M.contract checked in
  assert_equal [] contract.M.additional_maps;
  let transfer = find_entry checked "Transfer" in
  (match transfer.M.effects with
   | [M.Transfer_disclosed { map; source_key = M.Reference (source_id, _);
       target_key = M.Reference (target_id, _); amount = M.Reference (amount_id, _);
       same_key_rejection; _ };
      M.Return_uint64 { value = M.Map_read { map = read_map;
        key = M.Reference (read_id, _); _ }; _ }] ->
       assert_equal contract.M.map map;
       assert_equal map read_map;
       assert_equal source_id (List.nth transfer.M.arguments 0);
       assert_equal target_id (List.nth transfer.M.arguments 1);
       assert_equal amount_id (List.nth transfer.M.arguments 2);
       assert_equal target_id read_id;
       assert_equal "ABAS-TRANSFER-SAME-KEY" same_key_rejection.M.code
   | _ -> assert_failure "transfer did not lower to guarded atomic transfer/read");
  let renamed = source
    |> fun text -> replace_all text "Balances" "Vault"
    |> fun text -> replace_all text "SourceKey" "Origin"
    |> fun text -> replace_all text "TargetKey" "Destination"
    |> fun text -> replace_all text "TransferAmount" "Delta"
    |> fun text -> replace_once text "VALIDATOR Transfer" "VALIDATOR MoveFunds" in
  ignore (check_transfer_ok transfer_path renamed);
  let wrong_guard = replace_once source
    "REQUIRE SourceKey <> TargetKey" "REQUIRE TargetKey <> SourceKey" in
  assert_bool "swapped guard keys refused"
    (check_transfer_error transfer_path wrong_guard <> []);
  let wrong_debit = replace_once source
    "WRITE Balances(SourceKey) := Balances(SourceKey) - TransferAmount"
    "WRITE Balances(TargetKey) := Balances(TargetKey) - TransferAmount" in
  assert_bool "swapped guard/write keys refused"
    (check_transfer_error transfer_path wrong_debit <> []);
  let second_amount = source
    |> fun text -> replace_once text "ARGUMENT TransferAmount AS UINT64"
         "ARGUMENT TransferAmount AS UINT64\n    ARGUMENT OtherAmount AS UINT64"
    |> fun text -> replace_once text
         "WRITE Balances(TargetKey) := Balances(TargetKey) + TransferAmount"
         "WRITE Balances(TargetKey) := Balances(TargetKey) + OtherAmount" in
  assert_bool "different transfer amounts refused"
    (check_transfer_error transfer_path second_amount <> []);
  let guard = "    REQUIRE SourceKey <> TargetKey ELSE REJECT \"SOURCE AND TARGET MUST DIFFER\"\n" in
  let extra_guard = replace_once source guard (guard ^ guard) in
  assert_bool "extra transfer guard refused"
    (check_transfer_error transfer_path extra_guard <> []);
  let without_guard = replace_once source guard "" in
  let late_guard = replace_once without_guard
    "    WRITE Balances(SourceKey) := Balances(SourceKey) - TransferAmount WITH DISCLOSURE\n"
    ("    WRITE Balances(SourceKey) := Balances(SourceKey) - TransferAmount WITH DISCLOSURE\n" ^ guard) in
  assert_bool "late transfer guard refused"
    (check_transfer_error transfer_path late_guard <> []);
  let extra_write = replace_once source
    "    RETURN Balances(TargetKey)"
    "    WRITE Balances(TargetKey) := Balances(TargetKey) + TransferAmount WITH DISCLOSURE\n    RETURN Balances(TargetKey)" in
  assert_bool "extra transfer write refused"
    (check_transfer_error transfer_path extra_write <> []);
  let undeclared = replace_once source "WRITE Balances(TargetKey) := Balances(TargetKey) + TransferAmount"
    "WRITE Unknown(TargetKey) := Unknown(TargetKey) + TransferAmount" in
  assert_bool "undeclared transfer receiver refused"
    (check_transfer_error transfer_path undeclared <> [])

let test_cross_cell_transfer _ =
  let source = Lazy.force cross_transfer_fixture in
  let checked = check_transfer_ok cross_transfer_path source in
  let contract = M.contract checked in
  assert_equal 1 (List.length contract.M.additional_maps);
  let transfer = find_entry checked "MoveToReserve" in
  (match transfer.M.effects with
   | [M.Cross_cell_transfer_disclosed { source_map; target_map; key = M.Reference (key_id, _);
       amount = M.Reference (amount_id, _); _ };
      M.Return_uint64 { value = M.Map_read { map = read_map;
        key = M.Reference (read_id, _); _ }; _ }] ->
       assert_equal contract.M.map source_map;
       assert_equal (List.hd contract.M.additional_maps) target_map;
       assert_equal target_map read_map;
       assert_equal key_id read_id;
       assert_equal key_id (List.nth transfer.M.arguments 0);
       assert_equal amount_id (List.nth transfer.M.arguments 1)
   | _ -> assert_failure "cross-cell transfer did not lower to checked transfer/read");
  let renamed = source
    |> fun text -> replace_all text "Balances" "Wallet"
    |> fun text -> replace_all text "Reserves" "Vault"
    |> fun text -> replace_all text "AccountKey" "Owner"
    |> fun text -> replace_all text "Amount" "Delta"
    |> fun text -> replace_once text "VALIDATOR MoveToReserve" "VALIDATOR MoveFunds" in
  ignore (check_transfer_ok cross_transfer_path renamed);
  let other_amount = source
    |> fun text -> replace_once text
         "VALIDATOR MoveToReserve\n    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT Amount AS UINT64"
         "VALIDATOR MoveToReserve\n    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT Amount AS UINT64\n    ARGUMENT OtherAmount AS UINT64"
    |> fun text -> replace_once text
         "WRITE Reserves(AccountKey) := Reserves(AccountKey) + Amount"
         "WRITE Reserves(AccountKey) := Reserves(AccountKey) + OtherAmount" in
  assert_bool "different cross-cell amounts refused"
    (check_transfer_error cross_transfer_path other_amount <> []);
  let extra_write = replace_once source
    "    RETURN Reserves(AccountKey)\nEND VALIDATOR\nEND CONTRACT"
    "    WRITE Reserves(AccountKey) := Reserves(AccountKey) + Amount WITH DISCLOSURE\n    RETURN Reserves(AccountKey)\nEND VALIDATOR\nEND CONTRACT" in
  assert_bool "extra cross-cell write refused"
    (check_transfer_error cross_transfer_path extra_write <> []);
  let swapped_cells = replace_once source
    "WRITE Balances(AccountKey) := Balances(AccountKey) - Amount WITH DISCLOSURE\n    WRITE Reserves(AccountKey) := Reserves(AccountKey) + Amount"
    "WRITE Reserves(AccountKey) := Reserves(AccountKey) - Amount WITH DISCLOSURE\n    WRITE Balances(AccountKey) := Balances(AccountKey) + Amount" in
  assert_bool "swapped source/receiver cells refused"
    (check_transfer_error cross_transfer_path swapped_cells <> []);
  let guard = replace_once source
    "VALIDATOR MoveToReserve\n    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT Amount AS UINT64\n"
    "VALIDATOR MoveToReserve\n    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT Amount AS UINT64\n    REQUIRE AccountKey <> AccountKey ELSE REJECT \"NO\"\n" in
  assert_bool "guard on cross-cell transfer refused"
    (check_transfer_error cross_transfer_path guard <> []);
  let undeclared = replace_once source
    "WRITE Reserves(AccountKey) := Reserves(AccountKey) + Amount"
    "WRITE Unknown(AccountKey) := Unknown(AccountKey) + Amount" in
  assert_bool "undeclared cross-cell receiver refused"
    (check_transfer_error cross_transfer_path undeclared <> [])

let test_guarded_transfer_composition _ =
  let same_cell = Lazy.force guarded_transfer_fixture in
  let same_prepared = check_composition_prepared same_cell in
  let same_capability = PS.map_capability same_prepared |> Option.value ~default:`Null in
  assert_equal (Some (`String "c7-map-guarded-transfer-bytes32-uint64-v1"))
    (member "id" same_capability);
  let wrong_source = replace_once same_cell
    "REQUIRE DerivedKey = SourceKey" "REQUIRE DerivedKey = TargetKey" in
  assert_bool "C7 ownership guard must bind the transfer source key"
    (check_composition_error wrong_source <> []);

  let cross_cell = Lazy.force guarded_cross_transfer_fixture in
  let cross_prepared = check_composition_prepared cross_cell in
  let cross_capability = PS.map_capability cross_prepared |> Option.value ~default:`Null in
  assert_equal (Some (`String "c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1"))
    (member "id" cross_capability);
  let wrong_owner = replace_once cross_cell
    "REQUIRE DerivedKey = OwnerKey" "REQUIRE DerivedKey = MoveAmount" in
  assert_bool "C8 ownership guard must bind the shared transfer key"
    (check_composition_error wrong_owner <> [])

let assert_v3_prepared label prepared =
  let report = PS.source_check_json prepared in
  assert_equal (Some (`Bool true)) (member "sourceChecked" report)
    ~msg:(label ^ ": sourceChecked");
  let report_circuits = member "circuits" report |> Option.fold ~none:[] ~some:list in
  assert_bool (label ^ ": source check circuits") (report_circuits <> []);
  let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major:3 (PS.ir prepared) in
  let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
  assert_bool (label ^ ": v3 circuits") (rows <> []);
  let candidates = List.filter_map (fun row ->
    member "officialIrSourceJsonCandidate" row) rows in
  assert_bool (label ^ ": v3 candidates") (candidates <> []);
  List.iter (fun candidate ->
    match member "version" candidate with
    | Some (`Assoc fields) ->
        assert_equal ~msg:(label ^ ": v3 major") (Some (`Int 3))
          (List.assoc_opt "major" fields);
        assert_equal ~msg:(label ^ ": v3 minor") (Some (`Int 0))
          (List.assoc_opt "minor" fields)
    | _ -> assert_failure (label ^ ": v3 version envelope"))
    candidates;
  let has_impact = List.exists (fun candidate ->
    match member "instructions" candidate with
    | Some (`List instructions) ->
        List.exists (fun instruction ->
          member "op" instruction = Some (`String "impact")) instructions
    | _ -> false) candidates in
  assert_bool (label ^ ": v3 impact") has_impact;
  let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files
      ~ir_major:3 (PS.ir prepared) in
  assert_bool (label ^ ": v3 candidate files") (files <> []);
  List.iter (fun (name, path, content) ->
    let suffix = ".ir-source-v3.zkir" in
    let n = String.length path and m = String.length suffix in
    assert_bool (label ^ ": v3 path " ^ path)
      (n >= m && String.sub path (n - m) m = suffix);
    match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
    | Ok bytes ->
        let header = "midnight:ir-source[v3-generic]:" in
        assert_bool (label ^ ": bzkir header " ^ name)
          (String.length bytes >= String.length header &&
           String.sub bytes 0 (String.length header) = header)
    | Error error ->
        assert_failure (label ^ ": bzkir serialize " ^ name ^ ": " ^
          error.Cabol_midnight.Zkir_binary_emit.code ^ ":" ^ error.detail))
    files

let test_zkir_v3_map_and_composition _ =
  let map_checked = check_ok (Lazy.force fixture) in
  let map_prepared = match PS.prepare_map ~ir_major:3 map_checked with
    | Ok prepared -> prepared
    | Error diagnostics ->
        assert_failure ("v3 map preparation failed: " ^ String.concat "; "
          (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
  assert_v3_prepared "map" map_prepared;
  let composition_source = Lazy.force composition_fixture in
  let composition_checked =
    match MC.check_composition_source ~filename:composition_path ~source:composition_source with
    | Ok checked -> checked
    | Error diagnostics ->
        assert_failure ("v3 composition admission failed: " ^ String.concat "; "
          (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
  let composition_prepared =
    match PS.prepare_map_privacy ~ir_major:3 composition_checked with
    | Ok prepared -> prepared
    | Error diagnostics ->
        assert_failure ("v3 composition preparation failed: " ^ String.concat "; "
          (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
  assert_v3_prepared "composition" composition_prepared


let field_store_source = {|CONTRACT FieldStore
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
VALIDATOR Store
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
END VALIDATOR
END CONTRACT
|}

let test_field_store _ =
  let checked = check_ok ~filename:"field_store.abas" field_store_source in
  let contract = M.contract checked in
  assert_equal M.Map_bytes32_field
    (List.find (fun (d : M.declaration) -> d.M.storage = M.Public_ledger) contract.M.declarations).M.value_type;
  let entry = find_entry checked "Store" in
  assert_equal M.Unit entry.M.result_type;
  (match entry.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> assert_failure "Field store did not lower to standalone disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match PS.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics ->
          assert_failure ("Field store preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
            String.concat "; " (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
    (match PS.map_capability prepared with
     | Some cap -> assert_equal ~msg:("Field capability ir_major=" ^ string_of_int ir_major)
         (Some (`String "c1-map-bytes32-field-v1")) (member "id" cap)
     | None -> assert_failure "Field route omitted capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (PS.ir prepared) in
    let cs = circuits exec in
    assert_bool "Field exec single circuit" (List.length cs = 1);
    assert_equal ~msg:"Field returnType" (Some (`String "[]"))
      (member "returnType" (List.hd cs));
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major (PS.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_bool "Field zkir circuits" (rows <> []);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_bool "Field zkir candidates" (candidates <> []);
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_equal ~msg:"Field zkir major" (Some (`Int ir_major)) (List.assoc_opt "major" fields)
       | _ -> assert_failure "Field zkir version envelope");
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_bool "Field zkir impact"
              (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major (PS.ir prepared) in
    assert_bool "Field candidate files" (files <> []);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_bool ("Field bzkir header ir_major=" ^ string_of_int ir_major)
            (String.length bytes >= String.length header &&
             String.sub bytes 0 (String.length header) = header)
      | Error error -> assert_failure ("Field bzkir serialize: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let test_field_store_negative _ =
  let undisclosed = replace_once field_store_source
    "WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE"
    "WRITE Registry(AccountKey) := NewCommitment" in
  assert_bool "Field undisclosed insert refused"
    (has_code "ABAS-MAP-DISCLOSURE" (check_error ~filename:"field_store.abas" undisclosed));
  let wrong_value = replace_once field_store_source
    "ARGUMENT NewCommitment AS FIELD"
    "ARGUMENT NewCommitment AS UINT64" in
  assert_bool "Field wrong value refused"
    (has_code "ABAS-MAP-TYPE" (check_error ~filename:"field_store.abas" wrong_value))

let field_present_read_source = {|CONTRACT FieldRead
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
VALIDATOR Fetch
    ARGUMENT AccountKey AS BYTES32
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let field_insert_read_source = {|CONTRACT FieldInsertRead
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
VALIDATOR StoreAndFetch
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let field_combined_source = {|CONTRACT FieldCombined
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
VALIDATOR Store
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
END VALIDATOR
VALIDATOR StoreAndFetch
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
    RETURN Registry(AccountKey)
END VALIDATOR
VALIDATOR Fetch
    ARGUMENT AccountKey AS BYTES32
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let check_field_prepared label source expected_shapes =
  let checked = check_ok ~filename:(label ^ ".abas") source in
  let contract = M.contract checked in
  let ledger = List.find (fun (d : M.declaration) -> d.M.storage = M.Public_ledger)
    contract.M.declarations in
  assert_equal M.Map_bytes32_field ledger.M.value_type
    ~msg:(label ^ ": ledger cell type");
  List.iter (fun ir_major ->
    let prepared = match PS.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics ->
          assert_failure (label ^ " preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
            String.concat "; " (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
    (match PS.map_capability prepared with
     | Some cap ->
         assert_equal ~msg:(label ^ " capability ir_major=" ^ string_of_int ir_major)
           (Some (`String "c1-map-bytes32-field-v1")) (member "id" cap);
         assert_equal ~msg:(label ^ " valueWidth ir_major=" ^ string_of_int ir_major)
           (Some (`Int 32)) (member "valueWidth" cap);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let shapes = List.sort String.compare (List.filter_map (fun row ->
           match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
         assert_equal ~msg:(label ^ " queryShapes ir_major=" ^ string_of_int ir_major)
           (List.sort String.compare expected_shapes) shapes
     | None -> assert_failure (label ^ " route omitted capability"));
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (PS.ir prepared) in
    let by_name name =
      let found = List.find_opt (fun c -> member "sourceName" c = Some (`String name))
        (circuits exec) in
      match found with
      | Some circuit -> circuit
      | None -> assert_failure (label ^ " exec circuit missing: " ^ name) in
    ignore by_name;
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major (PS.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_bool (label ^ " zkir circuits ir_major=" ^ string_of_int ir_major) (rows <> []);
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major (PS.ir prepared) in
    assert_bool (label ^ " candidate files ir_major=" ^ string_of_int ir_major) (files <> []);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_bool (label ^ " bzkir header ir_major=" ^ string_of_int ir_major)
            (String.length bytes >= String.length header &&
             String.sub bytes 0 (String.length header) = header)
      | Error error -> assert_failure (label ^ " bzkir serialize: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3];
  checked

let test_field_present_read _ =
  let checked = check_field_prepared "field_present_read" field_present_read_source ["present-read"] in
  let fetch = find_entry checked "Fetch" in
  assert_equal M.Field fetch.M.result_type;
  assert_equal 1 (List.length fetch.M.arguments);
  (match fetch.M.effects with
   | [M.Return_field { value = M.Map_read { map; key; _ }; _ }] ->
       let contract = M.contract checked in
       assert_equal contract.M.map map;
       (match key with
        | M.Reference (id, _) -> assert_equal (List.hd fetch.M.arguments) id
        | _ -> assert_failure "Field read key must be an argument reference")
   | _ -> assert_failure "Field present-read did not lower to a single typed map read")

let test_field_insert_present_read _ =
  let checked = check_field_prepared "field_insert_read" field_insert_read_source ["insert-present-read"] in
  let entry = find_entry checked "StoreAndFetch" in
  assert_equal M.Field entry.M.result_type;
  assert_equal 2 (List.length entry.M.arguments);
  (match entry.M.effects with
   | [M.Insert_disclosed { map; key = M.Reference (insert_key, _); value = M.Reference (value_id, _); _ };
      M.Return_field { value = M.Map_read { map = read_map; key = M.Reference (read_key, _); _ }; _ }] ->
       let contract = M.contract checked in
       assert_equal contract.M.map map;
       assert_equal map read_map;
       assert_equal insert_key read_key;
       assert_equal [insert_key; value_id] entry.M.arguments
   | _ -> assert_failure "Field insert-present-read did not lower to disclosed insert then typed read")

let test_field_combined _ =
  let checked = check_field_prepared "field_combined" field_combined_source
    ["insert-unit"; "insert-present-read"; "present-read"] in
  let contract = M.contract checked in
  assert_equal 3 (List.length contract.M.entries);
  let store = find_entry checked "Store" in
  let both = find_entry checked "StoreAndFetch" in
  let fetch = find_entry checked "Fetch" in
  assert_equal M.Unit store.M.result_type;
  assert_equal M.Field both.M.result_type;
  assert_equal M.Field fetch.M.result_type;
  (match store.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> assert_failure "Field combined store did not lower to a single disclosed insert");
  (match both.M.effects with
   | [M.Insert_disclosed _; M.Return_field _] -> ()
   | _ -> assert_failure "Field combined store-and-fetch did not lower to insert then typed read");
  (match fetch.M.effects with
   | [M.Return_field _] -> ()
   | _ -> assert_failure "Field combined fetch did not lower to a single typed read")

let test_field_reversed_insert_unit _ =
  let source = replace_once field_store_source
    "    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT NewCommitment AS FIELD"
    "    ARGUMENT NewCommitment AS FIELD\n    ARGUMENT AccountKey AS BYTES32" in
  let checked = check_ok ~filename:"field_reversed.abas" source in
  let entry = find_entry checked "Store" in
  assert_equal M.Unit entry.M.result_type;
  (match entry.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> assert_failure "Field reversed insert did not lower to a single disclosed insert")

let test_field_negative _ =
  let value_as_key = replace_once field_insert_read_source
    "    RETURN Registry(AccountKey)"
    "    RETURN Registry(NewCommitment)" in
  assert_bool "Field value-typed read key refused"
    (has_code "ABAS-MAP-KEY" (check_error ~filename:"field_bad.abas" value_as_key));
  let other_key = field_insert_read_source
    |> fun source -> replace_once source "    ARGUMENT NewCommitment AS FIELD"
         "    ARGUMENT OtherKey AS BYTES32\n    ARGUMENT NewCommitment AS FIELD"
    |> fun source -> replace_once source "    RETURN Registry(AccountKey)"
         "    RETURN Registry(OtherKey)" in
  assert_bool "Field mismatched insert/read key refused"
    (has_code "ABAS-MAP-ARGUMENT" (check_error ~filename:"field_bad.abas" other_key));
  let two_param_read = replace_once field_present_read_source
    "    ARGUMENT AccountKey AS BYTES32"
    "    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT Extra AS FIELD" in
  assert_bool "Field two-parameter present-read refused"
    (has_code "ABAS-MAP-OPERATIONS" (check_error ~filename:"field_bad.abas" two_param_read));
  let wrong_value = replace_once field_insert_read_source
    "    ARGUMENT NewCommitment AS FIELD"
    "    ARGUMENT NewCommitment AS UINT64" in
  assert_bool "Field Uint64 value refused"
    (has_code "ABAS-MAP-TYPE" (check_error ~filename:"field_bad.abas" wrong_value));
  let credit = replace_once field_insert_read_source
    "    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE"
    "    WRITE Registry(AccountKey) := Registry(AccountKey) + NewCommitment WITH DISCLOSURE" in
  assert_bool "Field credit arithmetic refused"
    (check_error ~filename:"field_bad.abas" credit <> []);
  let debit = replace_once field_insert_read_source
    "    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE"
    "    WRITE Registry(AccountKey) := Registry(AccountKey) - NewCommitment WITH DISCLOSURE" in
  assert_bool "Field debit arithmetic refused"
    (check_error ~filename:"field_bad.abas" debit <> []);
  let second_cell = replace_once field_present_read_source
    "VALIDATOR Fetch"
    "LEDGER Extra AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP\nVALIDATOR Fetch" in
  assert_bool "Field second ledger cell refused"
    (check_error ~filename:"field_bad.abas" second_cell <> []);
  let privacy = replace_once field_present_read_source
    "    RETURN Registry(AccountKey)"
    "    DIM Secret AS BYTES32 = GET-LOCAL-WITNESS()\n    RETURN Registry(AccountKey)" in
  assert_bool "Field privacy prelude refused"
    (has_code "ABAS-MAP-PRIVACY" (check_error ~filename:"field_bad.abas" privacy))


let uint64_standalone_source = {|CONTRACT BalanceMap
TARGET MidnightZkirV1
LEDGER Balances AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR UpdateBalance
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewBalance AS UINT64
    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE
END VALIDATOR
END CONTRACT
|}

let test_uint64_standalone_insert _ =
  let checked = check_ok ~filename:"update_balance.abas" uint64_standalone_source in
  let entry = find_entry checked "UpdateBalance" in
  assert_equal M.Unit entry.M.result_type;
  (match entry.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> assert_failure "Uint64 standalone insert did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match PS.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics ->
          assert_failure ("Uint64 standalone preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
            String.concat "; " (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
    (match PS.map_capability prepared with
     | Some cap ->
         assert_equal ~msg:("Uint64 capability ir_major=" ^ string_of_int ir_major)
           (Some (`String "c1-map-bytes32-uint64-v1")) (member "id" cap);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         assert_equal ~msg:("Uint64 capability circuits ir_major=" ^ string_of_int ir_major)
           1 (List.length rows);
         assert_equal ~msg:("Uint64 queryShape ir_major=" ^ string_of_int ir_major)
           (Some (`String "insert-unit")) (member "queryShape" (List.hd rows))
     | None -> assert_failure "Uint64 standalone route omitted capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (PS.ir prepared) in
    let cs = circuits exec in
    assert_equal ~msg:"Uint64 standalone exec single circuit" 1 (List.length cs);
    assert_equal ~msg:("Uint64 returnType ir_major=" ^ string_of_int ir_major)
      (Some (`String "[]")) (member "returnType" (List.hd cs));
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major (PS.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_bool ("Uint64 zkir circuits ir_major=" ^ string_of_int ir_major) (rows <> []);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_bool ("Uint64 zkir candidates ir_major=" ^ string_of_int ir_major) (candidates <> []);
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_equal ~msg:("Uint64 zkir major ir_major=" ^ string_of_int ir_major)
             (Some (`Int ir_major)) (List.assoc_opt "major" fields)
       | _ -> assert_failure "Uint64 zkir version envelope");
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_bool "Uint64 zkir impact"
              (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major (PS.ir prepared) in
    assert_bool ("Uint64 candidate files ir_major=" ^ string_of_int ir_major) (files <> []);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_bool ("Uint64 bzkir header ir_major=" ^ string_of_int ir_major)
            (String.length bytes >= String.length header &&
             String.sub bytes 0 (String.length header) = header)
      | Error error -> assert_failure ("Uint64 bzkir serialize: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let uint64_multi_entry_source = {|CONTRACT BalanceMap
TARGET MidnightZkirV1
LEDGER Balances AS MAP<BYTES32, UINT64> INITIAL EMPTY-MAP
VALIDATOR UpdateBalance
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewBalance AS UINT64
    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE
END VALIDATOR
VALIDATOR InsertAndRead
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewBalance AS UINT64
    WRITE Balances(AccountKey) := NewBalance WITH DISCLOSURE
    RETURN Balances(AccountKey)
END VALIDATOR
VALIDATOR ReadBalance
    ARGUMENT AccountKey AS BYTES32
    RETURN Balances(AccountKey)
END VALIDATOR
END CONTRACT
|}

let test_uint64_multi_entry_combined _ =
  let checked = check_ok ~filename:"combined.abas" uint64_multi_entry_source in
  let contract = M.contract checked in
  assert_equal 3 (List.length contract.M.entries);
  let update = find_entry checked "UpdateBalance" in
  assert_equal M.Unit update.M.result_type;
  (match update.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> assert_failure "UpdateBalance did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match PS.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics ->
          assert_failure ("combined preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
            String.concat "; " (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
    (match PS.map_capability prepared with
     | Some cap ->
         assert_equal ~msg:("combined capability ir_major=" ^ string_of_int ir_major)
           (Some (`String "c1-map-bytes32-uint64-v1")) (member "id" cap);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let shapes = List.sort String.compare (List.filter_map (fun row ->
           match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
         assert_equal ~msg:("combined queryShapes ir_major=" ^ string_of_int ir_major)
           ["insert-present-read"; "insert-unit"; "present-read"] shapes
     | None -> assert_failure "combined route omitted capability"))
    [2; 3]

(* Witness-guarded Map<Bytes32, Field> (C3): the guarded entry carries the
   witness/hash/key prelude while unguarded helpers reuse the same effect
   shapes, so the checker locates the guarded entry by validator name.
   publicInputs[0] of the guarded entry is always the guarded BYTES32 key. *)

let field_guarded_insert_unit_alone_source = {|CONTRACT GuardedFieldStore
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR StoreGuarded
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
    REQUIRE DerivedKey = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
END VALIDATOR
END CONTRACT
|}

let field_guarded_insert_unit_source = {|CONTRACT GuardedFieldStore
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR StoreGuarded
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
    REQUIRE DerivedKey = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
END VALIDATOR
VALIDATOR Fetch
    ARGUMENT AccountKey AS BYTES32
    RETURN Registry(AccountKey)
END VALIDATOR
VALIDATOR StoreAndFetch
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let field_guarded_present_read_source = {|CONTRACT GuardedFieldFetch
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR FetchGuarded
    ARGUMENT AccountKey AS BYTES32
    DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
    REQUIRE DerivedKey = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    RETURN Registry(AccountKey)
END VALIDATOR
VALIDATOR Seed
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
END VALIDATOR
END CONTRACT
|}

let field_guarded_insert_present_read_source = {|CONTRACT GuardedFieldStoreFetch
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR StoreAndFetchGuarded
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
    REQUIRE DerivedKey = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
    RETURN Registry(AccountKey)
END VALIDATOR
VALIDATOR Fetch
    ARGUMENT AccountKey AS BYTES32
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let field_guarded_two_guarded_source = {|CONTRACT GuardedFieldDouble
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR StoreGuarded
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
    REQUIRE DerivedKey = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    WRITE Registry(AccountKey) := NewCommitment WITH DISCLOSURE
END VALIDATOR
VALIDATOR FetchGuarded
    ARGUMENT AccountKey AS BYTES32
    DIM SecondSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM SecondDerived AS BYTES32 = PERSISTENT-HASH(DomainSeparator, SecondSecret)
    REQUIRE SecondDerived = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let field_guarded_adjust_source = {|CONTRACT GuardedFieldAdjust
TARGET MidnightZkirV1
LEDGER Registry AS MAP<BYTES32, FIELD> INITIAL EMPTY-MAP
CONST DomainSeparator AS BYTES10 = "bboard:pk:"
VALIDATOR AdjustGuarded
    ARGUMENT AccountKey AS BYTES32
    ARGUMENT NewCommitment AS FIELD
    DIM LocalSecret AS BYTES32 = GET-LOCAL-WITNESS()
    DIM DerivedKey AS BYTES32 = PERSISTENT-HASH(DomainSeparator, LocalSecret)
    REQUIRE DerivedKey = AccountKey ELSE REJECT "NOT THE ACCOUNT OWNER"
    WRITE Registry(AccountKey) := Registry(AccountKey) + NewCommitment WITH DISCLOSURE
    RETURN Registry(AccountKey)
END VALIDATOR
END CONTRACT
|}

let check_field_guarded_prepared label source expected_circuits =
  assert_bool (label ^ ": composition claimed")
    (MC.claims_composition_source ~filename:(label ^ ".abas") ~source);
  let checked =
    match MC.check_composition_source ~filename:(label ^ ".abas") ~source with
    | Ok checked -> checked
    | Error diagnostics ->
        assert_failure (label ^ ": composition rejected: " ^ String.concat "; "
          (List.map (fun (d : CI.diagnostic) -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
  List.iter (fun ir_major ->
    let prepared =
      match PS.prepare_map_privacy ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics ->
          assert_failure (label ^ " preparation failed for ir_major=" ^ string_of_int ir_major ^ ": " ^
            String.concat "; " (List.map (fun d -> d.CI.code ^ ":" ^ d.CI.message) diagnostics)) in
    (match PS.map_capability prepared with
     | Some cap ->
         assert_equal ~msg:(label ^ " capability id ir_major=" ^ string_of_int ir_major)
           (Some (`String "c3-map-guarded-bytes32-field-v1")) (member "id" cap);
         assert_equal ~msg:(label ^ " valueWidth ir_major=" ^ string_of_int ir_major)
           (Some (`Int 32)) (member "valueWidth" cap);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         let actual = List.sort compare (List.filter_map (fun row ->
           match member "compactName" row, member "queryShape" row with
           | Some (`String name), Some (`String shape) -> Some (name, shape)
           | _ -> None) rows) in
         assert_equal ~msg:(label ^ " circuits ir_major=" ^ string_of_int ir_major)
           (List.sort compare expected_circuits) actual
     | None -> assert_failure (label ^ " route omitted capability"));
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major (PS.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_bool (label ^ " zkir circuits ir_major=" ^ string_of_int ir_major) (rows <> []);
    let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
    assert_bool (label ^ " zkir candidates ir_major=" ^ string_of_int ir_major) (candidates <> []);
    List.iter (fun candidate ->
      (match member "version" candidate with
       | Some (`Assoc fields) ->
           assert_equal ~msg:(label ^ " zkir major ir_major=" ^ string_of_int ir_major)
             (Some (`Int ir_major)) (List.assoc_opt "major" fields)
       | _ -> assert_failure (label ^ " zkir version envelope"));
      (if ir_major = 3 then
        match member "instructions" candidate with
        | Some (`List instructions) ->
            assert_bool (label ^ " zkir impact")
              (List.exists (fun i -> member "op" i = Some (`String "impact")) instructions)
        | _ -> ()) ) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major (PS.ir prepared) in
    assert_bool (label ^ " candidate files ir_major=" ^ string_of_int ir_major) (files <> []);
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:" else "midnight:ir-source[v2-generic]:" in
          assert_bool (label ^ " bzkir header ir_major=" ^ string_of_int ir_major)
            (String.length bytes >= String.length header &&
             String.sub bytes 0 (String.length header) = header)
      | Error error -> assert_failure (label ^ " bzkir serialize: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let test_field_guarded_insert_unit _ =
  check_field_guarded_prepared "field_guarded_insert_unit_alone"
    field_guarded_insert_unit_alone_source [("storeguarded", "guarded-insert-unit")];
  check_field_guarded_prepared "field_guarded_insert_unit"
    field_guarded_insert_unit_source
    [("storeguarded", "guarded-insert-unit");
     ("fetch", "present-read");
     ("storeandfetch", "insert-present-read")]

let test_field_guarded_present_read _ =
  check_field_guarded_prepared "field_guarded_present_read"
    field_guarded_present_read_source
    [("fetchguarded", "guarded-present-read");
     ("seed", "insert-unit")]

let test_field_guarded_insert_present_read _ =
  check_field_guarded_prepared "field_guarded_insert_present_read"
    field_guarded_insert_present_read_source
    [("storeandfetchguarded", "guarded-insert-present-read");
     ("fetch", "present-read")]

let test_field_guarded_cli_check _ =
  let path = Filename.temp_file "field_guarded_cli" ".abas" in
  Fun.protect ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ())) (fun () ->
    let channel = open_out_bin path in
    Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel field_guarded_insert_present_read_source);
    let map_source : F.map_source = {
      claims_source = MC.claims_source;
      check_source = MC.check_source;
    } in
    let composition_source : F.composition_source = {
      claims_source = MC.claims_composition_source;
      check_source = MC.check_composition_source;
    } in
    let status = F.run ~composition_source ~map_source
      ~check_source:BC.check_source ["check"; path] in
    assert_equal 0 status ~msg:"guarded Field CLI check must accept the composed source")

let test_field_guarded_negative _ =
  let wrong_domain = replace_once field_guarded_insert_unit_source
    "\"bboard:pk:\"" "\"bboard:xx:\"" in
  assert_bool "Field wrong domain separator refused"
    (has_code "ABAS-C3-GUARD" (check_composition_error wrong_domain));
  let wrong_key = replace_once field_guarded_insert_unit_source
    "REQUIRE DerivedKey = AccountKey" "REQUIRE DerivedKey = NewCommitment" in
  assert_bool "Field guard against the value parameter refused"
    (has_code "ABAS-C3-GUARD" (check_composition_error wrong_key));
  let reversed = replace_once field_guarded_insert_unit_source
    "    ARGUMENT AccountKey AS BYTES32\n    ARGUMENT NewCommitment AS FIELD"
    "    ARGUMENT NewCommitment AS FIELD\n    ARGUMENT AccountKey AS BYTES32" in
  assert_bool "Field reversed key/value parameters refused on the guarded entry"
    (has_code "ABAS-C3-GUARD" (check_composition_error reversed));
  assert_bool "Field double-guarded contract refused"
    (has_code "ABAS-C3-ENTRY" (check_composition_error field_guarded_two_guarded_source));
  assert_bool "Field guarded credit adjustment refused"
    (check_composition_error field_guarded_adjust_source <> []);
  let uint64_guarded_insert = replace_once (Lazy.force composition_fixture)
    "WRITE Balances(AccountKey) := Balances(AccountKey) - Amount WITH DISCLOSURE"
    "WRITE Balances(AccountKey) := Amount WITH DISCLOSURE" in
  assert_bool "Uint64 guarded insert still refused"
    (has_code "ABAS-C3-ENTRY" (check_composition_error uint64_guarded_insert))

let suite = "adabasic-map" >::: [
  "uint64-standalone-insert" >:: test_uint64_standalone_insert;
  "uint64-multi-entry-combined" >:: test_uint64_multi_entry_combined;
  "field-store" >:: test_field_store;
  "field-store-negative" >:: test_field_store_negative;
  "field-present-read" >:: test_field_present_read;
  "field-insert-present-read" >:: test_field_insert_present_read;
  "field-combined" >:: test_field_combined;
  "field-reversed-insert-unit" >:: test_field_reversed_insert_unit;
  "field-negative" >:: test_field_negative;
  "field-guarded-insert-unit" >:: test_field_guarded_insert_unit;
  "field-guarded-present-read" >:: test_field_guarded_present_read;
  "field-guarded-insert-present-read" >:: test_field_guarded_insert_present_read;
  "field-guarded-cli-check" >:: test_field_guarded_cli_check;
  "field-guarded-negative" >:: test_field_guarded_negative;
  "fixture-insert-read-complete" >:: test_fixture_complete;
  "accounting-adjustments" >:: test_accounting_adjustments;
  "renamed-general-shape" >:: test_renamed_general;
  "readonly-single-entry" >:: test_readonly_single_entry;
  "repeated-supported-shapes" >:: test_repeated_shapes;
  "prepare-map-native-eligibility" >:: test_prepare_map_native_eligibility;
  "zkir-v3-map-and-composition" >:: test_zkir_v3_map_and_composition;
  "public-cli-check" >:: test_public_cli_check;
  "frontend-cli-routes-c1-through-c5" >:: test_frontend_cli_route_c1_through_c5;
  "target" >:: test_target;
  "ledger-and-argument-types" >:: test_ledger_and_argument_types;
  "empty-initial" >:: test_initial;
  "multiple-cells" >:: test_multiple_cells;
  "missing-disclosure" >:: test_missing_disclosure;
  "wrong-same-key" >:: test_wrong_same_key;
  "constant-key-and-value" >:: test_constant_key_and_value;
  "private-calls" >:: test_private_calls;
  "extra-query" >:: test_extra_query;
  "branches-refused" >:: test_branches_refused;
  "wrong-cell" >:: test_wrong_cell;
  "duplicates" >:: test_duplicates;
  "no-validators" >:: test_no_validators;
  "located-spans" >:: test_spans;
  "map-read-span-covers-cell-call" >:: test_map_read_span_covers_cell_call;
  "cardano-roadmap-stays-cardano" >:: test_cardano_roadmap_stays_cardano;
  "source-selection" >:: test_claims_source;
  "comment-and-string-not-claimed" >:: test_comment_and_string_not_claimed;
  "lex-error-claimed" >:: test_lex_error_claimed;
  "composition-order-cardinality" >:: test_composition_order_and_cardinality;
  "composition-renamed-bindings" >:: test_composition_renamed_bindings;
  "same-cell-transfer" >:: test_same_cell_transfer;
  "cross-cell-transfer" >:: test_cross_cell_transfer;
  "guarded-transfer-composition" >:: test_guarded_transfer_composition;
]

let () =
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  run_test_tt_main suite
