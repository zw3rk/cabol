open OUnit2
module B = Cabol_midnight.Backend
module Tr = Cabol_midnight.Transcript_repr

let path json keys =
  List.fold_left (fun value key -> match value with
    | `Assoc fields -> Option.value ~default:`Null (List.assoc_opt key fields)
    | `List values -> (match int_of_string_opt key with
        | Some i when i >= 0 && i < List.length values -> List.nth values i
        | _ -> `Null)
    | _ -> `Null) json keys

let replace key value = function
  | `Assoc fields -> `Assoc ((key, value) :: List.remove_assoc key fields)
  | _ -> assert_failure ("expected object for " ^ key)

let map_path json keys f =
  let rec go json = function
    | [] -> f json
    | key :: rest -> (match json with
        | `Assoc fields -> `Assoc (List.map (fun (k, v) ->
            (k, if k = key then go v rest else v)) fields)
        | `List values -> `List (List.mapi (fun i v ->
            if string_of_int i = key then go v rest else v) values)
        | _ -> assert_failure ("invalid path at " ^ key))
  in go json keys

let fixture ~reordered =
  let fields = if reordered then
    "01 BALANCES MAP-OF BYTESTRING TO INTEGER.\n01 UNUSED-SCALAR PIC 9.\n01 OTHER-MAP MAP-OF BYTESTRING TO INTEGER."
    else "01 UNUSED-SCALAR PIC 9.\n01 OTHER-MAP MAP-OF BYTESTRING TO INTEGER.\n01 BALANCES MAP-OF BYTESTRING TO INTEGER." in
  let source = "IDENTIFICATION DIVISION.\nCONTRACT-ID. TWO-MAPS.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\nCOMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\nLEDGER-STORAGE SECTION.\n"
    ^ fields ^ "\nLINKAGE SECTION.\n01 RUN-INPUTS.\n    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\nPROCEDURE DIVISION.\nENTRY-POINT READ-BALANCE USING ACCOUNT-KEY.\nGOBACK RETURNING BALANCES(ACCOUNT-KEY).\nEND CONTRACT TWO-MAPS.\n" in
  let program = match Cabol_parser.Parse.parse_string ~filename:"two-maps.cabol" source with
    | Ok p -> p | Error e -> assert_failure (Cabol_parser.Parse.format_error e) in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"authentic source lowers" [] ir.diagnostics;
  B.midnight_abi_json ~backend_mode:B.Official_direct_zkir ir

let generated ?cell abi =
  match Cabol_midnight.Replay_file.map_lookup_transcript_replay_input_for ?cell
    ~selected_key_hex:(String.concat "" (List.init 32 (fun _ -> "ab")))
    ~claimed_integer:"42" ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
    ~map_name:"balances" abi with
  | Ok s -> Yojson.Safe.from_string s
  | Error errors -> assert_failure (String.concat "\n" errors)

let with_directory f =
  let name = Filename.temp_file "cabol-cell-binding-" "" in
  Sys.remove name; Unix.mkdir name 0o700;
  Fun.protect ~finally:(fun () ->
    Array.iter (fun p -> Sys.remove (Filename.concat name p)) (Sys.readdir name);
    Unix.rmdir name) (fun () -> f name)

let validate abi json = with_directory (fun dir ->
  let write name text = let p = Filename.concat dir name in
    let out = open_out_bin p in
    Fun.protect ~finally:(fun () -> close_out_noerr out)
      (fun () -> output_string out text); p in
  let replay = write "replay.json" (Yojson.Safe.to_string json) in
  let artifacts = write "artifacts.json" "{}" in
  B.official_replay_input_validation_json ~requested_official:true ~output_dir:dir
    ~midnight_abi:abi ~proof_artifacts_file:artifacts ~replay_input_path:(Some replay) ())

let valid result = assert_bool
  (String.concat "\n" result.B.replay_input_failures) result.B.replay_input_valid
let failure code result =
  assert_bool ("unexpected acceptance for " ^ code) (not result.B.replay_input_valid);
  assert_bool ("missing " ^ code ^ " in " ^ String.concat "\n" result.B.replay_input_failures)
    (List.exists (fun s -> try ignore (Str.search_forward (Str.regexp_string code) s 0); true
      with Not_found -> false) result.B.replay_input_failures)

let cell_value = ["transcriptOps"; "0"; "1"; "idx"; "path"; "0"; "value"]

let test_full_layout _ =
  let abi = fixture ~reordered:false in
  assert_equal (Some 2) (B.replay_ledger_map_cell_index ~midnight_abi:abi ~map_name:"balances");
  let correct = generated abi in
  assert_equal (`List [`List [`Int 2]]) (path correct (cell_value @ ["value"]));
  assert_equal (`String "42")
    (path correct ["ledgerSnapshots"; "0"; "value"; "mapEntries"; "0"; "value"; "integer"]);
  valid (validate abi correct);
  (* The unused scalar and other map must count even though this circuit
     selects only BALANCES. Identical key/claim cannot authorize another cell. *)
  List.iter (fun cell -> failure "transcript-ops-cell-mismatch"
    (validate abi (generated ~cell abi))) [0; 1; 3; 255];
  let wide = map_path correct (cell_value @ ["alignment"; "0"; "value"])
    (replace "length" (`Int 2)) in
  failure "transcript-ops-cell-mismatch" (validate abi wide);
  let overflow = map_path correct (cell_value @ ["value"])
    (fun _ -> `List [`List [`Int 0; `Int 1]]) in
  failure "transcript-ops-vocabulary-mismatch" (validate abi overflow);
  let reordered = fixture ~reordered:true in
  assert_equal (Some 0) (B.replay_ledger_map_cell_index ~midnight_abi:reordered ~map_name:"balances");
  valid (validate reordered (generated reordered));
  failure "transcript-ops-cell-mismatch" (validate reordered (generated ~cell:2 reordered))

let test_missing_layout _ =
  let abi = fixture ~reordered:false in
  let replay = generated abi in
  let missing = replace "declarationAbi" `Null abi in
  failure "transcript-ops-cell-binding-missing" (validate missing replay);
  let duplicated = map_path abi ["declarationAbi"; "storage"] (function
    | `List fields -> `List (fields @ List.filter (fun field ->
        path field ["compactName"] = `String "balances") fields)
    | _ -> assert_failure "expected declaration storage") in
  assert_equal None (B.replay_ledger_map_cell_index ~midnight_abi:duplicated ~map_name:"balances");
  failure "transcript-ops-cell-binding-missing" (validate duplicated replay);
  let malformed = map_path abi ["declarationAbi"; "storage"; "0"]
    (replace "storage" (`String "invalid")) in
  assert_equal None (B.replay_ledger_map_cell_index ~midnight_abi:malformed ~map_name:"balances")

let test_other_claims _ =
  let abi = fixture ~reordered:false in
  let replay = generated abi in
  let wrong_key = map_path replay
    ["transcriptOps"; "0"; "2"; "idx"; "path"; "0"; "value"; "value"]
    (fun _ -> `List [`List [`Int 1]]) in
  failure "transcript-ops-key-mismatch" (validate abi wrong_key);
  let wrong_claim = map_path replay ["transcriptOps"; "0"; "3"; "popeq"; "result"; "value"]
    (fun _ -> `List [`List [`Int 43]]) in
  failure "transcript-ops-claimed-value-mismatch" (validate abi wrong_claim);
  let wrong_opcode = map_path replay ["transcriptOps"; "0"; "0"]
    (fun _ -> `String "size") in
  failure "transcript-ops-vocabulary-mismatch" (validate abi wrong_opcode);
  let absent = match replay with `Assoc fields -> `Assoc (List.remove_assoc "transcriptOps" fields)
    | _ -> assert_failure "replay object" in
  let result = validate abi absent in
  assert_bool "absent transcript retains existing compatibility behavior"
    (List.for_all (fun s -> not (String.starts_with ~prefix:"official-proof-runner-replay-transcript-ops-" s))
       result.B.replay_input_failures)

let test_upstream_vectors _ =
  (* Vendored byte-identical from the deleted captured/ dossier
     (blob 77053a7fa9af, pre-618c0ebb16); see fixtures/ in this dir. *)
  let reference = Yojson.Safe.from_file
    "test/midnight_map_transcript/fixtures/cabol-midnight-oracle-aligned.json" in
  let cases = match path reference ["cases"] with `List xs -> xs | _ -> assert_failure "oracle cases" in
  assert_equal ~msg:"independent upstream vector count" 12 (List.length cases);
  List.iter (fun case ->
    let aligned = path case ["alignedValue"] in
    let leaves = match path aligned ["value"] with `List xs -> List.map (function
      | `List bs -> List.map (function `Int b -> b | _ -> assert_failure "byte") bs
      | _ -> assert_failure "leaf") xs | _ -> assert_failure "leaves" in
    let atoms = match path aligned ["alignment"] with `List xs -> List.map (fun atom ->
      match path atom ["value"; "length"] with `Int n -> Tr.Bytes n
      | _ -> assert_failure "width") xs | _ -> assert_failure "alignment" in
    let expected = match path case ["fieldsHex"] with `List xs -> List.map (function
      | `String s -> Z.of_string s | _ -> assert_failure "field") xs | _ -> assert_failure "fields" in
    assert_equal ~msg:(Yojson.Safe.to_string (path case ["name"]))
      ~cmp:(List.equal Z.equal) ~printer:(fun xs -> String.concat "," (List.map Z.to_string xs))
      expected (Tr.value_fields {leaves; atoms})) cases;
  let negative_one = match path reference ["negativeOneField"] with `String s -> Z.of_string s
    | _ -> assert_failure "negative one" in
  assert_equal ~cmp:(List.equal Z.equal) [Z.of_int 0x50; negative_one]
    (Tr.encode_op (Tr.Idx {cached=false; push_path=false; path=[Tr.Stack]}));
  assert_raises (Invalid_argument "transcript: map initialization requires a StateValue map; flat Cell values cannot represent it")
    (fun () -> ignore (Tr.map_init_program ~cell:0))

let () = run_test_tt_main ("native map transcript binding" >::: [
  "complete ledger layout" >:: test_full_layout;
  "missing and ambiguous layout" >:: test_missing_layout;
  "other claims and absent compatibility" >:: test_other_claims;
  "pinned upstream field vectors" >:: test_upstream_vectors])
