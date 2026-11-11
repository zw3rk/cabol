(** Lane 37 round 6 (controller decisions 1/5 + NB): base-vs-HEAD
    parity matrix over the round-5 operand-form x declaration x use
    grid (kept) PLUS reviewer F1-F4 inputs, PERFORM accumulator /
    function-parameter override forms, CBL-76 positives per
    non-numeric VALUE kind, near-misses, and write-path taint
    chains. Round 8 D5 (controller decision 5) adds every round-5
    reviewer input (scopes.py, followups.py, last_checks.py,
    focus.py table/binder/LINKAGE inputs): 21 rows + 37 datum rows.

    GENERATED — do not hand-edit. Generators:
    scratchpad/takeover/strdigits/r6/gen_matrix_r6.py (cells, base +
    HEAD outcomes at -O1 and default with pluc 0.2.0) +
    scratchpad/takeover/strdigits/r6/emit_r6.py (this file), and for
    the Round-8 D5 cells scratchpad/takeover/strdigits/r8/
    gen_cells_r8.py (cells, base + HEAD at -O1 and default with
    pluc 0.2.0) + emit_fragment_r8.py (fragment) + splice_r8.py
    (splice; hand-run, re-derived by rerun). Base outcomes were
    recorded with the base compiler exe
    (cost-run/baseline-r12-wt/_build/default/src/cabol.exe, 0a2b269ac;
    path recorded here, never executed by this test); -O1 and
    default agreed on every cell after path/position
    normalization. HEAD outcomes below are asserted at O1 and
    default (O3) through the in-process pipeline with the real
    pluc on PATH.

    Outcome classes and counts over the pinned pairs (checked by
    test_matrix_invariant; recount mechanically — the round-6
    list undercounted by 36):
    - base-fault -> CBL-69: 3
    - base-fault -> CBL-70: 47
    - base-fault -> CBL-71: 1
    - base-fault -> CBL-72: 23
    - base-fault -> CBL-73: 3
    - base-fault -> CBL-76: 3
    - base-fault -> CBL-79: 7 (lane 45 R1/R4)
    - base-fault -> evalfault-identical: 43 + 17 (r8) = 60
    - base-fault -> value: 42 + 8 (r8) = 50
    - base-error -> value: 1 + 6 (r8) = 7 (lane 45 R3 tally-write row;
      BASE refuses the TALLYING statement)
    - base-error -> CBL-79: 4 (lane 45 R2/R3 tally-write rows)
    - base-error -> CBL-67: 1 (lane 45 R3 tally-write row)
    - base-error -> CBL-74: 1 (lane 45 R3 tally-write row)
    - base-ok -> CBL-76: 27
    - base-ok -> CBL-79: 2 (lane 45 R1 STRING-source repairs)
    - base-ok -> CBL-80: 4 (lane 45 R5 oversize-VALUE repairs)
    - base-ok -> CBL-84: 5 (lane 69 r3 case-only VARYING rows;
      user decision 2026-11-11)
    - base-ok -> identical: 71 + 22 (r8) = 93
    - base-ok -> value: 4 (lane 45 R5 list-counting positives)
    264 + 58 + 17 + 4 = 343 pairs executed (280 rows + 5 datum rows, all
    listed; plus 21 r8 rows + 37 r8 datum rows, all listed).
    The invariant is: HEAD never changes a successful base result,
    except programs that declare a numeric item with a non-numeric
    VALUE (base success -> CBL-76, user decision 2026-10-27). A
    BaseFault cell pins its exact HEAD outcome: decided digits, a
    decided CBL code with file line:col, or the identical base
    fault message. A BaseError cell records a base-side compile
    failure (here the BE-CPS-WF free-variable internal error on
    LINKAGE reads in LENGTH position); the test never executes
    base, so the pin is documentary and the exact HEAD outcome is
    still asserted by check_row/check_drow. *)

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

(** Drop a leading "<path>.uplc:<line>:<col>: " prefix from pluc
    fault output (temp paths and layout positions differ per run
    and per level); pinned needles are recorded stripped the same
    way by the generator. *)
let strip_uplc_pos out =
  let n = String.length out in
  let marker = ".uplc:" in
  let m = String.length marker in
  let rec find i =
    if i + m > n then None
    else if String.sub out i m = marker then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> String.trim out
  | Some j -> (
      let rec skip_colon k seen =
        if k >= n then None
        else if out.[k] = ':' then
          if seen then Some (k + 1) else skip_colon (k + 1) true
        else if out.[k] >= '0' && out.[k] <= '9' then skip_colon (k + 1) seen
        else None
      in
      (match skip_colon j false with
       | Some k -> String.trim (String.sub out k (n - k))
       | None -> String.trim out))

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
    program lowers cleanly. File-backed (temp .cabol + parse_file)
    so source-slice locators (CBL-76) read the literal exactly as
    the CLI-recorded pins did; validation must be clean first. *)
let lower_string_rule_opt source =
  let path = Filename.temp_file "m37parity_" ".cabol" in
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
        | Cabol_cps.Transform_error.Error
                (Cabol_cps.Transform_error.AmbiguousName (loc, message)) ->
           (* Lane 39: a CBL-77 refusal carries (loc, bare body). *)
           Some (loc, "CBL-77", message)
        | Cabol_cps.Transform_error.Error
                (Cabol_cps.Transform_error.Located (Some loc, msg)) -> (
            match Cabol_cps.Transform_error.located_refusal_code msg with
            | Some code -> Some (loc, code, msg)
            | None ->
                assert_failure
                  (Printf.sprintf "expected lane-37/62 refusal, got: %s" msg))
        | Cabol_cps.Transform_error.Error err ->
            assert_failure
              (Printf.sprintf "expected lane-37/62 refusal, got: %s"
                 (Cabol_cps.Transform_error.to_string err)))
      with
      | None -> None
      | Some (loc, code, message) ->
          Some (code, loc.Cabol_common.Ast.line_start,
                loc.Cabol_common.Ast.col_start, message))

type head_expect =
  | Value of string
  | Cbl of string * int * int * string
  | EvalFault of string
type base_pinned =
  | BaseValue of string
  | BaseFault of string
  | BaseError of string
type row = {
  name : string;
  ws : string;
  stmts : string;
  base : base_pinned;
  head : head_expect;
}

(* base: BaseFault Type mismatch: Expected list constant *)
let row_a_alias9_partial_bare_len =
  { name = "a-alias9-partial-bare-len";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_bare_sdel =
  { name = "a-alias9-partial-bare-sdel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_bare_ssrc =
  { name = "a-alias9-partial-bare-ssrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #31322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_bare_udel =
  { name = "a-alias9-partial-bare-udel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_bare_usrc =
  { name = "a-alias9-partial-bare-usrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 14, 11, "UNSTRING source N is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_qual_sdel =
  { name = "a-alias9-partial-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_qual_ssrc =
  { name = "a-alias9-partial-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #30302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_qual_udel =
  { name = "a-alias9-partial-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_partial_qual_usrc =
  { name = "a-alias9-partial-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(5) VALUE 12345.\n                    05 N REDEFINES RAW PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF GRP is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_a_alias9_whole_bare_len =
  { name = "a-alias9-whole-bare-len";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_bare_sdel =
  { name = "a-alias9-whole-bare-sdel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_bare_ssrc =
  { name = "a-alias9-whole-bare-ssrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_bare_udel =
  { name = "a-alias9-whole-bare-udel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_bare_usrc =
  { name = "a-alias9-whole-bare-usrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 14, 11, "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_qual_sdel =
  { name = "a-alias9-whole-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_qual_ssrc =
  { name = "a-alias9-whole-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_qual_udel =
  { name = "a-alias9-whole-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_alias9_whole_qual_usrc =
  { name = "a-alias9-whole-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_a_aliasX_partial_bare_len =
  { name = "a-aliasX-partial-bare-len";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_a_aliasX_partial_bare_sdel =
  { name = "a-aliasX-partial-bare-sdel";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_a_aliasX_partial_bare_ssrc =
  { name = "a-aliasX-partial-bare-ssrc";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_a_aliasX_partial_bare_udel =
  { name = "a-aliasX-partial-bare-udel";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_a_aliasX_partial_bare_usrc =
  { name = "a-aliasX-partial-bare-usrc";
    ws = "       01 RAW PIC X(5) VALUE \"AB,CD\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_aliasX_partial_qual_sdel =
  { name = "a-aliasX-partial-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_aliasX_partial_qual_ssrc =
  { name = "a-aliasX-partial-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_aliasX_partial_qual_udel =
  { name = "a-aliasX-partial-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_a_aliasX_partial_qual_usrc =
  { name = "a-aliasX-partial-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC X(5) VALUE \"AB,CD\".\n                    05 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_a_aliasX_whole_bare_len =
  { name = "a-aliasX-whole-bare-len";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_bare_sdel =
  { name = "a-aliasX-whole-bare-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_bare_ssrc =
  { name = "a-aliasX-whole-bare-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #58 *)
let row_a_aliasX_whole_bare_udel =
  { name = "a-aliasX-whole-bare-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #41 *)
let row_a_aliasX_whole_bare_usrc =
  { name = "a-aliasX-whole-bare-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_qual_sdel =
  { name = "a-aliasX-whole-qual-sdel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 11, 54, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_a_aliasX_whole_qual_ssrc =
  { name = "a-aliasX-whole-qual-ssrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 11, 54, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #58 *)
let row_a_aliasX_whole_qual_udel =
  { name = "a-aliasX-whole-qual-udel";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Cbl ("CBL-76", 11, 54, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #41 *)
let row_a_aliasX_whole_qual_usrc =
  { name = "a-aliasX-whole-qual-usrc";
    ws = "       01 GRP.\n          05 RAW PIC 9(3) VALUE 42.\n                    05 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-76", 11, 54, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_c76_88 =
  { name = "c76-88";
    ws = "       01 N PIC 9 VALUE 1.\n          88 MATCHED VALUE \"a\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           IF MATCHED MOVE \"YES\" TO OUT END-IF.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-76", 10, 27, "condition MATCHED of numeric item N (PIC 9) cannot have the alphanumeric VALUE \"a\"; hint: use a numeric VALUE, or declare N PIC X(n)") }
(* base: BaseValue bytestring #41422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_hex =
  { name = "c76-hex";
    ws = "       01 N PIC 9(2) VALUE x\"4142\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(2)) cannot have the alphanumeric VALUE x\"4142\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_lowvalues =
  { name = "c76-lowvalues";
    ws = "       01 N PIC 9(3) VALUE LOW-VALUES.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE LOW-VALUES; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_nested =
  { name = "c76-nested";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 10, 30, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_quoted =
  { name = "c76-quoted";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_redefines_own =
  { name = "c76-redefines-own";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 N REDEFINES RAW PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 10, 41, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_s9 =
  { name = "c76-s9";
    ws = "       01 N PIC S9(3) VALUE \"A\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 28, "numeric item N (PIC S9(3)) cannot have the alphanumeric VALUE \"A\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_c76_spaces =
  { name = "c76-spaces";
    ws = "       01 N PIC 9(3) VALUE SPACES.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE SPACES; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_f1_compute_ssrc =
  { name = "f1-compute-ssrc";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           COMPUTE N = 40 + 2.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_f1_move_ssrc =
  { name = "f1-move-ssrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 SRC PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           MOVE SRC TO N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 10, 29, "numeric item SRC (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare SRC PIC X(3)") }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_f2_shadow_sdel =
  { name = "f2-shadow-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-77", 12, 16, "N is declared twice in record GRP (N OF GRP, N OF MID); rename one")}
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_f2_shadow_ssrc =
  { name = "f2-shadow-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-77", 12, 16, "N is declared twice in record GRP (N OF GRP, N OF MID); rename one")}
(* base: BaseValue bytestring #41 *)
let row_f2_shadow_usrc =
  { name = "f2-shadow-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-77", 12, 16, "N is declared twice in record GRP (N OF GRP, N OF MID); rename one")}
(* Round 6 G1(a) (user decision 2026-10-30b): the twin rows carry
   the same doubly-declared WS block, so HEAD refuses at the second
   declaration; the old twin values no longer apply. *)
let row_f2_twin_sdel =
  { name = "f2-twin-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-77", 12, 16, "N is declared twice in record GRP (N OF GRP, N OF MID); rename one")}
let row_f2_twin_ssrc =
  { name = "f2-twin-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-77", 12, 16, "N is declared twice in record GRP (N OF GRP, N OF MID); rename one")}
let row_f2_twin_usrc =
  { name = "f2-twin-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-77", 12, 16, "N is declared twice in record GRP (N OF GRP, N OF MID); rename one")}
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_f3_funparam_budget0 =
  { name = "f3-funparam-budget0";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           PERFORM FORMAT-N.\n           PERFORM FORMAT-N.\n           GOBACK RETURNING OUT.\n       FORMAT-N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_f3_funparam_ssrc =
  { name = "f3-funparam-ssrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           PERFORM FORMAT-N.\n           PERFORM FORMAT-N.\n           GOBACK RETURNING OUT.\n       FORMAT-N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_f3_loop_len =
  { name = "f3-loop-len";
    ws = "       01 N PIC 9(3) VALUE 0.\n       01 J PIC 9 VALUE 0.\n       01 L PIC 9(3) VALUE 0.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n               ADD 42 TO N\n           END-PERFORM.\n           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_f3_loop_ssrc =
  { name = "f3-loop-ssrc";
    ws = "       01 N PIC 9(3) VALUE 0.\n       01 J PIC 9 VALUE 0.\n       01 L PIC 9(3) VALUE 0.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n               ADD 42 TO N\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected list constant *)
(* Lane 36 round 4: A is X(6) holding "abcdef" so the looped MOVE
   literal is exact-width (lane-36 CBL-68); the tracked length stays
   6 and the base pin below was re-verified with R13. *)
let row_f3_picx_acc_len =
  { name = "f3-picx-acc-len";
    ws = "       01 A PIC X(6) VALUE \"abcdef\".\n       01 J PIC 9 VALUE 0.\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n               MOVE \"abcdef\" TO A\n           END-PERFORM.\n           COMPUTE L = LENGTH OF A.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 6)" }
(* base: BaseValue bytestring #412d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_f4_signed_ssrc =
  { name = "f4-signed-ssrc";
    ws = "       01 N PIC S9(3) VALUE \"A\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 28, "numeric item N (PIC S9(3)) cannot have the alphanumeric VALUE \"A\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_binary_bare_len =
  { name = "g-binary-bare-len";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Cbl ("CBL-79", 14, 23, "LENGTH OF N is a USAGE BINARY integer (PIC 9(3)); CABOL does not model binary storage width") }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_bare_sdel =
  { name = "g-binary-bare-sdel";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-70", 13, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_bare_ssrc =
  { name = "g-binary-bare-ssrc";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-79", 13, 11, "STRING source N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: BaseValue bytestring # *)
let row_g_binary_bare_udel =
  { name = "g-binary-bare-udel";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #";
    head = Cbl ("CBL-70", 13, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Evaluation error: Encountered error term *)
let row_g_binary_bare_usrc =
  { name = "g-binary-bare-usrc";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = Cbl ("CBL-72", 13, 11, "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_qual_sdel =
  { name = "g-binary-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_binary_qual_ssrc =
  { name = "g-binary-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-79", 14, 11, "STRING source N OF GRP is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: BaseValue bytestring # *)
let row_g_binary_qual_udel =
  { name = "g-binary-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Evaluation error: Encountered error term *)
let row_g_binary_qual_usrc =
  { name = "g-binary-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE BINARY VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = Cbl ("CBL-72", 14, 11, "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_data_bare_len =
  { name = "g-data-bare-len";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_bare_sdel =
  { name = "g-data-bare-sdel";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_bare_ssrc =
  { name = "g-data-bare-ssrc";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring # *)
let row_g_data_bare_udel =
  { name = "g-data-bare-udel";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #";
    head = Value "(con bytestring #)" }
(* base: BaseFault Evaluation error: Encountered error term *)
let row_g_data_bare_usrc =
  { name = "g-data-bare-usrc";
    ws = "       01 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = EvalFault "Evaluation error: Encountered error term" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_qual_sdel =
  { name = "g-data-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_data_qual_ssrc =
  { name = "g-data-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring # *)
let row_g_data_qual_udel =
  { name = "g-data-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #";
    head = Value "(con bytestring #)" }
(* base: BaseFault Evaluation error: Encountered error term *)
let row_g_data_qual_usrc =
  { name = "g-data-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) USAGE DATA.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = EvalFault "Evaluation error: Encountered error term" }
(* base: BaseFault Type mismatch: Expected list constant *)
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer." *)
(* Lane 45 R3: after an integer TALLYING write the item stays an integer, so the later character-role use refuses located. BASE refuses the TALLYING statement (CBL-65, old message).
   base: BaseError. *)
let row_r3_b_after_tally_ssrc =
  { name = "r3-b-after-tally-ssrc";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer.";
    head = Cbl ("CBL-79", 14, 11, "STRING source N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer." *)
(* Lane 45 R2+R3: LENGTH OF after a TALLYING write refuses (unsupported storage width).
   base: BaseError. *)
let row_r3_b_after_tally_len =
  { name = "r3-b-after-tally-len";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
       01 L PIC 9(3) VALUE 0.
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           COMPUTE L = LENGTH OF N.
           GOBACK RETURNING L.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer.";
    head = Cbl ("CBL-79", 15, 23, "LENGTH OF N is a USAGE BINARY integer (PIC 9(3)); CABOL does not model binary storage width") }
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer." *)
(* Lane 45 R3 positive: integer uses keep working after the tally write (5 + 1 tally + 10).
   base: BaseError. *)
let row_r3_b_after_tally_arith =
  { name = "r3-b-after-tally-arith";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
       01 L PIC 9(3) VALUE 0.
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           COMPUTE L = N + 10.
           GOBACK RETURNING L.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer.";
    head = Value "(con integer 16)" }
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer." *)
(* Lane 45 R3: LENGTH-BYTES refuses located after the tally write (was an evaluation fault).
   base: BaseError. *)
let row_r3_b_after_tally_flen =
  { name = "r3-b-after-tally-flen";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
       01 L PIC 9(3) VALUE 0.
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           COMPUTE L = FUNCTION LENGTH-BYTES(N).
           GOBACK RETURNING L.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer.";
    head = Cbl ("CBL-74", 15, 45, "LENGTH-BYTES expects a bytestring; N is numeric (PIC 9(3))") }
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer." *)
(* Lane 45 R3: comparison with bytes refuses located after the tally write (was an evaluation fault).
   base: BaseError. *)
let row_r3_b_after_tally_cmp =
  { name = "r3-b-after-tally-cmp";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           IF N = \"007\" ACCEPT ELSE REJECT END-IF.
           GOBACK RETURNING OUT.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it is declared USAGE BINARY, which the compiler initializes to an empty bytestring, not an integer.";
    head = Cbl ("CBL-67", 14, 22, "cannot compare numeric N (PIC 9(3)) with alphanumeric literal \"007\"\nhint: compare with 007, or use a PIC X item") }
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it holds raw Data (USAGE DATA)." *)
(* Lane 45 R3 DATA twin of r3-b-after-tally-ssrc.
   base: BaseError. *)
let row_r3_d_after_tally_ssrc =
  { name = "r3-d-after-tally-ssrc";
    ws = "       01 N PIC 9(3) USAGE DATA VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           STRING N DELIMITED BY SIZE INTO OUT END-STRING.
           GOBACK RETURNING OUT.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it holds raw Data (USAGE DATA).";
    head = Cbl ("CBL-79", 14, 11, "STRING source N is a USAGE DATA integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it holds raw Data (USAGE DATA)." *)
(* Lane 45 R2+R3 DATA twin of r3-b-after-tally-len.
   base: BaseError. *)
let row_r3_d_after_tally_len =
  { name = "r3-d-after-tally-len";
    ws = "       01 N PIC 9(3) USAGE DATA VALUE 5.
       01 OUT PIC X(24) VALUE \"------------------------\".
       01 L PIC 9(3) VALUE 0.
";
    stmts = "           UNSTRING \"A,B\" DELIMITED BY \",\" INTO OUT TALLYING IN N END-UNSTRING.
           COMPUTE L = LENGTH OF N.
           GOBACK RETURNING L.
";
    base = BaseError "error: [CBL-65] UNSTRING TALLYING IN counter N must be an integer item: it holds raw Data (USAGE DATA).";
    head = Cbl ("CBL-79", 15, 23, "LENGTH OF N is a USAGE DATA integer (PIC 9(3)); CABOL does not model binary storage width") }
(* base: "Type mismatch: Expected bytestring constant" *)
(* Lane 45 R4: the INSPECT REPLACING target refuses located (was an evaluation fault).
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_r4_b_irepl_target =
  { name = "r4-b-irepl-target";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           INSPECT N REPLACING ALL \"A\" BY \"B\".
           GOBACK RETURNING N.
";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-79", 13, 19, "INSPECT target N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "Type mismatch: Expected bytestring constant" *)
(* Lane 45 R4: the INSPECT search operand refuses located (was an evaluation fault).
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_r4_b_irepl_search =
  { name = "r4-b-irepl-search";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           INSPECT OUT REPLACING ALL N BY \"B\".
           GOBACK RETURNING OUT.
";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-79", 13, 11, "INSPECT search operand N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "Type mismatch: Expected bytestring constant" *)
(* Lane 45 R4: the INSPECT replacement refuses located (was an evaluation fault).
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_r4_b_irepl_repl =
  { name = "r4-b-irepl-repl";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           INSPECT OUT REPLACING ALL \"-\" BY N.
           GOBACK RETURNING OUT.
";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-79", 13, 11, "INSPECT replacement N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "Type mismatch: Expected list constant" *)
(* Lane 45 R4: the TALLYING search item refuses located (was an evaluation fault).
   base: BaseFault Type mismatch: Expected list constant. *)
let row_r4_b_tally_search =
  { name = "r4-b-tally-search";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 OUT PIC X(24) VALUE \"------------------------\".
       01 L PIC 9(3) VALUE 0.
";
    stmts = "           INSPECT OUT TALLYING L FOR ALL N.
           GOBACK RETURNING L.
";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Cbl ("CBL-79", 14, 11, "INSPECT search operand N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "Type mismatch: Expected integer constant" *)
(* Lane 45 R4: the TALLYING target refuses located (BASE evaluates the empty-bytes binding and faults).
   base: BaseFault Type mismatch: Expected integer constant. *)
let row_r4_b_tally_target =
  { name = "r4-b-tally-target";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 OUT PIC X(24) VALUE \"------------------------\".
       01 L PIC 9(3) VALUE 0.
       01 Q PIC X(1) VALUE \"A\".
";
    stmts = "           INSPECT N TALLYING L FOR ALL Q.
           GOBACK RETURNING L.
";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = Cbl ("CBL-79", 15, 19, "INSPECT target N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "Type mismatch: Expected bytestring constant" *)
(* Lane 45 R4 DATA twin of r4-b-irepl-target.
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_r4_d_irepl_target =
  { name = "r4-d-irepl-target";
    ws = "       01 N PIC 9(3) USAGE DATA VALUE 42.
       01 OUT PIC X(24) VALUE \"------------------------\".
";
    stmts = "           INSPECT N REPLACING ALL \"A\" BY \"B\".
           GOBACK RETURNING N.
";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-79", 13, 19, "INSPECT target N is a USAGE DATA integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item.") }
(* base: "integer 2" *)
(* Lane 45 R5 (review R3 B6): a numeric TALLYING search over a
   whole-table list target stays legal — list counting compares Data
   values, so the BINARY needle compiles and counts both elements.
   base: BaseValue integer 2. *)
let row_r5_b_list_all =
  { name = "r5-b-list-all";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 ITEMS PIC 9(3) OCCURS 2 TIMES VALUE 42.
       01 L PIC 9(5) VALUE 0.
";
    stmts = "           MOVE 42 TO N.
           INSPECT ITEMS TALLYING L FOR ALL N.
           GOBACK RETURNING L.
";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: "integer 2" *)
(* Lane 45 R5 (review R3 B6) DATA twin of r5-b-list-all.
   base: BaseValue integer 2. *)
let row_r5_d_list_all =
  { name = "r5-d-list-all";
    ws = "       01 N PIC 9(3) USAGE DATA VALUE 42.
       01 ITEMS PIC 9(3) OCCURS 2 TIMES VALUE 42.
       01 L PIC 9(5) VALUE 0.
";
    stmts = "           MOVE 42 TO N.
           INSPECT ITEMS TALLYING L FOR ALL N.
           GOBACK RETURNING L.
";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: "integer 2" *)
(* Lane 45 R5 (review R3 B6): the plain-FOR list-counting path also
   lifts the numeric needle, so the BINARY search stays legal.
   base: BaseValue integer 2. *)
let row_r5_b_list_plain =
  { name = "r5-b-list-plain";
    ws = "       01 N PIC 9(3) USAGE BINARY VALUE 42.
       01 ITEMS PIC 9(3) OCCURS 2 TIMES VALUE 42.
       01 L PIC 9(5) VALUE 0.
";
    stmts = "           MOVE 42 TO N.
           INSPECT ITEMS TALLYING L FOR N.
           GOBACK RETURNING L.
";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: "integer 2" *)
(* Lane 45 R5 (review R3 B6) DATA twin of r5-b-list-plain.
   base: BaseValue integer 2. *)
let row_r5_d_list_plain =
  { name = "r5-d-list-plain";
    ws = "       01 N PIC 9(3) USAGE DATA VALUE 42.
       01 ITEMS PIC 9(3) OCCURS 2 TIMES VALUE 42.
       01 L PIC 9(5) VALUE 0.
";
    stmts = "           MOVE 42 TO N.
           INSPECT ITEMS TALLYING L FOR N.
           GOBACK RETURNING L.
";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: "integer 42" *)
(* Lane 45 R5: an oversized integer VALUE is a located declaration refusal (BASE binds 42).
   base: BaseValue integer 42. *)
let row_r5_binary_wide =
  { name = "r5-binary-wide";
    ws = "       01 N PIC 9(1) USAGE BINARY VALUE 42.
";
    stmts = "           GOBACK RETURNING N.
";
    base = BaseValue "integer 42";
    head = Cbl ("CBL-80", 9, 40, "numeric item N (PIC 9(1)) cannot have the VALUE 42: 42 needs 2 digits but PIC 9(1) holds 1; use a wider PIC or a smaller VALUE") }
(* base: "integer 42" *)
(* Lane 45 R5 DATA twin of r5-binary-wide.
   base: BaseValue integer 42. *)
let row_r5_data_wide =
  { name = "r5-data-wide";
    ws = "       01 N PIC 9(1) USAGE DATA VALUE 42.
";
    stmts = "           GOBACK RETURNING N.
";
    base = BaseValue "integer 42";
    head = Cbl ("CBL-80", 9, 38, "numeric item N (PIC 9(1)) cannot have the VALUE 42: 42 needs 2 digits but PIC 9(1) holds 1; use a wider PIC or a smaller VALUE") }
(* base: "integer 42" *)
(* Lane 45 R5 DISPLAY twin: the fit rule is usage-independent.
   base: BaseValue integer 42. *)
let row_r5_display_wide =
  { name = "r5-display-wide";
    ws = "       01 N PIC 9(1) VALUE 42.
";
    stmts = "           GOBACK RETURNING N.
";
    base = BaseValue "integer 42";
    head = Cbl ("CBL-80", 9, 27, "numeric item N (PIC 9(1)) cannot have the VALUE 42: 42 needs 2 digits but PIC 9(1) holds 1; use a wider PIC or a smaller VALUE") }
(* base: "integer -5" *)
(* Lane 45 R5: a negative VALUE on an unsigned PIC refuses (BASE binds -5).
   base: BaseValue integer -5. *)
let row_r5_unsigned_negative =
  { name = "r5-unsigned-negative";
    ws = "       01 N PIC 9(2) VALUE -5.
";
    stmts = "           GOBACK RETURNING N.
";
    base = BaseValue "integer -5";
    head = Cbl ("CBL-80", 9, 27, "numeric item N (PIC 9(2)) cannot have the VALUE -5: PIC 9(2) is unsigned but the VALUE is negative; add S to the PIC or use a non-negative VALUE") }
let row_g_nopic_int_bare_len =
  { name = "g-nopic-int-bare-len";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_bare_sdel =
  { name = "g-nopic-int-bare-sdel";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "STRING delimiter must be alphanumeric: N holds an integer value, not bytes.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_bare_ssrc =
  { name = "g-nopic-int-bare-ssrc";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-73", 13, 11, "STRING source N has no PIC; declare PIC 9(n) to give its digit width.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_bare_udel =
  { name = "g-nopic-int-bare-udel";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "UNSTRING delimiter must be alphanumeric: N holds an integer value, not bytes.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_bare_usrc =
  { name = "g-nopic-int-bare-usrc";
    ws = "       01 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_qual_sdel =
  { name = "g-nopic-int-qual-sdel";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N OF GRP holds an integer value, not bytes.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_qual_ssrc =
  { name = "g-nopic-int-qual-ssrc";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-73", 14, 11, "STRING source N OF GRP has no PIC; declare PIC 9(n) to give its digit width.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_qual_udel =
  { name = "g-nopic-int-qual-udel";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP holds an integer value, not bytes.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_nopic_int_qual_usrc =
  { name = "g-nopic-int-qual-usrc";
    ws = "       01 GRP.\n          05 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_pic9_int_bare_len =
  { name = "g-pic9-int-bare-len";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_bare_sdel =
  { name = "g-pic9-int-bare-sdel";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_bare_ssrc =
  { name = "g-pic9-int-bare-ssrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_bare_udel =
  { name = "g-pic9-int-bare-udel";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_bare_usrc =
  { name = "g-pic9-int-bare-usrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 13, 11, "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_qual_sdel =
  { name = "g-pic9-int-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_qual_ssrc =
  { name = "g-pic9-int-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_qual_udel =
  { name = "g-pic9-int-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_int_qual_usrc =
  { name = "g-pic9-int-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 14, 11, "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_pic9_noval_bare_len =
  { name = "g-pic9-noval-bare-len";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_bare_sdel =
  { name = "g-pic9-noval-bare-sdel";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_bare_ssrc =
  { name = "g-pic9-noval-bare-ssrc";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_bare_udel =
  { name = "g-pic9-noval-bare-udel";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_bare_usrc =
  { name = "g-pic9-noval-bare-usrc";
    ws = "       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 13, 11, "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_qual_sdel =
  { name = "g-pic9-noval-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_qual_ssrc =
  { name = "g-pic9-noval-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_qual_udel =
  { name = "g-pic9-noval-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pic9_noval_qual_usrc =
  { name = "g-pic9-noval-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 14, 11, "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_pic9_text_bare_len =
  { name = "g-pic9-text-bare-len";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_bare_sdel =
  { name = "g-pic9-text-bare-sdel";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_bare_ssrc =
  { name = "g-pic9-text-bare-ssrc";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #58 *)
let row_g_pic9_text_bare_udel =
  { name = "g-pic9-text-bare-udel";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #41 *)
let row_g_pic9_text_bare_usrc =
  { name = "g-pic9-text-bare-usrc";
    ws = "       01 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-76", 9, 27, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_qual_sdel =
  { name = "g-pic9-text-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 10, 30, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_pic9_text_qual_ssrc =
  { name = "g-pic9-text-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 10, 30, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #58 *)
let row_g_pic9_text_qual_udel =
  { name = "g-pic9-text-qual-udel";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Cbl ("CBL-76", 10, 30, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #41 *)
let row_g_pic9_text_qual_usrc =
  { name = "g-pic9-text-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-76", 10, 30, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_pics9_bare_len =
  { name = "g-pics9-bare-len";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_bare_sdel =
  { name = "g-pics9-bare-sdel";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "STRING delimiter must be alphanumeric: N is declared as PIC S9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_bare_ssrc =
  { name = "g-pics9-bare-ssrc";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-69", 13, 11, "STRING source N is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_bare_udel =
  { name = "g-pics9-bare-udel";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC S9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_bare_usrc =
  { name = "g-pics9-bare-usrc";
    ws = "       01 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 13, 11, "UNSTRING source N is numeric (PIC S9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_qual_sdel =
  { name = "g-pics9-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC S9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_qual_ssrc =
  { name = "g-pics9-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-69", 14, 11, "STRING source N OF GRP is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_qual_udel =
  { name = "g-pics9-qual-udel";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 14, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC S9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_g_pics9_qual_usrc =
  { name = "g-pics9-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 14, 11, "UNSTRING source N OF GRP is numeric (PIC S9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_g_picx_bare_len =
  { name = "g-picx-bare-len";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_bare_sdel =
  { name = "g-picx-bare-sdel";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_bare_ssrc =
  { name = "g-picx-bare-ssrc";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #58 *)
let row_g_picx_bare_udel =
  { name = "g-picx-bare-udel";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #41 *)
let row_g_picx_bare_usrc =
  { name = "g-picx-bare-usrc";
    ws = "       01 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_qual_sdel =
  { name = "g-picx-qual-sdel";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_g_picx_qual_ssrc =
  { name = "g-picx-qual-ssrc";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #58 *)
let row_g_picx_qual_udel =
  { name = "g-picx-qual-udel";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #41 *)
let row_g_picx_qual_usrc =
  { name = "g-picx-qual-usrc";
    ws = "       01 GRP.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_nopic_int_sdel =
  { name = "m-nopic-int-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF MID OF OUTER holds an integer value, not bytes.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_nopic_int_ssrc =
  { name = "m-nopic-int-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-73", 15, 11, "STRING source N OF MID OF OUTER has no PIC; declare PIC 9(n) to give its digit width.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_nopic_int_udel =
  { name = "m-nopic-int-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER holds an integer value, not bytes.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_nopic_int_usrc =
  { name = "m-nopic-int-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_int_sdel =
  { name = "m-pic9-int-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_int_ssrc =
  { name = "m-pic9-int-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_int_udel =
  { name = "m-pic9-int-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_int_usrc =
  { name = "m-pic9-int-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF MID OF OUTER is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_noval_sdel =
  { name = "m-pic9-noval-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_noval_ssrc =
  { name = "m-pic9-noval-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_noval_udel =
  { name = "m-pic9-noval-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pic9_noval_usrc =
  { name = "m-pic9-noval-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF MID OF OUTER is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_pic9_text_sdel =
  { name = "m-pic9-text-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 11, 33, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_pic9_text_ssrc =
  { name = "m-pic9-text-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-76", 11, 33, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #58 *)
let row_m_pic9_text_udel =
  { name = "m-pic9-text-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Cbl ("CBL-76", 11, 33, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseValue bytestring #41 *)
let row_m_pic9_text_usrc =
  { name = "m-pic9-text-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC 9(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-76", 11, 33, "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pics9_sdel =
  { name = "m-pics9-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC S9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pics9_ssrc =
  { name = "m-pics9-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-69", 15, 11, "STRING source N OF MID OF OUTER is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pics9_udel =
  { name = "m-pics9-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF MID OF OUTER is declared as PIC S9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_m_pics9_usrc =
  { name = "m-pics9-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC S9(3) VALUE -5.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF MID OF OUTER is numeric (PIC S9(3)); use an alphanumeric item.") }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_picx_sdel =
  { name = "m-picx-sdel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_m_picx_ssrc =
  { name = "m-picx-ssrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF MID OF OUTER DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #58 *)
let row_m_picx_udel =
  { name = "m-picx-udel";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF MID OF OUTER INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #41 *)
let row_m_picx_usrc =
  { name = "m-picx-usrc";
    ws = "       01 OUTER.\n          05 MID.\n             10 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF MID OF OUTER DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseValue bytestring #594553 *)
(* Lane 36 round 4: OUT is X(3) so the "YES" MOVE is exact-width
   (lane-36 CBL-68); the returned value stays "YES" and the base pin
   below was re-verified with R13. *)
let row_nm_88_int =
  { name = "nm-88-int";
    ws = "       01 N PIC 9 VALUE 1.\n          88 MATCHED VALUE 1.\n       01 OUT PIC X(3) VALUE \"---\".\n";
    stmts = "           IF MATCHED MOVE \"YES\" TO OUT END-IF.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #594553";
    head = Value "(con bytestring #594553)" }
(* base: BaseValue bytestring #2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
(* Lane 36 round 4: OUT is X(3) so the (skipped) "YES" MOVE is
   exact-width (lane-36 CBL-68); the untouched OUT stays "---" on
   both compilers (base and head pins re-verified). *)
let row_nm_88_picx =
  { name = "nm-88-picx";
    ws = "       01 N PIC X VALUE \"1\".\n          88 MATCHED VALUE \"a\".\n       01 OUT PIC X(3) VALUE \"---\".\n";
    stmts = "           IF MATCHED MOVE \"YES\" TO OUT END-IF.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #2d2d2d";
    head = Value "(con bytestring #2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_nm_int =
  { name = "nm-int";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_nm_redalias =
  { name = "nm-redalias";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 N REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_nm_zero =
  { name = "nm-zero";
    ws = "       01 N PIC 9(3) VALUE 0.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_s_grpsub9_partial_bare_len =
  { name = "s-grpsub9-partial-bare-len";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_bare_sdel =
  { name = "s-grpsub9-partial-bare-sdel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_bare_ssrc =
  { name = "s-grpsub9-partial-bare-ssrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #31322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_bare_udel =
  { name = "s-grpsub9-partial-bare-udel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_bare_usrc =
  { name = "s-grpsub9-partial-bare-usrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_qual_sdel =
  { name = "s-grpsub9-partial-qual-sdel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_qual_ssrc =
  { name = "s-grpsub9-partial-qual-ssrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #30302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_qual_udel =
  { name = "s-grpsub9-partial-qual-udel";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(2).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_partial_qual_usrc =
  { name = "s-grpsub9-partial-qual-usrc";
    ws = "       01 RAW PIC 9(5) VALUE 12345.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF GRP is numeric (PIC 9(2)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_s_grpsub9_whole_bare_len =
  { name = "s-grpsub9-whole-bare-len";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_bare_sdel =
  { name = "s-grpsub9-whole-bare-sdel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_bare_ssrc =
  { name = "s-grpsub9-whole-bare-ssrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_bare_udel =
  { name = "s-grpsub9-whole-bare-udel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_bare_usrc =
  { name = "s-grpsub9-whole-bare-usrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_qual_sdel =
  { name = "s-grpsub9-whole-qual-sdel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "STRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_qual_ssrc =
  { name = "s-grpsub9-whole-qual-ssrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_qual_udel =
  { name = "s-grpsub9-whole-qual-udel";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 15, 11, "UNSTRING delimiter must be alphanumeric: N OF GRP is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsub9_whole_qual_usrc =
  { name = "s-grpsub9-whole-qual-usrc";
    ws = "       01 RAW PIC 9(3) VALUE 42.\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 15, 11, "UNSTRING source N OF GRP is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_s_grpsubX_partial_bare_len =
  { name = "s-grpsubX-partial-bare-len";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_s_grpsubX_partial_bare_sdel =
  { name = "s-grpsubX-partial-bare-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_s_grpsubX_partial_bare_ssrc =
  { name = "s-grpsubX-partial-bare-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_s_grpsubX_partial_bare_udel =
  { name = "s-grpsubX-partial-bare-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected integer constant *)
let row_s_grpsubX_partial_bare_usrc =
  { name = "s-grpsubX-partial-bare-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_partial_qual_sdel =
  { name = "s-grpsubX-partial-qual-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): a PIC 9(2)
       window over byte-backed storage holds bytes, so the single
       kind answer is Unknown and the CBL-70 refusal is gone — HEAD
       faults exactly like the base. Interim hand-pin; the D7
       generator re-derives it. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_partial_qual_ssrc =
  { name = "s-grpsubX-partial-qual-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): a qualified
       PIC 9(2) window over byte-backed storage holds bytes, so the
       single kind answer is Unknown — the old digits-from-bytes
       value is gone and HEAD faults exactly like the base.
       Interim hand-pin; the D7 generator re-derives it. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_partial_qual_udel =
  { name = "s-grpsubX-partial-qual-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): window over
       byte-backed storage — Unknown, no CBL-70; HEAD faults
       exactly like the base. Interim hand-pin; D7 re-derives. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_partial_qual_usrc =
  { name = "s-grpsubX-partial-qual-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(2).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): window over
       byte-backed storage — Unknown, no CBL-72; HEAD faults
       exactly like the base. Interim hand-pin; D7 re-derives. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_s_grpsubX_whole_bare_len =
  { name = "s-grpsubX-whole-bare-len";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_s_grpsubX_whole_bare_sdel =
  { name = "s-grpsubX-whole-bare-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_s_grpsubX_whole_bare_ssrc =
  { name = "s-grpsubX-whole-bare-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #58 *)
let row_s_grpsubX_whole_bare_udel =
  { name = "s-grpsubX-whole-bare-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Value "(con bytestring #58)" }
(* base: BaseValue bytestring #41 *)
let row_s_grpsubX_whole_bare_usrc =
  { name = "s-grpsubX-whole-bare-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_whole_qual_sdel =
  { name = "s-grpsubX-whole-qual-sdel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): window over
       byte-backed storage — Unknown, no CBL-70; HEAD faults
       exactly like the base. Interim hand-pin; D7 re-derives. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_whole_qual_ssrc =
  { name = "s-grpsubX-whole-qual-ssrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): window over
       byte-backed storage — Unknown, digits-from-bytes gone; HEAD
       faults exactly like the base. Interim hand-pin. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_whole_qual_udel =
  { name = "s-grpsubX-whole-qual-udel";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N OF GRP INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): window over
       byte-backed storage — Unknown, no CBL-70; HEAD faults
       exactly like the base. Interim hand-pin; D7 re-derives. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_s_grpsubX_whole_qual_usrc =
  { name = "s-grpsubX-whole-qual-usrc";
    ws = "       01 RAW PIC X(3) VALUE \"A,B\".\n              01 GRP REDEFINES RAW.\n                 05 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    (* Round 7 (controller decision 1, R4 F1 class): window over
       byte-backed storage — Unknown, no CBL-72; HEAD faults
       exactly like the base. Interim hand-pin; D7 re-derives. *)
    head = EvalFault "Type mismatch: Expected bytestring constant" }
(* base: BaseFault Evaluation error: Encountered error term *)
let row_t_call_sha_ssrc =
  { name = "t-call-sha-ssrc";
    ws = "       01 H PIC 9(64) VALUE 0.\n       01 MSG PIC X(2) VALUE \"AB\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           CALL \"sha256\" USING MSG RETURNING H.\n           STRING H DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = EvalFault "Evaluation error: Encountered error term" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_t_corresponding_ssrc =
  { name = "t-corresponding-ssrc";
    ws = "       01 SRCG.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 DSTG.\n          05 N PIC 9(3) VALUE 0.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           MOVE CORRESPONDING SRCG TO DSTG.\n           STRING N OF DSTG DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_t_flat_elem_sdel =
  { name = "t-flat-elem-sdel";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N(1) INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "STRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_t_flat_elem_ssrc =
  { name = "t-flat-elem-ssrc";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N(1) DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_t_flat_elem_udel =
  { name = "t-flat-elem-udel";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N(1) INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-70", 13, 11, "UNSTRING delimiter must be alphanumeric: N is declared as PIC 9(3).") }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_t_flat_elem_usrc =
  { name = "t-flat-elem-usrc";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N(1) DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 13, 11, "UNSTRING source N is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseValue integer 2 *)
let row_t_flat_name_len =
  { name = "t-flat-name-len";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: BaseFault Type mismatch: Expected bytestring constant.
   Round 9: single-binding unsubscripted table source — lane 29 CBL-62
   (user decision 2026-10-27) fires first; lane 37 CBL-69..73 never run. *)
let row_t_flat_name_ssrc =
  { name = "t-flat-name-ssrc";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head =
      Cbl
        ( "CBL-62",
          13,
          18,
          "error: [CBL-62] N is a table field (N OCCURS 2); use N(n)" ) }
(* base: BaseFault Type mismatch: Expected list constant.
   Round 9: single-binding group-table element read — lane 29 G1-G4
   (user decision 2026-10-27) plus lane 37 digits: the element now
   unwraps to 42 and formats ("042" + padding). *)
let row_t_grp_elem_ssrc =
  { name = "t-grp-elem-ssrc";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N(1) DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue integer 2 *)
let row_t_grp_name_len =
  { name = "t-grp-name-len";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF G.\n           GOBACK RETURNING L.";
    base = BaseValue "integer 2";
    head = Value "(con integer 2)" }
(* base: BaseFault Type mismatch: Expected bytestring constant.
   Round 9: single-binding qualified table delimiter — lane 29 CBL-62
   (user decision 2026-10-27) fires first; lane 37 CBL-69..73 never run. *)
let row_t_grp_qual_sdel =
  { name = "t-grp-qual-sdel";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N OF G INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head =
      Cbl
        ( "CBL-62",
          14,
          39,
          "error: [CBL-62] N is a table field (G OCCURS 2); use N(n)" ) }
(* base: BaseFault Type mismatch: Expected bytestring constant.
   Round 9: single-binding qualified table source — lane 29 CBL-62
   (user decision 2026-10-27) fires first; lane 37 CBL-69..73 never run. *)
let row_t_grp_qual_ssrc =
  { name = "t-grp-qual-ssrc";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF G DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head =
      Cbl
        ( "CBL-62",
          14,
          18,
          "error: [CBL-62] N is a table field (G OCCURS 2); use N(n)" ) }
(* base: BaseFault Type mismatch: Expected bytestring constant.
   Round 9: single-binding qualified table source — lane 29 CBL-62
   (user decision 2026-10-27) fires first; lane 37 CBL-69..73 never
   run. (The matrix qual shape stays CBL-72: its X is multiply-bound,
   hence exempt.) *)
let row_t_grp_qual_usrc =
  { name = "t-grp-qual-usrc";
    ws = "       01 G OCCURS 2 TIMES.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF G DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head =
      Cbl
        ( "CBL-62",
          14,
          20,
          "error: [CBL-62] N is a table field (G OCCURS 2); use N(n)" ) }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_t_set_compute_ssrc =
  { name = "t-set-compute-ssrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 I PIC 9(3) VALUE 0.\n       01 SRC PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           SET I TO SRC.\n           COMPUTE N = I.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_t_set_move_len =
  { name = "t-set-move-len";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 I PIC 9(3) VALUE 0.\n       01 SRC PIC X(3) VALUE \"A,B\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           SET I TO SRC.\n           MOVE I TO N.\n           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    (* Round 7 (controller decision 1): N is write-unproven
       (SET I TO bytes, MOVE I TO N), so LENGTH OF keeps the base
       list-count lowering and faults exactly like the base. The
       old run-time-bytes pin measured an unproven storage.
       Interim hand-pin; the D7 generator re-derives it. *)
    head = EvalFault "Type mismatch: Expected list constant" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_t_set_move_ssrc =
  { name = "t-set-move-ssrc";
    ws = "       01 N PIC 9(3) VALUE 42.\n       01 I PIC 9(3) VALUE 0.\n       01 SRC PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           SET I TO SRC.\n           MOVE I TO N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d *)
let row_t_set_ssrc =
  { name = "t-set-ssrc";
    ws = "       01 I PIC 9(3) VALUE 0.\n       01 X PIC X(3) VALUE \"A,B\".\n       01 WS-OUT PIC X(6) VALUE \"------\".\n";
    stmts = "           SET I TO X.\n           STRING I DELIMITED BY SIZE INTO WS-OUT END-STRING.\n           GOBACK RETURNING WS-OUT.";
    base = BaseValue "bytestring #412c422d2d2d";
    head = Value "(con bytestring #412c422d2d2d)" }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_t_varying_from_ssrc =
  { name = "t-varying-from-ssrc";
    ws = "       01 N PIC 9(3) VALUE 0.\n       01 I PIC 9(3) VALUE 0.\n       01 X PIC X(3) VALUE \"A,B\".\n       01 J PIC 9 VALUE 1.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           SET I TO X.\n           PERFORM VARYING N FROM I BY 1 UNTIL J > 0\n               CONTINUE\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_w_it_bare_len =
  { name = "w-it-bare-len";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Cbl ("CBL-77", 17, 23, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseValue bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_it_bare_sdel =
  { name = "w-it-bare-sdel";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-77", 16, 39, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_it_bare_ssrc =
  { name = "w-it-bare-ssrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Cbl ("CBL-77", 16, 18, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseValue bytestring #58 *)
let row_w_it_bare_udel =
  { name = "w-it-bare-udel";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58";
    head = Cbl ("CBL-77", 16, 41, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseValue bytestring #41 *)
let row_w_it_bare_usrc =
  { name = "w-it-bare-usrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Cbl ("CBL-77", 16, 20, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_it_q1_ssrc =
  { name = "w-it-q1-ssrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP1 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_it_q1_usrc =
  { name = "w-it-q1-usrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP1 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 16, 11, "UNSTRING source N OF GRP1 is numeric (PIC 9(3)); use an alphanumeric item.") }
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_it_q2_ssrc =
  { name = "w-it-q2-ssrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP2 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_w_it_q2_usrc =
  { name = "w-it-q2-usrc";
    ws = "       01 GRP1.\n          05 N PIC 9(3) VALUE 42.\n       01 GRP2.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP2 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseFault Type mismatch: Expected list constant *)
let row_w_ti_bare_len =
  { name = "w-ti-bare-len";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Cbl ("CBL-77", 17, 23, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_ti_bare_sdel =
  { name = "w-ti-bare-sdel";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-77", 16, 39, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_ti_bare_ssrc =
  { name = "w-ti-bare-ssrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-77", 16, 18, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_ti_bare_udel =
  { name = "w-ti-bare-udel";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING \"XA,BY\" DELIMITED BY N INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-77", 16, 41, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_ti_bare_usrc =
  { name = "w-ti-bare-usrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-77", 16, 20, "N is ambiguous (N OF GRP1, N OF GRP2); qualify it")}
(* base: BaseValue bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d *)
let row_w_ti_q1_ssrc =
  { name = "w-ti-q1-ssrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP1 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseValue bytestring #41 *)
let row_w_ti_q1_usrc =
  { name = "w-ti-q1-usrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP1 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_ti_q2_ssrc =
  { name = "w-ti-q2-ssrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           STRING N OF GRP2 DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }
(* base: BaseFault Type mismatch: Expected bytestring constant *)
let row_w_ti_q2_usrc =
  { name = "w-ti-q2-usrc";
    ws = "       01 GRP1.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 GRP2.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts = "           UNSTRING N OF GRP2 DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Cbl ("CBL-72", 16, 11, "UNSTRING source N OF GRP2 is numeric (PIC 9(3)); use an alphanumeric item.") }

(** Round-7 D7 datums (beyond [unused_datum_arg]): verbatim the
    reviewer census shapes — see test/reg_CBL37_api_conformance.ml
    for the same builders. *)
let datum_map_key =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Map [(B #412c425859, B #56)]]]]]))"
    txinfo

let datum_match_probed =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [Constr 0 [I 42]]]]]))"
    txinfo

let datum_input_n_42 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map \
   [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 \
   []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], \
   Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], \
   Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [I 42]]]]))"

let datum_input_n_bytes =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [B #412c42]]]]))"

let datum_input_n_list =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], I 0], Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 [Constr 0 [List [I 1, I 2]]]]]))"

let d7_linkage_script_input_n =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 INPUT-N PIC 9(3).\n"

let d7_linkage_script_map =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M MAP-OF BYTESTRING TO BYTESTRING.\n"

let d7_linkage_script_match =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X(1).\n       05 RDM.\n          10 FILLER PIC X(1).\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 M USAGE DATA.\n"

let r8_linkage_0 =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n       10 DATUM.\n          15 INPUT-N PIC 9(3).\n"

let r8_linkage_1 =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n       10 DATUM.\n          15 INPUT-N PIC S9(3).\n"

let r8_linkage_2 =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n       10 DATUM.\n          15 INPUT-N PIC X(3).\n"

let r8_linkage_3 =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n       10 DATUM.\n          15 M USAGE DATA.\n"


let d7_f1_ws =
  "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3) VALUE 42.\n       01 M PIC 9(3).\n       01 L PIC 9(3) VALUE 0.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n"

(* base: BaseValue bytestring #412c425859 + 19 dashes *)
let row_d7_f1_move_ssrc =
  { name = "d7-f1-move-ssrc";
    ws = d7_f1_ws;
    stmts =
      "           MOVE SRC TO N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #58412c42 + 20 dashes *)
let row_d7_f1_move_udelim =
  { name = "d7-f1-move-udelim";
    ws = d7_f1_ws;
    stmts =
      "           MOVE SRC TO N.\n           STRING \"XA,B\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #58412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #58412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #41 *)
let row_d7_f1_move_usrc =
  { name = "d7-f1-move-usrc";
    ws = d7_f1_ws;
    stmts =
      "           MOVE SRC TO N.\n           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }

(* base: BaseValue bytestring #412c425859 + 19 dashes *)
let row_d7_f1_compute_ssrc =
  { name = "d7-f1-compute-ssrc";
    ws = d7_f1_ws;
    stmts =
      "           COMPUTE N = SRC.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #412c425859 + 19 dashes *)
let row_d7_f1_set_ssrc =
  { name = "d7-f1-set-ssrc";
    ws = d7_f1_ws;
    stmts =
      "           SET N TO SRC.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #412c425859 + 19 dashes *)
let row_d7_f1_chain_ssrc =
  { name = "d7-f1-chain-ssrc";
    ws = d7_f1_ws;
    stmts =
      "           MOVE SRC TO M.\n           MOVE M TO N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #412c425859 + 19 dashes *)
let row_d7_f1_thru_ssrc =
  { name = "d7-f1-thru-ssrc";
    ws = d7_f1_ws;
    stmts =
      "           PERFORM P1 THRU P2.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n       P1.\n           MOVE SRC TO N.\n       P2.\n           CONTINUE.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #412c425859 + 19 dashes *)
let row_d7_f1_qualified_set_ssrc =
  { name = "d7-f1-qualified-set-ssrc";
    ws =
      "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 G2.\n          05 SRC PIC X(5) VALUE \"A,BXY\".\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SET N TO SRC OF G2.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-7 F2 (controller decision 2): a comment carrying a fake
   VALUE before an illegal 88 literal does not move the refusal —
   base binds N = 1 and returns it, HEAD refuses at the real
   literal. base: BaseValue integer 1. *)
let row_d7_f2_comment_illegal =
  { name = "d7-f2-comment-illegal";
    ws =
      "       01 N PIC 9 VALUE 1.\n          88 MATCHED VALUE\n      *> VALUE 1\n           \"a\".\n";
    stmts = "           GOBACK RETURNING N.";
    base = BaseValue "integer 1";
    head =
      Cbl
        ( "CBL-76",
          12,
          11,
          "condition MATCHED of numeric item N (PIC 9) cannot have the \
           alphanumeric VALUE \"a\"; hint: use a numeric VALUE, or \
           declare N PIC X(n)" ) }

(* A comment carrying a fake VALUE inside a legal 88 entry is
   skipped exactly as the parser skips it: both return 1.
   base: BaseValue integer 1. *)
let row_d7_f2_comment_legal =
  { name = "d7-f2-comment-legal";
    ws =
      "       01 N PIC 9 VALUE 1.\n          88 MATCHED VALUE 1\n      *> VALUE \"a\"\n           .\n";
    stmts = "           GOBACK RETURNING N.";
    base = BaseValue "integer 1";
    head = Value "(con integer 1)" }

(* A comment carrying a fake VALUE before a numeric item's real
   literal does not move the refusal. base: the text binds and is
   returned. base: BaseValue bytestring #412c42. *)
let row_d7_f2_comment_misloc =
  { name = "d7-f2-comment-misloc";
    ws =
      "       01 N PIC 9(3) VALUE\n      *> VALUE \"zzz\"\n           \"A,B\".\n";
    stmts = "           GOBACK RETURNING N.";
    base = BaseValue "bytestring #412c42";
    head =
      Cbl
        ( "CBL-76",
          11,
          11,
          "numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE \
           \"A,B\"; hint: use VALUE 42, or declare N PIC X(3)" ) }

(* An all-digit 88 string value stays legal (base compares it as the
   integer): both return YES. base: BaseValue bytestring #594553. *)
(* Lane 36 round 4: OUT is X(3) so the "YES" MOVE is exact-width
   (lane-36 CBL-68); the returned value stays "YES" and the base pin
   below was re-verified with R13. *)
let row_d7_f2_88_alldigit =
  { name = "d7-f2-88-alldigit";
    ws =
      "       01 N PIC 9 VALUE 1.\n          88 MATCHED VALUE \"1\".\n       01 OUT PIC X(3) VALUE \"---\".\n";
    stmts =
      "           IF MATCHED MOVE \"YES\" TO OUT END-IF.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #594553";
    head = Value "(con bytestring #594553)" }

(* Round-7 F4 (controller decision 4): a level-88 child never makes
   an elementary item a group. base exit 6 (bytestring); HEAD "042".
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_d7_f4_88_string =
  { name = "d7-f4-88-string";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n          88 M VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base exit 6 (list); HEAD 3.
   base: BaseFault Type mismatch: Expected list constant. *)
let row_d7_f4_88_length =
  { name = "d7-f4-88-length";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n          88 M VALUE 42.\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }

(* PIC X with an 88 child: base exit 6 (list); HEAD the run-time
   bytes count. base: BaseFault Type mismatch: Expected list
   constant. *)
let row_d7_f4_88_picx_length =
  { name = "d7-f4-88-picx-length";
    ws =
      "       01 X PIC X(3) VALUE \"ABC\".\n          88 C VALUE \"ABC\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF X.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }

(* A real group with an 88 inside still refuses CBL-71; base
   evaluates and faults on the list. base: BaseFault Type mismatch:
   Expected list constant. *)
let row_d7_f4_88_real_group =
  { name = "d7-f4-88-real-group";
    ws =
      "       01 GRP.\n           05 A PIC X(2) VALUE \"AB\".\n              88 C VALUE \"AB\".\n       01 L PIC 9(3) VALUE 0.\n";
    stmts = "           COMPUTE L = LENGTH OF GRP.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head =
      Cbl
        ( "CBL-71",
          15,
          23,
          "LENGTH OF a group item is not defined in CABOL (members are \
           separate values); use LENGTH OF A." ) }

(* Round-7 D7: reviewer round-4 inputs as matrix cells. The final-*
   alias shapes are the F1 byte-backed alias read in each use; both
   sides agree byte-for-byte.
   base: BaseValue bytestring #412c425859 + 19 dashes. *)
let row_d7_r4_alias_string =
  { name = "d7-r4-alias-string";
    ws =
      "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE SRC TO N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseValue bytestring #41. *)
let row_d7_r4_alias_unstring =
  { name = "d7-r4-alias-unstring";
    ws =
      "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE SRC TO N.\n           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #41";
    head = Value "(con bytestring #41)" }

(* LENGTH OF a byte-backed store faults identically on the list at
   both sides (no digits from bytes, no new fault).
   base: BaseFault Type mismatch: Expected list constant. *)
let row_d7_r4_alias_length =
  { name = "d7-r4-alias-length";
    ws =
      "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE SRC TO N.\n           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = EvalFault "Type mismatch: Expected list constant" }

(* base: BaseValue bytestring #58 + 23 dashes. *)
let row_d7_r4_alias_delimiter =
  { name = "d7-r4-alias-delimiter";
    ws =
      "       01 RAW PIC X(5) VALUE \"A,BXY\".\n       01 SRC REDEFINES RAW PIC 9(5).\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE SRC TO N.\n           STRING \"XA,BXYY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* The api_run.py operand forms: an alias over PIC X reads the base
   storage (bytes), tables read as Data lists — identical both
   sides. base: BaseValue bytestring #412c42. *)
let row_d7_r4_api_alias =
  { name = "d7-r4-api-alias";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 SRC REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3).\n";
    stmts = "           GOBACK RETURNING SRC.";
    base = BaseValue "bytestring #412c42";
    head = Value "(con bytestring #412c42)" }

(* base: BaseValue (list data) [I 42, I 42].
   Round 9: GOBACK RETURNING an unsubscripted single-binding table is
   an element read — lane 29 CBL-62 (user decision 2026-10-27). *)
let row_d7_r4_api_table =
  { name = "d7-r4-api-table";
    ws = "       01 N PIC 9(3) OCCURS 2 TIMES VALUE 42.\n";
    stmts = "           GOBACK RETURNING N.";
    base = BaseValue "(list data) [I 42, I 42]";
    head =
      Cbl
        ( "CBL-62",
          12,
          28,
          "error: [CBL-62] N is a table field (N OCCURS 2); use N(n)" ) }

(* base: BaseValue (list data) [B #412c42, B #412c42].
   Round 9: GOBACK RETURNING an unsubscripted single-binding table is
   an element read — lane 29 CBL-62 (user decision 2026-10-27). *)
let row_d7_r4_api_alpha_table =
  { name = "d7-r4-api-alpha-table";
    ws = "       01 N PIC X(3) OCCURS 2 TIMES VALUE \"A,B\".\n";
    stmts = "           GOBACK RETURNING N.";
    base = BaseValue "(list data) [B #412c42, B #412c42]";
    head =
      Cbl
        ( "CBL-62",
          12,
          28,
          "error: [CBL-62] N is a table field (N OCCURS 2); use N(n)" ) }

(* An unproven FUNCTION result copied into N: both sides fault on
   the error term (never digits from Data).
   base: BaseFault Evaluation error: Encountered error term. *)
let row_d7_r4_census_function =
  { name = "d7-r4-census-function";
    ws =
      "       01 RAW PIC X(2) VALUE \"AB\".\n       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE FUNCTION SHA-256(RAW) TO N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = EvalFault "Evaluation error: Encountered error term" }

(* A CALL RETURNING target copied into N: same error-term fault at
   both sides.
   base: BaseFault Evaluation error: Encountered error term. *)
let row_d7_r4_census_call =
  { name = "d7-r4-census-call";
    ws =
      "       01 RAW PIC X(2) VALUE \"AB\".\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           CALL \"sha256\" USING RAW RETURNING N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Evaluation error: Encountered error term";
    head = EvalFault "Evaluation error: Encountered error term" }

(* The SEARCH index is an integer counter (the lowering binds VInt
   literals): copying it proves Int — base faults on the bytes
   path, HEAD gives digits. Preserved by the D3 scope fix.
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_d7_r4_census_search =
  { name = "d7-r4-census-search";
    ws =
      "       01 T PIC 9(3) OCCURS 1 TIMES VALUE 42.\n       01 K PIC 9(3).\n       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN K = 1\n                   MOVE K TO N\n                   STRING N DELIMITED BY SIZE INTO OUT END-STRING\n           END-SEARCH.\n           GOBACK RETURNING OUT.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030312d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* The override-function paragraphs: the FORMAT-N override reads N
   (VALUE 42, never written through the override) — base faults,
   HEAD gives decided digits.
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_d7_r4_override_function_default_ss =
  { name = "d7-r4-override-function-default-ss";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM FORMAT-N.\n           PERFORM FORMAT-N.\n           GOBACK RETURNING OUT.\n       FORMAT-N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseFault Type mismatch: Expected list constant. *)
let row_d7_r4_override_function_default_len =
  { name = "d7-r4-override-function-default-len";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM FORMAT-N.\n           PERFORM FORMAT-N.\n           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n       FORMAT-N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }

(* base: BaseFault Type mismatch: Expected bytestring constant. *)
let row_d7_r4_override_function_budget0_ss =
  { name = "d7-r4-override-function-budget0-ss";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM FORMAT-N.\n           PERFORM FORMAT-N.\n           GOBACK RETURNING OUT.\n       FORMAT-N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* base: BaseFault Type mismatch: Expected list constant. *)
let row_d7_r4_override_function_budget0_len =
  { name = "d7-r4-override-function-budget0-len";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM FORMAT-N.\n           PERFORM FORMAT-N.\n           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.\n       FORMAT-N.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.";
    base = BaseFault "Type mismatch: Expected list constant";
    head = Value "(con integer 3)" }

(* A qualified SET from a byte-backed field: both sides agree on
   the base bytes.
   base: BaseValue bytestring #412c425859 + 19 dashes. *)
let row_d7_r4_set_qualified_bytes =
  { name = "d7-r4-set-qualified-bytes";
    ws =
      "       01 G1.\n          05 SRC PIC 9(3) VALUE 42.\n       01 G2.\n          05 SRC PIC X(5) VALUE \"A,BXY\".\n       01 N PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SET N TO SRC OF G2.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    base = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input alias-write-never.cabol.
   base: BaseValue "integer 42". *)
let row_r8_alias_write_never =
  { name = "r8-alias-write-never";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           GOBACK RETURNING N.\n       DEAD-PARA.\n           MOVE K TO N.\n";
    base = BaseValue "integer 42";
    head = Value "(con integer 42)" }

(* Round-8 D5 r5 reviewer input alias-write-thru.cabol.
   base: BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d". *)
let row_r8_alias_write_thru =
  { name = "r8-alias-write-thru";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM FIRST-PARA THRU LAST-PARA.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n       FIRST-PARA.\n           MOVE K TO N.\n       LAST-PARA.\n           CONTINUE.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input corr88-both.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant".
   Lane 40 P6: the 88-carrying pair moves, so HEAD carries the
   source bytes "A,B" (was a silent no-op holding 42). *)
let row_r8_corr88_both =
  { name = "r8-corr88-both";
    ws =
      "       01 SRCG.\n          05 N PIC X(3) VALUE \"A,B\".\n             88 FLAG VALUE \"A,B\".\n       01 DSTG.\n          05 N PIC 9(3) VALUE 42.\n             88 FLAG2 VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE CORRESPONDING SRCG TO DSTG.\n           STRING N OF DSTG DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input corr88-dst.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant".
   Lane 40 P6: the 88-carrying pair moves, so HEAD carries the
   source bytes "A,B" (was a silent no-op holding 42). *)
let row_r8_corr88_dst =
  { name = "r8-corr88-dst";
    ws =
      "       01 SRCG.\n          05 N PIC X(3) VALUE \"A,B\".\n       01 DSTG.\n          05 N PIC 9(3) VALUE 42.\n             88 FLAG2 VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE CORRESPONDING SRCG TO DSTG.\n           STRING N OF DSTG DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input corr88-src.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant".
   Lane 40 P6: the 88-carrying pair moves, so HEAD carries the
   source bytes "A,B" (was a silent no-op holding 42). *)
let row_r8_corr88_src =
  { name = "r8-corr88-src";
    ws =
      "       01 SRCG.\n          05 N PIC X(3) VALUE \"A,B\".\n             88 FLAG VALUE \"A,B\".\n       01 DSTG.\n          05 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE CORRESPONDING SRCG TO DSTG.\n           STRING N OF DSTG DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input group-store-group.cabol.
   base: BaseFault "Type mismatch: Expected integer constant". *)
let row_r8_group_store_group =
  { name = "r8-group-store-group";
    ws =
      "       01 N PIC 9(3) VALUE 42.\n       01 G REDEFINES N.\n          05 K PIC 9(3).\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 SRC REDEFINES RAW PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           MOVE SRC TO G.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected integer constant";
    head = EvalFault "Type mismatch: Expected integer constant" }

(* Round-8 D5 r5 reviewer input search-case.cabol.
   base: BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d". *)
let row_r8_search_case =
  { name = "r8-search-case";
    ws =
      "       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING k\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE K TO N\n           END-SEARCH.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    (* Lane 69 r3 (user decision 2026-11-11): `VARYING k` matches
       `01 K` only by letter case, so HEAD refuses a located CBL-84
       at the VARYING operand while the base compiles. Requested
       behaviour change, not a weakened assertion. *)
    head =
      Cbl
        ("CBL-84", 16, 28,
         "k is not declared; did you mean K (declared at 11:11)? \
          Names are case-sensitive.") }

(* Round-8 D5 r5 reviewer input search-case-delimiter.cabol.
   base: BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d". *)
let row_r8_search_case_delimiter =
  { name = "r8-search-case-delimiter";
    ws =
      "       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING k\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE K TO N\n           END-SEARCH.\n           STRING \"XA,BY\" DELIMITED BY N INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #582d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    (* Lane 69 r3 (user decision 2026-11-11): case-only VARYING k
       over the 01 K alias — HEAD CBL-84 at the VARYING operand,
       base compiles. Requested behaviour change. *)
    head =
      Cbl
        ("CBL-84", 16, 28,
         "k is not declared; did you mean K (declared at 11:11)? \
          Names are case-sensitive.") }

(* Round-8 D5 r5 reviewer input search-case-return.cabol.
   base: BaseValue "bytestring #412c42". *)
let row_r8_search_case_return =
  { name = "r8-search-case-return";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING k\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE K TO N\n           END-SEARCH.\n           GOBACK RETURNING N.\n";
    base = BaseValue "bytestring #412c42";
    (* Lane 69 r3 (user decision 2026-11-11): case-only VARYING k
       over the 01 K alias — HEAD CBL-84 at the VARYING operand,
       base compiles. Requested behaviour change. *)
    head =
      Cbl
        ("CBL-84", 16, 28,
         "k is not declared; did you mean K (declared at 10:11)? \
          Names are case-sensitive.") }

(* Round-8 D5 r5 reviewer input search-case-unstring.cabol.
   base: BaseValue "bytestring #41". *)
let row_r8_search_case_unstring =
  { name = "r8-search-case-unstring";
    ws =
      "       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING k\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE K TO N\n           END-SEARCH.\n           UNSTRING N DELIMITED BY \",\" INTO OUT END-UNSTRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #41";
    (* Lane 69 r3 (user decision 2026-11-11): case-only VARYING k
       over the 01 K alias — HEAD CBL-84 at the VARYING operand,
       base compiles. Requested behaviour change. *)
    head =
      Cbl
        ("CBL-84", 16, 28,
         "k is not declared; did you mean K (declared at 11:11)? \
          Names are case-sensitive.") }

(* Round-8 D5 r5 reviewer input search-corresponding.cabol.
   base: BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d". *)
let row_r8_search_corresponding =
  { name = "r8-search-corresponding";
    ws =
      "       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 K PIC 9.\n       01 SRCG.\n          05 K PIC X(3) VALUE \"A,B\".\n       01 DSTG.\n          05 K PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING K\n               AT END CONTINUE\n               WHEN 1 = 1 MOVE CORRESPONDING SRCG TO DSTG\n           END-SEARCH.\n           STRING K OF DSTG DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    head = Value "(con bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input search-end-one.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let row_r8_search_end_one =
  { name = "r8-search-end-one";
    ws =
      "       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING K\n               AT END MOVE K TO N\n               WHEN K = 999 CONTINUE\n           END-SEARCH.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030312d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input search-end-scalar.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let row_r8_search_end_scalar =
  { name = "r8-search-end-scalar";
    ws =
      "       01 T PIC 9 VALUE 1.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING K\n               AT END MOVE K TO N\n               WHEN K = 999 CONTINUE\n           END-SEARCH.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input search-end-zero.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let row_r8_search_end_zero =
  { name = "r8-search-end-zero";
    ws =
      "       01 T PIC 9 OCCURS 0 TIMES.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING K\n               AT END MOVE K TO N\n               WHEN K = 999 CONTINUE\n           END-SEARCH.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected bytestring constant";
    head = Value "(con bytestring #3030302d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input search-zero-return.cabol.
   base: BaseValue "integer 0". *)
let row_r8_search_zero_return =
  { name = "r8-search-zero-return";
    ws =
      "       01 T PIC 9 OCCURS 0 TIMES.\n       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           SEARCH T VARYING K\n               AT END MOVE K TO N\n               WHEN 1 = 0 CONTINUE\n           END-SEARCH.\n           GOBACK RETURNING N.\n";
    base = BaseValue "integer 0";
    head = Value "(con integer 0)" }

(* Round-8 D5 r5 reviewer input table-9-42.cabol.
   base: BaseValue "integer 42".
   Round 9: MOVE TO an unsubscripted single-binding table is an
   element write — lane 29 CBL-62 (user decision 2026-10-27). *)
let row_r8_table_9_42 =
  { name = "r8-table-9-42";
    ws =
      "       01 N PIC 9(3) OCCURS 2 TIMES.\n";
    stmts =
      "           MOVE 42 TO N.\n           GOBACK RETURNING N.\n";
    base = BaseValue "integer 42";
    head =
      Cbl
        ( "CBL-62",
          12,
          22,
          "error: [CBL-62] N is a table field (N OCCURS 2); use N(n)" ) }

(* Round-8 D5 r5 reviewer input table-9-TRUE.cabol.
   base: BaseValue "bool True".
   Round 9: MOVE TO an unsubscripted single-binding table is an
   element write — lane 29 CBL-62 (user decision 2026-10-27). *)
let row_r8_table_9_TRUE =
  { name = "r8-table-9-TRUE";
    ws =
      "       01 N PIC 9(3) OCCURS 2 TIMES.\n";
    stmts =
      "           MOVE TRUE TO N.\n           GOBACK RETURNING N.\n";
    base = BaseValue "bool True";
    head =
      Cbl
        ( "CBL-62",
          12,
          24,
          "error: [CBL-62] N is a table field (N OCCURS 2); use N(n)" ) }

(* Round-8 D5 r5 reviewer input table-X-ABC.cabol.
   base: BaseValue "bytestring #414243".
   Round 9: MOVE TO an unsubscripted single-binding table is an
   element write — lane 29 CBL-62 (user decision 2026-10-27). *)
let row_r8_table_X_ABC =
  { name = "r8-table-X-ABC";
    ws =
      "       01 N PIC X(3) OCCURS 2 TIMES.\n";
    stmts =
      "           MOVE \"ABC\" TO N.\n           GOBACK RETURNING N.\n";
    base = BaseValue "bytestring #414243";
    head =
      Cbl
        ( "CBL-62",
          12,
          25,
          "error: [CBL-62] N is a table field (N OCCURS 2); use N(n)" ) }

(* Round-8 D5 r5 reviewer input varying-by.cabol.
   base: BaseFault "Type mismatch: Expected integer constant". *)
let row_r8_varying_by =
  { name = "r8-varying-by";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM VARYING J FROM 1 BY K UNTIL 1 = 0\n               MOVE J TO N\n               GOBACK RETURNING N\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected integer constant";
    (* Lane 41 r5 (N12 halt-drop): the body GOBACKs on the first
       iteration, so the BY K step is dead and no longer evaluated;
       the loop correctly returns 1. Base still evaluates the dead
       step and faults. *)
    head = Value "(con integer 1)" }

(* Round-8 D5 r5 reviewer input varying-case.cabol.
   base: BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d". *)
let row_r8_varying_case =
  { name = "r8-varying-case";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 T PIC 9 OCCURS 1 TIMES VALUE 1.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM VARYING k FROM 1 BY 1 UNTIL k > 1\n               MOVE K TO N\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseValue "bytestring #412c422d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    (* Lane 69 r3 (user decision 2026-11-11): case-only VARYING
       counter k beside the WS 01 K — HEAD CBL-84 at the VARYING
       operand, base compiles. Requested behaviour change.
       Column is the in-process locator (CLI shows 16:28). *)
    head =
      Cbl
        ("CBL-84", 16, 27,
         "k is not declared; did you mean K (declared at 10:11)? \
          Names are case-sensitive.") }

(* Round-8 D5 r5 reviewer input varying-from.cabol.
   base: BaseFault "Type mismatch: Expected integer constant". *)
let row_r8_varying_from =
  { name = "r8-varying-from";
    ws =
      "       01 RAW PIC X(3) VALUE \"A,B\".\n       01 K REDEFINES RAW PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    stmts =
      "           PERFORM VARYING J FROM K BY 1 UNTIL 1 = 0\n               MOVE J TO N\n               GOBACK RETURNING N\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    base = BaseFault "Type mismatch: Expected integer constant";
    (* Lane 41 r5 (N12 halt-drop): the body GOBACKs on the first
       iteration, so the BY step (J + 1 over the "A,B" bytes FROM K
       copied to J) is dead and no longer evaluated; the loop
       correctly returns N = "A,B". Base still evaluates the dead
       step and faults. A live faulty step still faults (verified
       R4/HEAD parity on a two-iteration loop). *)
    head = Value "(con bytestring #412c42)" }

let rows = [
  row_a_alias9_partial_bare_len;
  row_a_alias9_partial_bare_sdel;
  row_a_alias9_partial_bare_ssrc;
  row_a_alias9_partial_bare_udel;
  row_a_alias9_partial_bare_usrc;
  row_a_alias9_partial_qual_sdel;
  row_a_alias9_partial_qual_ssrc;
  row_a_alias9_partial_qual_udel;
  row_a_alias9_partial_qual_usrc;
  row_a_alias9_whole_bare_len;
  row_a_alias9_whole_bare_sdel;
  row_a_alias9_whole_bare_ssrc;
  row_a_alias9_whole_bare_udel;
  row_a_alias9_whole_bare_usrc;
  row_a_alias9_whole_qual_sdel;
  row_a_alias9_whole_qual_ssrc;
  row_a_alias9_whole_qual_udel;
  row_a_alias9_whole_qual_usrc;
  row_a_aliasX_partial_bare_len;
  row_a_aliasX_partial_bare_sdel;
  row_a_aliasX_partial_bare_ssrc;
  row_a_aliasX_partial_bare_udel;
  row_a_aliasX_partial_bare_usrc;
  row_a_aliasX_partial_qual_sdel;
  row_a_aliasX_partial_qual_ssrc;
  row_a_aliasX_partial_qual_udel;
  row_a_aliasX_partial_qual_usrc;
  row_a_aliasX_whole_bare_len;
  row_a_aliasX_whole_bare_sdel;
  row_a_aliasX_whole_bare_ssrc;
  row_a_aliasX_whole_bare_udel;
  row_a_aliasX_whole_bare_usrc;
  row_a_aliasX_whole_qual_sdel;
  row_a_aliasX_whole_qual_ssrc;
  row_a_aliasX_whole_qual_udel;
  row_a_aliasX_whole_qual_usrc;
  row_c76_88;
  row_c76_hex;
  row_c76_lowvalues;
  row_c76_nested;
  row_c76_quoted;
  row_c76_redefines_own;
  row_c76_s9;
  row_c76_spaces;
  row_f1_compute_ssrc;
  row_f1_move_ssrc;
  row_f2_shadow_sdel;
  row_f2_shadow_ssrc;
  row_f2_shadow_usrc;
  row_f2_twin_sdel;
  row_f2_twin_ssrc;
  row_f2_twin_usrc;
  row_f3_funparam_budget0;
  row_f3_funparam_ssrc;
  row_f3_loop_len;
  row_f3_loop_ssrc;
  row_f3_picx_acc_len;
  row_f4_signed_ssrc;
  row_g_binary_bare_len;
  row_g_binary_bare_sdel;
  row_g_binary_bare_ssrc;
  row_g_binary_bare_udel;
  row_g_binary_bare_usrc;
  row_g_binary_qual_sdel;
  row_g_binary_qual_ssrc;
  row_g_binary_qual_udel;
  row_g_binary_qual_usrc;
  row_g_data_bare_len;
  row_g_data_bare_sdel;
  row_g_data_bare_ssrc;
  row_g_data_bare_udel;
  row_g_data_bare_usrc;
  row_g_data_qual_sdel;
  row_g_data_qual_ssrc;
  row_g_data_qual_udel;
  row_g_data_qual_usrc;
  row_r3_b_after_tally_ssrc;
  row_r3_b_after_tally_len;
  row_r3_b_after_tally_arith;
  row_r3_b_after_tally_flen;
  row_r3_b_after_tally_cmp;
  row_r3_d_after_tally_ssrc;
  row_r3_d_after_tally_len;
  row_r4_b_irepl_target;
  row_r4_b_irepl_search;
  row_r4_b_irepl_repl;
  row_r4_b_tally_search;
  row_r4_b_tally_target;
  row_r4_d_irepl_target;
  row_r5_b_list_all;
  row_r5_d_list_all;
  row_r5_b_list_plain;
  row_r5_d_list_plain;
  row_r5_binary_wide;
  row_r5_data_wide;
  row_r5_display_wide;
  row_r5_unsigned_negative;
  row_g_nopic_int_bare_len;
  row_g_nopic_int_bare_sdel;
  row_g_nopic_int_bare_ssrc;
  row_g_nopic_int_bare_udel;
  row_g_nopic_int_bare_usrc;
  row_g_nopic_int_qual_sdel;
  row_g_nopic_int_qual_ssrc;
  row_g_nopic_int_qual_udel;
  row_g_nopic_int_qual_usrc;
  row_g_pic9_int_bare_len;
  row_g_pic9_int_bare_sdel;
  row_g_pic9_int_bare_ssrc;
  row_g_pic9_int_bare_udel;
  row_g_pic9_int_bare_usrc;
  row_g_pic9_int_qual_sdel;
  row_g_pic9_int_qual_ssrc;
  row_g_pic9_int_qual_udel;
  row_g_pic9_int_qual_usrc;
  row_g_pic9_noval_bare_len;
  row_g_pic9_noval_bare_sdel;
  row_g_pic9_noval_bare_ssrc;
  row_g_pic9_noval_bare_udel;
  row_g_pic9_noval_bare_usrc;
  row_g_pic9_noval_qual_sdel;
  row_g_pic9_noval_qual_ssrc;
  row_g_pic9_noval_qual_udel;
  row_g_pic9_noval_qual_usrc;
  row_g_pic9_text_bare_len;
  row_g_pic9_text_bare_sdel;
  row_g_pic9_text_bare_ssrc;
  row_g_pic9_text_bare_udel;
  row_g_pic9_text_bare_usrc;
  row_g_pic9_text_qual_sdel;
  row_g_pic9_text_qual_ssrc;
  row_g_pic9_text_qual_udel;
  row_g_pic9_text_qual_usrc;
  row_g_pics9_bare_len;
  row_g_pics9_bare_sdel;
  row_g_pics9_bare_ssrc;
  row_g_pics9_bare_udel;
  row_g_pics9_bare_usrc;
  row_g_pics9_qual_sdel;
  row_g_pics9_qual_ssrc;
  row_g_pics9_qual_udel;
  row_g_pics9_qual_usrc;
  row_g_picx_bare_len;
  row_g_picx_bare_sdel;
  row_g_picx_bare_ssrc;
  row_g_picx_bare_udel;
  row_g_picx_bare_usrc;
  row_g_picx_qual_sdel;
  row_g_picx_qual_ssrc;
  row_g_picx_qual_udel;
  row_g_picx_qual_usrc;
  row_m_nopic_int_sdel;
  row_m_nopic_int_ssrc;
  row_m_nopic_int_udel;
  row_m_nopic_int_usrc;
  row_m_pic9_int_sdel;
  row_m_pic9_int_ssrc;
  row_m_pic9_int_udel;
  row_m_pic9_int_usrc;
  row_m_pic9_noval_sdel;
  row_m_pic9_noval_ssrc;
  row_m_pic9_noval_udel;
  row_m_pic9_noval_usrc;
  row_m_pic9_text_sdel;
  row_m_pic9_text_ssrc;
  row_m_pic9_text_udel;
  row_m_pic9_text_usrc;
  row_m_pics9_sdel;
  row_m_pics9_ssrc;
  row_m_pics9_udel;
  row_m_pics9_usrc;
  row_m_picx_sdel;
  row_m_picx_ssrc;
  row_m_picx_udel;
  row_m_picx_usrc;
  row_nm_88_int;
  row_nm_88_picx;
  row_nm_int;
  row_nm_redalias;
  row_nm_zero;
  row_s_grpsub9_partial_bare_len;
  row_s_grpsub9_partial_bare_sdel;
  row_s_grpsub9_partial_bare_ssrc;
  row_s_grpsub9_partial_bare_udel;
  row_s_grpsub9_partial_bare_usrc;
  row_s_grpsub9_partial_qual_sdel;
  row_s_grpsub9_partial_qual_ssrc;
  row_s_grpsub9_partial_qual_udel;
  row_s_grpsub9_partial_qual_usrc;
  row_s_grpsub9_whole_bare_len;
  row_s_grpsub9_whole_bare_sdel;
  row_s_grpsub9_whole_bare_ssrc;
  row_s_grpsub9_whole_bare_udel;
  row_s_grpsub9_whole_bare_usrc;
  row_s_grpsub9_whole_qual_sdel;
  row_s_grpsub9_whole_qual_ssrc;
  row_s_grpsub9_whole_qual_udel;
  row_s_grpsub9_whole_qual_usrc;
  row_s_grpsubX_partial_bare_len;
  row_s_grpsubX_partial_bare_sdel;
  row_s_grpsubX_partial_bare_ssrc;
  row_s_grpsubX_partial_bare_udel;
  row_s_grpsubX_partial_bare_usrc;
  row_s_grpsubX_partial_qual_sdel;
  row_s_grpsubX_partial_qual_ssrc;
  row_s_grpsubX_partial_qual_udel;
  row_s_grpsubX_partial_qual_usrc;
  row_s_grpsubX_whole_bare_len;
  row_s_grpsubX_whole_bare_sdel;
  row_s_grpsubX_whole_bare_ssrc;
  row_s_grpsubX_whole_bare_udel;
  row_s_grpsubX_whole_bare_usrc;
  row_s_grpsubX_whole_qual_sdel;
  row_s_grpsubX_whole_qual_ssrc;
  row_s_grpsubX_whole_qual_udel;
  row_s_grpsubX_whole_qual_usrc;
  row_t_call_sha_ssrc;
  row_t_corresponding_ssrc;
  row_t_flat_elem_sdel;
  row_t_flat_elem_ssrc;
  row_t_flat_elem_udel;
  row_t_flat_elem_usrc;
  row_t_flat_name_len;
  row_t_flat_name_ssrc;
  row_t_grp_elem_ssrc;
  row_t_grp_name_len;
  row_t_grp_qual_sdel;
  row_t_grp_qual_ssrc;
  row_t_grp_qual_usrc;
  row_t_set_compute_ssrc;
  row_t_set_move_len;
  row_t_set_move_ssrc;
  row_t_set_ssrc;
  row_t_varying_from_ssrc;
  row_w_it_bare_len;
  row_w_it_bare_sdel;
  row_w_it_bare_ssrc;
  row_w_it_bare_udel;
  row_w_it_bare_usrc;
  row_w_it_q1_ssrc;
  row_w_it_q1_usrc;
  row_w_it_q2_ssrc;
  row_w_it_q2_usrc;
  row_w_ti_bare_len;
  row_w_ti_bare_sdel;
  row_w_ti_bare_ssrc;
  row_w_ti_bare_udel;
  row_w_ti_bare_usrc;
  row_w_ti_q1_ssrc;
  row_w_ti_q1_usrc;
  row_w_ti_q2_ssrc;
  row_w_ti_q2_usrc;
  row_d7_f1_move_ssrc;
  row_d7_f1_move_udelim;
  row_d7_f1_move_usrc;
  row_d7_f1_compute_ssrc;
  row_d7_f1_set_ssrc;
  row_d7_f1_chain_ssrc;
  row_d7_f1_thru_ssrc;
  row_d7_f1_qualified_set_ssrc;
  row_d7_f2_comment_illegal;
  row_d7_f2_comment_legal;
  row_d7_f2_comment_misloc;
  row_d7_f2_88_alldigit;
  row_d7_f4_88_string;
  row_d7_f4_88_length;
  row_d7_f4_88_picx_length;
  row_d7_f4_88_real_group;
  row_d7_r4_alias_string;
  row_d7_r4_alias_unstring;
  row_d7_r4_alias_length;
  row_d7_r4_alias_delimiter;
  row_d7_r4_api_alias;
  row_d7_r4_api_table;
  row_d7_r4_api_alpha_table;
  row_d7_r4_census_function;
  row_d7_r4_census_call;
  row_d7_r4_census_search;
  row_d7_r4_override_function_default_ss;
  row_d7_r4_override_function_default_len;
  row_d7_r4_override_function_budget0_ss;
  row_d7_r4_override_function_budget0_len;
  row_d7_r4_set_qualified_bytes;
  row_r8_alias_write_never;
  row_r8_alias_write_thru;
  row_r8_corr88_both;
  row_r8_corr88_dst;
  row_r8_corr88_src;
  row_r8_group_store_group;
  row_r8_search_case;
  row_r8_search_case_delimiter;
  row_r8_search_case_return;
  row_r8_search_case_unstring;
  row_r8_search_corresponding;
  row_r8_search_end_one;
  row_r8_search_end_scalar;
  row_r8_search_end_zero;
  row_r8_search_zero_return;
  row_r8_table_9_42;
  row_r8_table_9_TRUE;
  row_r8_table_X_ABC;
  row_r8_varying_by;
  row_r8_varying_case;
  row_r8_varying_from;
]

(** Round-7 D7 datum rows: the same matrix contract for programs
    with a LINKAGE SECTION (map keys, MATCHING subjects, LINKAGE
    leaves). The runner mirrors [check_row] with the cell's datum;
    the invariant below covers both lists. *)
let prog_link ~ws ~linkage ~stmts =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. M37P.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
%s%s       PROCEDURE DIVISION.
       MAIN-LOGIC.
%s       END CONTRACT M37P.
|}
    ws linkage stmts

type drow = {
  dname : string;
  dws : string;
  dlinkage : string;
  dstmts : string;
  ddatum : string;
  dbase : base_pinned;
  dhead : head_expect;
}

(* F1 map-key copy through STRING: both sides the base bytes.
   base: BaseValue bytestring #412c425859 + 19 dashes. *)
let drow_d7_f1_mapkey_ssrc =
  { dname = "d7-f1-mapkey-ssrc";
    dws =
      "       01 K PIC 9(3).\n       01 V PIC 9(3).\n       01 N PIC 9(3) VALUE 42.\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = d7_linkage_script_map;
    dstmts =
      "           PERFORM VARYING K, V IN M\n               MOVE K TO N\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    ddatum = datum_map_key;
    dbase = BaseValue "bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d";
    dhead = Value "(con bytestring #412c4258592d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* F5 LINKAGE leaf cache through STRING: base faults on the
   bytestring path, HEAD gives the decided digits.
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let drow_d7_f5_linkage_string =
  { dname = "d7-f5-linkage-string";
    dws =
      "       01 UNUSED PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = d7_linkage_script_input_n;
    dstmts =
      "           CALL \"sum-output-value-at-script\" USING INPUT-N \"\" \"\" RETURNING UNUSED.\n           IF UNUSED < 0 REJECT END-IF.\n           STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    ddatum = datum_input_n_42;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* MATCHING binds the WS numeric to the datum integer: base faults,
   HEAD gives digits.
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let drow_d7_r4_census_match =
  { dname = "d7-r4-census-match";
    dws =
      "       01 K PIC 9(3).\n       01 V PIC 9(3).\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = d7_linkage_script_match;
    dstmts =
      "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N)\n                   STRING N DELIMITED BY SIZE INTO OUT END-STRING\n           END-EVALUATE.\n           GOBACK RETURNING OUT.";
    ddatum = datum_match_probed;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* LENGTH OF a map-key copy faults on the list at both sides.
   base: BaseFault Type mismatch: Expected list constant. *)
let drow_d7_r4_census_map_key_len =
  { dname = "d7-r4-census-map-key-len";
    dws =
      "       01 K PIC 9(3).\n       01 V PIC 9(3).\n       01 N PIC 9(3).\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = d7_linkage_script_map;
    dstmts =
      "           PERFORM VARYING K, V IN M\n               MOVE K TO N\n           END-PERFORM.\n           COMPUTE L = LENGTH OF N.\n           GOBACK RETURNING L.";
    ddatum = datum_map_key;
    dbase = BaseFault "Type mismatch: Expected list constant";
    dhead = EvalFault "Type mismatch: Expected list constant" }

(* An uncached LINKAGE read moved to WS holds Data: both sides
   fault identically (no caching, no lane change).
   base: BaseFault Type mismatch: Expected bytestring constant. *)
let drow_d7_r4_override_linkage_move_ss =
  { dname = "d7-r4-override-linkage-move-ss";
    dws =
      "       01 N PIC 9(3).\n       01 J PIC 9.\n       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage =
      "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 INPUT-N PIC 9(3).\n";
    dstmts =
      "           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n               MOVE INPUT-N TO N\n           END-PERFORM.\n           STRING N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.";
    ddatum = datum_input_n_42;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = EvalFault "Type mismatch: Expected bytestring constant" }

(* Round-8 D5 r5 reviewer input link-93-bytes-arith.cabol.
   base: BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)". *)
let drow_r8_link_93_bytes_arith =
  { dname = "r8-link-93-bytes-arith";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           COMPUTE L = INPUT-N + 1.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)";
    dhead = EvalFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)" }

(* Round-8 D5 r5 reviewer input link-93-bytes-compare.cabol.
   base: BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)". *)
let drow_r8_link_93_bytes_compare =
  { dname = "r8-link-93-bytes-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)";
    dhead = EvalFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)" }

(* Round-8 D5 r5 reviewer input link-93-bytes-length.cabol.
   base: BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N". *)
let drow_r8_link_93_bytes_length =
  { dname = "r8-link-93-bytes-length";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           COMPUTE L = LENGTH OF INPUT-N.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
    dhead = Value "(con integer 3)" }

(* Round-8 D5 r5 reviewer input link-93-bytes-return.cabol.
   base: BaseValue "data (B #412c42)". *)
let drow_r8_link_93_bytes_return =
  { dname = "r8-link-93-bytes-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseValue "data (B #412c42)";
    dhead = Value "(con data (B #412c42))" }

(* Round-8 D5 r5 reviewer input link-93-int-arith.cabol.
   base: BaseValue "integer 43". *)
let drow_r8_link_93_int_arith =
  { dname = "r8-link-93-int-arith";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           COMPUTE L = INPUT-N + 1.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "integer 43";
    dhead = Value "(con integer 43)" }

(* Round-8 D5 r5 reviewer input link-93-int-compare.cabol.
   base: BaseValue "integer 1". *)
let drow_r8_link_93_int_compare =
  { dname = "r8-link-93-int-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "integer 1";
    dhead = Value "(con integer 1)" }

(* Round-8 D5 r5 reviewer input link-93-int-length.cabol.
   base: BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N". *)
let drow_r8_link_93_int_length =
  { dname = "r8-link-93-int-length";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           COMPUTE L = LENGTH OF INPUT-N.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_42;
    dbase = BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
    dhead = Value "(con integer 3)" }

(* Round-8 D5 r5 reviewer input link-93-int-return.cabol.
   base: BaseValue "data (I 42)". *)
let drow_r8_link_93_int_return =
  { dname = "r8-link-93-int-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "data (I 42)";
    dhead = Value "(con data (I 42))" }

(* Round-8 D5 r5 reviewer input link-93-int-string.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let drow_r8_link_93_int_string =
  { dname = "r8-link-93-int-string";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    ddatum = datum_input_n_42;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = Value "(con bytestring #3034322d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d2d)" }

(* Round-8 D5 r5 reviewer input link-93-list-arith.cabol.
   base: BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)". *)
let drow_r8_link_93_list_arith =
  { dname = "r8-link-93-list-arith";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           COMPUTE L = INPUT-N + 1.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_list;
    dbase = BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)";
    dhead = EvalFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)" }

(* Round-8 D5 r5 reviewer input link-93-list-compare.cabol.
   base: BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)". *)
let drow_r8_link_93_list_compare =
  { dname = "r8-link-93-list-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_list;
    dbase = BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)";
    dhead = EvalFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)" }

(* Round-8 D5 r5 reviewer input link-93-list-length.cabol.
   base: BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N". *)
let drow_r8_link_93_list_length =
  { dname = "r8-link-93-list-length";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           COMPUTE L = LENGTH OF INPUT-N.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_list;
    dbase = BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
    dhead = Value "(con integer 3)" }

(* Round-8 D5 r5 reviewer input link-93-list-return.cabol.
   base: BaseValue "data (List [I 1, I 2])". *)
let drow_r8_link_93_list_return =
  { dname = "r8-link-93-list-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_0;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_list;
    dbase = BaseValue "data (List [I 1, I 2])";
    dhead = Value "(con data (List [I 1, I 2]))" }

(* Round-8 D5 r5 reviewer input link-S93-bytes-arith.cabol.
   base: BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)". *)
let drow_r8_link_S93_bytes_arith =
  { dname = "r8-link-S93-bytes-arith";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           COMPUTE L = INPUT-N + 1.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)";
    dhead = EvalFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)" }

(* Round-8 D5 r5 reviewer input link-S93-bytes-compare.cabol.
   base: BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)". *)
let drow_r8_link_S93_bytes_compare =
  { dname = "r8-link-S93-bytes-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)";
    dhead = EvalFault "Type mismatch: unIData((B #412c42)) failed: expected I (integer), got major type 2 (bytestring)" }

(* Round-8 D5 r5 reviewer input link-S93-bytes-length.cabol.
   base: BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N". *)
let drow_r8_link_S93_bytes_length =
  { dname = "r8-link-S93-bytes-length";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           COMPUTE L = LENGTH OF INPUT-N.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
    dhead = Value "(con integer 3)" }

(* Round-8 D5 r5 reviewer input link-S93-bytes-return.cabol.
   base: BaseValue "data (B #412c42)". *)
let drow_r8_link_S93_bytes_return =
  { dname = "r8-link-S93-bytes-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseValue "data (B #412c42)";
    dhead = Value "(con data (B #412c42))" }

(* Round-8 D5 r5 reviewer input link-S93-int-arith.cabol.
   base: BaseValue "integer 43". *)
let drow_r8_link_S93_int_arith =
  { dname = "r8-link-S93-int-arith";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           COMPUTE L = INPUT-N + 1.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "integer 43";
    dhead = Value "(con integer 43)" }

(* Round-8 D5 r5 reviewer input link-S93-int-compare.cabol.
   base: BaseValue "integer 1". *)
let drow_r8_link_S93_int_compare =
  { dname = "r8-link-S93-int-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "integer 1";
    dhead = Value "(con integer 1)" }

(* Round-8 D5 r5 reviewer input link-S93-int-length.cabol.
   base: BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N". *)
let drow_r8_link_S93_int_length =
  { dname = "r8-link-S93-int-length";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           COMPUTE L = LENGTH OF INPUT-N.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_42;
    dbase = BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
    dhead = Value "(con integer 3)" }

(* Round-8 D5 r5 reviewer input link-S93-int-return.cabol.
   base: BaseValue "data (I 42)". *)
let drow_r8_link_S93_int_return =
  { dname = "r8-link-S93-int-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "data (I 42)";
    dhead = Value "(con data (I 42))" }

(* Round-8 D5 r5 reviewer input link-S93-int-string.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant".
   Round 11 (controller decision B3): a LINKAGE PIC S9 STRING source
   is CBL-69, bare and qualified — the round-8 digits ACCEPT was the
   R6 blocker-3 defect. *)
let drow_r8_link_S93_int_string =
  { dname = "r8-link-S93-int-string";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    ddatum = datum_input_n_42;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead =
      Cbl
        ( "CBL-69", 22, 11,
          "STRING source INPUT-N is signed (PIC S9(3)); use an unsigned \
           PIC 9 or alphanumeric item." ) }

(* Round-8 D5 r5 reviewer input link-S93-list-arith.cabol.
   base: BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)". *)
let drow_r8_link_S93_list_arith =
  { dname = "r8-link-S93-list-arith";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           COMPUTE L = INPUT-N + 1.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_list;
    dbase = BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)";
    dhead = EvalFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)" }

(* Round-8 D5 r5 reviewer input link-S93-list-compare.cabol.
   base: BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)". *)
let drow_r8_link_S93_list_compare =
  { dname = "r8-link-S93-list-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_list;
    dbase = BaseFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)";
    dhead = EvalFault "Type mismatch: unIData((List [I 1, I 2])) failed: expected I (integer), got major type 4 (array)" }

(* Round-8 D5 r5 reviewer input link-S93-list-length.cabol.
   base: BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N". *)
let drow_r8_link_S93_list_length =
  { dname = "r8-link-S93-list-length";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           COMPUTE L = LENGTH OF INPUT-N.\n           GOBACK RETURNING L.\n";
    ddatum = datum_input_n_list;
    dbase = BaseError "error: [BE-CPS-WF] Free variable in CPS (compiler bug): INPUT-N";
    dhead = Value "(con integer 3)" }

(* Round-8 D5 r5 reviewer input link-S93-list-return.cabol.
   base: BaseValue "data (List [I 1, I 2])". *)
let drow_r8_link_S93_list_return =
  { dname = "r8-link-S93-list-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_1;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_list;
    dbase = BaseValue "data (List [I 1, I 2])";
    dhead = Value "(con data (List [I 1, I 2]))" }

(* Round-8 D5 r5 reviewer input link-X3-bytes-compare.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let drow_r8_link_X3_bytes_compare =
  { dname = "r8-link-X3-bytes-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    (* Lane 36 round 4: the linkage X(3) read is proven `Bytes, so
       CBL-67 refuses the comparison with the KInt literal (a base
       fault becomes a decided refusal; the linkage-kind answer is
       lane-37-r6-sensitive, see the round-4 report). *)
    dhead =
      Cbl
        ( "CBL-67",
          22,
          14,
          "cannot compare INPUT-N (alphanumeric) with numeric literal \
           42\nhint: compare \
           two numerics or two alphanumerics" ) }

(* Round-8 D5 r5 reviewer input link-X3-bytes-return.cabol.
   base: BaseValue "data (B #412c42)". *)
let drow_r8_link_X3_bytes_return =
  { dname = "r8-link-X3-bytes-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseValue "data (B #412c42)";
    dhead = Value "(con data (B #412c42))" }

(* Round-8 D5 r5 reviewer input link-X3-bytes-string.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let drow_r8_link_X3_bytes_string =
  { dname = "r8-link-X3-bytes-string";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    ddatum = datum_input_n_bytes;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = EvalFault "Type mismatch: Expected bytestring constant" }

(* Round-8 D5 r5 reviewer input link-X3-int-compare.cabol.
   base: BaseFault "Type mismatch: unBData((I 42)) failed: expected B (bytestring), got major type 0 (integer)". *)
let drow_r8_link_X3_int_compare =
  { dname = "r8-link-X3-int-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_42;
    dbase = BaseFault "Type mismatch: unBData((I 42)) failed: expected B (bytestring), got major type 0 (integer)";
    (* Lane 36 round 4: same proven-`Bytes linkage read vs KInt
       literal CBL-67 as r8-link-X3-bytes-compare (decided refusal;
       lane-37-r6-sensitive). *)
    dhead =
      Cbl
        ( "CBL-67",
          22,
          14,
          "cannot compare INPUT-N (alphanumeric) with numeric literal \
           42\nhint: compare \
           two numerics or two alphanumerics" ) }

(* Round-8 D5 r5 reviewer input link-X3-int-return.cabol.
   base: BaseValue "data (I 42)". *)
let drow_r8_link_X3_int_return =
  { dname = "r8-link-X3-int-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_42;
    dbase = BaseValue "data (I 42)";
    dhead = Value "(con data (I 42))" }

(* Round-8 D5 r5 reviewer input link-X3-int-string.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let drow_r8_link_X3_int_string =
  { dname = "r8-link-X3-int-string";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    ddatum = datum_input_n_42;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = EvalFault "Type mismatch: Expected bytestring constant" }

(* Round-8 D5 r5 reviewer input link-X3-list-compare.cabol.
   base: BaseFault "Type mismatch: unBData((List [I 1, I 2])) failed: expected B (bytestring), got major type 4 (array)". *)
let drow_r8_link_X3_list_compare =
  { dname = "r8-link-X3-list-compare";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           IF INPUT-N = 42 GOBACK RETURNING 1 ELSE GOBACK RETURNING 0 END-IF.\n";
    ddatum = datum_input_n_list;
    dbase = BaseFault "Type mismatch: unBData((List [I 1, I 2])) failed: expected B (bytestring), got major type 4 (array)";
    (* Lane 36 round 4: same proven-`Bytes linkage read vs KInt
       literal CBL-67 as r8-link-X3-bytes-compare (decided refusal;
       lane-37-r6-sensitive). *)
    dhead =
      Cbl
        ( "CBL-67",
          22,
          14,
          "cannot compare INPUT-N (alphanumeric) with numeric literal \
           42\nhint: compare \
           two numerics or two alphanumerics" ) }

(* Round-8 D5 r5 reviewer input link-X3-list-return.cabol.
   base: BaseValue "data (List [I 1, I 2])". *)
let drow_r8_link_X3_list_return =
  { dname = "r8-link-X3-list-return";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           GOBACK RETURNING INPUT-N.\n";
    ddatum = datum_input_n_list;
    dbase = BaseValue "data (List [I 1, I 2])";
    dhead = Value "(con data (List [I 1, I 2]))" }

(* Round-8 D5 r5 reviewer input link-X3-list-string.cabol.
   base: BaseFault "Type mismatch: Expected bytestring constant". *)
let drow_r8_link_X3_list_string =
  { dname = "r8-link-X3-list-string";
    dws =
      "       01 L PIC 9(3).\n       01 OUT PIC X(24) VALUE \"------------------------\".\n";
    dlinkage = r8_linkage_2;
    dstmts =
      "           STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.\n           GOBACK RETURNING OUT.\n";
    ddatum = datum_input_n_list;
    dbase = BaseFault "Type mismatch: Expected bytestring constant";
    dhead = EvalFault "Type mismatch: Expected bytestring constant" }

(* Round-8 D5 r5 reviewer input match-scalar-return.cabol.
   base: BaseValue "integer 42". *)
let drow_r8_match_scalar_return =
  { dname = "r8-match-scalar-return";
    dws =
      "       01 N PIC 9(3).\n";
    dlinkage = r8_linkage_3;
    dstmts =
      "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N) GOBACK RETURNING N\n           END-EVALUATE.\n";
    ddatum = datum_match_probed;
    dbase = BaseValue "integer 42";
    dhead = Value "(con integer 42)" }

(* Round-8 D5 r5 reviewer input matching-table.cabol.
   base: BaseValue "integer 42". *)
let drow_r8_matching_table =
  { dname = "r8-matching-table";
    dws =
      "       01 N PIC 9(3) OCCURS 2 TIMES.\n";
    dlinkage = r8_linkage_3;
    dstmts =
      "           EVALUATE MATCHING M\n               WHEN CONSTR 0 (N) GOBACK RETURNING N\n           END-EVALUATE.\n";
    ddatum = datum_match_probed;
    dbase = BaseValue "integer 42";
    dhead = Value "(con integer 42)" }


let drows =
  [
    drow_d7_f1_mapkey_ssrc;
    drow_d7_f5_linkage_string;
    drow_d7_r4_census_match;
    drow_d7_r4_census_map_key_len;
    drow_d7_r4_override_linkage_move_ss;
  drow_r8_link_93_bytes_arith;
  drow_r8_link_93_bytes_compare;
  drow_r8_link_93_bytes_length;
  drow_r8_link_93_bytes_return;
  drow_r8_link_93_int_arith;
  drow_r8_link_93_int_compare;
  drow_r8_link_93_int_length;
  drow_r8_link_93_int_return;
  drow_r8_link_93_int_string;
  drow_r8_link_93_list_arith;
  drow_r8_link_93_list_compare;
  drow_r8_link_93_list_length;
  drow_r8_link_93_list_return;
  drow_r8_link_S93_bytes_arith;
  drow_r8_link_S93_bytes_compare;
  drow_r8_link_S93_bytes_length;
  drow_r8_link_S93_bytes_return;
  drow_r8_link_S93_int_arith;
  drow_r8_link_S93_int_compare;
  drow_r8_link_S93_int_length;
  drow_r8_link_S93_int_return;
  drow_r8_link_S93_int_string;
  drow_r8_link_S93_list_arith;
  drow_r8_link_S93_list_compare;
  drow_r8_link_S93_list_length;
  drow_r8_link_S93_list_return;
  drow_r8_link_X3_bytes_compare;
  drow_r8_link_X3_bytes_return;
  drow_r8_link_X3_bytes_string;
  drow_r8_link_X3_int_compare;
  drow_r8_link_X3_int_return;
  drow_r8_link_X3_int_string;
  drow_r8_link_X3_list_compare;
  drow_r8_link_X3_list_return;
  drow_r8_link_X3_list_string;
  drow_r8_match_scalar_return;
  drow_r8_matching_table;
  ]

let check_row row =
  let source = prog ~ws:row.ws ~stmts:row.stmts in
  List.iter
    (fun level ->
      match row.head with
      | Cbl (code, line, col, message) -> (
          match lower_string_rule_opt source with
          | Some (actual_code, actual_line, actual_col, actual_message)
            when actual_code = code && actual_line = line && actual_col = col
                 && actual_message = message -> ()
          | Some (actual_code, actual_line, actual_col, actual_message) ->
              assert_failure
                (Printf.sprintf "%s: expected [%s] %d:%d %s, got [%s] %d:%d %s" row.name
                   code line col message actual_code actual_line actual_col
                   actual_message)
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
            (status <> 0 && strip_uplc_pos out = needle))
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let check_drow drow =
  let source = prog_link ~ws:drow.dws ~linkage:drow.dlinkage ~stmts:drow.dstmts in
  List.iter
    (fun level ->
      match drow.dhead with
      | Cbl (code, line, col, message) -> (
          match lower_string_rule_opt source with
          | Some (actual_code, actual_line, actual_col, actual_message)
            when actual_code = code && actual_line = line && actual_col = col
                 && actual_message = message -> ()
          | Some (actual_code, actual_line, actual_col, actual_message) ->
              assert_failure
                (Printf.sprintf "%s: expected [%s] %d:%d %s, got [%s] %d:%d %s"
                   drow.dname code line col message actual_code actual_line
                   actual_col actual_message)
          | None ->
              assert_failure
                (Printf.sprintf "%s: expected [%s] refusal, lowered cleanly"
                   drow.dname code))
      | Value expect ->
          let uplc = compile_source ~label:drow.dname ~source level in
          let status, out = eval_uplc uplc drow.ddatum in
          assert_bool
            (Printf.sprintf "%s: expected value %s (status 0), got status %d out %s"
               drow.dname expect status
               (String.sub out 0 (min 300 (String.length out))))
            (status = 0 && count_sub expect out > 0)
      | EvalFault needle ->
          let uplc = compile_source ~label:drow.dname ~source level in
          let status, out = eval_uplc uplc drow.ddatum in
          assert_bool
            (Printf.sprintf "%s: expected pluc eval fault %s, got status %d out %s"
               drow.dname needle status
               (String.sub out 0 (min 300 (String.length out))))
            (status <> 0 && strip_uplc_pos out = needle))
    [ Cabol_common.Optimization_level.O1; Cabol_common.Optimization_level.O3 ]

let test_matrix_cells _ =
  require_pluc ();
  List.iter check_row rows;
  List.iter check_drow drows

(** Lane 45 G2 (dropped-VALUE repair): these rows declare
    `01 N PIC 9(3) USAGE BINARY VALUE 42` (bare) or the same `05 N`
    under `01 GRP` (qualified). Their base success pinned the
    dropped-VALUE defect D2 repairs: with the VALUE dropped N bound
    empty bytes, so an empty delimiter transferred nothing, an empty
    source contributed nothing, and an empty UNSTRING delimiter
    matched nothing. With the VALUE honored N holds the integer 42,
    so the byte-context rules judge it as one (CBL-70 for
    delimiters; lane 45 R1 refuses BINARY/DATA integer STRING
    sources with CBL-79 instead of contributing S1 digits) — the
    base success is superseded by the repair, not preserved. *)
let lane45_dropped_value_repairs =
  [ "g-binary-bare-sdel"; "g-binary-bare-ssrc"; "g-binary-bare-udel";
    "g-binary-qual-sdel"; "g-binary-qual-ssrc"; "g-binary-qual-udel" ]

(** Lane 45 R5 (oversize-VALUE repair): these rows declare a numeric
    item with an integer VALUE that does not fit the PIC. Their base
    success pinned the unchecked-VALUE defect R5 repairs: BASE binds
    the oversized VALUE, while HEAD refuses it located with CBL-80
    (the fit rule #151 enforces for byte widths). *)
let lane45_oversize_value_rows =
  [ "r5-binary-wide"; "r5-data-wide"; "r5-display-wide";
    "r5-unsigned-negative" ]

(** Lane 69 r3 (user decision 2026-11-11, case-sensitive names):
    these rows step with a case-only VARYING name (`VARYING k`
    beside the WS `01 K` alias) or declare a case-only VARYING
    counter beside a same-spelled-differently-cased WS item. BASE
    compiles them (the old case-insensitive binder match); HEAD
    refuses a located CBL-84 at the VARYING operand. Requested
    behaviour change, not a weakened assertion. *)
let lane69_case_only_varying_rows =
  [ "r8-search-case"; "r8-search-case-delimiter"; "r8-search-case-return";
    "r8-search-case-unstring"; "r8-varying-case" ]

(** Round-6 invariant over the pinned pairs: HEAD never changes a
    successful base result, except programs that declare a numeric
    item with a non-numeric VALUE (base success -> CBL-76, user
    decision 2026-10-27) and, since round 9, the intended
    single-binding lane-29 rules (base success -> CBL-62 for an
    unsubscripted table element read/write, or a G1-G4
    representation value change; user decision 2026-10-27). Since
    lane 45 G2, the dropped-VALUE repairs above (base success ->
    CBL-70, or base success -> S1 digits). Since lane 69 r3, the
    case-only VARYING rows above (base success -> CBL-84 at the
    VARYING operand; user decision 2026-11-11). A
    BaseFault cell pins its exact HEAD outcome: decided digits, a
    decided CBL code with file line:col, or the identical base
    fault message (enforced below for EvalFault; check_row pins
    every cell exactly). *)
let test_matrix_invariant _ =
  List.iter
    (fun row ->
      match row.base, row.head with
      (* Lane 45 G2/R1: the dropped-VALUE repairs above supersede
         their base success (CBL-70 for delimiters, CBL-79 for
         BINARY/DATA integer sources, S1 digits for DISPLAY
         sources). *)
      | BaseValue _, Cbl ("CBL-70", _, _, _)
        when List.mem row.name lane45_dropped_value_repairs -> ()
      | BaseValue _, Cbl ("CBL-79", _, _, _)
        when List.mem row.name lane45_dropped_value_repairs -> ()
      | BaseValue _, Value _
        when List.mem row.name lane45_dropped_value_repairs -> ()
      (* Lane 45 R5: the oversize-VALUE repairs above supersede
         their base success (CBL-80 declaration refusal). *)
      | BaseValue _, Cbl ("CBL-80", _, _, _)
        when List.mem row.name lane45_oversize_value_rows -> ()
      | BaseValue v, Value h ->
          assert_equal ~msg:(row.name ^ ": base success forces identical HEAD")
            ("(con " ^ v ^ ")") h
      | BaseValue _, Cbl ("CBL-76", _, _, _) -> ()
      | BaseValue _, Cbl ("CBL-62", _, _, _) -> ()
      (* Lane 39 (user decision 2026-10-30): an ambiguous data name —
         bare or qualified-still-ambiguous — is refused with CBL-77
         instead of resolving, exactly like the decided codes above. *)
      | BaseValue _, Cbl ("CBL-77", _, _, _) -> ()
      (* Lane 69 r3 (user decision 2026-11-11): a case-only VARYING
         name is refused with CBL-84 at the VARYING operand. *)
      | BaseValue _, Cbl ("CBL-84", _, _, _)
        when List.mem row.name lane69_case_only_varying_rows -> ()
      | BaseValue v, head ->
          assert_failure
            (Printf.sprintf "%s: base returned %s but HEAD is %s"
               row.name v
               (match head with
                | Value h -> "Value " ^ h
                | Cbl (c, l, col, m) -> Printf.sprintf "Cbl %s %d:%d %s" c l col m
                | EvalFault f -> "EvalFault " ^ f))
      | BaseFault m, EvalFault h ->
          if String.length m >= 2 && String.sub m 0 2 = "C:" then ()
          else assert_equal ~msg:(row.name ^ ": preserved fault must match base") m h
      | BaseFault _, (Value _ | Cbl _) -> ()
      | BaseError _, _ -> ())
    rows

(** Same contract for the datum rows. *)
let test_dmatrix_invariant _ =
  List.iter
    (fun drow ->
      match drow.dbase, drow.dhead with
      | BaseValue v, Value h ->
          assert_equal ~msg:(drow.dname ^ ": base success forces identical HEAD")
            ("(con " ^ v ^ ")") h
      | BaseValue _, Cbl ("CBL-76", _, _, _) -> ()
      | BaseValue v, head ->
          assert_failure
            (Printf.sprintf "%s: base returned %s but HEAD is %s"
               drow.dname v
               (match head with
                | Value h -> "Value " ^ h
                | Cbl (c, l, col, m) -> Printf.sprintf "Cbl %s %d:%d %s" c l col m
                | EvalFault f -> "EvalFault " ^ f))
      | BaseFault m, EvalFault h ->
          if String.length m >= 2 && String.sub m 0 2 = "C:" then ()
          else assert_equal ~msg:(drow.dname ^ ": preserved fault must match base") m h
      | BaseFault _, (Value _ | Cbl _) -> ()
      | BaseError _, _ -> ())
    drows

let suite = "lane37_string_digits_parity" >::: [ "matrix-cells" >:: test_matrix_cells; "matrix-invariant" >:: test_matrix_invariant; "dmatrix-invariant" >:: test_dmatrix_invariant ]

let () = run_test_tt_main suite
