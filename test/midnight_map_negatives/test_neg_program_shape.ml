(* X1 map negatives: transcript program shape.
   Wrong-opcode/cached/path/order controls against the C1 map-read shape
   [Dup 0; Idx(cell); Idx(key as Value); Popeq{cached=false}]. Each case
   pairs with the valid builder control: the untouched replay validates,
   the mutated replay fails at the stated boundary. Expectations come
   from the shape contract in src/midnight/backend.ml
   (replay_transcript_program_shape / replay_transcript_program_failures)
   and Transcript_repr.of_json (ckpt is explicitly rejected), never from
   product output.

   Provenance: MAP-READ-JS source at
   test/golden/midnight/map_read_js/map_read_js.cabol; ascending 00..1f
   key from .../captured/asymmetric-c1-2026-10-13/transcript.json. *)

open OUnit2
module B = Cabol_midnight.Backend

let key_asc =
  String.concat "" (List.init 32 (fun i -> Printf.sprintf "%02x" i))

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

let generated abi =
  match Cabol_midnight.Replay_file.map_lookup_transcript_replay_input_for
    ~selected_key_hex:key_asc ~claimed_integer:"10"
    ~contract_name:"MAP-READ-JS" ~circuit_name:"read_balance"
    ~map_name:"balances" abi with
  | Ok text -> Yojson.Safe.from_string text
  | Error errors -> assert_failure (String.concat "\n" errors)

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

let validate ~dir ~abi json =
  let replay_path = Filename.concat dir "generated-replay.json" in
  let proof_artifacts = Filename.concat dir "proof-artifacts.json" in
  write_file replay_path (Yojson.Safe.pretty_to_string json ^ "\n");
  write_file proof_artifacts "{}\n";
  Cabol_midnight.Backend.official_replay_input_validation_json
    ~requested_official:true ~output_dir:dir ~midnight_abi:abi
    ~proof_artifacts_file:proof_artifacts ~replay_input_path:(Some replay_path) ()

let with_dir f =
  let dir = Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "cabol-x1-shape-%d-%d" (Unix.getpid ()) (Random.bits ())) in
  Unix.mkdir dir 0o755;
  Fun.protect ~finally:(fun () ->
    List.iter (fun name -> try Sys.remove (Filename.concat dir name)
      with Sys_error _ -> ()) ["generated-replay.json"; "proof-artifacts.json"];
    Unix.rmdir dir) (fun () -> f dir)

let has_code code failures =
  List.exists (fun failure -> try ignore (Str.search_forward
    (Str.regexp_string code) failure 0); true with Not_found -> false) failures

let assert_valid label result =
  assert_bool (label ^ ": " ^ String.concat "\n" result.B.replay_input_failures)
    result.B.replay_input_valid

let assert_code label code abi json =
  with_dir (fun dir ->
    let result = validate ~dir ~abi json in
    assert_bool (label ^ ": expected rejection") (not result.B.replay_input_valid);
    assert_bool (label ^ ": missing " ^ code ^ " in "
      ^ String.concat "\n" result.B.replay_input_failures)
      (has_code code result.B.replay_input_failures))

let test_valid_control _ =
  let abi = fixture () in
  with_dir (fun dir ->
    assert_valid "untouched C1 replay validates" (validate ~dir ~abi (generated abi)))

let test_wrong_opcode _ =
  let abi = fixture () in
  (* Dup 0 replaced by a bare size op: outside the map-read vocabulary. *)
  let mutated = map_path (generated abi) ["transcriptOps"; "0"; "0"]
    (fun _ -> `String "size") in
  assert_code "wrong opcode" "transcript-ops-vocabulary-mismatch" abi mutated

let test_cached_flip _ =
  let abi = fixture () in
  (* A cached popeq is the member-guard shape, not a map read: in a
     ledger-map-lookup row it is outside this circuit's vocabulary. *)
  let mutated = map_path (generated abi) ["transcriptOps"; "0"; "3"; "popeq"]
    (function
      | `Assoc fields -> `Assoc (("cached", `Bool true)
          :: List.remove_assoc "cached" fields)
      | _ -> assert_failure "popeq object") in
  assert_code "cached popeq flip" "transcript-ops-vocabulary-mismatch" abi mutated

let test_key_path_to_stack _ =
  let abi = fixture () in
  (* The defining map property is the key disclosed as a path Value; a
     Stack entry there stops being a recognizable map read. *)
  let mutated = map_path (generated abi)
    ["transcriptOps"; "0"; "2"; "idx"; "path"; "0"]
    (fun _ -> `Assoc [("tag", `String "stack")]) in
  assert_code "key path to stack" "transcript-ops-vocabulary-mismatch" abi mutated

let test_op_order_swap _ =
  let abi = fixture () in
  (* Swapped cell/key Idx ops: the cell slot now carries key bytes, so the
     layout binding must fail rather than accept a reordered program. *)
  let mutated = map_path (generated abi) ["transcriptOps"; "0"]
    (function
      | `List [dup; cell; key; popeq] -> `List [dup; key; cell; popeq]
      | _ -> assert_failure "four-op program") in
  assert_code "swapped cell/key order" "transcript-ops-cell-mismatch" abi mutated

let test_program_count_mismatch _ =
  let abi = fixture () in
  (* Two claimed programs for one evidence row: the count must match the
     evidence rows one-to-one. *)
  let mutated = map_path (generated abi) ["transcriptOps"]
    (function `List [program] -> `List [program; program]
      | _ -> assert_failure "one program") in
  assert_code "duplicated program" "transcript-ops-lookup-count-mismatch" abi mutated

let test_malformed_op _ =
  let abi = fixture () in
  (* ckpt is explicitly unsupported by Transcript_repr.of_json. *)
  let mutated = map_path (generated abi) ["transcriptOps"; "0"; "0"]
    (fun _ -> `String "ckpt") in
  assert_code "malformed ckpt op" "transcript-ops-malformed" abi mutated

let tests =
  "x1 map negatives: transcript program shape" >::: [
    "valid control" >:: test_valid_control;
    "wrong opcode" >:: test_wrong_opcode;
    "cached popeq flip" >:: test_cached_flip;
    "key path to stack" >:: test_key_path_to_stack;
    "swapped cell/key order" >:: test_op_order_swap;
    "program count mismatch" >:: test_program_count_mismatch;
    "malformed ckpt op" >:: test_malformed_op;
  ]

let () = run_test_tt_main tests
