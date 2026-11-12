(* Work order 3c: the first Midnight PERFORM loop family WITH ledger effects.

   The stateless R7 loop contracts (r7_dyn_varying, r7_dyn_until) are pure
   circuits, so the pure-circuit gate marks them
   officialIrSourceJsonCandidateReady = false and no on-chain call demo is
   possible on any route. [examples/midnight/r7_ledger_loop.cabol] runs the
   same bounded PERFORM VARYING / UNTIL iteration but writes the
   accumulated result to disclosed ledger cells, making it a provable,
   non-pure circuit across ZKIR v2 (ir_minor 0 and 1) and v3. *)

open OUnit2

let contract_path = "examples/midnight/r7_ledger_loop.cabol"

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let load_program () = parse_source ~filename:contract_path (read_file contract_path)

let lower_program () =
  let program = load_program () in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"ledger loop lowers without diagnostics" []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

let assert_contains label needle haystack =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0)
  with Not_found -> assert_failure (Printf.sprintf "%s: missing %S" label needle)

let assert_not_contains label needle haystack =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    assert_failure (Printf.sprintf "%s: forbidden %S present" label needle)
  with Not_found -> ()

let json_assoc = function
  | `Assoc xs -> xs
  | _ -> assert_failure "expected JSON object"

let json_field name json =
  match List.assoc_opt name (json_assoc json) with
  | Some value -> value
  | None -> assert_failure ("missing JSON field " ^ name)

let json_bool = function
  | `Bool value -> value
  | _ -> assert_failure "expected JSON bool"

let json_list = function
  | `List values -> values
  | _ -> assert_failure "expected JSON list"

let circuits_of_text text =
  json_list (json_field "circuits" (Yojson.Safe.from_string text))

let find_circuit compact_name rows =
  match
    List.find_opt
      (fun row ->
        match json_field "compactName" row with
        | `String name -> String.equal name compact_name
        | _ -> false)
      rows
  with
  | Some row -> row
  | None -> assert_failure ("missing circuit row " ^ compact_name)

let op_count op content =
  Yojson.Safe.from_string content
  |> (fun json -> json_field "instructions" json)
  |> json_list
  |> List.filter (fun row ->
         match json_field "op" row with
         | `String actual -> String.equal actual op
         | _ -> false)
  |> List.length

(* 1. Front-end validation: parse + Validator + Type_checker are clean. *)
let test_front_end_clean _ =
  let program = load_program () in
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      let rendered =
        errors
        |> List.map Cabol_validation.Validator.format_validation_error
        |> String.concat "\n"
      in
      assert_failure ("unexpected validation errors:\n" ^ rendered));
  let warnings = Cabol_validation.Type_checker.check_program program in
  let rendered =
    warnings
    |> List.map (fun (w : Cabol_validation.Type_checker.warning) ->
           w.Cabol_validation.Type_checker.w_code ^ ":"
           ^ w.Cabol_validation.Type_checker.w_message)
    |> String.concat "\n"
  in
  assert_equal ~msg:"type checker reports zero warnings" "" rendered

(* 2. IrSource candidates: the accumulate-range circuit is Ready with zero
   blockers and ships loop-guard asserts plus the ledger transcript write
   on every route. *)
let check_candidate ~label ~ir_major ~ir_minor ~transcript_ops ir =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let files =
    E.official_ir_source_candidate_files ~ir_major ~ir_minor ir
  in
  assert_bool (label ^ " emits candidate files") (files <> []);
  let (_circuit, _path, content) =
    match
      List.find_opt
        (fun (circuit, _path, _content) ->
          String.equal circuit "accumulate_range")
        files
    with
    | Some row -> row
    | None -> assert_failure (label ^ " missing accumulate_range candidate")
  in
  assert_bool (label ^ " candidate is non-empty") (String.length content > 0);
  assert_bool
    (label ^ " candidate carries the unrolled loop guard asserts")
    (op_count "assert" content > 0);
  assert_bool
    (label ^ " candidate carries the Uint range policy constrains")
    (op_count "constrain_bits" content > 0);
  List.iter
    (fun op ->
      assert_bool (label ^ " candidate carries ledger transcript op " ^ op)
        (op_count op content > 0))
    transcript_ops;
  (* The official-text row for this route agrees: Ready, zero blockers. *)
  let text = E.render_official_text ~ir_major ~ir_minor ir in
  let row = find_circuit "accumulate_range" (circuits_of_text text) in
  assert_bool (label ^ " circuit is IrSource-ready")
    (json_bool (json_field "officialIrSourceJsonCandidateReady" row));
  assert_equal ~msg:(label ^ " circuit has zero IrSource blockers") []
    (json_list (json_field "officialIrSourceJsonCandidateBlockers" row));
  assert_not_contains (label ^ " no pure-circuit blocker")
    "official-irsource-pure-circuit" text;
  content

let test_irsource_v2_minor_1 _ =
  let ir = lower_program () in
  ignore
    (check_candidate ~label:"v2.1" ~ir_major:2 ~ir_minor:1
       ~transcript_ops:[ "declare_pub_input"; "pi_skip" ]
       ir)

let test_irsource_v2_minor_0 _ =
  let ir = lower_program () in
  ignore
    (check_candidate ~label:"v2.0" ~ir_major:2 ~ir_minor:0
       ~transcript_ops:[ "declare_pub_input"; "pi_skip" ]
       ir)

let test_irsource_v3 _ =
  let ir = lower_program () in
  ignore
    (check_candidate ~label:"v3" ~ir_major:3 ~ir_minor:0
       ~transcript_ops:[ "impact" ] ir)

(* 3. Binary ZKIR serialization accepts the v2 candidates. *)
let test_binary_serialization _ =
  let ir = lower_program () in
  let module E = Cabol_midnight.Direct_zkir_emit in
  let module B = Cabol_midnight.Zkir_binary_emit in
  List.iter
    (fun ir_minor ->
      let files = E.official_ir_source_candidate_files ~ir_major:2 ~ir_minor ir in
      let (_circuit, _path, content) =
        match
          List.find_opt
            (fun (circuit, _path, _content) ->
              String.equal circuit "accumulate_range")
            files
        with
        | Some row -> row
        | None ->
            assert_failure
              (Printf.sprintf "missing v2.%d accumulate_range candidate" ir_minor)
      in
      match B.serialize_json_text content with
      | Ok _ -> ()
      | Error err ->
          assert_failure
            (Printf.sprintf "v2.%d binary serialization failed: %s" ir_minor
               (B.error_to_string err)))
    [ 0; 1 ]

(* 4. Execution IR: the circuit is available with the unrolled loop guard
   branches and the ledger write step. *)
let test_exec_render _ =
  let ir = lower_program () in
  let rendered = Cabol_midnight.Exec_ir_emit.render ir in
  assert_contains "exec IR is the midnight-exec format"
    {|"format": "cabol-midnight-exec-ir"|} rendered;
  let json = Yojson.Safe.from_string rendered in
  let status =
    match json_field "status" json with
    | `String value -> value
    | _ -> assert_failure "exec IR carries a status"
  in
  assert_bool ("exec IR status is ready, got " ^ status)
    (String.equal status "ready");
  let row =
    find_circuit "accumulate_range" (json_list (json_field "circuits" json))
  in
  assert_equal ~msg:"accumulate_range circuit is available" (`String "ready")
    (json_field "status" row);
  let body = Yojson.Safe.to_string (json_field "body" row) in
  assert_contains "exec body keeps the unrolled loop guard branches"
    "PERFORM-UNROLL-LIMIT" body;
  assert_contains "exec body carries the ledger write step" "query-write" body;
  assert_contains "exec body writes the accumulated total cell"
    "accumulated_total" rendered

(* 4b. The same exec content is what Backend writes to
   contract.midnight-exec.json. *)
let test_backend_writes_exec_artifact _ =
  let program = load_program () in
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "cabol_ledger_loop_%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755
   with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      (* FLIP 2026-10-02 (midnight-flip-default-direct): managed route
         pinned — the default official-direct gate chain needs a live
         toolchain and reports the same availability diagnostics even for
         the proven bulletin-board reference. *)
      ~backend_mode:Cabol_midnight.Backend.Compact_managed_zkir
      ~output_dir:dir program
  in
  assert_bool "backend result should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  let exec_path = Filename.concat dir "contract.midnight-exec.json" in
  assert_bool "backend writes contract.midnight-exec.json"
    (Sys.file_exists exec_path);
  let rendered = read_file exec_path in
  assert_contains "midnight-exec.json keeps the guard branches"
    "PERFORM-UNROLL-LIMIT" rendered;
  assert_contains "midnight-exec.json keeps the ledger write step" "query-write"
    rendered

(* 5. The map loop family: straight-line disclosed inserts after the loop
   computation keep both keys on distinct ledger cells. *)
let test_map_inserts _ =
  let ir = lower_program () in
  let module E = Cabol_midnight.Direct_zkir_emit in
  let text = E.render_official_text ~ir_major:2 ~ir_minor:1 ir in
  let row = find_circuit "batch_accumulate" (circuits_of_text text) in
  assert_bool "batch_accumulate circuit is IrSource-ready"
    (json_bool (json_field "officialIrSourceJsonCandidateReady" row));
  assert_equal ~msg:"batch_accumulate circuit has zero IrSource blockers" []
    (json_list (json_field "officialIrSourceJsonCandidateBlockers" row));
  let files = E.official_ir_source_candidate_files ~ir_major:2 ~ir_minor:1 ir in
  let (_circuit, _path, content) =
    match
      List.find_opt
        (fun (circuit, _path, _content) ->
          String.equal circuit "batch_accumulate")
        files
    with
    | Some row -> row
    | None -> assert_failure "missing batch_accumulate candidate"
  in
  (* Scalar total plus one transcript write leg per disclosed insert. *)
  assert_bool "map candidate carries the loop guard asserts"
    (op_count "assert" content > 0);
  assert_bool "map candidate carries the transcript inputs"
    (op_count "declare_pub_input" content > 0);
  let rendered = Cabol_midnight.Exec_ir_emit.render ir in
  let json = Yojson.Safe.from_string rendered in
  let batch =
    find_circuit "batch_accumulate" (json_list (json_field "circuits" json))
  in
  assert_equal ~msg:"batch_accumulate circuit is available" (`String "ready")
    (json_field "status" batch);
  let body = Yojson.Safe.to_string (json_field "body" batch) in
  assert_contains "batch body writes the scalar total cell" "query-write" body;
  assert_contains "batch body writes the balances map cells" "query-map-insert"
    body;
  let map_inserts =
    Str.split (Str.regexp_string "query-map-insert") body |> List.length
    |> fun n -> n - 1
  in
  assert_equal ~msg:"batch body carries one insert per disclosed key" 2
    map_inserts;
  let cells = Yojson.Safe.to_string (json_field "cells" json) in
  assert_contains "exec cells name the scalar total cell" "accumulated_total"
    cells;
  assert_contains "exec cells name the balances map cell" "balances" cells

let suite =
  "midnight ledger loop"
  >::: [
         "front end validates with zero errors" >:: test_front_end_clean;
         "IrSource v2.1 candidate is ready with transcript writes"
         >:: test_irsource_v2_minor_1;
         "IrSource v2.0 candidate is ready with transcript writes"
         >:: test_irsource_v2_minor_0;
         "IrSource v3 candidate is ready with impact writes"
         >:: test_irsource_v3;
         "binary ZKIR serialization accepts the v2 candidates"
         >:: test_binary_serialization;
         "exec render marks the circuit available with guard and write steps"
         >:: test_exec_render;
         "backend writes contract.midnight-exec.json" >:: test_backend_writes_exec_artifact;
         "straight-line disclosed map inserts keep distinct cells"
         >:: test_map_inserts;
       ]

let () = run_test_tt_main suite
