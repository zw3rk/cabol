open OUnit2

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel contents)

let map_read_fixture () =
  let source =
    "\n"
    ^ read_file "test/golden/midnight/map_read_js/map_read_js.cabol"
  in
  let program =
    match
      Cabol_parser.Parse.parse_string ~filename:"map_read_js.generated.cabol"
        source
    with
    | Ok program -> program
    | Error error -> assert_failure (Cabol_parser.Parse.format_error error)
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  (ir, Cabol_midnight.Backend.midnight_abi_json
         ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir)

(* Vendored byte-identical from the deleted captured/ dossier
   (blob 03fbed2966e9, pre-618c0ebb16); see fixtures/ in this dir. *)
let capture_path =
  "test/midnight_map_transcript/fixtures/asymmetric-c1-transcript.json"

let capture () = Yojson.Safe.from_string (read_file capture_path)

let generated_json ?cell ~key_hex ~integer abi =
  match
    Cabol_midnight.Replay_file.map_lookup_transcript_replay_input_for ?cell
      ~selected_key_hex:key_hex ~claimed_integer:integer
      ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
      ~map_name:"balances" abi
  with
  | Ok text -> Yojson.Safe.from_string text
  | Error errors -> assert_failure (String.concat "\n" errors)

let path json keys =
  List.fold_left
    (fun value key ->
      match value with
      | `Assoc fields -> ( match List.assoc_opt key fields with Some x -> x | None -> `Null )
      | `List values -> (
          match int_of_string_opt key with
          | Some index when index >= 0 && index < List.length values -> List.nth values index
          | _ -> `Null)
      | _ -> `Null)
    json keys

let rec normalize_object_order = function
  | `Assoc fields ->
      `Assoc
        (fields
        |> List.map (fun (name, value) -> (name, normalize_object_order value))
        |> List.sort (fun (left, _) (right, _) -> String.compare left right))
  | `List values -> `List (List.map normalize_object_order values)
  | value -> value

let validate ~dir ~abi json =
  let replay_path = Filename.concat dir "generated-replay.json" in
  let proof_artifacts = Filename.concat dir "proof-artifacts.json" in
  write_file replay_path (Yojson.Safe.pretty_to_string json ^ "\n");
  write_file proof_artifacts "{}\n";
  Cabol_midnight.Backend.official_replay_input_validation_json
    ~requested_official:true ~output_dir:dir ~midnight_abi:abi
    ~proof_artifacts_file:proof_artifacts ~replay_input_path:(Some replay_path) ()

let assert_valid label result =
  assert_bool
    (label ^ ": "
    ^ String.concat "\n" result.Cabol_midnight.Backend.replay_input_failures)
    result.Cabol_midnight.Backend.replay_input_valid

let assert_invalid label result =
  assert_bool
    (label ^ ": expected invalid replay input, got valid result with failures: "
    ^ String.concat "\n" result.Cabol_midnight.Backend.replay_input_failures)
    (not result.Cabol_midnight.Backend.replay_input_valid)

let assert_failure_code code result =
  assert_bool
    ("expected failure " ^ code ^ "; got: "
    ^ String.concat "\n" result.Cabol_midnight.Backend.replay_input_failures)
    (List.exists
       (fun failure -> try ignore (Str.search_forward (Str.regexp_string code) failure 0); true with Not_found -> false)
       result.Cabol_midnight.Backend.replay_input_failures)

let transcript_ops json =
  match path json [ "transcriptOps" ] with
  | `List [ `List ops ] -> `List ops
  | _ -> `Null

let test_asymmetric_upstream_capture _ =
  let _, abi = map_read_fixture () in
  let capture = capture () in
  let check_case name key_hex integer encoded_value =
    let replay = generated_json ~key_hex ~integer abi in
    let case =
      match path capture [ "cases" ] with
      | `List rows ->
          List.find
            (fun row -> path row [ "name" ] = `String name)
            rows
      | _ -> assert_failure "asymmetric capture has no cases"
    in
    let compact_read = path case [ "read"; "publicTranscript" ] in
    assert_equal ~msg:(name ^ " producer transcript equals Compact publicTranscript")
      (normalize_object_order compact_read)
      (normalize_object_order (transcript_ops replay));
    assert_equal ~msg:(name ^ " map value is exact decimal integer")
      (`String integer)
      (path replay [ "ledgerSnapshots"; "0"; "value"; "mapEntries"; "0"; "value"; "integer" ]);
    let upstream_alignment =
      `List
        [ `Assoc
            [ ("tag", `String "atom");
              ("value", `Assoc [ ("tag", `String "bytes"); ("length", `Int 8) ]) ] ]
    in
    let expected_bytes = `List [ `List (List.map (fun byte -> `Int byte) encoded_value) ] in
    assert_equal ~msg:(name ^ " upstream Uint64 alignment is eight bytes")
      upstream_alignment
      (path case [ "upstreamUint64Representation"; "alignment" ]);
    assert_equal ~msg:(name ^ " upstream Uint64 bytes retain little-endian value order")
      expected_bytes
      (path case [ "upstreamUint64Representation"; "encodedValue" ]);
    assert_equal ~msg:(name ^ " transcript value bytes match upstream")
      (`List (List.map (fun byte -> `Int byte) encoded_value))
      (path (transcript_ops replay)
         [ "3"; "popeq"; "result"; "value"; "0" ]);
    assert_equal ~msg:(name ^ " transcript value alignment is eight bytes")
      upstream_alignment
      (path (transcript_ops replay)
         [ "3"; "popeq"; "result"; "alignment" ])
  in
  check_case "ascending-key-uint64-max"
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
    "18446744073709551615" [ 255; 255; 255; 255; 255; 255; 255; 255 ];
  check_case "descending-key-171205"
    "1f1e1d1c1b1a191817161514131211100f0e0d0c0b0a09080706050403020100"
    "171205" [ 197; 156; 2 ]

let test_generated_wide_controls _ =
  let _, abi = map_read_fixture () in
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "cabol-map-builder-controls-%d-%d" (Unix.getpid ()) (Random.bits ()))
  in
  Unix.mkdir dir 0o755;
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun name -> try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
        [ "generated-replay.json"; "proof-artifacts.json" ];
      Unix.rmdir dir)
    (fun () ->
      let maximum =
        generated_json
          ~key_hex:"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
          ~integer:"18446744073709551615" abi
      in
      assert_valid "builder-created Uint64 maximum validates"
        (validate ~dir ~abi maximum);
      let multibyte =
        generated_json
          ~key_hex:"1f1e1d1c1b1a191817161514131211100f0e0d0c0b0a09080706050403020100"
          ~integer:"171205" abi
      in
      assert_valid "builder-created 171205 validates"
        (validate ~dir ~abi multibyte);
      let overflow =
        generated_json
          ~key_hex:"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
          ~integer:"18446744073709551616" abi
      in
      let overflow_result = validate ~dir ~abi overflow in
      assert_invalid "Uint64 overflow is rejected" overflow_result;
      assert_failure_code "official-proof-runner-replay-integer-out-of-range"
        overflow_result;
      let mismatch =
        let rec rewrite = function
          | `Assoc fields when List.mem_assoc "mapEntries" fields -> (
              match List.assoc "mapEntries" fields with
              | `List (`Assoc entry :: rest) ->
                  let value = List.assoc "value" entry in
                  let value_fields = match value with `Assoc fields -> fields | _ -> [] in
                  let value' =
                    `Assoc
                      (("integer", `String "18446744073709551614")
                      :: List.remove_assoc "integer" value_fields)
                  in
                  let entry' =
                    `Assoc (("value", value') :: List.remove_assoc "value" entry)
                  in
                  `Assoc
                    (("mapEntries", `List (entry' :: rest))
                    :: List.remove_assoc "mapEntries" fields)
              | _ -> `Assoc fields)
          | `Assoc fields ->
              `Assoc
                (List.map (fun (name, value) -> (name, rewrite value)) fields)
          | `List values -> `List (List.map rewrite values)
          | value -> value
        in
        rewrite maximum
      in
      assert_failure_code
        "official-proof-runner-replay-transcript-ops-claimed-value-mismatch"
        (validate ~dir ~abi mismatch))

let tests =
  [
    "asymmetric Compact transcript capture" >:: test_asymmetric_upstream_capture;
    "builder-generated Uint64 positive and negative controls" >:: test_generated_wide_controls;
  ]

let () = run_test_tt_main ("midnight map transcript builder controls" >::: tests)
