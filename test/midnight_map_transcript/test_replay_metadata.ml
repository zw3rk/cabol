open OUnit2
module Rf = Cabol_midnight.Replay_file
module Tr = Cabol_midnight.Transcript_repr
module B = Cabol_midnight.Backend

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let path json keys =
  List.fold_left
    (fun value key ->
      match value with
      | `Assoc fields -> (
          match List.assoc_opt key fields with Some x -> x | None -> `Null)
      | `List values -> (
          match int_of_string_opt key with
          | Some index when index >= 0 && index < List.length values ->
              List.nth values index
          | _ -> `Null)
      | _ -> `Null)
    json keys

let map_read_js_abi () =
  let source = "\n" ^ read_file "test/golden/midnight/map_read_js/map_read_js.cabol" in
  let program =
    match
      Cabol_parser.Parse.parse_string ~filename:"map_read_js.generated.cabol"
        source
    with
    | Ok program -> program
    | Error error -> assert_failure (Cabol_parser.Parse.format_error error)
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"map_read_js fixture lowers cleanly" [] ir.diagnostics;
  B.midnight_abi_json ~backend_mode:B.Official_direct_zkir ir

let two_map_abi ~reordered =
  let fields =
    if reordered then
      "01 BALANCES MAP-OF BYTESTRING TO INTEGER.\n01 UNUSED-SCALAR PIC 9.\n01 OTHER-MAP MAP-OF BYTESTRING TO INTEGER."
    else
      "01 UNUSED-SCALAR PIC 9.\n01 OTHER-MAP MAP-OF BYTESTRING TO INTEGER.\n01 BALANCES MAP-OF BYTESTRING TO INTEGER."
  in
  let source =
    "IDENTIFICATION DIVISION.\nCONTRACT-ID. TWO-MAPS.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\nCOMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\nLEDGER-STORAGE SECTION.\n"
    ^ fields
    ^ "\nLINKAGE SECTION.\n01 RUN-INPUTS.\n    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\nPROCEDURE DIVISION.\nENTRY-POINT READ-BALANCE USING ACCOUNT-KEY.\nGOBACK RETURNING BALANCES(ACCOUNT-KEY).\nEND CONTRACT TWO-MAPS.\n"
  in
  let program =
    match Cabol_parser.Parse.parse_string ~filename:"two-maps.cabol" source with
    | Ok program -> program
    | Error error -> assert_failure (Cabol_parser.Parse.format_error error)
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"two-map fixture lowers cleanly" [] ir.diagnostics;
  B.midnight_abi_json ~backend_mode:B.Official_direct_zkir ir

let metadata ?selected_key_hex ?claimed_integer ?cell ?transcript_ops
    ~contract_name ~circuit_name ~map_name abi =
  Rf.map_read_public_metadata_for ?selected_key_hex ?claimed_integer ?cell
    ?transcript_ops ~contract_name ~circuit_name ~map_name abi

let require_ok label = function
  | Ok value -> value
  | Error errors ->
      assert_failure (label ^ ": expected metadata, got errors:\n" ^ String.concat "\n" errors)

let require_error_substring label substring = function
  | Ok _ -> assert_failure (label ^ ": expected refusal, got metadata")
  | Error errors ->
      assert_bool
        (label ^ ": expected error containing " ^ substring ^ "; got:\n" ^ String.concat "\n" errors)
        (List.exists
           (fun failure ->
             try
               ignore (Str.search_forward (Str.regexp_string substring) failure 0);
               true
             with Not_found -> false)
           errors)

(* Rewrite the enrolled C1 mapBoundary key/value rows of an ABI. *)
let rewrite_map_boundary ~key ~value abi =
  let rec go = function
    | `Assoc fields when List.mem_assoc "mapBoundary" fields ->
        `Assoc
          (List.map
             (fun (name, field) ->
               if name = "mapBoundary" then
                 match field with
                 | `Assoc parts ->
                     let replace part replacement = function
                       | `Assoc entries ->
                           `Assoc ((part, replacement) :: List.remove_assoc part entries)
                       | other -> other
                     in
                     let rewritten =
                       match key with
                       | None -> field
                       | Some replacement -> replace "key" replacement (`Assoc parts)
                     in
                     let rewritten =
                       match value with
                       | None -> rewritten
                       | Some replacement -> (
                           match rewritten with
                           | `Assoc entries ->
                               `Assoc
                                 (("value", replacement)
                                 :: List.remove_assoc "value" entries)
                           | other -> other)
                     in
                     (name, rewritten)
                 | other -> (name, other)
               else (name, go field))
             fields)
    | `Assoc fields -> `Assoc (List.map (fun (name, field) -> (name, go field)) fields)
    | `List values -> `List (List.map go values)
    | value -> value
  in
  go abi

let uint16_value_boundary =
  `Assoc
    [
      ("boundaryKind", `String "uint");
      ("compactType", `String "Uint<16>");
      ("exactByteLength", `Int 2);
    ]

let bytes16_key_boundary =
  `Assoc
    [
      ("boundaryKind", `String "bytes");
      ("compactType", `String "Bytes<16>");
      ("exactByteLength", `Int 16);
    ]

let test_c1_golden_agreement _ =
  let abi = map_read_js_abi () in
  let meta =
    require_ok "c1 default metadata" (metadata ~contract_name:"MAP-READ-JS"
      ~circuit_name:"read_balance" ~map_name:"balances" abi)
  in
  assert_equal ~msg:"enrollment key" "MAP-READ-JS/read_balance/balances"
    meta.Rf.enrollment_key;
  assert_equal ~msg:"c1 cell is the single ledger declaration" 0 meta.Rf.cell;
  assert_equal ~msg:"key compact type" "Bytes<32>" meta.Rf.key_compact_type;
  assert_equal ~msg:"key width" 32 meta.Rf.key_width;
  assert_equal ~msg:"value compact type" "Uint<64>" meta.Rf.value_compact_type;
  assert_equal ~msg:"value width" 8 meta.Rf.value_width;
  assert_equal ~msg:"op vocabulary" [ "dup"; "idx"; "idx"; "popeq" ]
    meta.Rf.op_vocabulary;
  assert_equal ~msg:"full ledger layout has the one map declaration"
    [ ("balances", "ledger", "map", "Map<Bytes<32>, Uint<64>>") ]
    meta.Rf.ledger_layout;
  (* The metadata transcript fields must equal the field encoding of the
     pinned golden transcriptOps program, parsed and encoded independently. *)
  let golden =
    Yojson.Safe.from_file "test/golden/midnight/map_read_js/replay.valid.json"
  in
  let golden_program = path golden [ "transcriptOps"; "0" ] in
  let ops =
    match Tr.of_json golden_program with
    | Ok ops -> ops
    | Error error -> assert_failure ("golden transcriptOps rejected: " ^ error)
  in
  assert_equal ~msg:"metadata transcript fields match pinned golden encoding"
    ~printer:(String.concat ",")
    (List.map Z.to_string (Tr.encode ops))
    meta.Rf.transcript_fields;
  (* The default builder replay over the same ABI must produce the same
     program the metadata was derived from. *)
  let replay_text =
    match
      Rf.map_lookup_transcript_replay_input_for ~contract_name:"MAP-READ-JS"
        ~circuit_name:"read_balance" ~map_name:"balances" abi
    with
    | Ok text -> text
    | Error errors -> assert_failure (String.concat "\n" errors)
  in
  let replay = Yojson.Safe.from_string replay_text in
  let built_program = path replay [ "transcriptOps"; "0" ] in
  let built_ops =
    match Tr.of_json built_program with
    | Ok ops -> ops
    | Error error -> assert_failure ("builder transcriptOps rejected: " ^ error)
  in
  assert_equal ~msg:"metadata matches live builder program"
    ~printer:(String.concat ",")
    (List.map Z.to_string (Tr.encode built_ops))
    meta.Rf.transcript_fields

let test_strict_cell _ =
  let abi = two_map_abi ~reordered:false in
  let meta =
    require_ok "two-map metadata" (metadata ~contract_name:"TWO-MAPS"
      ~circuit_name:"read_balance" ~map_name:"balances" abi)
  in
  assert_equal ~msg:"balances cell counts the two unused declarations" 2
    meta.Rf.cell;
  assert_equal ~msg:"layout carries every declaration in order" 3
    (List.length meta.Rf.ledger_layout);
  (match meta.Rf.ledger_layout with
  | [ (_, storage_a, _, _); (_, storage_b, _, _); (name, storage_c, kind, compact) ] ->
      assert_equal ~msg:"trailing row is the selected map" "BALANCES"
        (Cabol_midnight.Input_adapter.normalized_name name);
      assert_equal [ "ledger"; "ledger"; "ledger" ] [ storage_a; storage_b; storage_c ];
      assert_equal ~msg:"map boundary kind" "map" kind;
      assert_bool "map compact type"
        (String.starts_with ~prefix:"Map<" compact)
  | _ -> assert_failure "two-map layout shape");
  let explicit =
    require_ok "explicit layout cell" (metadata ~cell:2 ~contract_name:"TWO-MAPS"
      ~circuit_name:"read_balance" ~map_name:"balances" abi)
  in
  assert_equal ~msg:"explicit layout cell kept" 2 explicit.Rf.cell;
  require_error_substring "wrong explicit cell" "does not match live ABI layout"
    (metadata ~cell:0 ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
       ~map_name:"balances" abi);
  require_error_substring "out-of-range cell" "outside 0..255"
    (metadata ~cell:300 ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
       ~map_name:"balances" abi);
  require_error_substring "negative cell" "outside 0..255"
    (metadata ~cell:(-1) ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
       ~map_name:"balances" abi);
  let reordered = two_map_abi ~reordered:true in
  let meta_reordered =
    require_ok "reordered metadata" (metadata ~contract_name:"TWO-MAPS"
      ~circuit_name:"read_balance" ~map_name:"balances" reordered)
  in
  assert_equal ~msg:"reordered balances cell" 0 meta_reordered.Rf.cell;
  require_error_substring "stale cell on reordered layout" "does not match live ABI layout"
    (metadata ~cell:2 ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
       ~map_name:"balances" reordered);
  require_error_substring "unknown map" "missing or ambiguous"
    (metadata ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
       ~map_name:"no_such_map" abi);
  require_error_substring "unknown circuit" "circuit row not found"
    (metadata ~contract_name:"TWO-MAPS" ~circuit_name:"no_such_circuit"
       ~map_name:"balances" abi)

let test_strict_widths_and_claims _ =
  let abi = map_read_js_abi () in
  let narrow16 = rewrite_map_boundary ~key:None ~value:(Some uint16_value_boundary) abi in
  require_error_substring "uint16 value refused" "Uint64"
    (metadata ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
       ~map_name:"balances" narrow16);
  let short16 = rewrite_map_boundary ~key:(Some bytes16_key_boundary) ~value:None abi in
  require_error_substring "bytes16 key refused" "Bytes32"
    (metadata ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
       ~map_name:"balances" short16);
  let maximum =
    require_ok "uint64 maximum" (metadata ~claimed_integer:"18446744073709551615"
      ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance" ~map_name:"balances" abi)
  in
  assert_equal ~msg:"maximum claim echoed" "18446744073709551615"
    maximum.Rf.claim_integer;
  require_error_substring "uint64 overflow" "field-encodable"
    (metadata ~claimed_integer:"18446744073709551616" ~contract_name:"MAP-READ-JS"
       ~circuit_name:"read_balance" ~map_name:"balances" abi);
  require_error_substring "negative claim" "payload malformed"
    (metadata ~claimed_integer:"-1" ~contract_name:"MAP-READ-JS"
       ~circuit_name:"read_balance" ~map_name:"balances" abi);
  require_error_substring "non-numeric claim" "payload malformed"
    (metadata ~claimed_integer:"ten" ~contract_name:"MAP-READ-JS"
       ~circuit_name:"read_balance" ~map_name:"balances" abi)

let test_public_only_json _ =
  let abi = map_read_js_abi () in
  let meta =
    require_ok "json metadata" (metadata ~contract_name:"MAP-READ-JS"
      ~circuit_name:"read_balance" ~map_name:"balances" abi)
  in
  let json = Rf.map_read_public_metadata_json meta in
  let keys =
    match json with
    | `Assoc fields -> List.map fst fields
    | _ -> assert_failure "metadata json object"
  in
  assert_equal ~msg:"metadata json key set"
    ~printer:(String.concat ",")
    [
      "metadataFormat"; "version"; "enrollmentKey"; "contract"; "circuit"; "map";
      "cell"; "ledgerLayout"; "key"; "value"; "selectedKeyHex"; "claimInteger";
      "opVocabulary"; "transcriptFields";
    ]
    keys;
  assert_equal ~msg:"enrollment key json" (`String "MAP-READ-JS/read_balance/balances")
    (path json [ "enrollmentKey" ]);
  assert_equal ~msg:"cell json" (`Int 0) (path json [ "cell" ]);
  let serialized = Yojson.Safe.to_string json in
  List.iter
    (fun secret ->
      assert_bool ("metadata json must not contain " ^ secret)
        (try
           ignore (Str.search_forward (Str.regexp_string secret) serialized 0);
           false
         with Not_found -> true))
    [ "witness"; "private"; "preimage"; "secret" ]

let test_gathered_ops_seam _ =
  let abi = map_read_js_abi () in
  let golden =
    Yojson.Safe.from_file "test/golden/midnight/map_read_js/replay.valid.json"
  in
  let golden_program = path golden [ "transcriptOps"; "0" ] in
  let plain =
    require_ok "plain metadata" (metadata ~contract_name:"MAP-READ-JS"
      ~circuit_name:"read_balance" ~map_name:"balances" abi)
  in
  (* The actual pinned op array binds against the live ABI derivation. *)
  let bound =
    require_ok "golden ops bind" (metadata ~contract_name:"MAP-READ-JS"
      ~circuit_name:"read_balance" ~map_name:"balances"
      ~transcript_ops:golden_program abi)
  in
  assert_equal ~msg:"bound transcript fields equal derived fields"
    ~printer:(String.concat ",")
    plain.Rf.transcript_fields bound.Rf.transcript_fields;
  (* An empty program does not match the live derivation. *)
  require_error_substring "empty ops refused" "do not match"
    (metadata ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
       ~map_name:"balances" ~transcript_ops:(`List []) abi);
  (* ckpt is rejected by the op parser, never bound. *)
  require_error_substring "ckpt ops refused" "rejected"
    (metadata ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
       ~map_name:"balances" ~transcript_ops:(`List [ `String "ckpt" ]) abi)

let () =
  run_test_tt_main
    ("midnight map replay public metadata" >:::
     [
       "c1 golden agreement" >:: test_c1_golden_agreement;
       "strict layout cell" >:: test_strict_cell;
       "strict widths and claims" >:: test_strict_widths_and_claims;
       "public-only json" >:: test_public_only_json;
       "gathered ops seam" >:: test_gathered_ops_seam;
     ])
