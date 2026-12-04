(* X1 map negatives: absence, width and malformed requests.
   Absent-key (empty/nonempty map), multi-byte/full-Uint64/overflow and
   malformed alignment/request/artifact controls through the actual
   validation seam (Backend.official_replay_input_validation_json) fed
   by the public builder seam. Wire expectations for 171205 and Uint64
   max come from the pinned asymmetric capture's
   upstreamUint64Representation, never from product output. Setup errors
   (missing file, invalid JSON) are asserted as setup codes, not as
   semantic rejection.

   Provenance: MAP-READ-JS source at
   test/golden/midnight/map_read_js/map_read_js.cabol; capture at
   lode/critical-review/midnight-membership-reverse-eng-2026-10-04/
   captured/asymmetric-c1-2026-10-13/transcript.json (ascending 00..1f
   key with Uint64 max, descending 1f..00 key with 171205). *)

open OUnit2
module B = Cabol_midnight.Backend

let key_asc =
  String.concat "" (List.init 32 (fun i -> Printf.sprintf "%02x" i))

let key_desc =
  String.concat "" (List.init 32 (fun i -> Printf.sprintf "%02x" (31 - i)))

let hex_of_bytes bytes =
  String.concat "" (List.map (Printf.sprintf "%02x") bytes)

let bytes_255_32 = List.init 32 (fun _ -> 255)
let hex_ff_32 = hex_of_bytes bytes_255_32

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel contents)

let fixture () =
  let source = "\n" ^ read_file "test/golden/midnight/map_read_js/map_read_js.cabol" in
  let program = match Cabol_parser.Parse.parse_string
    ~filename:"map_read_js.generated.cabol" source with
    | Ok program -> program
    | Error error -> assert_failure (Cabol_parser.Parse.format_error error) in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  Cabol_midnight.Backend.midnight_abi_json
    ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir

let generated ~key_hex ~integer abi =
  match Cabol_midnight.Replay_file.map_lookup_transcript_replay_input_for
    ~selected_key_hex:key_hex ~claimed_integer:integer
    ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
    ~map_name:"balances" abi with
  | Ok text -> Yojson.Safe.from_string text
  | Error errors -> assert_failure (String.concat "\n" errors)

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

let path json keys =
  List.fold_left (fun value key -> match value with
    | `Assoc fields -> Option.value ~default:`Null (List.assoc_opt key fields)
    | `List values -> (match int_of_string_opt key with
        | Some i when i >= 0 && i < List.length values -> List.nth values i
        | _ -> `Null)
    | _ -> `Null) json keys

let with_dir f =
  let dir = Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "cabol-x1-absent-%d-%d" (Unix.getpid ()) (Random.bits ())) in
  Unix.mkdir dir 0o755;
  Fun.protect ~finally:(fun () ->
    List.iter (fun name -> try Sys.remove (Filename.concat dir name)
      with Sys_error _ -> ())
      ["generated-replay.json"; "proof-artifacts.json"; "garbage.json"];
    Unix.rmdir dir) (fun () -> f dir)

let validate ~dir ~abi ?(artifacts = "{}\n") json =
  let replay_path = Filename.concat dir "generated-replay.json" in
  let proof_artifacts = Filename.concat dir "proof-artifacts.json" in
  write_file replay_path (Yojson.Safe.pretty_to_string json ^ "\n");
  write_file proof_artifacts artifacts;
  Cabol_midnight.Backend.official_replay_input_validation_json
    ~requested_official:true ~output_dir:dir ~midnight_abi:abi
    ~proof_artifacts_file:proof_artifacts ~replay_input_path:(Some replay_path) ()

let validate_path ~dir ~abi ~artifacts replay_path =
  Cabol_midnight.Backend.official_replay_input_validation_json
    ~requested_official:true ~output_dir:dir ~midnight_abi:abi
    ~proof_artifacts_file:artifacts ~replay_input_path:(Some replay_path) ()

let has_code code failures =
  List.exists (fun failure -> try ignore (Str.search_forward
    (Str.regexp_string code) failure 0); true with Not_found -> false) failures

let has_transcript_ops_failure failures =
  List.exists (fun failure -> String.starts_with
    ~prefix:"official-proof-runner-replay-transcript-ops-" failure) failures

let assert_valid label result =
  assert_bool (label ^ ": " ^ String.concat "\n" result.B.replay_input_failures)
    result.B.replay_input_valid

let assert_code label code abi json =
  with_dir (fun dir ->
    let result = validate ~dir ~abi json in
    assert_bool (label ^ ": expected rejection") (not result.B.replay_input_valid);
    assert_bool (label ^ ": missing " ^ code ^ " in "
      ^ String.concat "\n" result.B.replay_input_failures)
      (has_code code result.B.replay_input_failures);
    result)

let uint64_alignment =
  `List [`Assoc [("tag", `String "atom");
    ("value", `Assoc [("tag", `String "bytes"); ("length", `Int 8)])]]

let assert_popeq_wire label bytes json =
  assert_equal ~msg:(label ^ " value bytes")
    (`List (List.map (fun b -> `Int b) bytes))
    (path json ["transcriptOps"; "0"; "3"; "popeq"; "result"; "value"; "0"]);
  assert_equal ~msg:(label ^ " Uint64 alignment") uint64_alignment
    (path json ["transcriptOps"; "0"; "3"; "popeq"; "result"; "alignment"])

let test_absent_transcript_compat _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  let absent = match replay with
    | `Assoc fields -> `Assoc (List.remove_assoc "transcriptOps" fields)
    | _ -> assert_failure "replay object" in
  with_dir (fun dir ->
    let result = validate ~dir ~abi absent in
    assert_valid "absent transcript keeps standing behavior" result;
    assert_bool "no transcript-ops failures when absent"
      (not (has_transcript_ops_failure result.B.replay_input_failures)))

let test_absent_key_empty_map _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  let empty = map_path replay ["ledgerSnapshots"; "0"; "value"]
    (replace "mapEntries" (`List [])) in
  let result = assert_code "absent key in empty map"
    "official-proof-runner-replay-map-lookup-key-not-found" abi empty in
  assert_bool "rejection is membership, not transcript"
    (not (has_transcript_ops_failure result.B.replay_input_failures))

let test_absent_key_nonempty_map _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  (* Nonempty snapshot (two entries) queried with an absent third key.
     The transcript key is rewritten consistently so the only failure is
     membership. *)
  (* The real builder already supplies two distinct entries, including its
     7f sentinel. Keep that nonempty snapshot rather than appending a
     duplicate sentinel that would reject before membership is checked. *)
  let entries = path replay ["ledgerSnapshots"; "0"; "value"; "mapEntries"] in
  (match entries with
  | `List rows -> assert_bool "nonempty fixture has two distinct entries" (List.length rows >= 2)
  | _ -> assert_failure "mapEntries list");
  let replay = map_path replay ["entryArguments"; "0"; "value"]
    (replace "bytesHex" (`String hex_ff_32)) in
  let replay = map_path replay
    ["transcriptOps"; "0"; "2"; "idx"; "path"; "0"; "value"; "value"]
    (fun _ -> `List [`List (List.map (fun b -> `Int b) bytes_255_32)]) in
  let result = assert_code "absent key in nonempty map"
    "official-proof-runner-replay-map-lookup-key-not-found" abi replay in
  assert_bool "rejection is membership, not transcript"
    (not (has_transcript_ops_failure result.B.replay_input_failures))

let test_multibyte_value _ =
  let abi = fixture () in
  (* Independent expectation from the pinned descending-key capture. *)
  let replay = generated ~key_hex:key_desc ~integer:"171205" abi in
  assert_popeq_wire "171205" [197; 156; 2] replay;
  with_dir (fun dir ->
    assert_valid "builder-created 171205 validates" (validate ~dir ~abi replay))

let test_full_uint64_max _ =
  let abi = fixture () in
  (* Independent expectation from the pinned ascending-key capture. *)
  let replay = generated ~key_hex:key_asc ~integer:"18446744073709551615" abi in
  assert_popeq_wire "uint64 max" (List.init 8 (fun _ -> 255)) replay;
  with_dir (fun dir ->
    assert_valid "builder-created Uint64 max validates" (validate ~dir ~abi replay))

let test_overflow _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"18446744073709551616" abi in
  ignore (assert_code "2^64 overflow"
    "official-proof-runner-replay-integer-out-of-range" abi replay)

let test_off_by_one_wide_claim _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"18446744073709551615" abi in
  let moved = map_path replay ["ledgerSnapshots"; "0"; "value"; "mapEntries"; "0"; "value"]
    (replace "integer" (`String "18446744073709551614")) in
  ignore (assert_code "wide off-by-one state"
    "transcript-ops-claimed-value-mismatch" abi moved)

let test_malformed_alignment _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  (* Eight-byte Uint64 value claimed under a seven-byte alignment: the
     field encoding no longer matches the ledger-selected value. *)
  let mutated = map_path replay
    ["transcriptOps"; "0"; "3"; "popeq"; "result"; "alignment"; "0"; "value"]
    (replace "length" (`Int 7)) in
  ignore (assert_code "malformed alignment"
    "transcript-ops-claimed-value-mismatch" abi mutated)

let test_request_not_array _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  let mutated = replace "transcriptOps" (`String "x") replay in
  ignore (assert_code "transcriptOps not array"
    "transcript-ops-not-array" abi mutated)

let test_request_contract_mismatch _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  let mutated = replace "contract" (`String "WRONG") replay in
  ignore (assert_code "contract mismatch"
    "official-proof-runner-replay-contract-mismatch" abi mutated)

let test_request_unknown_circuit _ =
  let abi = fixture () in
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  let mutated = replace "circuit" (`String "no_such_circuit") replay in
  ignore (assert_code "unknown circuit"
    "official-proof-runner-replay-circuit-not-in-abi" abi mutated)

let test_setup_missing_file _ =
  let abi = fixture () in
  with_dir (fun dir ->
    let artifacts = Filename.concat dir "proof-artifacts.json" in
    write_file artifacts "{}\n";
    let result = validate_path ~dir ~abi ~artifacts
      (Filename.concat dir "does-not-exist.json") in
    assert_bool "missing file rejects" (not result.B.replay_input_valid);
    assert_bool "missing file is a setup error, not semantic rejection"
      (has_code "official-proof-runner-replay-input-file-missing"
        result.B.replay_input_failures))

let test_setup_invalid_json _ =
  let abi = fixture () in
  with_dir (fun dir ->
    let replay_path = Filename.concat dir "generated-replay.json" in
    let artifacts = Filename.concat dir "proof-artifacts.json" in
    write_file replay_path "{not json";
    write_file artifacts "{}\n";
    let result = validate_path ~dir ~abi ~artifacts replay_path in
    assert_bool "invalid JSON rejects" (not result.B.replay_input_valid);
    assert_bool "invalid JSON is a setup error, not semantic rejection"
      (has_code "official-proof-runner-replay-input-invalid-json"
        result.B.replay_input_failures))

let test_artifact_content_not_bound_here _ =
  let abi = fixture () in
  (* The builder replay records no artifact digests, so artifact content
     cannot fail this seam; enrolled-artifact digest enforcement lives in
     the separate N2 Rust boundary. *)
  let replay = generated ~key_hex:key_asc ~integer:"10" abi in
  with_dir (fun dir ->
    assert_valid "unrelated artifact content still validates"
      (validate ~dir ~abi ~artifacts:"{garbage" replay))

let tests =
  "x1 map negatives: absence, width and malformed requests" >::: [
    "absent transcript compatibility" >:: test_absent_transcript_compat;
    "absent key in empty map" >:: test_absent_key_empty_map;
    "absent key in nonempty map" >:: test_absent_key_nonempty_map;
    "multi-byte value 171205" >:: test_multibyte_value;
    "full Uint64 max" >:: test_full_uint64_max;
    "2^64 overflow" >:: test_overflow;
    "wide off-by-one state" >:: test_off_by_one_wide_claim;
    "malformed alignment" >:: test_malformed_alignment;
    "transcriptOps not array" >:: test_request_not_array;
    "contract mismatch" >:: test_request_contract_mismatch;
    "unknown circuit" >:: test_request_unknown_circuit;
    "setup: missing file" >:: test_setup_missing_file;
    "setup: invalid JSON" >:: test_setup_invalid_json;
    "artifact content not bound here" >:: test_artifact_content_not_bound_here;
  ]

let () = run_test_tt_main tests
