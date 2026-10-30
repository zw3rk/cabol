(** reg_CBL62_table_field — CBL-62: unsubscripted table-field references.

    Round-1 review (REVISE) found G1 breaks unsubscripted references to
    an OCCURS-group subordinate that worked at base
    ([lode/critical-review/cbl-data-array-remainder/REVIEW.md]).
    User decision: an unsubscripted reference to a table field is a
    located COMPILE ERROR (COBOL: an item under OCCURS needs a
    subscript). A "table field" is a data item described with OCCURS (a
    flat OCCURS leaf or an OCCURS group) or any item subordinate to one
    at any depth, in WORKING-STORAGE or LINKAGE. A reference to a table
    field WITHOUT a subscript at a position where the lowering reads or
    writes ONE element value is refused, located at the reference:

    [prog.cabol:22:10: error: [CBL-62] X is a table field (G OCCURS 3);
    use X(n)]

    Whole-table positions stay legal and unchanged: the SEARCH/SEARCH
    ALL table name, LENGTH OF, CONTAINS/IN, the DISPLAY trace of a
    table itself, the INSPECT tallying target, and subscripted element
    reads. Refusals point at the offending reference (an expression or
    recorded-operand span) and fall back to the statement span for
    bare statement operands; this is a correction of a wrong pin, not
    a weakening (the user decision says "located"). *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

(* ---------- harness (mirrors reg_CBL_data_array_remainder.ml) ---------- *)

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL62_table_field requires pluc on PATH; refusing to silently skip"

let compile_source ~label ~source level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      let cps, _synthetic_locs =
        Transform.transform_program_with_locations program
      in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        {
          program = cps;
          source_files =
            [ { path = label ^ ".cabol"; content = Some source } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let config =
        { (Backend.Backend_config.default ()) with optimization = level }
      in
      let outcome = Backend.Compile.compile_from_cps config input in
      match outcome.artifacts with
      | Some arts -> arts.Backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (Printf.sprintf "%s: compile failed: %s" label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string
                     outcome.diagnostics))))

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_cbl62_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_cbl62_" ".out" in
      let stderr_path = Filename.temp_file "reg_cbl62_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path)
                 (Filename.quote stderr_path))
          in
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(* Spending context whose datum is [datum_data] (UPLC Data text). *)
let spending_arg datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo datum_data

(* Datum for programs that never read LINKAGE. *)
let unused_datum_arg = spending_arg "Constr 0 [Constr 0 [I 0]]"

let check_accept ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0)

(* ---------- CLI + base helpers (used by CLI-based parity tests below) ---------- *)

let require_cli () =
  match Sys.getenv_opt "CABOL_REVIEW_CLI" with
  | Some exe when exe <> "" -> exe
  | _ ->
      assert_failure
        "reg_CBL62_table_field CLI tests require CABOL_REVIEW_CLI; \
         refusing to silently skip"

(* The base compiler is review-time evidence outside the repository.
   Without CABOL_MATRIX_BASE a base-compare test is reported as SKIPPED
   (visible in the OUnit summary), never as a pass. Review runs set
   CABOL_MATRIX_BASE and execute it. The base is main before lane 29,
   02e6dc552; see reg_CBL62_operand_matrix.ml. *)
let require_base () =
  match Sys.getenv_opt "CABOL_MATRIX_BASE" with
  | Some exe when exe <> "" -> exe
  | _ ->
      skip_if true
        "reg_CBL62_table_field base-compare check skipped: set \
         CABOL_MATRIX_BASE to the read-only base cabol.exe to run it";
      assert false

let write_temp_cabol ~label source =
  let path = Filename.temp_file label ".cabol" in
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc source);
  path

let run_cli exe args =
  let out_path = Filename.temp_file "reg_cbl62_cli_" ".out" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_path with Sys_error _ -> ())
    (fun () ->
      let cmd =
        String.concat " "
          (Filename.quote exe :: List.map Filename.quote args
         @ [ ">"; Filename.quote out_path; "2>&1" ])
      in
      let status = Sys.command cmd in
      (status, read_file out_path))

(* ---------- fixtures: line-list programs with computed body lines ---------- *)

(* Every body line is indented 7 spaces, so a single-line statement on
   body index [i] is located at [body_start + i]:7. *)
let build ~id ~ws ~linkage ~body =
  let header =
    [ "IDENTIFICATION DIVISION.";
      "CONTRACT-ID. " ^ id ^ ".";
      "SCRIPT-PURPOSE. SPENDING.";
      "ENVIRONMENT DIVISION.";
      "CONFIGURATION SECTION.";
      "COMPILER-TARGET. CARDANO-UPLC-V3.";
      "DATA DIVISION.";
      "WORKING-STORAGE SECTION." ]
  in
  let middle = [ "PROCEDURE DIVISION."; "MAIN-LOGIC." ] in
  let trailer = [ "END CONTRACT " ^ id ^ "." ] in
  let lines =
    header @ ws @ linkage @ middle
    @ List.map (fun s -> "       " ^ s) body
    @ trailer
  in
  let body_start =
    List.length header + List.length ws + List.length linkage
    + List.length middle + 1
  in
  (String.concat "\n" lines ^ "\n", body_start)

let linkage_unused =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 WS-LIMIT PIC 9(5)." ]

let linkage_lk_table =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 LK-DATUM.";
    "15 LK-I PIC 9(4) OCCURS 3 TIMES." ]

let ws_group_x =
  [ "01 G OCCURS 3 TIMES.";
    "05 X PIC 9(4) VALUE 7.";
    "01 N PIC 9(4)." ]

(* ---------- refusal assertion ---------- *)

let refuse_source ~label ~source =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      match
        (try
           let _ = Transform.transform_program_with_locations program in
           None
         with Transform_error.Error err -> Some err)
      with
      | None ->
          assert_failure
            (label ^ ": expected CBL-62 refusal, but compiled clean")
      | Some err -> err)

let check_cbl62 ~label ~field ~occurs ~count ~line ~col source =
  let expected =
    Printf.sprintf
      "error: [CBL-62] %s is a table field (%s OCCURS %d); use %s(n)"
      field occurs count field
  in
  match refuse_source ~label ~source with
  | Transform_error.Located (Some loc, msg) ->
      assert_equal ~msg:(label ^ " message") expected msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | Transform_error.Located (None, msg) ->
      assert_failure (label ^ ": CBL-62 without location: " ^ msg)
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

(* ---------- CBL-62 refusals with exact locations ---------- *)

(* Reviewer shape 1: unsubscripted subordinate at a condition. *)
let test_unindexed_x _ =
  let source, body_start =
    build ~id:"CBL62-UNINDEXED" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "IF X IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-unindexed" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:10 source

(* Reviewer shape 2: qualified form X OF G. *)
let test_qualified_x_of_g _ =
  let source, body_start =
    build ~id:"CBL62-QUALIFIED" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "IF X OF G IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-qualified" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:10 source

(* Reviewer shape 3: 88-level defined under the table field. *)
let test_88_under_x _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "88 READY VALUE 7.";
      "01 N PIC 9." ]
  in
  let source, body_start =
    build ~id:"CBL62-88" ~ws ~linkage:linkage_unused
      ~body:[ "IF READY ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-88" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:10 source

(* Reviewer shape 4: MOVE CORRESPONDING moves the leaves X without
   subscripts; the diagnostic names the first table-field leaf. *)
(* Single-binding rule (user decision 2026-10-27): X is declared under
   both G and H, so the corresponding-table source leaf is multiply-bound
   and never refused — the statement compiles exactly as base (compile +
   eval parity). A corresponding pair always names a leaf declared in
   both records, so this CBL-62 path only fires for multiply-bound
   names. *)
let test_move_corresponding _ =
  require_pluc ();
  let head = require_cli () in
  let base = require_base () in
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 H.";
      "05 X PIC 9 VALUE 8." ]
  in
  let source, _ =
    build ~id:"CBL62-MOVECORR" ~ws ~linkage:linkage_unused
      ~body:[ "MOVE CORRESPONDING G TO H." ]
  in
  let compile exe tag path =
    let out = Filename.temp_file "reg_cbl62_movecorr_" ".uplc" in
    let status, cli_out =
      run_cli exe [ "compile"; path; "-O"; "1"; "-o"; out ]
    in
    assert_bool
      (Printf.sprintf "cbl62 movecorr %s: expected exit 0, got %d: %s" tag
         status cli_out)
      (status = 0);
    out
  in
  let path = write_temp_cabol ~label:"cbl62_movecorr" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let base_uplc = compile base "staging" path in
      let head_uplc = compile head "HEAD" path in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove base_uplc with Sys_error _ -> ());
          (try Sys.remove head_uplc with Sys_error _ -> ()))
        (fun () ->
          let base_eval, _ = eval_uplc (read_file base_uplc) unused_datum_arg in
          let head_eval, _ = eval_uplc (read_file head_uplc) unused_datum_arg in
          assert_equal ~msg:"cbl62 movecorr eval parity" base_eval head_eval))

(* Controller control: flat OCCURS leaf. *)
let test_flat_leaf _ =
  let source, body_start =
    build ~id:"CBL62-FLAT" ~linkage:linkage_unused
      ~ws:[ "01 A PIC 9(4) OCCURS 3 TIMES VALUE 7." ]
      ~body:[ "IF A IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-flat" ~field:"A" ~occurs:"A" ~count:3
    ~line:body_start ~col:10 source

(* PIC X subordinate: the fault used to be "Expected bytestring". *)
let test_picx_subordinate _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC X(2) VALUE \"AB\"." ]
  in
  let source, body_start =
    build ~id:"CBL62-PICX" ~ws ~linkage:linkage_unused
      ~body:
        [ "IF FUNCTION EQUALS-BYTES(X, \"AB\") ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-picx" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:32 source

(* Nested tables name the nearest OCCURS item. *)
let test_nested_nearest _ =
  let ws =
    [ "01 G OCCURS 2 TIMES.";
      "05 H OCCURS 3 TIMES.";
      "10 Y PIC 9 VALUE 7." ]
  in
  let source, body_start =
    build ~id:"CBL62-NESTED" ~ws ~linkage:linkage_unused
      ~body:[ "IF Y IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-nested" ~field:"Y" ~occurs:"H" ~count:3
    ~line:body_start ~col:10 source

(* LINKAGE table field, unsubscripted. *)
let test_linkage_unindexed _ =
  let source, body_start =
    build ~id:"CBL62-LINKAGE" ~linkage:linkage_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "IF LK-I IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-linkage" ~field:"LK-I" ~occurs:"LK-I"
    ~count:3 ~line:body_start ~col:10 source

(* Rule order (controller decision, round-3 order): CBL-61 is checked
   first (program level). A name in both WORKING-STORAGE and LINKAGE
   that is also written refuses CBL-61, not CBL-57: exactly one
   diagnostic. *)
let test_ruleorder_cbl61_first _ =
  let linkage =
    [ "LINKAGE SECTION.";
      "01 SCRIPT-CONTEXT.";
      "05 FILLER PIC X(1).";
      "05 FILLER PIC X(1).";
      "05 SCRIPT-INFO.";
      "10 INPUT-DATA.";
      "15 WS-LIMIT PIC 9(5).";
      "05 DUP PIC 9(4)." ]
  in
  let ws = [ "01 DUP PIC 9(4)." ] in
  let source, _body_start =
    build ~id:"CBL62-RULEORDER61" ~ws ~linkage ~body:[ "MOVE 7 TO DUP." ]
  in
  (* Lane 39: the bare DUP write resolves first — CBL-77 (decision A4)
     precedes the program-level CBL-61 clash check. *)
  (match refuse_source ~label:"cbl62-ruleorder61" ~source with
  | Transform_error.AmbiguousName
      ( _loc,
        "DUP is ambiguous (DUP, DUP OF SCRIPT-CONTEXT); qualify it" ) ->
      ()
  | err ->
      assert_failure
        (Printf.sprintf "cbl62-ruleorder61: expected CBL-77, got: %s"
           (Transform_error.to_string err)));
  (* Twin without any DUP reference: the program-level CBL-61 fires.
     WS declaration line 9, LINKAGE line 17, both name column 3. *)
  let twin_source, _ =
    build ~id:"CBL62-RULEORDER61-Q" ~ws ~linkage ~body:[ "ACCEPT." ]
  in
  match refuse_source ~label:"cbl62-ruleorder61-q" ~source:twin_source with
  | Transform_error.DuplicateWsLinkage [ (loc, msg) ] ->
      assert_equal ~msg:"cbl62-ruleorder61 twin message"
        "DUP is declared in both WORKING-STORAGE (9:4) and LINKAGE \
         (17:4); rename one (an unqualified DUP is ambiguous)."
        msg;
      assert_equal ~msg:"cbl62-ruleorder61 twin file"
        "cbl62-ruleorder61-q.cabol" loc.filename;
      assert_equal ~msg:"cbl62-ruleorder61 twin line" 17 loc.line_start;
      assert_equal ~msg:"cbl62-ruleorder61 twin col" 3 loc.col_start
  | err ->
      assert_failure
        (Printf.sprintf
           "cbl62-ruleorder61 twin: expected exactly one CBL-61 refusal, got: %s"
           (Transform_error.to_string err))

(* Rule order: one operand that is BOTH a LINKAGE item write and an
   unsubscripted table field reports CBL-57 only — the write is illegal
   whether or not it is subscripted, and CBL-57 tells the real fix. *)
let test_ruleorder_linkage_write_is_cbl57 _ =
  let source, body_start =
    build ~id:"CBL62-RULEORDER57" ~linkage:linkage_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "MOVE 7 TO LK-I." ]
  in
  (* The written operand `LK-I` sits at 0-based column 17 of the body
     line (`       MOVE 7 TO LK-I.`). *)
  let expected_msg =
    "LK-I is a LINKAGE item (read-only transaction input); MOVE it \
     into a WORKING-STORAGE item and write that."
  in
  match refuse_source ~label:"cbl62-ruleorder57" ~source with
  | Transform_error.LinkageWrite (loc, msg) ->
      assert_equal ~msg:"cbl62-ruleorder57 message" expected_msg msg;
      assert_equal ~msg:"cbl62-ruleorder57 file"
        "cbl62-ruleorder57.cabol" loc.filename;
      assert_equal ~msg:"cbl62-ruleorder57 line" body_start loc.line_start;
      assert_equal ~msg:"cbl62-ruleorder57 col" 17 loc.col_start
  | err ->
      assert_failure
        (Printf.sprintf
           "cbl62-ruleorder57: expected CBL-57 only, got: %s"
           (Transform_error.to_string err))

(* Rule order: an unsubscripted LINKAGE table READ is CBL-62 (CBL-57
   covers writes only). The MOVE source resolves through
   [transform_operand], so the statement-span diagnostic fires — and no
   CBL-57. *)
let test_ruleorder_linkage_read_is_cbl62 _ =
  let source, body_start =
    build ~id:"CBL62-RULEORDER62" ~linkage:linkage_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "MOVE LK-I TO N." ]
  in
  check_cbl62 ~label:"cbl62-ruleorder62" ~field:"LK-I" ~occurs:"LK-I"
    ~count:3 ~line:body_start ~col:12 source

(* MOVE source and destination. *)
let test_move_source _ =
  let source, body_start =
    build ~id:"CBL62-MOVESRC" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "MOVE X TO N." ]
  in
  check_cbl62 ~label:"cbl62-movesrc" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:12 source

let test_move_dest _ =
  let source, body_start =
    build ~id:"CBL62-MOVEDEST" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "MOVE 9 TO X." ]
  in
  check_cbl62 ~label:"cbl62-movedest" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:17 source

(* Group MOVE over an OCCURS group names the group itself. *)
let test_group_move_occurs _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 H.";
      "05 Y PIC 9 VALUE 8." ]
  in
  let source, body_start =
    build ~id:"CBL62-GROUPMOVE" ~ws ~linkage:linkage_unused
      ~body:[ "MOVE G TO H." ]
  in
  check_cbl62 ~label:"cbl62-groupmove" ~field:"G" ~occurs:"G" ~count:3
    ~line:body_start ~col:12 source

(* Arithmetic destinations. *)
let test_add_dest _ =
  let source, body_start =
    build ~id:"CBL62-ADD" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "ADD 1 TO X." ]
  in
  check_cbl62 ~label:"cbl62-add" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:16 source

let test_compute_dest _ =
  let source, body_start =
    build ~id:"CBL62-COMPUTE" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "COMPUTE X = 1." ]
  in
  check_cbl62 ~label:"cbl62-compute" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:15 source

(* CALL ... RETURNING into a table field. *)
let test_call_returning _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 WS-B PIC X(8) VALUE \"abcdefgh\"." ]
  in
  let source, body_start =
    build ~id:"CBL62-CALLRET" ~ws ~linkage:linkage_unused
      ~body:[ "CALL \"sha256\" USING WS-B RETURNING X." ]
  in
  check_cbl62 ~label:"cbl62-callret" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:42 source

(* STRING / UNSTRING targets hold one value. *)
let test_string_target _ =
  let ws = [ "01 G OCCURS 3 TIMES."; "05 X PIC X(4)." ] in
  let source, body_start =
    build ~id:"CBL62-STRING" ~ws ~linkage:linkage_unused
      ~body:[ "STRING \"AB\" DELIMITED BY SIZE INTO X END-STRING." ]
  in
  check_cbl62 ~label:"cbl62-string" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:42 source

let test_unstring_target _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC X(4).";
      "01 WS-S PIC X(5) VALUE \"AB,CD\"." ]
  in
  let source, body_start =
    build ~id:"CBL62-UNSTRING" ~ws ~linkage:linkage_unused
      ~body:[ "UNSTRING WS-S DELIMITED BY \",\" INTO X END-UNSTRING." ]
  in
  check_cbl62 ~label:"cbl62-unstring" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:43 source

(* INSPECT needle and tallying counter are element positions; the
   target itself takes the whole table and stays legal (covered by the
   positive tests below). *)
let test_inspect_needle _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 WS-S PIC X(4) VALUE \"ABAB\".";
      "01 WS-C PIC 9 VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-INSPECT" ~ws ~linkage:linkage_unused
      ~body:[ "INSPECT WS-S TALLYING WS-C FOR ALL X." ]
  in
  check_cbl62 ~label:"cbl62-inspect" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:42 source

let test_inspect_tallying _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 0.";
      "01 WS-S PIC X(4) VALUE \"ABAB\".";
      "01 WS-N PIC X(1) VALUE \"A\"." ]
  in
  let source, body_start =
    build ~id:"CBL62-TALLY" ~ws ~linkage:linkage_unused
      ~body:[ "INSPECT WS-S TALLYING X FOR ALL WS-N." ]
  in
  check_cbl62 ~label:"cbl62-tally" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:29 source

(* EVALUATE subject is UnConstrData'd: one value. The subject's
   synthetic test node used to borrow the WHEN value span (col 23);
   since the Step-4 operand-span table the subject pre-check refuses
   at the subject operand itself (col 16) — a correction of a wrong
   pin to the offending reference, not a weakening. *)
let test_evaluate_subject _ =
  let source, body_start =
    build ~id:"CBL62-EVALSUBJ" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "EVALUATE X WHEN 7 ACCEPT WHEN OTHER REJECT END-EVALUATE." ]
  in
  check_cbl62 ~label:"cbl62-evalsubj" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:16 source

(* PERFORM UNTIL conditions point at the offending reference (the
   condition operand's own span), not the PERFORM statement. *)
let test_until_condition _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 I PIC 9 VALUE 4." ]
  in
  let source, body_start =
    build ~id:"CBL62-UNTIL" ~ws ~linkage:linkage_unused
      ~body:[ "PERFORM UNTIL X IS EQUAL TO 7 ADD 1 TO I END-PERFORM." ]
  in
  check_cbl62 ~label:"cbl62-until" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:21 source

(* ---------- round-2 review findings ---------- *)

(* Finding 1: a loop accumulator threaded for a table field still
   denotes that field's storage — the PERFORM-body write refuses at
   the destination operand. Base compiles and faults at runtime (Type
   mismatch: Expected integer constant); HEAD refuses. *)
let test_perform_body_accumulator _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 I PIC 9 VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-PERFBODY" ~ws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 ADD 1 TO X \
           END-PERFORM." ]
  in
  check_cbl62 ~label:"cbl62-perfbody" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:58 source

(* Finding 2a: a qualified reference classifies the RESOLVED
   declaration — X OF G (table) refuses. Base compiles and faults;
   HEAD refuses. *)

(* Single-binding rule (user decision 2026-10-27): X is declared twice
   (G.X and H.X), so X is multiply-bound and CBL-62 never fires for it in
   this program. It compiles exactly as base: both compilers accept the
   identical source. Compile parity only: HEAD binds the bare qualified
   read to the whole-column list while staging binds the scalar (the
   pre-existing G1 gap), so no eval assertion here. *)
let test_qualified_table_resolved _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 H.";
      "05 X PIC 9 VALUE 8." ]
  in
  let source, _ =
    build ~id:"CBL62-QTABLE" ~ws ~linkage:linkage_unused
      ~body:[ "IF X OF G IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let head = require_cli () in
  let base = require_base () in
  let path = write_temp_cabol ~label:"cbl62_qtable" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let compile exe tag =
        let out = Filename.temp_file "reg_cbl62_qtable_" ".uplc" in
        Fun.protect
          ~finally:(fun () -> try Sys.remove out with Sys_error _ -> ())
          (fun () ->
            let status, cli_out = run_cli exe [ "compile"; path; "-o"; out ] in
            assert_bool
              (Printf.sprintf "cbl62 qtable %s: expected exit 0, got %d: %s"
                 tag status cli_out)
              (status = 0))
      in
      compile head "HEAD";
      compile base "staging")

(* Finding 2b: X OF H (scalar) compiles and accepts as at base (the old
   code wrongly refused it naming G). *)
let test_qualified_scalar_compiles _ =
  require_pluc ();
  let ws =
    [ "01 H.";
      "05 X PIC 9 VALUE 8.";
      "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7." ]
  in
  let source, _ =
    build ~id:"CBL62-QSCALAR" ~ws ~linkage:linkage_unused
      ~body:[ "IF X OF H IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-qscalar" ~source Opt.O1 in
  check_accept ~label:"cbl62-qscalar" ~uplc ~arg:unused_datum_arg

let linkage_input_lk_table =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 LK-I PIC 9 OCCURS 3 TIMES." ]

(* Finding 2c: an unsubscripted LINKAGE table read through a qualified
   reference is CBL-62 (the old code compiled it and faulted on the
   list datum). *)
let test_lk_qualified_read _ =
  let source, body_start =
    build ~id:"CBL62-LKQREAD" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "MOVE LK-I OF INPUT-DATA TO N." ]
  in
  check_cbl62 ~label:"cbl62-lkqread" ~field:"LK-I" ~occurs:"LK-I"
    ~count:3 ~line:body_start ~col:12 source

(* Finding 2c, multi-level qualification. *)
let test_lk_multi_qualified_read _ =
  let source, body_start =
    build ~id:"CBL62-LKQMREAD" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "MOVE LK-I OF INPUT-DATA OF SCRIPT-CONTEXT TO N." ]
  in
  check_cbl62 ~label:"cbl62-lkqmread" ~field:"LK-I" ~occurs:"LK-I"
    ~count:3 ~line:body_start ~col:12 source

(* The whole-list LINKAGE datum shared by the finding-3 positives. *)
let whole_list_datum_arg =
  spending_arg "Constr 0 [List [I 7, I 7, I 7]]"

(* Finding 3: FUNCTION NULL-LIST takes the whole list — compiles and
   accepts as at base (the old code refused). *)
let test_whole_null_list _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-NULLLIST" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "IF FUNCTION NULL-LIST(LK-I) REJECT ELSE ACCEPT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-nulllist" ~source Opt.O1 in
  check_accept ~label:"cbl62-nulllist" ~uplc ~arg:whole_list_datum_arg

(* Finding 3: DISPLAY FUNCTION HEAD-LIST / TAIL-LIST trace the whole
   list — compile and accept as at base. *)
let test_whole_head_display _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-HEADISP" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "DISPLAY FUNCTION HEAD-LIST(LK-I)."; "ACCEPT." ]
  in
  let uplc = compile_source ~label:"cbl62-headisp" ~source Opt.O1 in
  check_accept ~label:"cbl62-headisp" ~uplc ~arg:whole_list_datum_arg

let test_whole_tail_display _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-TAILDISP" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "DISPLAY FUNCTION TAIL-LIST(LK-I)."; "ACCEPT." ]
  in
  let uplc = compile_source ~label:"cbl62-taildisp" ~source Opt.O1 in
  check_accept ~label:"cbl62-taildisp" ~uplc ~arg:whole_list_datum_arg

(* User decision 2026-10-26 ("whole table legal"): a FUNCTION
   parameter that accepts ANY Data value takes a whole table as one
   Data list. SERIALISE-DATA serialises any Data (here the CBOR of
   the list), each LIST-DATA item is consed as one Data value, and
   EQ-DATA compares any two Data — so all three compile and accept as
   at base (UPLC byte-identical to base, verified against the
   cb47f3f91-output base exe). *)
let test_whole_constr_fields _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-CONSTRF" ~linkage:linkage_input_lk_table
      ~ws:[ "01 D USAGE DATA." ]
      ~body:
        [ "MOVE FUNCTION CONSTR-DATA(0, LK-I) TO D."; "DISPLAY D.";
          "ACCEPT." ]
  in
  let uplc = compile_source ~label:"cbl62-constrf" ~source Opt.O1 in
  check_accept ~label:"cbl62-constrf" ~uplc ~arg:whole_list_datum_arg

let test_whole_serialise _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-SERIAL" ~linkage:linkage_input_lk_table
      ~ws:[ "01 B PIC X." ]
      ~body:
        [ "MOVE FUNCTION SERIALISE-DATA(LK-I) TO B.";
          "IF FUNCTION LENGTH-BYTES(B) > 0 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-serial" ~source Opt.O1 in
  check_accept ~label:"cbl62-serial" ~uplc ~arg:whole_list_datum_arg

let test_whole_list_data _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-LISTDATA" ~linkage:linkage_input_lk_table
      ~ws:[ "01 D USAGE DATA." ]
      ~body:
        [ "MOVE FUNCTION LIST-DATA(LK-I) TO D."; "DISPLAY D."; "ACCEPT." ]
  in
  let uplc = compile_source ~label:"cbl62-listdata" ~source Opt.O1 in
  check_accept ~label:"cbl62-listdata" ~uplc ~arg:whole_list_datum_arg

(* EQ-DATA takes any two Data: a whole table on both sides is one
   legal value each — compiles and accepts as at base (byte-identical;
   both sides compare the same list, so ACCEPT). *)
let test_whole_eq_data _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-EQDATA" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "IF FUNCTION EQ-DATA(LK-I, LK-I) ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-eqdata" ~source Opt.O1 in
  check_accept ~label:"cbl62-eqdata" ~uplc ~arg:whole_list_datum_arg

(* CALL USING classifies the same builtin parameter the same way:
   CALL "data-equals" takes any two Data, so whole tables on both
   sides compile and accept as at base (byte-identical; N = 1). *)
let test_whole_data_equals_call _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-DEQCALL" ~linkage:linkage_input_lk_table
      ~ws:[ "01 N PIC 9." ]
      ~body:
        [ "CALL \"data-equals\" USING LK-I LK-I RETURNING N.";
          "IF N = 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-deqcall" ~source Opt.O1 in
  check_accept ~label:"cbl62-deqcall" ~uplc ~arg:whole_list_datum_arg

(* WS-table variant (G1 subordinate list): SERIALISE-DATA of a whole
   WORKING-STORAGE table compiles and accepts. The lowering changed
   under G1 (the subordinate binds a UPLC list of Data, serialised
   here as one Data list via listData), so — like the matrix's
   group-subordinate whole slots — this pins new ACCEPT with base
   compiling, and no byte assert: base reads the pre-G1 scalar. *)
let test_whole_serialise_ws _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-SERIALWS"
      ~ws:
        [ "01 G OCCURS 3 TIMES.";
          "05 X PIC 9(4) VALUE 7.";
          "01 B PIC X." ]
      ~linkage:linkage_unused
      ~body:
        [ "MOVE FUNCTION SERIALISE-DATA(X) TO B.";
          "IF FUNCTION LENGTH-BYTES(B) > 0 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-serialws" ~source Opt.O1 in
  check_accept ~label:"cbl62-serialws" ~uplc ~arg:unused_datum_arg

(* Round-3 finding 4: a KData parameter that expects ONE Data value is
   an element position. LINKAGE D USAGE DATA OCCURS 3 holds
   [I 7, I 7, I 7] under the shared whole-list datum. *)
let linkage_input_d_table =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 D USAGE DATA OCCURS 3 TIMES." ]

(* UN-I-DATA(D) reads a list where one integer is expected: CBL-62.
   Base compiles and faults (unIData of a List); HEAD refuses. *)
let test_data_element_un_i _ =
  let source, body_start =
    build ~id:"CBL62-UNDATA" ~linkage:linkage_input_d_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "COMPUTE N = FUNCTION UN-I-DATA(D)." ]
  in
  check_cbl62 ~label:"cbl62-undata" ~field:"D" ~occurs:"D" ~count:3
    ~line:body_start ~col:38 source

(* UN-I-DATA(D(1)) is a subscripted element read: compiles and
   evaluates as at base (N = 7, ACCEPT). *)
let test_data_indexed_un_i _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-UNDATAI" ~linkage:linkage_input_d_table
      ~ws:[ "01 N PIC 9." ]
      ~body:
        [ "COMPUTE N = FUNCTION UN-I-DATA(D(1)).";
          "IF N = 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-undatai" ~source Opt.O1 in
  check_accept ~label:"cbl62-undatai" ~uplc ~arg:whole_list_datum_arg

(* FUNCTION VALUE-OF-MINT-ASSET(D, "") reads a list where one policy
   is expected: CBL-62 — the same classification as CALL USING below. *)
let test_data_element_mint _ =
  let source, body_start =
    build ~id:"CBL62-MINTD" ~linkage:linkage_input_d_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "COMPUTE N = FUNCTION VALUE-OF-MINT-ASSET(D, \"\")." ]
  in
  check_cbl62 ~label:"cbl62-mintd" ~field:"D" ~occurs:"D" ~count:3
    ~line:body_start ~col:48 source

(* CALL ... USING D "" classifies the same parameter the same way:
   CBL-62 (already refused before the restructure; pinned). *)
let test_data_call_mint _ =
  let source, body_start =
    build ~id:"CBL62-MINTCALL" ~linkage:linkage_input_d_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "CALL \"value-of-mint-asset\" USING D \"\" RETURNING N." ]
  in
  check_cbl62 ~label:"cbl62-mintcall" ~field:"D" ~occurs:"D" ~count:3
    ~line:body_start ~col:40 source

(* COUNT-SIGNATURES-IN signers need one key each: the signer is
   compared per-key against txInfo.signatories, so a whole table is
   an element position. Base compiles and faults (present = 1 with a
   never-matching whole-table signer rejects); HEAD refuses. *)
let test_data_element_signatures _ =
  let source, body_start =
    build ~id:"CBL62-SIGND" ~linkage:linkage_input_d_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "COMPUTE N = FUNCTION COUNT-SIGNATURES-IN(1, D)." ]
  in
  check_cbl62 ~label:"cbl62-signd" ~field:"D" ~occurs:"D" ~count:3
    ~line:body_start ~col:51 source

(* CALL ... USING 1 D classifies the same signer parameter the same
   way: CBL-62. *)
let test_data_call_signatures _ =
  let source, body_start =
    build ~id:"CBL62-SIGNCALL" ~linkage:linkage_input_d_table
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "CALL \"count-signatures-in\" USING 1 D RETURNING N." ]
  in
  check_cbl62 ~label:"cbl62-signcall" ~field:"D" ~occurs:"D" ~count:3
    ~line:body_start ~col:42 source

(* Round-3 finding 5: VALIDATE reads one value — a table timestamp is
   CBL-62. Base compiles and faults; HEAD refuses. *)
let test_validate_time_after_table _ =
  let source, body_start =
    build ~id:"CBL62-VALTIME"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_unused
      ~body:[ "VALIDATE TIME-RANGE IS AFTER X."; "ACCEPT." ]
  in
  check_cbl62 ~label:"cbl62-valtime" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:36 source

(* Round-3 finding 5: ASSERT lifts one Data value — a table operand is
   CBL-62. *)
let test_assert_value_table _ =
  let source, body_start =
    build ~id:"CBL62-ASSERTV"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_unused
      ~body:[ "ASSERT OUTPUT 0 HAS-VALUE X."; "ACCEPT." ]
  in
  check_cbl62 ~label:"cbl62-assertv" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:33 source

(* Round-3 finding 6: a dynamic CALL target under OCCURS is one
   bytestring value — CBL-62. Base compiles and faults; HEAD refuses. *)
let test_dynamic_call_target_table _ =
  let source, body_start =
    build ~id:"CBL62-CALLTGT"
      ~ws:
        [ "01 G OCCURS 3 TIMES.";
          "05 F PIC X(6) VALUE \"sha256\".";
          "01 B PIC X(32)." ]
      ~linkage:linkage_unused
      ~body:[ "CALL F USING \"AB\" RETURNING B."; "ACCEPT." ]
  in
  check_cbl62 ~label:"cbl62-calltgt" ~field:"F" ~occurs:"G" ~count:3
    ~line:body_start ~col:12 source

(* Finding 3, other side: element-typed FUNCTION parameters keep the
   check (ADD-INTEGER takes integers, not lists). *)
let test_function_scalar_param _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9(4) VALUE 7.";
      "01 N PIC 9 VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-FNSCALAR" ~ws ~linkage:linkage_unused
      ~body:[ "COMPUTE N = FUNCTION ADD-INTEGER(X, 1)."; "ACCEPT." ]
  in
  check_cbl62 ~label:"cbl62-fnscalar" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:40 source

(* Finding 4: SET into an unsubscripted table field refuses at the
   written operand. *)
let test_set_index_table _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7." ]
  in
  let source, body_start =
    build ~id:"CBL62-SET" ~ws ~linkage:linkage_unused
      ~body:[ "SET X TO 9." ]
  in
  check_cbl62 ~label:"cbl62-set" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:11 source

(* Finding 4: SET of an 88 under a table field writes one element of
   that field — located at the SET operand, naming the parent. *)
let test_set_88_table _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "88 READY VALUE 7." ]
  in
  let source, body_start =
    build ~id:"CBL62-SET88" ~ws ~linkage:linkage_unused
      ~body:[ "SET READY TO TRUE." ]
  in
  check_cbl62 ~label:"cbl62-set88" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:11 source

(* Finding 4: PERFORM VARYING with a table-field counter refuses at
   the counter operand. *)
let test_varying_counter_table _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9(4) VALUE 7.";
      "01 I PIC 9 VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-VARYING" ~ws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING X FROM 1 BY 1 UNTIL I > 0 MOVE 1 TO I \
           END-PERFORM." ]
  in
  check_cbl62 ~label:"cbl62-varying" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:23 source

(* Finding 4: FROM / BY operands are element positions located at
   their own spans. *)
let test_varying_from_table _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9(4) VALUE 7.";
      "01 I PIC 9 VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-VARYFROM" ~ws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM X BY 1 UNTIL I > 7 CONTINUE \
           END-PERFORM." ]
  in
  check_cbl62 ~label:"cbl62-varyfrom" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:30 source

let test_varying_by_table _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9(4) VALUE 7.";
      "01 I PIC 9 VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-VARYBY" ~ws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY X UNTIL I > 7 CONTINUE \
           END-PERFORM." ]
  in
  check_cbl62 ~label:"cbl62-varyby" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:35 source

(* Finding 4: DISPLAY of an unsubscripted subordinate reads one
   element — refused at the statement span (DISPLAY carries a bare
   operand). DISPLAY of a table itself stays legal (pinned above). *)
let test_display_element_table _ =
  let source, body_start =
    build ~id:"CBL62-DISPELEM" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "DISPLAY X." ]
  in
  check_cbl62 ~label:"cbl62-dispelem" ~field:"X" ~occurs:"G" ~count:3
    ~line:body_start ~col:15 source

(* Finding 5: the multiline IF — X at line 2 col 11, not the IF
   statement start. *)
let test_multiline_reference _ =
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9(4) VALUE 7.";
      "01 N PIC 9(4) VALUE 0." ]
  in
  let source, body_start =
    build ~id:"CBL62-MULTI" ~ws ~linkage:linkage_unused
      ~body:[ "IF N = 0 AND"; "    X = 7 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62 ~label:"cbl62-multi" ~field:"X" ~occurs:"G" ~count:3
    ~line:(body_start + 1) ~col:11 source

(* ---------- whole-table and subscripted positions still work ---------- *)

(* SEARCH over the table name never resolves an element. *)
let test_search_table _ =
  require_pluc ();
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 N PIC 9 VALUE 0." ]
  in
  let source, _ =
    build ~id:"CBL62-SEARCH" ~ws ~linkage:linkage_unused
      ~body:
        [ "SEARCH G WHEN X(G_IDX) = 7 MOVE 1 TO N END-SEARCH.";
          "IF N IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-search" ~source Opt.O1 in
  check_accept ~label:"cbl62-search" ~uplc ~arg:unused_datum_arg

(* LENGTH OF opens the whole list. *)
let test_length_of _ =
  require_pluc ();
  let ws =
    [ "01 A PIC 9 OCCURS 3 TIMES VALUE 7.";
      "01 N PIC 9 VALUE 0." ]
  in
  let source, _ =
    build ~id:"CBL62-LENGTH" ~ws ~linkage:linkage_unused
      ~body:
        [ "COMPUTE N = LENGTH OF A.";
          "IF N IS EQUAL TO 3 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-length" ~source Opt.O1 in
  check_accept ~label:"cbl62-length" ~uplc ~arg:unused_datum_arg

(* CONTAINS scans the whole list. *)
let test_contains _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-CONTAINS" ~linkage:linkage_unused
      ~ws:[ "01 A PIC 9 OCCURS 3 TIMES VALUE 7." ]
      ~body:[ "IF A CONTAINS 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-contains" ~source Opt.O1 in
  check_accept ~label:"cbl62-contains" ~uplc ~arg:unused_datum_arg

(* DISPLAY traces the whole list value. *)
let test_display_table _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-DISPLAY" ~linkage:linkage_unused
      ~ws:[ "01 A PIC 9 OCCURS 3 TIMES VALUE 7." ]
      ~body:[ "DISPLAY A."; "ACCEPT." ]
  in
  let uplc = compile_source ~label:"cbl62-display" ~source Opt.O1 in
  check_accept ~label:"cbl62-display" ~uplc ~arg:unused_datum_arg

(* INSPECT TALLYING counts over the whole table (NUMS = 7,11,7,5,7). *)
let test_inspect_table_target _ =
  require_pluc ();
  let ws =
    [ "01 NUMS PIC 9(5) OCCURS 5 TIMES VALUE ZERO.";
      "01 WS-COUNT PIC 9(5) VALUE ZERO.";
      "01 WS-NEEDLE PIC 9(5) VALUE 7." ]
  in
  let source, _ =
    build ~id:"CBL62-INSPTGT" ~ws ~linkage:linkage_unused
      ~body:
        [ "MOVE 7 TO NUMS(1).";
          "MOVE 11 TO NUMS(2).";
          "MOVE 7 TO NUMS(3).";
          "MOVE 5 TO NUMS(4).";
          "MOVE 7 TO NUMS(5).";
          "INSPECT NUMS TALLYING WS-COUNT FOR ALL WS-NEEDLE.";
          "IF WS-COUNT IS NOT EQUAL TO 3 REJECT ELSE ACCEPT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-insptgt" ~source Opt.O1 in
  check_accept ~label:"cbl62-insptgt" ~uplc ~arg:unused_datum_arg

(* Subscripted element reads and writes still evaluate. *)
let test_indexed_read_write _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-INDEXED" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:
        [ "MOVE X(2) TO N.";
          "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-indexed" ~source Opt.O1 in
  check_accept ~label:"cbl62-indexed" ~uplc ~arg:unused_datum_arg

(* PERFORM VARYING with subscripted access is unaffected. *)
let test_perform_varying_indexed _ =
  require_pluc ();
  let ws =
    [ "01 G OCCURS 3 TIMES.";
      "05 X PIC 9 VALUE 7.";
      "01 N PIC 9 VALUE 0.";
      "01 I PIC 9 VALUE 0." ]
  in
  let source, _ =
    build ~id:"CBL62-VARYING" ~ws ~linkage:linkage_unused
      ~body:
        [ "PERFORM VARYING I FROM 1 BY 1 UNTIL I IS GREATER THAN 3";
          "    MOVE X(I) TO N";
          "END-PERFORM.";
          "IF N IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-varying" ~source Opt.O1 in
  check_accept ~label:"cbl62-varying" ~uplc ~arg:unused_datum_arg

(* ---------- CLI routes: same text and location ---------- *)

let cli_fixture_source () =
  let source, body_start =
    build ~id:"CBL62-CLI" ~ws:ws_group_x ~linkage:linkage_unused
      ~body:[ "IF X IS EQUAL TO 7 ACCEPT ELSE REJECT END-IF." ]
  in
  (source, body_start)

let test_cli_routes _ =
  let exe = require_cli () in
  let source, line = cli_fixture_source () in
  let path = write_temp_cabol ~label:"cbl62_cli" source in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let base = Filename.basename path in
      (* Lane 36 round 4 (D4): printed columns are 1-based. *)
      let expected =
        Printf.sprintf
          "%s:%d:11: error: [CBL-62] X is a table field (G OCCURS 3); \
           use X(n)"
          base line
      in
      let check ~route status out =
        assert_bool
          (Printf.sprintf "cbl62 cli %s: expected nonzero exit, got %d" route
             status)
          (status <> 0);
        assert_bool
          (Printf.sprintf "cbl62 cli %s: expected %S in %S" route expected
             out)
          (let n = String.length expected
           and h = String.length out in
           let rec go i =
             if i + n > h then false
             else if String.sub out i n = expected then true
             else go (i + 1)
           in
           go 0)
      in
      let uplc_path = Filename.temp_file "cbl62_cli_" ".uplc" in
      Fun.protect
        ~finally:(fun () ->
          try Sys.remove uplc_path with Sys_error _ -> ())
        (fun () ->
          let status, out =
            run_cli exe [ "compile"; path; "-O"; "1"; "-o"; uplc_path ]
          in
          check ~route:"compile" status out;
          let status, out = run_cli exe [ "cps"; path ] in
          check ~route:"cps" status out;
          let status, out = run_cli exe [ "run"; path ] in
          check ~route:"run" status out;
          let status, out = run_cli exe [ "blueprint"; path ] in
          check ~route:"blueprint" status out);
      (* Batch names the file twice (its own prefix plus the
         diagnostic), but the located core is identical. *)
      let dir = Filename.temp_file "cbl62_batch_" "" in
      Sys.remove dir;
      Unix.mkdir dir 0o700;
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove (Filename.concat dir base) with Sys_error _ -> ());
          (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
        (fun () ->
          let dest = Filename.concat dir base in
          let oc = open_out_bin dest in
          Fun.protect
            ~finally:(fun () -> close_out_noerr oc)
            (fun () -> output_string oc source);
          let outdir = Filename.concat dir "out" in
          Unix.mkdir outdir 0o700;
          let status, out =
            run_cli exe
              [ "batch"; Filename.concat dir "*.cabol"; "--output-dir";
                outdir ]
          in
          assert_bool "cbl62 cli batch: expected nonzero exit" (status <> 0);
          assert_bool
            (Printf.sprintf "cbl62 cli batch: expected %S in %S" expected out)
            (let n = String.length expected
             and h = String.length out in
             let rec go i =
               if i + n > h then false
               else if String.sub out i n = expected then true
               else go (i + 1)
             in
             go 0)))

(* ---------- R4 binding-kind pins ---------- *)

let check_cbl62_dyn ~label ~field ~occurs ~line ~col source =
  let expected =
    Printf.sprintf
      "error: [CBL-62] %s is a variable-length table (%s OCCURS DYNAMIC); \
       use %s(n)"
      field occurs field
  in
  match refuse_source ~label ~source with
  | Transform_error.Located (Some loc, msg) ->
      assert_equal ~msg:(label ^ " message") expected msg;
      assert_equal ~msg:(label ^ " file") (label ^ ".cabol") loc.filename;
      assert_equal ~msg:(label ^ " line") line loc.line_start;
      assert_equal ~msg:(label ^ " col") col loc.col_start
  | Transform_error.Located (None, msg) ->
      assert_failure (label ^ ": CBL-62 without location: " ^ msg)
  | err ->
      assert_failure
        (label ^ ": wrong error kind: " ^ Transform_error.to_string err)

let linkage_input_d_dynamic =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 D USAGE DATA OCCURS DYNAMIC." ]

(* R4 finding 5: UN-I-DATA over a LINKAGE DYNAMIC list refuses with
   the DYNAMIC message (no static count). *)
let test_dynamic_linkage_element _ =
  let source, body_start =
    build ~id:"CBL62-DYNLK" ~linkage:linkage_input_d_dynamic
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "COMPUTE N = FUNCTION UN-I-DATA(D)." ]
  in
  check_cbl62_dyn ~label:"cbl62-dynlk" ~field:"D" ~occurs:"D"
    ~line:body_start ~col:38 source

(* R4 finding 5: a WS DYNAMIC item refuses at an element position with
   the DYNAMIC message. *)
let test_dynamic_ws_element _ =
  let source, body_start =
    build ~id:"CBL62-DYNWS" ~linkage:linkage_unused
      ~ws:[ "01 X PIC 9 OCCURS DYNAMIC."; "01 N PIC 9 VALUE 0." ]
      ~body:[ "IF X IS EQUAL TO 0 ACCEPT ELSE REJECT END-IF." ]
  in
  check_cbl62_dyn ~label:"cbl62-dynws" ~field:"X" ~occurs:"X"
    ~line:body_start ~col:10 source

(* R4 finding 5, precedence: a WS DYNAMIC STRING target is CBL-62,
   ahead of the CBL-63 shape rule. *)
let test_dynamic_string_target _ =
  let source, body_start =
    build ~id:"CBL62-DYNSTR" ~linkage:linkage_unused
      ~ws:[ "01 X PIC X OCCURS DYNAMIC." ]
      ~body:[ "STRING \"A\" INTO X END-STRING." ]
  in
  check_cbl62_dyn ~label:"cbl62-dynstr" ~field:"X" ~occurs:"X"
    ~line:body_start ~col:23 source

(* R4 finding 1: the group-REDEFINES subordinate shadows the table —
   reads the scalar extraction, compiles and ACCEPTs. *)
(* Lane 39: the group-REDEFINES scalar X shares its name with the
   G.X table field, so the bare read is CBL-77 (user decision
   2026-10-30). The qualified variant is covered by the matrix twin
   MX-R4-GROUPREDEF-Q. *)
let test_group_redefines_scalar _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-GROUPREDEF"
      ~ws:
        [ "01 BASE-N PIC 9 VALUE 8.";
          "01 REC REDEFINES BASE-N.";
          "05 X PIC 9.";
          "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_unused
      ~body:[ "IF X IS EQUAL TO 8 ACCEPT ELSE REJECT END-IF." ]
  in
  (* User decision 2026-10-30b: G1(b) refuses the duplicate WS
     name at the declaration (was: bare-X reference refusal). *)
  match refuse_source ~label:"cbl62-groupredef" ~source with
  | Transform_error.AmbiguousName
      (_, "X is also declared as a group-REDEFINES item (X OF REC); rename one") ->
      ()
  | err ->
      assert_failure
        (Printf.sprintf "cbl62-groupredef: expected CBL-77, got: %s"
           (Transform_error.to_string err))

let linkage_input_d_plain =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA.";
    "15 D USAGE DATA." ]

(* R4 finding 3: the pattern-bound name shadows the WS table field —
   the bound scalar is read, compiles and ACCEPTs. *)
let test_pattern_bound_reads _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-PATBIND"
      ~ws:[ "01 G OCCURS 3 TIMES."; "05 X PIC 9 VALUE 7." ]
      ~linkage:linkage_input_d_plain
      ~body:
        [ "EVALUATE MATCHING D WHEN CONSTR 0 (X) IF X IS EQUAL TO 8 \
           ACCEPT ELSE REJECT END-IF WHEN OTHER REJECT END-EVALUATE." ]
  in
  let uplc = compile_source ~label:"cbl62-patbind" ~source Opt.O1 in
  check_accept ~label:"cbl62-patbind" ~uplc
    ~arg:(spending_arg "Constr 0 [Constr 0 [I 8]]")

(* R4 finding 2, qualifier-dropping VALIDATE: the bare scalar reads —
   compiles (the deadline misses the harness range, rc 6, same as the
   reviewer probe on both compilers). *)
(* Lane 39: the qualifier-dropping VALIDATE reads the bare name, and
   X is declared twice — so it is CBL-77 (user decision 2026-10-30).
   The single-X twin is covered by the matrix twin
   MX-R4-QVALTIME-Q. *)
let test_qualifier_dropping_validate _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-QDROPVAL"
      ~ws:
        [ "01 G OCCURS 3 TIMES.";
          "05 X PIC 9 VALUE 7.";
          "01 H.";
          "05 X PIC 9 VALUE 8." ]
      ~linkage:linkage_unused
      ~body:[ "VALIDATE TIME-RANGE IS AFTER X OF G."; "ACCEPT." ]
  in
  match refuse_source ~label:"cbl62-qdropval" ~source with
  | Transform_error.AmbiguousName
      (_, "X is ambiguous (X OF G, X OF H); qualify it") ->
      ()
  | err ->
      assert_failure
        (Printf.sprintf "cbl62-qdropval: expected CBL-77, got: %s"
           (Transform_error.to_string err))

let linkage_input_data_occurs_root =
  [ "LINKAGE SECTION.";
    "01 SCRIPT-CONTEXT.";
    "05 FILLER PIC X(1).";
    "05 FILLER PIC X(1).";
    "05 SCRIPT-INFO.";
    "10 INPUT-DATA OCCURS 3 TIMES.";
    "15 X PIC 9 VALUE 7." ]

(* R4 finding 4: the exploded OCCURS root at an element position
   refuses, naming the root itself. *)
let test_exploded_root_element _ =
  let source, body_start =
    build ~id:"CBL62-EXPROOT" ~linkage:linkage_input_data_occurs_root
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "COMPUTE N = FUNCTION ADD-INTEGER(INPUT-DATA, 1).";
              "ACCEPT." ]
  in
  check_cbl62 ~label:"cbl62-exproot" ~field:"INPUT-DATA"
    ~occurs:"INPUT-DATA" ~count:3 ~line:body_start ~col:40 source

(* R4 finding 4, whole position: NULL-LIST over the exploded root
   compiles and ACCEPTs. *)
let test_exploded_root_whole _ =
  require_pluc ();
  let source, _ =
    build ~id:"CBL62-EXPROOTW" ~linkage:linkage_input_data_occurs_root
      ~ws:[ "01 N PIC 9." ]
      ~body:[ "IF FUNCTION NULL-LIST(INPUT-DATA) REJECT ELSE ACCEPT END-IF." ]
  in
  let uplc = compile_source ~label:"cbl62-exprootw" ~source Opt.O1 in
  check_accept ~label:"cbl62-exprootw" ~uplc
    ~arg:
      (spending_arg "List [Constr 0 [I 7], Constr 0 [I 7], Constr 0 [I 7]]")

let suite =
  "reg_CBL62_table_field"
  >::: [ "unindexed X is CBL-62" >:: test_unindexed_x;
         "X OF G is CBL-62" >:: test_qualified_x_of_g;
         "88 under X is CBL-62" >:: test_88_under_x;
         "MOVE CORRESPONDING with duplicate X compiles as base"
         >:: test_move_corresponding;
         "flat OCCURS leaf is CBL-62" >:: test_flat_leaf;
         "PIC X subordinate is CBL-62" >:: test_picx_subordinate;
         "nested tables name nearest OCCURS" >:: test_nested_nearest;
         "LINKAGE table field is CBL-62" >:: test_linkage_unindexed;
         "rule order: CBL-61 first" >:: test_ruleorder_cbl61_first;
         "rule order: LINKAGE write is CBL-57 only"
         >:: test_ruleorder_linkage_write_is_cbl57;
         "rule order: LINKAGE read is CBL-62"
         >:: test_ruleorder_linkage_read_is_cbl62;
         "MOVE source is CBL-62" >:: test_move_source;
         "MOVE destination is CBL-62" >:: test_move_dest;
         "group MOVE over OCCURS is CBL-62" >:: test_group_move_occurs;
         "ADD destination is CBL-62" >:: test_add_dest;
         "COMPUTE destination is CBL-62" >:: test_compute_dest;
         "CALL RETURNING is CBL-62" >:: test_call_returning;
         "STRING target is CBL-62" >:: test_string_target;
         "UNSTRING target is CBL-62" >:: test_unstring_target;
         "INSPECT needle is CBL-62" >:: test_inspect_needle;
         "INSPECT tallying is CBL-62" >:: test_inspect_tallying;
         "EVALUATE subject is CBL-62" >:: test_evaluate_subject;
         "UNTIL condition is CBL-62 at reference" >:: test_until_condition;
         "PERFORM-body accumulator is CBL-62" >:: test_perform_body_accumulator;
         "X OF G with duplicate X compiles as base"
        >:: test_qualified_table_resolved;
         "X OF H scalar still compiles" >:: test_qualified_scalar_compiles;
         "LINKAGE qualified read is CBL-62" >:: test_lk_qualified_read;
         "LINKAGE multi-qualified read is CBL-62"
         >:: test_lk_multi_qualified_read;
         "FUNCTION NULL-LIST takes whole list" >:: test_whole_null_list;
         "DISPLAY HEAD-LIST takes whole list" >:: test_whole_head_display;
         "DISPLAY TAIL-LIST takes whole list" >:: test_whole_tail_display;
         "CONSTR-DATA fields take whole list" >:: test_whole_constr_fields;
         "SERIALISE-DATA takes whole table" >:: test_whole_serialise;
         "LIST-DATA items take whole table" >:: test_whole_list_data;
         "EQ-DATA takes whole tables" >:: test_whole_eq_data;
         "CALL data-equals takes whole tables"
         >:: test_whole_data_equals_call;
         "WS SERIALISE-DATA takes whole table"
         >:: test_whole_serialise_ws;
         "UN-I-DATA(D) is CBL-62" >:: test_data_element_un_i;
         "UN-I-DATA(D(1)) still works" >:: test_data_indexed_un_i;
         "FUNCTION VALUE-OF-MINT-ASSET(D) is CBL-62"
         >:: test_data_element_mint;
         "CALL USING D classifies the same parameter"
         >:: test_data_call_mint;
         "FUNCTION COUNT-SIGNATURES-IN(1, D) is CBL-62"
         >:: test_data_element_signatures;
         "CALL USING 1 D classifies the same signer"
         >:: test_data_call_signatures;
         "VALIDATE timestamp table is CBL-62"
         >:: test_validate_time_after_table;
         "ASSERT table operand is CBL-62" >:: test_assert_value_table;
         "dynamic CALL target table is CBL-62"
         >:: test_dynamic_call_target_table;
         "element-typed FUNCTION params keep check"
         >:: test_function_scalar_param;
         "SET index is CBL-62" >:: test_set_index_table;
         "SET 88 under table is CBL-62" >:: test_set_88_table;
         "VARYING counter is CBL-62" >:: test_varying_counter_table;
         "VARYING FROM is CBL-62 at reference" >:: test_varying_from_table;
         "VARYING BY is CBL-62 at reference" >:: test_varying_by_table;
         "DISPLAY of subordinate is CBL-62" >:: test_display_element_table;
         "multiline IF points at reference" >:: test_multiline_reference;
         "SEARCH table name still works" >:: test_search_table;
         "LENGTH OF still works" >:: test_length_of;
         "CONTAINS still works" >:: test_contains;
         "DISPLAY table still works" >:: test_display_table;
         "INSPECT table target still works" >:: test_inspect_table_target;
         "subscripted read/write still works" >:: test_indexed_read_write;
         "PERFORM VARYING indexed still works"
         >:: test_perform_varying_indexed;
         "CLI routes share text and location" >:: test_cli_routes;
         "DYNAMIC linkage element is CBL-62" >:: test_dynamic_linkage_element;
         "DYNAMIC WS element is CBL-62" >:: test_dynamic_ws_element;
         "DYNAMIC STRING target is CBL-62" >:: test_dynamic_string_target;
         "group-REDEFINES scalar compiles" >:: test_group_redefines_scalar;
         "pattern-bound name reads the shadow" >:: test_pattern_bound_reads;
         "qualifier-dropping VALIDATE reads bare" >:: test_qualifier_dropping_validate;
         "exploded root element is CBL-62" >:: test_exploded_root_element;
         "exploded root whole compiles" >:: test_exploded_root_whole;
       ]

let () = run_test_tt_main suite
