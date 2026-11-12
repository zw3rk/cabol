(* Work order 3c: the first Midnight PERFORM loop family WITH ledger effects.

   The stateless R7 loop contracts (r7_dyn_varying, r7_dyn_until) are pure
   circuits, so the pure-circuit gate marks them
   officialIrSourceJsonCandidateReady = false and no on-chain call demo is
   possible on any route. [examples/midnight/r7_ledger_loop.cabol] runs the
   same bounded PERFORM VARYING / UNTIL iteration but writes the
   accumulated result (total and executed-iteration count) to disclosed
   ledger cells, plus straight-line disclosed map inserts under two
   caller-supplied keys. The stateful example lowers with zero
   diagnostics and emits candidate-ready ZKIR across v2.0, v2.1, and v3.
   End-to-end native zkir proving and on-chain deployment qualification
   remain separate from candidate-readiness and executor tests. *)

open OUnit2

let contract_path = "examples/midnight/r7_ledger_loop.cabol"

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_text_file path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let load_program () = parse_source ~filename:contract_path (read_file contract_path)

let lower_program_uncached () =
  let program = load_program () in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"ledger loop lowers without diagnostics" []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

(* Full-contract compiles are memoized: the candidate files/text pair is
   otherwise recomputed ~15 times across the IrSource and serialization
   tests, which pushed the suite past the timeout. *)
let cached_ir = lazy (lower_program_uncached ())

let lower_program () = Lazy.force cached_ir

let cached_exec_text =
  lazy (Cabol_midnight.Exec_ir_emit.render (Lazy.force cached_ir))

let find_circuit_by_name circuits name =
  match
    List.find_opt
      (fun (c : Cabol_midnight.Midnight_ir.circuit) ->
        String.equal c.Cabol_midnight.Midnight_ir.compact_name name)
      circuits
  with
  | Some circuit -> circuit
  | None -> assert_failure ("missing circuit " ^ name)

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

let json_int = function
  | `Int n -> n
  | _ -> assert_failure "expected JSON int"

let json_string = function
  | `String s -> s
  | _ -> assert_failure "expected JSON string"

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

(* 2. IrSource candidates: each entry point is Ready with zero blockers and
   ships loop-guard asserts plus the ledger transcript writes on every
   route. One official-text render per version covers both circuits. *)
(* Each (major, minor) candidate set is computed once: the IrSource tests
   cover two circuits per version and the serialization test re-reads every
   version, so without this cache the full compile runs ~15 times. *)
let candidate_cache : ((int * int), ((string * string * string) list * string)) Hashtbl.t =
  Hashtbl.create 4

let candidate_files_of_official_text text =
  circuits_of_text text
  |> List.filter_map (fun row ->
         match
           ( json_field "officialIrSourceJsonCandidateReady" row,
             json_field "compactName" row,
             json_field "officialIrSourceJsonCandidatePath" row,
             json_field "officialIrSourceJsonCandidateText" row )
         with
         | `Bool true, `String name, `String path, `String content ->
             Some (name, path, content)
         | _ -> None)

let cached_candidates ~ir_major ~ir_minor ir =
  match Hashtbl.find_opt candidate_cache (ir_major, ir_minor) with
  | Some cached -> cached
  | None ->
      let module E = Cabol_midnight.Direct_zkir_emit in
      let text = E.render_official_text ~ir_major ~ir_minor ir in
      let files = candidate_files_of_official_text text in
      let cached = (files, text) in
      Hashtbl.replace candidate_cache (ir_major, ir_minor) cached;
      cached

let check_candidate ~label ~circuit ~ir_major ~ir_minor ~transcript_ops ir =
  let files, text = cached_candidates ~ir_major ~ir_minor ir in
  assert_bool (label ^ " emits candidate files") (files <> []);
  let (_circuit, _path, content) =
    match
      List.find_opt
        (fun (name, _path, _content) -> String.equal name circuit)
        files
    with
    | Some row -> row
    | None -> assert_failure (label ^ " missing " ^ circuit ^ " candidate")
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
  let row = find_circuit circuit (circuits_of_text text) in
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
    (check_candidate ~label:"v2.1 accumulate" ~circuit:"accumulate_range"
       ~ir_major:2 ~ir_minor:1
       ~transcript_ops:[ "declare_pub_input"; "pi_skip" ]
       ir);
  ignore
    (check_candidate ~label:"v2.1 batch" ~circuit:"batch_accumulate"
       ~ir_major:2 ~ir_minor:1
       ~transcript_ops:[ "declare_pub_input"; "pi_skip" ]
       ir)

let test_irsource_v2_minor_0 _ =
  let ir = lower_program () in
  ignore
    (check_candidate ~label:"v2.0 accumulate" ~circuit:"accumulate_range"
       ~ir_major:2 ~ir_minor:0
       ~transcript_ops:[ "declare_pub_input"; "pi_skip" ]
       ir);
  ignore
    (check_candidate ~label:"v2.0 batch" ~circuit:"batch_accumulate"
       ~ir_major:2 ~ir_minor:0
       ~transcript_ops:[ "declare_pub_input"; "pi_skip" ]
       ir)

let test_irsource_v3 _ =
  let ir = lower_program () in
  ignore
    (check_candidate ~label:"v3 accumulate" ~circuit:"accumulate_range"
       ~ir_major:3 ~ir_minor:0 ~transcript_ops:[ "impact" ] ir);
  ignore
    (check_candidate ~label:"v3 batch" ~circuit:"batch_accumulate"
       ~ir_major:3 ~ir_minor:0 ~transcript_ops:[ "impact" ] ir)

(* 3. Binary ZKIR serialization accepts both the scalar and the map entry
   points on all three ZKIR lines. Zkir_binary_emit.serialize_json_text is
   the JSON->bzkir serializer (the `emit_bzkir` binary path); it must accept
   every candidate the readiness checks above approve. *)
let test_binary_serialization _ =
  let ir = lower_program () in
  let module B = Cabol_midnight.Zkir_binary_emit in
  List.iter
    (fun (ir_major, ir_minor) ->
      let files, _text = cached_candidates ~ir_major ~ir_minor ir in
      List.iter
        (fun circuit ->
          let (_circuit, _path, content) =
            match
              List.find_opt
                (fun (name, _path, _content) -> String.equal name circuit)
                files
            with
            | Some row -> row
            | None ->
                assert_failure
                  (Printf.sprintf "missing v%d.%d %s candidate" ir_major
                     ir_minor circuit)
          in
          match B.serialize_json_text content with
          | Ok _ -> ()
          | Error err ->
              assert_failure
                (Printf.sprintf "v%d.%d %s binary serialization failed: %s"
                   ir_major ir_minor circuit
                   (B.error_to_string err)))
        [ "accumulate_range"; "batch_accumulate" ])
    [ (2, 0); (2, 1); (3, 0) ]

(* 4. Execution IR: both circuits are available with the unrolled loop guard
   branches and the ledger write steps. *)
let exec_circuits () =
  let rendered = Lazy.force cached_exec_text in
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
  (rendered, json)

let test_exec_render _ =
  let rendered, json = exec_circuits () in
  let row name =
    find_circuit name (json_list (json_field "circuits" json))
  in
  let accumulate = row "accumulate_range" in
  assert_equal ~msg:"accumulate_range circuit is available" (`String "ready")
    (json_field "status" accumulate);
  let body = Yojson.Safe.to_string (json_field "body" accumulate) in
  assert_contains "exec body keeps the unrolled loop guard branches"
    "PERFORM-UNROLL-LIMIT" body;
  assert_contains "exec body carries the ledger write step" "query-write" body;
  assert_contains "exec body writes the accumulated total cell"
    "accumulated_total" rendered;
  assert_contains "exec body writes the iteration count cell"
    "iteration_count" rendered;
  let batch = row "batch_accumulate" in
  assert_equal ~msg:"batch_accumulate circuit is available" (`String "ready")
    (json_field "status" batch);
  let batch_body = Yojson.Safe.to_string (json_field "body" batch) in
  assert_contains "batch body writes the scalar total cell" "query-write"
    batch_body;
  assert_contains "batch body writes the balances map cells" "query-map-insert"
    batch_body;
  (* Both generation inserts resolve to the same ledger map cell: the exec
     cells declare exactly one `balances` map cell, and both
     query-map-insert steps target that cell index. *)
  let cells = json_list (json_field "cells" json) in
  let balances_indexes =
    List.filter_map
      (fun cell ->
        match json_field "compactName" cell with
        | `String "balances" -> (
            match json_field "index" cell with
            | `Int index -> Some index
            | _ -> None)
        | _ -> None)
      cells
  in
  let balances_index =
    match balances_indexes with
    | [ index ] -> index
    | _ ->
        assert_failure
          "exec cells must declare exactly one balances map cell"
  in
  let batch_steps = json_list (json_field "body" batch) in
  let insert_cells =
    List.filter_map
      (fun step ->
        match json_field "step" step with
        | `String "query-map-insert" -> (
            match json_field "cell" step with
            | `Int index -> Some index
            | _ -> None)
        | _ -> None)
      batch_steps
  in
  assert_equal ~msg:"batch body carries one insert per disclosed key"
    [ balances_index; balances_index ]
    insert_cells

(* 4b. The same exec content is what Backend writes to
   contract.midnight-exec.json. *)
let make_temp_dir prefix =
  let base = Filename.get_temp_dir_name () in
  let rec loop attempts =
    let path =
      Filename.concat base
        (Printf.sprintf "%s_%d_%d" prefix (Unix.getpid ()) attempts)
    in
    try
      Unix.mkdir path 0o755;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> loop (attempts + 1)
  in
  loop 0

(* One backend compile of the main contract shared by the artifact-shape
   test below and the batch proof-output test: a full compile costs ~70s
   even with memoized stage renders, so compiling twice would blow the
   suite budget. The lazy keeps each test independently runnable in
   isolation. *)
let shared_main_backend_compile =
  lazy
    (let program = load_program () in
     let dir = make_temp_dir "cabol_ledger_loop_main" in
     let result =
       Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
         (* FLIP 2026-10-02 (midnight-flip-default-direct): managed route
            pinned — the default official-direct gate chain needs a live
            toolchain and reports the same availability diagnostics even for
            the proven bulletin-board reference. *)
         ~backend_mode:Cabol_midnight.Backend.Compact_managed_zkir
         ~output_dir:dir program
     in
     assert_bool "shared main backend result should not have errors"
       (not (Cabol_midnight.Backend.has_errors result));
     let contract =
       Yojson.Safe.from_file
         (Filename.concat dir "contract.proof-artifacts.json")
       |> json_field "officialDirectProofRunner"
       |> (fun runner -> json_field "proofRunnerOutputContract" runner)
     in
     (dir, contract))

let test_backend_writes_exec_artifact _ =
  let dir, _contract = Lazy.force shared_main_backend_compile in
  let exec_path = Filename.concat dir "contract.midnight-exec.json" in
  assert_bool "backend writes contract.midnight-exec.json"
    (Sys.file_exists exec_path);
  let rendered = read_file exec_path in
  assert_contains "midnight-exec.json keeps the guard branches"
    "PERFORM-UNROLL-LIMIT" rendered;
  assert_contains "midnight-exec.json keeps the ledger write step" "query-write"
    rendered

(* 5. The map loop family: straight-line disclosed inserts after the loop
   computation keep both keys on distinct ledger cells. The draft
   value-versioning marker shows both inserts mint per-generation
   balances@v1/balances@v2 wires on top of the base balances row. *)
let test_map_inserts _ =
  let ir = lower_program () in
  (* Readiness and transcript legs for this circuit are already asserted per
     version by the IrSource tests above; this test covers the draft and
     exec seams only. Draft seam: per-generation output wires for the two
     straight-line inserts, with no versioning blockers. *)
  let draft =
    Yojson.Safe.from_string (Cabol_midnight.Direct_zkir_draft.render ir)
  in
  let draft_batch =
    find_circuit "batch_accumulate" (json_list (json_field "circuits" draft))
  in
  let marker = json_field "valueVersioning" draft_batch in
  let versioned =
    json_list (json_field "versioned" marker)
    |> List.map (fun entry ->
           (json_string (json_field "name" entry), json_int (json_field "versions" entry)))
  in
  assert_bool "balances is versioned with two generations"
    (List.mem ("balances", 2) versioned);
  assert_equal ~msg:"map handle has no versioning blockers" []
    (json_list (json_field "blocked" marker));
  let value_names =
    json_list (json_field "wireTable" draft_batch)
    |> List.filter_map (fun wire ->
           match json_field "sourceKind" wire with
           | `String "value" -> (
               match json_field "valueName" wire with
               | `String name -> Some name
               | _ -> None)
           | _ -> None)
  in
  List.iter
    (fun want ->
      assert_bool
        (Printf.sprintf "draft carries generation wire %s" want)
        (List.mem want value_names))
    [ "balances"; "balances@v1"; "balances@v2" ];
  let rendered = Lazy.force cached_exec_text in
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
  assert_contains "exec cells name the iteration count cell" "iteration_count"
    cells;
  assert_contains "exec cells name the balances map cell" "balances" cells

(* 6. Value-level execution through the lowered IR and the production executor.

   Seam A (reference walker): the strongest inspectable seam is the
   production lowered IR itself: [Midnight_ir.lower_program] produces the straight-line
   guarded statement list (512 unrolled iterations with runtime
   __perform_active_N guards plus the PERFORM-ZERO-STEP and
   PERFORM-UNROLL-LIMIT rejects) that Compact_gen, Exec_ir_emit, and
   Direct_zkir_emit all consume. run_circuit walks that exact statement list
   with concrete linkage inputs, evaluating the on-chain (.compact)
   expressions, tracking scalar cells, map cells, and guard rejections.

   Sensitivity: the walker reads the actual Assign targets and guard
   expressions, so a wrong accumulator generation, a wrong ledger cell, or
   an ineffective termination guard changes the computed values or the
   rejection and fails the test.

   Seam B (production executor): the emitted exec-IR is bundled by the
   production packager ([Midnight_js_package.assemble_index_js], the same
   entry point [Backend.compile_to_directory] uses for contract/index.js)
   together with the full cabol-compact-executor (descriptors, runner, and
   Contract with ledger scalar getters and map accessors) and executed
   under the installed @midnight-ntwrk/compact-runtime. The bundle is
   piped to `node --input-type=module -` (no temporary files, so this also
   runs in read-only sandboxes) and a JS driver reports scalar/map state
   as JSON. Every scenario below asserts seam A and seam B agree with each
   other and with the independent COBOL-semantics reference; the guard
   shapes are asserted present in the compact, exec-IR, and ZKIR emissions
   by the tests above. Emission errors that leave the lowered IR intact but
   break the emitted guards, wire generations, or ledger operations fail
   the production leg. *)
type exec_value = VInt of int | VBool of bool | VBytes of string

exception Executed_reject of string

type compact_token =
  | TInt of int
  | TIdent of string
  | TTrue
  | TFalse
  | TAs
  | TOp of string
  | TQuest
  | TColon
  | TLParen
  | TRParen
  | TEnd

let tokenize_compact text =
  let len = String.length text in
  let is_digit c = '0' <= c && c <= '9' in
  let is_start c =
    (('a' <= c) && (c <= 'z')) || (('A' <= c) && (c <= 'Z')) || c = '_'
  in
  let is_continue c = is_start c || is_digit c in
  let rec loop pos acc =
    if pos >= len then List.rev (TEnd :: acc)
    else
      let c = text.[pos] in
      if c = ' ' || c = '\t' || c = '\n' || c = '\r' then loop (pos + 1) acc
      else if is_digit c then
        let stop = ref pos in
        while !stop < len && is_digit text.[!stop] do
          incr stop
        done;
        loop !stop
          (TInt (int_of_string (String.sub text pos (!stop - pos))) :: acc)
      else if is_start c then
        let stop = ref pos in
        while !stop < len && is_continue text.[!stop] do
          incr stop
        done;
        let word = String.sub text pos (!stop - pos) in
        let token =
          if String.equal word "true" then TTrue
          else if String.equal word "false" then TFalse
          else if String.equal word "as" then TAs
          else TIdent word
        in
        loop !stop (token :: acc)
      else
        let two = if pos + 1 < len then String.sub text pos 2 else "" in
        if
          String.equal two "==" || String.equal two "!="
          || String.equal two ">=" || String.equal two "<="
          || String.equal two "&&" || String.equal two "||"
        then loop (pos + 2) (TOp two :: acc)
        else
          let single =
            match c with
            | '?' -> Some TQuest
            | ':' -> Some TColon
            | '(' -> Some TLParen
            | ')' -> Some TRParen
            | '>' | '<' | '+' | '-' | '*' | '/' | '!' ->
                Some (TOp (String.make 1 c))
            | _ ->
                assert_failure
                  (Printf.sprintf "walker: unexpected compact char %C in %S" c
                     text)
          in
          (match single with
          | Some token -> loop (pos + 1) (token :: acc)
          | None -> assert_failure "walker: unreachable")
  in
  let tokens = loop 0 [] in
  let pos = ref tokens in
  let peek () = match !pos with [] -> TEnd | token :: _ -> token in
  let next () =
    match !pos with
    | [] -> TEnd
    | token :: rest ->
        pos := rest;
        token
  in
  (peek, next)

type compact_expr =
  | EInt of int
  | EBool of bool
  | EVar of string
  | ENot of compact_expr
  | ENeg of compact_expr
  | EBin of string * compact_expr * compact_expr
  | EITE of compact_expr * compact_expr * compact_expr

let parse_compact text =
  let peek, next = tokenize_compact text in
  let rec parse_ternary () =
    let condition = parse_or () in
    (match peek () with
    | TQuest ->
        ignore (next ());
        let consequence = parse_ternary () in
        (match next () with
        | TColon -> EITE (condition, consequence, parse_ternary ())
        | _ -> assert_failure ("walker: expected ':' in " ^ text))
    | _ -> condition)
  and parse_or () =
    let left = ref (parse_and ()) in
    while match peek () with TOp "||" -> true | _ -> false do
      ignore (next ());
      left := EBin ("||", !left, parse_and ())
    done;
    !left
  and parse_and () =
    let left = ref (parse_eq ()) in
    while match peek () with TOp "&&" -> true | _ -> false do
      ignore (next ());
      left := EBin ("&&", !left, parse_eq ())
    done;
    !left
  and parse_eq () =
    let left = ref (parse_rel ()) in
    (match peek () with
    | TOp (("==" | "!=") as op) ->
        ignore (next ());
        left := EBin (op, !left, parse_rel ())
    | _ -> ());
    !left
  and parse_rel () =
    let left = ref (parse_add ()) in
    (match peek () with
    | TOp ((">" | "<" | ">=" | "<=") as op) ->
        ignore (next ());
        left := EBin (op, !left, parse_add ())
    | _ -> ());
    !left
  and parse_add () =
    let left = ref (parse_mul ()) in
    let continue = ref true in
    while !continue do
      (match peek () with
      | TOp (("+" | "-") as op) ->
          ignore (next ());
          left := EBin (op, !left, parse_mul ())
      | _ -> continue := false)
    done;
    !left
  and parse_mul () =
    let left = ref (parse_unary ()) in
    let continue = ref true in
    while !continue do
      (match peek () with
      | TOp (("*" | "/") as op) ->
          ignore (next ());
          left := EBin (op, !left, parse_unary ())
      | _ -> continue := false)
    done;
    !left
  and parse_unary () =
    match peek () with
    | TOp "!" ->
        ignore (next ());
        ENot (parse_unary ())
    | TOp "-" ->
        ignore (next ());
        ENeg (parse_unary ())
    | _ -> parse_postfix ()
  and parse_postfix () =
    let base = parse_primary () in
    (match peek () with
    | TAs ->
        ignore (next ());
        (* Skip the cast target type, e.g. Uint<64>: an identifier with an
           optional balanced <...> suffix. *)
        (match next () with
        | TIdent _ -> ()
        | token ->
            assert_failure
              (Printf.sprintf "walker: expected cast type in %S (got %s)" text
                 (match token with
                 | TOp op -> op
                 | _ -> "other")));
        (match peek () with
        | TOp "<" ->
            ignore (next ());
            let depth = ref 1 in
            while !depth > 0 do
              (match next () with
              | TOp "<" -> incr depth
              | TOp ">" -> decr depth
              | TEnd ->
                  assert_failure ("walker: unbalanced cast type in " ^ text)
              | _ -> ())
            done
        | _ -> ());
        base
    | _ -> base)
  and parse_primary () =
    match next () with
    | TInt n -> EInt n
    | TTrue -> EBool true
    | TFalse -> EBool false
    | TIdent name -> EVar name
    | TLParen -> (
        let inner = parse_ternary () in
        match next () with
        | TRParen -> inner
        | _ -> assert_failure ("walker: expected ')' in " ^ text))
    | _ -> assert_failure ("walker: unexpected token in " ^ text)
  in
  let parsed = parse_ternary () in
  (match peek () with
  | TEnd -> parsed
  | _ -> assert_failure ("walker: trailing tokens in " ^ text))

let eval_compact env text =
  let rec eval = function
    | EInt n -> VInt n
    | EBool flag -> VBool flag
    | EVar name -> (
        match Hashtbl.find_opt env name with
        | Some value -> value
        | None ->
            assert_failure
              ("walker: unbound compact identifier " ^ name ^ " in " ^ text))
    | ENot inner -> (
        match eval inner with
        | VBool flag -> VBool (not flag)
        | _ -> assert_failure ("walker: '!' needs a boolean in " ^ text))
    | ENeg inner -> (
        match eval inner with
        | VInt n -> VInt (-n)
        | _ -> assert_failure ("walker: unary '-' needs an integer in " ^ text)
        )
    | EBin (op, left, right) -> (
        match (op, eval left, eval right) with
        | ("+", VInt a, VInt b) -> VInt (a + b)
        | ("-", VInt a, VInt b) -> VInt (a - b)
        | ("*", VInt a, VInt b) -> VInt (a * b)
        | ("/", VInt a, VInt b) ->
            if b = 0 then assert_failure ("walker: division by zero in " ^ text)
            else VInt (a / b)
        | (">", VInt a, VInt b) -> VBool (a > b)
        | ("<", VInt a, VInt b) -> VBool (a < b)
        | (">=", VInt a, VInt b) -> VBool (a >= b)
        | ("<=", VInt a, VInt b) -> VBool (a <= b)
        | ("==", VInt a, VInt b) -> VBool (a = b)
        | ("==", VBool a, VBool b) -> VBool (a = b)
        | ("==", VBytes a, VBytes b) -> VBool (String.equal a b)
        | ("!=", VInt a, VInt b) -> VBool (a <> b)
        | ("!=", VBool a, VBool b) -> VBool (a <> b)
        | ("!=", VBytes a, VBytes b) -> VBool (not (String.equal a b))
        | ("&&", VBool a, VBool b) -> VBool (a && b)
        | ("||", VBool a, VBool b) -> VBool (a || b)
        | _ ->
            assert_failure
              (Printf.sprintf "walker: operator %s misapplied in %S" op text))
    | EITE (condition, consequence, alternative) -> (
        match eval condition with
        | VBool true -> eval consequence
        | VBool false -> eval alternative
        | _ -> assert_failure ("walker: ternary needs a boolean in " ^ text))
  in
  eval (parse_compact text)

type exec_outcome = Completed | Rejected of string

type exec_result = {
  scalars : (string * exec_value) list;
  maps : (string * (string * exec_value) list) list;
  ledger_writes : int;
  outcome : exec_outcome;
}

let run_circuit ir ~circuit ~ints ~bytes =
  let module M = Cabol_midnight.Midnight_ir in
  let target =
    find_circuit_by_name ir.M.circuits circuit
  in
  let env = Hashtbl.create 4096 in
  let ledger_of name =
    match
      List.find_opt
        (fun (decl : M.declaration) ->
          String.equal decl.M.compact_name name)
        ir.M.declarations
    with
    | Some decl -> decl.M.storage = M.Ledger
    | None -> false
  in
  let is_map name =
    match
      List.find_opt
        (fun (decl : M.declaration) ->
          String.equal decl.M.compact_name name)
        ir.M.declarations
    with
    | Some decl -> Option.is_some decl.M.map_of
    | None -> false
  in
  (* Seed every scalar declaration to zero; linkage inputs must be supplied
     by the caller (reading an unsupplied linkage input fails loudly rather
     than silently defaulting). Synthetic loop temporaries start at zero;
     they are assigned before use in the straight-line unrolling. *)
  List.iter
    (fun (decl : M.declaration) ->
      if Option.is_none decl.M.map_of then
        Hashtbl.replace env decl.M.compact_name (VInt 0))
    ir.M.declarations;
  List.iter
    (fun (synthetic : M.synthetic_value) ->
      Hashtbl.replace env synthetic.M.synthetic_compact_name (VInt 0))
    ir.M.synthetic_values;
  List.iter
    (fun (decl : M.declaration) ->
      if
        decl.M.storage = M.Linkage
        && Option.is_none decl.M.map_of
        && not (List.mem_assoc decl.M.compact_name ints)
        && not (List.mem_assoc decl.M.compact_name bytes)
      then
        (* Mark unsupplied linkage inputs so the evaluator fails loudly on
           read instead of silently using the zero seed. *)
        Hashtbl.remove env decl.M.compact_name)
    ir.M.declarations;
  List.iter
    (fun (name, value) -> Hashtbl.replace env name (VInt value))
    ints;
  List.iter
    (fun (name, value) -> Hashtbl.replace env name (VBytes value))
    bytes;
  let maps = Hashtbl.create 8 in
  let ledger_writes = ref 0 in
  let rec walk statements =
    match statements with
    | [] -> Completed
    | statement :: rest -> (
        match statement with
        | M.Assign { target; source; disclosure; _ } ->
            if is_map target.M.compact then
              assert_failure
                ("walker: unexpected scalar assign to map cell "
                ^ target.M.compact);
            let value = eval_compact env source.M.compact in
            Hashtbl.replace env target.M.compact value;
            if disclosure && ledger_of target.M.compact then
              incr ledger_writes;
            walk rest
        | M.MapInsert { map_name; key; value; operation; disclosure = _; _ } ->
            (match operation with
            | M.Map_insert -> ()
            | _ ->
                assert_failure
                  ("walker: only Map_insert is covered (got "
                  ^ M.map_write_operation_to_string operation
                  ^ " on " ^ map_name ^ ")"));
            let key_value = eval_compact env key.M.compact in
            let key_hex =
              match key_value with
              | VBytes hex -> hex
              | _ ->
                  assert_failure
                    ("walker: map key must be bytes on " ^ map_name)
            in
            let cell_value = eval_compact env value.M.compact in
            let cells =
              match Hashtbl.find_opt maps map_name with
              | Some cells -> cells
              | None ->
                  let cells = Hashtbl.create 8 in
                  Hashtbl.replace maps map_name cells;
                  cells
            in
            (* Last disclosed write wins, matching ledger cell semantics. *)
            Hashtbl.replace cells key_hex cell_value;
            walk rest
        | M.If { condition; then_body; else_body; _ } -> (
            match eval_compact env condition.M.compact with
            | VBool true ->
                walk (then_body @ rest)
            | VBool false ->
                walk (else_body @ rest)
            | _ -> assert_failure "walker: If needs a boolean condition")
        | M.Reject { code; _ } -> raise (Executed_reject code)
        | M.ExitCircuit _ -> Completed
        | M.Return _ -> Completed
        | M.HostCall { target; _ } ->
            assert_failure ("walker: unexpected host call " ^ target)
        | M.Display _ -> assert_failure "walker: unexpected display")
  in
  let outcome =
    try walk target.M.body
    with Executed_reject code -> Rejected code
  in
  let scalars =
    List.filter_map
      (fun (decl : M.declaration) ->
        if decl.M.storage = M.Ledger && Option.is_none decl.M.map_of then
          match Hashtbl.find_opt env decl.M.compact_name with
          | Some value -> Some (decl.M.compact_name, value)
          | None ->
              assert_failure
                ("walker: ledger cell never bound: " ^ decl.M.compact_name)
        else None)
      ir.M.declarations
  in
  let maps =
    List.filter_map
      (fun (decl : M.declaration) ->
        if Option.is_some decl.M.map_of then
          let cells =
            match Hashtbl.find_opt maps decl.M.compact_name with
            | Some cells -> cells
            | None -> Hashtbl.create 0
          in
          let entries =
            Hashtbl.fold (fun key value acc -> (key, value) :: acc) cells []
            |> List.sort (fun (a, _) (b, _) -> String.compare a b)
          in
          Some (decl.M.compact_name, entries)
        else None)
      ir.M.declarations
  in
  { scalars; maps; ledger_writes = !ledger_writes; outcome }

(* Independent COBOL-semantics reference: test-before PERFORM VARYING ...
   UNTIL idx > stop with the same 512 unroll cap the compiler enforces.
   run_circuit (which executes the lowered guard structure) must agree with
   this reference on every scenario below. *)
type expectation =
  | Converged of int * int
  | Expect_zero_step
  | Expect_unroll_limit

let reference ~start ~step ~stop =
  if step = 0 then Expect_zero_step
  else
    let rec loop idx total count =
      if idx > stop then Converged (total, count)
      else if count >= 512 then Expect_unroll_limit
      else loop (idx + step) (total + idx) (count + 1)
    in
    loop start 0 0

let scalar_int label scalars name =
  match List.assoc_opt name scalars with
  | Some (VInt n) -> n
  | Some _ -> assert_failure (label ^ ": ledger cell " ^ name ^ " is not an integer")
  | None -> assert_failure (label ^ ": missing ledger cell " ^ name)

(* The lowering under test must carry both runtime guards; the walker
   executes them, and the emission tests above assert them in every
   artifact. *)
let assert_guards_present label ir circuit =
  let body =
    (find_circuit_by_name ir.Cabol_midnight.Midnight_ir.circuits circuit)
      .Cabol_midnight.Midnight_ir.body
  in
  (* The zero-step guard is nested inside the leading step check If, while
     the unroll-limit guard sits at the top level; scan recursively so the
     precondition covers the exact guarded list the walker executes. *)
  let rec has_reject code statements =
    List.exists
      (function
        | Cabol_midnight.Midnight_ir.Reject { code = actual; _ } ->
            String.equal actual code
        | Cabol_midnight.Midnight_ir.If { then_body; else_body; _ } ->
            has_reject code then_body || has_reject code else_body
        | _ -> false)
      statements
  in
  let has_reject code = has_reject code body in
  assert_bool (label ^ " lowering carries the zero-step guard")
    (has_reject "PERFORM-ZERO-STEP");
  assert_bool (label ^ " lowering carries the unroll-limit guard")
    (has_reject "PERFORM-UNROLL-LIMIT")

let key_a_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let key_b_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e20"

(* Seam B driver: execute the EMITTED exec-IR through the production
   bundler ([Midnight_js_package.assemble_index_js]) and the installed
   @midnight-ntwrk/compact-runtime. The assembled ES module is piped to
   `node --input-type=module -` with CABOL_NODE_MODULES pointing at the
   located node_modules: no temporary files are written, so this runs even
   in read-only reviewer sandboxes. *)
let node_available () =
  Sys.command "command -v node >/dev/null 2>&1" = 0

let node_modules_dir () =
  let cwd = Sys.getcwd () in
  let candidates =
    [
      Filename.concat cwd "build/midnight-direct/executor/node_modules";
      Filename.concat cwd "../../build/midnight-direct/executor/node_modules";
      Filename.concat cwd "../../../build/midnight-direct/executor/node_modules";
      "/Users/angerman/Projects/zw3rk/cabol/build/midnight-devnet-spike/dapp/node_modules";
    ]
  in
  match
    List.find_opt
      (fun dir ->
        Sys.file_exists (Filename.concat dir "@midnight-ntwrk/compact-runtime"))
      candidates
  with
  | Some dir -> dir
  | None ->
      skip_if true
        "compact-runtime node_modules are not available (checked \
         build/midnight-direct/executor/node_modules, the _build alias, \
         and the devnet-spike dapp)";
      assert_failure "unreachable: skip_if always raises"

let string_replace_all ~needle ~replacement haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  if needle_length = 0 then haystack
  else
    let buffer = Buffer.create haystack_length in
    let rec loop index =
      if index > haystack_length - needle_length then (
        Buffer.add_substring buffer haystack index (haystack_length - index);
        Buffer.contents buffer)
      else if String.sub haystack index needle_length = needle then (
        Buffer.add_string buffer replacement;
        loop (index + needle_length))
      else (
        Buffer.add_char buffer haystack.[index];
        loop (index + 1))
    in
    loop 0

(* The production bundler output with its bare-package import rebound to
   the located node_modules and its footer re-exports flattened to consts
   so the appended driver can use Contract/ledger/EXEC_IR directly. *)
let patched_production_bundle ~contract_name ~exec_ir_text =
  let bundle =
    Cabol_midnight.Midnight_js_package.assemble_index_js ~contract_name
      ~exec_ir_json:exec_ir_text
      ~exec_ir_digest:(Cabol_common.Sha256.hex_string exec_ir_text)
      ~pure_circuits:[] ~provable_circuits:[]
  in
  assert_contains "assembled bundle imports the compact runtime"
    "@midnight-ntwrk/compact-runtime" bundle;
  assert_contains "assembled bundle exports the Contract surface"
    "export const Contract" bundle;
  bundle
  |> string_replace_all
       ~needle:"import * as RT from '@midnight-ntwrk/compact-runtime';"
       ~replacement:
         "import { createRequire } from 'node:module';\n\
          const RT = \
          createRequire(process.env.CABOL_NODE_MODULES + \
          '/noop.js')('@midnight-ntwrk/compact-runtime');"
  |> string_replace_all ~needle:"export const " ~replacement:"const "

let read_all_channels ic =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer ic 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run_production_bundle ~node_modules source =
  skip_if (not (node_available ())) "node is not available";
  let prefix = "CABOL_NODE_MODULES=" in
  let without_override entry =
    String.length entry < String.length prefix
    || not
         (String.equal
            (String.sub entry 0 (String.length prefix))
            prefix)
  in
  let env =
    Array.append
      (Array.of_list
         (List.filter without_override
            (Array.to_list (Unix.environment ()))))
      [| prefix ^ node_modules |]
  in
  let stdout_c, stdin_c, stderr_c =
    Unix.open_process_full "node --input-type=module -" env
  in
  output_string stdin_c source;
  flush stdin_c;
  close_out stdin_c;
  let output = read_all_channels stdout_c in
  let errors = read_all_channels stderr_c in
  let status = Unix.close_process_full (stdout_c, stdin_c, stderr_c) in
  (match status with
  | Unix.WEXITED 0 -> ()
  | _ ->
      assert_failure
        (Printf.sprintf "production node executor failed (%s): %s"
           (match status with
           | Unix.WEXITED n -> Printf.sprintf "exit %d" n
           | Unix.WSIGNALED n -> Printf.sprintf "signal %d" n
           | Unix.WSTOPPED n -> Printf.sprintf "stopped %d" n)
           (String.sub errors 0 (min 2000 (String.length errors)))));
  (try Yojson.Safe.from_string output
   with Yojson.Json_error message ->
     assert_failure
       (Printf.sprintf "production executor returned non-JSON (%s): %s" message
          (String.sub output 0 (min 500 (String.length output)))))

(* Shared JS prelude: per-call Contract instantiation over a fresh ledger,
   descriptor-directed argument coercion (bytes hex vs uint decimal), and
   scalar/map readers over the production ledger() surface. Scenario
   triples below are in USING order (start, step, limit). *)
let production_driver_prelude =
  Printf.sprintf
    {|
const COIN = new Uint8Array(32).fill(7);
const HEX_A = '%s';
const HEX_B = '%s';
const hexToBytes = (hex) => new Uint8Array(Buffer.from(hex, 'hex'));
const str = (v) => typeof v === 'bigint' ? v.toString() : v;
const descById = new Map(EXEC_IR.descriptors.map((d) => [d.id, d]));
function coerce(pi, spec) {
  const def = descById.get(pi.descriptor);
  if (def && def.kind === 'bytes') return hexToBytes(spec);
  return BigInt(spec);
}
function freshCall(circuitName, specs) {
  const inst = new Contract({});
  const initOut = inst.initialState({
    initialPrivateState: { secretKey: 'cabol-ledger-loop' },
    initialZswapLocalState: { coinPublicKey: COIN },
  });
  const ctx = RT.createCircuitContext(
    RT.dummyContractAddress(), COIN, initOut.currentContractState.data,
    { secretKey: 'cabol-ledger-loop' });
  const circuit = EXEC_IR.circuits.find((c) => c.compactName === circuitName);
  const pis = [...(circuit.publicInputs ?? [])].sort((a, b) => a.order - b.order);
  if (pis.length !== specs.length) throw new Error('arity: ' + circuitName);
  const args = pis.map((pi, i) => coerce(pi, specs[i]));
  return inst.circuits[circuitName](ctx, ...args);
}
function scalarsOf(out) {
  const L = ledger(out.context.currentQueryContext.state);
  return { total: str(L.accumulated_total), count: str(L.iteration_count) };
}
function balancesOf(out) {
  const L = ledger(out.context.currentQueryContext.state);
  const b = L.balances;
  const entries = [...b].map(([k, v]) => [Buffer.from(k).toString('hex'), str(v)]).sort();
  return { size: str(b.size()), memberA: b.member(hexToBytes(HEX_A)), memberB: b.member(hexToBytes(HEX_B)), entries };
}
const payload = {};
function record(name, fn) {
  try { payload[name] = Object.assign({ ok: true }, fn()); }
  catch (e) { payload[name] = { ok: false, error: '' + (e && e.name) + ': ' + (e && e.message) }; }
}
|}
    key_a_hex key_b_hex

let production_main_driver =
  production_driver_prelude
  ^ {|
record('s1', () => scalarsOf(freshCall('accumulate_range', ['1', '1', '3'])));
record('s2', () => scalarsOf(freshCall('accumulate_range', ['5', '1', '4'])));
record('s3', () => scalarsOf(freshCall('accumulate_range', ['1', '0', '4'])));
record('s4', () => scalarsOf(freshCall('accumulate_range', ['0', '1', '600'])));
record('s5', () => { const out = freshCall('batch_accumulate', ['1', '1', '3', HEX_A, HEX_B]); return Object.assign(scalarsOf(out), balancesOf(out)); });
process.stdout.write(JSON.stringify(payload) + '\n');
|}

let production_static_driver =
  production_driver_prelude
  ^ {|
record('s6', () => { const out = freshCall('run', [HEX_A]); return balancesOf(out); });
process.stdout.write(JSON.stringify(payload) + '\n');
|}

(* One node invocation per contract: every scenario for that exec-IR runs
   in a single process and the parsed payload is shared by the tests. *)
let production_main_payload : Yojson.Safe.t Lazy.t =
  lazy
    (let exec_text = Lazy.force cached_exec_text in
     let ir = Lazy.force cached_ir in
     let source =
       patched_production_bundle
         ~contract_name:ir.Cabol_midnight.Midnight_ir.contract_name
         ~exec_ir_text:exec_text
       ^ "\n" ^ production_main_driver
     in
     run_production_bundle ~node_modules:(node_modules_dir ()) source)

let production_static_payload ~ir ~contract_name ~driver =
  let source =
    patched_production_bundle ~contract_name
      ~exec_ir_text:(Cabol_midnight.Exec_ir_emit.render ir)
    ^ "\n" ^ driver
  in
  run_production_bundle ~node_modules:(node_modules_dir ()) source

let cached_static_production : (string, Yojson.Safe.t) Hashtbl.t =
  Hashtbl.create 2

let production_static_result ~ir ~contract_name =
  match Hashtbl.find_opt cached_static_production contract_name with
  | Some payload -> payload
  | None ->
      let payload =
        production_static_payload ~ir ~contract_name
          ~driver:production_static_driver
      in
      Hashtbl.replace cached_static_production contract_name payload;
      payload

let production_scenario payload name =
  match payload with
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some scenario -> scenario
      | None -> assert_failure ("production executor has no scenario " ^ name))
  | _ -> assert_failure "production executor payload is not an object"

let assert_production_scalars ~label scenario ~total ~count =
  assert_equal ~msg:(label ^ " production executor reports ok") (`Bool true)
    (json_field "ok" scenario);
  assert_equal ~msg:(label ^ " production total is " ^ total) (`String total)
    (json_field "total" scenario);
  assert_equal ~msg:(label ^ " production count is " ^ count) (`String count)
    (json_field "count" scenario)

let assert_production_rejected ~label scenario ~code =
  assert_equal ~msg:(label ^ " production executor reports failure")
    (`Bool false) (json_field "ok" scenario);
  let err_text = json_string (json_field "error" scenario) in
  assert_contains (label ^ " production executor throws CompactError")
    "CompactError" err_text;
  assert_contains (label ^ " production executor rejects") code err_text

let assert_production_balances ~label scenario ~size ~member_a ~member_b ~entries =
  assert_equal ~msg:(label ^ " production balances size is " ^ size)
    (`String size) (json_field "size" scenario);
  assert_equal ~msg:(label ^ " production member(keyA)") (`Bool member_a)
    (json_field "memberA" scenario);
  assert_equal ~msg:(label ^ " production member(keyB)") (`Bool member_b)
    (json_field "memberB" scenario);
  let got =
    json_list (json_field "entries" scenario)
    |> List.map (function
           | `List [ `String key; `String value ] -> (key, value)
           | _ ->
               assert_failure
                 (label ^ " production entries must be [keyHex, value] pairs"))
    |> List.sort compare
  in
  assert_equal ~msg:(label ^ " production balances entries match")
    (List.sort compare entries)
    got

(* 6a. Normal accumulation: START=1, STEP=1, STOP=3 runs IDX=1,2,3 for
   total_sum = 6 and iteration_count = 3. (The UNTIL is test-before
   `IDX > LIMIT-VALUE`, so a stop of 3 is the inclusive bound yielding
   three iterations.) *)
let test_value_normal_accumulation _ =
  let ir = lower_program () in
  assert_guards_present "accumulate_range" ir "accumulate_range";
  (match reference ~start:1 ~step:1 ~stop:3 with
  | Converged (6, 3) -> ()
  | _ -> assert_failure "reference must converge to (6, 3)");
  let result =
    run_circuit ir ~circuit:"accumulate_range"
      ~ints:[ ("start_value", 1); ("step_value", 1); ("limit_value", 3) ]
      ~bytes:[]
  in
  (match result.outcome with
  | Completed -> ()
  | Rejected code ->
      assert_failure ("normal accumulation unexpectedly rejected: " ^ code));
  assert_equal ~msg:"total_sum = 6" 6
    (scalar_int "normal accumulation" result.scalars "accumulated_total");
  assert_equal ~msg:"iteration_count = 3" 3
    (scalar_int "normal accumulation" result.scalars "iteration_count");
  assert_equal ~msg:"both scalar ledger cells are disclosed exactly once" 2
    result.ledger_writes;
  (* Seam B: the emitted exec-IR through the production executor agrees. *)
  assert_production_scalars ~label:"normal accumulation"
    (production_scenario (Lazy.force production_main_payload) "s1")
    ~total:"6" ~count:"3"

(* 6b. Initially satisfied UNTIL: START=5 > STOP=4, so the test-before
   `IDX > LIMIT-VALUE` holds on entry and the body never executes:
   0 iterations, total_sum = 0, iteration_count = 0. (START = STOP would
   execute once, since 5 > 5 is false on entry.) *)
let test_value_initially_satisfied _ =
  let ir = lower_program () in
  assert_guards_present "accumulate_range" ir "accumulate_range";
  (match reference ~start:5 ~step:1 ~stop:4 with
  | Converged (0, 0) -> ()
  | _ -> assert_failure "reference must converge to (0, 0)");
  let result =
    run_circuit ir ~circuit:"accumulate_range"
      ~ints:[ ("start_value", 5); ("step_value", 1); ("limit_value", 4) ]
      ~bytes:[]
  in
  (match result.outcome with
  | Completed -> ()
  | Rejected code ->
      assert_failure ("initially-satisfied loop unexpectedly rejected: " ^ code));
  assert_equal ~msg:"total_sum = 0" 0
    (scalar_int "initially satisfied" result.scalars "accumulated_total");
  assert_equal ~msg:"iteration_count = 0" 0
    (scalar_int "initially satisfied" result.scalars "iteration_count");
  assert_equal ~msg:"both scalar ledger cells are still disclosed" 2
    result.ledger_writes;
  (* Seam B: the emitted exec-IR through the production executor agrees. *)
  assert_production_scalars ~label:"initially satisfied"
    (production_scenario (Lazy.force production_main_payload) "s2")
    ~total:"0" ~count:"0"

(* 6c. Zero-step rejection: STEP=0 with START < STOP would never advance
   the index, so the production lowering rejects up front with
   PERFORM-ZERO-STEP (the work-order's PERFORM-BY-NON-ZERO guard) before
   any iteration and with no ledger effect. *)
let test_value_zero_step_rejection _ =
  let ir = lower_program () in
  assert_guards_present "accumulate_range" ir "accumulate_range";
  assert_equal ~msg:"reference flags the zero step" Expect_zero_step
    (reference ~start:1 ~step:0 ~stop:4);
  let result =
    run_circuit ir ~circuit:"accumulate_range"
      ~ints:[ ("start_value", 1); ("step_value", 0); ("limit_value", 4) ]
      ~bytes:[]
  in
  assert_equal ~msg:"zero step is rejected" (Rejected "PERFORM-ZERO-STEP")
    result.outcome;
  assert_equal ~msg:"rejection leaves no ledger writes" 0 result.ledger_writes;
  (* Seam B: the emitted exec-IR through the production executor agrees. *)
  assert_production_rejected ~label:"zero step"
    (production_scenario (Lazy.force production_main_payload) "s3")
    ~code:"PERFORM-ZERO-STEP"

(* 6d. Unroll boundary: START=0, STEP=1, STOP=600 needs 601 iterations,
   more than the 512 unroll limit, so the trailing guard rejects with
   PERFORM-UNROLL-LIMIT and no ledger effect. *)
let test_value_unroll_limit_rejection _ =
  let ir = lower_program () in
  assert_guards_present "accumulate_range" ir "accumulate_range";
  assert_equal ~msg:"reference flags the unroll overflow" Expect_unroll_limit
    (reference ~start:0 ~step:1 ~stop:600);
  let result =
    run_circuit ir ~circuit:"accumulate_range"
      ~ints:[ ("start_value", 0); ("step_value", 1); ("limit_value", 600) ]
      ~bytes:[]
  in
  assert_equal ~msg:"unroll overflow is rejected"
    (Rejected "PERFORM-UNROLL-LIMIT") result.outcome;
  assert_equal ~msg:"rejection leaves no ledger writes" 0 result.ledger_writes;
  (* Seam B: the emitted exec-IR through the production executor agrees. *)
  assert_production_rejected ~label:"unroll overflow"
    (production_scenario (Lazy.force production_main_payload) "s4")
    ~code:"PERFORM-UNROLL-LIMIT"

(* 6e. BATCH-ACCUMULATE at value level: the same accumulation publishes
   both scalar ledger values and one map entry per disclosed key. *)
let test_value_batch_accumulate _ =
  let ir = lower_program () in
  assert_guards_present "batch_accumulate" ir "batch_accumulate";
  (match reference ~start:1 ~step:1 ~stop:3 with
  | Converged (6, 3) -> ()
  | _ -> assert_failure "reference must converge to (6, 3)");
  let result =
    run_circuit ir ~circuit:"batch_accumulate"
      ~ints:[ ("start_value", 1); ("step_value", 1); ("limit_value", 3) ]
      ~bytes:[ ("first_key", key_a_hex); ("second_key", key_b_hex) ]
  in
  (match result.outcome with
  | Completed -> ()
  | Rejected code ->
      assert_failure ("batch accumulation unexpectedly rejected: " ^ code));
  assert_equal ~msg:"batch total_sum = 6" 6
    (scalar_int "batch accumulation" result.scalars "accumulated_total");
  assert_equal ~msg:"batch iteration_count = 3" 3
    (scalar_int "batch accumulation" result.scalars "iteration_count");
  assert_equal ~msg:"batch discloses both scalar cells" 2 result.ledger_writes;
  let balances =
    match List.assoc_opt "balances" result.maps with
    | Some entries -> entries
    | None -> assert_failure "batch execution must produce the balances map"
  in
  assert_equal ~msg:"balances carries one entry per disclosed key"
    [ (key_a_hex, VInt 6); (key_b_hex, VInt 6) ]
    balances;
  (* Seam B: the emitted exec-IR through the production executor agrees. *)
  let batch_production =
    production_scenario (Lazy.force production_main_payload) "s5"
  in
  assert_production_scalars ~label:"batch accumulation" batch_production
    ~total:"6" ~count:"3";
  assert_production_balances ~label:"batch accumulation" batch_production
    ~size:"2" ~member_a:true ~member_b:true
    ~entries:[ (key_a_hex, "6"); (key_b_hex, "6") ]

(* 7. Unrolled map generation inside a PERFORM loop (dedicated inline
   contract with static bounds, which the direct ZKIR path unrolls into
   per-generation wires). The loop writes the running index under one
   caller-supplied key twice, so balances@v1/balances@v2 are minted while
   both generation inserts resolve to the single `balances` ledger map
   cell; key/value bindings advance per generation (invariant key wire,
   successive value wires). *)
let loop_insert_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LOOP-INSERT-STATIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01  RUN-INPUTS.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 2
        MOVE I TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT LOOP-INSERT-STATIC.
|}

let lower_source ~filename source =
  let program = parse_source ~filename source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:(filename ^ " lowers without diagnostics") []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

let exec_step_string field step =
  match json_field field step with
  | `String value -> value
  | _ -> assert_failure ("exec step carries " ^ field)

let exec_step_int field step =
  match json_field field step with
  | `Int n -> n
  | _ -> assert_failure ("exec step carries " ^ field)

let test_unrolled_map_generations _ =
  let ir = lower_source ~filename:"loop_insert_static.cabol" loop_insert_source in
  let module E = Cabol_midnight.Direct_zkir_emit in
  (* Draft seam: the unrolled inserts version the map twice. *)
  let draft =
    Yojson.Safe.from_string (Cabol_midnight.Direct_zkir_draft.render ir)
  in
  let draft_run =
    find_circuit "run" (json_list (json_field "circuits" draft))
  in
  let marker = json_field "valueVersioning" draft_run in
  let versioned =
    json_list (json_field "versioned" marker)
    |> List.map (fun entry ->
           (json_string (json_field "name" entry), json_int (json_field "versions" entry)))
  in
  assert_bool "unrolled inserts version balances twice"
    (List.mem ("balances", 2) versioned);
  assert_equal ~msg:"no versioning blockers" []
    (json_list (json_field "blocked" marker));
  let value_names =
    json_list (json_field "wireTable" draft_run)
    |> List.filter_map (fun wire ->
           match json_field "sourceKind" wire with
           | `String "value" -> (
               match json_field "valueName" wire with
               | `String name -> Some name
               | _ -> None)
           | _ -> None)
  in
  List.iter
    (fun want ->
      assert_bool
        (Printf.sprintf "draft carries generation wire %s" want)
        (List.mem want value_names))
    [ "balances"; "balances@v1"; "balances@v2" ];
  (* Official seam: ready with the generation wires and no collapsed-wire
     failure (the failure the dynamic path below still trips). *)
  let official = E.render_official_text ~ir_major:2 ~ir_minor:1 ir in
  assert_contains "unrolled inserts mint the first-generation wire"
    "balances@v1" official;
  assert_contains "unrolled inserts mint the second-generation wire"
    "balances@v2" official;
  assert_contains "unrolled inserts are IrSource-ready"
    {|"officialIrSourceJsonCandidateReady": true|} official;
  assert_not_contains "unrolled inserts avoid the collapsed-wire failure"
    "official-duplicate-output-wire" official;
  (* Exec seam: one map cell, two inserts targeting it, with per-generation
     key/value bindings (invariant key wire, successive value wires that
     resolve to the unrolled index literals 1 and 2). *)
  let exec = Yojson.Safe.from_string (Cabol_midnight.Exec_ir_emit.render ir) in
  let cells = json_list (json_field "cells" exec) in
  let balances_index =
    match
      List.filter_map
        (fun cell ->
          match json_field "compactName" cell with
          | `String "balances" -> (
              match json_field "index" cell with
              | `Int index -> Some index
              | _ -> None)
          | _ -> None)
        cells
    with
    | [ index ] -> index
    | _ -> assert_failure "exec cells must declare exactly one balances cell"
  in
  let steps =
    json_list
      (json_field "body"
         (find_circuit "run" (json_list (json_field "circuits" exec))))
  in
  let inserts =
    List.filter_map
      (fun step ->
        if String.equal (exec_step_string "step" step) "query-map-insert" then
          Some
            ( exec_step_int "cell" step,
              exec_step_string "keyWire" step,
              exec_step_string "valueWire" step )
        else None)
      steps
  in
  assert_equal ~msg:"two unrolled inserts target the single balances cell"
    [ balances_index; balances_index ]
    (List.map (fun (cell, _, _) -> cell) inserts);
  let key_wires = List.map (fun (_, key, _) -> key) inserts in
  let value_wires = List.map (fun (_, _, value) -> value) inserts in
  (match key_wires with
  | [ first; second ] ->
      assert_bool "both generations bind the invariant key wire"
        (String.equal first second)
  | _ -> assert_failure "expected exactly two unrolled inserts");
  assert_equal ~msg:"two unrolled inserts bind distinct value wires" 2
    (List.sort_uniq String.compare value_wires |> List.length);
  (* Resolve each insert's value wire through the eval/reference chain to
     the unrolled index literal it binds. *)
  let wire_values = Hashtbl.create 32 in
  List.iter
    (fun step ->
      (match exec_step_string "step" step with
      | "eval" -> (
          match json_field "expr" step with
          | `Assoc _ as expr -> (
              match json_field "kind" expr with
              | `String "uint-literal" ->
                  Hashtbl.replace wire_values
                    (exec_step_string "into" step)
                    (json_string (json_field "value" expr))
              | `String "reference" ->
                  Hashtbl.replace wire_values
                    (exec_step_string "into" step)
                    (exec_step_string "wire" expr)
              | _ -> ())
          | _ -> ())
      | "assign" ->
          Hashtbl.replace wire_values
            (exec_step_string "targetWire" step)
            (exec_step_string "valueWire" step)
      | _ -> ()))
    steps;
  let rec resolve wire =
    match Hashtbl.find_opt wire_values wire with
    | None -> wire
    | Some next when String.equal next wire -> wire
    | Some next -> resolve next
  in
  (match value_wires with
  | [ first_value; second_value ] ->
      assert_equal ~msg:"first generation binds value 1" "1"
        (resolve first_value);
      assert_equal ~msg:"second generation binds value 2" "2"
        (resolve second_value)
  | _ -> assert_failure "expected exactly two unrolled value wires");
  (* Equal key wires alone do not establish correct bindings: both inserts
     could reference the same wrong wire. Trace each insert's key wire to
     the ACCOUNT-KEY public input in the exec public-input table. *)
  let account_key_wire =
    let run_exec =
      find_circuit "run" (json_list (json_field "circuits" exec))
    in
    let inputs = json_list (json_field "publicInputs" run_exec) in
    let entry =
      match
        List.find_opt
          (fun pi ->
            String.equal
              (json_string (json_field "compactName" pi))
              "account_key")
          inputs
      with
      | Some entry -> entry
      | None -> assert_failure "exec run circuit has no account_key public input"
    in
    assert_equal ~msg:"account_key public input is named ACCOUNT-KEY"
      (`String "ACCOUNT-KEY") (json_field "name" entry);
    json_string (json_field "wire" entry)
  in
  (match key_wires with
  | [ first_key; second_key ] ->
      assert_equal
        ~msg:"first insert key resolves to the ACCOUNT-KEY input wire"
        account_key_wire (resolve first_key);
      assert_equal
        ~msg:"second insert key resolves to the ACCOUNT-KEY input wire"
        account_key_wire (resolve second_key)
  | _ -> assert_failure "expected exactly two unrolled inserts");
  (* The Direct ZKIR official text carries the same binding: its wire table
     names an account_key public-input wire, each map-insert instruction
     references the key wire produced by a direct reference of that input
     wire, and the generation output wires resolve to balances@v1 /
     balances@v2 with literal values 1 and 2. *)
  let ast =
    json_field "officialTextAst"
      (find_circuit "run" (circuits_of_text official))
  in
  let ast_wires = json_list (json_field "wires" ast) in
  let ast_wire_field id field =
    match
      List.find_opt
        (fun wire -> String.equal (json_string (json_field "wireId" wire)) id)
        ast_wires
    with
    | Some wire -> json_string (json_field field wire)
    | None -> assert_failure ("official text has no wire " ^ id)
  in
  let ast_account_key_wire =
    match
      List.find_opt
        (fun wire ->
          String.equal (json_string (json_field "role" wire)) "public-input"
          && String.equal
               (json_string (json_field "source" wire))
               "account_key")
        ast_wires
    with
    | Some wire -> json_string (json_field "wireId" wire)
    | None ->
        assert_failure "official text has no account_key public-input wire"
  in
  let ast_instructions = json_list (json_field "instructions" ast) in
  let ast_inputs instruction =
    json_list (json_field "inputWireIds" instruction) |> List.map json_string
  in
  let ast_outputs instruction =
    json_list (json_field "outputWireIds" instruction) |> List.map json_string
  in
  let ast_opcode instruction = json_string (json_field "wireOpcode" instruction) in
  let ast_producer = Hashtbl.create 32 in
  List.iter
    (fun instruction ->
      List.iter
        (fun wire -> Hashtbl.replace ast_producer wire instruction)
        (ast_outputs instruction))
    ast_instructions;
  let ast_literal instruction =
    match json_field "officialEmitterPayload" instruction with
    | `Assoc payload_fields -> (
        match List.assoc_opt "encoderPayload" payload_fields with
        | Some (`Assoc encoder_fields) -> (
            match List.assoc_opt "literalValue" encoder_fields with
            | Some (`Int n) -> Some n
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  let rec ast_resolve wire =
    match Hashtbl.find_opt ast_producer wire with
    | None -> `Wire wire
    | Some instruction -> (
        match ast_opcode instruction with
        | "wire.expr.reference" | "wire.assign" -> (
            match ast_inputs instruction with
            | [ single ] -> ast_resolve single
            | _ -> `Wire wire)
        | "wire.expr.uint-literal" -> (
            match ast_literal instruction with
            | Some n -> `Lit n
            | None -> `Wire wire)
        | _ -> `Wire wire)
  in
  let ast_inserts =
    List.filter
      (fun instruction -> String.equal (ast_opcode instruction) "wire.map-insert")
      ast_instructions
  in
  assert_equal ~msg:"official text carries two map-insert instructions" 2
    (List.length ast_inserts);
  (match ast_inserts with
  | [ first_insert; second_insert ] -> (
      let first_inputs = ast_inputs first_insert in
      let second_inputs = ast_inputs second_insert in
      match (first_inputs, second_inputs) with
      | first_key :: first_value :: _, second_key :: second_value :: _ ->
          assert_equal
            ~msg:"both official-text inserts bind the invariant key wire"
            first_key second_key;
          (* The shared key wire is a direct reference of the account_key
             input wire. *)
          (match Hashtbl.find_opt ast_producer first_key with
          | Some key_instruction ->
              assert_equal ~msg:"key wire is produced by a reference"
                "wire.expr.reference" (ast_opcode key_instruction);
              assert_equal
                ~msg:"key reference reads the account_key input wire"
                [ ast_account_key_wire ] (ast_inputs key_instruction)
          | None -> assert_failure "key wire has no producing instruction");
          (match ast_resolve first_value with
          | `Lit 1 -> ()
          | _ ->
              assert_failure
                "first official-text insert value must resolve to literal 1");
          (match ast_resolve second_value with
          | `Lit 2 -> ()
          | _ ->
              assert_failure
                "second official-text insert value must resolve to literal 2");
          (match (ast_outputs first_insert, ast_outputs second_insert) with
          | [ first_cell ], [ second_cell ] ->
              assert_equal ~msg:"first insert targets balances@v1"
                "balances@v1" (ast_wire_field first_cell "source");
              assert_equal ~msg:"second insert targets balances@v2"
                "balances@v2" (ast_wire_field second_cell "source")
          | _ ->
              assert_failure "each insert must produce one generation wire")
      | _ ->
          assert_failure "inserts must carry key and value inputs")
  | _ -> assert_failure "expected exactly two map-insert instructions");
  (* Value level: executing the unrolled list writes the index twice under
     the same key, so the last write wins. *)
  let account_key = key_a_hex in
  let result =
    run_circuit ir ~circuit:"run" ~ints:[] ~bytes:[ ("account_key", account_key) ]
  in
  (match result.outcome with
  | Completed -> ()
  | Rejected code ->
      assert_failure ("unrolled inserts unexpectedly rejected: " ^ code));
  assert_equal ~msg:"last unrolled write wins" [ ("balances", [ (account_key, VInt 2) ]) ]
    result.maps;
  (* Seam B: the emitted exec-IR through the production executor agrees:
     one balances cell holding the last generation write. *)
  let static_production =
    production_scenario
      (production_static_result ~ir
         ~contract_name:ir.Cabol_midnight.Midnight_ir.contract_name)
      "s6"
  in
  assert_equal ~msg:"unrolled production executor reports ok" (`Bool true)
    (json_field "ok" static_production);
  assert_production_balances ~label:"unrolled inserts" static_production
    ~size:"1" ~member_a:true ~member_b:false
    ~entries:[ (account_key, "2") ]

(* 7b. Boundary pin: the same insert inside a dynamically bounded loop
   does NOT mint per-generation wires. The direct ZKIR path fails closed
   with official-duplicate-output-wire (plus the dynamic-unroll source
   blockers), which is why the r7_ledger_loop example keeps its map
   inserts straight-line after the dynamic loop. *)
let test_dynamic_loop_insert_refused _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LOOP-INSERT-DYNAMIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01  BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01  RUN-INPUTS.
    05  LIMIT-VALUE PIC 9.
    05  ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
    05  NEW-BALANCE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT-VALUE ACCOUNT-KEY NEW-BALANCE.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT-VALUE
        MOVE NEW-BALANCE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT LOOP-INSERT-DYNAMIC.
|}
  in
  let ir = lower_source ~filename:"loop_insert_dynamic.cabol" source in
  let official =
    Cabol_midnight.Direct_zkir_emit.render_official_text ~ir_major:2
      ~ir_minor:1 ir
  in
  assert_not_contains "dynamic in-loop inserts are not candidate-ready"
    {|"officialIrSourceJsonCandidateReady": true|} official;
  assert_contains "dynamic in-loop inserts trip the collapsed-wire failure"
    "official-duplicate-output-wire" official

(* 8. Proof-output validation through the production Backend seam.

   compile_to_directory is production code; the proofRunnerOutputContract
   it writes is the contract the official runner enforces; and
   Backend.proof_output_validation_json is the production validator. The
   distinct-keys proof validates (status proof-output-valid, no failures)
   while the duplicate-keys proof is rejected with the duplicate-map-key
   failure code (status proof-output-schema-invalid). *)
let compile_output_contract ~label program =
  let dir = make_temp_dir ("cabol_ledger_loop_proof_" ^ label) in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~backend_mode:Cabol_midnight.Backend.Compact_managed_zkir
      ~output_dir:dir program
  in
  assert_bool (label ^ " backend result should not have errors")
    (not (Cabol_midnight.Backend.has_errors result));
  let contract =
    Yojson.Safe.from_file (Filename.concat dir "contract.proof-artifacts.json")
    |> json_field "officialDirectProofRunner"
    |> (fun runner -> json_field "proofRunnerOutputContract" runner)
  in
  (dir, contract)

let output_circuit name contract =
  find_circuit name (json_list (json_field "circuits" contract))

let proof_output_path dir label json =
  let path = Filename.concat dir ("proof." ^ label ^ ".json") in
  write_text_file path (Yojson.Safe.to_string json);
  path

(* Build a proof-output JSON from the contract's own expected rows: scalar
   ledger writes carry the executed total/count, map writes carry the
   supplied keys (in expected-row order) with the executed total. *)
let build_proof_output ~circuit ~total ~count ~keys circuit_row =
  let scalar_rows = json_list (json_field "ledgerWrites" circuit_row) in
  let scalar_value name =
    if String.equal name "accumulated_total" then total
    else if String.equal name "iteration_count" then count
    else
      assert_failure
        ("proof-output builder: unexpected scalar ledger write " ^ name)
  in
  let ledger_writes =
    List.map
      (fun row ->
        let name = json_string (json_field "compactName" row) in
        let event_id =
          match row with
          | `Assoc fields -> (
              match List.assoc_opt "writeEventId" fields with
              | Some (`String _ as id) -> [ ("writeEventId", id) ]
              | _ -> [])
          | _ -> []
        in
        `Assoc
          (event_id
          @ [
              ("compactName", `String name);
              ( "value",
                `Assoc
                  [ ("integer", `String (string_of_int (scalar_value name))) ]
              );
            ]))
      scalar_rows
  in
  let map_rows = json_list (json_field "mapLedgerWrites" circuit_row) in
  if List.length map_rows <> List.length keys then
    assert_failure "proof-output builder: key count must match map write rows";
  let map_writes =
    List.map2
      (fun row key_hex ->
        `Assoc
          [
            ("writeEventId", json_field "writeEventId" row);
            ("compactName", json_field "compactName" row);
            ("key", `Assoc [ ("bytesHex", `String key_hex) ]);
            ("value", `Assoc [ ("integer", `String (string_of_int total)) ]);
          ])
      map_rows keys
  in
  `Assoc
    [
      ("circuit", `String circuit);
      ("proof", `String "fake-proof");
      ("ledgerWrites", `List ledger_writes);
      ("mapLedgerWrites", `List map_writes);
    ]

let validate_proof_output ~label ~expected_circuit ~output_contract proof_json =
  let dir = make_temp_dir ("cabol_ledger_loop_validate_" ^ label) in
  let path = proof_output_path dir label proof_json in
  Cabol_midnight.Backend.proof_output_validation_json
    ~expected_circuit ~output_contract ~proof_output:path
    ~proof_output_file_failures:[]

let assert_proof_output_valid label (json, failures) =
  assert_equal ~msg:(label ^ " proof output has no failures") [] failures;
  assert_equal ~msg:(label ^ " proof output validates")
    (`String "proof-output-valid") (json_field "status" json)

let assert_duplicate_map_key_rejected label (json, failures) =
  let joined = String.concat "\n" failures in
  assert_contains
    (label ^ " duplicate keys trip the duplicate-map-key policy")
    "official-proof-runner-output-duplicate-map-key:proof-output:mapLedgerWrites:balances"
    joined;
  assert_equal ~msg:(label ^ " duplicate proof output does not validate")
    (`String "proof-output-schema-invalid") (json_field "status" json)

let test_proof_output_batch_keys _ =
  (* Shares the single main-contract backend compile with the artifact-shape
     test: same output contract, no second ~70s compile. *)
  let _dir, contract = Lazy.force shared_main_backend_compile in
  let batch = output_circuit "batch_accumulate" contract in
  assert_equal ~msg:"batch records two map writes" 2
    (json_int (json_field "mapLedgerWriteOutputCount" batch));
  assert_equal ~msg:"batch carries the duplicate-key policy"
    "reject-duplicate-normalized-map-output-keys-v1"
    (json_string (json_field "mapLedgerWriteDuplicateKeyPolicy" batch));
  assert_equal ~msg:"duplicate-key policy is enforced at proof-output"
    "proof-output"
    (json_string (json_field "mapLedgerWriteDuplicateKeyPolicyPhase" batch));
  assert_equal ~msg:"duplicate-key policy failure code"
    "official-proof-runner-output-duplicate-map-key"
    (json_string (json_field "mapLedgerWriteDuplicateKeyFailureCode" batch));
  (* Distinct keys validate, carrying the executed total/count values. *)
  let distinct =
    build_proof_output ~circuit:"batch_accumulate" ~total:6 ~count:3
      ~keys:[ key_a_hex; key_b_hex ] batch
  in
  assert_proof_output_valid "batch distinct keys"
    (validate_proof_output ~label:"batch_distinct"
       ~expected_circuit:"batch_accumulate" ~output_contract:contract distinct);
  (* The same key twice is rejected by the duplicate-key policy. *)
  let duplicate =
    build_proof_output ~circuit:"batch_accumulate" ~total:6 ~count:3
      ~keys:[ key_a_hex; key_a_hex ] batch
  in
  assert_duplicate_map_key_rejected "batch duplicate keys"
    (validate_proof_output ~label:"batch_duplicate"
       ~expected_circuit:"batch_accumulate" ~output_contract:contract duplicate)

let test_proof_output_unrolled_keys _ =
  let ir_program =
    parse_source ~filename:"loop_insert_static.cabol" loop_insert_source
  in
  let _dir, contract =
    compile_output_contract ~label:"unrolled" ir_program
  in
  let run = output_circuit "run" contract in
  assert_equal ~msg:"unrolled inserts record two map writes" 2
    (json_int (json_field "mapLedgerWriteOutputCount" run));
  (* Distinct keys across the two unrolled iterations validate ... *)
  let distinct =
    build_proof_output ~circuit:"run" ~total:2 ~count:0
      ~keys:[ key_a_hex; key_b_hex ] run
  in
  assert_proof_output_valid "unrolled distinct keys"
    (validate_proof_output ~label:"unrolled_distinct" ~expected_circuit:"run"
       ~output_contract:contract distinct);
  (* ... while the same key in both iterations is rejected. *)
  let duplicate =
    build_proof_output ~circuit:"run" ~total:2 ~count:0
      ~keys:[ key_a_hex; key_a_hex ] run
  in
  assert_duplicate_map_key_rejected "unrolled duplicate keys"
    (validate_proof_output ~label:"unrolled_duplicate" ~expected_circuit:"run"
       ~output_contract:contract duplicate)

let suite =
  "midnight ledger loop"
  >::: [
         "front end validates with zero errors" >:: test_front_end_clean;
         "IrSource v2.1 candidates are ready with transcript writes"
         >:: test_irsource_v2_minor_1;
         "IrSource v2.0 candidates are ready with transcript writes"
         >:: test_irsource_v2_minor_0;
         "IrSource v3 candidates are ready with impact writes"
         >:: test_irsource_v3;
         "binary ZKIR serialization accepts scalar and map candidates"
         >:: test_binary_serialization;
         "exec render marks the circuits available with guard and write steps"
         >:: test_exec_render;
         "backend writes contract.midnight-exec.json" >:: test_backend_writes_exec_artifact;
         "straight-line disclosed map inserts keep distinct cells"
         >:: test_map_inserts;
         "value execution converges on normal accumulation"
         >:: test_value_normal_accumulation;
         "value execution converges on an initially satisfied UNTIL"
         >:: test_value_initially_satisfied;
         "value execution rejects a zero step" >:: test_value_zero_step_rejection;
         "value execution rejects unroll overflow"
         >:: test_value_unroll_limit_rejection;
         "value execution converges on batch accumulation with map entries"
         >:: test_value_batch_accumulate;
         "unrolled loop map inserts mint per-generation wires on one cell"
         >:: test_unrolled_map_generations;
         "dynamically bounded in-loop map inserts fail closed"
         >:: test_dynamic_loop_insert_refused;
         "proof output validates distinct batch keys and rejects duplicates"
         >:: test_proof_output_batch_keys;
         "proof output validates distinct unrolled keys and rejects duplicates"
         >:: test_proof_output_unrolled_keys;
       ]

let () = run_test_tt_main suite
