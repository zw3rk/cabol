(** Lane 37 round 5 (controller decision, ONE resolution): base-vs-HEAD
    parity matrix over operand form {bare, OF record, OF a OF b, same
    subordinate name in two groups} x declaration {PIC 9(n) VALUE int,
    PIC 9(n) VALUE "text", PIC 9(n) no VALUE, PIC S9, PIC-less VALUE
    int, PIC X, direct REDEFINES over PIC X / over PIC 9 (whole and
    partial window), subordinate of a REDEFINES group over PIC X /
    PIC 9 (whole and partial), BINARY/DATA usage, table element} x use
    {STRING source, STRING delimiter, UNSTRING source, UNSTRING
    delimiter, LENGTH OF where it parses}.

    GENERATED — do not hand-edit. Generator:
    scratchpad/takeover/strdigits/r5/gen_matrix.py (cell templates) +
    scratchpad/takeover/strdigits/r5/emit_test.py (this file). Base
    outcomes were recorded with the base compiler exe
    (cost-run/baseline-r12-wt/_build/default/src/cabol.exe, 0a2b269ac;
    path recorded here, never executed by this test) at -O1 and
    default with pluc 0.2.0; -O1 and default agreed on every cell.
    HEAD outcomes below are asserted at O1 and default (O3) through
    the in-process pipeline with the real pluc on PATH.

    Invariant (checked by test_matrix_invariant over the pinned
    pairs): base success -> HEAD identical; base fault -> HEAD
    decided digits, a decided CBL code, or the identical base fault
    (partial windows over byte bases and the other keep-today-path
    shapes preserve the base fault by design, controller decision
    1). *)

open OUnit2

module Parse = Cabol_parser.Parse
module Validator = Cabol_validation.Validator
module Transform = Cabol_cps.Transform

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    failwith
      "reg_CBL37_string_digits_parity requires pluc on PATH; refusing to \
       pass without the real evaluator"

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
  let uplc_path = Filename.temp_file "reg_cbl37_parity_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_cbl37_parity_" ".out" in
      let stderr_path = Filename.temp_file "reg_cbl37_parity_" ".err" in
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

let unused_datum_arg =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Constr 0 [I 0]]]]]))"
    txinfo

let prog ~ws ~stmts =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M37P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s       END CONTRACT M37P.
|}
    ws stmts

(** Lower [source] for a lane-37 refusal, returning [None] when the
    program lowers cleanly. Validation must be clean first. *)
let lower_string_rule_opt source =
  let program =
    match Parse.parse_string ~filename:"m37parity.cabol" source with
    | Error err ->
        assert_failure
          (Printf.sprintf "parity matrix program must parse: %s"
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Validator.validate_program program with
   | Validator.Valid -> ()
   | Validator.Invalid errors ->
       assert_failure
         (Printf.sprintf "expected clean validation before lowering, got: %s"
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
          (Printf.sprintf "expected lane-37 refusal, got: %s"
             (Cabol_cps.Transform_error.to_string err)))
  with
  | None -> None
  | Some (_loc, code, message) -> Some (code, message)

type head_expect = Value of string | Cbl of string * string | EvalFault of string
type base_pinned = BaseValue of string | BaseFault of string
type row = {
  name : string;
  ws : string;
  stmts : string;
  base : base_pinned;
  head : head_expect;
}

(* base: BaseFault eval-fault *)
let row_g_pic9_int_bare_ssrc =
  { name = "g-pic9-int-bare-ssrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_bare_sdel =
  { name = "g-pic9-int-bare-sdel";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_bare_usrc =
  { name = "g-pic9-int-bare-usrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_bare_udel =
  { name = "g-pic9-int-bare-udel";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_bare_len =
  { name = "g-pic9-int-bare-len";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_qual_ssrc =
  { name = "g-pic9-int-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_qual_sdel =
  { name = "g-pic9-int-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_qual_usrc =
  { name = "g-pic9-int-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pic9_int_qual_udel =
  { name = "g-pic9-int-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_bare_ssrc =
  { name = "g-pic9-text-bare-ssrc";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_bare_sdel =
  { name = "g-pic9-text-bare-sdel";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_g_pic9_text_bare_usrc =
  { name = "g-pic9-text-bare-usrc";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_g_pic9_text_bare_udel =
  { name = "g-pic9-text-bare-udel";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_text_bare_len =
  { name = "g-pic9-text-bare-len";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_qual_ssrc =
  { name = "g-pic9-text-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_qual_sdel =
  { name = "g-pic9-text-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_g_pic9_text_qual_usrc =
  { name = "g-pic9-text-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_g_pic9_text_qual_udel =
  { name = "g-pic9-text-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_bare_ssrc =
  { name = "g-pic9-noval-bare-ssrc";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_bare_sdel =
  { name = "g-pic9-noval-bare-sdel";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_bare_usrc =
  { name = "g-pic9-noval-bare-usrc";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_bare_udel =
  { name = "g-pic9-noval-bare-udel";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_bare_len =
  { name = "g-pic9-noval-bare-len";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_qual_ssrc =
  { name = "g-pic9-noval-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_qual_sdel =
  { name = "g-pic9-noval-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_qual_usrc =
  { name = "g-pic9-noval-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pic9_noval_qual_udel =
  { name = "g-pic9-noval-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pics9_bare_ssrc =
  { name = "g-pics9-bare-ssrc";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-69", "STRING source N is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pics9_bare_sdel =
  { name = "g-pics9-bare-sdel";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC S9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pics9_bare_usrc =
  { name = "g-pics9-bare-usrc";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC S9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pics9_bare_udel =
  { name = "g-pics9-bare-udel";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC S9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pics9_bare_len =
  { name = "g-pics9-bare-len";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseFault eval-fault *)
let row_g_pics9_qual_ssrc =
  { name = "g-pics9-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-69", "STRING source N OF GRP is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pics9_qual_sdel =
  { name = "g-pics9-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC S9(3).") }
(* base: BaseFault eval-fault *)
let row_g_pics9_qual_usrc =
  { name = "g-pics9-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC S9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_g_pics9_qual_udel =
  { name = "g-pics9-qual-udel";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC S9(3).") }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_bare_ssrc =
  { name = "g-nopic-int-bare-ssrc";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-73", "STRING source N has no PIC; declare PIC 9(n) to give its digit width.") }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_bare_sdel =
  { name = "g-nopic-int-bare-sdel";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N holds an integer value, not bytes.") }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_bare_usrc =
  { name = "g-nopic-int-bare-usrc";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_bare_udel =
  { name = "g-nopic-int-bare-udel";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N holds an integer value, not bytes.") }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_bare_len =
  { name = "g-nopic-int-bare-len";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_qual_ssrc =
  { name = "g-nopic-int-qual-ssrc";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-73", "STRING source N OF GRP has no PIC; declare PIC 9(n) to give its digit width.") }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_qual_sdel =
  { name = "g-nopic-int-qual-sdel";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP holds an integer value, not bytes.") }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_qual_usrc =
  { name = "g-nopic-int-qual-usrc";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault eval-fault *)
let row_g_nopic_int_qual_udel =
  { name = "g-nopic-int-qual-udel";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP holds an integer value, not bytes.") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_bare_ssrc =
  { name = "g-picx-bare-ssrc";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_bare_sdel =
  { name = "g-picx-bare-sdel";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_g_picx_bare_usrc =
  { name = "g-picx-bare-usrc";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_g_picx_bare_udel =
  { name = "g-picx-bare-udel";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_g_picx_bare_len =
  { name = "g-picx-bare-len";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_qual_ssrc =
  { name = "g-picx-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_qual_sdel =
  { name = "g-picx-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_g_picx_qual_usrc =
  { name = "g-picx-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_g_picx_qual_udel =
  { name = "g-picx-qual-udel";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_bare_ssrc =
  { name = "g-binary-bare-ssrc";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_bare_sdel =
  { name = "g-binary-bare-sdel";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_binary_bare_usrc =
  { name = "g-binary-bare-usrc";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Evaluation error" }
(* base: BaseValue bytestring # *)
let row_g_binary_bare_udel =
  { name = "g-binary-bare-udel";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #";
    head = Value "(con bytestring #)" }
(* base: BaseFault eval-fault *)
let row_g_binary_bare_len =
  { name = "g-binary-bare-len";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_qual_ssrc =
  { name = "g-binary-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_qual_sdel =
  { name = "g-binary-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_binary_qual_usrc =
  { name = "g-binary-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Evaluation error" }
(* base: BaseValue bytestring # *)
let row_g_binary_qual_udel =
  { name = "g-binary-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #";
    head = Value "(con bytestring #)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_bare_ssrc =
  { name = "g-data-bare-ssrc";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_bare_sdel =
  { name = "g-data-bare-sdel";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_data_bare_usrc =
  { name = "g-data-bare-usrc";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Evaluation error" }
(* base: BaseValue bytestring # *)
let row_g_data_bare_udel =
  { name = "g-data-bare-udel";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #";
    head = Value "(con bytestring #)" }
(* base: BaseFault eval-fault *)
let row_g_data_bare_len =
  { name = "g-data-bare-len";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_qual_ssrc =
  { name = "g-data-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_qual_sdel =
  { name = "g-data-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_g_data_qual_usrc =
  { name = "g-data-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Evaluation error" }
(* base: BaseValue bytestring # *)
let row_g_data_qual_udel =
  { name = "g-data-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #";
    head = Value "(con bytestring #)" }
(* base: BaseFault eval-fault *)
let row_m_pic9_int_ssrc =
  { name = "m-pic9-int-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_m_pic9_int_sdel =
  { name = "m-pic9-int-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_m_pic9_int_usrc =
  { name = "m-pic9-int-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF MID OF OUTER is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_m_pic9_int_udel =
  { name = "m-pic9-int-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_pic9_text_ssrc =
  { name = "m-pic9-text-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_pic9_text_sdel =
  { name = "m-pic9-text-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_m_pic9_text_usrc =
  { name = "m-pic9-text-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_m_pic9_text_udel =
  { name = "m-pic9-text-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_m_pic9_noval_ssrc =
  { name = "m-pic9-noval-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_m_pic9_noval_sdel =
  { name = "m-pic9-noval-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_m_pic9_noval_usrc =
  { name = "m-pic9-noval-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF MID OF OUTER is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_m_pic9_noval_udel =
  { name = "m-pic9-noval-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_m_pics9_ssrc =
  { name = "m-pics9-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-69", "STRING source N OF MID OF OUTER is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_m_pics9_sdel =
  { name = "m-pics9-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC S9(3).") }
(* base: BaseFault eval-fault *)
let row_m_pics9_usrc =
  { name = "m-pics9-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF MID OF OUTER is numeric (PIC S9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_m_pics9_udel =
  { name = "m-pics9-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC S9(3).") }
(* base: BaseFault eval-fault *)
let row_m_nopic_int_ssrc =
  { name = "m-nopic-int-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-73", "STRING source N OF MID OF OUTER has no PIC; declare PIC 9(n) to give its digit width.") }
(* base: BaseFault eval-fault *)
let row_m_nopic_int_sdel =
  { name = "m-nopic-int-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF MID OF OUTER holds an integer value, not bytes.") }
(* base: BaseFault eval-fault *)
let row_m_nopic_int_usrc =
  { name = "m-nopic-int-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault eval-fault *)
let row_m_nopic_int_udel =
  { name = "m-nopic-int-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER holds an integer value, not bytes.") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_picx_ssrc =
  { name = "m-picx-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_picx_sdel =
  { name = "m-picx-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_m_picx_usrc =
  { name = "m-picx-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_m_picx_udel =
  { name = "m-picx-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_bare_ssrc =
  { name = "a-aliasX-whole-bare-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_bare_sdel =
  { name = "a-aliasX-whole-bare-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_a_aliasX_whole_bare_usrc =
  { name = "a-aliasX-whole-bare-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_a_aliasX_whole_bare_udel =
  { name = "a-aliasX-whole-bare-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_whole_bare_len =
  { name = "a-aliasX-whole-bare-len";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_qual_ssrc =
  { name = "a-aliasX-whole-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_qual_sdel =
  { name = "a-aliasX-whole-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_a_aliasX_whole_qual_usrc =
  { name = "a-aliasX-whole-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_a_aliasX_whole_qual_udel =
  { name = "a-aliasX-whole-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_bare_ssrc =
  { name = "a-alias9-whole-bare-ssrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_bare_sdel =
  { name = "a-alias9-whole-bare-sdel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_bare_usrc =
  { name = "a-alias9-whole-bare-usrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_bare_udel =
  { name = "a-alias9-whole-bare-udel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_bare_len =
  { name = "a-alias9-whole-bare-len";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_qual_ssrc =
  { name = "a-alias9-whole-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_qual_sdel =
  { name = "a-alias9-whole-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_qual_usrc =
  { name = "a-alias9-whole-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_a_alias9_whole_qual_udel =
  { name = "a-alias9-whole-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_bare_ssrc =
  { name = "a-aliasX-partial-bare-ssrc";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_bare_sdel =
  { name = "a-aliasX-partial-bare-sdel";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_bare_usrc =
  { name = "a-aliasX-partial-bare-usrc";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_bare_udel =
  { name = "a-aliasX-partial-bare-udel";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_bare_len =
  { name = "a-aliasX-partial-bare-len";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_qual_ssrc =
  { name = "a-aliasX-partial-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_qual_sdel =
  { name = "a-aliasX-partial-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_qual_usrc =
  { name = "a-aliasX-partial-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_a_aliasX_partial_qual_udel =
  { name = "a-aliasX-partial-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_bare_ssrc =
  { name = "a-alias9-partial-bare-ssrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #31322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_bare_sdel =
  { name = "a-alias9-partial-bare-sdel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_bare_usrc =
  { name = "a-alias9-partial-bare-usrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_bare_udel =
  { name = "a-alias9-partial-bare-udel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_bare_len =
  { name = "a-alias9-partial-bare-len";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_qual_ssrc =
  { name = "a-alias9-partial-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #30302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_qual_sdel =
  { name = "a-alias9-partial-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_qual_usrc =
  { name = "a-alias9-partial-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_a_alias9_partial_qual_udel =
  { name = "a-alias9-partial-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_s_grpsubX_whole_bare_ssrc =
  { name = "s-grpsubX-whole-bare-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_s_grpsubX_whole_bare_sdel =
  { name = "s-grpsubX-whole-bare-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_s_grpsubX_whole_bare_usrc =
  { name = "s-grpsubX-whole-bare-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_s_grpsubX_whole_bare_udel =
  { name = "s-grpsubX-whole-bare-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_whole_bare_len =
  { name = "s-grpsubX-whole-bare-len";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_whole_qual_ssrc =
  { name = "s-grpsubX-whole-qual-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_whole_qual_sdel =
  { name = "s-grpsubX-whole-qual-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_whole_qual_usrc =
  { name = "s-grpsubX-whole-qual-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_whole_qual_udel =
  { name = "s-grpsubX-whole-qual-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_bare_ssrc =
  { name = "s-grpsubX-partial-bare-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_bare_sdel =
  { name = "s-grpsubX-partial-bare-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_bare_usrc =
  { name = "s-grpsubX-partial-bare-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_bare_udel =
  { name = "s-grpsubX-partial-bare-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_bare_len =
  { name = "s-grpsubX-partial-bare-len";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_qual_ssrc =
  { name = "s-grpsubX-partial-qual-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #30302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_qual_sdel =
  { name = "s-grpsubX-partial-qual-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_qual_usrc =
  { name = "s-grpsubX-partial-qual-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_s_grpsubX_partial_qual_udel =
  { name = "s-grpsubX-partial-qual-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_bare_ssrc =
  { name = "s-grpsub9-partial-bare-ssrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #31322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_bare_sdel =
  { name = "s-grpsub9-partial-bare-sdel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_bare_usrc =
  { name = "s-grpsub9-partial-bare-usrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_bare_udel =
  { name = "s-grpsub9-partial-bare-udel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_bare_len =
  { name = "s-grpsub9-partial-bare-len";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_qual_ssrc =
  { name = "s-grpsub9-partial-qual-ssrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #30302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_qual_sdel =
  { name = "s-grpsub9-partial-qual-sdel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_qual_usrc =
  { name = "s-grpsub9-partial-qual-usrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_partial_qual_udel =
  { name = "s-grpsub9-partial-qual-udel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_bare_ssrc =
  { name = "s-grpsub9-whole-bare-ssrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_bare_sdel =
  { name = "s-grpsub9-whole-bare-sdel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_bare_usrc =
  { name = "s-grpsub9-whole-bare-usrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_bare_udel =
  { name = "s-grpsub9-whole-bare-udel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_bare_len =
  { name = "s-grpsub9-whole-bare-len";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_qual_ssrc =
  { name = "s-grpsub9-whole-qual-ssrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_qual_sdel =
  { name = "s-grpsub9-whole-qual-sdel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_qual_usrc =
  { name = "s-grpsub9-whole-qual-usrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_s_grpsub9_whole_qual_udel =
  { name = "s-grpsub9-whole-qual-udel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_t_flat_elem_ssrc =
  { name = "t-flat-elem-ssrc";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N(1) DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_t_flat_elem_sdel =
  { name = "t-flat-elem-sdel";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N(1) INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_t_flat_elem_usrc =
  { name = "t-flat-elem-usrc";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N(1) DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_t_flat_elem_udel =
  { name = "t-flat-elem-udel";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N(1) INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_t_flat_name_ssrc =
  { name = "t-flat-name-ssrc";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseValue integer 2 *)
let row_t_flat_name_len =
  { name = "t-flat-name-len";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: BaseFault eval-fault *)
let row_t_grp_elem_ssrc =
  { name = "t-grp-elem-ssrc";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N(1) DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault eval-fault *)
let row_t_grp_qual_ssrc =
  { name = "t-grp-qual-ssrc";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF G DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_t_grp_qual_usrc =
  { name = "t-grp-qual-usrc";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF G DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF G is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_t_grp_qual_sdel =
  { name = "t-grp-qual-sdel";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF G INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N OF G is declared as PIC 9(3).") }
(* base: BaseValue integer 2 *)
let row_t_grp_name_len =
  { name = "t-grp-name-len";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF G.\n           GOBACK RETURNING L.\n";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_it_bare_ssrc =
  { name = "w-it-bare-ssrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_it_bare_sdel =
  { name = "w-it-bare-sdel";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_w_it_bare_usrc =
  { name = "w-it-bare-usrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #58 *)
let row_w_it_bare_udel =
  { name = "w-it-bare-udel";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseFault eval-fault *)
let row_w_it_bare_len =
  { name = "w-it-bare-len";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseFault eval-fault *)
let row_w_it_q1_ssrc =
  { name = "w-it-q1-ssrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP1 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_it_q2_ssrc =
  { name = "w-it-q2-ssrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP2 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_w_it_q1_usrc =
  { name = "w-it-q1-usrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP1 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP1 is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseValue bytestring #41 *)
let row_w_it_q2_usrc =
  { name = "w-it-q2-usrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP2 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseFault eval-fault *)
let row_w_ti_bare_ssrc =
  { name = "w-ti-bare-ssrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_w_ti_bare_sdel =
  { name = "w-ti-bare-sdel";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_w_ti_bare_usrc =
  { name = "w-ti-bare-usrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault eval-fault *)
let row_w_ti_bare_udel =
  { name = "w-ti-bare-udel";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-70", "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault eval-fault *)
let row_w_ti_bare_len =
  { name = "w-ti-bare-len";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n";
    base = BaseFault "eval-fault";
    head = Value "(con integer 3)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_ti_q1_ssrc =
  { name = "w-ti-q1-ssrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP1 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault eval-fault *)
let row_w_ti_q2_ssrc =
  { name = "w-ti-q2-ssrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP2 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_w_ti_q1_usrc =
  { name = "w-ti-q1-usrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP1 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseFault eval-fault *)
let row_w_ti_q2_usrc =
  { name = "w-ti-q2-usrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP2 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "eval-fault";
    head = Cbl ("CBL-72", "UNSTRING source N OF GRP2 is numeric (PIC 9(3)); use an alphanumeric item.") }

let rows = [
  row_g_pic9_int_bare_ssrc;
  row_g_pic9_int_bare_sdel;
  row_g_pic9_int_bare_usrc;
  row_g_pic9_int_bare_udel;
  row_g_pic9_int_bare_len;
  row_g_pic9_int_qual_ssrc;
  row_g_pic9_int_qual_sdel;
  row_g_pic9_int_qual_usrc;
  row_g_pic9_int_qual_udel;
  row_g_pic9_text_bare_ssrc;
  row_g_pic9_text_bare_sdel;
  row_g_pic9_text_bare_usrc;
  row_g_pic9_text_bare_udel;
  row_g_pic9_text_bare_len;
  row_g_pic9_text_qual_ssrc;
  row_g_pic9_text_qual_sdel;
  row_g_pic9_text_qual_usrc;
  row_g_pic9_text_qual_udel;
  row_g_pic9_noval_bare_ssrc;
  row_g_pic9_noval_bare_sdel;
  row_g_pic9_noval_bare_usrc;
  row_g_pic9_noval_bare_udel;
  row_g_pic9_noval_bare_len;
  row_g_pic9_noval_qual_ssrc;
  row_g_pic9_noval_qual_sdel;
  row_g_pic9_noval_qual_usrc;
  row_g_pic9_noval_qual_udel;
  row_g_pics9_bare_ssrc;
  row_g_pics9_bare_sdel;
  row_g_pics9_bare_usrc;
  row_g_pics9_bare_udel;
  row_g_pics9_bare_len;
  row_g_pics9_qual_ssrc;
  row_g_pics9_qual_sdel;
  row_g_pics9_qual_usrc;
  row_g_pics9_qual_udel;
  row_g_nopic_int_bare_ssrc;
  row_g_nopic_int_bare_sdel;
  row_g_nopic_int_bare_usrc;
  row_g_nopic_int_bare_udel;
  row_g_nopic_int_bare_len;
  row_g_nopic_int_qual_ssrc;
  row_g_nopic_int_qual_sdel;
  row_g_nopic_int_qual_usrc;
  row_g_nopic_int_qual_udel;
  row_g_picx_bare_ssrc;
  row_g_picx_bare_sdel;
  row_g_picx_bare_usrc;
  row_g_picx_bare_udel;
  row_g_picx_bare_len;
  row_g_picx_qual_ssrc;
  row_g_picx_qual_sdel;
  row_g_picx_qual_usrc;
  row_g_picx_qual_udel;
  row_g_binary_bare_ssrc;
  row_g_binary_bare_sdel;
  row_g_binary_bare_usrc;
  row_g_binary_bare_udel;
  row_g_binary_bare_len;
  row_g_binary_qual_ssrc;
  row_g_binary_qual_sdel;
  row_g_binary_qual_usrc;
  row_g_binary_qual_udel;
  row_g_data_bare_ssrc;
  row_g_data_bare_sdel;
  row_g_data_bare_usrc;
  row_g_data_bare_udel;
  row_g_data_bare_len;
  row_g_data_qual_ssrc;
  row_g_data_qual_sdel;
  row_g_data_qual_usrc;
  row_g_data_qual_udel;
  row_m_pic9_int_ssrc;
  row_m_pic9_int_sdel;
  row_m_pic9_int_usrc;
  row_m_pic9_int_udel;
  row_m_pic9_text_ssrc;
  row_m_pic9_text_sdel;
  row_m_pic9_text_usrc;
  row_m_pic9_text_udel;
  row_m_pic9_noval_ssrc;
  row_m_pic9_noval_sdel;
  row_m_pic9_noval_usrc;
  row_m_pic9_noval_udel;
  row_m_pics9_ssrc;
  row_m_pics9_sdel;
  row_m_pics9_usrc;
  row_m_pics9_udel;
  row_m_nopic_int_ssrc;
  row_m_nopic_int_sdel;
  row_m_nopic_int_usrc;
  row_m_nopic_int_udel;
  row_m_picx_ssrc;
  row_m_picx_sdel;
  row_m_picx_usrc;
  row_m_picx_udel;
  row_a_aliasX_whole_bare_ssrc;
  row_a_aliasX_whole_bare_sdel;
  row_a_aliasX_whole_bare_usrc;
  row_a_aliasX_whole_bare_udel;
  row_a_aliasX_whole_bare_len;
  row_a_aliasX_whole_qual_ssrc;
  row_a_aliasX_whole_qual_sdel;
  row_a_aliasX_whole_qual_usrc;
  row_a_aliasX_whole_qual_udel;
  row_a_alias9_whole_bare_ssrc;
  row_a_alias9_whole_bare_sdel;
  row_a_alias9_whole_bare_usrc;
  row_a_alias9_whole_bare_udel;
  row_a_alias9_whole_bare_len;
  row_a_alias9_whole_qual_ssrc;
  row_a_alias9_whole_qual_sdel;
  row_a_alias9_whole_qual_usrc;
  row_a_alias9_whole_qual_udel;
  row_a_aliasX_partial_bare_ssrc;
  row_a_aliasX_partial_bare_sdel;
  row_a_aliasX_partial_bare_usrc;
  row_a_aliasX_partial_bare_udel;
  row_a_aliasX_partial_bare_len;
  row_a_aliasX_partial_qual_ssrc;
  row_a_aliasX_partial_qual_sdel;
  row_a_aliasX_partial_qual_usrc;
  row_a_aliasX_partial_qual_udel;
  row_a_alias9_partial_bare_ssrc;
  row_a_alias9_partial_bare_sdel;
  row_a_alias9_partial_bare_usrc;
  row_a_alias9_partial_bare_udel;
  row_a_alias9_partial_bare_len;
  row_a_alias9_partial_qual_ssrc;
  row_a_alias9_partial_qual_sdel;
  row_a_alias9_partial_qual_usrc;
  row_a_alias9_partial_qual_udel;
  row_s_grpsubX_whole_bare_ssrc;
  row_s_grpsubX_whole_bare_sdel;
  row_s_grpsubX_whole_bare_usrc;
  row_s_grpsubX_whole_bare_udel;
  row_s_grpsubX_whole_bare_len;
  row_s_grpsubX_whole_qual_ssrc;
  row_s_grpsubX_whole_qual_sdel;
  row_s_grpsubX_whole_qual_usrc;
  row_s_grpsubX_whole_qual_udel;
  row_s_grpsubX_partial_bare_ssrc;
  row_s_grpsubX_partial_bare_sdel;
  row_s_grpsubX_partial_bare_usrc;
  row_s_grpsubX_partial_bare_udel;
  row_s_grpsubX_partial_bare_len;
  row_s_grpsubX_partial_qual_ssrc;
  row_s_grpsubX_partial_qual_sdel;
  row_s_grpsubX_partial_qual_usrc;
  row_s_grpsubX_partial_qual_udel;
  row_s_grpsub9_partial_bare_ssrc;
  row_s_grpsub9_partial_bare_sdel;
  row_s_grpsub9_partial_bare_usrc;
  row_s_grpsub9_partial_bare_udel;
  row_s_grpsub9_partial_bare_len;
  row_s_grpsub9_partial_qual_ssrc;
  row_s_grpsub9_partial_qual_sdel;
  row_s_grpsub9_partial_qual_usrc;
  row_s_grpsub9_partial_qual_udel;
  row_s_grpsub9_whole_bare_ssrc;
  row_s_grpsub9_whole_bare_sdel;
  row_s_grpsub9_whole_bare_usrc;
  row_s_grpsub9_whole_bare_udel;
  row_s_grpsub9_whole_bare_len;
  row_s_grpsub9_whole_qual_ssrc;
  row_s_grpsub9_whole_qual_sdel;
  row_s_grpsub9_whole_qual_usrc;
  row_s_grpsub9_whole_qual_udel;
  row_t_flat_elem_ssrc;
  row_t_flat_elem_sdel;
  row_t_flat_elem_usrc;
  row_t_flat_elem_udel;
  row_t_flat_name_ssrc;
  row_t_flat_name_len;
  row_t_grp_elem_ssrc;
  row_t_grp_qual_ssrc;
  row_t_grp_qual_usrc;
  row_t_grp_qual_sdel;
  row_t_grp_name_len;
  row_w_it_bare_ssrc;
  row_w_it_bare_sdel;
  row_w_it_bare_usrc;
  row_w_it_bare_udel;
  row_w_it_bare_len;
  row_w_it_q1_ssrc;
  row_w_it_q2_ssrc;
  row_w_it_q1_usrc;
  row_w_it_q2_usrc;
  row_w_ti_bare_ssrc;
  row_w_ti_bare_sdel;
  row_w_ti_bare_usrc;
  row_w_ti_bare_udel;
  row_w_ti_bare_len;
  row_w_ti_q1_ssrc;
  row_w_ti_q2_ssrc;
  row_w_ti_q1_usrc;
  row_w_ti_q2_usrc;
]

let check_row row =
  let source = prog ~ws:row.ws ~stmts:row.stmts in
  List.iter
    (fun level ->
      match row.head with
      | Cbl (code, message) -> (
          match lower_string_rule_opt source with
          | Some (actual_code, actual_message)
            when actual_code = code && actual_message = message -> ()
          | Some (actual_code, actual_message) ->
              assert_failure
                (Printf.sprintf "%s: expected [%s] %s, got [%s] %s" row.name
                   code message actual_code actual_message)
          | None ->
              assert_failure
                (Printf.sprintf "%s: expected [%s] refusal, lowered cleanly"
                   row.name code))
      | Value expect ->
          let uplc = compile_source ~label:row.name ~source level in
          let status, out = eval_uplc uplc unused_datum_arg in
          assert_bool
            (Printf.sprintf "%s: expected value %s (status 0), got status %d out %s"
               row.name expect status
               (String.sub out 0 (min 300 (String.length out))))
            (status = 0 && count_sub expect out > 0)
      | EvalFault needle ->
          let uplc = compile_source ~label:row.name ~source level in
          let status, out = eval_uplc uplc unused_datum_arg in
          assert_bool
            (Printf.sprintf "%s: expected pluc eval fault %s, got status %d out %s"
               row.name needle status
               (String.sub out 0 (min 300 (String.length out))))
            (status <> 0 && count_sub needle out > 0))
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let test_matrix_cells _ =
  require_pluc ();
  List.iter check_row rows

(** The round-5 invariant over the pinned pairs: a pinned base value
    forces the identical HEAD value; a pinned base fault allows
    decided digits, a decided CBL code, or the preserved base fault. *)
let test_matrix_invariant _ =
  List.iter
    (fun row ->
      match row.base, row.head with
      | BaseValue v, Value h ->
          assert_equal ~msg:(row.name ^ ": base success forces identical HEAD")
            ("(con " ^ v ^ ")") h
      | BaseValue v, _ ->
          assert_failure
            (Printf.sprintf "%s: base returned %s but HEAD is not identical"
               row.name v)
      | BaseFault _, (Value _ | Cbl _ | EvalFault _) -> ())
    rows

let suite = "lane37_string_digits_parity" >::: [ "matrix-cells" >:: test_matrix_cells; "matrix-invariant" >:: test_matrix_invariant ]

let () = run_test_tt_main suite
