(** Lane 37 (user decision 2026-10-27): COBOL STRING numeric sources
    (S1: CBL-69 for signed sources, digits for unsigned PIC 9 and
    integer literals), numeric-delimiter refusals (S2: CBL-70), and
    LENGTH OF on a PIC X scalar (S3: run-time byte length). Round 3
    (Q1-Q4, user decision 2026-10-27): LENGTH OF a PIC 9(n)/S9(n)
    scalar is the compile-time constant n (CBL-free value rule),
    LENGTH OF a group is refused (CBL-71), a numeric UNSTRING source
    is refused (CBL-72), and a PIC-less integer STRING source is
    refused (CBL-73). Round 4 (controller decisions 2026-10-27):
    LENGTH OF checks OCCURS first (group tables keep the list
    count); qualified STRING/UNSTRING operands resolve to their
    declaration and follow the bare rules; every operand classifies
    by its compiled run-time value (REDEFINES aliases over byte
    storage keep base behavior). `LENGTH OF N OF GRP` stays a parse
    error (pinned).

    Representation: an unsigned WS PIC 9 item holds a UPLC integer, so
    at the base commit 0a2b269ac every program below that uses one as
    a STRING source compiles and then rejects in pluc with
    "Type mismatch: Expected bytestring constant" (staging-exe probes
    P01/P02/P03/P18 in the lane report); a PIC X OCCURS element used
    as a source or delimiter faults the same way there (probes P04/P07
    — the existing COBOL decision that an element behaves like any
    alphanumeric item, fixed in this lane); numeric delimiters compile
    and fault there too (probes P05/P06/P10/P11, now CBL-70); LENGTH
    OF on a PIC X scalar compiles and faults with "Expected list
    constant" there (probes P12/P19, now the byte length). Every
    value test below fails at the base and passes here; every refusal
    test compiles cleanly at the base (no refusal) and is refused
    here. Checks run at O1 and default (O3) through
    Compile.compile_from_cps with the fixed pluc. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL37_string_digits_length requires pluc on PATH; refusing to \
       pass without the real evaluator"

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
  let uplc_path = Filename.temp_file "reg_cbl37_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_cbl37_" ".out" in
      let stderr_path = Filename.temp_file "reg_cbl37_" ".err" in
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

(* 1-based line, 0-based column of [needle] at/after [start] — the
   lexer reports a token where it starts. Mirrors the CBL-63 refusal
   test so lane-37 statement locations pin the same way. *)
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

(* Lower [source] and return the first lane-37 refusal: validation
   must be clean first (validation runs first in every subcommand and
   ignores STRING/UNSTRING shapes, so any refusal here comes from the
   transform's CBL-69/70 checks). *)
let lower_lane37_rule ~needle source =
  let program =
    match Parse.parse_string ~filename:"lane37.cabol" source with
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
    | Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.AmbiguousName (loc, message)) ->
       (* Lane 39: a CBL-77 refusal carries (loc, bare body); the code
          rides alongside like a StringRule triple. *)
       Some (loc, "CBL-77", message)
    | Cabol_cps.Transform_error.Error err ->
        assert_failure
          (Printf.sprintf "%s: expected lane-37 refusal, got: %s" needle
             (Cabol_cps.Transform_error.to_string err)))
  with
  | None ->
      assert_failure
        (Printf.sprintf "%s: expected lane-37 refusal, the program lowered" needle)
  | Some refusal -> refusal

(* The program must be refused with [code] at the STRING/UNSTRING
   statement ([keyword] occurrence) with exactly [message]. Lane 37
   anchors source/delimiter refusals at the statement (operands carry
   no spans and the lane adds no parser edits). Round 3: LENGTH OF
   group refusals (CBL-71) anchor at the LENGTH OF expression
   (the operand span the parser records for the arithmetic node),
   so they use [keyword] "LENGTH OF" the same way. *)
let assert_lane37_refused ~needle ~keyword ~code ~message source =
  let expected_line, expected_col =
    line_col_of source (index_after source 0 keyword)
  in
  let loc, actual_code, actual_message = lower_lane37_rule ~needle source in
  (* Lane 36 round 4 (D4): printed columns are 1-based; the stored
     [line_col_of] column stays 0-based. *)
  let expected_full =
    Printf.sprintf "lane37.cabol:%d:%d: error: [%s] %s" expected_line
      (expected_col + 1) code message
  in
  let actual_full =
    match actual_code with
    | "CBL-77" ->
        (* Lane 39: CBL-77 renders through its own error arm (same
           file:line:col 1-based shape as the StringRule arm). *)
        Cabol_cps.Transform_error.to_string
          (Cabol_cps.Transform_error.AmbiguousName (loc, actual_message))
    | _ ->
        Cabol_cps.Transform_error.to_string
          (Cabol_cps.Transform_error.StringRule
             (loc, actual_code, actual_message))
  in
  assert_equal ~msg:(needle ^ ": located refusal") expected_full actual_full

(* A STRING program ending in GOBACK RETURNING, compiled at O1 and
   default (O3), evaluated with the real pluc (fail closed when
   absent). *)
let check_value_both ~label ~ws ~linkage ~stmts ~arg ~expect =
  require_pluc ();
  let source = prog ~id:"LANE37" ~ws ~linkage stmts in
  List.iter
    (fun level ->
      let uplc = compile_source ~label ~source level in
      check_value ~label:(label ^ " @O") ~uplc ~arg ~expect)
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

(* The program must compile at O1 and default (O3) but fault at run
   time with [needle] in the pluc output (a pinned base-identical
   fault, e.g. an unproven LENGTH OF scalar taking the base
   list-count path). *)
let check_fault_both ~label ~ws ~linkage ~stmts ~arg ~needle =
  require_pluc ();
  let source = prog ~id:"LANE37" ~ws ~linkage stmts in
  List.iter
    (fun level ->
      let uplc = compile_source ~label ~source level in
      let status, out = eval_uplc uplc arg in
      assert_bool
        (Printf.sprintf "%s: expected run-time fault %s, got status %d out %s"
           label needle status
           (String.sub out 0 (min 300 (String.length out))))
        (status <> 0 && count_sub needle out > 0))
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let no_linkage = ""
let ws_out6 = "       01 WS-OUT PIC X(6) VALUE \"------\".\n"

(* S1 user example: PIC 9(3) VALUE 42 contributes "042". *)
let test_digits_user_example _ =
  check_value_both ~label:"digits-user"
    ~ws:("       01 WS-N PIC 9(3) VALUE 42.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4e3d3034322d)"

(* S1: zero renders as all zeros. *)
let test_digits_zero _ =
  check_value_both ~label:"digits-zero"
    ~ws:("       01 WS-N PIC 9(3) VALUE 0.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4e3d3030302d)"

(* S1: the maximum n-digit value needs no padding. *)
let test_digits_max _ =
  check_value_both ~label:"digits-max"
    ~ws:("       01 WS-N PIC 9(3) VALUE 999.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4e3d3939392d)"

(* S1: a wider value keeps its low-order n digits (MOVE stores 1234,
   the formatter contributes "234" either way the MOVE represents
   it). *)
let test_digits_overflow _ =
  check_value_both ~label:"digits-overflow"
    ~ws:("       01 WS-N PIC 9(3) VALUE 0.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           MOVE 1234 TO WS-N.
           STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4e3d3233342d)"

(* Lane 45 R5/CBL-80: a negative VALUE on an unsigned PIC is a
   located declaration refusal — the old S1 "drop the sign" digit
   rendering ("005") no longer stands. *)
let test_digits_negative_unsigned _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 WS-N PIC 9(3) VALUE -5.\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  (* The length suite parses in-memory, so the VALUE-literal
     locator falls back to the entry location (which starts at the
     item name): anchor at the first WS-N occurrence. *)
  assert_lane37_refused ~needle:"WS-N" ~keyword:"WS-N" ~code:"CBL-80"
    ~message:
      "numeric item WS-N (PIC 9(3)) cannot have the VALUE -5: PIC \
       9(3) is unsigned but the VALUE is negative; add S to the PIC \
       or use a non-negative VALUE"
    source

(* S1: an integer literal source contributes its static digits. *)
let test_digits_literal _ =
  check_value_both ~label:"digits-literal"
    ~ws:ws_out6 ~linkage:no_linkage
    ~stmts:
      {|           STRING 42 DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #34322d2d2d2d)"

(* S1: a PIC 9 OCCURS element source formats with the element width. *)
let test_digits_occurs_elem _ =
  check_value_both ~label:"digits-occurs"
    ~ws:
      ("       01 WS-TBL PIC 9(2) OCCURS 3 TIMES VALUE 7.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING WS-TBL(2) DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #30372d2d2d2d)"

(* Existing COBOL decision: a PIC X OCCURS element used as a STRING
   source behaves like any alphanumeric item. *)
let test_digits_picx_occurs_source _ =
  check_value_both ~label:"digits-picx-occurs"
    ~ws:
      ("       01 WS-A PIC X(2) OCCURS 3 TIMES VALUE \"AB\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING WS-A(2) DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41422d2d2d2d)"

(* Existing COBOL decision: a PIC X OCCURS element used as a
   delimiter behaves like any alphanumeric item. *)
let test_digits_picx_occurs_delimiter _ =
  check_value_both ~label:"digits-picx-delim"
    ~ws:
      ("       01 WS-D2 PIC X(1) OCCURS 2 TIMES VALUE \",\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "A,B,C" DELIMITED BY WS-D2(1) INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #412d2d2d2d2d)"

(* Two numeric sources in one program share one formatter binding
   and both render. *)
let test_digits_two_sources _ =
  check_value_both ~label:"digits-two"
    ~ws:
      ("       01 WS-A9 PIC 9(2) VALUE 7.\n"
     ^ "       01 WS-B9 PIC 9(2) VALUE 41.\n"
     ^ "       01 WS-OUT4 PIC X(4) VALUE \"----\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING WS-A9 DELIMITED BY SIZE WS-B9 DELIMITED BY SIZE INTO WS-OUT4
           END-STRING.
           GOBACK RETURNING WS-OUT4.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #30373431)"

(* S1/CBL-69: a signed numeric source is a located compile error. *)
let test_cbl66_signed_source _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 WS-S PIC S9(3) VALUE -5.\n" ^ ws_out6)
      ~linkage:no_linkage
              {|           STRING "N=" DELIMITED BY SIZE WS-S DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"WS-S" ~keyword:"STRING" ~code:"CBL-69"
    ~message:
      "STRING source WS-S is signed (PIC S9(3)); use an unsigned PIC 9 \
       or alphanumeric item."
    source

(* S2/CBL-70: an integer literal delimiter in STRING is refused. *)
let test_cbl67_string_literal_delimiter _ =
  let source =
    prog ~id:"LANE37" ~ws:ws_out6 ~linkage:no_linkage
      {|           STRING "A1B" DELIMITED BY 1 INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"DELIMITED" ~keyword:"STRING"
    ~code:"CBL-70"
    ~message:
      "STRING delimiter must be alphanumeric: it is the numeric literal \
       1."
    source

(* S2/CBL-70: a PIC 9 delimiter in STRING is refused. *)
let test_cbl67_string_pic9_delimiter _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 WS-D PIC 9(1) VALUE 1.\n" ^ ws_out6)
      ~linkage:no_linkage
              {|           STRING "A1B" DELIMITED BY WS-D INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"DELIMITED" ~keyword:"STRING"
    ~code:"CBL-70"
    ~message:
      "STRING delimiter must be alphanumeric: WS-D is declared as PIC \
       9(1)."
    source

(* S2/CBL-70: an integer literal delimiter in UNSTRING is refused. *)
let test_cbl67_unstring_literal_delimiter _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 X PIC X(5) VALUE \"XXXXX\".\n"
       ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
      ~linkage:no_linkage
              {|           UNSTRING "A1B" DELIMITED BY 1 INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
  in
  assert_lane37_refused ~needle:"DELIMITED" ~keyword:"UNSTRING"
    ~code:"CBL-70"
    ~message:
      "UNSTRING delimiter must be alphanumeric: it is the numeric \
       literal 1."
    source

(* S2/CBL-70: a PIC 9 delimiter in UNSTRING is refused. *)
let test_cbl67_unstring_pic9_delimiter _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 WS-D PIC 9(1) VALUE 1.\n"
       ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n"
       ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
      ~linkage:no_linkage
              {|           UNSTRING "A1B" DELIMITED BY WS-D INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
  in
  assert_lane37_refused ~needle:"DELIMITED" ~keyword:"UNSTRING"
    ~code:"CBL-70"
    ~message:
      "UNSTRING delimiter must be alphanumeric: WS-D is declared as \
       PIC 9(1)."
    source

(* S2/CBL-70: a signed item as delimiter reports the delimiter rule,
   not the signed-source rule. *)
let test_cbl67_signed_delimiter _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 WS-S PIC S9(1) VALUE -1.\n" ^ ws_out6)
      ~linkage:no_linkage
              {|           STRING "A1B" DELIMITED BY WS-S INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"DELIMITED" ~keyword:"STRING"
    ~code:"CBL-70"
    ~message:
      "STRING delimiter must be alphanumeric: WS-S is declared as PIC \
       S9(1)."
    source

(* S3: LENGTH OF a PIC X scalar is its run-time byte length. *)
let test_length_picx_scalar _ =
  check_value_both ~label:"length-picx"
    ~ws:
      ("       01 WS-NAME PIC X(5) VALUE \"ABCDE\".\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-NAME.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 5)"

(* S3: the length tracks the value the item holds now. Lane 36
   round 4: the MOVE literal must be exact-width (lane-36 CBL-68), so
   the item is X(2) holding "AB" and the tracked length stays 2. *)
let test_length_picx_after_move _ =
  check_value_both ~label:"length-picx-move"
    ~ws:
      ("       01 WS-NAME PIC X(2) VALUE \"AB\".\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           MOVE "AB" TO WS-NAME.
           COMPUTE WS-LEN = LENGTH OF WS-NAME.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 2)"

(* S3: LENGTH OF a list still counts its elements. *)
let test_length_list_unchanged _ =
  check_value_both ~label:"length-list"
    ~ws:
      ("       01 WS-T PIC X(2) OCCURS 3 TIMES VALUE \"AB\".\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-T.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Performance rule: a program with no numeric source emits no digit
   formatter (no quotient/modulo/consByteString builtins). *)
let test_no_formatter_when_unused _ =
  require_pluc ();
  let source =
    prog ~id:"LANE37" ~ws:ws_out6 ~linkage:no_linkage
      {|           STRING "AB" DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  List.iter
    (fun level ->
      let uplc = compile_source ~label:"no-fmt" ~source level in
      assert_bool "no quotientInteger without a numeric source"
        (count_sub "quotientInteger" uplc = 0);
      assert_bool "no modInteger without a numeric source"
        (count_sub "modInteger" uplc = 0);
      assert_bool "no consByteString without a numeric source"
        (count_sub "consByteString" uplc = 0);
      check_value ~label:"no-fmt @O" ~uplc ~arg:unused_datum_arg
        ~expect:"(con bytestring #41422d2d2d2d)")
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

(* The user example renders through one shared helper: exactly one
   formatter loop per program no matter how many numeric sources. *)
let test_formatter_shared _ =
  require_pluc ();
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 WS-A9 PIC 9(2) VALUE 7.\n"
       ^ "       01 WS-B9 PIC 9(2) VALUE 41.\n"
       ^ "       01 WS-OUT4 PIC X(4) VALUE \"----\".\n")
      ~linkage:no_linkage
              {|           STRING WS-A9 DELIMITED BY SIZE WS-B9 DELIMITED BY SIZE INTO WS-OUT4
           END-STRING.
           GOBACK RETURNING WS-OUT4.
|}
  in
  List.iter
    (fun level ->
      let uplc = compile_source ~label:"shared-fmt" ~source level in
      (* The loop body holds the program's only consByteString: one
         helper no matter how many numeric sources (the no-formatter
         test above pins zero for programs without one). *)
      assert_bool "one formatter loop per program"
        (count_sub "consByteString" uplc = 1);
      check_value ~label:"shared-fmt @O" ~uplc ~arg:unused_datum_arg
        ~expect:"(con bytestring #30373431)")
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

(* Round 3 Q1 (user decision 2026-10-27): LENGTH OF a PIC 9(n)
   scalar is n, the digit width (COBOL DISPLAY size). At the base
   commit each of these compiles and then faults in pluc with
   "Type mismatch: Expected list constant" (r3probes Q1a/Q1b/Q1c in
   the lane scratch); here each stores the constant. *)
let test_length_pic9_3 _ =
  check_value_both ~label:"length-pic9-3"
    ~ws:
      ("       01 WS-N PIC 9(3) VALUE 42.\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-N.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Round 3 Q1: PIC 9 (no repeat) is width 1. *)
let test_length_pic9_1 _ =
  check_value_both ~label:"length-pic9-1"
    ~ws:
      ("       01 WS-N PIC 9 VALUE 5.\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-N.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 1)"

(* Round 3 Q1: signed PIC S9(4) is 4 as well (the sign does not
   change the digit width). *)
let test_length_pics9_4 _ =
  check_value_both ~label:"length-pics9-4"
    ~ws:
      ("       01 WS-S PIC S9(4) VALUE -12.\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-S.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 4)"

(* Wave-5A 2c: LENGTH OF pure edited numeric PICs (no [9]) is the
   display width, not a list-count fault. *)
let test_length_picz_3 _ =
  check_value_both ~label:"length-picz-3"
    ~ws:
      ("       01 WS-Z PIC Z(3) VALUE 7.\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-Z.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

let test_length_picstar_3 _ =
  check_value_both ~label:"length-picstar-3"
    ~ws:
      ("       01 WS-Z PIC *** VALUE 7.\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF WS-Z.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Round 3 Q2/CBL-71: LENGTH OF a group item is a located compile
   error naming the first members. Anchored at the LENGTH OF
   operand (15:23-style); compiles cleanly at the base (r3probes
   Q2) and faults there only at run time. *)
let test_cbl71_group _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 A PIC X(2) VALUE \"AB\".\n"
       ^ "           05 B PIC X(3) VALUE \"CDE\".\n"
       ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
      ~linkage:no_linkage
              {|           COMPUTE WS-LEN = LENGTH OF GRP.
           GOBACK RETURNING WS-LEN.
|}
  in
  assert_lane37_refused ~needle:"GRP" ~keyword:"LENGTH OF" ~code:"CBL-71"
    ~message:
      "LENGTH OF a group item is not defined in CABOL (members are \
       separate values); use LENGTH OF A, B."
    source

(* Round 7 F4 (review R4, controller decision 4): a level-88
   child never makes an item a group. PIC 9(3) with a legal 88 still
   formats digits ("042"); LENGTH OF is the digit width 3. Faults at
   the base (exit 6 / list fault); decided here. *)
let test_r7_88_numeric_string _ =
  check_value_both ~label:"r7-88-numeric-string"
    ~ws:
      ("       01 N PIC 9(3) VALUE 42.\n"
     ^ "          88 MATCHED VALUE 42.\n"
     ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #3034322d2d2d)"

let test_r7_88_numeric_length _ =
  check_value_both ~label:"r7-88-numeric-length"
    ~ws:
      ("       01 N PIC 9(3) VALUE 42.\n"
     ^ "          88 MATCHED VALUE 42.\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF N.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Round 7 F4: PIC X with a legal 88 keeps the run-time byte length;
   a STRING source keeps the base bytes. *)
let test_r7_88_picx_length _ =
  check_value_both ~label:"r7-88-picx-length"
    ~ws:
      ("       01 X PIC X(5) VALUE \"ABCDE\".\n"
     ^ "          88 C VALUE \"ABCDE\".\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE WS-LEN = LENGTH OF X.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 5)"

let test_r7_88_picx_string _ =
  check_value_both ~label:"r7-88-picx-string"
    ~ws:
      ("       01 X PIC X(3) VALUE \"A,B\".\n"
     ^ "          88 C VALUE \"A,B\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING X DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #412c422d2d2d)"

(* Round 7 F5 (review R4, controller decision 5): the LINKAGE
   leaf cache carries the item's value. INPUT-N is PIC 9(3); after
   a CALL that caches the leaf, STRING INPUT-N formats digits
   ("042", datum integer 42) and LENGTH OF INPUT-N is the digit
   width 3 — the classifier answers the item's kind and the
   lowering reads the same binding (no free variable). Both
   faulted at the base (exit 6 / free-variable WF failure);
   decided here. *)
let linkage_input_n_3 =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n       10 DATUM.\n          15 INPUT-N PIC 9(3).\n"

let datum_input_n_42 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map \
   [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 \
   []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], \
   Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], \
   Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 42]]]]))"

let test_r7_linkage_cache_string _ =
  check_value_both ~label:"r7-linkage-cache-string"
    ~ws:
      ("       01 UNUSED PIC 9(3).\n       01 L PIC 9(3).\n" ^ ws_out6)
    ~linkage:linkage_input_n_3
    ~stmts:
      {|           CALL "sum-output-value-at-script" USING INPUT-N "" "" RETURNING UNUSED.
           IF UNUSED < 0 REJECT END-IF.
           STRING INPUT-N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:datum_input_n_42 ~expect:"(con bytestring #3034322d2d2d)"

let test_r7_linkage_cache_length _ =
  check_value_both ~label:"r7-linkage-cache-length"
    ~ws:
      ("       01 UNUSED PIC 9(3).\n       01 L PIC 9(3).\n"
     ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
    ~linkage:linkage_input_n_3
    ~stmts:
      {|           CALL "sum-output-value-at-script" USING INPUT-N "" "" RETURNING UNUSED.
           IF UNUSED < 0 REJECT END-IF.
           COMPUTE WS-LEN = LENGTH OF INPUT-N.
           GOBACK RETURNING WS-LEN.
|}
    ~arg:datum_input_n_42 ~expect:"(con integer 3)"

(* Round 7 F4: a real group carrying an 88 inside is still CBL-71. *)
let test_r7_88_real_group_length _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 A PIC X(2) VALUE \"AB\".\n"
       ^ "              88 C VALUE \"AB\".\n"
       ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
      ~linkage:no_linkage
              {|           COMPUTE WS-LEN = LENGTH OF GRP.
           GOBACK RETURNING WS-LEN.
|}
  in
  assert_lane37_refused ~needle:"GRP" ~keyword:"LENGTH OF" ~code:"CBL-71"
    ~message:
      "LENGTH OF a group item is not defined in CABOL (members are \
       separate values); use LENGTH OF A."
    source

(* Round 3 Q3/CBL-72: a numeric UNSTRING source is a located
   compile error. Compiles cleanly at the base (r3probes Q3). *)
let test_cbl72_unstring_numeric _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 WS-N PIC 9(3) VALUE 42.\n"
       ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n"
       ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
      ~linkage:no_linkage
              {|           UNSTRING WS-N DELIMITED BY "," INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
  in
  assert_lane37_refused ~needle:"WS-N" ~keyword:"UNSTRING" ~code:"CBL-72"
    ~message:
      "UNSTRING source WS-N is numeric (PIC 9(3)); use an alphanumeric \
       item."
    source

(* Round 3 Q4/CBL-73: a numeric STRING source with no PIC is a
   located compile error. Compiles cleanly at the base (r3probes
   Q4). An integer literal source keeps the static-digits path
   (digits-literal above); only the PIC-less identifier is
   refused. *)
let test_cbl73_no_pic _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N VALUE 42.\n" ^ ws_out6)
      ~linkage:no_linkage
              {|           STRING "N=" DELIMITED BY SIZE N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"N" ~keyword:"STRING" ~code:"CBL-73"
    ~message:
      "STRING source N has no PIC; declare PIC 9(n) to give its digit \
       width."
    source

(* Round 4 fix 1 (reviewer probe length-group-table): LENGTH OF a
   group WITH OCCURS keeps the base table count (3), not CBL-71.
   Table-first order in [lower_length_of]: the group refusal applies
   only without OCCURS. Passes at the base and here (regression
   pin); the CBL-71 test above pins the still-refused shape. *)
let test_r4_length_group_table _ =
  check_value_both ~label:"r4-length-group-table"
    ~ws:
      ("       01 G OCCURS 3 TIMES.\n"
     ^ "           05 A PIC X(2) VALUE \"AB\".\n"
     ^ "       01 L PIC 9(3) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           COMPUTE L = LENGTH OF G.
           GOBACK RETURNING L.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Round 4 fix 2 (reviewer probe qualified-string-unsigned): a
   qualified numeric source formats exactly like the bare one: N OF
   GRP with VALUE 42 contributes "042". At the base this compiles
   and then faults in pluc ("Expected bytestring constant"); here it
   returns "042" plus the 21 untouched dashes. *)
let test_r4_qualified_string_unsigned _ =
  check_value_both ~label:"r4-qualified-string-unsigned"
    ~ws:
      ("       01 GRP.\n"
     ^ "           05 N PIC 9(3) VALUE 42.\n"
     ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:
      "(con bytestring \
       #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

(* Round 4 fix 2, multi-level (round 5 semantics: multi-level
   qualification emits no qualified binding, so the read — and the
   classifier — take the bare name; the names are unique here, so it
   is the same declaration either way): 7 formats as "007". *)
let test_r4_qualified_multi_string _ =
  check_value_both ~label:"r4-qualified-multi-string"
    ~ws:
      ("       01 OUTER.\n"
     ^ "           05 MID.\n"
     ^ "               10 F PIC 9(3) VALUE 7.\n"
     ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING F OF MID OF OUTER DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #3030372d2d2d)"

(* Round 4 fix 3 (reviewer probe bytes-unstring-alias): a REDEFINES
   alias over byte storage keeps base behavior as an UNSTRING
   source — no CBL-72. N IS the bytes "A,B", so UNSTRING yields "A".
   The base returns (con bytestring #41) here; the round-3 head
   refused CBL-72. *)
let test_r4_alias_unstring_bytes _ =
  check_value_both ~label:"r4-alias-unstring-bytes"
    ~ws:
      ("       01 RAW PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 N REDEFINES RAW PIC 9(3).\n"
     ^ "       01 SRC PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING N DELIMITED BY "," INTO OUT
           END-UNSTRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41)"

(* Round 4 fix 3 (reviewer probe delimiter-alias): a REDEFINES alias
   over byte storage keeps base behavior as a delimiter — no
   CBL-70. "A,B" delimited by the alias (whose value IS "A,B")
   transfers the empty head, so OUT keeps its 24 dashes. The base
   returns 24 dashes here; the round-3 head refused CBL-70. *)
let test_r4_alias_delimiter_bytes _ =
  check_value_both ~label:"r4-alias-delimiter-bytes"
    ~ws:
      ("       01 RAW PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 N REDEFINES RAW PIC 9(3).\n"
     ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n"
     ^ "       01 L PIC 9(3) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "A,B" DELIMITED BY N INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:
      "(con bytestring \
       #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

(* Round 4 fix 2, qualified CBL-69: a signed source stays refused
   through qualification, with the qualified display name. *)
let test_r4_qualified_cbl69_signed _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 N PIC S9(3) VALUE -5.\n"
       ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING "N=" DELIMITED BY SIZE N OF GRP DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"N OF GRP" ~keyword:"STRING" ~code:"CBL-69"
    ~message:
      "STRING source N OF GRP is signed (PIC S9(3)); use an unsigned \
       PIC 9 or alphanumeric item."
    source

(* Round 4 fix 2, qualified CBL-70 (STRING delimiter). *)
let test_r4_qualified_cbl70_string_delimiter _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 D PIC 9(1) VALUE 1.\n"
       ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING "A1B" DELIMITED BY D OF GRP INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"D OF GRP" ~keyword:"STRING"
    ~code:"CBL-70"
    ~message:
      "STRING delimiter must be alphanumeric: D OF GRP is declared as \
       PIC 9(1)."
    source

(* Round 4 fix 2, qualified CBL-70 (UNSTRING delimiter). *)
let test_r4_qualified_cbl70_unstring_delimiter _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 D PIC 9(1) VALUE 1.\n"
       ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n"
       ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
      ~linkage:no_linkage
      {|           UNSTRING "A1B" DELIMITED BY D OF GRP INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
  in
  assert_lane37_refused ~needle:"D OF GRP" ~keyword:"UNSTRING"
    ~code:"CBL-70"
    ~message:
      "UNSTRING delimiter must be alphanumeric: D OF GRP is declared \
       as PIC 9(1)."
    source

(* Round 4 fix 2, qualified CBL-72. *)
let test_r4_qualified_cbl72_unstring_source _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 N PIC 9(3) VALUE 42.\n"
       ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n"
       ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
      ~linkage:no_linkage
      {|           UNSTRING N OF GRP DELIMITED BY "," INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
  in
  assert_lane37_refused ~needle:"N OF GRP" ~keyword:"UNSTRING"
    ~code:"CBL-72"
    ~message:
      "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an \
       alphanumeric item."
    source

(* Round 4 fix 2, qualified CBL-73: a PIC-less qualified source is
   refused with the qualified display name (an integer literal keeps
   the static-digits path). *)
let test_r4_qualified_cbl73_no_pic _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 N VALUE 42.\n"
       ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING "N=" DELIMITED BY SIZE N OF GRP DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"N OF GRP" ~keyword:"STRING"
    ~code:"CBL-73"
    ~message:
      "STRING source N OF GRP has no PIC; declare PIC 9(n) to give \
       its digit width."
    source

(* Round 4 fix 3, integer-bound alias as delimiter: the alias's
   compiled value IS the base integer, so CBL-70 still applies (the
   round-3 head refused this shape too — preservation pin). *)
let test_r4_alias_delimiter_numeric _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9(3) VALUE 42.\n"
       ^ "       01 M REDEFINES N PIC 9(3).\n"
       ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING "A1B" DELIMITED BY M INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"M" ~keyword:"STRING" ~code:"CBL-70"
    ~message:
      "STRING delimiter must be alphanumeric: M is declared as PIC \
       9(3)."
    source

(* Round 4 fix 3, integer-bound alias as UNSTRING source: CBL-72
   still applies (round-3 head refused this shape too). *)
let test_r4_alias_unstring_numeric _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9(3) VALUE 42.\n"
       ^ "       01 M REDEFINES N PIC 9(3).\n"
       ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n"
       ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
      ~linkage:no_linkage
      {|           UNSTRING M DELIMITED BY "," INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
  in
  assert_lane37_refused ~needle:"M" ~keyword:"UNSTRING" ~code:"CBL-72"
    ~message:
      "UNSTRING source M is numeric (PIC 9(3)); use an alphanumeric \
       item."
    source

(* Controller correction 2026-10-27: `LENGTH OF N OF GRP` is a parse
   error today (the grammar takes a bare IDENTIFIER). Pin the parse
   failure so a later grammar change is visible: if this starts
   parsing, qualified LENGTH OF moves to the controller backlog for
   its lowering. *)
let test_r4_lengthof_qualified_parse_error _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 N PIC 9(3) VALUE 42.\n"
       ^ "       01 WS-LEN PIC 9(2) VALUE 0.\n")
      ~linkage:no_linkage
      {|           COMPUTE WS-LEN = LENGTH OF N OF GRP.
           GOBACK RETURNING WS-LEN.
|}
  in
  match Parse.parse_string ~filename:"lane37.cabol" source with
  | Error _ -> ()
  | Ok _ ->
      assert_failure
        "LENGTH OF N OF GRP now parses: the parse-error pin broke, so \
         qualified LENGTH OF needs its lowering (controller backlog)"

(* Round 3 near-miss: UNSTRING of a PIC X source still compiles and
   runs (only numeric sources are refused). *)
let test_unstring_picx_source _ =
  check_value_both ~label:"unstring-picx-source"
    ~ws:
      ("       01 WS-SRC PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 X PIC X(5) VALUE \"XXXXX\".\n"
     ^ "       01 Y PIC X(5) VALUE \"YYYYY\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING WS-SRC DELIMITED BY "," INTO X Y
           END-UNSTRING.
           GOBACK RETURNING X.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41)"

(* Round 5 B1 (reviewer probes B1-nested/B1-multi): multi-level
   qualification emits no qualified binding — the lowering reads the
   bare name — so the classifier answers the bare fallback too. The
   bare N binding is GRP2's ("A,B", last declaration shadows), never
   OUTER's integer. Base and HEAD both return "A,B" plus padding
   (byte-identical UPLC); the round-4 head exited 6 here. *)
(* Lane 39 (user decision 2026-10-30): a mid-level qualifier (N OF
   MID, MID nested under OUTER) and a multi-level one (N OF MID OF
   OUTER) both read the bare name in the lowering, whose two
   declarations make the reference ambiguous — CBL-77 with the bare
   candidacy. The shadowed GRP2.N value the old expectation pinned
   ("A,B") is no longer read. *)
(* Lane 39 round 3 (C1 re-pin): N OF MID and N OF MID OF OUTER are
   unique (only OUTER.MID.N has MID as an ancestor; GRP2.N does not),
   so both compile and read 42 (digits "042"). MAIN reads GRP2.N
   ("A,B") here — the old last-match behavior. *)
let r5_multi_ws =
  "       01 OUTER.\n"
  ^ "           05 MID.\n"
  ^ "               10 N PIC 9(3) VALUE 42.\n"
  ^ "       01 GRP2.\n"
  ^ "           05 N PIC X(3) VALUE \"A,B\".\n"
  ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n"

let r5_multi_expect = "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

let test_r5_multi_qualified_shadowed _ =
  List.iter
    (fun op ->
      check_value_both ~label:("r5-multi-" ^ op) ~ws:r5_multi_ws
        ~linkage:no_linkage
        ~stmts:
          (Printf.sprintf
             {|           STRING %s DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|} op)
        ~arg:unused_datum_arg ~expect:r5_multi_expect)
    [ "N OF MID"; "N OF MID OF OUTER" ]

(* Round 5 B2 (reviewer probes B2-group-string/unstring/delimiter): N is a subordinate of a
   REDEFINES group, so the read extracts from RAW through
   ctx.redefines even though N's own declaration carries no
   REDEFINES clause. The window covers the whole byte base, so every
   use keeps base behavior: STRING "A,B", UNSTRING "A", delimiter
   "X". Base and HEAD evaluate identically (byte-identical UPLC);
   the round-4 head exited 6 / refused CBL-72 / CBL-70. *)
let test_r5_redefines_group_subordinate_string _ =
  check_value_both ~label:"r5-group-subordinate-string"
    ~ws:
      ("       01 RAW PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 GRP REDEFINES RAW.\n"
     ^ "           05 N PIC 9(3).\n"
     ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

let test_r5_redefines_group_subordinate_unstring _ =
  check_value_both ~label:"r5-group-subordinate-unstring"
    ~ws:
      ("       01 RAW PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 GRP REDEFINES RAW.\n"
     ^ "           05 N PIC 9(3).\n"
     ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           UNSTRING N DELIMITED BY "," INTO OUT
           END-UNSTRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #41)"

let test_r5_redefines_group_subordinate_delimiter _ =
  check_value_both ~label:"r5-group-subordinate-delimiter"
    ~ws:
      ("       01 RAW PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 GRP REDEFINES RAW.\n"
     ^ "           05 N PIC 9(3).\n"
     ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "XA,BY" DELIMITED BY N INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"


(* Round 6 CBL-76: the VALUE literal carries no span (the parser
   records the entry span from the name to the DOT, and the lane adds
   no grammar/AST edits), so the check slices it from the declaring
   file. These tests write the source to a temp file and parse that
   file (not parse_string), so the locator reads the same bytes back.
   [literal] is the exact VALUE literal spelling, located via
   [index_after]/[line_col_of] (1-based line, 0-based column — the
   lexer reports a token where it starts). *)
let lower_cbl76_file ~needle ~literal ~message source =
  let path = Filename.temp_file "lane37_cbl76_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      let program =
        match Parse.parse_file path with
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
                (Cabol_cps.Transform_error.StringRule (loc, code, message')) ->
           Some (loc, code, message')
         | Cabol_cps.Transform_error.Error err ->
             assert_failure
               (Printf.sprintf "%s: expected CBL-76 refusal, got: %s" needle
                  (Cabol_cps.Transform_error.to_string err)))
      with
      | None ->
          assert_failure
            (Printf.sprintf "%s: expected CBL-76 refusal, lowered cleanly" needle)
      | Some (loc, code, message') ->
          let expected_line, expected_col =
            line_col_of source (index_after source 0 literal)
          in
          (* Lane 36 round 4 (D4): printed columns are 1-based; the
             stored [line_col_of] column stays 0-based. *)
          let expected_full =
            Printf.sprintf "%s:%d:%d: error: [CBL-76] %s" path expected_line
              (expected_col + 1) message
          in
          let actual_full =
            Cabol_cps.Transform_error.to_string
              (Cabol_cps.Transform_error.StringRule (loc, code, message'))
          in
          assert_equal ~msg:(needle ^ ": located CBL-76 refusal") expected_full
            actual_full)

(* Round 6 CBL-76 positive: a numeric PIC with an alphanumeric VALUE
   is refused at the VALUE literal (user decision 2026-10-27, the
   decision's example shape: 7-space indent puts the literal at
   column 27). *)
let test_cbl76_alphanumeric_literal _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3) VALUE \"A,B\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-alphanumeric" ~literal:"\"A,B\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76 positive, signed (R3 F4 shape): PIC S9 with a text
   VALUE is refused at the literal. Width-matching (1 byte into
   S9(1)) so the PIC/VALUE width check passes through to CBL-76. *)
let test_cbl76_signed_text _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC S9(1) VALUE \"A\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-signed" ~literal:"\"A\""
    ~message:
      "numeric item N (PIC S9(1)) cannot have the alphanumeric VALUE \
       \"A\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76 positives: SPACES, LOW-VALUES, and hex literals. *)
let test_cbl76_spaces _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3) VALUE SPACES.\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-spaces" ~literal:"SPACES"
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       SPACES; hint: use VALUE 42, or declare N PIC X(3)"
    source

let test_cbl76_low_values _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3) VALUE LOW-VALUES.\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-low-values" ~literal:"LOW-VALUES"
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       LOW-VALUES; hint: use VALUE 42, or declare N PIC X(3)"
    source

let test_cbl76_hex _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(2) VALUE x\"4142\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-hex" ~literal:"x\"4142\""
    ~message:
      "numeric item N (PIC 9(2)) cannot have the alphanumeric VALUE \
       x\"4142\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76: any level — a subordinate numeric item with a text
   VALUE is refused at its literal. *)
let test_cbl76_nested_level _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
        ^ "           05 N PIC 9(3) VALUE \"A,B\".\n"
        ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N OF GRP DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-nested" ~literal:"\"A,B\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76: a REDEFINES alias WITH its own text VALUE is
   refused (round-2 B3 shape, removed by construction). *)
let test_cbl76_redefines_own_text_value _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 GRP.\n"
       ^ "           05 RAW PIC 9(3) VALUE 42.\n"
       ^ "           05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n"
       ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N OF GRP DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-redefines-own-value" ~literal:"\"A,B\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76 near-misses (must compile): numeric literal, ZERO,
   text VALUE on PIC X, and a PIC 9 REDEFINES alias without its own
   VALUE over PIC X storage (stays byte-backed, base behavior). *)
let test_cbl76_near_miss_numeric _ =
  check_value_both ~label:"cbl76-near-miss-numeric"
    ~ws:("       01 N PIC 9(3) VALUE 42.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #3034322d2d2d)"

let test_cbl76_near_miss_zero _ =
  check_value_both ~label:"cbl76-near-miss-zero"
    ~ws:("       01 N PIC 9(3) VALUE ZERO.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #3030302d2d2d)"

let test_cbl76_near_miss_picx _ =
  check_value_both ~label:"cbl76-near-miss-picx"
    ~ws:("       01 N PIC X(3) VALUE \"A,B\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #412c422d2d2d)"

let test_cbl76_near_miss_redefines_alias _ =
  check_value_both ~label:"cbl76-near-miss-redefines"
    ~ws:
      ("       01 RAW PIC X(3) VALUE \"A,B\".\n"
     ^ "       01 N REDEFINES RAW PIC 9(3).\n"
     ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #412c422d2d2d)"

(* Round 6 CBL-76: R3 F1-move shape — the SOURCE carries the text
   VALUE, so the declaration of SRC is refused at its VALUE literal
   (document order: N is clean, SRC fires). *)
let test_cbl76_f1_move_source _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9(3) VALUE 42.\n"
       ^ "       01 SRC PIC 9(3) VALUE \"A,B\".\n"
       ^ ws_out6)
      ~linkage:no_linkage
      {|           MOVE SRC TO N.
           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-f1-move" ~literal:"\"A,B\""
    ~message:
      "numeric item SRC (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare SRC PIC X(3)"
    source

(* Round 6 CBL-76: R3 F1-compute shape — a numeric item initialized
   with a text VALUE is refused at the literal even though the
   procedure would overwrite it with an integer. *)
let test_cbl76_f1_compute_overwrite _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3) VALUE \"A,B\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           COMPUTE N = 40 + 2.
           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-f1-compute" ~literal:"\"A,B\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76, controller addendum A: an 88-level condition name
   with a text VALUE under a numeric conditional variable is refused
   at the 88's VALUE literal (today IF MATCHED faults "Expected
   bytestring constant"). *)
let test_cbl76_88_string _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9 VALUE 1.\n"
        ^ "          88 MATCHED VALUE \"a\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-88-string" ~literal:"\"a\""
    ~message:
      "condition MATCHED of numeric item N (PIC 9) cannot have the \
       alphanumeric VALUE \"a\"; hint: use a numeric VALUE, or declare \
       N PIC X(n)"
    source

(* Round 7 F2 (review R4, controller decision 2): a comment
   carrying a fake VALUE between the 88's VALUE keyword and its real
   literal does not fool acceptance — the AST says "a" — and the
   refusal points at the real literal, not the comment. *)
let test_cbl76_comment_before_illegal _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9 VALUE 1.\n"
        ^ "          88 MATCHED VALUE\n"
        ^ "      *> VALUE 1\n"
        ^ "           \"a\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-comment-before-illegal" ~literal:"\"a\""
    ~message:
      "condition MATCHED of numeric item N (PIC 9) cannot have the \
       alphanumeric VALUE \"a\"; hint: use a numeric VALUE, or declare \
       N PIC X(n)"
    source

(* Round 7 F2: a comment carrying a fake VALUE inside a legal 88
   entry is skipped exactly as the parser skips it — the entry
   stays legal and evaluates the base value (MATCHED is true). *)
(* Lane 36 round 4: WS-OUT is X(3) so the "YES" MOVE is
   exact-width (lane-36 CBL-68); the 88 under test is unchanged. *)
let test_cbl76_comment_inside_legal _ =
  check_value_both ~label:"cbl76-comment-inside-legal"
    ~ws:
      ("       01 N PIC 9 VALUE 1.\n"
      ^ "          88 MATCHED VALUE 1\n"
      ^ "      *> VALUE \"a\"\n" ^ "           .\n"
      ^ "       01 WS-OUT PIC X(3) VALUE \"---\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #594553)"

(* Round 7 F2: a comment carrying a fake VALUE before a numeric
   item's real literal does not move the refusal — CBL-76 points
   at the real "A,B". *)
let test_cbl76_comment_before_item _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9(3) VALUE\n"
        ^ "      *> VALUE \"zzz\"\n"
        ^ "           \"A,B\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-comment-before-item" ~literal:"\"A,B\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 7 F2: an unreadable source file changes nothing about
   acceptance or code — the 88 refusal still fires (AST-only),
   located at the entry with the AST rendering. *)
let test_cbl76_unreadable_88 _ =
  let ws_text =
    "       01 N PIC 9 VALUE 1.\n" ^ "          88 MATCHED VALUE \"a\".\n"
    ^ ws_out6
  in
  let source =
    prog ~id:"LANE37" ~ws:ws_text ~linkage:no_linkage
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
  in
  let path = Filename.temp_file "lane37_cbl76_gone_" ".cabol" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out_noerr oc;
  let program =
    match Parse.parse_file path with
    | Error err ->
        assert_failure
          ("cbl76-unreadable-88: test program must parse: "
         ^ Parse.format_error err)
    | Ok program -> program
  in
  (try Sys.remove path with Sys_error _ -> ());
  (match
     (try
        let _ = Cir_fixture.lower program in
        None
      with Cabol_cps.Transform_error.Error
             (Cabol_cps.Transform_error.StringRule (loc, code, message')) ->
        Some (loc, code, message')
      | Cabol_cps.Transform_error.Error err ->
          assert_failure
            ("cbl76-unreadable-88: expected CBL-76 refusal, got: "
           ^ Cabol_cps.Transform_error.to_string err))
   with
  | None ->
      assert_failure
        "cbl76-unreadable-88: expected CBL-76 refusal, lowered cleanly"
  | Some (loc, code, message') ->
      assert_equal "CBL-76" code;
      assert_equal
        "condition MATCHED of numeric item N (PIC 9) cannot have the \
         alphanumeric VALUE \"a\"; hint: use a numeric VALUE, or declare \
         N PIC X(n)"
        message';
      (* Entry location: the 88's line, at the entry start. *)
      let expected_line, expected_col =
        line_col_of source (index_after source 0 "88 MATCHED")
      in
      assert_equal expected_line loc.Cabol_common.Ast.line_start;
      assert_equal expected_col loc.Cabol_common.Ast.col_start)

(* Round 7 F2: an unreadable source file keeps a legal 88 legal —
   the program lowers and evaluates the base value. *)
(* Lane 36 round 4: WS-OUT is X(3) so the "YES" MOVE is
   exact-width (lane-36 CBL-68); the 88 under test is unchanged. *)
let test_cbl76_unreadable_88_legal _ =
  let ws_text =
    "       01 N PIC 9 VALUE 1.\n" ^ "          88 MATCHED VALUE 1.\n"
    ^ "       01 WS-OUT PIC X(3) VALUE \"---\".\n"
  in
  let source =
    prog ~id:"LANE37" ~ws:ws_text ~linkage:no_linkage
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
  in
  let path = Filename.temp_file "lane37_cbl76_gone_" ".cabol" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out_noerr oc;
  let program =
    match Parse.parse_file path with
    | Error err ->
        assert_failure
          ("cbl76-unreadable-88-legal: test program must parse: "
         ^ Parse.format_error err)
    | Ok program -> program
  in
  (try Sys.remove path with Sys_error _ -> ());
  (match Validator.validate_program program with
  | Validator.Valid -> ()
  | Validator.Invalid errors ->
      assert_failure
        ("cbl76-unreadable-88-legal: expected clean validation, got: "
       ^ String.concat "; "
           (List.map Validator.format_validation_error errors)));
  let uplc =
    compile_source ~label:"cbl76-unreadable-88-legal" ~source
      Cabol_common.Optimization_level.O1
  in
  check_value ~label:"cbl76-unreadable-88-legal @O" ~uplc
    ~arg:unused_datum_arg ~expect:"(con bytestring #594553)"

(* Round 7 F2: same unreadable-source fallback for an item VALUE —
   refusal with the AST rendering at the entry. *)
let test_cbl76_unreadable_item _ =
  let ws_text = "       01 N PIC 9(3) VALUE \"A,B\".\n" ^ ws_out6 in
  let source =
    prog ~id:"LANE37" ~ws:ws_text ~linkage:no_linkage
      {|           GOBACK RETURNING N.
|}
  in
  let path = Filename.temp_file "lane37_cbl76_gone_" ".cabol" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out_noerr oc;
  let program =
    match Parse.parse_file path with
    | Error err ->
        assert_failure
          ("cbl76-unreadable-item: test program must parse: "
         ^ Parse.format_error err)
    | Ok program -> program
  in
  (try Sys.remove path with Sys_error _ -> ());
  (match
     (try
        let _ = Cir_fixture.lower program in
        None
      with Cabol_cps.Transform_error.Error
             (Cabol_cps.Transform_error.StringRule (loc, code, message')) ->
        Some (loc, code, message')
      | Cabol_cps.Transform_error.Error err ->
          assert_failure
            ("cbl76-unreadable-item: expected CBL-76 refusal, got: "
           ^ Cabol_cps.Transform_error.to_string err))
   with
  | None ->
      assert_failure
        "cbl76-unreadable-item: expected CBL-76 refusal, lowered cleanly"
  | Some (loc, code, message') ->
      assert_equal "CBL-76" code;
      assert_equal
        "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
         \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
        message';
      (* The parser records an item entry span from the NAME to the
         DOT, so the fallback location is the name, not the level
         number. *)
      let expected_line, expected_col =
        line_col_of source (index_after source 0 "N PIC 9(3)")
      in
      assert_equal ~printer:string_of_int expected_line
        loc.Cabol_common.Ast.line_start;
      assert_equal ~printer:string_of_int expected_col
        loc.Cabol_common.Ast.col_start)

(* Round 6 CBL-76 near-miss: an 88 with an integer VALUE under a
   numeric conditional stays legal and evaluates (MATCHED is true). *)
(* Lane 36 round 4: WS-OUT is X(3) so the "YES" MOVE is
   exact-width (lane-36 CBL-68); the 88 under test is unchanged. *)
let test_cbl76_88_integer_value _ =
  check_value_both ~label:"cbl76-88-integer-near-miss"
    ~ws:
      ("       01 N PIC 9 VALUE 1.\n"
      ^ "          88 MATCHED VALUE 1.\n"
      ^ "       01 WS-OUT PIC X(3) VALUE \"---\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #594553)"

(* Round 6 CBL-76 near-miss: an 88 with a text VALUE under a PIC X
   conditional stays legal and evaluates. *)
(* Lane 36 round 4: WS-OUT is X(3) so the "YES" MOVE is
   exact-width (lane-36 CBL-68); the 88 under test is unchanged. *)
let test_cbl76_88_picx_value _ =
  check_value_both ~label:"cbl76-88-picx-near-miss"
    ~ws:
      ("       01 N PIC X VALUE \"a\".\n"
      ^ "          88 MATCHED VALUE \"a\".\n"
      ^ "       01 WS-OUT PIC X(3) VALUE \"---\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           IF MATCHED MOVE "YES" TO WS-OUT END-IF.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #594553)"

(* Round 6 CBL-76, controller addendum D: a VALUE literal on a
   continuation line is located on that line (the entry span covers
   both lines; the slicer maps the offset back). *)
let test_cbl76_continuation_line _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3)\n" ^ "           VALUE \"A,B\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-continuation" ~literal:"\"A,B\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 6 CBL-76, controller addendum D: an item declared in a
   copybook is located inside the copybook (entry locs name the
   copybook file, so the slicer reads it back). *)
let test_cbl76_copybook _ =
  let dir = Filename.get_temp_dir_name () in
  let book_name =
    Printf.sprintf "lane37_cbl76_%d.cpy" (Unix.getpid ())
  in
  let book_path = Filename.concat dir book_name in
  let book_stem = Filename.chop_suffix book_name ".cpy" in
  let book_content = "       01 N PIC 9(3) VALUE \"A,B\".\n" in
  let main_source =
    prog ~id:"LANE37"
      ~ws:(Printf.sprintf "       COPY %s.\n" book_stem ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  let main_path = Filename.temp_file "lane37_cbl76_main_" ".cabol" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove book_path with Sys_error _ -> ());
      (try Sys.remove main_path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out_bin book_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc book_content);
      let oc = open_out_bin main_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc main_source);
      let program =
        match Parse.parse_file ~copy_dirs:[ dir ] main_path with
        | Error err ->
            assert_failure
              (Printf.sprintf "cbl76-copybook: test program must parse: %s"
                 (Parse.format_error err))
        | Ok program -> program
      in
      (match Validator.validate_program program with
      | Validator.Valid -> ()
      | Validator.Invalid errors ->
          assert_failure
            (Printf.sprintf
               "cbl76-copybook: expected clean validation, got: %s"
               (String.concat "; "
                  (List.map Validator.format_validation_error errors))));
      let loc, code, message =
        match
          (try
             let _ = Cir_fixture.lower program in
             None
           with Cabol_cps.Transform_error.Error
                  (Cabol_cps.Transform_error.StringRule
                     (loc, code, message)) ->
             Some (loc, code, message)
           | Cabol_cps.Transform_error.Error err ->
               assert_failure
                 (Printf.sprintf "cbl76-copybook: expected CBL-76 refusal, got: %s"
                    (Cabol_cps.Transform_error.to_string err)))
        with
        | None ->
            assert_failure
              "cbl76-copybook: expected CBL-76 refusal, lowered cleanly"
        | Some refusal -> refusal
      in
      let expected_line, expected_col =
        line_col_of book_content (index_after book_content 0 "\"A,B\"")
      in
      (* Lane 36 round 4 (D4): printed columns are 1-based; the stored
         [line_col_of] column stays 0-based. *)
      let expected_full =
        Printf.sprintf "%s:%d:%d: error: [CBL-76] %s" book_path
          expected_line (expected_col + 1)
          "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
           \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
      in
      let actual_full =
        Cabol_cps.Transform_error.to_string
          (Cabol_cps.Transform_error.StringRule (loc, code, message))
      in
      assert_equal ~msg:"cbl76-copybook: located CBL-76 refusal" expected_full
        actual_full)

(* Round 6 CBL-76 LSP (controller decisions 1/6): the refusal surfaces
   as an LSP diagnostic with code CBL-76. analyze_document works on
   the in-memory buffer, so the source-slice locator uses the entry-
   location fallback (the same fallback the compiler uses for unsaved
   buffers); the range covers the entry start. *)
let test_cbl76_lsp_diagnostic _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3) VALUE \"A,B\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  let _, diagnostics =
    Cabol_lsp.Diagnostics.analyze_document ~filename:"cbl76-lsp.cabol"
      source
  in
  let cbl76 =
    List.filter
      (fun (diagnostic : Lsp.Types.Diagnostic.t) ->
        diagnostic.code = Some (`String "CBL-76"))
      diagnostics
  in
  match cbl76 with
  | [ diagnostic ] ->
      assert_equal
        "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
         \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)"
        diagnostic.message ~msg:"cbl76-lsp: message";
      (* Entry locations start at the item name (parser.mly entry
         rules use $startpos(name)), like the CBL-61 convention. *)
      let expected_line, expected_col =
        line_col_of source (index_after source 0 "01 N" + 3)
      in
      assert_equal (expected_line - 1) diagnostic.range.start.line
        ~msg:"cbl76-lsp: range start line";
      assert_equal expected_col diagnostic.range.start.character
        ~msg:"cbl76-lsp: range start character"
  | _ ->
      assert_failure
        (Printf.sprintf
           "cbl76-lsp: expected exactly one LSP CBL-76 diagnostic, got %d"
           (List.length cbl76))

(* Round 6 CBL-76 Midnight parity (controller decisions 1/6): the same
   declaration under a Midnight target is NOT CBL-76 (the check is
   Cardano-gated) — it lowers through the untouched Midnight route
   (whose own MIDNIGHT-TYPE-002 fires later in their pipeline, byte-
   identically at HEAD and base). *)
let test_cbl76_midnight_parity _ =
  let source =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. MID76.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(6) VALUE \"------\".\n       LINKAGE SECTION.\n       01 RUN-INPUTS.\n          05 IN-VAL PIC 9.\n       PROCEDURE DIVISION.\n       ENTRY-POINT RUN USING IN-VAL.\n           MOVE \"hi\" TO OUT.\n           GOBACK RETURNING OUT.\n       END CONTRACT MID76.\n"
  in
  let program =
    match Parse.parse_string ~filename:"cbl76-midnight.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "cbl76-midnight: test program must parse: %s"
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
  | Validator.Valid -> ()
  | Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "cbl76-midnight: expected clean validation, got: %s"
           (String.concat "; "
              (List.map Validator.format_validation_error errors))));
  match
    (try
       let _ = Cir_fixture.lower program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None -> ()
  | Some (Cabol_cps.Transform_error.StringRule (_, "CBL-76", _)) ->
      assert_failure
        "cbl76-midnight: CBL-76 must not fire on a Midnight target"
  | Some err ->
      assert_failure
        (Printf.sprintf "cbl76-midnight: expected clean lowering, got: %s"
           (Cabol_cps.Transform_error.to_string err))

(* Round 7 D6 (controller decision 6): CBL-76 runs before the
   PIC/VALUE width check — a numeric item whose text VALUE also
   mismatches the width reports CBL-76 at the literal, not the
   width error. *)
let test_cbl76_item_width_now_cbl76 _ =
  let source =
    prog ~id:"LANE37"
      ~ws:("       01 N PIC 9(3) VALUE \"A\".\n" ^ ws_out6)
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  lower_cbl76_file ~needle:"cbl76-item-width-now-cbl76" ~literal:"\"A\""
    ~message:
      "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
       \"A\"; hint: use VALUE 42, or declare N PIC X(3)"
    source

(* Round 7 D6: on a Midnight target CBL-76 stays silent and the
   width check still owns the mismatch (Midnight lowering
   untouched): `PIC 9(3) VALUE "A"` is the width error, never
   CBL-76. *)
let test_cbl76_midnight_width_kept _ =
  let source =
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. MID76W.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 N PIC 9(3) VALUE \"A\".\n       01 OUT PIC X(6) VALUE \"------\".\n       LINKAGE SECTION.\n       01 RUN-INPUTS.\n          05 IN-VAL PIC 9.\n       PROCEDURE DIVISION.\n       ENTRY-POINT RUN USING IN-VAL.\n           MOVE \"hi\" TO OUT.\n           GOBACK RETURNING OUT.\n       END CONTRACT MID76W.\n"
  in
  let program =
    match Parse.parse_string ~filename:"cbl76-midnight-width.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "cbl76-midnight-width: test program must parse: %s"
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
  | Validator.Valid -> ()
  | Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf
           "cbl76-midnight-width: expected clean validation, got: %s"
           (String.concat "; "
              (List.map Validator.format_validation_error errors))));
  match
    (try
       let _ = Cir_fixture.lower program in
       None
     with Cabol_cps.Transform_error.Error err -> Some err)
  with
  | None ->
      assert_failure
        "cbl76-midnight-width: expected the width refusal, lowered cleanly"
  | Some (Cabol_cps.Transform_error.StringRule (_, "CBL-76", _)) ->
      assert_failure
        "cbl76-midnight-width: CBL-76 must not fire on a Midnight target"
  | Some (Cabol_cps.Transform_error.UnsupportedPattern msg) ->
      assert_bool
        "cbl76-midnight-width: width refusal names the mismatch"
        (count_sub "but VALUE literal is 1 bytes" msg > 0)
  | Some err ->
      assert_failure
        (Printf.sprintf
           "cbl76-midnight-width: expected the width refusal, got: %s"
           (Cabol_cps.Transform_error.to_string err))

(* Round 6 F2 (reviewer probes F2-shadow-string/unstring/delimiter,
   controller decision 3; superseded by user decision 2026-10-30b):
   N is declared twice inside the single 01 GRP record, so the G1(a)
   declaration pre-pass refuses the program at the second
   declaration before any STRING/UNSTRING use. *)
let f2_ws =
  "       01 GRP.\n"
  ^ "          05 N PIC 9(3) VALUE 42.\n"
  ^ "          05 MID.\n"
  ^ "             10 N PIC X(3) VALUE \"A,B\".\n"
  ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n"

(* Round 6 G1(a) (user decision 2026-10-30b): N is declared twice
   inside 01 GRP (N OF GRP and N OF MID), so the declaration
   pre-pass refuses at the second declaration's name. *)
let test_f2_shadow_string _ =
  let source =
    prog ~id:"LANE37" ~ws:f2_ws ~linkage:no_linkage
      {|           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"f2-shadow-string"
    ~keyword:"N PIC X(3) VALUE \"A,B\"" ~code:"CBL-77"
    ~message:
      "N is declared twice in record GRP (N OF GRP, N OF MID); rename one"
    source

(* Round 6 G1(a): same declaration refusal at the UNSTRING program
   (the use never lowers). *)
let test_f2_shadow_unstring _ =
  let source =
    prog ~id:"LANE37" ~ws:f2_ws ~linkage:no_linkage
      {|           UNSTRING N OF GRP DELIMITED BY "," INTO OUT
           END-UNSTRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"f2-shadow-unstring"
    ~keyword:"N PIC X(3) VALUE \"A,B\"" ~code:"CBL-77"
    ~message:
      "N is declared twice in record GRP (N OF GRP, N OF MID); rename one"
    source

(* Round 6 G1(a): same declaration refusal at the STRING
   delimiter program (the use never lowers). *)
let test_f2_shadow_delimiter _ =
  let source =
    prog ~id:"LANE37" ~ws:f2_ws ~linkage:no_linkage
      {|           STRING "XA,BY" DELIMITED BY N OF GRP INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"f2-shadow-delimiter"
    ~keyword:"N PIC X(3) VALUE \"A,B\"" ~code:"CBL-77"
    ~message:
      "N is declared twice in record GRP (N OF GRP, N OF MID); rename one"
    source

(* Round 6 G1(a) (user decision 2026-10-30b): the twin programs
   carry the same doubly-declared WS block, so they are refused at
   the second declaration like the shadow programs; the old twin
   values no longer apply. *)
let test_f2_twin_string _ =
  let source =
    prog ~id:"LANE37" ~ws:f2_ws ~linkage:no_linkage
      {|           STRING N OF MID DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"f2-twin-string"
    ~keyword:"N PIC X(3) VALUE \"A,B\"" ~code:"CBL-77"
    ~message:
      "N is declared twice in record GRP (N OF GRP, N OF MID); rename one"
    source

let test_f2_twin_unstring _ =
  let source =
    prog ~id:"LANE37" ~ws:f2_ws ~linkage:no_linkage
      {|           UNSTRING N OF MID DELIMITED BY "," INTO OUT
           END-UNSTRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"f2-twin-unstring"
    ~keyword:"N PIC X(3) VALUE \"A,B\"" ~code:"CBL-77"
    ~message:
      "N is declared twice in record GRP (N OF GRP, N OF MID); rename one"
    source

let test_f2_twin_delimiter _ =
  let source =
    prog ~id:"LANE37" ~ws:f2_ws ~linkage:no_linkage
      {|           STRING "XA,BY" DELIMITED BY N OF MID INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"f2-twin-delimiter"
    ~keyword:"N PIC X(3) VALUE \"A,B\"" ~code:"CBL-77"
    ~message:
      "N is declared twice in record GRP (N OF GRP, N OF MID); rename one"
    source

(* Round 6 F3 (reviewer probes F3-loop-string/length, controller
   decision 4): a PERFORM VARYING/UNTIL accumulator carries the
   item's value, so reads classify as the item's own declaration —
   STRING formats the PIC 9(3) digits "042" and LENGTH OF N is the
   constant 3. The round-5 head exited 6 ("Expected bytestring
   constant" / "Expected list constant") here. *)
let f3_ws =
  "       01 N PIC 9(3) VALUE 0.\n"
  ^ "       01 J PIC 9 VALUE 0.\n"
  ^ "       01 L PIC 9(3).\n"
  ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n"

let test_f3_loop_string _ =
  check_value_both ~label:"f3-loop-string"
    ~ws:f3_ws ~linkage:no_linkage
    ~stmts:
      {|           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1
               ADD 42 TO N
           END-PERFORM.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

let test_f3_loop_length _ =
  check_value_both ~label:"f3-loop-length"
    ~ws:f3_ws ~linkage:no_linkage
    ~stmts:
      {|           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1
               ADD 42 TO N
           END-PERFORM.
           COMPUTE L = LENGTH OF N.
           GOBACK RETURNING L.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Round 6 F3 (controller decision 4): LENGTH OF a PIC X accumulator
   is the run-time byte length — the loop MOVEs 6 bytes into A, so
   6. Base faults "Expected list constant" here (no base success
   changes). *)
(* Lane 36 round 4: the looped MOVE literal must be exact-width
   (lane-36 CBL-68), so A is X(6) holding "abcdef" and the tracked
   length stays 6. *)
let test_f3_picx_acc_length _ =
  check_value_both ~label:"f3-picx-acc-length"
    ~ws:
      ("       01 A PIC X(6) VALUE \"abcdef\".\n"
      ^ "       01 J PIC 9 VALUE 0.\n"
      ^ "       01 L PIC 9(3).\n")
    ~linkage:no_linkage
    ~stmts:
      {|           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1
               MOVE "abcdef" TO A
           END-PERFORM.
           COMPUTE L = LENGTH OF A.
           GOBACK RETURNING L.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 6)"

(* Compile with CABOL_DEBUG_PERFORM_CALL_BUDGET=0 in a forked child
   (OUnit forbids mutating our own environment); the parent reads
   the UPLC back. Mirrors the reg_D9 isolated-compile pattern. *)
let compile_isolated_budget0 ~label ~source level =
  let out_path = Filename.temp_file "reg_cbl37_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_cbl37_err_" ".txt" in
  match Unix.fork () with
  | 0 -> (
      (try
         Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" "0";
         let uplc = compile_source ~label ~source level in
         let oc = open_out_bin out_path in
         Fun.protect
           ~finally:(fun () -> close_out_noerr oc)
           (fun () -> output_string oc uplc);
         exit 0
       with exn ->
         (try
            let oc = open_out_bin err_path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc (Printexc.to_string exn))
          with Sys_error _ -> ());
         exit 1))
  | pid ->
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          let msg =
            try read_file err_path with Sys_error _ -> "child failed"
          in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure
            (Printf.sprintf "%s: isolated compile failed: %s" label msg));
      let uplc = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ());
      uplc

(* Round 6 F3 (reviewer probe F3-function-param, controller decision
   4): with every paragraph forced into a function, FORMAT-N's N is
   a parameter carrying the item — STRING formats "042". The
   round-5 head faulted "Expected bytestring constant" here. *)
let test_f3_function_param_budget0 _ =
  require_pluc ();
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9(3) VALUE 42.\n"
        ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
      ~linkage:no_linkage
      {|           PERFORM FORMAT-N.
           PERFORM FORMAT-N.
           GOBACK RETURNING OUT.
       FORMAT-N.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
|}
  in
  List.iter
    (fun level ->
      let uplc = compile_isolated_budget0 ~label:"f3-function-param" ~source level in
      check_value ~label:"f3-function-param @O" ~uplc ~arg:unused_datum_arg
        ~expect:
          "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)")
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

(* Round 6 pre-pass (controller decision 2): a direct alphanumeric
   MOVE into a numeric never reaches lowering (the OX-D03 seam guard
   refuses TYPE003, like the CLI) — bytes enter numeric-typed
   storage through unchecked positions (here SET, then a
   numeric-to-numeric MOVE the declared-type checker waves
   through). The fixpoint taints I then N, so the later STRING
   keeps base behavior ("A,B" plus padding) instead of formatting
   an integer that is not there. *)
let test_pp_tainted_move_string _ =
  check_value_both ~label:"pp-tainted-move-string"
    ~ws:
      ("       01 N PIC 9(3) VALUE 42.\n"
      ^ "       01 I PIC 9(3) VALUE 0.\n"
      ^ "       01 SRC PIC X(3) VALUE \"A,B\".\n"
      ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           SET I TO SRC.
           MOVE I TO N.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

(* Round 7 (controller decision 1): LENGTH OF a write-unproven
   PIC 9 keeps the base list-count lowering (the base exe faults
   with "Expected list constant" there; the Cardano IR backend
   lowers the ill-typed list count to an error term, so pluc now
   reports "Encountered error term" for the same fault).
   The round-6 run-time-bytes pin (5) encoded the deny-list taint;
   the allow-list proves nothing for N (SET I TO bytes, MOVE I TO
   N), so the outcome is base behavior, not a decided digit. *)
let test_pp_tainted_move_length _ =
  check_fault_both ~label:"pp-tainted-move-length"
    ~ws:
      ("       01 N PIC 9(3) VALUE 42.\n"
      ^ "       01 I PIC 9(5) VALUE 0.\n"
      ^ "       01 SRC PIC X(5) VALUE \"A,BCD\".\n"
      ^ "       01 L PIC 9(3).\n")
    ~linkage:no_linkage
    ~stmts:
      {|           SET I TO SRC.
           MOVE I TO N.
           COMPUTE L = LENGTH OF N.
           GOBACK RETURNING L.
|}
    ~arg:unused_datum_arg ~needle:"Encountered error term"

(* Round 6 pre-pass: SET index TO a byte-capable value taints the
   index — STRING keeps base behavior. *)
let test_pp_tainted_set_string _ =
  check_value_both ~label:"pp-tainted-set-string"
    ~ws:
      ("       01 I PIC 9(3) VALUE 0.\n"
      ^ "       01 X PIC X(3) VALUE \"A,B\".\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           SET I TO X.
           STRING I DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #412c422d2d2d)"

(* Round 6 pre-pass near-miss: SET index TO an integer is not a
   byte store — the digits rule still applies ("005"). *)
let test_pp_untainted_set_digits _ =
  check_value_both ~label:"pp-untainted-set-digits"
    ~ws:("       01 I PIC 9(3) VALUE 0.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           SET I TO 5.
           STRING I DELIMITED BY SIZE INTO WS-OUT END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #3030352d2d2d)"

(* Round 6 pre-pass: COMPUTE of a single tainted-numeric operand
   stores it verbatim (a direct alphanumeric COMPUTE source never
   reaches lowering — OX-D03 refuses TYPE001) — N is tainted,
   STRING keeps base behavior. *)
let test_pp_tainted_compute_string _ =
  check_value_both ~label:"pp-tainted-compute-string"
    ~ws:
      ("       01 N PIC 9(3) VALUE 0.\n"
      ^ "       01 I PIC 9(3) VALUE 0.\n"
      ^ "       01 X PIC X(3) VALUE \"A,B\".\n"
      ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
    ~linkage:no_linkage
    ~stmts:
      {|           SET I TO X.
           COMPUTE N = I.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
    ~arg:unused_datum_arg
    ~expect:"(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"

(* Round 9 interplay (a), controller decision 3: a multiply-bound
   PIC 9 name keeps the base term (lane-29 exempt — here H's N,
   VALUE 7); the lane-37 classifier classifies exactly that term's
   storage, so STRING digits apply to it when proven. HEAD ACCEPTs
   with "007" where base faults "Expected bytestring constant". *)
(* Round 9 interplay (a), controller decision 3 — lane 39 re-pin
   (user decision 2026-10-30): a multiply-bound PIC 9 name is refused
   with CBL-77 instead of keeping the base term. The lane-29
   exemption the old expectation pinned ("H's N, digits 007") is
   superseded for data-name references; the qualified form reads
   exactly one declaration. *)
let test_interplay_multiply_pic9_string _ =
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 G.\n"
        ^ "       05 N PIC 9(3) VALUE 42.\n"
        ^ "       01 H.\n"
        ^ "       05 N PIC 9(3) VALUE 7.\n"
        ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
      ~linkage:no_linkage
      {|           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
|}
  in
  assert_lane37_refused ~needle:"interplay-multiply-pic9"
    ~keyword:"N DELIMITED" ~code:"CBL-77"
    ~message:"N is ambiguous (N OF G, N OF H); qualify it"
    source

(* Round 9 interplay (c), controller decision 3: LENGTH OF a
   single-binding numeric table counts the list (3), unchanged — the
   scalar digit-width rule does not fire for tables (a width rule
   would give 2 for PIC 9(2)). *)
let test_interplay_length_numeric_table _ =
  check_value_both ~label:"interplay-length-numtab"
    ~ws:
      ("       01 T PIC 9(2) OCCURS 3 TIMES VALUE 5.\n"
      ^ "       01 L PIC 9(2) VALUE 0.\n")
    ~linkage:no_linkage
    ~stmts:{|           COMPUTE L = LENGTH OF T.
           GOBACK RETURNING L.
|}
    ~arg:unused_datum_arg ~expect:"(con integer 3)"

(* Round 9 interplay (d), controller decision 3: a threaded
   function-paragraph parameter carrying a PIC 9 item formats "042"
   in STRING both when every paragraph is forced into a function
   (CABOL_DEBUG_PERFORM_CALL_BUDGET=0) and at the default budget. *)
let test_interplay_threaded_param_budgets _ =
  require_pluc ();
  let source =
    prog ~id:"LANE37"
      ~ws:
        ("       01 N PIC 9(3) VALUE 42.\n"
        ^ "       01 OUT PIC X(24) VALUE \"------------------------\".\n")
      ~linkage:no_linkage
      {|           PERFORM FORMAT-N.
           PERFORM FORMAT-N.
           GOBACK RETURNING OUT.
       FORMAT-N.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
|}
  in
  let expect =
    "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)"
  in
  List.iter
    (fun level ->
      let uplc =
        compile_source ~label:"interplay-threaded-dflt" ~source level
      in
      check_value ~label:"interplay-threaded-dflt @O" ~uplc
        ~arg:unused_datum_arg ~expect;
      let uplc0 =
        compile_isolated_budget0 ~label:"interplay-threaded-zero" ~source
          level
      in
      check_value ~label:"interplay-threaded-zero @O" ~uplc:uplc0
        ~arg:unused_datum_arg ~expect)
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let suite =
  "lane37_string_digits_length"
  >::: [
         "digits-user-example" >:: test_digits_user_example;
         "digits-zero" >:: test_digits_zero;
         "digits-max" >:: test_digits_max;
         "digits-overflow" >:: test_digits_overflow;
         "digits-negative-unsigned" >:: test_digits_negative_unsigned;
         "digits-literal" >:: test_digits_literal;
         "digits-occurs-elem" >:: test_digits_occurs_elem;
         "digits-picx-occurs-source" >:: test_digits_picx_occurs_source;
         "digits-picx-occurs-delimiter"
         >:: test_digits_picx_occurs_delimiter;
         "digits-two-sources" >:: test_digits_two_sources;
         "cbl66-signed-source" >:: test_cbl66_signed_source;
         "cbl67-string-literal-delimiter"
         >:: test_cbl67_string_literal_delimiter;
         "cbl67-string-pic9-delimiter" >:: test_cbl67_string_pic9_delimiter;
         "cbl67-unstring-literal-delimiter"
         >:: test_cbl67_unstring_literal_delimiter;
         "cbl67-unstring-pic9-delimiter"
         >:: test_cbl67_unstring_pic9_delimiter;
         "cbl67-signed-delimiter" >:: test_cbl67_signed_delimiter;
         "length-picx-scalar" >:: test_length_picx_scalar;
         "length-picx-after-move" >:: test_length_picx_after_move;
         "length-list-unchanged" >:: test_length_list_unchanged;
         "length-pic9-3" >:: test_length_pic9_3;
         "length-pic9-1" >:: test_length_pic9_1;
         "length-pics9-4" >:: test_length_pics9_4;
         "length-picz-3" >:: test_length_picz_3;
         "length-picstar-3" >:: test_length_picstar_3;
         "cbl71-group" >:: test_cbl71_group;
         "r7-88-numeric-string" >:: test_r7_88_numeric_string;
         "r7-88-numeric-length" >:: test_r7_88_numeric_length;
         "r7-88-picx-length" >:: test_r7_88_picx_length;
         "r7-88-picx-string" >:: test_r7_88_picx_string;
         "r7-88-real-group-length" >:: test_r7_88_real_group_length;
         "r7-linkage-cache-string" >:: test_r7_linkage_cache_string;
         "r7-linkage-cache-length" >:: test_r7_linkage_cache_length;
         "cbl72-unstring-numeric" >:: test_cbl72_unstring_numeric;
         "cbl73-no-pic" >:: test_cbl73_no_pic;
         "unstring-picx-source" >:: test_unstring_picx_source;
         "r4-length-group-table" >:: test_r4_length_group_table;
         "r4-qualified-string-unsigned" >:: test_r4_qualified_string_unsigned;
         "r4-qualified-multi-string" >:: test_r4_qualified_multi_string;
         "r4-alias-unstring-bytes" >:: test_r4_alias_unstring_bytes;
         "r4-alias-delimiter-bytes" >:: test_r4_alias_delimiter_bytes;
         "r4-qualified-cbl69-signed" >:: test_r4_qualified_cbl69_signed;
         "r4-qualified-cbl70-string-delimiter"
         >:: test_r4_qualified_cbl70_string_delimiter;
         "r4-qualified-cbl70-unstring-delimiter"
         >:: test_r4_qualified_cbl70_unstring_delimiter;
         "r4-qualified-cbl72-unstring-source"
         >:: test_r4_qualified_cbl72_unstring_source;
         "r4-qualified-cbl73-no-pic" >:: test_r4_qualified_cbl73_no_pic;
         "r4-alias-delimiter-numeric" >:: test_r4_alias_delimiter_numeric;
         "r4-alias-unstring-numeric" >:: test_r4_alias_unstring_numeric;
         "r4-lengthof-qualified-parse-error"
         >:: test_r4_lengthof_qualified_parse_error;
         "r5-multi-qualified-shadowed" >:: test_r5_multi_qualified_shadowed;
         "r5-group-subordinate-string"
         >:: test_r5_redefines_group_subordinate_string;
         "r5-group-subordinate-unstring"
         >:: test_r5_redefines_group_subordinate_unstring;
         "r5-group-subordinate-delimiter"
         >:: test_r5_redefines_group_subordinate_delimiter;
         "cbl76-alphanumeric-literal" >:: test_cbl76_alphanumeric_literal;
         "cbl76-signed-text" >:: test_cbl76_signed_text;
         "cbl76-spaces" >:: test_cbl76_spaces;
         "cbl76-low-values" >:: test_cbl76_low_values;
         "cbl76-hex" >:: test_cbl76_hex;
         "cbl76-nested-level" >:: test_cbl76_nested_level;
         "cbl76-redefines-own-text-value"
         >:: test_cbl76_redefines_own_text_value;
         "cbl76-f1-move-source" >:: test_cbl76_f1_move_source;
         "cbl76-f1-compute-overwrite" >:: test_cbl76_f1_compute_overwrite;
         "cbl76-near-miss-numeric" >:: test_cbl76_near_miss_numeric;
         "cbl76-near-miss-zero" >:: test_cbl76_near_miss_zero;
         "cbl76-near-miss-picx" >:: test_cbl76_near_miss_picx;
         "cbl76-near-miss-redefines-alias"
         >:: test_cbl76_near_miss_redefines_alias;
         "cbl76-88-string" >:: test_cbl76_88_string;
         "cbl76-comment-before-illegal" >:: test_cbl76_comment_before_illegal;
         "cbl76-comment-inside-legal" >:: test_cbl76_comment_inside_legal;
         "cbl76-comment-before-item" >:: test_cbl76_comment_before_item;
         "cbl76-unreadable-88" >:: test_cbl76_unreadable_88;
         "cbl76-unreadable-88-legal" >:: test_cbl76_unreadable_88_legal;
         "cbl76-unreadable-item" >:: test_cbl76_unreadable_item;
         "cbl76-88-integer-near-miss" >:: test_cbl76_88_integer_value;
         "cbl76-88-picx-near-miss" >:: test_cbl76_88_picx_value;
         "cbl76-continuation-line" >:: test_cbl76_continuation_line;
         "cbl76-copybook" >:: test_cbl76_copybook;
         "cbl76-lsp-diagnostic" >:: test_cbl76_lsp_diagnostic;
         "cbl76-midnight-parity" >:: test_cbl76_midnight_parity;
         "cbl76-item-width-now-cbl76" >:: test_cbl76_item_width_now_cbl76;
         "cbl76-midnight-width-kept" >:: test_cbl76_midnight_width_kept;
         "f2-shadow-string" >:: test_f2_shadow_string;
         "f2-shadow-unstring" >:: test_f2_shadow_unstring;
         "f2-shadow-delimiter" >:: test_f2_shadow_delimiter;
         "f2-twin-string" >:: test_f2_twin_string;
         "f2-twin-unstring" >:: test_f2_twin_unstring;
         "f2-twin-delimiter" >:: test_f2_twin_delimiter;
         "f3-loop-string" >:: test_f3_loop_string;
         "f3-loop-length" >:: test_f3_loop_length;
         "f3-picx-acc-length" >:: test_f3_picx_acc_length;
         "f3-function-param-budget0" >:: test_f3_function_param_budget0;
         "interplay-multiply-pic9" >:: test_interplay_multiply_pic9_string;
         "interplay-length-numtab" >:: test_interplay_length_numeric_table;
         "interplay-threaded-budgets"
         >:: test_interplay_threaded_param_budgets;
         "pp-tainted-move-string" >:: test_pp_tainted_move_string;
         "pp-tainted-move-length" >:: test_pp_tainted_move_length;
         "pp-tainted-set-string" >:: test_pp_tainted_set_string;
         "pp-untainted-set-digits" >:: test_pp_untainted_set_digits;
         "pp-tainted-compute-string" >:: test_pp_tainted_compute_string;
         "no-formatter-when-unused" >:: test_no_formatter_when_unused;
         "formatter-shared" >:: test_formatter_shared;
       ]

let () = run_test_tt_main suite
