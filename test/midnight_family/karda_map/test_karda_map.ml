module S = Cabol_karda.Midnight_map_syntax
module K = Cabol_karda.Midnight_map_check
module M = Cabol_midnight.Map_input
module C = Cabol_midnight.Checked_input
module BS = Cabol_karda.Midnight_syntax
module BF = Cabol_karda.Midnight_frontend
module VC = Cabol_karda.Midnight_vector_check

let fail message = failwith message
let assert_true condition message = if not condition then fail message

let fixture_path = "test/midnight_family/fixtures/map_balance.karda"
let accounting_path = "test/midnight_family/fixtures/map_accounting.karda"
let private_accounting_path = "test/midnight_family/fixtures/map_private_accounting.karda"
let boolean_path = "test/midnight_family/karda/boolean_transition.karda"
let privacy_path = "test/midnight_family/fixtures/privacy_bulletin_board.karda"

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))

let replace_once text before after =
  let before_length = String.length before in
  let text_length = String.length text in
  let rec locate index =
    if index + before_length > text_length then None
    else if String.sub text index before_length = before then Some index
    else locate (index + 1)
  in
  match locate 0 with
  | None -> fail ("fixture fragment not found: " ^ before)
  | Some index ->
      String.sub text 0 index ^ after
      ^ String.sub text (index + before_length)
          (text_length - index - before_length)

let checked_of filename text =
  match K.check_source ~filename ~source:text with
  | Ok checked -> checked
  | Error errors ->
      fail ("expected checked map input, got: "
            ^ String.concat "; "
                (List.map (fun (d : C.diagnostic) ->
                   d.C.code ^ ": " ^ d.C.message) errors))

let rejected filename text =
  match K.check_source ~filename ~source:text with
  | Ok _ -> false
  | Error _ -> true

let rejected_with code filename text =
  match K.check_source ~filename ~source:text with
  | Ok _ -> fail ("expected rejection with " ^ code ^ ", got checked")
  | Error errors ->
      assert_true
        (List.exists (fun (d : C.diagnostic) -> d.C.code = code) errors)
        ("expected diagnostic " ^ code ^ ", got: "
         ^ String.concat "; "
             (List.map (fun (d : C.diagnostic) ->
                d.C.code ^ ": " ^ d.C.message) errors))

(* The exact shared opt-in flag enforced by prepare_map before
   tools/providers. Set in-test only; no new flag, no default on. *)
let with_map_flag value action =
  let flag = "CABOL_MIDNIGHT_MAP_READS" in
  let previous = Sys.getenv_opt flag in
  Unix.putenv flag value;
  Fun.protect
    ~finally:(fun () ->
      match previous with
      | Some v -> Unix.putenv flag v
      | None -> Unix.putenv flag "")
    action

let diagnostic_lines code filename text =
  match K.check_source ~filename ~source:text with
  | Ok _ -> fail ("expected rejection with " ^ code ^ ", got checked")
  | Error errors ->
      List.filter_map (fun (d : C.diagnostic) ->
        if d.C.code = code then Some d.C.span else None) errors

let test_claims_source () =
  let source = read fixture_path in
  assert_true
    (K.claims_source ~filename:"map_balance.karda" ~source)
    "the map selector missed the approved Karda source";
  let boolean_source = read boolean_path in
  assert_true
    (not (K.claims_source ~filename:"boolean_transition.karda"
            ~source:boolean_source))
    "the map selector claimed the Boolean transition source";
  let privacy_source = read privacy_path in
  assert_true
    (not (K.claims_source ~filename:"privacy_bulletin_board.karda"
            ~source:privacy_source))
    "the map selector claimed the privacy source";
  assert_true
    (not (K.claims_source ~filename:"cardano.karda"
            ~source:"imports:`PlutusV3;"))
    "the map selector claimed a Cardano source";
  (* The Boolean selector keys on the MidnightV1 import and the privacy
     selector keys on publicBytesN binders, so both stay silent about
     admission on map sources but may claim them lexically. That overlap
     is harmless: the shared CLI tries the map selector first, and a
     refused map source never falls back (see
     test_cli_never_falls_back). *)
  (* Lexical selection survives an invalid body: admission, not
     selection, refuses it. *)
  let bad_body = replace_once source "disclosedInsert" "insert" in
  assert_true
    (K.claims_source ~filename:"map_balance.karda" ~source:bad_body)
    "the selector let an invalid claimed body fall through";
  assert_true (rejected "map_balance.karda" bad_body)
    "an undisclosed insert was admitted"

let test_reference_contract () =
  let source = read fixture_path in
  let checked = checked_of fixture_path source in
  let contract = M.contract checked in
  assert_true (contract.M.frontend = "karda") "frontend identity changed";
  assert_true (contract.M.target = M.Midnight_zkir_v1) "target changed";
  assert_true (contract.M.name = "map_balance") "contract name changed";
  assert_true (contract.M.span.M.filename = fixture_path)
    "contract source filename was not preserved";
  assert_true (contract.M.span.M.line_start = 1
               && contract.M.span.M.line_end = 17)
    "contract source span does not cover the reference fixture";
  assert_true (List.length contract.M.declarations = 4)
    ("declaration count changed: "
     ^ string_of_int (List.length contract.M.declarations));
  (match contract.M.declarations with
   | [map; store_key; store_value; read_key] ->
       assert_true (map.M.id = contract.M.map) "map id changed";
       assert_true (map.M.name = "balances") "ledger cell name changed";
       assert_true (map.M.value_type = M.Map_bytes32_uint64)
         "ledger cell type changed";
       assert_true (map.M.storage = M.Public_ledger) "ledger storage changed";
       assert_true (map.M.initial_value = M.Empty_map)
         "the map must start empty";
       assert_true (map.M.source_metadata = None)
         "generic frontend declarations carry no source metadata";
       assert_true (store_key.M.value_type = M.Bytes32
                    && store_value.M.value_type = M.Uint64
                    && read_key.M.value_type = M.Bytes32)
         "argument types changed";
       (* Same spellings across entries keep distinct declaration IDs:
          scope is per entry, never global. *)
       assert_true (store_key.M.id <> read_key.M.id)
         "cross-entry key spellings shared one declaration ID";
       assert_true (store_key.M.name = "k" && read_key.M.name = "k")
         "argument names were not preserved"
   | _ -> fail "declaration shape changed");
  assert_true (List.length contract.M.entries = 2) "entry count changed";
  (match contract.M.entries with
   | [store; read] ->
       assert_true (store.M.name = "store" && read.M.name = "read")
         "export order or entry names changed";
       assert_true (store.M.result_type = M.Uint64
                    && read.M.result_type = M.Uint64)
         "map entries must return Uint64";
       (match store.M.effects with
        | [M.Insert_disclosed { map = insert_map; key = insert_key;
                                value = insert_value; span = _ };
           M.Return_uint64 { value = ret_value; span = _ }] ->
            assert_true (insert_map = contract.M.map)
              "insert targeted the wrong cell";
            (match insert_key, insert_value with
             | M.Reference (key_id, _), M.Reference (value_id, _) ->
                 assert_true (store.M.arguments = [key_id; value_id])
                   "store arguments are not the insert key and value";
                 (match ret_value with
                  | M.Map_read { map = read_map; key = read_key; span = _ } ->
                      assert_true (read_map = contract.M.map)
                        "readback targeted the wrong cell";
                      (match read_key with
                       | M.Reference (read_id, _) ->
                           (* Same insert key and read key resolve by
                              declaration ID, not by spelling. *)
                           assert_true (read_id = key_id)
                             "insert and readback keys resolved to different IDs"
                       | _ -> fail "readback key is not a reference")
                  | _ -> fail "store tail is not a map read")
             | _ -> fail "insert key/value are not references")
        | _ -> fail "store entry is not insert-then-same-key-read");
       (match read.M.effects with
        | [M.Return_uint64 { value = ret_value; span = _ }] ->
            (match ret_value with
             | M.Map_read { map = read_map; key = read_key; span = _ } ->
                 assert_true (read_map = contract.M.map)
                   "readonly read targeted the wrong cell";
                 (match read_key, read.M.arguments with
                  | M.Reference (key_id, _), [arg_id] ->
                      assert_true (key_id = arg_id)
                        "readonly read does not use its key argument"
                  | _ -> fail "readonly read shape changed")
             | _ -> fail "readonly tail is not a map read")
        | _ -> fail "readonly entry holds more than one map read")
   | _ -> fail "entry shape changed")

let test_renamed_contract () =
  let source = read fixture_path in
  let renamed =
    source
    |> fun s -> replace_once s "balances" "vault"
    |> fun s -> replace_once s "`balances" "`vault"
    |> fun s -> replace_once s "`balances" "`vault"
    |> fun s -> replace_once s "`balances" "`vault"
    |> fun s -> replace_once s "`balances" "`vault"
    |> fun s -> replace_once s "storeAndRead" "putAndGet"
    |> fun s -> replace_once s "storeAndRead" "putAndGet"
    |> fun s -> replace_once s "readBalance" "get"
    |> fun s -> replace_once s "readBalance" "get"
    |> fun s -> replace_once s "storeEntry" "putEntry"
    |> fun s -> replace_once s "storeEntry" "putEntry"
    |> fun s -> replace_once s "readEntry" "getEntry"
    |> fun s -> replace_once s "readEntry" "getEntry"
    |> fun s -> replace_once s "`store;putEntry" "`put;putEntry"
    |> fun s -> replace_once s "`read;getEntry" "`get;getEntry"
    |> fun s -> replace_once s "mapEntry[`store;" "mapEntry[`put;"
    |> fun s -> replace_once s "mapEntry[`read;" "mapEntry[`get;" in
  let checked = checked_of "vault.karda" renamed in
  let contract = M.contract checked in
  assert_true ((List.hd contract.M.declarations).M.name = "vault")
    "renamed ledger cell was not retained";
  assert_true (List.map (fun (e : M.entry) -> e.M.name) contract.M.entries
               = ["put"; "get"])
    "renamed entries were not retained"

let test_readonly_single_entry () =
  let source = read fixture_path in
  let lines = String.split_on_char '\n' source in
  let drop_once line lines =
    let rec loop acc = function
      | [] -> List.rev acc
      | head :: tail ->
          if head = line then List.rev_append acc tail
          else loop (head :: acc) tail in
    loop [] lines in
  let without_store =
    List.fold_right drop_once [
        "storeAndRead:{[k;v]";
        "  ins:MidnightV1.disclosedInsert[`balances;k;v];";
        "  MidnightV1.insertThenRead[ins;`balances;k]";
        "};";
        "storeEntry:MidnightV1.mapEntry[`store;storeAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];";
        "MidnightV1.export[`store;storeEntry];";
      ] lines
    |> String.concat "\n" in
  let checked = checked_of "readonly.karda" without_store in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 1)
    "readonly contract must hold exactly one entry";
  assert_true ((List.hd contract.M.entries).M.name = "read")
    "readonly entry name changed";
  (match (M.contract checked).M.entries with
   | [{ M.effects = [_]; _ }] -> ()
   | _ -> fail "readonly entry is not a single map read");
  with_map_flag "1" (fun () ->
    match Cabol_midnight.Product_service.prepare_map checked with
    | Ok _ -> ()
    | Error _ -> fail "readonly map contract failed shared preparation")

let test_repeated_shapes () =
  let source = read fixture_path in
  let repeated =
    source
    ^ "storeEntry2:MidnightV1.mapEntry[`store2;storeAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];\n"
    ^ "readEntry2:MidnightV1.mapEntry[`read2;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`k]]];\n"
    ^ "MidnightV1.export[`store2;storeEntry2];\n"
    ^ "MidnightV1.export[`read2;readEntry2];\n" in
  let checked = checked_of "repeated.karda" repeated in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 4)
    "repeated shapes were not all admitted";
  assert_true (List.map (fun (e : M.entry) -> e.M.name) contract.M.entries
               = ["store"; "read"; "store2"; "read2"])
    "repeated entry order changed";
  let ids = List.concat_map (fun (d : M.declaration) -> [d.M.id])
      contract.M.declarations in
  assert_true (List.length (List.sort_uniq compare ids) = List.length ids)
    "repeated entries shared declaration IDs"

let member key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None

let list = function `List xs -> xs | _ -> []
let str = function `String s -> s | _ -> ""

let test_shared_preparation () =
  let source = read fixture_path in
  let checked = checked_of fixture_path source in
  let prepared = with_map_flag "1" (fun () ->
    match Cabol_midnight.Product_service.prepare_map checked with
    | Ok prepared -> prepared
    | Error diagnostics -> fail ("shared map preparation failed: "
        ^ String.concat "; "
            (List.map (fun d -> d.C.code ^ ":" ^ d.message) diagnostics))) in
  (match Cabol_midnight.Product_service.map_capability prepared with
   | Some cap ->
       assert_true (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
         "C1 map capability did not survive the public product route"
   | None -> fail "public product route omitted its admitted C1 map capability");
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson
      (Cabol_midnight.Product_service.ir prepared) in
  let descriptors = member "descriptors" exec |> Option.fold ~none:[] ~some:list in
  let uint64 = List.find
      (fun d -> member "compactType" d = Some (`String "Uint<64>")) descriptors in
  (* The public Uint64 keeps the full unsigned64 range, not an OCaml
     host integer. *)
  assert_true (member "max" uint64 = Some (`String "18446744073709551615"))
    "native public Uint<64> descriptor was narrowed";
  let circuits = member "circuits" exec |> Option.fold ~none:[] ~some:list in
  assert_true (List.length circuits = 2) "lowering lost a map circuit";
  let steps circuit =
    List.map (fun row -> member "step" row |> Option.fold ~none:"" ~some:str)
      (member "body" circuit |> Option.fold ~none:[] ~some:list) in
  (* Exec rows wrap queries in eval/return scaffolding; the admitted
     query subsequence is one disclosed insert then a same-key read,
     or a single readonly read. *)
  let queries circuit =
    List.filter (fun step ->
      String.length step >= 6 && String.sub step 0 6 = "query-")
      (steps circuit) in
  let sorted = List.sort compare (List.map queries circuits) in
  assert_true (sorted = [["query-map-insert"; "query-map-read"]; ["query-map-read"]])
    "lowered circuits are not insert-then-read plus readonly read";
  let without_flag = with_map_flag "" (fun () ->
    match Cabol_midnight.Product_service.prepare_map checked with
    | Ok _ -> false
    | Error _ -> true) in
  assert_true without_flag
    "map preparation without the exact opt-in flag was admitted";
  let abi = Yojson.Safe.from_string
      (Cabol_midnight.Product_service.abi_text prepared) in
  assert_true (member "format" abi <> None || abi <> `Null)
    "shared ABI text is not JSON"

let test_rejections () =
  let source = read fixture_path in
  let cases = [
    ("no disclosure", "KARDA-MIDNIGHT-MAP-DISCLOSURE",
     replace_once source "disclosedInsert" "insert");
    ("wrong same-key", "KARDA-MIDNIGHT-MAP-KEY",
     replace_once source "insertThenRead[ins;`balances;k]" "insertThenRead[ins;`balances;v]");
    ("unused action", "KARDA-MIDNIGHT-MAP-ACTION",
     replace_once source "insertThenRead[ins;`balances;k]" "insertThenRead[other;`balances;k]");
    ("wrong cell", "KARDA-MIDNIGHT-MAP-CELL",
     replace_once source "insertThenRead[ins;`balances;k]" "insertThenRead[ins;`other;k]");
    ("small constant value", "KARDA-MIDNIGHT-MAP-CONSTANT",
     replace_once source "disclosedInsert[`balances;k;v]" "disclosedInsert[`balances;k;5]");
    ("full-u64-max constant value", "KARDA-MIDNIGHT-MAP-CONSTANT",
     replace_once source "disclosedInsert[`balances;k;v]"
       "disclosedInsert[`balances;k;18446744073709551615]");
    ("computed read key", "KARDA-MIDNIGHT-MAP-COMPUTED",
     replace_once source "mapRead[`balances;k]" "mapRead[`balances;MidnightV1.emptyMap[]]");
    ("private tail", "KARDA-MIDNIGHT-MAP-PRIVATE",
     replace_once source "mapRead[`balances;k]" "fetchWitness[`balances;k]");
    ("extra action", "KARDA-MIDNIGHT-MAP-EXTRA",
     replace_once source "  ins:MidnightV1.disclosedInsert[`balances;k;v];"
       "  ins:MidnightV1.disclosedInsert[`balances;k;v];\n  ins2:MidnightV1.disclosedInsert[`balances;k;v];");
    ("duplicate scoped alias", "KARDA-MIDNIGHT-MAP-DUPLICATE",
     replace_once source "storeAndRead:{[k;v]" "storeAndRead:{[k;k]");
    ("narrow key width", "KARDA-MIDNIGHT-MAP-WIDTH",
     replace_once source "publicBytes32[`k]" "publicBytes16[`k]");
    ("narrow value width", "KARDA-MIDNIGHT-MAP-WIDTH",
     replace_once source "publicUint64[`v]" "publicUint32[`v]");
    ("foreign boolean binder", "KARDA-MIDNIGHT-MAP-TYPE",
     replace_once source "publicBytes32[`k]" "publicBoolean[`k]");
    ("wrong read key type", "KARDA-MIDNIGHT-MAP-ARITY",
     replace_once source "publicBytes32[`k]]" "publicUint64[`k]]");
    ("binder lambda mismatch", "KARDA-MIDNIGHT-MAP-REFERENCE",
     replace_once source "mapEntry[`read;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`k]]]"
       "mapEntry[`read;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`other]]]");
    ("unexported entry", "KARDA-MIDNIGHT-MAP-EXPORT",
     replace_once source "MidnightV1.export[`read;readEntry];\n" "");
    ("unknown export", "KARDA-MIDNIGHT-MAP-EXPORT",
     replace_once source "export[`read;readEntry]" "export[`read;missing]");
    ("second cell", "KARDA-MIDNIGHT-MAP-LEDGER",
     source ^ "vault:MidnightV1.ledgerMap[`vault;MidnightV1.emptyMap[]];\n");
    ("entry shadows cell", "KARDA-MIDNIGHT-MAP-DUPLICATE",
     replace_once source "mapEntry[`store;" "mapEntry[`balances;");
    ("non-empty initializer", "KARDA-MIDNIGHT-MAP-LEDGER",
     replace_once source "MidnightV1.emptyMap[]" "MidnightV1.emptyMap[`balances]");
  ] in
  List.iter (fun (label, code, text) ->
    rejected_with code "map_balance.karda" text;
    assert_true (rejected "map_balance.karda" text) (label ^ " was accepted"))
    cases;
  (* A bad map source never falls back: the Boolean and privacy
     selectors stay silent on it. *)
  let bad = replace_once source "disclosedInsert" "insert" in
  assert_true (K.claims_source ~filename:"map_balance.karda" ~source:bad)
    "a bad map source lost its map claim";
  rejected_with "KARDA-MIDNIGHT-MAP-DISCLOSURE" "map_balance.karda" bad

let test_outside_subset_and_spans () =
  let source = read fixture_path in
  let other_import = replace_once source "imports:`MidnightV1;" "imports:`OtherV1;" in
  assert_true
    (not (K.claims_source ~filename:"map.karda" ~source:other_import))
    "the map selector claimed a foreign import";
  rejected_with "KARDA-MIDNIGHT-MAP-OUTSIDE-SUBSET" "map.karda" other_import;
  (* Diagnostics keep original, actionable spans. *)
  let constant = replace_once source "disclosedInsert[`balances;k;v]"
      "disclosedInsert[`balances;k;5]" in
  (match diagnostic_lines "KARDA-MIDNIGHT-MAP-CONSTANT" fixture_path constant with
   | [span] ->
       assert_true (span.C.filename = fixture_path)
         "diagnostic filename was not preserved";
       assert_true (span.C.line_start = 6 && span.C.line_end = 6)
         "diagnostic line does not point at the refused constant"
   | _ -> fail "constant refusal did not carry exactly one span");
  assert_true (rejected "map.karda" (source ^ "trailing-junk"))
    "trailing q tokens were silently ignored"

let test_cli_never_falls_back () =
  let path = Filename.temp_file "karda-map-no-fallback" ".karda" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    let source = replace_once (read fixture_path) "disclosedInsert" "insert" in
    let channel = open_out_bin path in
    output_string channel source;
    close_out channel;
    let boolean_called = ref false and map_called = ref false in
    let map_source : Cabol_midnight_frontend.Frontend_cli.map_source = {
      Cabol_midnight_frontend.Frontend_cli.claims_source =
        K.claims_source;
      check_source = (fun ~filename ~source ->
        map_called := true;
        K.check_source ~filename ~source);
    } in
    let status = Cabol_midnight_frontend.Frontend_cli.run ~map_source
        ~check_source:(fun ~filename:_ ~source:_ ->
          boolean_called := true; Error []) ["check"; path] in
    assert_true (status = 2 && !map_called)
      "map rejection did not reach the CLI";
    assert_true (not !boolean_called)
      "an invalid map source fell back to Boolean admission")

let test_renamed_boolean_stays_boolean () =
  let boolean_source = read boolean_path in
  (* Names are arbitrary: the Boolean lambda renamed to a
     map-combinator spelling, at declaration and reference, stays a
     valid Boolean contract and is never claimed by the map grammar. *)
  let renamed =
    boolean_source
    |> fun s -> replace_once s "transitionLogic" "mapRead"
    |> fun s -> replace_once s "transitionLogic" "mapRead" in
  assert_true
    (not (K.claims_source ~filename:"boolean_transition.karda" ~source:renamed))
    "the map selector claimed a Boolean contract whose lambda is named mapRead";
  assert_true
    (BS.claims_source ~filename:"boolean_transition.karda" ~source:renamed)
    "the Boolean selector missed its own renamed contract";
  (match BF.check_source ~filename:"boolean_transition.karda" ~source:renamed with
   | Ok checked ->
       let contract = C.contract checked in
       assert_true (contract.C.frontend = "karda")
         "the renamed Boolean contract changed frontend";
       assert_true (List.length contract.C.entries = 1)
         "the renamed Boolean contract changed entry count"
   | Error errors ->
       fail ("the renamed Boolean contract was refused: "
             ^ String.concat "; "
                 (List.map (fun (d : C.diagnostic) ->
                    d.C.code ^ ": " ^ d.C.message) errors)));
  (* Shared-route regression: the renamed Boolean checks through the
     real CLI without entering the map lane. *)
  let path = Filename.temp_file "karda-boolean-mapread" ".karda" in
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
    let channel = open_out_bin path in
    output_string channel renamed;
    close_out channel;
    let map_claims = ref 0 in
    let map_source : Cabol_midnight_frontend.Frontend_cli.map_source = {
      Cabol_midnight_frontend.Frontend_cli.claims_source =
        (fun ~filename ~source ->
          let claimed = K.claims_source ~filename ~source in
          if claimed then incr map_claims;
          claimed);
      check_source = K.check_source;
    } in
    let status = Cabol_midnight_frontend.Frontend_cli.run ~map_source
        ~check_source:BF.check_source ["check"; path] in
    assert_true (!map_claims = 0)
      "the shared route sent the renamed Boolean contract to the map lane";
    assert_true (status = 0)
      ("the renamed Boolean contract failed the shared check route, exit "
       ^ string_of_int status))

let multiline_source = String.concat "\n" [
  "imports:`MidnightV1;";
  "";
  "balances:MidnightV1.ledgerMap[`balances;MidnightV1.emptyMap[]];";
  "";
  "storeAndRead:{[k;v]";
  "  ins:MidnightV1.disclosedInsert[`balances;";
  "    k;";
  "    v];";
  "  MidnightV1.insertThenRead[ins;";
  "    `balances;";
  "    k]";
  "};";
  "";
  "readBalance:{[k]";
  "  MidnightV1.mapRead[`balances;";
  "    k]";
  "};";
  "";
  "storeEntry:MidnightV1.mapEntry[`store;storeAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];";
  "readEntry:MidnightV1.mapEntry[`read;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`k]]];";
  "MidnightV1.export[`store;storeEntry];";
  "MidnightV1.export[`read;readEntry];";
]

let req key json =
  match member key json with
  | Some value -> value
  | None -> fail ("provenance node lacks " ^ key)

let provenance_line json =
  match member "lineStart" (req "span" json) with
  | Some (`Int line) -> line
  | _ -> fail "provenance span lacks lineStart"

let test_multiline_effect_spans () =
  let checked = checked_of "multiline.karda" multiline_source in
  let contract = M.contract checked in
  (match contract.M.entries with
   | [store; read] ->
       (match store.M.effects with
        | [M.Insert_disclosed { key = M.Reference (_, insert_key);
                                value = M.Reference (_, insert_value);
                                span = insert_span; _ };
           M.Return_uint64 { value = M.Map_read { key = M.Reference (_, read_key);
                                                  span = tail_span; _ };
                             span = _ }] ->
            (* Every effect span is the real retained source span:
               insert key line 7, value line 8, readback line 11, the
               disclosedInsert application lines 6-8, the tail lines
               9-11. None of them is the whole lambda (lines 5-12). *)
            assert_true (insert_key.M.line_start = 7 && insert_key.M.col_start = 4)
              "the insert key span does not point at line 7";
            assert_true (insert_value.M.line_start = 8 && insert_value.M.col_start = 4)
              "the insert value span does not point at line 8";
            assert_true (read_key.M.line_start = 11 && read_key.M.col_start = 4)
              "the readback key span does not point at line 11";
            assert_true (insert_span.M.line_start = 6 && insert_span.M.line_end = 8)
              "the disclosed insert span does not cover lines 6-8";
            assert_true (tail_span.M.line_start = 9 && tail_span.M.line_end = 11)
              "the store tail span does not cover lines 9-11";
            assert_true (insert_key.M.line_start <> insert_value.M.line_start
                         && insert_value.M.line_start <> read_key.M.line_start)
              "insert key, value and readback spans are not distinct lines"
        | _ -> fail "multiline store entry is not insert-then-same-key-read");
       (match read.M.effects with
        | [M.Return_uint64 { value = M.Map_read { key = M.Reference (_, read_key);
                                                  span = tail_span; _ };
                             span = _ }] ->
            assert_true (read_key.M.line_start = 16 && read_key.M.col_start = 4)
              "the readonly key span does not point at line 16";
            assert_true (tail_span.M.line_start = 15 && tail_span.M.line_end = 16)
              "the readonly tail span does not cover lines 15-16"
        | _ -> fail "multiline readonly entry is not a single map read")
   | _ -> fail "multiline entry shape changed");
  (* The same distinct spans surface in Map_input.provenance. *)
  (match M.provenance checked with
   | `Assoc _ as provenance ->
       let entries = req "entries" provenance |> list in
       let bodies = List.map (fun entry -> req "body" entry |> list) entries in
       (match bodies with
        | [store_body; read_body] ->
            (match store_body with
             | [insert_json; return_json] ->
                 assert_true (provenance_line insert_json = 6)
                   "provenance disclosed-insert span is not line 6";
                 assert_true (provenance_line (req "key" insert_json) = 7)
                   "provenance insert key span is not line 7";
                 assert_true
                   (provenance_line (req "key" (req "value" return_json)) = 11)
                   "provenance readback key span is not line 11"
             | _ -> fail "provenance store body shape changed");
            (match read_body with
             | [return_json] ->
                 assert_true
                   (provenance_line (req "key" (req "value" return_json)) = 16)
                   "provenance readonly key span is not line 16"
             | _ -> fail "provenance readonly body shape changed")
        | _ -> fail "provenance entry count changed")
   | _ -> fail "provenance is not a JSON object")

let test_accounting_adjustments () =
  let source = read accounting_path in
  let checked = checked_of accounting_path source in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 4)
    "accounting source must expose initialize, credit, debit, and read";
  List.iter (fun (name, operation) ->
    let entry = List.find (fun (entry : M.entry) -> entry.M.name = name)
      contract.M.entries in
    match entry.M.effects with
    | [M.Adjust_disclosed { operation = actual; map; key = M.Reference (key, key_span);
                             amount = M.Reference (amount, amount_span); span };
       M.Return_uint64 { value = M.Map_read { map = read_map;
         key = M.Reference (read_key, read_span); _ }; _ }] ->
        assert_true (actual = operation && map = contract.M.map && read_map = contract.M.map)
          (name ^ " adjustment operation or map changed");
        assert_true (key = read_key && entry.M.arguments = [key; amount])
          (name ^ " did not bind declared key/amount and same-key read");
        assert_true (List.for_all (fun span -> span.M.filename = accounting_path)
          [key_span; amount_span; span; read_span])
          (name ^ " lost original action/read spans")
    | _ -> fail (name ^ " did not lower through typed adjustment/read"))
    ["credit", M.Credit; "debit", M.Debit];
  assert_true
    (K.claims_source ~filename:accounting_path ~source)
    "new action combinators must preserve map source dispatch";
  let wrong_key = replace_once source "disclosedCredit[`balances;k;v]"
      "disclosedCredit[`balances;v;k]" in
  rejected_with "KARDA-MIDNIGHT-MAP-KEY" accounting_path wrong_key

let test_private_accounting_composition () =
  let source = read private_accounting_path in
  assert_true (K.claims_composition_source ~filename:private_accounting_path ~source)
    "the composed map/privacy source was not selected";
  assert_true (not (K.claims_composition_source ~filename:accounting_path
    ~source:(read accounting_path)))
    "ordinary C2 map accounting was routed through C3 composition";
  let checked = match K.check_composition_source ~filename:private_accounting_path ~source with
    | Ok checked -> checked
    | Error errors -> fail ("expected checked composition, got: " ^
        String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
  let protected = Cabol_midnight.Map_privacy_input.protected_map_entry_names checked in
  assert_true (protected = ["debit"]) "only the debit entry should be protected";
  let status = with_map_flag "1" (fun () ->
    Cabol_midnight_frontend.Frontend_cli.run
      ~composition_source:{ claims_source = K.claims_composition_source;
        check_source = K.check_composition_source }
      ~map_source:{ claims_source = K.claims_source; check_source = K.check_source }
      ~privacy_source:{ claims_source = Cabol_karda.Midnight_privacy_check.claims_source;
        check_source = Cabol_karda.Midnight_privacy_check.check_source }
      ~check_source:BF.check_source ["check"; private_accounting_path]) in
  assert_true (status = 0) "public Karda check did not route the composed source through map/privacy preparation";
  let expect_reject label source =
    match K.check_composition_source ~filename:private_accounting_path ~source with
    | Ok _ -> fail (label ^ " was accepted")
    | Error _ -> () in
  expect_reject "second key guard" (replace_once source
    "require[\"ACCOUNT-AUTH-001\";derivedKey=accountKey];"
    "require[\"ACCOUNT-AUTH-001\";derivedKey=accountKey]; require[\"LATE\";derivedKey=accountKey];");
  expect_reject "late key guard" (replace_once source
    "require[\"ACCOUNT-AUTH-001\";derivedKey=accountKey];\n  debitAction:"
    "debitAction:");
  expect_reject "privacy statement in seed entry" (replace_once source
    "initialize:{[k;v]\n  action:"
    "initialize:{[k;v]\n  require[\"EXTRA\";k=k];\n  action:");
  let shadowed = source
    |> fun s -> replace_once s "initialize:{[k;v]" "initialize:{[k;amount]"
    |> fun s -> replace_once s "disclosedInsert[`balances;k;v]" "disclosedInsert[`balances;k;amount]"
    |> fun s -> replace_once s "publicUint64[`v]" "publicUint64[`amount]"
    |> fun s -> replace_once s "localSecret" "amount"
    |> fun s -> replace_once s ";localSecret]" ";amount]" in
  expect_reject "privacy local shadowing a public amount" shadowed;
  let missing_callback = replace_once source "getWitness:MidnightV1.witnessCallback32[];\n" "" in
  assert_true (not (K.claims_composition_source ~filename:private_accounting_path ~source:missing_callback))
    "a source without its witness callback marker should not select C3";
  assert_true (rejected private_accounting_path missing_callback)
    "removing the callback must not allow private statements to fall back to an unguarded map"

let test_transfer_composition () =
  let path = "test/midnight_family/fixtures/map_transfer.karda" in
  let source = read path in
  let public_status text =
    let temp = Filename.temp_file "karda-transfer-route" ".karda" in
    Fun.protect ~finally:(fun () -> Sys.remove temp) (fun () ->
      let channel = open_out_bin temp in output_string channel text; close_out channel;
      with_map_flag "1" (fun () ->
        Cabol_midnight_frontend.Frontend_cli.run
          ~composition_source:{ claims_source=K.claims_composition_source;
            check_source=K.check_composition_source }
          ~map_source:{ claims_source=K.claims_source; check_source=K.check_source }
          ~privacy_source:{ claims_source=Cabol_karda.Midnight_privacy_check.claims_source;
            check_source=Cabol_karda.Midnight_privacy_check.check_source }
          ~check_source:BF.check_source ["check"; temp])) in
  let public_reject label text =
    let status = public_status text in
    if status = 0 then fail (label ^ " passed the public Karda CLI route") in
  assert_true (public_status source = 0) "valid C4 failed the public Karda CLI route";
  let checked = checked_of path source in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 3) "C4 must retain seed, transfer, and read entries";
  let transfer = List.find (fun (e : M.entry) -> e.M.name = "transfer") contract.M.entries in
  (match transfer.M.effects with
   | [M.Transfer_disclosed { map; source_key=M.Reference (source_key,_);
       target_key=M.Reference (target_key,_); amount=M.Reference (amount,_); _ };
      M.Return_uint64 { value=M.Map_read { map=read_map; key=M.Reference (read_key,_); _ }; _ }] ->
       assert_true (map=contract.M.map && read_map=contract.M.map) "C4 must use one map";
       assert_true (source_key=List.nth transfer.M.arguments 0
         && target_key=List.nth transfer.M.arguments 1
         && amount=List.nth transfer.M.arguments 2 && read_key=target_key)
         "C4 guard, ordered transfer, and return must use declared arguments"
   | _ -> fail "C4 did not lower to one typed transfer followed by target read");
  let expect_reject label bad = if not (rejected path bad) then fail (label ^ " was accepted") in
  let wrong_module = replace_once source "transferEntry:MidnightV1.mapEntry"
    "transferEntry:Other.mapEntry" in
  expect_reject "non-Midnight mapEntry module" wrong_module;
  public_reject "non-Midnight mapEntry module" wrong_module;
  let duplicate_lambda = source
    |> fun s -> replace_once s "readBalance:{" "seedAccount:{"
    |> fun s -> replace_once s "[`read;readBalance;" "[`read;seedAccount;" in
  expect_reject "duplicate lambda resolution" duplicate_lambda;
  public_reject "duplicate lambda resolution" duplicate_lambda;
  let shadow_marker = replace_once source "MAP-XFER-001" "witnessCallback is not involved" in
  assert_true (not (K.claims_composition_source ~filename:path ~source:shadow_marker))
    "callback-like guard text must not select C3 composition";
  ignore (checked_of path shadow_marker);
  assert_true (public_status shadow_marker = 0)
    "callback-like guard text incorrectly selected C3 on the public route";
  expect_reject "wrong C4 amount" (replace_once source
    "disclosedCredit[`balances;targetKey;amount]"
    "disclosedCredit[`balances;targetKey;sourceKey]");
  let rename source old_name new_name count =
    let rec loop n text = if n=0 then text else loop (n-1) (replace_once text old_name new_name) in
    loop count source in
  let renamed = source
    |> fun s -> rename s "balances" "vault" 8
    |> fun s -> rename s "transfer" "moveFunds" 6
    |> fun s -> rename s "sourceKey" "fromKey" 4
    |> fun s -> rename s "targetKey" "toKey" 5
    |> fun s -> rename s "seedAccount" "openAccount" 2 in
  ignore (checked_of path renamed);
  expect_reject "missing C4 key guard" (replace_once source
    "require[\"MAP-XFER-001\";sourceKey<>targetKey];\n  sourceDebit:"
    "sourceDebit:");
  let reverse_transfer = source
    |> fun s -> replace_once s "sourceKey<>targetKey" "targetKey<>sourceKey"
    |> fun s -> replace_once s "disclosedDebit[`balances;sourceKey;amount]" "disclosedDebit[`balances;targetKey;amount]"
    |> fun s -> replace_once s "disclosedCredit[`balances;targetKey;amount]" "disclosedCredit[`balances;sourceKey;amount]"
    |> fun s -> replace_once s "mapRead[`balances;targetKey]" "mapRead[`balances;sourceKey]" in
  expect_reject "reversed C4 capability keys" reverse_transfer;
  expect_reject "unbound C4 key" (replace_once source
    "disclosedDebit[`balances;sourceKey;amount]" "disclosedDebit[`balances;ghost;amount]");
  expect_reject "unbound C4 amount" (replace_once source
    "disclosedCredit[`balances;targetKey;amount]" "disclosedCredit[`balances;targetKey;ghost]");
  expect_reject "quoted C4 public key" (replace_once source
    "disclosedDebit[`balances;sourceKey;amount]" "disclosedDebit[`balances;`sourceKey;amount]");
  expect_reject "C4 action shadows amount argument" (replace_once source
    "sourceDebit:MidnightV1.disclosedDebit" "amount:MidnightV1.disclosedDebit");
  let cross_path = "test/midnight_family/fixtures/map_cross_cell_transfer.karda" in
  let cross_source = read cross_path in
  assert_true (public_status cross_source = 0) "valid C5 failed the public Karda CLI route";
  let cross_checked = checked_of cross_path cross_source in
  let cross = M.contract cross_checked in
  assert_true (List.length cross.M.additional_maps = 1) "C5 must retain both maps";
  let move = List.find (fun (e : M.entry) -> e.M.name = "move" || e.M.name = "moveToReserve") cross.M.entries in
  (match move.M.effects with
   | [M.Cross_cell_transfer_disclosed { source_map; target_map; key=M.Reference (key,_); amount=M.Reference (amount,_); _ };
      M.Return_uint64 { value=M.Map_read { map; key=M.Reference (read_key,_); _ }; _ }] ->
       assert_true (source_map=cross.M.map && target_map=List.hd cross.M.additional_maps && map=target_map)
         "C5 write/read cell order changed";
       assert_true (key=List.nth move.M.arguments 0 && amount=List.nth move.M.arguments 1 && read_key=key)
         "C5 must bind both writes and target read to the same key/amount"
   | _ -> fail "C5 did not lower to one typed cross-cell transfer and target read");
  if not (rejected cross_path (replace_once cross_source
    "disclosedCredit[`reserves;accountKey;amount]"
    "disclosedCredit[`balances;accountKey;amount]")) then fail "wrong C5 receiver was accepted";
  if not (rejected cross_path (replace_once cross_source
    "sourceDebit:MidnightV1.disclosedDebit" "amount:MidnightV1.disclosedDebit")) then
    fail "C5 action shadowing the public amount argument was accepted";
  if not (rejected cross_path (replace_once cross_source
    "seedAction:MidnightV1.disclosedInsert" "accountKey:MidnightV1.disclosedInsert")) then
    fail "C5 seed action shadowing its public key was accepted";
  let renamed_cross = cross_source
    |> fun s -> rename s "balances" "ledgerA" 6
    |> fun s -> rename s "reserves" "ledgerB" 7
    |> fun s -> rename s "moveToReserve" "shift" 2
    |> fun s -> rename s "accountKey" "accountId" 19
    |> fun s -> rename s "amount" "units" 10 in
  ignore (checked_of cross_path renamed_cross)

let test_guarded_transfer_composition () =
  let path = "test/midnight_family/fixtures/map_private_transfer.karda" in
  let source = read path in
  assert_true (K.claims_composition_source ~filename:path ~source)
    "guarded transfer did not select the Karda composition route";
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
    "derivedKey=sourceKey" "derivedKey=targetKey" in
  (match K.check_composition_source ~filename:path ~source:wrong_guard with
   | Ok _ -> fail "C7 accepted ownership of the target account instead of the source"
   | Error _ -> ());
  let renamed = source
    |> fun s -> replace_once s "transfer:{" "settleFunds:{"
    |> fun s -> replace_once s "transferEntry:MidnightV1.mapEntry[`transfer;transfer;"
      "settleEntry:MidnightV1.mapEntry[`settled;settleFunds;"
    |> fun s -> replace_once s "MidnightV1.export[`transfer;transferEntry]"
      "MidnightV1.export[`settled;settleEntry]" in
  let renamed_checked = match K.check_composition_source ~filename:path ~source:renamed with
    | Ok checked -> checked
    | Error errors -> fail ("renamed C7 entry was rejected: " ^
        String.concat "; " (List.map (fun (d:C.diagnostic)->d.C.code) errors)) in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names renamed_checked=["settled"])
    "C7 resolves guarded lambda through the renamed mapEntry export"

let test_private_cross_cell_transfer () =
  let path = "test/midnight_family/fixtures/map_private_cross_cell_transfer.karda" in
  let source = read path in
  assert_true (K.claims_composition_source ~filename:path ~source) "C8 did not select Karda composition";
  let checked = match K.check_composition_source ~filename:path ~source with
    | Ok checked -> checked
    | Error errors -> fail ("expected private cross-cell transfer, got: " ^
        String.concat "; " (List.map (fun (d:C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["move"])
    "C8 must protect exactly the cross-cell transfer entry";
  let map = M.contract (Cabol_midnight.Map_privacy_input.checked_map checked) in
  let move = List.find (fun (entry:M.entry) -> entry.M.name="move") map.M.entries in
  (match move.M.effects with
   | [M.Cross_cell_transfer_disclosed _; M.Return_uint64 _] -> ()
   | _ -> fail "C8 did not preserve atomic cross-cell write and target read");
  (match K.check_composition_source ~filename:path ~source:(replace_once source
      "derivedKey=accountKey" "derivedKey=amount") with
   | Ok _ -> fail "C8 accepted ownership comparison against the amount"
   | Error _ -> ());
  let renamed = source
    |> fun s -> replace_once s "moveToReserve:{" "rebalanceReserve:{"
    |> fun s -> replace_once s "transferEntry:MidnightV1.mapEntry[`move;moveToReserve;"
      "rebalanceEntry:MidnightV1.mapEntry[`rebalance;rebalanceReserve;"
    |> fun s -> replace_once s "MidnightV1.export[`move;transferEntry]"
      "MidnightV1.export[`rebalance;rebalanceEntry]" in
  let renamed_checked = match K.check_composition_source ~filename:path ~source:renamed with
    | Ok checked -> checked
    | Error errors -> fail ("renamed C8 entry was rejected: " ^
        String.concat "; " (List.map (fun (d:C.diagnostic)->d.C.code) errors)) in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names renamed_checked=["rebalance"])
    "C8 resolves guarded lambda through the renamed mapEntry export"

let test_bounded_vector_source () =
  let path="test/midnight_family/vector_boundary/bounded_vector_working_return.karda" in
  let source=read path in
  assert_true (VC.claims_source ~filename:path ~source) "Karda vector source was not selected";
  let checked=match VC.check_source ~filename:path ~source with
    | Ok x -> x | Error ds -> fail ("Karda vector check failed: " ^ String.concat "; " (List.map (fun (d:C.diagnostic)->d.C.code) ds)) in
  assert_true (List.length (Cabol_midnight.Bounded_vector_input.contract checked).entries=5) "Karda vector route must preserve all five roles";
  let rejects changed = match VC.check_source ~filename:path ~source:changed with Ok _ -> false | Error _ -> true in
  assert_true (rejects (replace_once source "values[0]" "values[2]")) "Karda vector checker accepted an out-of-range static index";
  assert_true (rejects (replace_once source "values[0]" "values[index]")) "Karda vector checker accepted a dynamic index";
  assert_true (rejects (replace_once source "setFirst:{[values]" "setFirst:{[otherValues]"))
    "Karda vector checker accepted a descriptor name that differs from its lambda binder";
  assert_true (rejects (replace_once source "selected:values[0]" "values:values[0]"))
    "Karda vector checker accepted a local shadowing its vector parameter";
  let renamed = source
    |> fun s -> replace_once s "setFirstEntry:MidnightV1.vectorEntry[`setFirst;setFirst;"
      "writeLowEntry:MidnightV1.vectorEntry[`writeLow;writeLow;"
    |> fun s -> replace_once s "MidnightV1.export[`setFirst;setFirstEntry]"
      "MidnightV1.export[`writeLow;writeLowEntry]"
    |> fun s -> replace_once s "setFirst:{[values]" "writeLow:{[values]" in
  assert_true (match VC.check_source ~filename:path ~source:renamed with Ok _->true|Error _->false)
    "Karda vector checker hard-coded a fixture role name"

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
  with_map_flag "1" (fun () ->
    let map_prepared =
      match Cabol_midnight.Product_service.prepare_map ~ir_major:3
          (checked_of fixture_path (read fixture_path)) with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("v3 map preparation failed: " ^ String.concat "; "
          (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
    assert_v3_prepared "map" map_prepared;
    let composition_checked =
      match K.check_composition_source
          ~filename:private_accounting_path ~source:(read private_accounting_path) with
      | Ok checked -> checked
      | Error errors -> fail ("v3 composition admission failed: " ^
          String.concat "; "
            (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
    let composition_prepared =
      match Cabol_midnight.Product_service.prepare_map_privacy ~ir_major:3 composition_checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("v3 composition preparation failed: " ^ String.concat "; "
          (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics)) in
    assert_v3_prepared "composition" composition_prepared)


let field_store_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];

storeField:{[k;v]
  MidnightV1.disclosedInsert[`registry;k;v]
};

storeEntry:MidnightV1.mapEntry[`store;storeField;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]];
MidnightV1.export[`store;storeEntry];
|}

let test_field_store () =
  let checked = checked_of "field_store.karda" field_store_source in
  let contract = M.contract checked in
  let ledger = List.find (fun (d : M.declaration) -> d.storage = M.Public_ledger) contract.declarations in
  assert_true (ledger.value_type = M.Map_bytes32_field) "Field ledger type lost";
  let entry = List.find (fun (e : M.entry) -> e.name = "store") contract.entries in
  assert_true (entry.result_type = M.Unit) "Field entry must return Unit";
  (match entry.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "Field store did not lower to standalone disclosed insert");
  List.iter (fun ir_major ->
    let prepared = with_map_flag "1" (fun () ->
      match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Field store preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics))) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> assert_true (member "id" cap = Some (`String "c1-map-bytes32-field-v1"))
         ("Field capability ir_major=" ^ string_of_int ir_major)
     | None -> fail "Field route omitted capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    let cs = member "circuits" exec |> Option.fold ~none:[] ~some:list in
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
    "MidnightV1.disclosedInsert[`registry;k;v]"
    "MidnightV1.insert[`registry;k;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-DISCLOSURE" "field_store.karda" undisclosed;
  let wrong_value = replace_once field_store_source
    "MidnightV1.publicField[`v]"
    "MidnightV1.publicUint64[`v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-ARITY" "field_store.karda" wrong_value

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

let assert_field_bzkir label ir_major prepared =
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

let prepare_field label checked expected_shapes =
  List.iter (fun ir_major ->
    let prepared = with_map_flag "1" (fun () ->
      match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail (label ^ " preparation failed ir_major="
          ^ string_of_int ir_major ^ ": " ^
          String.concat "; "
            (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics))) in
    assert_field_capability (label ^ " ir_major=" ^ string_of_int ir_major)
      prepared expected_shapes;
    assert_field_bzkir label ir_major prepared)
    [2; 3]

let field_present_read_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];

readField:{[k]
  MidnightV1.mapRead[`registry;k]
};

readEntry:MidnightV1.mapEntry[`fetch;readField;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`fetch;readEntry];
|}

let test_field_present_read () =
  let checked = checked_of "field_read.karda" field_present_read_source in
  let contract = M.contract checked in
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
  prepare_field "field present-read" checked ["present-read"]

let field_insert_present_read_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];

insertAndRead:{[k;v]
  ins:MidnightV1.disclosedInsert[`registry;k;v];
  MidnightV1.insertThenRead[ins;`registry;k]
};

insertEntry:MidnightV1.mapEntry[`readback;insertAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]];
MidnightV1.export[`readback;insertEntry];
|}

let test_field_insert_present_read () =
  let checked = checked_of "field_insert_read.karda" field_insert_present_read_source in
  let contract = M.contract checked in
  (match contract.M.entries with
   | [entry] ->
       assert_true (entry.M.name = "readback") "insert-present-read entry name changed";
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
  prepare_field "field insert-present-read" checked ["insert-present-read"]

let field_multi_entry_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];

storeField:{[k;v]
  MidnightV1.disclosedInsert[`registry;k;v]
};

insertAndRead:{[k;v]
  ins:MidnightV1.disclosedInsert[`registry;k;v];
  MidnightV1.insertThenRead[ins;`registry;k]
};

readField:{[k]
  MidnightV1.mapRead[`registry;k]
};

storeEntry:MidnightV1.mapEntry[`store;storeField;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]];
insertEntry:MidnightV1.mapEntry[`readback;insertAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]];
readEntry:MidnightV1.mapEntry[`fetch;readField;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`store;storeEntry];
MidnightV1.export[`readback;insertEntry];
MidnightV1.export[`fetch;readEntry];
|}

let test_field_multi_entry_combined () =
  let checked = checked_of "field_combined.karda" field_multi_entry_source in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 3)
    "combined Field contract must hold three entries";
  let store = List.find (fun (e : M.entry) -> e.M.name = "store") contract.M.entries in
  assert_true (store.M.result_type = M.Unit) "store must return Unit";
  (match store.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "store did not lower to a single disclosed insert");
  let readback = List.find (fun (e : M.entry) -> e.M.name = "readback") contract.M.entries in
  assert_true (readback.M.result_type = M.Field) "readback must return Field";
  (match readback.M.effects with
   | [M.Insert_disclosed _; M.Return_field _] -> ()
   | _ -> fail "readback is not insert-then-same-key-read");
  let fetch = List.find (fun (e : M.entry) -> e.M.name = "fetch") contract.M.entries in
  assert_true (fetch.M.result_type = M.Field) "fetch must return Field";
  (match fetch.M.effects with
   | [M.Return_field _] -> ()
   | _ -> fail "fetch is not a single Field map read");
  prepare_field "field combined" checked
    ["insert-present-read"; "insert-unit"; "present-read"]

let test_field_shapes_negative () =
  let mismatched_key = replace_once field_insert_present_read_source
    "MidnightV1.insertThenRead[ins;`registry;k]"
    "MidnightV1.insertThenRead[ins;`registry;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-KEY" "field_insert_read.karda" mismatched_key;
  let swapped_binders = replace_once field_insert_present_read_source
    "MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]"
    "MidnightV1.params[MidnightV1.publicField[`v];MidnightV1.publicBytes32[`k]]" in
  rejected_with "KARDA-MIDNIGHT-MAP-ARITY" "field_insert_read.karda" swapped_binders;
  let uint64_value = replace_once field_insert_present_read_source
    "MidnightV1.publicField[`v]"
    "MidnightV1.publicUint64[`v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-ARITY" "field_insert_read.karda" uint64_value;
  let credit = replace_once field_insert_present_read_source
    "ins:MidnightV1.disclosedInsert[`registry;k;v]"
    "ins:MidnightV1.disclosedCredit[`registry;k;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-DISCLOSURE" "field_insert_read.karda" credit;
  let debit = replace_once field_insert_present_read_source
    "ins:MidnightV1.disclosedInsert[`registry;k;v]"
    "ins:MidnightV1.disclosedDebit[`registry;k;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-DISCLOSURE" "field_insert_read.karda" debit;
  let witness = replace_once field_present_read_source
    "MidnightV1.mapRead[`registry;k]"
    "MidnightV1.fetchWitness[`registry;k]" in
  rejected_with "KARDA-MIDNIGHT-MAP-PRIVATE" "field_read.karda" witness;
  let second_cell = field_present_read_source
    ^ "vault:MidnightV1.ledgerMap[`vault;MidnightV1.emptyMap[]];\n" in
  rejected_with "KARDA-MIDNIGHT-MAP-LEDGER" "field_read.karda" second_cell

let test_uint64_tail_insert_still_read () =
  let source = read fixture_path in
  let disclosed_tail =
    replace_once source
      "  ins:MidnightV1.disclosedInsert[`balances;k;v];\n  MidnightV1.insertThenRead[ins;`balances;k]"
      "  MidnightV1.disclosedInsert[`balances;k;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-READ" "map_balance.karda" disclosed_tail;
  let insert_tail =
    replace_once source
      "  ins:MidnightV1.disclosedInsert[`balances;k;v];\n  MidnightV1.insertThenRead[ins;`balances;k]"
      "  MidnightV1.insert[`balances;k;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-READ" "map_balance.karda" insert_tail


let uint64_standalone_store_source = {|imports:`MidnightV1;

balances:MidnightV1.ledgerMap[`balances;MidnightV1.emptyMap[]];

updateBalance:{[k;v]
  MidnightV1.disclosedStore[`balances;k;v]
};

updateEntry:MidnightV1.mapEntry[`updateBalance;updateBalance;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];
MidnightV1.export[`updateBalance;updateEntry];
|}

let test_uint64_standalone_store () =
  assert_true
    (K.claims_source ~filename:"update_balance.karda" ~source:uint64_standalone_store_source)
    "the map selector missed the standalone disclosedStore source";
  let checked = checked_of "update_balance.karda" uint64_standalone_store_source in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 1) "standalone store must hold one entry";
  let entry = List.find (fun (e : M.entry) -> e.M.name = "updateBalance") contract.M.entries in
  assert_true (entry.M.result_type = M.Unit) "Uint64 standalone store entry must return Unit";
  (match entry.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "Uint64 standalone store did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = with_map_flag "1" (fun () ->
      match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("Uint64 standalone preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics))) in
    (match Cabol_midnight.Product_service.map_capability prepared with
     | Some cap -> assert_true (member "id" cap = Some (`String "c1-map-bytes32-uint64-v1"))
         ("Uint64 capability ir_major=" ^ string_of_int ir_major);
         let rows = member "circuits" cap |> Option.fold ~none:[] ~some:list in
         assert_true (List.length rows = 1) ("Uint64 capability circuits ir_major=" ^ string_of_int ir_major);
         assert_true (member "queryShape" (List.hd rows) = Some (`String "insert-unit"))
           ("Uint64 queryShape ir_major=" ^ string_of_int ir_major)
     | None -> fail "Uint64 standalone route omitted capability");
    let exec = Cabol_midnight.Exec_ir_emit.to_yojson (Cabol_midnight.Product_service.ir prepared) in
    let cs = member "circuits" exec |> Option.fold ~none:[] ~some:list in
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
    [2; 3];
  let undisclosed = replace_once uint64_standalone_store_source
    "MidnightV1.disclosedStore[`balances;k;v]"
    "MidnightV1.store[`balances;k;v]" in
  rejected_with "KARDA-MIDNIGHT-MAP-DISCLOSURE" "update_balance.karda" undisclosed

let uint64_multi_entry_source = {|imports:`MidnightV1;

balances:MidnightV1.ledgerMap[`balances;MidnightV1.emptyMap[]];

updateBalance:{[k;v]
  MidnightV1.disclosedStore[`balances;k;v]
};

storeAndRead:{[k;v]
  ins:MidnightV1.disclosedInsert[`balances;k;v];
  MidnightV1.insertThenRead[ins;`balances;k]
};

readBalance:{[k]
  MidnightV1.mapRead[`balances;k]
};

updateEntry:MidnightV1.mapEntry[`updateBalance;updateBalance;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];
storeEntry:MidnightV1.mapEntry[`store;storeAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicUint64[`v]]];
readEntry:MidnightV1.mapEntry[`read;readBalance;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`updateBalance;updateEntry];
MidnightV1.export[`store;storeEntry];
MidnightV1.export[`read;readEntry];
|}

let test_uint64_multi_entry_combined () =
  let checked = checked_of "combined.karda" uint64_multi_entry_source in
  let contract = M.contract checked in
  assert_true (List.length contract.M.entries = 3) "combined contract must hold three entries";
  let update = List.find (fun (e : M.entry) -> e.M.name = "updateBalance") contract.M.entries in
  assert_true (update.M.result_type = M.Unit) "updateBalance must return Unit";
  (match update.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "updateBalance did not lower to a single disclosed insert");
  List.iter (fun ir_major ->
    let prepared = with_map_flag "1" (fun () ->
      match Cabol_midnight.Product_service.prepare_map ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail ("combined preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics))) in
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

let guarded_field_insert_unit_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];
boardPk:MidnightV1.bytes10["bboard:pk:"];
getWitness:MidnightV1.witnessCallback32[];

guarded_store:{[accountKey;commitment]
  localSecret:MidnightV1.fetchWitness[`getWitness];
  derivedKey:MidnightV1.persistentHash[`boardPk;localSecret];
  require["ACCOUNT-AUTH-001";derivedKey=accountKey];
  MidnightV1.disclosedInsert[`registry;accountKey;commitment]
};

guarded_storeEntry:MidnightV1.mapEntry[`guarded_store;guarded_store;MidnightV1.params[MidnightV1.publicBytes32[`accountKey];MidnightV1.publicField[`commitment]]];
MidnightV1.export[`guarded_store;guarded_storeEntry];
|}

let guarded_field_insert_unit_multi_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];
boardPk:MidnightV1.bytes10["bboard:pk:"];
getWitness:MidnightV1.witnessCallback32[];

guarded_store:{[accountKey;commitment]
  localSecret:MidnightV1.fetchWitness[`getWitness];
  derivedKey:MidnightV1.persistentHash[`boardPk;localSecret];
  require["ACCOUNT-AUTH-001";derivedKey=accountKey];
  MidnightV1.disclosedInsert[`registry;accountKey;commitment]
};

insertAndRead:{[k;v]
  ins:MidnightV1.disclosedInsert[`registry;k;v];
  MidnightV1.insertThenRead[ins;`registry;k]
};

readField:{[k]
  MidnightV1.mapRead[`registry;k]
};

guarded_storeEntry:MidnightV1.mapEntry[`guarded_store;guarded_store;MidnightV1.params[MidnightV1.publicBytes32[`accountKey];MidnightV1.publicField[`commitment]]];
insertEntry:MidnightV1.mapEntry[`readback;insertAndRead;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]];
readEntry:MidnightV1.mapEntry[`fetch;readField;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`guarded_store;guarded_storeEntry];
MidnightV1.export[`readback;insertEntry];
MidnightV1.export[`fetch;readEntry];
|}

let guarded_field_present_read_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];
boardPk:MidnightV1.bytes10["bboard:pk:"];
getWitness:MidnightV1.witnessCallback32[];

guarded_fetch:{[accountKey]
  localSecret:MidnightV1.fetchWitness[`getWitness];
  derivedKey:MidnightV1.persistentHash[`boardPk;localSecret];
  require["ACCOUNT-AUTH-001";derivedKey=accountKey];
  MidnightV1.mapRead[`registry;accountKey]
};

seedStore:{[k;v]
  MidnightV1.disclosedInsert[`registry;k;v]
};

guarded_fetchEntry:MidnightV1.mapEntry[`guarded_fetch;guarded_fetch;MidnightV1.params[MidnightV1.publicBytes32[`accountKey]]];
seedEntry:MidnightV1.mapEntry[`seed;seedStore;MidnightV1.params[MidnightV1.publicBytes32[`k];MidnightV1.publicField[`v]]];
MidnightV1.export[`guarded_fetch;guarded_fetchEntry];
MidnightV1.export[`seed;seedEntry];
|}

let guarded_field_insert_present_read_source = {|imports:`MidnightV1;

registry:MidnightV1.ledgerFieldMap[`registry;MidnightV1.emptyMap[]];
boardPk:MidnightV1.bytes10["bboard:pk:"];
getWitness:MidnightV1.witnessCallback32[];

settleFunds:{[accountKey;commitment]
  localSecret:MidnightV1.fetchWitness[`getWitness];
  derivedKey:MidnightV1.persistentHash[`boardPk;localSecret];
  require["ACCOUNT-AUTH-001";derivedKey=accountKey];
  action:MidnightV1.disclosedInsert[`registry;accountKey;commitment];
  MidnightV1.insertThenRead[action;`registry;accountKey]
};

readField:{[k]
  MidnightV1.mapRead[`registry;k]
};

settleEntry:MidnightV1.mapEntry[`settled;settleFunds;MidnightV1.params[MidnightV1.publicBytes32[`accountKey];MidnightV1.publicField[`commitment]]];
readEntry:MidnightV1.mapEntry[`fetch;readField;MidnightV1.params[MidnightV1.publicBytes32[`k]]];
MidnightV1.export[`settled;settleEntry];
MidnightV1.export[`fetch;readEntry];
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

let prepare_guarded_field label filename source expected_circuits =
  assert_true (K.claims_composition_source ~filename ~source)
    (label ^ ": composition selector missed the guarded Field source");
  let checked = match K.check_composition_source ~filename ~source with
    | Ok checked -> checked
    | Error errors -> fail (label ^ ": expected checked composition, got: " ^
        String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ": " ^ d.C.message) errors)) in
  List.iter (fun ir_major ->
    let prepared = with_map_flag "1" (fun () ->
      match Cabol_midnight.Product_service.prepare_map_privacy ~ir_major checked with
      | Ok prepared -> prepared
      | Error diagnostics -> fail (label ^ " preparation failed ir_major=" ^ string_of_int ir_major ^ ": " ^
          String.concat "; " (List.map (fun (d : C.diagnostic) -> d.C.code ^ ":" ^ d.C.message) diagnostics))) in
    assert_guarded_field_capability (label ^ " ir_major=" ^ string_of_int ir_major)
      prepared expected_circuits;
    assert_guarded_field_bzkir label ir_major prepared)
    [2; 3];
  checked

let test_guarded_field_insert_unit () =
  let checked = prepare_guarded_field "guarded field insert-unit"
    "guarded_store.karda" guarded_field_insert_unit_source
    [("guarded_store", "guarded-insert-unit")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["guarded_store"])
    "guarded insert-unit must protect exactly its entry";
  let multi = prepare_guarded_field "guarded field insert-unit multi"
    "guarded_store_multi.karda" guarded_field_insert_unit_multi_source
    [("guarded_store", "guarded-insert-unit"); ("readback", "insert-present-read");
     ("fetch", "present-read")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names multi = ["guarded_store"])
    "guarded insert-unit multi must protect exactly its entry"

let test_guarded_field_present_read () =
  let checked = prepare_guarded_field "guarded field present-read"
    "guarded_fetch.karda" guarded_field_present_read_source
    [("guarded_fetch", "guarded-present-read"); ("seed", "insert-unit")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["guarded_fetch"])
    "guarded present-read must protect exactly its entry";
  let map = M.contract (Cabol_midnight.Map_privacy_input.checked_map checked) in
  let guarded = List.find (fun (e : M.entry) -> e.M.name = "guarded_fetch") map.M.entries in
  assert_true (guarded.M.result_type = M.Field) "guarded present-read must return Field";
  (match guarded.M.effects with
   | [M.Return_field _] -> ()
   | _ -> fail "guarded present-read did not lower to a single Field map read");
  let seed = List.find (fun (e : M.entry) -> e.M.name = "seed") map.M.entries in
  assert_true (seed.M.result_type = M.Unit) "unguarded seed must return Unit";
  (match seed.M.effects with
   | [M.Insert_disclosed _] -> ()
   | _ -> fail "unguarded seed did not lower to a single disclosed insert")

let test_guarded_field_insert_present_read () =
  let checked = prepare_guarded_field "guarded field insert-present-read"
    "guarded_settle.karda" guarded_field_insert_present_read_source
    [("settled", "guarded-insert-present-read"); ("fetch", "present-read")] in
  assert_true (Cabol_midnight.Map_privacy_input.protected_map_entry_names checked = ["settled"])
    "guarded insert-present-read resolves through the renamed export symbol";
  let path = Filename.temp_file "karda-guarded-field" ".karda" in
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel guarded_field_insert_present_read_source);
  let status = with_map_flag "1" (fun () ->
    Cabol_midnight_frontend.Frontend_cli.run
      ~composition_source:{ claims_source = K.claims_composition_source;
        check_source = K.check_composition_source }
      ~map_source:{ claims_source = K.claims_source; check_source = K.check_source }
      ~privacy_source:{ claims_source = Cabol_karda.Midnight_privacy_check.claims_source;
        check_source = Cabol_karda.Midnight_privacy_check.check_source }
      ~check_source:BF.check_source ["check"; path]) in
  (try Sys.remove path with Sys_error _ -> ());
  assert_true (status = 0) "public Karda CLI route rejected the guarded Field contract"

let test_guarded_field_negatives () =
  let expect_reject label source =
    match K.check_composition_source ~filename:"guarded_store.karda" ~source with
    | Ok _ -> fail (label ^ " was accepted")
    | Error _ -> () in
  expect_reject "wrong domain separator" (replace_once guarded_field_insert_unit_source
    "MidnightV1.bytes10[\"bboard:pk:\"]" "MidnightV1.bytes10[\"xboard:pk:\"]");
  expect_reject "guard against the Field value" (replace_once guarded_field_insert_unit_source
    "require[\"ACCOUNT-AUTH-001\";derivedKey=accountKey]"
    "require[\"ACCOUNT-AUTH-001\";derivedKey=commitment]");
  expect_reject "guard against a non-parameter" (replace_once guarded_field_insert_unit_source
    "require[\"ACCOUNT-AUTH-001\";derivedKey=accountKey]"
    "require[\"ACCOUNT-AUTH-001\";derivedKey=ghost]");
  let missing_callback = replace_once guarded_field_insert_unit_source
    "getWitness:MidnightV1.witnessCallback32[];\n" "" in
  assert_true (not (K.claims_composition_source ~filename:"guarded_store.karda" ~source:missing_callback))
    "a guarded Field source without its witness callback must not select composition";
  assert_true (rejected "guarded_store.karda" missing_callback)
    "removing the callback must not admit the guarded source as an unguarded map";
  expect_reject "extra guarded entry" (replace_once guarded_field_insert_unit_multi_source
    "insertAndRead:{[k;v]\n  ins:"
    "insertAndRead:{[k;v]\n  localSecret:MidnightV1.fetchWitness[`getWitness];\n  derivedKey:MidnightV1.persistentHash[`boardPk;localSecret];\n  require[\"ACCOUNT-AUTH-001\";derivedKey=k];\n  ins:");
  let uint64_source = read private_accounting_path in
  (match K.check_composition_source ~filename:private_accounting_path ~source:(replace_once uint64_source
    "derivedKey=accountKey" "derivedKey=amount") with
   | Ok _ -> fail "Uint64 C3 accepted ownership comparison against the amount"
   | Error _ -> ());
  (match K.check_composition_source ~filename:private_accounting_path ~source:(replace_once uint64_source
    "MidnightV1.bytes10[\"bboard:pk:\"]" "MidnightV1.bytes10[\"xboard:pk:\"]") with
   | Ok _ -> fail "Uint64 C3 accepted the wrong domain separator"
   | Error _ -> ())

let () =
  test_guarded_field_insert_unit ();
  test_guarded_field_present_read ();
  test_guarded_field_insert_present_read ();
  test_guarded_field_negatives ();
  test_uint64_standalone_store ();
  test_uint64_multi_entry_combined ();
  test_field_store ();
  test_field_store_negative ();
  test_field_present_read ();
  test_field_insert_present_read ();
  test_field_multi_entry_combined ();
  test_field_shapes_negative ();
  test_uint64_tail_insert_still_read ();
  test_claims_source ();
  test_reference_contract ();
  test_renamed_contract ();
  test_readonly_single_entry ();
  test_repeated_shapes ();
  test_shared_preparation ();
  test_rejections ();
  test_outside_subset_and_spans ();
  test_cli_never_falls_back ();
  test_renamed_boolean_stays_boolean ();
  test_multiline_effect_spans ();
  test_accounting_adjustments ();
  test_private_accounting_composition ();
  test_transfer_composition ();
  test_guarded_transfer_composition ();
  test_private_cross_cell_transfer ();
  test_bounded_vector_source ();
  test_zkir_v3_map_and_composition ();
  print_endline "Karda Midnight map syntax/checker: typed ledger map and rejection controls passed"
