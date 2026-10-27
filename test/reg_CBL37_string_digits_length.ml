(** Lane 37 (user decision 2026-10-27): COBOL STRING numeric sources
    (S1: CBL-66 for signed sources, digits for unsigned PIC 9 and
    integer literals), numeric-delimiter refusals (S2: CBL-67), and
    LENGTH OF on a PIC X scalar (S3: run-time byte length).

    Representation: an unsigned WS PIC 9 item holds a UPLC integer, so
    at the base commit 0a2b269ac every program below that uses one as
    a STRING source compiles and then rejects in pluc with
    "Type mismatch: Expected bytestring constant" (staging-exe probes
    P01/P02/P03/P18 in the lane report); a PIC X OCCURS element used
    as a source or delimiter faults the same way there (probes P04/P07
    — the existing COBOL decision that an element behaves like any
    alphanumeric item, fixed in this lane); numeric delimiters compile
    and fault there too (probes P05/P06/P10/P11, now CBL-67); LENGTH
    OF on a PIC X scalar compiles and faults with "Expected list
    constant" there (probes P12/P19, now the byte length). Every
    value test below fails at the base and passes here; every refusal
    test compiles cleanly at the base (no refusal) and is refused
    here. Checks run at O1 and default (O3) through
    Compile.compile_from_cps with the fixed pluc. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform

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
    Transform.transform_program_with_locations program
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
   transform's CBL-66/67 checks). *)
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
       let _ = Transform.transform_program program in
       None
     with Cabol_cps.Transform_error.Error
            (Cabol_cps.Transform_error.StringRule (loc, code, message)) ->
       Some (loc, code, message)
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
   no spans and the lane adds no parser edits). *)
let assert_lane37_refused ~needle ~keyword ~code ~message source =
  let expected_line, expected_col =
    line_col_of source (index_after source 0 keyword)
  in
  let loc, actual_code, actual_message = lower_lane37_rule ~needle source in
  let expected_full =
    Printf.sprintf "lane37.cabol:%d:%d: error: [%s] %s" expected_line
      expected_col code message
  in
  let actual_full =
    Cabol_cps.Transform_error.to_string
      (Cabol_cps.Transform_error.StringRule (loc, actual_code, actual_message))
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

(* S1: an unsigned PIC 9 drops the sign. *)
let test_digits_negative_unsigned _ =
  check_value_both ~label:"digits-negsign"
    ~ws:("       01 WS-N PIC 9(3) VALUE -5.\n" ^ ws_out6)
    ~linkage:no_linkage
    ~stmts:
      {|           STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
    ~arg:unused_datum_arg ~expect:"(con bytestring #4e3d3030352d)"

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

(* S1/CBL-66: a signed numeric source is a located compile error. *)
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
  assert_lane37_refused ~needle:"WS-S" ~keyword:"STRING" ~code:"CBL-66"
    ~message:
      "STRING source WS-S is signed (PIC S9(3)); use an unsigned PIC 9 \
       or alphanumeric item."
    source

(* S2/CBL-67: an integer literal delimiter in STRING is refused. *)
let test_cbl67_string_literal_delimiter _ =
  let source =
    prog ~id:"LANE37" ~ws:ws_out6 ~linkage:no_linkage
      {|           STRING "A1B" DELIMITED BY 1 INTO WS-OUT
           END-STRING.
           GOBACK RETURNING WS-OUT.
|}
  in
  assert_lane37_refused ~needle:"DELIMITED" ~keyword:"STRING"
    ~code:"CBL-67"
    ~message:
      "STRING delimiter must be alphanumeric: it is the numeric literal \
       1."
    source

(* S2/CBL-67: a PIC 9 delimiter in STRING is refused. *)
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
    ~code:"CBL-67"
    ~message:
      "STRING delimiter must be alphanumeric: WS-D is declared as PIC \
       9(1)."
    source

(* S2/CBL-67: an integer literal delimiter in UNSTRING is refused. *)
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
    ~code:"CBL-67"
    ~message:
      "UNSTRING delimiter must be alphanumeric: it is the numeric \
       literal 1."
    source

(* S2/CBL-67: a PIC 9 delimiter in UNSTRING is refused. *)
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
    ~code:"CBL-67"
    ~message:
      "UNSTRING delimiter must be alphanumeric: WS-D is declared as \
       PIC 9(1)."
    source

(* S2/CBL-67: a signed item as delimiter reports the delimiter rule,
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
    ~code:"CBL-67"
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

(* S3: the length tracks the value the item holds now (verbatim MOVE
   of a shorter value). *)
let test_length_picx_after_move _ =
  check_value_both ~label:"length-picx-move"
    ~ws:
      ("       01 WS-NAME PIC X(5) VALUE \"ABCDE\".\n"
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
         "no-formatter-when-unused" >:: test_no_formatter_when_unused;
         "formatter-shared" >:: test_formatter_shared;
       ]

let () = run_test_tt_main suite
