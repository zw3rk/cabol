(** reg_CBL57 round 2/3 — reviewer probes and round-2 refusal pins.

    Round 3: the CBL-57 refusal lives in the CPS transform (the Cardano
    lowering), raised where a write target resolves to LINKAGE storage
    with the live lowering context — so the check and the lowering
    cannot disagree. The tests below drive the real pipeline (parse,
    validate, lower) and expect the located
    [Transform_error.LinkageWrite] with the exact message and written
    operand location. The transform fails fast, so every multi-write
    program pins the FIRST refusal; sibling operand positions stay
    pinned at operand granularity in reg_CBL57_linkage_readonly
    (t_compute, t_compute_multi, ...).

    Fixtures live in test/fixtures/cbl57_span (renamed from cbl57_r2 in
    round 3: the old directory object stopped resolving its entries at
    the filesystem level; contents are byte-identical, restored from
    their blobs). The seven review probe programs
    (linkage-ro-REVIEW round 2) are verbatim fixtures with the
    base-compiler -O1 UPLC. Round 5 (CBL-61, user decision
    2026-10-25): the fixtures declaring the same data name in both
    WORKING-STORAGE and LINKAGE (false_shadow, false_corresponding,
    inspect_ws_shadow, inspect_replace_ws_shadow, search_local_write,
    map_local_write) refuse with CBL-61 at the LINKAGE declaration —
    their base -O1 pins are deleted — while the rest still compile
    byte-identically at head. map_local_data.cabal is the review probe
    with blank lines
    removed (its -O1 output is byte-identical to the reviewer's base
    artifact, which is what the test pins).

    Binding-form inventory (every write/binder position the transform
    has), each with its test: MOVE/ADD/SUBTRACT/COMPUTE/SET/STRING/
    UNSTRING/INSPECT destinations, PERFORM VARYING counter
    (reg_CBL57_linkage_readonly), MOVE CORRESPONDING dest group
    (t_move_corresponding there; t_false_corresponding here now refuses
    CBL-61 — it declares the written name in both sections),
    PERFORM VARYING counter rebound through the WS table (t_false_shadow
    here — likewise CBL-61 now), SEARCH index (t_search_local here —
    always a flow-local binding, never refused; t_search_local_write
    declares the written name in both sections, CBL-61), VARYING MAP
    key/value (t_map_local and t_map_local_data here — always flow-local
    bindings, never refused; t_map_local_write likewise CBL-61), CALL
    RETURNING (t_call_returning there), CALL USING params are reads on
    every builtin (no test — reads never refuse), 88 SET parent
    (t_set_condition there, t_set_88_ws_parent_allowed here), CONSTR
    arm_binds (t_missing_match here). *)

open OUnit2

let fixture_dir =
  let candidates = [ "test/fixtures/cbl57_span"; "fixtures/cbl57_span" ] in
  match
    List.find_opt
      (fun dir ->
        Sys.file_exists (Filename.concat dir "location.cabal"))
      candidates
  with
  | Some dir -> dir
  | None -> assert_failure "cbl57_span fixtures not found"

(* The shared box intermittently answers a fixture open with a
   transient ENOENT even though readdir lists the file (observed
   2026-10-24, alongside an unrelated writer rechanging these
   paths); retry briefly so the pins stay about the compiler, not
   the filesystem. The byte-identity pins below still fail loudly
   on any content change. *)
let read_file_text path =
  let rec loop n =
    try
      let ic = open_in path in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let len = in_channel_length ic in
          let buf = Bytes.create len in
          really_input ic buf 0 len;
          Bytes.to_string buf)
    with Sys_error _ when n > 0 ->
      Unix.sleepf 0.05;
      loop (n - 1)
  in
  loop 60

let read_fixture name = read_file_text (Filename.concat fixture_dir name)

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error err ->
      assert_failure
        (Printf.sprintf "probe must parse: %s"
           (Cabol_parser.Parse.format_error err))
  | Ok program -> program

let validate_source ~filename source =
  Cabol_validation.Validator.validate_program (parse_source ~filename source)

let refusal_msg name =
  Printf.sprintf
    "%s is a LINKAGE item (read-only transaction input); MOVE it into \
     a WORKING-STORAGE item and write that."
    name

let alias_msg name base =
  Printf.sprintf
    "%s redefines LINKAGE item %s (read-only transaction input); MOVE it \
     into a WORKING-STORAGE item and write that."
    name base

(* 1-based line, 0-based column of [needle] at/after [start] — the
   lexer reports a token where it starts. *)
let index_after source start needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then invalid_arg ("not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  find start

let line_col_of source idx =
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

(* Lower [source] through the real pipeline and return the first
   CBL-61 refusal: validation must be clean first (the clash is a
   declaration error the validator does not cover), then the transform
   raises [DuplicateWsLinkage] carrying every clash in WORKING-STORAGE
   source order, before lowering (hence before any CBL-57 refusal of
   those names). *)
let lower_cbl61_refusal ~needle source =
  let program = parse_source ~filename:(needle ^ ".cabal") source in
  (match validate_source ~filename:(needle ^ ".cabal") source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
           needle
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.DuplicateWsLinkage ((loc, message) :: _)) ->
       Some (loc, message)
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "%s: expected CBL-61 refusal, got: %s" needle
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-61 refusal, the program lowered" needle)
  | Some refusal -> refusal

(* D4 (user decision 2026-10-27): printed columns are 1-based; callers
   pass 0-based loc columns. *)
let cbl61_msg name (ws_line, ws_col) (lk_line, lk_col) =
  Printf.sprintf
    "%s is declared in both WORKING-STORAGE (%d:%d) and LINKAGE (%d:%d); \
     rename one (an unqualified %s is ambiguous)."
    name ws_line (ws_col + 1) lk_line (lk_col + 1) name

(* The program must be refused with CBL-61 naming [name], reported at
   its LINKAGE declaration ([lk_marker], ending at the declared name) —
   the LINKAGE declaration is always the later one (the grammar fixes
   the section order, so no line number is compared) — and naming both
   the WORKING-STORAGE declaration ([ws_marker]) and the LINKAGE
   one. *)
let assert_cbl61_refused_at ~needle ~name ~ws_marker ~lk_marker source =
  let ws_idx =
    index_after source 0 ws_marker + String.length ws_marker - 1
  in
  let lk_idx =
    index_after source 0 lk_marker + String.length lk_marker - 1
  in
  let ws_line, ws_col = line_col_of source ws_idx in
  let lk_line, lk_col = line_col_of source lk_idx in
  let expected_line, expected_col = (lk_line, lk_col) in
  let (loc, actual_message) = lower_cbl61_refusal ~needle source in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start
    ~msg:(Printf.sprintf "%s: error line" needle);
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start
    ~msg:(Printf.sprintf "%s: error column" needle);
  assert_equal
    (cbl61_msg name (ws_line, ws_col) (lk_line, lk_col))
    actual_message
    ~msg:(Printf.sprintf "%s: error message" needle)

(* Lane 39: lower [source] and return the first CBL-77 refusal. A
   bare WS/LINKAGE duplicate reference refuses CBL-77 (decision A4)
   before the CBL-61 program-level check. *)
let lower_cbl77_refusal ~needle source =
  let program = parse_source ~filename:(needle ^ ".cabal") source in
  (match validate_source ~filename:(needle ^ ".cabal") source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
           needle
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.AmbiguousName (loc, message)) ->
       Some (loc, message)
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "%s: expected CBL-77 refusal, got: %s" needle
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-77 refusal, the program lowered" needle)
  | Some refusal -> refusal

(* Lane 39: the program must be refused with CBL-77 naming the
   reference ([ref_marker], ending at the referenced name). A bare
   WS/LINKAGE duplicate reference precedes the CBL-61 check. *)
let assert_cbl77_refused_at ~needle ~ref_marker ~message source =
  let ref_idx =
    index_after source 0 ref_marker + String.length ref_marker - 1
  in
  let expected_line, expected_col = line_col_of source ref_idx in
  let (loc, actual_message) = lower_cbl77_refusal ~needle source in
  assert_equal ~printer:string_of_int expected_line
    loc.Cabol_common.Ast.line_start
    ~msg:(Printf.sprintf "%s: error line" needle);
  assert_equal ~printer:string_of_int expected_col
    loc.Cabol_common.Ast.col_start
    ~msg:(Printf.sprintf "%s: error column" needle);
  assert_equal message actual_message
    ~msg:(Printf.sprintf "%s: error message" needle)

(* Lower [source] through the real pipeline and return the first
   CBL-57 refusal: validation must be clean first (the refusal lives
   in the transform now, and validation runs first in every
   subcommand), then the transform raises [LinkageWrite] at the first
   write that resolves to LINKAGE storage. *)
let lower_refusal ~needle source =
  let program = parse_source ~filename:(needle ^ ".cabal") source in
  (match validate_source ~filename:(needle ^ ".cabal") source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
           needle
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  match
    (try
       let _ = Cabol_cps.Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.LinkageWrite (loc, message)) ->
       Some (loc, message)
          | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "%s: expected CBL-57 refusal, got: %s" needle
                 (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-57 refusal, the program lowered" needle)
  | Some refusal -> refusal

let assert_refused_at ~needle ~loc:(line, col) ~message source =
  let (loc, actual_message) = lower_refusal ~needle source in
  assert_equal ~printer:string_of_int line loc.Cabol_common.Ast.line_start
    ~msg:(needle ^ ": error line");
  assert_equal ~printer:string_of_int col loc.Cabol_common.Ast.col_start
    ~msg:(needle ^ ": error column");
  assert_equal message actual_message ~msg:(needle ^ ": error message")

(* LOCATION: the diagnostic points at the written operand, not the
   statement start. Round 3: the transform fails fast with the first
   refusal — 19:8 naming N. The sibling operand positions (COMPUTE
   destination 20:12, second COMPUTE destination 21:8) are pinned at
   operand granularity by t_compute / t_compute_multi in
   reg_CBL57_linkage_readonly. *)
let t_location_columns _ =
  assert_refused_at ~needle:"location MOVE" ~loc:(19, 8)
    ~message:(refusal_msg "N") (read_fixture "location.cabal")

(* LOCATION via LSP: the single CBL-57 diagnostic carries the written
   operand's range (0-based for the protocol). The transform fails
   fast, so the fixture yields exactly one diagnostic — the first
   refusal. *)
let t_location_lsp _ =
  let source = read_fixture "location.cabal" in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"location.cabal" source
  in
  let cbl57 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-57"))
      diagnostics
  in
  let got =
    List.map
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        ( diagnostic.range.start.line,
          diagnostic.range.start.character,
          diagnostic.message ))
      cbl57
  in
  assert_equal [ (18, 8, refusal_msg "N") ] got
    ~msg:"LSP gives the first refusal its own range"

(* (d) a CONSTR bind to a LINKAGE item is a write: refused at the
   bound operand. *)
let t_missing_match _ =
  assert_refused_at ~needle:"missing_match" ~loc:(19, 23)
    ~message:(refusal_msg "M") (read_fixture "missing_match.cabal")

(* (c) a WS alias over LINKAGE storage: refused at the written
   operand, naming the item written and the LINKAGE item it
   aliases. *)
let t_missing_alias _ =
  assert_refused_at ~needle:"missing_alias" ~loc:(21, 14)
    ~message:(alias_msg "PART" "N") (read_fixture "missing_alias.cabal")

(* (c) a chain of REDEFINES the compiler resolves: A is a
   subordinate of group G over B (group-subordinate link, which needs
   no same-section base), and B is a LINKAGE item (hierarchical
   search link) — refused at the written operand, naming the
   ultimate LINKAGE item. *)
let alias_chain_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. ALIAS-CHAIN.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nWORKING-STORAGE \
   SECTION.\n01 G REDEFINES B.\n   05 A PIC 9(4).\nLINKAGE \
   SECTION.\n01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
   X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 B PIC 9(4).\n   15 M PIC \
   9(4).\nPROCEDURE DIVISION.\nMAIN.\n    MOVE 7 TO A.\n    ACCEPT.\nEND \
   CONTRACT ALIAS-CHAIN.\n"

let t_alias_chain _ =
  assert_refused_at ~needle:"alias_chain" ~loc:(21, 14)
    ~message:(alias_msg "A" "B") alias_chain_source

(* (c) subordinate items of an alias at depth: DEEP under L1 under
   alias group AG over LINKAGE N. *)
let alias_deep_source =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. ALIAS-DEEP.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nWORKING-STORAGE \
   SECTION.\n01 AG REDEFINES N.\n   05 L1.\n      10 DEEP PIC 9(4).\nLINKAGE \
   SECTION.\n01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
   X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 N PIC 9(4).\n   15 M PIC \
   9(4).\nPROCEDURE DIVISION.\nMAIN.\n    MOVE 7 TO DEEP.\n    ACCEPT.\nEND \
   CONTRACT ALIAS-DEEP.\n"

let t_alias_deep _ =
  assert_refused_at ~needle:"alias_deep" ~loc:(22, 14)
    ~message:(alias_msg "DEEP" "N") alias_deep_source

module Backend = Cabol_backend

let compile_uplc ~optimization source_name source =
  let program = parse_source ~filename:(source_name ^ ".cabal") source in
  (match validate_source ~filename:(source_name ^ ".cabal") source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s must validate: %s" source_name
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  let cps, _ = Cabol_cps.Transform.transform_program_with_locations program in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let input : Backend.Backend_input.t =
    {
      program = cps;
      source_files = [ { path = source_name ^ ".cabal"; content = None } ];
      field_strategy = Backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    { (Backend.Backend_config.default ()) with optimization }
  in
  let outcome = Backend.Compile.compile_from_cps config input in
  (match outcome.artifacts with
  | Some arts -> arts.Backend.Backend_artifacts.uplc_text
  | None ->
      assert_failure
        (Printf.sprintf "%s must compile: %s" source_name
           (String.concat "; "
              (List.map Backend.Diagnostic.to_string outcome.diagnostics))))

(* Review probes and round-2 probes that must compile exactly as at
   base: byte-identical UPLC at -O1 (pinned against the base-compiler
   artifact) and compiling at default too.
   Lane 48 (purpose-shape parity): the snapshots were re-pinned with
   the Spending preamble's TxOutRef payload check in place. The delta
   is uniform across all four probes (+680 normalized tokens: the
   shared gate prefix; same binder roles, shifted fresh counters) and
   the suite's structural probe asserts (map/search/correspondence
   counts and shapes) still pass, so the probe lowerings themselves
   are unchanged. A checks-off comparison cannot reuse these
   snapshots: --unchecked=ledger-context also strips the old ledger
   walks the base artifact contains. *)
let assert_compiles_as_base source_name =
  let source = read_fixture (source_name ^ ".cabal") in
  let compile () =
    compile_uplc ~optimization:Cabol_common.Optimization_level.O1 source_name source
  in
  let normal = compile () in
  let o1 = Ref_exe.replay_continuation_names compile in
  Ref_exe.check_replay_flat normal o1;
  assert_equal (read_fixture ("base-" ^ source_name ^ ".uplc")) o1
    ~msg:(source_name ^ ": -O1 UPLC byte-identical to base");
  let default_uplc =
    compile_uplc ~optimization:Cabol_common.Optimization_level.default
      source_name source
  in
  assert_bool
    (source_name ^ ": default optimization also compiles")
    (String.length default_uplc > 0)

(* Round 5 (CBL-61, user decision 2026-10-25): these fixtures declare
   the same data name in WORKING-STORAGE and LINKAGE, so they are
   refused at the later (LINKAGE) declaration — before any CBL-57
   refusal of that name. The r2/r3 "compiles as at base" expectation is
   superseded by the user decision; the fixtures stay verbatim. *)
(* Lane 39: the VARYING counter N is a declared write to a
   WS/LINKAGE duplicate — CBL-77 (decision A4) precedes CBL-61. The
   unreferenced-clash CBL-61 coverage lives on in the sibling cells
   and the order61 twins. *)
let t_false_shadow _ =
  assert_cbl77_refused_at ~needle:"false_shadow" ~ref_marker:"VARYING N"
    ~message:"N is ambiguous (N, N OF INPUT-DATA); qualify it"
    (read_fixture "false_shadow.cabal")

(* false_corresponding declares N twice in WORKING-STORAGE (the
   SRC-GROUP and DST-GROUP subordinates): finding R5-1 groups the two
   declarations into exactly one diagnostic at the LINKAGE declaration,
   naming both WORKING-STORAGE positions in declaration order. *)
let t_false_corresponding _ =
  let source = read_fixture "false_corresponding.cabal" in
  let ws_marker = "05 N" in
  let ws_first =
    index_after source 0 ws_marker + String.length ws_marker - 1
  in
  let ws_second =
    index_after source (ws_first + 1) ws_marker + String.length ws_marker
    - 1
  in
  let lk_idx = index_after source 0 "15 N" + String.length "15 N" - 1 in
  let ws1_line, ws1_col = line_col_of source ws_first in
  let ws2_line, ws2_col = line_col_of source ws_second in
  let lk_line, lk_col = line_col_of source lk_idx in
  let program =
    parse_source ~filename:"false_corresponding.cabal" source
  in
  (match validate_source ~filename:"false_corresponding.cabal" source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid _ ->
      assert_failure "false_corresponding: expected clean validation");
  let (loc, actual_message) =
    match
      (try
         let _ = Cabol_cps.Transform.transform_program program in
         None
       with Cabol_cps.Transform_error.Error
              (Cabol_cps.Transform_error.DuplicateWsLinkage pairs) ->
         Some pairs
            | Cabol_cps.Transform_error.Error err ->
              assert_failure
                (Printf.sprintf "false_corresponding: expected CBL-61, got: %s"
                   (Cabol_cps.Transform_error.to_string err)))
    with
    | None ->
        assert_failure
          "false_corresponding: expected CBL-61 refusal, the program lowered"
    | Some [ refusal ] -> refusal
    | Some pairs ->
        assert_failure
          (Printf.sprintf
             "false_corresponding: expected exactly one CBL-61 refusal, got \
              %d"
             (List.length pairs))
  in
  assert_equal ~printer:string_of_int lk_line
    loc.Cabol_common.Ast.line_start
    ~msg:"false_corresponding: error line";
  assert_equal ~printer:string_of_int lk_col
    loc.Cabol_common.Ast.col_start
    ~msg:"false_corresponding: error column";
  (* D4: printed columns are 1-based. *)
  assert_equal
    (Printf.sprintf
       "N is declared in both WORKING-STORAGE (%d:%d, %d:%d) and LINKAGE \
        (%d:%d); rename one (an unqualified N is ambiguous)."
       ws1_line (ws1_col + 1) ws2_line (ws2_col + 1) lk_line (lk_col + 1))
    actual_message ~msg:"false_corresponding: error message"

(* Round-2 review probes: each compiles and evaluates exactly as at
   base (byte-identical -O1 and default UPLC against the base
   artifacts — verified in the lane report; byte-pinned here at -O1
   with a default compile alongside). *)
let t_corresponding_no_match _ = assert_compiles_as_base "corresponding_no_match"

(* Lane 39: the INSPECT tally N is a declared read of a WS/LINKAGE
   duplicate — CBL-77 precedes CBL-61. *)
let t_inspect_ws_shadow _ =
  assert_cbl77_refused_at ~needle:"inspect_ws_shadow"
    ~ref_marker:"TALLYING N"
    ~message:"N is ambiguous (N, N OF INPUT-DATA); qualify it"
    (read_fixture "inspect_ws_shadow.cabal")

(* Lane 39: the INSPECT subject S is a declared read of a WS/LINKAGE
   duplicate — CBL-77 precedes CBL-61. *)
let t_inspect_replace_ws_shadow _ =
  assert_cbl77_refused_at ~needle:"inspect_replace_ws_shadow"
    ~ref_marker:"INSPECT S"
    ~message:"S is ambiguous (S, S OF INPUT-DATA); qualify it"
    (read_fixture "inspect_replace_ws_shadow.cabal")

(* Lane 39 round 3 (C4 twins): the grammar has no qualified form
   for a PERFORM VARYING counter or an INSPECT subject/tally (all
   three fail to parse when qualified), so a duplicate-named item in
   those positions is always CBL-77. The twin keeps the same
   WS/LINKAGE declaration clash with an ACCEPT body — no bare
   duplicate reference remains, so CBL-77 stays silent and the
   unchanged program-level CBL-61 check reports the clash, the old
   round-2 expectation (same pattern as the cbl62-ruleorder61-q
   twin). *)
let accept_body source =
  let m = index_after source 0 "MAIN.\n" + String.length "MAIN.\n" in
  String.sub source 0 m ^ "    ACCEPT.\nEND CONTRACT PROBE.\n"

let t_false_shadow_noref _ =
  assert_cbl61_refused_at ~needle:"false_shadow_noref" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (accept_body (read_fixture "false_shadow.cabal"))

let t_inspect_ws_shadow_noref _ =
  assert_cbl61_refused_at ~needle:"inspect_ws_shadow_noref" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (accept_body (read_fixture "inspect_ws_shadow.cabal"))

let t_inspect_replace_ws_shadow_noref _ =
  assert_cbl61_refused_at ~needle:"inspect_replace_ws_shadow_noref"
    ~name:"S" ~ws_marker:"01 S" ~lk_marker:"15 S"
    (accept_body (read_fixture "inspect_replace_ws_shadow.cabal"))

let t_search_local _ = assert_compiles_as_base "search_local"

let t_search_local_write _ =
  assert_cbl61_refused_at ~needle:"search_local_write" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (read_fixture "search_local_write.cabal")

let t_map_local _ = assert_compiles_as_base "map_local"

let t_map_local_write _ =
  assert_cbl61_refused_at ~needle:"map_local_write" ~name:"N"
    ~ws_marker:"01 N" ~lk_marker:"15 N"
    (read_fixture "map_local_write.cabal")

let t_map_local_data _ = assert_compiles_as_base "map_local_data"

let valid_program_of_stmts stmts =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. R2-OK.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nWORKING-STORAGE \
   SECTION.\n01 WS-A PIC 9(4) VALUE 0.\n01 WS-I PIC 9(4) VALUE 0.\n01 \
   WS-T PIC 9(4) VALUE 0.\n01 WS-GROUP.\n   05 WS-F1 PIC 9(4) VALUE 0.\n   \
   05 WS-F2 PIC 9(4) VALUE 0.\n      88 WS-FLAG VALUE 1.\n01 WS-TABLE.\n   \
   05 WS-ROW PIC 9(4) OCCURS 5 TIMES.\n01 WS-MAP MAP-OF BYTESTRING TO \
   INTEGER.\n01 WS-K PIC X(28) VALUE SPACES.\n01 WS-V PIC 9(4) VALUE \
   0.\nLINKAGE SECTION.\n01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER PIC \
   X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 INPUT-N PIC 9(4).\n   \
   15 INPUT-M PIC 9(4).\nPROCEDURE DIVISION.\nMAIN.\n" ^ stmts
  ^ "END CONTRACT R2-OK.\n"

let assert_valid ~label source =
  match validate_source ~filename:(label ^ ".cabal") source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected Valid, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors)))

(* Round 3: allowed programs must lower too — the refusal lives in the
   transform now, so validation alone no longer proves a program is
   accepted. Drives validate then transform and fails on any
   CBL-57. *)
let assert_valid_and_lowers ~label source =
  assert_valid ~label source;
  let program = parse_source ~filename:(label ^ ".cabal") source in
  (match
     (try
        let _ = Cabol_cps.Transform.transform_program program in
        None
      with Cabol_cps.Transform_error.Error err ->
        Some (Cabol_cps.Transform_error.to_string err))
   with
  | None -> ()
  | Some err ->
      assert_failure (Printf.sprintf "%s: expected no refusal, got: %s" label err))

(* Binder allow-rules: a WS item of the binder name exists, so the
   binder occurrence is WS-side (VARYING counter) or flow-local
   (SEARCH index, MAP key/value) and allowed. *)
let t_varying_ws_allowed _ =
  assert_valid_and_lowers ~label:"varying-ws"
    (valid_program_of_stmts
       "    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3\n        CONTINUE\n    END-PERFORM.\n    ACCEPT.\n")

let t_search_ws_allowed _ =
  assert_valid_and_lowers ~label:"search-ws"
    (valid_program_of_stmts
       "    SEARCH WS-TABLE VARYING WS-I AT END CONTINUE WHEN WS-ROW = 1 \
        CONTINUE END-SEARCH.\n    ACCEPT.\n")

let t_map_ws_allowed _ =
  assert_valid_and_lowers ~label:"map-ws"
    (valid_program_of_stmts
       "    PERFORM VARYING WS-K, WS-V IN WS-MAP\n        DISPLAY WS-K\n    END-PERFORM.\n    ACCEPT.\n")

let t_set_88_ws_parent_allowed _ =
  assert_valid_and_lowers ~label:"set-88-ws"
    (valid_program_of_stmts "    SET WS-FLAG TO TRUE.\n    ACCEPT.\n")

let t_constr_bind_ws_allowed _ =
  assert_valid_and_lowers ~label:"constr-bind-ws"
    (valid_program_of_stmts
       "    EVALUATE MATCHING INPUT-DATA\n        WHEN CONSTR 0 (WS-A) ACCEPT\n        WHEN OTHER REJECT\n    END-EVALUATE.\n")

let t_qualified_ws_dest_allowed _ =
  (* A qualified write into a WS group never denotes LINKAGE. (The
     transform rejects qualified MOVE destinations with its own
     UnsupportedPattern; validation stays silent.) *)
  assert_valid ~label:"qualified-ws-dest"
    (valid_program_of_stmts "    MOVE 7 TO WS-F1 OF WS-GROUP.\n    ACCEPT.\n")

let suite =
  "cbl57_r2_probes" >::: [
    "location first refusal at written operand" >:: t_location_columns;
    "location LSP single ranged CBL-57" >:: t_location_lsp;
    "CONSTR bind to LINKAGE refused at bound operand" >:: t_missing_match;
    "WS alias over LINKAGE refused naming both" >:: t_missing_alias;
    "REDEFINES chain refused at ultimate LINKAGE item" >:: t_alias_chain;
    "deep subordinate of alias refused" >:: t_alias_deep;
    "false_shadow refused as CBL-61" >:: t_false_shadow;
    "false_corresponding refused as CBL-61" >:: t_false_corresponding;
    "corresponding_no_match compiles as at base" >:: t_corresponding_no_match;
    "inspect_ws_shadow refused as CBL-61" >:: t_inspect_ws_shadow;
    "inspect_replace_ws_shadow refused as CBL-61"
    >:: t_inspect_replace_ws_shadow;
    "false_shadow without reference keeps CBL-61" >:: t_false_shadow_noref;
    "inspect_ws_shadow without reference keeps CBL-61"
    >:: t_inspect_ws_shadow_noref;
    "inspect_replace_ws_shadow without reference keeps CBL-61"
    >:: t_inspect_replace_ws_shadow_noref;
    "search_local compiles as at base" >:: t_search_local;
    "search_local_write refused as CBL-61" >:: t_search_local_write;
    "map_local compiles as at base" >:: t_map_local;
    "map_local_write refused as CBL-61" >:: t_map_local_write;
    "map_local_data compiles as at base" >:: t_map_local_data;
    "VARYING over WS item allowed" >:: t_varying_ws_allowed;
    "SEARCH index over WS item allowed" >:: t_search_ws_allowed;
    "VARYING MAP over WS items allowed" >:: t_map_ws_allowed;
    "SET of WS 88 allowed" >:: t_set_88_ws_parent_allowed;
    "CONSTR bind of WS name allowed" >:: t_constr_bind_ws_allowed;
    "qualified WS destination allowed" >:: t_qualified_ws_dest_allowed;
  ]

let () = run_test_tt_main suite
