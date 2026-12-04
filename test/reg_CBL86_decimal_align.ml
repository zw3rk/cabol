(** Lane 86 r29 (ADDENDUM 17(1), user decision 2026-11-24/25): COBOL
    decimal alignment for V (and `.`-edited) fields in every arithmetic
    verb (ADD, SUBTRACT, COMPUTE), MOVE, comparisons, and VALUE
    clauses. Literals and operands align on the decimal point;
    truncation (or ROUNDED half-away) at the receiver's scale; ON SIZE
    ERROR decides on the aligned value (receiver unchanged on
    overflow); unsigned receivers take abs on store (COBOL MOVE
    rules); P positions are implied zeros.

    Each cell compiles in-process at O3 (default) and O1 and evaluates
    the UPLC with the exact nix [pluc] binary, asserting the exact
    program value. Oracle convention: stored integers are scaled by
    the receiver scale (a 9V9 field holding 3 means 0.3); each cell's
    comment shows the hand-computed COBOL value, cross-checked against
    the 128-probe oracle matrix (256/256 at default and -O1).

    Worked examples from the user decision: ADD 1 TO 9V9 gives 1.0
    (raw 10); ADD 0.5 gives 1.5 (raw 15); COMPUTE 1/3 gives 0.3 (raw
    3); COMPUTE ROUNDED 2/3 gives 0.7 (raw 7). The pre-17(1) behaviour
    (ADD 1 TO 9V9 giving raw 1, i.e. 0.1) is the incompatibility this
    suite pins as fixed. Integers are unchanged; Midnight refusal of
    scaled pictures and decimal literals (TARGET020) is pinned in
    test_validation.ml. *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let require_pluc () =
  if Sys.command (Printf.sprintf "test -x %s" (Filename.quote pluc_bin)) <> 0
  then
    failwith
      "reg_CBL86_decimal_align requires the exact pluc binary; install the \
       nix dev shell (direnv exec) and retry"

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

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

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_c86d_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c86d_" ".out" in
      let stderr_path = Filename.temp_file "reg_c86d_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "%s --timeout 60 %s --arg %s > %s 2> %s"
                 (Filename.quote pluc_bin)
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path)
                 (Filename.quote stderr_path))
          in
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

(* Spending context with an empty datum (programs ignore their arg). *)
let spending_arg = "(con data (Constr 0 []))"

(** Full spending ScriptContext whose validity lower bound is
    [Finite lo] (lane 86 r34): CALL cells that read the context
    (tx-valid-from) need a nonzero bound to pin the receiver
    scale. Mirrors the review's spend123 context. *)
let context_lower finite_lo =
  Printf.sprintf
    "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, \
     Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I %d], \
     Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], \
     Map [], Map [], Constr 0 [B #00], Map [], List [], Constr 1 [], \
     I 0], Constr 0 [], Constr 1 [Constr 0 [B #00, I 0], Constr 0 \
     [Constr 0 [Constr 0 [I 42]]]]]))"
    finite_lo

let prog ws_division main_paragraphs =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. DEC86.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
     %s\n\
    \       PROCEDURE DIVISION.\n\
     %s\n\
    \       END CONTRACT DEC86.\n"
    ws_division main_paragraphs

(** Assert the evaluated value at O3 (default) and O1 with an explicit
    script-context argument (for CALL cells that read the context). *)
let check_value_arg ~label ~source ~arg ~expected =
  require_pluc ();
  List.iter
    (fun level ->
      let uplc = compile_source ~label ~source level in
      let status, out = eval_uplc uplc arg in
      assert_equal ~msg:(label ^ ": pluc exit") 0 status;
      let first =
        match String.split_on_char '\n' out with
        | h :: _ -> String.trim h
        | [] -> ""
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s (%s): value" label
             (Opt.to_string level))
        expected first)
    [ Opt.O3; Opt.O1 ]

(** Assert the evaluated value at O3 (default) and O1. *)
let check_value ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun level ->
      let uplc = compile_source ~label ~source level in
      let status, out = eval_uplc uplc spending_arg in
      assert_equal ~msg:(label ^ ": pluc exit") 0 status;
      let first =
        match String.split_on_char '\n' out with
        | h :: _ -> String.trim h
        | [] -> ""
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s (%s): value" label
             (Opt.to_string level))
        expected first)
    [ Opt.O3; Opt.O1 ]

let int_result s = Printf.sprintf "(program 1.1.0 (con integer %s))" s

(** Assert the program is refused in lowering with the located CBL-80
    carrying exactly [body] at ([line], [col]). Lane 86 r32 (review
    r30 B3): an integer/decimal VALUE whose integer digits exceed the
    picture's integer-digit slots refuses, even when the total digit
    count would fit. File-backed (temp .cabol + parse_file) so the
    CBL-80 VALUE-literal slice resolves exactly like the CLI; the
    refusal fires in the CPS transform, before optimisation, so one
    in-process lowering covers every route and the CLI probes pin
    default and -O1 separately. *)
let check_refused_cbl80 ~label ~source ~line ~col ~body =
  let path = Filename.temp_file "reg_c86d_refuse_" ".cabol" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let oc = open_out path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc source);
      (match Parse.parse_file path with
      | Error err ->
          assert_failure
            (Printf.sprintf "%s: parse error: %s" label
               (Parse.format_error err))
      | Ok program -> (
      match
        (try
           let _ = Transform.transform_program_with_locations program in
           None
         with Transform_error.Error
                (Transform_error.StringRule (loc, code, got)) ->
           Some (loc, code, got))
      with
      | None ->
          assert_failure
            (Printf.sprintf "%s: expected CBL-80 refusal, compiled" label)
      | Some (loc, code, got) ->
          (* Stored locs stay 0-based (D4); the CLI prints [col_start
             + 1], so [~col] pins the CLI-visible column. *)
          assert_equal ~msg:(label ^ ": code") "CBL-80" code;
          assert_equal ~msg:(label ^ ": line") line
            loc.Cabol_common.Ast.line_start;
          assert_equal ~msg:(label ^ ": col") col
            (loc.Cabol_common.Ast.col_start + 1);
          assert_equal ~msg:(label ^ ": body") body got)))

(* ------------------------------------------------------------------ *)
(* Cells                                                              *)
(* ------------------------------------------------------------------ *)

let ws_m = "       01 WS-M PIC 9V9 VALUE 0."
let ws_m99 = "       01 WS-M PIC 9V99 VALUE 0."
let ws_s99 = "       01 WS-S PIC S9V99 VALUE 0."

(* ADD 1 TO 9V9: 1.0, raw 10 (the headline incompatibility: raw 1). *)
let add_int_to_v _ =
  check_value ~label:"add-int-to-V"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           ADD 1 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "10")

(* ADD 1 then ADD 0.5: 1.0 + 0.5 = 1.5, raw 15. *)
let add_int_then_fraction _ =
  check_value ~label:"add-int-then-fraction"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           ADD 1 TO WS-M.\n\
         \           ADD 0.5 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "15")

(* Mixed scales: 2.10 + 1.05 = 3.15, raw 315. *)
let add_mixed_scales _ =
  check_value ~label:"add-mixed-scales"
    ~source:
      (prog
         "       01 WS-A PIC 9V99 VALUE 0.\n       01 WS-B PIC 9V99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A = 21 / 10.\n\
         \           COMPUTE WS-B = 21 / 20.\n\
         \           ADD WS-A TO WS-B.\n\
         \           GOBACK RETURNING WS-B.")
    ~expected:(int_result "315")

(* Negative into unsigned takes abs: -1.05 -> 1.05, raw 105. *)
let add_neg_abs_unsigned _ =
  check_value ~label:"add-neg-abs-unsigned"
    ~source:
      (prog
         "       01 WS-S PIC S9V99 VALUE 0.\n       01 WS-D PIC 9V99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-S = 0 - 21 / 20.\n\
         \           ADD WS-S TO WS-D.\n\
         \           GOBACK RETURNING WS-D.")
    ~expected:(int_result "105")

(* Integer fields are unchanged: ADD 12 TO 9(2) is raw 12. *)
let add_integer_unchanged _ =
  check_value ~label:"add-integer-unchanged"
    ~source:
      (prog "       01 WS-N PIC 9(2) VALUE 0."
         "       MAIN.\n\
         \           ADD 12 TO WS-N.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "12")

(* SUBTRACT 0.5 FROM 1.0: 0.5, raw 5. *)
let subtract_fraction _ =
  check_value ~label:"subtract-fraction"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 1."
         "       MAIN.\n\
         \           SUBTRACT 0.5 FROM WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "5")

(* 0 - 1.00 into unsigned 9V99 takes abs: raw 100. *)
let subtract_neg_abs_unsigned _ =
  check_value ~label:"subtract-neg-abs-unsigned"
    ~source:
      (prog ws_m99
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "100")

(* 0 - 1.00 into signed S99V99 stays negative: raw -100. *)
let subtract_signed_stays_neg _ =
  check_value ~label:"subtract-signed-stays-neg"
    ~source:
      (prog "       01 WS-M PIC S99V99 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "-100")

(* -10.0 overflows S9V9; ON SIZE ERROR MOVE 7 aligns to 7.0: raw 70. *)
let subtract_size_error_aligns _ =
  check_value ~label:"subtract-size-error-aligns"
    ~source:
      (prog "       01 WS-M PIC S9V9 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 10 FROM WS-M ON SIZE ERROR MOVE 7 TO WS-M END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "70")

(* COMPUTE 1/3 into 9V9 truncates: 0.3, raw 3. *)
let compute_trunc_third _ =
  check_value ~label:"compute-trunc-third"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           COMPUTE WS-M = 1 / 3.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "3")

(* COMPUTE ROUNDED 2/3 into 9V9: 0.7, raw 7. *)
let compute_rounded_third _ =
  check_value ~label:"compute-rounded-third"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 2 / 3.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "7")

(* COMPUTE 7/2 into 9V9 truncates: 3.5, raw 35. *)
let compute_half_trunc _ =
  check_value ~label:"compute-half-trunc"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           COMPUTE WS-M = 7 / 2.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "35")

(* COMPUTE 21/20 + 21/10 into 9V99: 3.15, raw 315. *)
let compute_mixed_sum _ =
  check_value ~label:"compute-mixed-sum"
    ~source:
      (prog ws_m99
         "       MAIN.\n\
         \           COMPUTE WS-M = 21 / 20 + 21 / 10.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "315")

(* MOVE 1.5 TO 9V9: 1.5, raw 15. *)
let move_decimal_literal _ =
  check_value ~label:"move-decimal-literal"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           MOVE 1.5 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "15")

(* MOVE 1.59 TO 9V9 truncates right: raw 15. *)
let move_literal_truncates _ =
  check_value ~label:"move-literal-truncates"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           MOVE 1.59 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "15")

(* MOVE 7 TO 9V9 aligns: 7.0, raw 70. *)
let move_int_aligns _ =
  check_value ~label:"move-int-aligns"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           MOVE 7 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "70")

(* 1.59 (9V99 VALUE) MOVEd to an integer truncates: raw 1. *)
let move_v_to_int_truncates _ =
  check_value ~label:"move-V-to-int-truncates"
    ~source:
      (prog
         "       01 WS-A PIC 9V99 VALUE 1.59.\n       01 WS-N PIC 9 VALUE 0."
         "       MAIN.\n\
         \           MOVE WS-A TO WS-N.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "1")

(* 10.00 overflows 9V99; ON SIZE ERROR MOVE 7 aligns to 7.00: raw 700. *)
let add_size_error_aligns _ =
  check_value ~label:"add-size-error-aligns"
    ~source:
      (prog ws_m99
         "       MAIN.\n\
         \           ADD 10 TO WS-M ON SIZE ERROR MOVE 7 TO WS-M END-ADD.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "700")

(* 9.9 + 1 overflows 9V9; the receiver is unchanged: raw 90. *)
let add_size_error_unchanged _ =
  check_value ~label:"add-size-error-unchanged"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           ADD 9 TO WS-M.\n\
         \           ADD 1 TO WS-M ON SIZE ERROR CONTINUE END-ADD.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "90")

(* COMPUTE 10/1 overflows 9V9; unchanged: raw 0. *)
let compute_size_error_unchanged _ =
  check_value ~label:"compute-size-error-unchanged"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           COMPUTE WS-M = 10 / 1 ON SIZE ERROR CONTINUE END-COMPUTE.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "0")

(* -1.00 into unsigned 9V99 is a size error: the ON body runs. *)
let sub_neg_unsigned_on_size_error _ =
  check_value ~label:"sub-neg-unsigned-on-size-error"
    ~source:
      (prog
         "       01 WS-M PIC 9V99 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-M ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* -1.00 into unsigned 9V99 overflows; the receiver is unchanged. *)
let sub_neg_unsigned_unchanged _ =
  check_value ~label:"sub-neg-unsigned-unchanged"
    ~source:
      (prog ws_m99
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-M ON SIZE ERROR CONTINUE END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "0")


(* VALUE 0.5 into 9V9 aligns at init: raw 5. *)
let value_decimal_aligns _ =
  check_value ~label:"value-decimal-aligns"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0.5."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "5")

(* VALUE 1.59 into 9V9 truncates right at init: raw 15. *)
let value_decimal_truncates _ =
  check_value ~label:"value-decimal-truncates"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 1.59."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "15")

(* VALUE 1 into 9V9 aligns at init: 1.0, raw 10. *)
let value_int_into_v _ =
  check_value ~label:"value-int-into-V"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 1."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "10")

(* VALUE 42 into 9(3) is unchanged: raw 42. *)
let value_int_unchanged _ =
  check_value ~label:"value-int-unchanged"
    ~source:
      (prog "       01 WS-N PIC 9(3) VALUE 42."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "42")

(* Lane 86 r32 (review r30 B3): VALUE 1.5 into 9V9 fits the single
   integer slot: raw 15. COBOL accepts; the r29 total-digit rule
   already accepted this one. *)
let value_decimal_one_int_digit_fits _ =
  check_value ~label:"value-decimal-one-int-digit-fits"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 1.5."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "15")

(* Lane 86 r32 (review r30 B3): VALUE 1234 into 99PP fits: two integer
   slots plus two trailing-P scaling positions hold four digits. The
   init binding keeps the raw integer (low-order truncation of
   trailing-P receivers happens at stores). *)
let value_int_trailing_p_fits _ =
  check_value ~label:"value-int-trailing-p-fits"
    ~source:
      (prog "       01 WS-M PIC 99PP VALUE 1234."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "1234")

(* Lane 86 r32 (review r30 B3): VALUE 12 into 9V9 refuses: two integer
   digits into one integer slot. COBOL refuses; the r29 total-digit
   rule wrongly accepted it (bound 12.0). *)
let value_int_scaled_refuses _ =
  check_refused_cbl80 ~label:"value-int-scaled-refuses"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 12."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~line:8 ~col:30
    ~body:
      "numeric item WS-M (PIC 9V9) cannot have the VALUE 12: 12 needs 2 \
       digits but PIC 9V9 holds 1; use a wider PIC or a smaller VALUE"

(* Lane 86 r32 (review r30 B3): VALUE 12.5 into 9V9 refuses: the
   integer part (2 digits) exceeds the one integer slot; the fraction
   never excuses the integer part. *)
let value_decimal_scaled_refuses _ =
  check_refused_cbl80 ~label:"value-decimal-scaled-refuses"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 12.5."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~line:8 ~col:30
    ~body:
      "numeric item WS-M (PIC 9V9) cannot have the VALUE 12.5: 12.5 \
       needs 2 integer digits but PIC 9V9 holds 1; use a wider PIC or \
       a smaller VALUE"

(* Lane 86 r32 (review r30 B3): VALUE 100 into 9V99 refuses: three
   integer digits into one slot. *)
let value_int_narrow_frac_refuses _ =
  check_refused_cbl80 ~label:"value-int-narrow-frac-refuses"
    ~source:
      (prog "       01 WS-M PIC 9V99 VALUE 100."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-M.")
    ~line:8 ~col:31
    ~body:
      "numeric item WS-M (PIC 9V99) cannot have the VALUE 100: 100 \
       needs 3 digits but PIC 9V99 holds 1; use a wider PIC or a \
       smaller VALUE"

(* Lane 86 r32 (review r30 B3): VALUE -12 into S9V9 refuses: signed is
   fine, but two integer digits still exceed the one slot. *)
let value_neg_scaled_refuses _ =
  check_refused_cbl80 ~label:"value-neg-scaled-refuses"
    ~source:
      (prog "       01 WS-S PIC S9V9 VALUE -12."
         "       MAIN.\n\
         \           GOBACK RETURNING WS-S.")
    ~line:8 ~col:31
    ~body:
      "numeric item WS-S (PIC S9V9) cannot have the VALUE -12: -12 \
       needs 2 digits but PIC S9V9 holds 1; use a wider PIC or a \
       smaller VALUE"

(* 1.0 (9V9) = 1.00 (9V99): cross-scale equality. *)
let cmp_equal_scales _ =
  check_value ~label:"cmp-equal-scales"
    ~source:
      (prog
         "       01 WS-A PIC 9V9 VALUE 0.\n       01 WS-B PIC 9V99 VALUE 0.\n       01 WS-R PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-A.\n\
         \           ADD 1 TO WS-B.\n\
         \           IF WS-A = WS-B MOVE 1 TO WS-R ELSE MOVE 0 TO WS-R END-IF.\n\
         \           GOBACK RETURNING WS-R.")
    ~expected:(int_result "1")

(* 0.5 (COMPUTE 1/2) = literal 0.5. *)
let cmp_decimal_literal _ =
  check_value ~label:"cmp-decimal-literal"
    ~source:
      (prog
         "       01 WS-A PIC 9V9 VALUE 0.\n       01 WS-R PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A = 1 / 2.\n\
         \           IF WS-A = 0.5 MOVE 1 TO WS-R ELSE MOVE 0 TO WS-R END-IF.\n\
         \           GOBACK RETURNING WS-R.")
    ~expected:(int_result "1")

(* 1.05 (9V99) > 1.0 (9V9): cross-scale ordering. *)
let cmp_mixed_gt _ =
  check_value ~label:"cmp-mixed-gt"
    ~source:
      (prog
         "       01 WS-A PIC 9V99 VALUE 0.\n       01 WS-B PIC 9V9 VALUE 0.\n       01 WS-R PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A = 21 / 20.\n\
         \           ADD 1 TO WS-B.\n\
         \           IF WS-A > WS-B MOVE 1 TO WS-R ELSE MOVE 0 TO WS-R END-IF.\n\
         \           GOBACK RETURNING WS-R.")
    ~expected:(int_result "1")

(* -1.05 < 1.05 across signs and scales. *)
let cmp_negative _ =
  check_value ~label:"cmp-negative"
    ~source:
      (prog
         "       01 WS-A PIC S9V99 VALUE 0.\n       01 WS-B PIC 9V99 VALUE 0.\n       01 WS-R PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A = 0 - 21 / 20.\n\
         \           COMPUTE WS-B = 21 / 20.\n\
         \           IF WS-A < WS-B MOVE 1 TO WS-R ELSE MOVE 0 TO WS-R END-IF.\n\
         \           GOBACK RETURNING WS-R.")
    ~expected:(int_result "1")

(* 99PP stores multiples of 100: ADD 100 fits, raw 100. *)
let p_scaled_fits _ =
  check_value ~label:"p-scaled-fits"
    ~source:
      (prog "       01 WS-M PIC 99PP VALUE 0."
         "       MAIN.\n\
         \           ADD 100 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "100")

(* 9P stores multiples of 10: ADD 5 truncates low-order, raw 0. *)
let p_scaled_trunc _ =
  check_value ~label:"p-scaled-trunc"
    ~source:
      (prog "       01 WS-M PIC 9P VALUE 0."
         "       MAIN.\n\
         \           ADD 5 TO WS-M.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "0")

(* -1.05 into signed S9V99 stays negative: raw -105. *)
let neg_signed_compute _ =
  check_value ~label:"neg-signed-compute"
    ~source:
      (prog ws_s99
         "       MAIN.\n\
         \           COMPUTE WS-S = 0 - 21 / 20.\n\
         \           GOBACK RETURNING WS-S.")
    ~expected:(int_result "-105")

(* COMPUTE ROUNDED 0 - 2/3 into 9V9: -0.7 half away, raw -7. *)
let neg_rounded_compute _ =
  check_value ~label:"neg-rounded-compute"
    ~source:
      (prog ws_m
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 0 - 2 / 3.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "-7")

(* Lane 86 r34 (review r33 B3, probe vb1): the VARYING BY field is
   re-read at every step. S starts at 1 and the body adds 1, so the
   steps are 2,3,4,5: bodies at I = 1,3,6,10, then I = 15 exits
   (C = 4). The r33 hoist read BY once at loop entry (steps of 1:
   C = 10, I = 11). COBOL 415. *)
let varying_by_reread _ =
  check_value ~label:"varying-by-reread"
    ~source:
      (prog
         "       01 WS-I PIC 99 VALUE 0.\n\
         \       01 WS-S PIC 9V9 VALUE 1.\n\
         \       01 WS-C PIC 99 VALUE 0.\n\
         \       01 WS-L PIC S9(18) VALUE 0."
         "       MAIN.\n\
         \           PERFORM VARYING WS-I FROM 1 BY WS-S UNTIL WS-I > 10\n\
         \              ADD 1 TO WS-C\n\
         \              ADD 1 TO WS-S\n\
         \           END-PERFORM.\n\
         \           COMPUTE WS-L = WS-C * 100 + WS-I.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "415")

(* Lane 86 r34 (review r33 B3, probe ma5): MOVE from one table into
   another across scales unwraps the Data-wrapped source element
   before scale alignment. T(2) holds 1.5 (9V9); U(1) is 99V99, so
   it stores 1.50 and L = 150. The r33 lowering fed Data into the
   integer conversion and faulted with a type mismatch. *)
let table_to_table_cross_scale _ =
  check_value ~label:"table-to-table-cross-scale"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-TBL.\n\
         \          05 WS-T PIC 9V9 OCCURS 3 TIMES.\n\
         \       01 WS-UTBL.\n\
         \          05 WS-U PIC 99V99 OCCURS 2 TIMES."
         "       MAIN.\n\
         \           MOVE 1.5 TO WS-T(2).\n\
         \           MOVE WS-T(2) TO WS-U(1).\n\
         \           COMPUTE WS-L = WS-U(1) * 100.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "150")

(* Lane 86 r34 (review r33 B3, probe c1): a ledger CALL into a
   V-scaled receiver aligns at the receiver's own scale. With a
   validity lower bound of 123, tx-valid-from into 9(9)V9 stores
   123.0, so L = M * 10 = 1230. The r33 bind kept the ledger
   integer raw (12.3 instead of 123.0). *)
let call_valid_from_v_receiver _ =
  check_value_arg ~label:"call-valid-from-v-receiver"
    ~source:
      "       IDENTIFICATION DIVISION.\n\
      \       CONTRACT-ID. DEC86.\n\
      \       SCRIPT-PURPOSE. ANY.\n\
      \       ENVIRONMENT DIVISION.\n\
      \       CONFIGURATION SECTION.\n\
      \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
      \       DATA DIVISION.\n\
      \       WORKING-STORAGE SECTION.\n\
      \       01 WS-L PIC S9(18) VALUE 0.\n\
      \       01 WS-M PIC 9(9)V9 VALUE 0.\n\
      \       LINKAGE SECTION.\n\
      \       01 SCRIPT-CONTEXT.\n\
      \          05 FILLER PIC X(1).\n\
      \       PROCEDURE DIVISION.\n\
      \       MAIN-LOGIC.\n\
      \           CALL \"tx-valid-from\" RETURNING WS-M.\n\
      \           COMPUTE WS-L = WS-M * 10.\n\
      \           GOBACK RETURNING WS-L.\n\
      \       END CONTRACT DEC86.\n"
    ~arg:(context_lower 123) ~expected:(int_result "1230")

(* Lane 86 r35 (review r34 B3'): ledger integer CALLs into
   V-scaled receivers align at the receiver's own scale; integer
   receivers keep the raw ledger integer (the main value). The mint
   below carries one asset (policy 0xbb * 28, name 0x01, quantity 7),
   so count-mint-assets reads 1, count-mint-assets-under-policy
   reads 1, and value-of-mint-asset reads 7. A 9(9)V9 receiver stores
   the aligned raw (10 / 70); a 9(9) receiver stores the raw ledger
   integer (1 / 7), exactly as main. The r34 bind kept the raw
   integer in V receivers (1 where COBOL and main-after-alignment
   give 10; 7 where they give 70). *)
(** A mint-bearing variant of [context_lower]: exactly the same
    skeleton (so the same envelope accepts it), with the mint field
    holding one asset (policy 0xbb * 28, name 0x01, quantity 7). *)
let context_mint () =
  let base = context_lower 0 in
  let mint =
    Printf.sprintf "Map [(B #%s, Map [(B #01, I 7)])]" (String.make 56 'b')
  in
  (* The mint field is the [Map []] right after the fee [I 0]:
     replace only that occurrence. *)
  let needle = "I 0, Map [], List []" in
  let replacement = "I 0, " ^ mint ^ ", List []" in
  let len_n = String.length needle in
  let len_b = String.length base in
  let rec find i =
    if i + len_n > len_b then base
    else if String.sub base i len_n = needle then
      String.sub base 0 i ^ replacement
      ^ String.sub base (i + len_n) (len_b - i - len_n)
    else find (i + 1)
  in
  find 0

let mint_prog receiver_call =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. DEC86.\n\
    \       SCRIPT-PURPOSE. ANY.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
    \       01 WS-L PIC S9(18) VALUE 0.\n\
    \       01 WS-M PIC 9(9)V9 VALUE 0.\n\
    \       01 WS-N PIC 9(9) VALUE 0.\n\
    \       01 POL PIC X(28) VALUE X\"%s\".\n\
    \       01 TNAME PIC X(1) VALUE X\"01\".\n\
    \       LINKAGE SECTION.\n\
    \       01 SCRIPT-CONTEXT.\n\
    \          05 FILLER PIC X(1).\n\
    \       PROCEDURE DIVISION.\n\
    \       MAIN-LOGIC.\n\
     %s\n\
    \           GOBACK RETURNING WS-L.\n\
    \       END CONTRACT DEC86.\n"
    (String.make 56 'b')
    receiver_call

let count_mint_assets_v _ =
  check_value_arg ~label:"count-mint-assets-V"
    ~source:
      (mint_prog
         "           CALL \"count-mint-assets\" RETURNING WS-M.\n\
         \           COMPUTE WS-L = WS-M * 10.")
    ~arg:(context_mint ()) ~expected:(int_result "10")

let count_mint_assets_int _ =
  check_value_arg ~label:"count-mint-assets-int"
    ~source:
      (mint_prog
         "           CALL \"count-mint-assets\" RETURNING WS-N.\n\
         \           COMPUTE WS-L = WS-N * 10.")
    ~arg:(context_mint ()) ~expected:(int_result "10")

let value_of_mint_asset_v _ =
  check_value_arg ~label:"value-of-mint-asset-V"
    ~source:
      (mint_prog
         "           CALL \"value-of-mint-asset\" USING POL TNAME RETURNING WS-M.\n\
         \           COMPUTE WS-L = WS-M * 10.")
    ~arg:(context_mint ()) ~expected:(int_result "70")

let value_of_mint_asset_int _ =
  check_value_arg ~label:"value-of-mint-asset-int"
    ~source:
      (mint_prog
         "           CALL \"value-of-mint-asset\" USING POL TNAME RETURNING WS-N.\n\
         \           COMPUTE WS-L = WS-N * 10.")
    ~arg:(context_mint ()) ~expected:(int_result "70")

let count_mint_assets_under_policy_v _ =
  check_value_arg ~label:"count-mint-assets-under-policy-V"
    ~source:
      (mint_prog
         "           CALL \"count-mint-assets-under-policy\" USING POL RETURNING WS-M.\n\
         \           COMPUTE WS-L = WS-M * 10.")
    ~arg:(context_mint ()) ~expected:(int_result "10")

let count_mint_assets_under_policy_int _ =
  check_value_arg ~label:"count-mint-assets-under-policy-int"
    ~source:
      (mint_prog
         "           CALL \"count-mint-assets-under-policy\" USING POL RETURNING WS-N.\n\
         \           COMPUTE WS-L = WS-N * 10.")
    ~arg:(context_mint ()) ~expected:(int_result "10")

let suite =
  "decimal-align"
  >::: [
         "add-int-to-V" >:: add_int_to_v;
         "add-int-then-fraction" >:: add_int_then_fraction;
         "add-mixed-scales" >:: add_mixed_scales;
         "add-neg-abs-unsigned" >:: add_neg_abs_unsigned;
         "add-integer-unchanged" >:: add_integer_unchanged;
         "subtract-fraction" >:: subtract_fraction;
         "subtract-neg-abs-unsigned" >:: subtract_neg_abs_unsigned;
         "subtract-signed-stays-neg" >:: subtract_signed_stays_neg;
         "subtract-size-error-aligns" >:: subtract_size_error_aligns;
         "compute-trunc-third" >:: compute_trunc_third;
         "compute-rounded-third" >:: compute_rounded_third;
         "compute-half-trunc" >:: compute_half_trunc;
         "compute-mixed-sum" >:: compute_mixed_sum;
         "move-decimal-literal" >:: move_decimal_literal;
         "move-literal-truncates" >:: move_literal_truncates;
         "move-int-aligns" >:: move_int_aligns;
         "move-V-to-int-truncates" >:: move_v_to_int_truncates;
         "add-size-error-aligns" >:: add_size_error_aligns;
         "add-size-error-unchanged" >:: add_size_error_unchanged;
         "compute-size-error-unchanged" >:: compute_size_error_unchanged;
         "sub-neg-unsigned-on-size-error" >:: sub_neg_unsigned_on_size_error;
         "sub-neg-unsigned-unchanged" >:: sub_neg_unsigned_unchanged;
         "value-decimal-aligns" >:: value_decimal_aligns;
         "value-decimal-truncates" >:: value_decimal_truncates;
         "value-int-into-V" >:: value_int_into_v;
         "value-int-unchanged" >:: value_int_unchanged;
         "value-decimal-one-int-digit-fits"
         >:: value_decimal_one_int_digit_fits;
         "value-int-trailing-p-fits" >:: value_int_trailing_p_fits;
         "value-int-scaled-refuses" >:: value_int_scaled_refuses;
         "value-decimal-scaled-refuses" >:: value_decimal_scaled_refuses;
         "value-int-narrow-frac-refuses" >:: value_int_narrow_frac_refuses;
         "value-neg-scaled-refuses" >:: value_neg_scaled_refuses;
         "cmp-equal-scales" >:: cmp_equal_scales;
         "cmp-decimal-literal" >:: cmp_decimal_literal;
         "cmp-mixed-gt" >:: cmp_mixed_gt;
         "cmp-negative" >:: cmp_negative;
         "p-scaled-fits" >:: p_scaled_fits;
         "p-scaled-trunc" >:: p_scaled_trunc;
         "neg-signed-compute" >:: neg_signed_compute;
         "neg-rounded-compute" >:: neg_rounded_compute;
         "varying-by-reread" >:: varying_by_reread;
         "table-to-table-cross-scale" >:: table_to_table_cross_scale;
         "call-valid-from-v-receiver" >:: call_valid_from_v_receiver;
         "count-mint-assets-V" >:: count_mint_assets_v;
         "count-mint-assets-int" >:: count_mint_assets_int;
         "value-of-mint-asset-V" >:: value_of_mint_asset_v;
         "value-of-mint-asset-int" >:: value_of_mint_asset_int;
         "count-mint-assets-under-policy-V"
         >:: count_mint_assets_under_policy_v;
         "count-mint-assets-under-policy-int"
         >:: count_mint_assets_under_policy_int;
       ]

let _ = run_test_tt_main suite
