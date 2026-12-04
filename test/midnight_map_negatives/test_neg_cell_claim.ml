(* X1 map negatives: cell binding, claim and state.
   Independent negative controls for the N1 cell-binding rule. Every case
   runs through the actual validation seam
   (Backend.official_replay_input_validation_json) fed by the public
   builder seam (Replay_file.map_lookup_transcript_replay_input_for).
   Expectations (cell indices, wire bytes, failure codes) are derived
   from the declaration layout and the pinned C1 authority below, never
   from product output.

   Provenance:
   -fixture shape mirrors the two-map layout under test in
    test/midnight_map_transcript/test_binding.ml, rebuilt here from
    source so this lane owns its inputs;
   - wire reference: test/golden/midnight/map_read_js/replay.valid.json
    and lode/critical-review/midnight-membership-reverse-eng-2026-10-04/
    captured/asymmetric-c1-2026-10-13/transcript.json
    (ascending 00..1f key);
   - upstream field authority: .../captured/upstream-aligned-2026-10-13/
    cabol-midnight-oracle-aligned.json at ledger revision b355195. *)

open OUnit2
module B = Cabol_midnight.Backend

let key_asc =
  String.concat "" (List.init 32 (fun i -> Printf.sprintf "%02x" i))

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

(* Two ledger maps behind one unused scalar: ledger order is
   UNUSED-SCALAR = cell 0, OTHER-MAP = cell 1, BALANCES = cell 2. Both
   map cells are real, so a wrong-cell claim cannot be dismissed as
   out-of-range. *)
let abi () =
  let source = "IDENTIFICATION DIVISION.\nCONTRACT-ID. TWO-MAPS.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\nCOMPILER-TARGET. MIDNIGHT-ZKIR-V1.\nDATA DIVISION.\nLEDGER-STORAGE SECTION.\n01 UNUSED-SCALAR PIC 9.\n01 OTHER-MAP MAP-OF BYTESTRING TO INTEGER.\n01 BALANCES MAP-OF BYTESTRING TO INTEGER.\nLINKAGE SECTION.\n01 RUN-INPUTS.\n    05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.\nPROCEDURE DIVISION.\nENTRY-POINT READ-BALANCE USING ACCOUNT-KEY.\nGOBACK RETURNING BALANCES(ACCOUNT-KEY).\nEND CONTRACT TWO-MAPS.\n" in
  let program = match Cabol_parser.Parse.parse_string ~filename:"two-maps.cabol" source with
    | Ok p -> p | Error e -> assert_failure (Cabol_parser.Parse.format_error e) in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"authentic source lowers" [] ir.diagnostics;
  B.midnight_abi_json ~backend_mode:B.Official_direct_zkir ir

let generated ?cell abi =
  match Cabol_midnight.Replay_file.map_lookup_transcript_replay_input_for ?cell
    ~selected_key_hex:key_asc ~claimed_integer:"10"
    ~contract_name:"TWO-MAPS" ~circuit_name:"read_balance"
    ~map_name:"balances" abi with
  | Ok s -> Yojson.Safe.from_string s
  | Error errors -> assert_failure (String.concat "\n" errors)

let with_directory f =
  let name = Filename.temp_file "cabol-x1-cell-" "" in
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

let has_code code failures =
  List.exists (fun s -> try ignore (Str.search_forward (Str.regexp_string code) s 0);
    true with Not_found -> false) failures

let assert_valid label result =
  assert_bool (label ^ ": " ^ String.concat "\n" result.B.replay_input_failures)
    result.B.replay_input_valid

let assert_code label code result =
  assert_bool (label ^ ": expected rejection") (not result.B.replay_input_valid);
  assert_bool (label ^ ": missing " ^ code ^ " in "
    ^ String.concat "\n" result.B.replay_input_failures)
    (has_code code result.B.replay_input_failures)

let assert_code_only label code others result =
  assert_code label code result;
  List.iter (fun other ->
    assert_bool (label ^ ": unexpected " ^ other)
      (not (has_code other result.B.replay_input_failures))) others

let cell_bytes_path = ["transcriptOps"; "0"; "1"; "idx"; "path"; "0"; "value"]
let claim_bytes_path = ["transcriptOps"; "0"; "3"; "popeq"; "result"; "value"]

let test_layout_and_valid_control _ =
  let abi = abi () in
  (* Independent layout expectation: every ledger declaration counts,
     so the scalar takes cell 0 and the two maps take cells 1 and 2. *)
  assert_equal ~msg:"other-map cell" (Some 1)
    (B.replay_ledger_map_cell_index ~midnight_abi:abi ~map_name:"other-map");
  assert_equal ~msg:"balances cell" (Some 2)
    (B.replay_ledger_map_cell_index ~midnight_abi:abi ~map_name:"balances");
  assert_valid "builder replay at the layout cell validates" (validate abi (generated abi))

let test_wrong_cell_real_second_cell _ =
  let abi = abi () in
  (* Same key/value, claimed at OTHER-MAP's genuine cell 1: key and claim
     checks still pass, so only the cell binding may fail. *)
  let wrong = generated ~cell:1 abi in
  assert_equal ~msg:"key bytes unchanged" (`List (List.init 32 (fun i -> `Int i)))
    (path wrong ["transcriptOps"; "0"; "2"; "idx"; "path"; "0"; "value"; "value"; "0"]);
  assert_code_only "wrong real cell" "transcript-ops-cell-mismatch"
    ["transcript-ops-key-mismatch"; "transcript-ops-claimed-value-mismatch"]
    (validate abi wrong)

let test_wrong_cell_out_of_range _ =
  let abi = abi () in
  assert_code "out-of-range cell" "transcript-ops-cell-mismatch"
    (validate abi (generated ~cell:255 abi))

let test_wrong_cell_width _ =
  let abi = abi () in
  let wide = map_path (generated abi) (cell_bytes_path @ ["alignment"; "0"; "value"])
    (replace "length" (`Int 2)) in
  assert_code "cell width change" "transcript-ops-cell-mismatch"
    (validate abi wide)

let test_wrong_claim _ =
  let abi = abi () in
  let replay = generated abi in
  let wrong = map_path replay claim_bytes_path
    (fun _ -> `List [`List [`Int 11]]) in
  assert_code_only "changed popeq claim" "transcript-ops-claimed-value-mismatch"
    ["transcript-ops-cell-mismatch"; "transcript-ops-key-mismatch"]
    (validate abi wrong)

let test_changed_ledger_state _ =
  let abi = abi () in
  let replay = generated abi in
  (* Transcript still claims 10 while the ledger snapshot now holds 11:
     the cross-check must reject even though the program is well-formed. *)
  let moved = map_path replay ["ledgerSnapshots"; "0"; "value"; "mapEntries"; "0"; "value"]
    (replace "integer" (`String "11")) in
  assert_code_only "moved ledger state" "transcript-ops-claimed-value-mismatch"
    ["transcript-ops-cell-mismatch"; "transcript-ops-key-mismatch"]
    (validate abi moved)

let test_missing_layout_binding _ =
  let abi = abi () in
  let replay = generated abi in
  let missing = replace "declarationAbi" `Null abi in
  assert_code "missing layout" "transcript-ops-cell-binding-missing"
    (validate missing replay)

let tests =
  "x1 map negatives: cell binding, claim and state" >::: [
    "layout and valid control" >:: test_layout_and_valid_control;
    "wrong cell at a real second cell" >:: test_wrong_cell_real_second_cell;
    "wrong out-of-range cell" >:: test_wrong_cell_out_of_range;
    "wrong cell width" >:: test_wrong_cell_width;
    "wrong claim" >:: test_wrong_claim;
    "changed ledger state" >:: test_changed_ledger_state;
    "missing layout binding" >:: test_missing_layout_binding;
  ]

let () = run_test_tt_main tests
