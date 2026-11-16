module S = Cabol_cardalog.Midnight_map_syntax
module K = Cabol_cardalog.Midnight_map_check
module B = Cabol_cardalog.Midnight_check
module P = Cabol_cardalog.Midnight_privacy_check
module M = Cabol_midnight.Map_input
module C = Cabol_midnight.Checked_input
module F = Cabol_midnight_frontend.Frontend_cli
module VC = Cabol_cardalog.Midnight_vector_check

let fail message = failwith message
let assert_true condition message = if not condition then fail message

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let map_fixture = "test/midnight_family/fixtures/map_balance.clog"
let accounting_fixture = "test/midnight_family/fixtures/map_accounting.clog"
let boolean_fixture = "test/midnight_family/fixtures/boolean_transition.clog"
let privacy_fixture = "test/midnight_family/fixtures/privacy_bulletin_board.clog"
let private_accounting_fixture = "test/midnight_family/fixtures/map_private_accounting.clog"
let transfer_fixture = "test/midnight_family/fixtures/map_transfer.clog"
let cross_cell_transfer_fixture = "test/midnight_family/fixtures/map_cross_cell_transfer.clog"
let filename = "map_balance.clog"

let source () = read_file map_fixture

let replace_once text before after =
  let rec locate index =
    if index + String.length before > String.length text then None
    else if String.sub text index (String.length before) = before then
      Some index
    else locate (index + 1)
  in
  match locate 0 with
  | None -> fail ("fixture fragment not found: " ^ before)
  | Some index ->
      String.sub text 0 index ^ after
      ^ String.sub text
          (index + String.length before)
          (String.length text - index - String.length before)

let replace_all text before after =
  let rec loop acc rest =
    match
      (let rec locate index =
         if index + String.length before > String.length rest then None
         else if String.sub rest index (String.length before) = before then
           Some index
         else locate (index + 1)
       in
       locate 0)
    with
    | None -> acc ^ rest
    | Some index ->
        loop
          (acc ^ String.sub rest 0 index ^ after)
          (String.sub rest
             (index + String.length before)
             (String.length rest - index - String.length before))
  in
  loop "" text

let checked text =
  match K.check_source ~filename ~source:text with
  | Ok checked -> checked
  | Error errors ->
      fail
        (String.concat "; "
           (List.map (fun d -> d.C.code ^ ": " ^ d.C.message) errors))

let first_code text =
  match K.check_source ~filename ~source:text with
  | Error (first :: _) -> first.C.code
  | Error [] -> fail "empty diagnostic list"
  | Ok _ -> fail "mutated source was accepted"

let assert_code expected text label =
  let got = first_code text in
  assert_true
    (String.equal got expected)
    (label ^ ": expected rejection " ^ expected ^ " but got " ^ got)

let first_span text =
  match K.check_source ~filename ~source:text with
  | Error (first :: _) -> first.C.span
  | Error [] -> fail "empty diagnostic list"
  | Ok _ -> fail "mutated source was accepted"

let prepared text =
  match Cabol_midnight.Product_service.prepare_map (checked text) with
  | Ok prepared -> prepared
  | Error diagnostics ->
      fail
        ("public map preparation failed: " ^ String.concat "; "
           (List.map
              (fun d -> d.C.code ^ ":" ^ d.C.message)
              diagnostics))

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None
let list = function `List xs -> xs | _ -> []
let str = function `String s -> s | _ -> ""
let circuits exec = member "circuits" exec |> Option.fold ~none:[] ~some:list
let body circuit = member "body" circuit |> Option.fold ~none:[] ~some:list
let step row = member "step" row |> Option.fold ~none:"" ~some:str

let test_claims () =
  let map_source = source () in
  assert_true
    (S.claims_source ~filename ~source:map_source)
    "the map selector missed the approved balance-map source";
  assert_true
    (K.claims_source ~filename ~source:map_source)
    "the map checker entry point does not claim its own fixture";
  let boolean_source = read_file boolean_fixture in
  assert_true
    (not
       (S.claims_source ~filename:"boolean_transition.clog"
          ~source:boolean_source))
    "the map selector claimed the finite Boolean source";
  let privacy_source = read_file privacy_fixture in
  assert_true
    (not
       (S.claims_source ~filename:"privacy_bulletin_board.clog"
          ~source:privacy_source))
    "the map selector claimed the privacy source";
  let transfer_source = read_file transfer_fixture in
  assert_true (K.claims_source ~filename:transfer_fixture ~source:transfer_source)
    "the map selector missed the C4 transfer source";
  let cross_cell_source = read_file cross_cell_transfer_fixture in
  assert_true (K.claims_source ~filename:cross_cell_transfer_fixture ~source:cross_cell_source)
    "the map selector missed the C5 transfer source";
  let private_source = read_file private_accounting_fixture in
  assert_true (not (K.claims_source ~filename:private_accounting_fixture ~source:private_source))
    "the map selector claimed C3 from generic reads instead of its privacy markers";
  assert_true
    (not
       (S.claims_source ~filename:"cardano.clog"
          ~source:"parent(a, b).\nchild(b, c).\n"))
    "the map selector claimed a Cardano source"

let test_no_fallback () =
  (match B.check_source ~filename ~source:(source ()) with
  | Error _ -> ()
  | Ok _ -> fail "the Boolean route admitted the map source");
  (match P.check_source ~filename ~source:(source ()) with
  | Error _ -> ()
  | Ok _ -> fail "the privacy route admitted the map source");
  (match K.check_source ~filename ~source:(read_file boolean_fixture) with
  | Error _ -> ()
  | Ok _ -> fail "the map route admitted the Boolean source");
  match K.check_source ~filename ~source:(read_file privacy_fixture) with
  | Error _ -> ()
  | Ok _ -> fail "the map route admitted the privacy source"

let test_admission () =
  let contract = M.contract (checked (source ())) in
  assert_true (contract.M.frontend = "cardalog") "frontend identity changed";
  assert_true
    (contract.M.target = M.Midnight_zkir_v1)
    "target was not checked/preserved";
  assert_true
    (contract.M.name = "balances_map")
    "contract name was not retained";
  let ledger =
    List.find
      (fun (d : M.declaration) -> d.M.storage = M.Public_ledger)
      contract.M.declarations
  in
  assert_true
    (ledger.M.value_type = M.Map_bytes32_uint64)
    "ledger cell is not Map<Bytes32,Uint64>";
  assert_true
    (ledger.M.initial_value = M.Empty_map)
    "ledger cell is not initially empty";
  assert_true
    (ledger.M.source_metadata = None)
    "generic map cell acquired source metadata";
  assert_true
    (contract.M.map = ledger.M.id)
    "contract map does not resolve to the ledger cell";
  assert_true
    (List.length contract.M.entries = 2)
    "fixture entries were not retained";
  let read =
    List.find (fun (e : M.entry) -> e.M.name = "read_balance")
      contract.M.entries
  in
  let insert =
    List.find (fun (e : M.entry) -> e.M.name = "insert_and_read")
      contract.M.entries
  in
  assert_true (read.M.result_type = M.Uint64) "read entry result narrowed";
  assert_true
    (insert.M.result_type = M.Uint64)
    "insert entry result narrowed";
  assert_true
    (List.length read.M.arguments = 1)
    "read entry does not take exactly its key";
  assert_true
    (List.length insert.M.arguments = 2)
    "insert entry does not take exactly key and value";
  (* Independently scoped spellings resolve to distinct declaration IDs:
     both entries alias their key [key], yet share no declaration. *)
  let read_key = List.hd read.M.arguments in
  let insert_key = List.hd insert.M.arguments in
  assert_true
    (read_key <> insert_key)
    "cross-entry key aliases were not independently scoped";
  let declaration id =
    List.find
      (fun (d : M.declaration) -> d.M.id = id)
      contract.M.declarations
  in
  assert_true
    ((declaration read_key).M.name = "key"
    && (declaration insert_key).M.name = "key")
    "key aliases were not retained";
  assert_true
    ((declaration read_key).M.source_metadata = None
    && (declaration insert_key).M.source_metadata = None)
    "generic public inputs acquired source metadata";
  let key_of = function
    | M.Reference (id, _) -> id
    | _ -> fail "key source is not a resolved reference"
  in
  (match read.M.effects with
  | [
   M.Return_uint64
     { value = M.Map_read { map = read_map; key = read_key_expr; span = _ };
       span = _ };
  ] ->
      assert_true
        (read_map = ledger.M.id)
        "read does not target the ledger cell";
      assert_true
        (key_of read_key_expr = read_key)
        "read key resolves by name instead of declaration ID"
  | _ -> fail "read entry is not a single present lookup");
  (match insert.M.effects with
  | [
   M.Insert_disclosed
     { map = insert_map; key = insert_key_expr; value = insert_value_expr;
       span = _ };
   M.Return_uint64
     { value = M.Map_read { map = reread_map; key = reread_key_expr; span = _ };
       span = _ };
  ] ->
      assert_true
        (insert_map = ledger.M.id && reread_map = ledger.M.id)
        "insert/read does not target the ledger cell";
      assert_true
        (key_of insert_key_expr = insert_key
        && key_of reread_key_expr = insert_key)
        "insert and read keys do not resolve to one declaration ID";
      assert_true
        (key_of insert_value_expr = List.nth insert.M.arguments 1)
        "inserted value is not the entry value argument"
  | _ -> fail "insert entry is not insert-then-same-key-read");
  List.iter
    (fun (d : M.declaration) ->
      assert_true
        (d.M.span.M.filename = filename)
        "declaration span lost its source file")
    contract.M.declarations

let test_prepare_map () =
  let prepared = prepared (source ()) in
  (match Cabol_midnight.Product_service.map_capability prepared with
  | Some cap ->
      assert_true
        (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
        "C1 map capability did not survive the public product route"
  | None -> fail "public product route omitted its admitted C1 map capability");
  let exec =
    Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared)
  in
  let found = circuits exec in
  assert_true (List.length found = 2) "lowering lost a map circuit";
  let insert =
    List.find
      (fun c ->
        List.exists (fun row -> step row = "query-map-insert") (body c))
      found
  in
  let read =
    List.find
      (fun c ->
        not
          (List.exists (fun row -> step row = "query-map-insert") (body c)))
      found
  in
  let insert_steps = List.map step (body insert) in
  assert_true
    (List.filter (fun s -> s = "query-map-insert") insert_steps |> List.length
     = 1)
    "disclosed insertion did not lower exactly once";
  assert_true
    (List.filter (fun s -> s = "query-map-read") insert_steps |> List.length
     = 1)
    "insert circuit did not read back the inserted value exactly once";
  let read_steps = List.map step (body read) in
  assert_true
    (List.filter (fun s -> s = "query-map-read") read_steps |> List.length = 1)
    "read-only circuit did not remain a single map read";
  let descriptors =
    member "descriptors" exec |> Option.fold ~none:[] ~some:list
  in
  assert_true
    (List.exists
       (fun d -> member "max" d = Some (`String "18446744073709551615"))
       descriptors)
    "public Uint64 range was narrowed below the full unsigned64 maximum";
  let abi =
    Yojson.Safe.from_string (Cabol_midnight.Product_service.abi_text prepared)
  in
  let provenance =
    member "frontendProvenance" abi |> Option.value ~default:`Null
  in
  assert_true
    (member "format" provenance
     = Some (`String "cabol-midnight-map-input-v1"))
    "typed format ID is absent from provenance";
  assert_true
    (member "frontend" provenance = Some (`String "cardalog"))
    "frontend provenance was lost";
  let rec has_expression_spans = function
    | `Assoc fields ->
        let node = List.mem_assoc "kind" fields in
        (not node || List.mem_assoc "span" fields)
        && List.for_all (fun (_, value) -> has_expression_spans value) fields
    | `List values -> List.for_all has_expression_spans values
    | _ -> true
  in
  assert_true
    (has_expression_spans provenance)
    "typed provenance omitted source spans on nested expressions"

let test_prepare_transfers () =
  List.iter
    (fun fixture ->
      let prepared = prepared (read_file fixture) in
      assert_true
        (Cabol_midnight.Product_service.map_capability prepared <> None)
        (fixture ^ ": public product route omitted map capability");
      let abi =
        Yojson.Safe.from_string
          (Cabol_midnight.Product_service.abi_text prepared)
      in
      let provenance =
        member "frontendProvenance" abi |> Option.value ~default:`Null
      in
      assert_true
        (member "format" provenance
         = Some (`String "cabol-midnight-map-input-v1"))
        (fixture ^ ": prepare_map omitted typed map provenance");
      assert_true
        (member "frontend" provenance = Some (`String "cardalog"))
        (fixture ^ ": prepare_map lost CardaLog frontend provenance");
      let exec =
        Cabol_midnight.Exec_ir_emit.to_yojson
          (Cabol_midnight.Product_service.ir prepared)
      in
      assert_true
        (circuits exec <> [])
        (fixture ^ ": prepare_map emitted no circuits"))
    [ transfer_fixture; cross_cell_transfer_fixture ]

let test_accounting_adjustments () =
  let text = read_file accounting_fixture in
  let checked =
    match K.check_source ~filename:accounting_fixture ~source:text with
    | Ok checked -> checked
    | Error errors -> fail (String.concat "; "
        (List.map (fun d -> d.C.code ^ ": " ^ d.C.message) errors)) in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 4)
    "accounting source lost one of its four exported entries";
  List.iter (fun (name, operation) ->
    let entry = List.find (fun (entry : M.entry) -> entry.M.name = name)
      contract.M.entries in
    match entry.M.effects with
    | [M.Adjust_disclosed { operation = actual; map; key = M.Reference (key, key_span);
                             amount = M.Reference (amount, amount_span); span };
       M.Return_uint64 { value = M.Map_read { map = read_map;
         key = M.Reference (read_key, read_span); _ }; _ }] ->
        assert_true (actual = operation && map = contract.M.map && read_map = contract.M.map)
          (name ^ " adjustment selected the wrong operation/cell");
        assert_true (key = read_key && entry.M.arguments = [key; amount])
          (name ^ " adjustment lost the same-key/typed argument binding");
        assert_true (List.for_all (fun span -> span.M.filename = accounting_fixture)
          [key_span; amount_span; span; read_span])
          (name ^ " adjustment/read lost original spans")
    | _ -> fail (name ^ " did not lower to one adjustment and same-key read"))
    ["credit", M.Credit; "debit", M.Debit];
  let prepared = prepared text in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared) in
  assert_true (List.length (circuits exec) = 4)
    "public map preparation did not retain all four accounting circuits";
  let bad_key = replace_once text
      "add(argument(1), argument(2))" "add(argument(2), argument(1))" in
  assert_code "CARDALOG-MIDNIGHT-MAP-KEY" bad_key
    "adjustment key must be argument(1)";
  let bad_amount = replace_once text
      "subtract(argument(1), argument(2))" "subtract(argument(1), argument(1))" in
  assert_code "CARDALOG-MIDNIGHT-MAP-AMOUNT" bad_amount
    "adjustment amount must be argument(2)"

let test_renamed_contract () =
  let text = source () in
  let text = replace_once text "balances_map" "vault_map" in
  let text = replace_all text "read_balance" "get" in
  let text = replace_all text "insert_and_read" "put" in
  let text = replace_all text "balances" "vault" in
  let text = replace_all text "1, key, bytes32" "1, k, bytes32" in
  let text = replace_once text "2, amount, uint64" "2, v, uint64" in
  let contract = M.contract (checked text) in
  assert_true
    (contract.M.name = "vault_map")
    "renamed contract was not retained";
  assert_true
    (List.length contract.M.entries = 2)
    "renamed entries were not retained";
  let key_ids =
    List.concat_map
      (fun (e : M.entry) -> [ List.hd e.M.arguments ])
      contract.M.entries
  in
  assert_true
    (List.length key_ids = 2 && List.hd key_ids <> List.nth key_ids 1)
    "repeated cross-entry aliases were not independently scoped";
  let first = M.native_name (checked text) (List.hd key_ids) in
  let second = M.native_name (checked text) (List.nth key_ids 1) in
  assert_true
    (first <> second)
    "repeated cross-entry aliases lowered to one native name";
  let _ = prepared text in
  ()

let readonly_source =
  ":- module(ledger_view, [fetch/1]).\n\
   :- use_module(midnight_zkir_v1).\n\
   :- target(midnight_zkir_v1).\n\
   :- new_ledger(store, map(bytes32, uint64), empty_map).\n\
   :- predicate(fetch/1).\n\
   :- argument(fetch/1, 1, bytes32, in).\n\
   :- determinism(fetch/1, det).\n\
   :- public_input(fetch/1, 1, k, bytes32).\n\
   :- read_after_success(fetch/1, store, key(argument(1)), once).\n\
   :- entry(fetch/1, uint64).\n\
   fetch(K).\n"

let test_readonly_single_entry () =
  let contract = M.contract (checked readonly_source) in
  (match contract.M.entries with
  | [ entry ] ->
      assert_true
        (entry.M.name = "fetch")
        "single read-only entry was not retained";
      (match entry.M.effects with
      | [ M.Return_uint64 _ ] -> ()
      | _ -> fail "single read-only entry gained an effect");
      let _ = prepared readonly_source in
      ()
  | _ -> fail "single read-only entry set was not admitted")

let two_read_source =
  ":- module(viewer, [fetch/1, lookup/1]).\n\
   :- use_module(midnight_zkir_v1).\n\
   :- target(midnight_zkir_v1).\n\
   :- new_ledger(store, map(bytes32, uint64), empty_map).\n\
   :- predicate(fetch/1).\n\
   :- argument(fetch/1, 1, bytes32, in).\n\
   :- determinism(fetch/1, det).\n\
   :- public_input(fetch/1, 1, k, bytes32).\n\
   :- read_after_success(fetch/1, store, key(argument(1)), once).\n\
   :- entry(fetch/1, uint64).\n\
   :- predicate(lookup/1).\n\
   :- argument(lookup/1, 1, bytes32, in).\n\
   :- determinism(lookup/1, det).\n\
   :- public_input(lookup/1, 1, k, bytes32).\n\
   :- read_after_success(lookup/1, store, key(argument(1)), once).\n\
   :- entry(lookup/1, uint64).\n\
   fetch(K).\n\
   lookup(J).\n"

let test_repeated_read_shapes () =
  let contract = M.contract (checked two_read_source) in
  assert_true
    (List.length contract.M.entries = 2)
    "repeated read shapes were not admitted";
  List.iter
    (fun (e : M.entry) ->
      match e.M.effects with
      | [ M.Return_uint64 _ ] -> ()
      | _ -> fail ("entry " ^ e.M.name ^ " is not read-only"))
    contract.M.entries;
  let _ = prepared two_read_source in
  ()

let test_duplicate_effects_collapse () =
  let write =
    ":- write_after_success(insert_and_read/2, balances, \
     insert(argument(1), argument(2)), once, disclosed).\n"
  in
  let text = source () ^ write in
  let contract = M.contract (checked text) in
  let insert =
    List.find (fun (e : M.entry) -> e.M.name = "insert_and_read")
      contract.M.entries
  in
  assert_true
    (List.length insert.M.effects = 2)
    "duplicate identical inserts multiplied effects";
  let read_fact = "read_balance(Key).\n" in
  let renamed = replace_once text read_fact "read_balance(Other).\n" in
  let _ = checked renamed in
  let underscore =
    replace_once text read_fact "read_balance(_Key).\n"
  in
  let _ = checked underscore in
  let underscore_insert =
    replace_once underscore "insert_and_read(Key, Value)."
      "insert_and_read(_Key, _Value)."
  in
  let _ = checked underscore_insert in
  let _ = prepared underscore_insert in
  ()

let test_rejections () =
  let text = source () in
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (replace_once text ":- target(midnight_zkir_v1)."
       ":- target(midnight_zkir_v2).")
    "wrong target";
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (replace_once text ":- target(midnight_zkir_v1).\n" "")
    "missing target";
  assert_code "CARDALOG-MIDNIGHT-MAP-TYPE"
    (replace_once text
       ":- new_ledger(balances, map(bytes32, uint64), empty_map)."
       ":- new_ledger(balances, boolean, false).")
    "boolean ledger cell";
  assert_code "CARDALOG-MIDNIGHT-MAP-TYPE"
    (replace_once text "map(bytes32, uint64)" "map(bytes32, bytes32)")
    "wrong map value width";
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (replace_once text "empty_map" "sealed")
    "non-empty map initial";
  assert_code "CARDALOG-MIDNIGHT-MAP-TYPE"
    (replace_once text "argument(read_balance/1, 1, bytes32, in)"
       "argument(read_balance/1, 1, bytes16, in)")
    "narrow key width";
  assert_code "CARDALOG-MIDNIGHT-MAP-TYPE"
    (replace_once text "argument(insert_and_read/2, 2, uint64, in)"
       "argument(insert_and_read/2, 2, uint32, in)")
    "narrow value width";
  assert_code "CARDALOG-MIDNIGHT-MAP-ARITY"
    (replace_once text "argument(2)), once, disclosed)." "argument(2)), once).")
    "missing disclosure";
  assert_code "CARDALOG-MIDNIGHT-MAP-KEY"
    (replace_once text
       ":- read_after_success(insert_and_read/2, balances, \
        key(argument(1)), once)."
       ":- read_after_success(insert_and_read/2, balances, \
        key(argument(2)), once).")
    "read key differs from insert key";
  assert_code "CARDALOG-MIDNIGHT-MAP-KEY"
    (replace_once text "insert(argument(1), argument(2))"
       "insert(argument(2), argument(1))")
    "swapped insert positions";
  assert_code "CARDALOG-MIDNIGHT-MAP-REFERENCE"
    (replace_once text "insert(argument(1), argument(2))"
       "insert(argument(1), 5)")
    "constant insert value";
  assert_code "CARDALOG-MIDNIGHT-MAP-REFERENCE"
    (replace_once text "insert(argument(1), argument(2))"
       "insert(argument(1), witness('GET'))")
    "witness insert value";
  assert_code "CARDALOG-MIDNIGHT-MAP-REFERENCE"
    (replace_all text "key(argument(1))" "key(head(argument(1)))")
    "computed read key";
  assert_code "CARDALOG-MIDNIGHT-MAP-FACT"
    (replace_once text "read_balance(Key)." "read_balance(0).")
    "constant fact";
  assert_code "CARDALOG-MIDNIGHT-MAP-FACT"
    (replace_once text "insert_and_read(Key, Value)."
       "insert_and_read(Key, Key).")
    "repeated fact variable";
  assert_code "CARDALOG-MIDNIGHT-MAP-ARITY"
    (replace_once text ":- predicate(read_balance/1)."
       ":- predicate(read_balance/1, unexpected).")
    "extra predicate argument";
  assert_code "CARDALOG-MIDNIGHT-MAP-FACT"
    (replace_once text "read_balance(Key)." "read_balance(_).")
    "anonymous read fact variable";
  assert_code "CARDALOG-MIDNIGHT-MAP-FACT"
    (replace_once text "insert_and_read(Key, Value)."
       "insert_and_read(_, Value).")
    "anonymous insert key variable";
  assert_code "CARDALOG-MIDNIGHT-MAP-FACT"
    (replace_once text "insert_and_read(Key, Value)."
       "insert_and_read(Key, _).")
    "anonymous insert value variable";
  assert_code "CARDALOG-MIDNIGHT-MAP-RULE-BODY"
    (replace_once text "read_balance(Key)." "read_balance(Key) :- true.")
    "fact with body";
  assert_code "CARDALOG-MIDNIGHT-MAP-FACT"
    (replace_once text "read_balance(Key).\ninsert_and_read(Key, Value).\n" "")
    "empty clause set";
  assert_code "CARDALOG-MIDNIGHT-MAP-CLAUSE"
    (text ^ "helper(Q).\n")
    "fact on unexported predicate";
  assert_code "CARDALOG-MIDNIGHT-MAP-QUERY"
    (text ^ "?- read_balance(K).\n")
    "extra query";
  assert_code "CARDALOG-MIDNIGHT-MAP-ORDER"
    (replace_once text
       ":- write_after_success(insert_and_read/2, balances, \
        insert(argument(1), argument(2)), once, disclosed).\n\
        :- read_after_success(insert_and_read/2, balances, key(argument(1)), \
        once)."
       ":- read_after_success(insert_and_read/2, balances, key(argument(1)), \
        once).\n\
        :- write_after_success(insert_and_read/2, balances, \
        insert(argument(1), argument(2)), once, disclosed).")
    "reversed insert/read order";
  assert_code "CARDALOG-MIDNIGHT-MAP-ALIAS"
    (replace_once text
       ":- public_input(insert_and_read/2, 2, amount, uint64)."
       ":- public_input(insert_and_read/2, 2, key, uint64).")
    "duplicate scoped alias";
  assert_code "CARDALOG-MIDNIGHT-MAP-ALIAS"
    (replace_once text
       ":- public_input(read_balance/1, 1, key, bytes32)."
       ":- public_input(read_balance/1, 1, balances, bytes32).")
    "alias shadowing the ledger cell";
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (replace_once text ":- determinism(read_balance/1, det)."
       ":- determinism(read_balance/1, semidet).")
    "semidet read determinism";
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (text ^ ":- ledger_argument(read_balance/1, 1, balances).\n")
    "ledger_argument on a map entry";
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (text ^ ":- host_callback('GET-LOCAL-WITNESS', 0, bytes32).\n")
    "privacy callback on a map contract";
  assert_code "CARDALOG-MIDNIGHT-MAP-GUARD"
    (text ^ ":- require_after_success(read_balance/1, equal(argument(1), argument(1)), \"IGNORED\").\n")
    "unconsumed guard on an ordinary map entry";
  assert_code "CARDALOG-MIDNIGHT-MAP-ENTRY"
    (text ^ ":- predicate(missing/1).\n")
    "directive on an unexported entry";
  assert_code "CARDALOG-MIDNIGHT-MAP-DUPLICATE"
    (replace_once text "[read_balance/1, insert_and_read/2]"
       "[read_balance/1, read_balance/1]")
    "duplicate export";
  assert_code "CARDALOG-MIDNIGHT-MAP-EXPORT"
    (replace_once text "[read_balance/1, insert_and_read/2]" "[]")
    "empty export set";
  assert_code "CARDALOG-MIDNIGHT-MAP-ENTRY"
    (replace_once text "[read_balance/1, insert_and_read/2]"
       "[read_balance/1, insert_and_read/3]")
    "ternary export";
  assert_code "CARDALOG-MIDNIGHT-MAP-KEY"
    (text
     ^ ":- read_after_success(read_balance/1, balances, key(argument(2)), \
        once).\n")
    "contradictory second read";
  assert_code "CARDALOG-MIDNIGHT-MAP-VALUE"
    (text
     ^ ":- write_after_success(insert_and_read/2, balances, \
        insert(argument(1), argument(1)), once, disclosed).\n")
    "contradictory second insert";
  assert_code "CARDALOG-MIDNIGHT-MAP-WRITE"
    (text
     ^ ":- write_after_success(read_balance/1, balances, \
        insert(argument(1), argument(2)), once, disclosed).\n")
    "insert on a read-only entry";
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE"
    (replace_once text ":- entry(read_balance/1, uint64)."
       ":- entry(read_balance/1, unit).")
    "unit entry result"

let test_original_spans () =
  let span =
    first_span
      (replace_once (source ()) ":- target(midnight_zkir_v1)."
         ":- target(midnight_zkir_v2).")
  in
  assert_true
    (span.C.filename = filename)
    "rejection span lost its source file";
  assert_true
    (span.C.line_start >= 1 && span.C.line_end >= span.C.line_start)
    "rejection span is not an ordered source range"

let check_fixture path =
  match K.check_source ~filename:path ~source:(read_file path) with
  | Ok checked -> checked
  | Error errors -> fail ("expected checked CardaLog transfer, got: " ^
      String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors))

let test_transfer_entries () =
  let c4 = M.contract (check_fixture transfer_fixture) in
  let c4_transfer = List.find (fun (e : M.entry) -> e.M.name = "transfer") c4.M.entries in
  (match c4_transfer.M.effects with
   | [M.Transfer_disclosed {map; source_key=M.Reference (source_id,_); target_key=M.Reference (target_id,_);
        amount=M.Reference (amount_id,_); same_key_rejection; _};
      M.Return_uint64 {value=M.Map_read {map=read_map; key=M.Reference (read_key,_); _}; _}] ->
       assert_true (map = c4.M.map && read_map = map) "C4 transfer/read use the one map";
       assert_true (source_id <> target_id && target_id = read_key && amount_id <> source_id && amount_id <> target_id)
         "C4 source/target/amount bindings are distinct and result returns target";
       assert_true (same_key_rejection.M.code = "CARDALOG-TRANSFER-SAME-KEY") "C4 equality rejection is retained"
   | _ -> fail "C4 did not lower to one guarded shared transfer effect and target read");
  let c5 = M.contract (check_fixture cross_cell_transfer_fixture) in
  assert_true (List.length c5.M.additional_maps = 1) "C5 declares its second map cell";
  let c5_transfer = List.find (fun (e : M.entry) -> e.M.name = "move_to_reserve") c5.M.entries in
  (match c5_transfer.M.effects with
   | [M.Cross_cell_transfer_disclosed {source_map; target_map; key=M.Reference (key_id,_); amount=M.Reference (amount_id,_); _};
      M.Return_uint64 {value=M.Map_read {map=return_map;key=M.Reference (return_key,_);_};_}] ->
       assert_true (source_map = c5.M.map && target_map = List.hd c5.M.additional_maps && return_map = target_map)
         "C5 source, target and result map identities are ordered";
       assert_true (key_id = return_key && key_id <> amount_id) "C5 shares its public key and amount correctly"
   | _ -> fail "C5 did not lower to the shared ordered cross-cell transfer effect")

let test_transfer_rejections_and_renaming () =
  let c4 = read_file transfer_fixture in
  let c5 = read_file cross_cell_transfer_fixture in
  let rejected label source = match K.check_source ~filename:"mutated.clog" ~source with
    | Ok _ -> fail (label ^ " was accepted") | Error _ -> () in
  rejected "C4 guard on amount instead of the actual keys" (replace_once c4
    "not_equal(argument(1), argument(2))" "not_equal(argument(1), argument(3))");
  rejected "C4 extra guard" (replace_once c4
    ":- require_after_success(transfer/3, not_equal(argument(1), argument(2)), \"TRANSFER-SAME-KEY\")."
    ":- require_after_success(transfer/3, not_equal(argument(1), argument(2)), \"TRANSFER-SAME-KEY\").\n:- require_after_success(transfer/3, not_equal(argument(1), argument(2)), \"LATE\").");
  rejected "C4 swapped debit and credit bindings" (replace_once c4
    "subtract(argument(1), argument(3))" "subtract(argument(2), argument(3))");
  rejected "C4 mismatched transfer amounts" (replace_once c4
    "add(argument(2), argument(3))" "add(argument(2), argument(2))");
  rejected "C4 return reads the source key" (replace_once c4
    "read_after_success(transfer/3, balances, key(argument(2))"
    "read_after_success(transfer/3, balances, key(argument(1))");
  rejected "C4 extra transfer effect" (replace_once c4
    ":- read_after_success(transfer/3, balances, key(argument(2)), once)."
    ":- write_after_success(transfer/3, balances, add(argument(1), argument(3)), once, disclosed).\n:- read_after_success(transfer/3, balances, key(argument(2)), once).");
  rejected "C5 swapped source and target maps" (replace_once c5
    "write_after_success(move_to_reserve/2, balances, subtract(argument(1), argument(2))"
    "write_after_success(move_to_reserve/2, reserves, subtract(argument(1), argument(2))");
  rejected "C5 returns the source cell" (replace_once c5
    "read_after_success(move_to_reserve/2, reserves, key(argument(1))"
    "read_after_success(move_to_reserve/2, balances, key(argument(1))");
  rejected "C5 mismatched target key" (replace_once c5
    "add(argument(1), argument(2)), once, disclosed).\n:- read_after_success(move_to_reserve/2, reserves, key(argument(1))"
    "add(argument(2), argument(2)), once, disclosed).\n:- read_after_success(move_to_reserve/2, reserves, key(argument(1))");
  rejected "C5 effect on another cell hidden beside transfer" (replace_once c5
    ":- write_after_success(move_to_reserve/2, reserves, add(argument(1), argument(2)), once, disclosed)."
    ":- write_after_success(move_to_reserve/2, reserves, add(argument(1), argument(2)), once, disclosed).\n:- write_after_success(move_to_reserve/2, balances, insert(argument(1), argument(2)), once, disclosed).");
  rejected "malformed C4 write arity" (replace_once c4
    ":- write_after_success(transfer/3, balances, subtract(argument(1), argument(3)), once, disclosed)."
    ":- write_after_success(transfer/3).");
  let c5_with_duplicate_write = replace_once c5
    ":- write_after_success(seed_balance/2, balances, insert(argument(1), argument(2)), once, disclosed)."
    ":- write_after_success(seed_balance/2, balances, insert(argument(1), argument(2)), once, disclosed).\n:- write_after_success(seed_balance/2, balances, insert(argument(1), argument(2)), once, disclosed)." in
  (match K.check_source ~filename:"duplicate.clog" ~source:c5_with_duplicate_write with
   | Ok _ -> () | Error _ -> fail "identical C5 write fact lost set semantics");
  let c5_with_duplicate_read = replace_once c5
    ":- read_after_success(seed_balance/2, balances, key(argument(1)), once)."
    ":- read_after_success(seed_balance/2, balances, key(argument(1)), once).\n:- read_after_success(seed_balance/2, balances, key(argument(1)), once)." in
  (match K.check_source ~filename:"duplicate.clog" ~source:c5_with_duplicate_read with
   | Ok _ -> () | Error _ -> fail "identical C5 read fact lost set semantics");
  rejected "C5 read on another cell hidden beside seed read" (replace_once c5
    ":- read_after_success(seed_balance/2, balances, key(argument(1)), once)."
    ":- read_after_success(seed_balance/2, balances, key(argument(1)), once).\n:- read_after_success(seed_balance/2, reserves, key(argument(1)), once).");
  rejected "malformed C5 read arity" (replace_once c5
    ":- read_after_success(seed_balance/2, balances, key(argument(1)), once)."
    ":- read_after_success(seed_balance/2).");
  let swap_lines source first second =
    let pair = first ^ "\n" ^ second in
    replace_once source pair (second ^ "\n" ^ first) in
  let c4_source_write = ":- write_after_success(transfer/3, balances, subtract(argument(1), argument(3)), once, disclosed)." in
  let c4_target_write = ":- write_after_success(transfer/3, balances, add(argument(2), argument(3)), once, disclosed)." in
  (match K.check_source ~filename:"reordered.clog" ~source:(swap_lines c4 c4_source_write c4_target_write) with
   | Ok _ -> () | Error _ -> fail "C4 directive text order was treated as execution order");
  let c5_source_write = ":- write_after_success(move_to_reserve/2, balances, subtract(argument(1), argument(2)), once, disclosed)." in
  let c5_target_write = ":- write_after_success(move_to_reserve/2, reserves, add(argument(1), argument(2)), once, disclosed)." in
  (match K.check_source ~filename:"reordered.clog" ~source:(swap_lines c5 c5_source_write c5_target_write) with
   | Ok _ -> () | Error _ -> fail "C5 directive text order was treated as execution order");
  let renamed = replace_all
    (replace_all
      (replace_all
        (replace_all
          (replace_all c4 "balances_transfer" "fund_movement") "balances" "vault")
        "transfer" "move_funds") "initialize" "seed_vault")
    "read_balance" "lookup_vault" in
  match K.check_source ~filename:"renamed.clog" ~source:renamed with
  | Ok _ -> ()
  | Error ds -> fail ("renamed C4 identifiers were rejected: " ^ String.concat "; "
      (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) ds))

let cli_sources () : F.map_source =
  {
    F.claims_source = K.claims_source;
    check_source = K.check_source;
  }

let test_cli_check_routes_map () =
  let privacy : F.privacy_source =
    {
      F.claims_source = P.claims_source;
      check_source = P.check_source;
    }
  in
  let run args =
    F.run ~composition_source:{ F.claims_source = K.claims_composition_source;
                                check_source = K.check_composition_source }
      ~map_source:(cli_sources ()) ~privacy_source:privacy
      ~check_source:B.check_source args
  in
  assert_true
    (run [ "check"; map_fixture ] = 0)
    "public CLI check did not admit the map fixture through the map route";
  assert_true (run [ "check"; transfer_fixture ] = 0)
    "public CLI check did not route C4 through the map path";
  assert_true (run [ "check"; cross_cell_transfer_fixture ] = 0)
    "public CLI check did not route C5 through the map path";
  assert_true
    (run [ "check"; boolean_fixture ] = 0)
    "public CLI check did not preserve the Boolean route";
  assert_true (run ["check"; private_accounting_fixture] = 0)
    "public CLI check did not route map/privacy composition through native preparation";
  let bad =
    replace_once (source ()) ":- target(midnight_zkir_v1)."
      ":- target(midnight_zkir_v2)."
  in
  let path = Filename.temp_file "cardalog_map_bad" ".clog" in
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel bad);
  let status = run [ "check"; path ] in
  (try Sys.remove path with Sys_error _ -> ());
  assert_true
    (status = 2)
    "a claimed-but-bad map source did not fail closed instead of falling back";
  let malformed_privacy = replace_once (read_file private_accounting_fixture)
    ":- entry_local(debit/2, derived_key, bytes32, derived(persistent_hash(\"bboard:pk:\", local_secret)))."
    "" in
  let privacy_path = Filename.temp_file "cardalog_privacy_bad" ".clog" in
  let channel = open_out_bin privacy_path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel malformed_privacy);
  let privacy_status = run ["check"; privacy_path] in
  (try Sys.remove privacy_path with Sys_error _ -> ());
  assert_true (privacy_status = 2)
    "malformed source with genuine privacy markers did not fail closed through composition"

let test_private_accounting_composition () =
  let source = read_file private_accounting_fixture in
  assert_true (K.claims_composition_source ~filename:private_accounting_fixture ~source)
    "the composed map/privacy source was not selected";
  let checked = match K.check_composition_source ~filename:private_accounting_fixture ~source with
    | Ok checked -> checked
    | Error errors -> fail ("expected checked composition, got: " ^
        String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["debit"])
    "composition should protect exactly the debit entry";
  let rejected label source = match K.check_composition_source ~filename:private_accounting_fixture ~source with
    | Ok _ -> fail (label ^ " was accepted") | Error _ -> () in
  rejected "extra second guard" (replace_once source
    ":- require_after_success(debit/2, equal(local(derived_key), argument(1)), \"NOT THE ACCOUNT OWNER\")."
    ":- require_after_success(debit/2, equal(local(derived_key), argument(1)), \"NOT THE ACCOUNT OWNER\").\n:- require_after_success(debit/2, equal(local(derived_key), argument(1)), \"LATE\").");
  rejected "privacy statement in read entry" (replace_once source
    ":- predicate(read_balance/1)."
    ":- entry_local(read_balance/1, stray, bytes32, witness('GET-LOCAL-WITNESS')).\n:- predicate(read_balance/1).");
  rejected "privacy statement in initialize entry" (replace_once source
    ":- predicate(initialize/2)."
    ":- entry_local(initialize/2, stray, bytes32, witness('GET-LOCAL-WITNESS')).\n:- predicate(initialize/2).")

let test_guarded_transfer_composition () =
  let path = "test/midnight_family/fixtures/map_private_transfer.clog" in
  let source = read_file path in
  assert_true (K.claims_composition_source ~filename:path ~source)
    "guarded transfer did not select the CardaLog composition route";
  let checked = match K.check_composition_source ~filename:path ~source with
    | Ok checked -> checked
    | Error errors -> fail ("expected guarded transfer, got: " ^
        String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["transfer"])
    "C7 must protect exactly the transfer entry";
  let map = M.contract (Cabol_midnight.Map_privacy_input.checked_map checked) in
  let transfer = List.find (fun (entry : M.entry) -> entry.M.name="transfer") map.M.entries in
  (match transfer.M.effects with
   | [M.Transfer_disclosed {source_key=M.Reference (source_key,_); target_key=M.Reference (target_key,_); _};
      M.Return_uint64 {value=M.Map_read {key=M.Reference (read_key,_); _}; _}] ->
       assert_true (source_key=List.nth transfer.M.arguments 0 &&
         target_key=List.nth transfer.M.arguments 1 && read_key=target_key)
         "C7 must retain source-key ownership binding and target read"
   | _ -> fail "C7 did not lower to an atomic transfer and target read");
  let wrong_guard = replace_once source
    "equal(local(derived_key), argument(1))"
    "equal(local(derived_key), argument(2))" in
  match K.check_composition_source ~filename:path ~source:wrong_guard with
  | Ok _ -> fail "C7 accepted ownership of the target account instead of the source"
  | Error _ -> ()

let test_private_cross_cell_transfer () =
  let path="test/midnight_family/fixtures/map_private_cross_cell_transfer.clog" in
  let source=read_file path in
  assert_true (K.claims_composition_source ~filename:path ~source) "C8 did not select CardaLog composition";
  let checked=match K.check_composition_source ~filename:path ~source with
    | Ok x -> x | Error ds -> fail ("expected private cross-cell transfer, got: " ^
        String.concat "; " (List.map (fun (d:C.diagnostic)->d.C.code ^ ": " ^ d.C.message) ds)) in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked=["move_to_reserve"])
    "C8 must protect exactly the cross-cell transfer entry";
  let map=M.contract (Cabol_midnight.Map_privacy_input.checked_map checked) in
  let move=List.find (fun (e:M.entry)->e.M.name="move_to_reserve") map.M.entries in
  (match move.M.effects with [M.Cross_cell_transfer_disclosed _; M.Return_uint64 _] -> () | _ -> fail "C8 did not preserve the atomic cross-cell transfer");
  (match K.check_composition_source ~filename:path ~source:(replace_once source
      "equal(local(derived_key), argument(1))" "equal(local(derived_key), argument(2))") with
   | Ok _ -> fail "C8 accepted ownership comparison against the amount" | Error _ -> ())

let test_bounded_vector_source () =
  let path="test/midnight_family/vector_boundary/bounded_vector_working_return.clog" in
  let source=read_file path in
  assert_true (VC.claims_source ~filename:path ~source) "CardaLog vector source was not selected";
  let checked=match VC.check_source ~filename:path ~source with Ok x->x | Error ds -> fail ("CardaLog vector check failed: " ^ String.concat "; " (List.map (fun (d:C.diagnostic)->d.C.code) ds)) in
  assert_true (List.length (Cabol_midnight.Bounded_vector_input.contract checked).entries=5) "CardaLog vector route must preserve all five roles";
  let rejects changed=match VC.check_source ~filename:path ~source:changed with Ok _->false|Error _->true in
  assert_true (rejects (replace_once source "element(argument(1), 0)" "element(argument(1), 2)")) "CardaLog accepted an out-of-range vector index";
  assert_true (rejects (replace_once source "set_second(Values)." "set_first(Values)."))
    "CardaLog accepted a duplicate fact in place of one declared predicate";
  assert_true (rejects (replace_once source "read_after_success(read_counter/0, counter, once)."
    "read_after_success(read_counter/1, counter, once)."))
    "CardaLog accepted a declaration with the wrong predicate arity";
  let append_directive directive =
    replace_once source "set_first(Values)." (directive ^ "\nset_first(Values).") in
  List.iter (fun (kind,directive) ->
    assert_true (rejects (append_directive directive)) ("CardaLog accepted undeclared or malformed " ^ kind)) [
      "write", ":- write_after_success(ghost/1, counter, element(argument(1), 0), once, disclosed).";
      "write wrong arity", ":- write_after_success(set_first/2, counter, element(argument(1), 0), once, disclosed).";
      "write malformed indicator", ":- write_after_success(ghost, counter, element(argument(1), 0), once, disclosed).";
      "read", ":- read_after_success(ghost/1, counter, once).";
      "read wrong arity", ":- read_after_success(read_counter/1, counter, once).";
      "read malformed indicator", ":- read_after_success(ghost, counter, once).";
      "return", ":- return_after_success(ghost/1, element(argument(1), 0), once).";
      "return wrong arity", ":- return_after_success(set_first/2, element(argument(1), 0), once).";
      "return malformed indicator", ":- return_after_success(ghost, element(argument(1), 0), once)."];
  let renamed=replace_all source "set_second" "store_tail" in
  assert_true (match VC.check_source ~filename:path ~source:renamed with Ok _->true|Error _->false)
    "CardaLog vector checker hard-coded a fixture role name";
  let checked_for filename source = match VC.check_source ~filename ~source with
    | Ok checked -> Cabol_midnight.Bounded_vector_input.contract checked
    | Error ds -> fail ("CardaLog vector identity check failed: " ^ String.concat "; " (List.map (fun (d:C.diagnostic)->d.C.code) ds)) in
  assert_true ((checked_for "different_filename.clog" source).name="bounded_vector_working_return")
    "CardaLog vector contract identity must come from the declared module";
  let renamed_module=replace_once source "module(bounded_vector_working_return," "module(vector_identity," in
  assert_true ((checked_for "different_filename.clog" renamed_module).name="vector_identity")
    "CardaLog vector module renaming must preserve its source identity"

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
  let map_checked = checked (source ()) in
  let map_prepared =
    match Cabol_midnight.Product_service.prepare_map ~ir_major:3 map_checked with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("v3 map preparation failed: " ^ String.concat "; "
        (List.map (fun d -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
  assert_v3_prepared "map" map_prepared;
  let composition_source = read_file private_accounting_fixture in
  let composition_checked =
    match K.check_composition_source
        ~filename:private_accounting_fixture ~source:composition_source with
    | Ok checked -> checked
    | Error errors -> fail ("v3 composition admission failed: " ^
        String.concat "; "
          (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
  let composition_prepared =
    match Cabol_midnight.Product_service.prepare_map_privacy ~ir_major:3 composition_checked with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("v3 composition preparation failed: " ^ String.concat "; "
        (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
  assert_v3_prepared "composition" composition_prepared


let field_store_source = {|:- module(field_store, [store/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).

:- predicate(store/2).
:- argument(store/2, 1, bytes32, in).
:- argument(store/2, 2, field, in).
:- determinism(store/2, det).
:- public_input(store/2, 1, key, bytes32).
:- public_input(store/2, 2, commitment, field).
:- write_after_success(store/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- entry(store/2, unit).

store(Key, Value).
|}

let test_field_store () =
  assert_true
    (S.claims_source ~filename:"field_store.clog" ~source:field_store_source)
    "the map selector missed the standalone Field store source";
  let checked_result = checked field_store_source in
  let contract = M.contract checked_result in
  let ledger = List.find (fun (d : M.declaration) -> d.storage = M.Public_ledger) contract.declarations in
  assert_true (ledger.value_type = M.Map_bytes32_field) "Field ledger type lost";
  let entry = List.find (fun (e : M.entry) -> e.name = "store") contract.entries in
  assert_true (entry.result_type = M.Unit) "Field entry must return Unit";
  (match entry.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "Field store did not lower to standalone disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked_result with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Field store preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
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
    ":- write_after_success(store/2, registry, insert(argument(1), argument(2)), once, disclosed)."
    ":- write_after_success(store/2, registry, insert(argument(1), argument(2)), once, revealed)." in
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE" undisclosed "Field undisclosed insert refused";
  let wrong_value = replace_once field_store_source
    ":- argument(store/2, 2, field, in)."
    ":- argument(store/2, 2, uint64, in)." in
  assert_code "CARDALOG-MIDNIGHT-MAP-TYPE" wrong_value "Field wrong value refused"

let assert_field_capability label prepared expected_shapes =
  match Cabol_midnight.Product_service.map_capability prepared with
  | Some cap ->
      assert_true (member "id" cap = Some (`String "c1-map-bytes32-field-v1"))
        (label ^ ": capability id");
      assert_true (member "valueWidth" cap = Some (`Int 32))
        (label ^ ": valueWidth");
      let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
      let shapes = List.sort String.compare (List.filter_map (fun row ->
        match member "queryShape" row with Some (`String s) -> Some s | _ -> None) rows) in
      assert_true (shapes = expected_shapes)
        (label ^ ": queryShapes " ^ String.concat "," shapes)
  | None -> fail (label ^ ": Field route omitted capability")

let prepare_field label text expected_shapes expected_returns =
  List.iter (fun ir_major ->
    let checked_result = checked text in
    let prepared =
      match Cabol_midnight.Product_service.prepare_map ~ir_major checked_result with
      | Ok prepared -> prepared
      | Error diagnostics -> fail (label ^ " preparation failed ir_major="
          ^ string_of_int ir_major ^ ": " ^
          String.concat "; "
            (List.map (fun d -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
    assert_field_capability (label ^ " ir_major=" ^ string_of_int ir_major)
      prepared expected_shapes;
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson
        (Cabol_midnight.Product_service.ir prepared) in
    let cs = circuits exec in
    assert_true (List.length cs = List.length expected_shapes)
      (label ^ ": exec circuit count");
    let returns = List.sort String.compare (List.filter_map (fun circuit ->
      match member "returnType" circuit with
      | Some (`String s) -> Some s | _ -> None) cs) in
    assert_true (returns = List.sort String.compare expected_returns)
      (label ^ ": exec returnTypes " ^ String.concat "," returns);
    let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
        (Cabol_midnight.Product_service.ir prepared) in
    let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
    assert_true (rows <> []) (label ^ ": zkir circuits");
    let candidates = List.filter_map (fun row ->
      member "officialIrSourceJsonCandidate" row) rows in
    assert_true (candidates <> []) (label ^ ": zkir candidates");
    List.iter (fun candidate ->
      match member "version" candidate with
      | Some (`Assoc fields) ->
          assert_true (List.assoc_opt "major" fields = Some (`Int ir_major))
            (label ^ ": zkir major")
      | _ -> fail (label ^ ": zkir version envelope")) candidates;
    let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files
        ~ir_major (Cabol_midnight.Product_service.ir prepared) in
    assert_true (files <> []) (label ^ ": candidate files");
    List.iter (fun (_name, _path, content) ->
      match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
      | Ok bytes ->
          let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:"
            else "midnight:ir-source[v2-generic]:" in
          assert_true (String.length bytes >= String.length header &&
            String.sub bytes 0 (String.length header) = header)
            (label ^ ": bzkir header")
      | Error error -> fail (label ^ ": bzkir: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
      files)
    [2; 3]

let field_present_read_source = {|:- module(field_read, [fetch/1]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- predicate(fetch/1).
:- argument(fetch/1, 1, bytes32, in).
:- determinism(fetch/1, det).
:- public_input(fetch/1, 1, key, bytes32).
:- read_after_success(fetch/1, registry, key(argument(1)), once).
:- entry(fetch/1, field).
fetch(Key).
|}

let test_field_present_read () =
  assert_true
    (S.claims_source ~filename:"field_read.clog" ~source:field_present_read_source)
    "the map selector missed the Field present-read source";
  let contract = M.contract (checked field_present_read_source) in
  let ledger = List.find (fun (d : M.declaration) -> d.M.storage = M.Public_ledger)
      contract.M.declarations in
  assert_true (ledger.M.value_type = M.Map_bytes32_field) "Field ledger type lost";
  (match contract.M.entries with
   | [entry] ->
       assert_true (entry.M.name = "fetch") "present-read entry name changed";
       assert_true (entry.M.result_type = M.Field) "present-read entry must return Field";
       assert_true (List.length entry.M.arguments = 1)
         "present-read takes exactly its key";
       (match entry.M.effects with
        | [M.Return_field { value = M.Map_read { map; key = M.Reference (key_id, _); _ }; _ }] ->
            assert_true (map = contract.M.map) "present-read targeted the wrong cell";
            assert_true (entry.M.arguments = [key_id])
              "present-read does not use its key argument"
        | _ -> fail "present-read is not a single Field map read")
   | _ -> fail "present-read contract must hold exactly one entry");
  prepare_field "field present-read" field_present_read_source
    ["present-read"] ["Field"]

let field_insert_present_read_source = {|:- module(field_insert_read, [insert_and_read/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- predicate(insert_and_read/2).
:- argument(insert_and_read/2, 1, bytes32, in).
:- argument(insert_and_read/2, 2, field, in).
:- determinism(insert_and_read/2, det).
:- public_input(insert_and_read/2, 1, key, bytes32).
:- public_input(insert_and_read/2, 2, commitment, field).
:- write_after_success(insert_and_read/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(insert_and_read/2, registry, key(argument(1)), once).
:- entry(insert_and_read/2, field).
insert_and_read(Key, Value).
|}

let test_field_insert_present_read () =
  let contract = M.contract (checked field_insert_present_read_source) in
  (match contract.M.entries with
   | [entry] ->
       assert_true (entry.M.name = "insert_and_read") "insert-present-read entry name changed";
       assert_true (entry.M.result_type = M.Field)
         "insert-present-read entry must return Field";
       assert_true (List.length entry.M.arguments = 2)
         "insert-present-read takes exactly key and value";
       (match entry.M.effects with
        | [M.Insert_disclosed { map; key = M.Reference (insert_key, _);
                                value = M.Reference (insert_value, _); _ };
           M.Return_field { value = M.Map_read { map = read_map;
                                                 key = M.Reference (read_key, _); _ }; _ }] ->
            assert_true (map = contract.M.map && read_map = contract.M.map)
              "insert-present-read targeted the wrong cell";
            assert_true (insert_key = read_key)
              "insert and readback keys resolved to different IDs";
            assert_true (entry.M.arguments = [insert_key; insert_value])
              "insert-present-read arguments are not key then value"
        | _ -> fail "insert-present-read is not insert-then-same-key-read")
   | _ -> fail "insert-present-read contract must hold exactly one entry");
  prepare_field "field insert-present-read" field_insert_present_read_source
    ["insert-present-read"] ["Field"]

let field_multi_entry_source = {|:- module(field_registry, [store/2, insert_and_read/2, fetch/1]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- predicate(store/2).
:- argument(store/2, 1, bytes32, in).
:- argument(store/2, 2, field, in).
:- determinism(store/2, det).
:- public_input(store/2, 1, key, bytes32).
:- public_input(store/2, 2, commitment, field).
:- write_after_success(store/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- entry(store/2, unit).
:- predicate(insert_and_read/2).
:- argument(insert_and_read/2, 1, bytes32, in).
:- argument(insert_and_read/2, 2, field, in).
:- determinism(insert_and_read/2, det).
:- public_input(insert_and_read/2, 1, key, bytes32).
:- public_input(insert_and_read/2, 2, commitment, field).
:- write_after_success(insert_and_read/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(insert_and_read/2, registry, key(argument(1)), once).
:- entry(insert_and_read/2, field).
:- predicate(fetch/1).
:- argument(fetch/1, 1, bytes32, in).
:- determinism(fetch/1, det).
:- public_input(fetch/1, 1, key, bytes32).
:- read_after_success(fetch/1, registry, key(argument(1)), once).
:- entry(fetch/1, field).
store(Key, Value).
insert_and_read(Key, Value).
fetch(Key).
|}

let test_field_multi_entry_combined () =
  let contract = M.contract (checked field_multi_entry_source) in
  assert_true (List.length contract.M.entries = 3)
    "combined Field contract must hold three entries";
  let store = List.find (fun (e : M.entry) -> e.M.name = "store") contract.M.entries in
  assert_true (store.M.result_type = M.Unit) "store must return Unit";
  (match store.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "store did not lower to a single disclosed insert");
  let readback = List.find (fun (e : M.entry) -> e.M.name = "insert_and_read") contract.M.entries in
  assert_true (readback.M.result_type = M.Field) "readback must return Field";
  (match readback.M.effects with
   | [M.Insert_disclosed _; M.Return_field _] -> ()
   | _ -> fail "readback is not insert-then-same-key-read");
  let fetch = List.find (fun (e : M.entry) -> e.M.name = "fetch") contract.M.entries in
  assert_true (fetch.M.result_type = M.Field) "fetch must return Field";
  (match fetch.M.effects with
   | [M.Return_field _] -> ()
   | _ -> fail "fetch is not a single Field map read");
  prepare_field "field combined" field_multi_entry_source
    ["insert-present-read"; "insert-unit"; "present-read"] ["Field"; "Field"; "[]"]

let test_field_shapes_negative () =
  let mismatched_key = replace_once field_insert_present_read_source
    ":- read_after_success(insert_and_read/2, registry, key(argument(1)), once)."
    ":- read_after_success(insert_and_read/2, registry, key(argument(2)), once)." in
  assert_code "CARDALOG-MIDNIGHT-MAP-KEY" mismatched_key "Field mismatched read key";
  let uint64_result = replace_once field_present_read_source
    ":- entry(fetch/1, field)."
    ":- entry(fetch/1, uint64)." in
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE" uint64_result "uint64 result on a Field map";
  let unit_with_read = replace_once field_insert_present_read_source
    ":- entry(insert_and_read/2, field)."
    ":- entry(insert_and_read/2, unit)." in
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE" unit_with_read "unit result with a Field read";
  let field_on_uint64 = replace_once (source ())
    ":- entry(read_balance/1, uint64)."
    ":- entry(read_balance/1, field)." in
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE" field_on_uint64 "field result on a Uint64 map";
  let credit = replace_once field_insert_present_read_source
    "insert(argument(1), argument(2))" "add(argument(1), argument(2))" in
  assert_code "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE" credit "Field credit adjustment";
  let debit = replace_once field_insert_present_read_source
    "insert(argument(1), argument(2))" "subtract(argument(1), argument(2))" in
  assert_code "CARDALOG-MIDNIGHT-MAP-WRITE-SOURCE" debit "Field debit adjustment";
  let witness = field_present_read_source
    ^ ":- host_callback('GET-LOCAL-WITNESS', 0, bytes32).\n" in
  assert_code "CARDALOG-MIDNIGHT-MAP-DIRECTIVE" witness "witness on a Field map";
  let second_cell = replace_once field_present_read_source
    ":- new_ledger(registry, map(bytes32, field), empty_map)."
    ":- new_ledger(registry, map(bytes32, field), empty_map).\n:- new_ledger(vault, map(bytes32, uint64), empty_map)." in
  let _ = first_code second_cell in ()


let uint64_standalone_source = {|:- module(balances_map, [update_balance/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(balances, map(bytes32, uint64), empty_map).

:- predicate(update_balance/2).
:- argument(update_balance/2, 1, bytes32, in).
:- argument(update_balance/2, 2, uint64, in).
:- determinism(update_balance/2, det).
:- public_input(update_balance/2, 1, key, bytes32).
:- public_input(update_balance/2, 2, amount, uint64).
:- write_after_success(update_balance/2, balances, insert(argument(1), argument(2)), once, disclosed).
:- entry(update_balance/2, unit).

update_balance(Key, Value).
|}

let test_uint64_standalone_insert () =
  assert_true
    (S.claims_source ~filename:"update_balance.clog" ~source:uint64_standalone_source)
    "the map selector missed the standalone Uint64 insert source";
  let checked_result = checked uint64_standalone_source in
  let contract = M.contract checked_result in
  let entry = List.find (fun (e : M.entry) -> e.M.name = "update_balance") contract.M.entries in
  assert_true (entry.M.result_type = M.Unit) "Uint64 standalone entry must return Unit";
  (match entry.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "Uint64 standalone insert did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked_result with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Uint64 standalone preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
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

let uint64_multi_entry_source = {|:- module(balances_map, [read_balance/1, insert_and_read/2, update_balance/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(balances, map(bytes32, uint64), empty_map).

:- predicate(read_balance/1).
:- argument(read_balance/1, 1, bytes32, in).
:- determinism(read_balance/1, det).
:- public_input(read_balance/1, 1, key, bytes32).
:- read_after_success(read_balance/1, balances, key(argument(1)), once).
:- entry(read_balance/1, uint64).

:- predicate(insert_and_read/2).
:- argument(insert_and_read/2, 1, bytes32, in).
:- argument(insert_and_read/2, 2, uint64, in).
:- determinism(insert_and_read/2, det).
:- public_input(insert_and_read/2, 1, key, bytes32).
:- public_input(insert_and_read/2, 2, amount, uint64).
:- write_after_success(insert_and_read/2, balances, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(insert_and_read/2, balances, key(argument(1)), once).
:- entry(insert_and_read/2, uint64).

:- predicate(update_balance/2).
:- argument(update_balance/2, 1, bytes32, in).
:- argument(update_balance/2, 2, uint64, in).
:- determinism(update_balance/2, det).
:- public_input(update_balance/2, 1, key, bytes32).
:- public_input(update_balance/2, 2, amount, uint64).
:- write_after_success(update_balance/2, balances, insert(argument(1), argument(2)), once, disclosed).
:- entry(update_balance/2, unit).

read_balance(Key).
insert_and_read(Key, Value).
update_balance(Key, Value).
|}

let test_uint64_multi_entry_combined () =
  let checked_result = checked uint64_multi_entry_source in
  let contract = M.contract checked_result in
  assert_true (List.length contract.M.entries = 3) "combined contract must hold three entries";
  let update = List.find (fun (e : M.entry) -> e.M.name = "update_balance") contract.M.entries in
  assert_true (update.M.result_type = M.Unit) "update_balance must return Unit";
  (match update.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "update_balance did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map ~ir_major checked_result with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("combined preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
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

let guarded_field_insert_unit_source = {|:- module(field_guarded_store, [guarded_store/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- host_callback('GET-LOCAL-WITNESS', 0, bytes32).

:- predicate(guarded_store/2).
:- argument(guarded_store/2, 1, bytes32, in).
:- argument(guarded_store/2, 2, field, in).
:- determinism(guarded_store/2, det).
:- public_input(guarded_store/2, 1, account_key, bytes32).
:- public_input(guarded_store/2, 2, commitment, field).
:- entry_local(guarded_store/2, local_secret, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(guarded_store/2, derived_key, bytes32, derived(persistent_hash("bboard:pk:", local_secret))).
:- require_after_success(guarded_store/2, equal(local(derived_key), argument(1)), "NOT THE ACCOUNT OWNER").
:- write_after_success(guarded_store/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- entry(guarded_store/2, unit).

guarded_store(AccountKey, Commitment).
|}

let guarded_field_insert_unit_multi_source = {|:- module(field_guarded_store_multi, [guarded_store/2, insert_and_read/2, fetch/1]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- host_callback('GET-LOCAL-WITNESS', 0, bytes32).

:- predicate(guarded_store/2).
:- argument(guarded_store/2, 1, bytes32, in).
:- argument(guarded_store/2, 2, field, in).
:- determinism(guarded_store/2, det).
:- public_input(guarded_store/2, 1, account_key, bytes32).
:- public_input(guarded_store/2, 2, commitment, field).
:- entry_local(guarded_store/2, local_secret, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(guarded_store/2, derived_key, bytes32, derived(persistent_hash("bboard:pk:", local_secret))).
:- require_after_success(guarded_store/2, equal(local(derived_key), argument(1)), "NOT THE ACCOUNT OWNER").
:- write_after_success(guarded_store/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- entry(guarded_store/2, unit).

:- predicate(insert_and_read/2).
:- argument(insert_and_read/2, 1, bytes32, in).
:- argument(insert_and_read/2, 2, field, in).
:- determinism(insert_and_read/2, det).
:- public_input(insert_and_read/2, 1, key, bytes32).
:- public_input(insert_and_read/2, 2, commitment, field).
:- write_after_success(insert_and_read/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(insert_and_read/2, registry, key(argument(1)), once).
:- entry(insert_and_read/2, field).

:- predicate(fetch/1).
:- argument(fetch/1, 1, bytes32, in).
:- determinism(fetch/1, det).
:- public_input(fetch/1, 1, key, bytes32).
:- read_after_success(fetch/1, registry, key(argument(1)), once).
:- entry(fetch/1, field).

guarded_store(AccountKey, Commitment).
insert_and_read(Key, Value).
fetch(Key).
|}

let guarded_field_present_read_source = {|:- module(field_guarded_read, [guarded_fetch/1, seed_store/2]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- host_callback('GET-LOCAL-WITNESS', 0, bytes32).

:- predicate(guarded_fetch/1).
:- argument(guarded_fetch/1, 1, bytes32, in).
:- determinism(guarded_fetch/1, det).
:- public_input(guarded_fetch/1, 1, account_key, bytes32).
:- entry_local(guarded_fetch/1, local_secret, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(guarded_fetch/1, derived_key, bytes32, derived(persistent_hash("bboard:pk:", local_secret))).
:- require_after_success(guarded_fetch/1, equal(local(derived_key), argument(1)), "NOT THE ACCOUNT OWNER").
:- read_after_success(guarded_fetch/1, registry, key(argument(1)), once).
:- entry(guarded_fetch/1, field).

:- predicate(seed_store/2).
:- argument(seed_store/2, 1, bytes32, in).
:- argument(seed_store/2, 2, field, in).
:- determinism(seed_store/2, det).
:- public_input(seed_store/2, 1, key, bytes32).
:- public_input(seed_store/2, 2, commitment, field).
:- write_after_success(seed_store/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- entry(seed_store/2, unit).

guarded_fetch(AccountKey).
seed_store(Key, Value).
|}

let guarded_field_insert_present_read_source = {|:- module(field_guarded_settle, [guarded_settle/2, fetch/1]).
:- use_module(midnight_zkir_v1).
:- target(midnight_zkir_v1).
:- new_ledger(registry, map(bytes32, field), empty_map).
:- host_callback('GET-LOCAL-WITNESS', 0, bytes32).

:- predicate(guarded_settle/2).
:- argument(guarded_settle/2, 1, bytes32, in).
:- argument(guarded_settle/2, 2, field, in).
:- determinism(guarded_settle/2, det).
:- public_input(guarded_settle/2, 1, account_key, bytes32).
:- public_input(guarded_settle/2, 2, commitment, field).
:- entry_local(guarded_settle/2, local_secret, bytes32, witness('GET-LOCAL-WITNESS')).
:- entry_local(guarded_settle/2, derived_key, bytes32, derived(persistent_hash("bboard:pk:", local_secret))).
:- require_after_success(guarded_settle/2, equal(local(derived_key), argument(1)), "NOT THE ACCOUNT OWNER").
:- write_after_success(guarded_settle/2, registry, insert(argument(1), argument(2)), once, disclosed).
:- read_after_success(guarded_settle/2, registry, key(argument(1)), once).
:- entry(guarded_settle/2, field).

:- predicate(fetch/1).
:- argument(fetch/1, 1, bytes32, in).
:- determinism(fetch/1, det).
:- public_input(fetch/1, 1, key, bytes32).
:- read_after_success(fetch/1, registry, key(argument(1)), once).
:- entry(fetch/1, field).

guarded_settle(AccountKey, Commitment).
fetch(Key).
|}

let assert_guarded_field_capability label prepared expected_circuits =
  match Cabol_midnight.Product_service.map_capability prepared with
  | Some cap ->
      assert_true (member "id" cap = Some (`String "c3-map-guarded-bytes32-field-v1"))
        (label ^ ": capability id");
      assert_true (member "valueWidth" cap = Some (`Int 32))
        (label ^ ": valueWidth");
      let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
      let actual = List.sort compare (List.filter_map (fun row ->
        match member "compactName" row, member "queryShape" row with
        | Some (`String c), Some (`String s) -> Some (c, s)
        | _ -> None) rows) in
      assert_true (actual = List.sort compare expected_circuits)
        (label ^ ": circuits " ^ String.concat "," (List.map (fun (c, s) -> c ^ "=" ^ s) actual))
  | None -> fail (label ^ ": guarded Field route omitted capability")

let assert_guarded_field_bzkir label ir_major prepared =
  let text = Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
  let rows = member "circuits" text |> Option.fold ~none:[] ~some:list in
  assert_true (rows <> []) (label ^ ": zkir circuits");
  let candidates = List.filter_map (fun row -> member "officialIrSourceJsonCandidate" row) rows in
  assert_true (candidates <> []) (label ^ ": zkir candidates");
  List.iter (fun candidate ->
    match member "version" candidate with
    | Some (`Assoc fields) ->
        assert_true (List.assoc_opt "major" fields = Some (`Int ir_major))
          (label ^ ": zkir major")
    | _ -> fail (label ^ ": zkir version envelope")) candidates;
  let files = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_major
      (Cabol_midnight.Product_service.ir prepared) in
  assert_true (files <> []) (label ^ ": candidate files");
  List.iter (fun (_name, _path, content) ->
    match Cabol_midnight.Zkir_binary_emit.serialize_json_text content with
    | Ok bytes ->
        let header = if ir_major = 3 then "midnight:ir-source[v3-generic]:"
          else "midnight:ir-source[v2-generic]:" in
        assert_true (String.length bytes >= String.length header &&
          String.sub bytes 0 (String.length header) = header)
          (label ^ ": bzkir header")
    | Error error -> fail (label ^ ": bzkir: " ^ error.Cabol_midnight.Zkir_binary_emit.code))
    files

let prepare_guarded_field label source expected_circuits =
  assert_true (K.claims_composition_source ~filename ~source)
    (label ^ ": composition selector missed the guarded Field source");
  let checked = match K.check_composition_source ~filename ~source with
    | Ok checked -> checked
    | Error errors -> fail (label ^ ": expected checked composition, got: " ^
        String.concat "; " (List.map (fun d -> d.C.code ^ ": " ^ d.C.message) errors)) in
  List.iter (fun ir_major ->
    let prepared = match Cabol_midnight.Product_service.prepare_map_privacy ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail (label ^ " preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun d -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
    assert_guarded_field_capability (label ^ " ir_major=" ^ string_of_int ir_major)
      prepared expected_circuits;
    assert_guarded_field_bzkir label ir_major prepared)
    [2; 3];
  checked

let test_guarded_field_insert_unit () =
  let checked = prepare_guarded_field "guarded field insert-unit"
    guarded_field_insert_unit_source [("guarded_store", "guarded-insert-unit")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["guarded_store"])
    "guarded insert-unit must protect exactly its entry";
  let multi = prepare_guarded_field "guarded field insert-unit multi"
    guarded_field_insert_unit_multi_source
    [("guarded_store", "guarded-insert-unit"); ("insert_and_read", "insert-present-read");
     ("fetch", "present-read")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names multi = ["guarded_store"])
    "guarded insert-unit multi must protect exactly its entry"

let test_guarded_field_present_read () =
  let checked = prepare_guarded_field "guarded field present-read"
    guarded_field_present_read_source
    [("guarded_fetch", "guarded-present-read"); ("seed_store", "insert-unit")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["guarded_fetch"])
    "guarded present-read must protect exactly its entry";
  let map = M.contract (Cabol_midnight.Map_privacy_input.checked_map checked) in
  let guarded = List.find (fun (e : M.entry) -> e.M.name = "guarded_fetch") map.M.entries in
  assert_true (guarded.M.result_type = M.Field) "guarded present-read must return Field";
  (match guarded.M.effects with
   | [M.Return_field _] -> ()
   | _ -> fail "guarded present-read did not lower to a single Field map read");
  let seed = List.find (fun (e : M.entry) -> e.M.name = "seed_store") map.M.entries in
  assert_true (seed.M.result_type = M.Unit) "unguarded seed must return Unit";
  (match seed.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "unguarded seed did not lower to a single disclosed insert")

let test_guarded_field_insert_present_read () =
  let checked = prepare_guarded_field "guarded field insert-present-read"
    guarded_field_insert_present_read_source
    [("guarded_settle", "guarded-insert-present-read"); ("fetch", "present-read")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["guarded_settle"])
    "guarded insert-present-read must protect exactly its entry";
  let path = Filename.temp_file "cardalog-guarded-field" ".clog" in
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel guarded_field_insert_present_read_source);
  let privacy : F.privacy_source =
    { F.claims_source = P.claims_source; check_source = P.check_source } in
  let status =
    F.run ~composition_source:{ F.claims_source = K.claims_composition_source;
                                check_source = K.check_composition_source }
      ~map_source:(cli_sources ()) ~privacy_source:privacy
      ~check_source:B.check_source ["check"; path] in
  (try Sys.remove path with Sys_error _ -> ());
  assert_true (status = 0) "public CardaLog CLI route rejected the guarded Field contract"

let test_guarded_field_negatives () =
  let expect_reject label source =
    match K.check_composition_source ~filename ~source with
    | Ok _ -> fail (label ^ " was accepted")
    | Error _ -> () in
  expect_reject "wrong domain separator" (replace_once guarded_field_insert_unit_source
    "persistent_hash(\"bboard:pk:\", local_secret)"
    "persistent_hash(\"xboard:pk:\", local_secret)");
  expect_reject "guard against the Field value" (replace_once guarded_field_insert_unit_source
    "equal(local(derived_key), argument(1))" "equal(local(derived_key), argument(2))");
  let missing_callback = replace_once guarded_field_insert_unit_source
    ":- host_callback('GET-LOCAL-WITNESS', 0, bytes32).\n" "" in
  (* The remaining entry_local markers still select composition, exactly as
     the Uint64 route does; admission then fails closed on the missing
     enrolled callback with no fallback to the unguarded map route. *)
  assert_true (K.claims_composition_source ~filename ~source:missing_callback)
    "the callback-free guarded Field source must stay on the composition route";
  expect_reject "missing witness callback" missing_callback;
  (match K.check_composition_source ~filename ~source:missing_callback with
   | Ok _ -> fail "missing witness callback was accepted"
   | Error (first :: _) ->
       assert_true (first.C.code = "CARDALOG-C3-CALLBACK")
         ("missing callback refused without its callback diagnostic, got " ^ first.C.code)
   | Error [] -> fail "missing witness callback gave no diagnostic");
  (match K.check_source ~filename ~source:missing_callback with
   | Ok _ -> fail "callback-free guarded Field source admitted as an unguarded map"
   | Error _ -> ());
  expect_reject "extra guarded entry" (replace_once guarded_field_insert_unit_multi_source
    ":- write_after_success(insert_and_read/2,"
    ":- entry_local(insert_and_read/2, stray, bytes32, witness('GET-LOCAL-WITNESS')).\n:- write_after_success(insert_and_read/2,");
  let arity3 = guarded_field_insert_present_read_source
    |> fun s -> replace_once s
        ":- require_after_success(guarded_settle/2," ":- require_after_success(guarded_settle/3,"
    |> fun s -> replace_once s
        ":- entry_local(guarded_settle/2, local_secret," ":- entry_local(guarded_settle/3, local_secret,"
    |> fun s -> replace_once s
        ":- entry_local(guarded_settle/2, derived_key," ":- entry_local(guarded_settle/3, derived_key," in
  expect_reject "guarded arity 3" arity3;
  let uint64_source = read_file private_accounting_fixture in
  (match K.check_composition_source ~filename:private_accounting_fixture ~source:(replace_once uint64_source
    "equal(local(derived_key), argument(1))" "equal(local(derived_key), argument(2))") with
   | Ok _ -> fail "Uint64 C3 accepted ownership comparison against the amount"
   | Error _ -> ())

let () =
  Unix.putenv "CABOL_MIDNIGHT_MAP_READS" "1";
  test_guarded_field_insert_unit ();
  test_guarded_field_present_read ();
  test_guarded_field_insert_present_read ();
  test_guarded_field_negatives ();
  test_uint64_standalone_insert ();
  test_uint64_multi_entry_combined ();
  test_field_store ();
  test_field_store_negative ();
  test_field_present_read ();
  test_field_insert_present_read ();
  test_field_multi_entry_combined ();
  test_field_shapes_negative ();
  test_claims ();
  test_no_fallback ();
  test_admission ();
  test_prepare_map ();
  test_prepare_transfers ();
  test_accounting_adjustments ();
  test_renamed_contract ();
  test_readonly_single_entry ();
  test_repeated_read_shapes ();
  test_duplicate_effects_collapse ();
  test_rejections ();
  test_original_spans ();
  test_transfer_entries ();
  test_transfer_rejections_and_renaming ();
  test_cli_check_routes_map ();
  test_private_accounting_composition ();
  test_guarded_transfer_composition ();
  test_private_cross_cell_transfer ();
  test_bounded_vector_source ();
  test_zkir_v3_map_and_composition ();
  print_endline
    "CardaLog Midnight map source: claims, admission, scoped names, \
     prepare_map eligibility, renamed/readonly/repeated shapes, dedup, \
     rejections, spans and CLI routing passed"
