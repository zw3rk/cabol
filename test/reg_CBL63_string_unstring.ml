(** Lane 31 (user decision 2026-10-26): COBOL STRING/UNSTRING
    (CBL-63/64/65 compile-time rules; D1-D3 runtime semantics).

    Representation (verified against src/cps/transform.ml): a PIC X(n)
    VALUE literal is stored verbatim as bytes (a non-empty literal
    whose byte length differs from the width is a strict compile
    error), and MOVE to an X(n) scalar is a verbatim rebind with no
    padding or truncation. The tests below pin verbatim results in
    that same representation (GOBACK RETURNING + pluc hex), so later
    comparisons and MOVEs behave as they do for a MOVE. [n] is always
    the declared PIC width.

    Semantics pinned here: DELIMITED BY SIZE / delimiter / grouping
    (a sourceless source takes the next source's delimiter; a trailing
    group is SIZE); WITH POINTER start and pointer update; UNSTRING
    earliest-match with first-listed tie-break; receivers after the end
    of the data unchanged; leftover source continues; TALLYING adds;
    overflow (bad start pointer, target overrun) rejects; UNSTRING
    pointer past the source's runtime length rejects; large gaps fill
    in chunks; the scanner evaluates each length once. Compile-time:
    CBL-63 (byte-slot target/receiver), CBL-64 (integer pointer large
    enough for size + 1, PIC-less items known-integer only), CBL-65
    (integer tally, same PIC-less rule); CBL-57 LINKAGE and CBL-61
    unchanged.

    Before/after evidence: at the base commit cb47f3f91 the WITH
    POINTER / TALLYING / DELIMITED BY clauses are ignored (the old
    lowering replaces the target with the plain concatenation and
    splits on the first delimiter only), so every POINTER/TALLYING/
    non-SIZE test below fails there and passes at this HEAD (see the
    lane report for the captured base outputs).

    Lane 31 R2 adds 12 tests (47 total), lane 36 R2 adds 4 CBL-68
    refusal pins (51 total): the UNSTRING runtime-length
    range check (short source rejects, long source scans from the
    pointer), the PIC-less known-integer rule (integer VALUE
    pointer/tally work — since lane 45 G1 including USAGE BINARY
    with an integer VALUE, which holds an integer; alphanumeric
    VALUE, missing VALUE, and byte-binding USAGE BINARY refuse with
    the exact located CBL-64/65 message), the
    large-gap completion (pointer and full bytes), and the O3
    scanner-cost pin (static length sites and CPU/mem ceilings).
    Every value/reject/refusal test fails at cb47f3f91 (old lowering
    accepts, miscomputes, or compiles-then-faults) and passes at this
    HEAD; the cost pin is new capability (base has no scanner — its
    O3 numbers are in the comment). *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL63_string_unstring requires pluc on PATH; refusing to pass \
       without the real evaluator"

(* Lower through the real pipeline: parse, validate (must be clean —
   validation runs first in every subcommand), CPS transform, then
   backend compile to UPLC text at the requested level. *)
let compile_source ~label ~source level =
  let program =
    match Parse.parse_string ~filename:(label ^ ".cabol") source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: parse error: %s" label
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
   | Validator.Valid -> ()
   | Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "%s: expected clean validation, got: %s" label
            (String.concat "; "
               (List.map Validator.format_validation_error errors))));
  let cps, _synthetic_locs =
    Cir_fixture.lower_with_locations program
  in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps;
      source_files =
        [ { path = label ^ ".cabol"; content = Some source } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    }
  in
  let config =
    { (Cabol_backend.Backend_config.default ()) with optimization = level }
  in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  match outcome.artifacts with
  | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
  | None ->
      assert_failure
        (Printf.sprintf "%s: compile failed: %s" label
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 outcome.diagnostics)))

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
  let uplc_path = Filename.temp_file "reg_cbl63_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_cbl63_" ".out" in
      let stderr_path = Filename.temp_file "reg_cbl63_" ".err" in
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
          (status, read_file stdout_path ^ read_file stderr_path)))

let count_sub needle haystack =
  let n = String.length needle in
  let h = String.length haystack in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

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

(* Datum for programs that never read LINKAGE: the INPUT-DATA shape
   the preamble walk expects, value unused. *)
let unused_datum_arg = spending_arg "Constr 0 [Constr 0 [I 0]]"

let prog ~id ~ws ~linkage body =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s
%s
       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s
       END CONTRACT %s.
|}
    id ws linkage body id

(* The compiled program must return exactly the expected CEK value
   text, e.g. "(con bytestring #4142)" or "(con integer 5)". *)
let check_value ~label ~uplc ~arg ~expect =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected value %s (status 0), got status %d out %s"
       label expect status
       (String.sub out 0 (min 300 (String.length out))))
    (status = 0 && count_sub expect out > 0)

(* The compiled program must fail in the script's own error term
   (overflow / bad pointer), not in a builtin type mismatch — the
   same bar as the other runtime-rejection tests. *)
let check_reject ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected REJECT (status <> 0), got %d out %s"
       label status
       (String.sub out 0 (min 200 (String.length out))))
    (status <> 0);
  assert_bool
    (Printf.sprintf
       "%s: reject must be the script error term, not a type mismatch, \
        got %s" label
       (String.sub out 0 (min 200 (String.length out))))
    (count_sub "Type mismatch" out = 0 && count_sub "Expected " out = 0);
  assert_bool
    (Printf.sprintf "%s: reject must reach the script error term, got %s"
       label
       (String.sub out 0 (min 200 (String.length out))))
    (count_sub "Encountered error term" out > 0)

(* 1-based line, 0-based column of [needle] at/after [start] — the
   lexer reports a token where it starts. Mirrors the CBL-57 refusal
   test so lane-31 locations pin the same way. *)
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

(* Lower [source] and return the first lane-31 refusal: validation
   must be clean first (validation runs first in every subcommand and
   ignores STRING/UNSTRING shapes, so any refusal here comes from the
   transform's CBL-63/64/65 checks). *)
let lower_string_rule ~needle source =
  let program =
    match Parse.parse_string ~filename:"lane31.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" needle
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
   | Validator.Valid -> ()
   | Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
            needle
            (String.concat "; "
               (List.map Validator.format_validation_error errors))));
  match
    (try
       let _ = Cir_fixture.lower program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.StringRule (loc, code, message)) ->
       Some (loc, code, message)
    | Cabol_cps.Transform_error.Error err ->
        assert_failure
          (Printf.sprintf "%s: expected lane-31 refusal, got: %s" needle
             (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected lane-31 refusal, the program lowered" needle)
  | Some refusal -> refusal

(* The program must be refused with [code] naming [name] at its
   written operand (the [name] occurrence at/after [needle]), with
   exactly [message]. *)
let assert_string_refused ~needle ~name ~code ~message source =
  let stmt_idx = index_after source 0 needle + String.length needle in
  let expected_line, expected_col =
    line_col_of source (index_after source stmt_idx name)
  in
  let loc, actual_code, actual_message = lower_string_rule ~needle source in
  (* D4 (user decision 2026-10-27): Transform_error.to_string prints
     1-based columns. *)
  let expected_full =
    Printf.sprintf "lane31.cabol:%d:%d: error: [%s] %s" expected_line
      (expected_col + 1)
      code message
  in
  let actual_full =
    Cabol_cps.Transform_error.to_string
      (Cabol_cps.Transform_error.StringRule (loc, actual_code, actual_message))
  in
  assert_equal ~msg:(needle ^ ": located refusal") expected_full actual_full

(* Same shape for the CBL-57 LINKAGE probes: the refusal must still be
   a LINKAGE write refusal at the operand, not a lane-31 rule. *)
let assert_linkage_refused ~needle ~name ~message source =
  let stmt_idx = index_after source 0 needle + String.length needle in
  let expected_line, expected_col =
    line_col_of source (index_after source stmt_idx name)
  in
  let program =
    match Parse.parse_string ~filename:"lane31.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" needle
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
   | Validator.Valid -> ()
   | Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "%s: expected clean validation, got: %s" needle
            (String.concat "; "
               (List.map Validator.format_validation_error errors))));
  match
    (try
       let _ = Cir_fixture.lower program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.LinkageWrite (loc, actual_message)) ->
       Some (loc, actual_message)
    | Cabol_cps.Transform_error.Error err ->
        assert_failure
          (Printf.sprintf "%s: expected CBL-57 refusal, got: %s" needle
             (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected CBL-57 refusal, the program lowered" needle)
  | Some (loc, actual_message) ->
      assert_equal ~msg:(needle ^ ": error line") expected_line
        loc.Cabol_common.Ast.line_start;
      assert_equal ~msg:(needle ^ ": error column") expected_col
        loc.Cabol_common.Ast.col_start;
      assert_equal ~msg:(needle ^ ": error message") message actual_message

(* A STRING/UNSTRING program ending in GOBACK RETURNING, compiled at
   O1 and O3, evaluated with the real pluc (fail closed when absent). *)
let check_value_both ~label ~ws ~linkage ~stmts ~arg ~expect =
  require_pluc ();
  let source = prog ~id:"LANE31" ~ws ~linkage stmts in
  List.iter
    (fun level ->
      let uplc = compile_source ~label ~source level in
      check_value ~label:(label ^ " @O") ~uplc ~arg ~expect)
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let check_reject_both ~label ~ws ~linkage ~stmts ~arg =
  require_pluc ();
  let source = prog ~id:"LANE31" ~ws ~linkage stmts in
  List.iter
    (fun level ->
      let uplc = compile_source ~label ~source level in
      check_reject ~label:(label ^ " @O") ~uplc ~arg)
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let ws_out6 = "       01 OUT PIC X(6) VALUE \"------\".\n"
let no_linkage = ""

(* User example D1/D2: WITH POINTER start and update. *)
let test_string_pointer_value _ =
  check_value_both ~label:"string-pointer-out"
    ~ws:("       01 P PIC 9(2) VALUE 3.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #2d2d41422d2d)"

let test_string_pointer_update _ =
  check_value_both ~label:"string-pointer-p"
    ~ws:("       01 P PIC 9(2) VALUE 3.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING P.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 5)"

(* Plain concatenation keeps unwritten tail bytes. *)
let test_string_basic_concat _ =
  check_value_both ~label:"string-basic"
    ~ws:ws_out6 ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41422d2d2d2d)"

(* Grouping: a source without its own DELIMITED BY takes the next
   source's delimiter (both SIZE here). *)
let test_string_grouping_size _ =
  check_value_both ~label:"string-grouping"
    ~ws:
      ("       01 A PIC X(2) VALUE \"XY\".\n"
     ^ "       01 B PIC X(2) VALUE \"12\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING A B DELIMITED BY SIZE INTO OUT
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #585931322d2d)"

(* User example D2: DELIMITED BY a literal transfers the head. *)
let test_string_delimited_literal _ =
  check_value_both ~label:"string-delimited"
    ~ws:
      ("       01 NAMEV PIC X(8) VALUE \"BOB SMIT\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING NAMEV DELIMITED BY " " INTO OUT
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #424f422d2d2d)"

(* A delimiter that never occurs transfers the whole source. *)
let test_string_delimiter_absent _ =
  check_value_both ~label:"string-no-delim"
    ~ws:ws_out6 ~linkage:no_linkage
    ~stmts:
      {|           STRING "ABC" DELIMITED BY "Z" INTO OUT
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4142432d2d2d)"

(* Multi-byte delimiters match whole. *)
let test_string_multichar_delimiter _ =
  check_value_both ~label:"string-multichar"
    ~ws:ws_out6 ~linkage:no_linkage
    ~stmts:
      {|           STRING "AABBCC" DELIMITED BY "BB" INTO OUT
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41412d2d2d2d)"

(* A current value shorter than the start position: the gap counts as
   spaces. The empty VALUE is legal (the strict PIC-width check skips
   empty literals). *)
let test_string_gap_is_spaces _ =
  check_value_both ~label:"string-gap"
    ~ws:
      ("       01 P PIC 9(2) VALUE 3.\n"
     ^ "       01 OUT PIC X(6) VALUE \"\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #20204142)"

(* Tail bytes past the written region are preserved; the pointer ends
   exactly at n + 1 without rejecting (end position 7 = limit). *)
let test_string_tail_preserved _ =
  check_value_both ~label:"string-tail"
    ~ws:("       01 P PIC 9(2) VALUE 5.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #2d2d2d2d4142)"

(* The pointer at the last position: one byte fits. *)
let test_string_last_position_fits _ =
  check_value_both ~label:"string-last-pos"
    ~ws:
      ("       01 P PIC 9(2) VALUE 4.\n"
     ^ "       01 OUT PIC X(4) VALUE \"----\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "A" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #2d2d2d41)"

let ws_unstring_xy =
  "       01 X PIC X(5) VALUE \"XXXXX\".\n       01 Y PIC X(5) VALUE \"YYYYY\".\n"

(* User example D1/D2: split with TALLYING IN; leftover continues. *)
let test_unstring_basic_x _ =
  check_value_both ~label:"unstring-x"
    ~ws:(ws_unstring_xy ^ "       01 T PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,B,C" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING X.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41)"

let test_unstring_basic_y _ =
  check_value_both ~label:"unstring-y"
    ~ws:(ws_unstring_xy ^ "       01 T PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,B,C" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING Y.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #42)"

let test_unstring_tally_counts _ =
  check_value_both ~label:"unstring-tally"
    ~ws:(ws_unstring_xy ^ "       01 T PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,B,C" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING T.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 2)"

(* TALLYING IN adds to a nonzero start value. *)
let test_unstring_tally_adds _ =
  check_value_both ~label:"unstring-tally-add"
    ~ws:(ws_unstring_xy ^ "       01 T PIC 9(2) VALUE 7.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,B,C" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING T.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 9)"

(* Several delimiters: earliest match wins; at a tie the first listed
   wins. "A,,B" with "," OR ",,": "," matches at 1 and advances one,
   so Y is empty (",, " would have taken Y = "B"). *)
let test_unstring_multi_delim_tie _ =
  check_value_both ~label:"unstring-tie-y"
    ~ws:(ws_unstring_xy ^ "       01 T PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,,B" DELIMITED BY "," OR ",," INTO X Y TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING Y.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #)"

let test_unstring_multi_delim_tally _ =
  check_value_both ~label:"unstring-tie-tally"
    ~ws:(ws_unstring_xy ^ "       01 T PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,,B" DELIMITED BY "," OR ",," INTO X Y TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING T.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 2)"

(* Adjacent delimiters yield an empty field, not a skip. *)
let test_unstring_adjacent _ =
  check_value_both ~label:"unstring-adjacent"
    ~ws:
      (ws_unstring_xy ^ "       01 Z PIC X(5) VALUE \"ZZZZZ\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,,C" DELIMITED BY "," INTO X Y Z
           END-UNSTRING.
           GOBACK RETURNING Z.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #43)"

(* Receivers after the end of the data are NOT changed. *)
let test_unstring_receiver_unchanged _ =
  check_value_both ~label:"unstring-unchanged"
    ~ws:
      ("       01 X PIC X(5) VALUE \"XXXXX\".\n"
     ^ "       01 Y PIC X(2) VALUE \"QQ\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A" DELIMITED BY "," INTO X Y
           END-UNSTRING.
           GOBACK RETURNING Y.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #5151)"

(* No delimiter match: the receiver takes the rest; later receivers
   stay unchanged. *)
let test_unstring_no_match_rest _ =
  check_value_both ~label:"unstring-nomatch"
    ~ws:
      ("       01 X PIC X(5) VALUE \"XXXXX\".\n"
     ^ "       01 Y PIC X(2) VALUE \"QQ\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "ABC" DELIMITED BY "," INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #414243)"

(* WITH POINTER starts the scan mid-source; the pointer ends at start
   + examined. P = 3 on "A,B,C": X = "B", Y = "C", P = 6. *)
let test_unstring_pointer_scan _ =
  check_value_both ~label:"unstring-ptr-x"
    ~ws:
      (ws_unstring_xy
     ^ "       01 SRC PIC X(5) VALUE \"A,B,C\".\n"
     ^ "       01 P PIC 9(2) VALUE 3.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING SRC DELIMITED BY "," INTO X Y WITH POINTER P
           END-UNSTRING.
           GOBACK RETURNING X.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #42)"

let test_unstring_pointer_update _ =
  check_value_both ~label:"unstring-ptr-p"
    ~ws:
      (ws_unstring_xy
     ^ "       01 SRC PIC X(5) VALUE \"A,B,C\".\n"
     ^ "       01 P PIC 9(2) VALUE 3.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING SRC DELIMITED BY "," INTO X Y WITH POINTER P
           END-UNSTRING.
           GOBACK RETURNING P.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 6)"

(* Multi-byte delimiters split whole. *)
let test_unstring_multichar_delimiter _ =
  check_value_both ~label:"unstring-multichar"
    ~ws:ws_unstring_xy ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "AABBCC" DELIMITED BY "BB" INTO X Y
           END-UNSTRING.
           GOBACK RETURNING Y.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4343)"

(* Overflow (D3): sources that do not fit reject. User example: 6
   bytes into X(4). *)
let test_string_overflow_rejects _ =
  check_reject_both ~label:"string-overflow"
    ~ws:"       01 OUT4 PIC X(4).\n" ~linkage:no_linkage
    ~stmts:
      {|           STRING "ABCDEF" DELIMITED BY SIZE INTO OUT4
           END-STRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* A starting pointer of 0 rejects. *)
let test_string_pointer_zero_rejects _ =
  check_reject_both ~label:"string-ptr-zero"
    ~ws:("       01 P PIC 9(2) VALUE 0.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* A starting pointer past the target rejects (n + 1 = 7 for X(6)). *)
let test_string_pointer_past_end_rejects _ =
  check_reject_both ~label:"string-ptr-past"
    ~ws:("       01 P PIC 9(2) VALUE 7.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* Two bytes with one space left reject. *)
let test_string_two_bytes_one_space_rejects _ =
  check_reject_both ~label:"string-no-room"
    ~ws:
      ("       01 P PIC 9(2) VALUE 4.\n"
     ^ "       01 OUT PIC X(4) VALUE \"----\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* UNSTRING with pointer 0 rejects. *)
let test_unstring_pointer_zero_rejects _ =
  check_reject_both ~label:"unstring-ptr-zero"
    ~ws:
      (ws_unstring_xy
     ^ "       01 SRC PIC X(5) VALUE \"A,B,C\".\n"
     ^ "       01 P PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING SRC DELIMITED BY "," INTO X Y WITH POINTER P
           END-UNSTRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* UNSTRING with the pointer past the source rejects. *)
let test_unstring_pointer_past_source_rejects _ =
  check_reject_both ~label:"unstring-ptr-past"
    ~ws:
      (ws_unstring_xy
     ^ "       01 SRC PIC X(5) VALUE \"A,B,C\".\n"
     ^ "       01 P PIC 9(2) VALUE 6.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING SRC DELIMITED BY "," INTO X Y WITH POINTER P
           END-UNSTRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* CBL-63: a STRING target must be an elementary alphanumeric item —
   never a silent wrong value for a numeric target. *)
let test_cbl63_string_target_numeric _ =
  let source =
    prog ~id:"LANE31"
      ~ws:("       01 NUM PIC 9(4) VALUE 0.\n" ^ ws_out6)
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           STRING "AB" DELIMITED BY SIZE INTO NUM
           END-STRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"STRING" ~name:"NUM" ~code:"CBL-63"
    ~message:
      "STRING INTO target NUM must be an elementary alphanumeric (PIC X) \
       item: it is declared as PIC 9(4)."
    source

(* CBL-63: an UNSTRING receiver must be one too (groups refused). *)
let test_cbl63_unstring_receiver_group _ =
  let source =
    prog ~id:"LANE31"
      ~ws:
        ("       01 GRP.\n       05 F1 PIC X(2) VALUE \"AB\".\n"
       ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n")
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           UNSTRING "A,B" DELIMITED BY "," INTO GRP X
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"UNSTRING" ~name:"GRP" ~code:"CBL-63"
    ~message:
      "UNSTRING receiver GRP must be an elementary alphanumeric (PIC X) \
       item: it is a group item."
    source

(* CBL-64: a WITH POINTER item must be an integer item. *)
let test_cbl64_pointer_alphanumeric _ =
  let source =
    prog ~id:"LANE31"
      ~ws:("       01 P PIC X(4) VALUE \"AAAA\".\n" ^ ws_out6)
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"POINTER" ~name:"P" ~code:"CBL-64"
    ~message:
      "STRING pointer P must be an integer item large enough to hold 7 \
       (target size 6 + 1): it is declared as PIC X(4)."
    source

(* CBL-64: ... large enough to hold size + 1 (the ISO rule). A PIC
   9(1) holds at most 9; the X(9) target needs 10. *)
let test_cbl64_pointer_too_small _ =
  let source =
    prog ~id:"LANE31"
      ~ws:
        ("       01 P PIC 9(1) VALUE 1.\n"
       ^ "       01 OUT PIC X(9) VALUE \"---------\".\n")
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"POINTER" ~name:"P" ~code:"CBL-64"
    ~message:
      "STRING pointer P (PIC 9(1)) holds at most 9 but must hold 10 \
       (target size 9 + 1): use PIC 9(2) or larger."
    source

(* CBL-65: a TALLYING IN item must be an integer item. *)
let test_cbl65_tally_alphanumeric _ =
  let source =
    prog ~id:"LANE31"
      ~ws:(ws_unstring_xy ^ "       01 T PIC X(4) VALUE \"AAAA\".\n")
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           UNSTRING "A,B" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"TALLYING" ~name:"T" ~code:"CBL-65"
    ~message:
      "UNSTRING TALLYING IN counter T must be an integer item: it is \
       declared as PIC X(4)."
    source

let linkage_for_lane31 =
  {|
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 INPUT-DATA.
          15 INPUT-P PIC 9(4).
          15 INPUT-T PIC 9(4).
|}

(* CBL-57 stays: a LINKAGE pointer is still refused as a LINKAGE
   write, not a lane-31 rule. *)
let test_cbl57_linkage_pointer _ =
  let source =
    prog ~id:"LANE31" ~ws:ws_out6 ~linkage:linkage_for_lane31
              {|       MAIN-LOGIC.
           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER INPUT-P
           END-STRING.
           ACCEPT.
|}
  in
  assert_linkage_refused ~needle:"POINTER" ~name:"INPUT-P"
    ~message:
      "INPUT-P is a LINKAGE item (read-only transaction input); MOVE it \
       into a WORKING-STORAGE item and write that."
    source

(* CBL-57 stays for the tally too. *)
let test_cbl57_linkage_tally _ =
  let source =
    prog ~id:"LANE31" ~ws:ws_unstring_xy ~linkage:linkage_for_lane31
              {|       MAIN-LOGIC.
           UNSTRING "A,B" DELIMITED BY "," INTO X Y TALLYING IN INPUT-T
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_linkage_refused ~needle:"TALLYING" ~name:"INPUT-T"
    ~message:
      "INPUT-T is a LINKAGE item (read-only transaction input); MOVE it \
       into a WORKING-STORAGE item and write that."
    source

(* Lane 31 R2 finding 1: the UNSTRING range check uses the source
   value's runtime byte length, never the declared width (MOVE stores
   PIC X values verbatim). A short current value rejects a pointer
   past it; a long current value scans from the pointer. *)
(* CBL-68 (lane 36 R2): the short run-time value arrives through a
   variable MOVE (exempt from the width rule); the literal form is a
   compile error pinned by test_cbl68_unstring_short_source below. *)
let test_unstring_short_source_rejects _ =
  check_reject_both ~label:"unstring-short-src"
    ~ws:
      ("       01 SRC PIC X(6) VALUE \"ABCDEF\".\n"
     ^ "       01 TWO PIC X(2) VALUE \"AB\".\n"
     ^ "       01 X PIC X(2) VALUE \"xx\".\n"
     ^ "       01 P PIC 9(3) VALUE 4.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           MOVE TWO TO SRC.
           UNSTRING SRC DELIMITED BY "," INTO X WITH POINTER P
           END-UNSTRING.
           ACCEPT.
|}
    ~arg:unused_datum_arg

(* CBL-68 (lane 36 R2): the long run-time value arrives through a
   variable MOVE (exempt from the width rule); the literal form is a
   compile error pinned by test_cbl68_unstring_long_source below. *)
let test_unstring_long_source_value _ =
  check_value_both ~label:"unstring-long-src"
    ~ws:
      ("       01 SRC PIC X(2) VALUE \"AB\".\n"
     ^ "       01 SIX PIC X(6) VALUE \"ABCDEF\".\n"
     ^ "       01 X PIC X(2) VALUE \"xx\".\n"
     ^ "       01 P PIC 9(3) VALUE 4.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           MOVE SIX TO SRC.
           UNSTRING SRC DELIMITED BY "," INTO X WITH POINTER P
           END-UNSTRING.
           GOBACK RETURNING X.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #444546)"

(* Lane 31 R2 finding 2: a PIC-less item with an integer VALUE is a
   known-integer pointer/tally (the compiler binds it to an integer,
   exactly as scalar_default does). *)
let test_string_picless_int_pointer _ =
  check_value_both ~label:"string-picless-int-ptr"
    ~ws:("       01 P VALUE 3.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "A" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #2d2d412d2d2d)"

let test_unstring_picless_int_tally _ =
  check_value_both ~label:"unstring-picless-int-tally"
    ~ws:
      ("       01 X PIC X(2) VALUE \"xx\".\n" ^ "       01 T VALUE 5.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING "A,B" DELIMITED BY "," INTO X TALLYING IN T
           END-UNSTRING.
           GOBACK RETURNING T.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 6)"

(* ... while an alphanumeric VALUE, a missing VALUE, or a
   byte-binding USAGE BINARY (no integer VALUE) binds bytes and is
   refused with the located CBL-64/65 diagnostic instead of compiling
   to a PAdd type fault. A BINARY item with an integer VALUE holds an
   integer (lane 45 D2/G1) and works as a pointer/tally slot. *)
let test_cbl64_pointer_picless_str _ =
  let source =
    prog ~id:"LANE31"
      ~ws:("       01 P VALUE \"3\".\n" ^ ws_out6)
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           STRING "A" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"POINTER" ~name:"P" ~code:"CBL-64"
    ~message:
      "STRING pointer P must be an integer item large enough to hold 7 \
       (target size 6 + 1): its VALUE \"3\" binds bytes, not an integer."
    source

let test_cbl64_pointer_picless_noval _ =
  let source =
    prog ~id:"LANE31"
      ~ws:("       01 P.\n" ^ ws_out6)
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           STRING "A" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"POINTER" ~name:"P" ~code:"CBL-64"
    ~message:
      "STRING pointer P must be an integer item large enough to hold 7 \
       (target size 6 + 1): it has no VALUE clause and no numeric PIC, \
       so it holds an empty bytestring, not an integer."
    source

(* Lane 45 G1: a BINARY item with an integer VALUE holds an integer
   (D2 honors it instead of dropping it), so it is an integer pointer
   slot — the old refusal pinned the dropped-VALUE defect (its message
   claimed an empty-bytes binding). Pointer 3 starts at OUT[3]. *)
let test_cbl64_pointer_binary_int_value _ =
  check_value_both ~label:"binary-int-pointer"
    ~ws:("       01 P PIC 9(3) BINARY VALUE 3.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "AB" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #2d2d41422d2d)"

let test_cbl65_tally_picless_str _ =
  let source =
    prog ~id:"LANE31"
      ~ws:(ws_unstring_xy ^ "       01 T VALUE \"5\".\n")
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           UNSTRING "A,B" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"TALLYING" ~name:"T" ~code:"CBL-65"
    ~message:
      "UNSTRING TALLYING IN counter T must be an integer item: its \
       VALUE \"5\" binds bytes, not an integer."
    source

let test_cbl65_tally_picless_noval _ =
  let source =
    prog ~id:"LANE31"
      ~ws:(ws_unstring_xy ^ "       01 T.\n")
      ~linkage:no_linkage
              {|       MAIN-LOGIC.
           UNSTRING "A,B" DELIMITED BY "," INTO X Y TALLYING IN T
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_string_refused ~needle:"TALLYING" ~name:"T" ~code:"CBL-65"
    ~message:
      "UNSTRING TALLYING IN counter T must be an integer item: it has \
       no VALUE clause and no numeric PIC, so it holds an empty \
       bytestring, not an integer."
    source

(* Lane 31 R2 finding 3: a gap larger than the 8192-byte
   replicateByte limit completes — "A" + 8,498 spaces + "B" with
   P = 8501 — with no large constant in the script. *)
let ws_out9000 = "       01 OUT PIC X(9000).\n"
let ws_p8500 = "       01 P PIC 9(5) VALUE 8500.\n"

(* CBL-68 (lane 36 R2): the 1-byte run-time value arrives through a
   variable MOVE (exempt from the width rule); the literal form is a
   compile error pinned by the cbl68 tests below. *)
let ws_a1 = "       01 A1 PIC X(1) VALUE \"A\".\n"

let test_string_large_gap_pointer _ =
  check_value_both ~label:"string-large-gap-p"
    ~ws:(ws_out9000 ^ ws_p8500 ^ ws_a1)
    ~linkage:no_linkage
    ~stmts:
      {|           MOVE A1 TO OUT.
           STRING "B" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING P.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 8501)"

let test_string_large_gap_bytes _ =
  check_value_both ~label:"string-large-gap-out"
    ~ws:(ws_out9000 ^ ws_p8500 ^ ws_a1)
    ~linkage:no_linkage
    ~stmts:
      {|           MOVE A1 TO OUT.
           STRING "B" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:
      ("(con bytestring #41"
      ^ String.concat "" (List.init 8498 (fun _ -> "20"))
      ^ "42)")

(* CBL-68 (lane 36 R2): one refusal test per original lane-31
   literal shape above. The literal form now gives CBL-68 at the
   literal's span with the user-decided remedy (first = the PIC
   width, second = the literal length). String-literal operand spans
   start at the closing quote (pre-existing lexer span quirk), so the
   expected column is the closing-quote offset. *)
let assert_cbl68_refused_at_literal ~label ~literal ~message source =
  let move_idx = index_after source 0 "MOVE " in
  let idx =
    index_after source move_idx literal + (String.length literal - 1)
  in
  let expected_line, expected_col = line_col_of source idx in
  let loc, code, actual_message = lower_string_rule ~needle:label source in
  assert_equal ~msg:(label ^ ": code") "CBL-68" code;
  assert_equal ~msg:(label ^ ": line") expected_line
    loc.Cabol_common.Ast.line_start;
  assert_equal ~msg:(label ^ ": column") expected_col
    loc.Cabol_common.Ast.col_start;
  assert_equal ~msg:(label ^ ": message") message actual_message

let test_cbl68_unstring_short_source _ =
  let source =
    prog ~id:"LANE31"
      ~ws:
        ("       01 SRC PIC X(6) VALUE \"ABCDEF\".\n"
       ^ "       01 X PIC X(2) VALUE \"xx\".\n"
       ^ "       01 P PIC 9(3) VALUE 4.\n")
      ~linkage:no_linkage
      {|           MOVE "AB" TO SRC.
           UNSTRING SRC DELIMITED BY "," INTO X WITH POINTER P
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_cbl68_refused_at_literal ~label:"cbl68-unstring-short-src"
    ~literal:"\"AB\""
    ~message:
      "literal is 2 bytes but SRC is PIC X(6); use a 6-byte literal or \
       PIC X(2)"
    source

let test_cbl68_unstring_long_source _ =
  let source =
    prog ~id:"LANE31"
      ~ws:
        ("       01 SRC PIC X(2) VALUE \"AB\".\n"
       ^ "       01 X PIC X(2) VALUE \"xx\".\n"
       ^ "       01 P PIC 9(3) VALUE 4.\n")
      ~linkage:no_linkage
      {|           MOVE "ABCDEF" TO SRC.
           UNSTRING SRC DELIMITED BY "," INTO X WITH POINTER P
           END-UNSTRING.
           ACCEPT.
|}
  in
  assert_cbl68_refused_at_literal ~label:"cbl68-unstring-long-src"
    ~literal:"\"ABCDEF\""
    ~message:
      "literal is 6 bytes but SRC is PIC X(2); use a 2-byte literal or \
       PIC X(6)"
    source

let test_cbl68_string_large_gap_pointer _ =
  let source =
    prog ~id:"LANE31"
      ~ws:(ws_out9000 ^ ws_p8500)
      ~linkage:no_linkage
      {|           MOVE "A" TO OUT.
           STRING "B" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           ACCEPT.
|}
  in
  assert_cbl68_refused_at_literal ~label:"cbl68-string-large-gap-p"
    ~literal:"\"A\""
    ~message:
      "literal is 1 bytes but OUT is PIC X(9000); use a 9000-byte literal \
       or PIC X(1)"
    source

let test_cbl68_string_large_gap_bytes _ =
  let source =
    prog ~id:"LANE31"
      ~ws:(ws_out9000 ^ ws_p8500)
      ~linkage:no_linkage
      {|           MOVE "A" TO OUT.
           STRING "B" DELIMITED BY SIZE INTO OUT WITH POINTER P
           END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_cbl68_refused_at_literal ~label:"cbl68-string-large-gap-out"
    ~literal:"\"A\""
    ~message:
      "literal is 1 bytes but OUT is PIC X(9000); use a 9000-byte literal \
       or PIC X(1)"
    source

(* Lane 31 R2 finding 4 pin: the O3 scanner evaluates each length
   once per statement (source, delimiter, old target value). The
   static count guards the loop-body duplication shape; the CPU/mem
   ceilings guard it dynamically. Base O3 (cb47f3f91, plain
   concatenation, no scanner): cpu 6,209,167 / mem 32,988 with zero
   length calls. Round-1 HEAD O3: 196 dynamic lengthOfByteString
   calls, cpu 81,015,248 / mem 350,538. Fixed HEAD O3: 3 dynamic
   calls, cpu 73,504,658 / mem 328,607; O1 is 3 in all three. *)
let test_string_scanner_cost _ =
  require_pluc ();
  let source_for bytes =
    prog ~id:"LANE31"
      ~ws:(Printf.sprintf
        "       01 SRC PIC X(64) VALUE \"%s\".\n       01 OUT PIC X(64) VALUE \"%s\".\n"
        bytes (String.make 64 'A'))
      ~linkage:no_linkage
      {|           STRING SRC DELIMITED BY "|" INTO OUT
           END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  let source = source_for (String.make 64 'A') in
  (* Keep source and receiver widths fixed. Vary only the first match
     to separate fixed execution costs from the per-byte scan cost. *)
  if Cabol_common.Debug_env.is_enabled "CABOL_DEBUG_STRING_COST" then
    List.iter (fun n ->
        let bytes = String.init 64 (fun i -> if i = n then '|' else 'A') in
        let start = Unix.gettimeofday () in
        let code = compile_source ~label:"scan-profile" ~source:(source_for bytes)
            Cabol_common.Optimization_level.O3 in
        let compiled = Unix.gettimeofday () in
        let status, report = eval_uplc code unused_datum_arg in
        let evaluated = Unix.gettimeofday () in
        assert_equal ~msg:"scanner profile evaluation" 0 status;
        let costs = String.split_on_char '\n' report
          |> List.filter (fun l -> count_sub "{cpu: " l > 0)
          |> String.concat " " in
        Printf.eprintf "scan first=%d compile_ms=%.2f pluc_ms=%.2f %s\n%!"
          n ((compiled -. start) *. 1000.) ((evaluated -. compiled) *. 1000.) costs)
      [0; 15; 31; 63; 64];
  let uplc =
    compile_source ~label:"string-scanner-cost" ~source
      Cabol_common.Optimization_level.O3
  in
  let static = count_sub "lengthOfByteString" uplc in
  assert_bool
    (Printf.sprintf
       "string-scanner-cost: at most 3 static length sites at O3, got %d"
       static)
    (static <= 3);
  let status, out = eval_uplc uplc unused_datum_arg in
  assert_bool "string-scanner-cost: pluc succeeds" (status = 0);
  let needle = "{cpu: " in
  let n = String.length needle in
  let rec find i =
    if i + n > String.length out then
      assert_failure "string-scanner-cost: no cpu line in pluc output"
    else if String.sub out i n = needle then i + n
    else find (i + 1)
  in
  let rest = String.sub out (find 0) (String.length out - find 0) in
  let cpu, mem = Scanf.sscanf rest "%d | mem: %d}" (fun cpu mem -> (cpu, mem)) in
  assert_bool
    (Printf.sprintf "string-scanner-cost: O3 cpu %d <= 78000000" cpu)
    (cpu <= 78000000);
  assert_bool
    (Printf.sprintf "string-scanner-cost: O3 mem %d <= 340000" mem)
    (mem <= 340000)

let suite =
  "lane31_string_unstring"
  >::: [
         "string-pointer-value" >:: test_string_pointer_value;
         "string-pointer-update" >:: test_string_pointer_update;
         "string-basic-concat" >:: test_string_basic_concat;
         "string-grouping-size" >:: test_string_grouping_size;
         "string-delimited-literal" >:: test_string_delimited_literal;
         "string-delimiter-absent" >:: test_string_delimiter_absent;
         "string-multichar-delimiter" >:: test_string_multichar_delimiter;
         "string-gap-is-spaces" >:: test_string_gap_is_spaces;
         "string-tail-preserved" >:: test_string_tail_preserved;
         "string-last-position-fits" >:: test_string_last_position_fits;
         "unstring-basic-x" >:: test_unstring_basic_x;
         "unstring-basic-y" >:: test_unstring_basic_y;
         "unstring-tally-counts" >:: test_unstring_tally_counts;
         "unstring-tally-adds" >:: test_unstring_tally_adds;
         "unstring-multi-delim-tie" >:: test_unstring_multi_delim_tie;
         "unstring-multi-delim-tally" >:: test_unstring_multi_delim_tally;
         "unstring-adjacent" >:: test_unstring_adjacent;
         "unstring-receiver-unchanged" >:: test_unstring_receiver_unchanged;
         "unstring-no-match-rest" >:: test_unstring_no_match_rest;
         "unstring-pointer-scan" >:: test_unstring_pointer_scan;
         "unstring-pointer-update" >:: test_unstring_pointer_update;
         "unstring-multichar-delimiter" >:: test_unstring_multichar_delimiter;
         "string-overflow-rejects" >:: test_string_overflow_rejects;
         "string-pointer-zero-rejects" >:: test_string_pointer_zero_rejects;
         "string-pointer-past-end-rejects"
         >:: test_string_pointer_past_end_rejects;
         "string-two-bytes-one-space-rejects"
         >:: test_string_two_bytes_one_space_rejects;
         "unstring-pointer-zero-rejects"
         >:: test_unstring_pointer_zero_rejects;
         "unstring-pointer-past-source-rejects"
         >:: test_unstring_pointer_past_source_rejects;
         "cbl63-string-target-numeric" >:: test_cbl63_string_target_numeric;
         "cbl63-unstring-receiver-group"
         >:: test_cbl63_unstring_receiver_group;
         "cbl64-pointer-alphanumeric" >:: test_cbl64_pointer_alphanumeric;
         "cbl64-pointer-too-small" >:: test_cbl64_pointer_too_small;
         "cbl65-tally-alphanumeric" >:: test_cbl65_tally_alphanumeric;
         "cbl57-linkage-pointer" >:: test_cbl57_linkage_pointer;
         "cbl57-linkage-tally" >:: test_cbl57_linkage_tally;
         "unstring-short-source-rejects"
         >:: test_unstring_short_source_rejects;
         "unstring-long-source-value" >:: test_unstring_long_source_value;
         "cbl68-unstring-short-source-refuses"
         >:: test_cbl68_unstring_short_source;
         "cbl68-unstring-long-source-refuses"
         >:: test_cbl68_unstring_long_source;
         "cbl68-string-large-gap-pointer-refuses"
         >:: test_cbl68_string_large_gap_pointer;
         "cbl68-string-large-gap-bytes-refuses"
         >:: test_cbl68_string_large_gap_bytes;
         "string-picless-int-pointer" >:: test_string_picless_int_pointer;
         "unstring-picless-int-tally" >:: test_unstring_picless_int_tally;
         "cbl64-pointer-picless-str" >:: test_cbl64_pointer_picless_str;
         "cbl64-pointer-picless-noval" >:: test_cbl64_pointer_picless_noval;
         "cbl64-pointer-binary-int-value"
         >:: test_cbl64_pointer_binary_int_value;
         "cbl65-tally-picless-str" >:: test_cbl65_tally_picless_str;
         "cbl65-tally-picless-noval" >:: test_cbl65_tally_picless_noval;
         "string-large-gap-pointer" >:: test_string_large_gap_pointer;
         "string-large-gap-bytes" >:: test_string_large_gap_bytes;
         "string-scanner-cost" >:: test_string_scanner_cost;
       ]

let () = run_test_tt_main suite
