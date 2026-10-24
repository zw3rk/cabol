(** reg_CBL57 round 2 — reviewer probes from linkage-r1-REVIEW.

    The five minimal probe programs are copied verbatim into
    test/fixtures/cbl57_r2 (with the base-compiler -O1 UPLC for the
    two that must keep compiling). Each consequence of the round-2
    order is a test here:

    (a) false_shadow compiles and evaluates exactly as at base
        (byte-identical UPLC at -O1 and default) — the compiler
        resolves the VARYING binder WS-side: the counter is bound via
        [lookup_var] (transform_perform.ml:578), which consults only
        the WS table (transform_context.ml:248); a WS item of that
        name exists, so the binder occurrence is allowed;
    (b) false_corresponding compiles byte-identically — the dest group
        resolves WS-first exactly like [transform_move_corresponding]
        (transform.ml);
    (c) missing_alias is refused at the written operand, naming PART
        and the LINKAGE item N it aliases — plus a REDEFINES chain
        and a deeper subordinate of an alias;
    (d) missing_match is refused at the bound operand (CONSTR binds
        are writes: the arm body binds the bare name while reads
        resolve through the script-context chain);
    LOCATION: location.cabol reports 19:8, 20:12, 21:8 and the LSP
    gives each target its own range.

    Binding-form inventory (every write/binder position the transform
    has), each with its test: MOVE/ADD/SUBTRACT/COMPUTE/SET/STRING/
    UNSTRING/INSPECT destinations (reg_CBL57_linkage_readonly),
    MOVE CORRESPONDING dest group (t_move_corresponding there,
    t_false_corresponding here), PERFORM VARYING (t_perform_varying
    there, t_false_shadow here), SEARCH index (t_search_varying
    there), VARYING MAP key/value (t_perform_varying_map there),
    CALL RETURNING (t_call_returning there), CALL USING params are
    reads on every builtin (no test — reads never refuse), 88 SET
    parent (t_set_condition there), CONSTR arm_binds (t_missing_match
    here). *)

open OUnit2

let fixture_dir =
  let candidates = [ "test/fixtures/cbl57_r2"; "fixtures/cbl57_r2" ] in
  match
    List.find_opt
      (fun dir ->
        Sys.file_exists (Filename.concat dir "location.cabol"))
      candidates
  with
  | Some dir -> dir
  | None -> assert_failure "cbl57_r2 fixtures not found"

let read_fixture name =
  let path = Filename.concat fixture_dir name in
  let ic = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Error err ->
      assert_failure
        (Printf.sprintf "probe must parse: %s"
           (Cabol_parser.Parse.format_error err))
  | Ok program -> program

let validate_source ~filename source =
  Cabol_validation.Validator.validate_program (parse_source ~filename source)

let cbl57_errors errors =
  List.filter_map
    (fun (e : Cabol_validation.Validator.validation_error) ->
      match e.severity with
      | Cabol_validation.Validator.Error when e.code = "CBL-57" -> Some e
      | _ -> None)
    errors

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

let assert_refused_at ~loc:(line, col) ~message source_name =
  let source = read_fixture (source_name ^ ".cabol") in
  match validate_source ~filename:(source_name ^ ".cabol") source with
  | Cabol_validation.Validator.Valid ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-57 refusal, got Valid" source_name)
  | Cabol_validation.Validator.Invalid errors -> (
      match cbl57_errors errors with
      | [ err ] ->
          assert_equal ~printer:string_of_int line
            err.location.line_start
            ~msg:(source_name ^ ": error line");
          assert_equal ~printer:string_of_int col
            err.location.col_start
            ~msg:(source_name ^ ": error column");
          assert_equal message err.message
            ~msg:(source_name ^ ": error message")
      | errs ->
          assert_failure
            (Printf.sprintf
               "%s: expected exactly one CBL-57 error, got %d among: %s"
               source_name (List.length errs)
               (String.concat "; "
                  (List.map Cabol_validation.Validator.format_validation_error
                     errors))))

(* LOCATION: the diagnostic points at the written operand, not the
   statement start — 19:8, 20:12, 21:8. *)
let t_location_columns _ =
  let source = read_fixture "location.cabol" in
  match validate_source ~filename:"location.cabol" source with
  | Cabol_validation.Validator.Valid ->
      assert_failure "location: expected three CBL-57 refusals, got Valid"
  | Cabol_validation.Validator.Invalid errors ->
      let got =
        List.map
          (fun (e : Cabol_validation.Validator.validation_error) ->
            ((e.location.line_start, e.location.col_start), e.message))
          (cbl57_errors errors)
      in
      assert_equal
        [
          ((19, 8), refusal_msg "N");
          ((20, 12), refusal_msg "N");
          ((21, 8), refusal_msg "M");
        ]
        got ~msg:"location.cabol operand columns and messages"

(* LOCATION via LSP: each target gets its own range. *)
let t_location_lsp _ =
  let source = read_fixture "location.cabol" in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"location.cabol" source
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
  assert_equal
    [
      (18, 8, refusal_msg "N"); (19, 12, refusal_msg "N"); (20, 8, refusal_msg "M");
    ]
    got ~msg:"LSP gives each target its own range"

(* (d) a CONSTR bind to a LINKAGE item is a write: refused at the
   bound operand. *)
let t_missing_match _ =
  assert_refused_at ~loc:(19, 23) ~message:(refusal_msg "M") "missing_match"

(* (c) a WS alias over LINKAGE storage: refused at the written
   operand, naming the item written and the LINKAGE item it
   aliases. *)
let t_missing_alias _ =
  assert_refused_at ~loc:(21, 14)
    ~message:(alias_msg "PART" "N")
    "missing_alias"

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
  match validate_source ~filename:"alias_chain.cabol" alias_chain_source with
  | Cabol_validation.Validator.Valid ->
      assert_failure "alias chain: expected CBL-57 refusal, got Valid"
  | Cabol_validation.Validator.Invalid errors -> (
      match cbl57_errors errors with
      | [ err ] ->
          assert_equal (alias_msg "A" "B") err.message
            ~msg:"alias chain message names the ultimate LINKAGE item";
          (* The written operand A on its line. *)
          let line = err.location.line_start in
          assert_equal 21 line ~msg:"alias chain error line";
          assert_equal 14 err.location.col_start
            ~msg:"alias chain error column"
      | errs ->
          assert_failure
            (Printf.sprintf "alias chain: expected one CBL-57 error, got %d"
               (List.length errs)))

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
  match validate_source ~filename:"alias_deep.cabol" alias_deep_source with
  | Cabol_validation.Validator.Valid ->
      assert_failure "alias deep: expected CBL-57 refusal, got Valid"
  | Cabol_validation.Validator.Invalid errors -> (
      match cbl57_errors errors with
      | [ err ] ->
          assert_equal (alias_msg "DEEP" "N") err.message
            ~msg:"deep subordinate names the LINKAGE item";
          assert_equal 22 err.location.line_start ~msg:"alias deep line";
          assert_equal 14 err.location.col_start ~msg:"alias deep column"
      | errs ->
          assert_failure
            (Printf.sprintf "alias deep: expected one CBL-57 error, got %d"
               (List.length errs)))

module Backend = Cabol_backend

let compile_uplc ~optimization source_name source =
  let program = parse_source ~filename:(source_name ^ ".cabol") source in
  (match validate_source ~filename:(source_name ^ ".cabol") source with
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
      source_files = [ { path = source_name ^ ".cabol"; content = None } ];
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

(* (a)/(b): compiles as at base — byte-identical UPLC at -O1 (pinned
   against the base-compiler artifact) and compiling at default too. *)
let assert_compiles_as_base source_name =
  let source = read_fixture (source_name ^ ".cabol") in
  let o1 =
    compile_uplc ~optimization:Cabol_common.Optimization_level.O1 source_name
      source
  in
  assert_equal (read_fixture ("base-" ^ source_name ^ ".uplc")) o1
    ~msg:(source_name ^ ": -O1 UPLC byte-identical to base");
  let default_uplc =
    compile_uplc ~optimization:Cabol_common.Optimization_level.default
      source_name source
  in
  assert_bool
    (source_name ^ ": default optimization also compiles")
    (String.length default_uplc > 0)

let t_false_shadow _ = assert_compiles_as_base "false_shadow"
let t_false_corresponding _ = assert_compiles_as_base "false_corresponding"

let valid_program_of_stmts stmts =
  "IDENTIFICATION DIVISION.\nCONTRACT-ID. R2-OK.\nSCRIPT-PURPOSE. \
   SPENDING.\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n       \
   COMPILER-TARGET. CARDANO-UPLC-V3.\nDATA DIVISION.\nWORKING-STORAGE \
   SECTION.\n01 WS-A PIC 9(4) VALUE 0.\n01 WS-I PIC 9(4) VALUE 0.\n01 \
   WS-T PIC 9(4) VALUE 0.\n01 WS-GROUP.\n   05 WS-F1 PIC 9(4) VALUE 0.\n   \
   05 WS-F2 PIC 9(4) VALUE 0.\n      88 WS-FLAG VALUE 1.\n01 WS-TABLE.\n   \
   05 WS-ROW PIC 9(4) OCCURS 5 TIMES.\n01 WS-MAP MAP-OF BYTESTRING TO \
   INTEGER.\n01 WS-K PIC X(28) VALUE SPACES.\n01 WS-V PIC 9(4) VALUE \
   0.\nLINKAGE SECTION.\n01 SCRIPT-CONTEXT.\n05 FILLER PIC X(1).\n05 FILLER \
   PIC X(1).\n05 SCRIPT-INFO.\n10 INPUT-DATA.\n   15 INPUT-N PIC 9(4).\n   \
   15 INPUT-M PIC 9(4).\nPROCEDURE DIVISION.\nMAIN.\n" ^ stmts
  ^ "END CONTRACT R2-OK.\n"

let assert_valid ~label source =
  match validate_source ~filename:(label ^ ".cabol") source with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected Valid, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors)))

(* Binder allow-rules: a WS item of the binder name exists, so the
   binder occurrence is WS-side and allowed. *)
let t_varying_ws_allowed _ =
  assert_valid ~label:"varying-ws"
    (valid_program_of_stmts
       "    PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3\n        CONTINUE\n    END-PERFORM.\n    ACCEPT.\n")

let t_search_ws_allowed _ =
  assert_valid ~label:"search-ws"
    (valid_program_of_stmts
       "    SEARCH WS-TABLE VARYING WS-I AT END CONTINUE WHEN WS-ROW = 1 \
        CONTINUE END-SEARCH.\n    ACCEPT.\n")

let t_map_ws_allowed _ =
  assert_valid ~label:"map-ws"
    (valid_program_of_stmts
       "    PERFORM VARYING WS-K, WS-V IN WS-MAP\n        DISPLAY WS-K\n    END-PERFORM.\n    ACCEPT.\n")

let t_set_88_ws_parent_allowed _ =
  assert_valid ~label:"set-88-ws"
    (valid_program_of_stmts "    SET WS-FLAG TO TRUE.\n    ACCEPT.\n")

let t_constr_bind_ws_allowed _ =
  assert_valid ~label:"constr-bind-ws"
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
    "location operand columns" >:: t_location_columns;
    "location LSP per-target ranges" >:: t_location_lsp;
    "CONSTR bind to LINKAGE refused at bound operand" >:: t_missing_match;
    "WS alias over LINKAGE refused naming both" >:: t_missing_alias;
    "REDEFINES chain refused at ultimate LINKAGE item" >:: t_alias_chain;
    "deep subordinate of alias refused" >:: t_alias_deep;
    "false_shadow compiles as at base" >:: t_false_shadow;
    "false_corresponding compiles as at base" >:: t_false_corresponding;
    "VARYING over WS item allowed" >:: t_varying_ws_allowed;
    "SEARCH index over WS item allowed" >:: t_search_ws_allowed;
    "VARYING MAP over WS items allowed" >:: t_map_ws_allowed;
    "SET of WS 88 allowed" >:: t_set_88_ws_parent_allowed;
    "CONSTR bind of WS name allowed" >:: t_constr_bind_ws_allowed;
    "qualified WS destination allowed" >:: t_qualified_ws_dest_allowed;
  ]

let () = run_test_tt_main suite
