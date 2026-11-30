(** Lane 86 r25 (ADDENDUM 14(1), user decision 2026-11-24): COBOL ROUNDED.

    Value cells for the ROUNDED phrase on ADD / SUBTRACT / COMPUTE
    receivers, per receiver when there are several. Each cell compiles
    in-process at O3 (default), O1 and O0 and evaluates the UPLC with
    the exact nix [pluc] binary, asserting the exact program value.
    Loop and performed-paragraph cells additionally run at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] (shared path) in a forked
    child, mirroring reg_CBL86; the over-budget paragraph cell also
    asserts its pasted size above the default shared-function budget
    via [CABOL_DEBUG_PERFORM_SIZES=1]. Every forked compile carries a
    wall-clock bound (600s default, 1500s for the over-budget cell): a
    compile that exceeds it fails the cell instead of hanging the
    suite (controller 2026-11-24).

    Decided rule (ADDENDUM 14): round half away from zero at the
    receiver's last digit position (V / `.` fraction positions and
    numeric-edited receivers included; trailing-P receivers round at
    their last (10^tp) position); COMPUTE / ADD / SUBTRACT receivers,
    per receiver when several; with ON SIZE ERROR the size check uses
    the ROUNDED value. Intermediate precision: the full intermediate
    result is computed exactly (rational num/den from the integer
    operands, operand reads scaled by their own fraction digits),
    then rounded once at the store. CABOL has no MULTIPLY/DIVIDE
    statements and no GIVING: only COMPUTE / ADD / SUBTRACT carry
    ROUNDED. ROUNDED is never a receiver field name: declaring a
    field named ROUNDED is a located [CBL-86] reserved-word refusal.

    Oracle convention: stored integers are scaled by the receiver
    scale (a 9V9 field holding 3 means 0.3); each cell's comment shows
    the hand-computed COBOL value. Without ROUNDED every statement
    keeps today's truncation (byte-identical artifacts, proven by the
    tracked-source sweep in the lane report). *)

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
      "reg_CBL86_rounded requires the exact pluc binary; install the \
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

(** Compile with [CABOL_DEBUG_PERFORM_CALL_BUDGET] set to [budget] in a
    forked child only (OUnit2 fails tests that mutate their own
    environment). Mirrors reg_CBL86. The parent reaps the child with a
    [timeout_s] bound (controller 2026-11-24: an unbounded over-budget
    ROUNDED compile spun 30+ min in textual codegen, killed from
    outside): on expiry the child is killed and the cell fails red
    instead of hanging the suite. *)
let compile_isolated ~timeout_s ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_c86r_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c86r_err_" ".txt" in
  match Unix.fork () with
  | 0 -> (
      try
        (match budget with
        | Some n ->
            Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
              (string_of_int n)
        | None -> ());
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
             (fun () ->
               let detail =
                 match exn with
                 | Transform_error.Error err ->
                     Transform_error.to_string err
                 | _ -> Printexc.to_string exn
               in
               output_string oc detail)
         with Sys_error _ -> ());
        exit 1)
  | pid ->
      let deadline = Unix.gettimeofday () +. float_of_int timeout_s in
      let rec reap () =
        match Unix.waitpid [ Unix.WNOHANG ] pid with
        | 0, _ ->
            if Unix.gettimeofday () >= deadline then (
              (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
              ignore (Unix.waitpid [] pid);
              (try Sys.remove out_path with Sys_error _ -> ());
              (try Sys.remove err_path with Sys_error _ -> ());
              assert_failure
                (Printf.sprintf
                   "%s (%s, budget %s): compile exceeded %ds bound"
                   label (Opt.to_string level)
                   (match budget with
                   | None -> "default"
                   | Some n -> string_of_int n)
                   timeout_s))
            else (
              Unix.sleepf 0.5;
              reap ())
        | _, status -> status
      in
      (match reap () with
      | Unix.WEXITED 0 -> ()
      | _ ->
          let msg =
            try read_file err_path with Sys_error _ -> "child failed"
          in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure
            (Printf.sprintf "%s (%s, budget %s): isolated compile failed: %s"
               label (Opt.to_string level)
               (match budget with None -> "default" | Some n -> string_of_int n)
               msg));
      let uplc = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ());
      uplc

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_c86r_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c86r_" ".out" in
      let stderr_path = Filename.temp_file "reg_c86r_" ".err" in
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

let prog ws_division main_paragraphs =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n\
    \       CONTRACT-ID. ROUND86.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
     %s\n\
    \       PROCEDURE DIVISION.\n\
     %s\n\
    \       END CONTRACT ROUND86.\n"
    ws_division main_paragraphs

(** Assert the evaluated value at O3, O1 and O0. *)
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
    [ Opt.O3; Opt.O1; Opt.O0 ]

(** Assert the evaluated value at the default budget and at call
    budget 0 (shared PERFORM path), each at O3 and O1. *)
let check_value_budgets ~timeout_s ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun (level, budget) ->
      let uplc = compile_isolated ~timeout_s ~label ~source ~budget level in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool (label ^ ": pluc exit (budget)") (status = 0);
      let first =
        match String.split_on_char '\n' out with
        | h :: _ -> String.trim h
        | [] -> ""
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s (%s, budget %s): value" label
             (Opt.to_string level)
             (match budget with None -> "default" | Some n -> string_of_int n))
        expected first)
    [ (Opt.O3, None); (Opt.O3, Some 0); (Opt.O1, None); (Opt.O1, Some 0) ]

(** A malformed source next to an accept cell must be a located
    parse refusal (with [needle] in the diagnostic). Parser codes
    travel in [diagnostic_code] (the CLI's [print_error] renders
    [error: [CODE] ...]), not in [format_error] text — unlike
    transform diagnostics, which embed "[CBL-86]" in the message —
    so a code-pinned cell asserts both the code and the text. *)
let expect_parse_refusal ~code ~label ~source ~needle =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Ok _ -> assert_failure (label ^ ": malformed source parsed")
  | Error err ->
      (match code with
      | None -> ()
      | Some c ->
          assert_equal ~msg:(label ^ ": diagnostic code") (Some c)
            err.Parse.diagnostic_code);
      let msg = Parse.format_error err in
      let h = String.length msg and n = String.length needle in
      let rec go i =
        if i + n > h then false
        else if String.sub msg i n = needle then true
        else go (i + 1)
      in
      assert_bool
        (label ^ ": refusal mentions " ^ needle ^ ", got: " ^ msg)
        (go 0)

(** Assert the program is refused in lowering with the located CBL-80
    carrying exactly [body] at ([line], [col]). Mirrors the
    decimal-alignment suite's [check_refused_cbl80]: file-backed (temp
    .cabol + parse_file) so the VALUE-literal slice resolves exactly
    like the CLI. *)
let check_refused_cbl80 ~label ~source ~line ~col ~body =
  let path = Filename.temp_file "reg_c86r_refuse_" ".cabol" in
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

let int_result s = Printf.sprintf "(program 1.1.0 (con integer %s))" s

(* ------------------------------------------------------------------ *)
(* Cells                                                              *)
(* ------------------------------------------------------------------ *)

let ws_n = "       01 WS-N PIC 9 VALUE 0."
let ws_ns = "       01 WS-N PIC 9 VALUE 0.\n       01 WS-S PIC S9 VALUE 0."
let ws_nf = "       01 WS-N PIC 9 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."

(* Oracle: 7/2 = 3.5, half away from zero at units -> 4. *)
let compute_half_up _ =
  check_value ~label:"compute-half-up"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "4")

(* Oracle: 5/2 = 2.5 -> 3. *)
let compute_half_up_odd _ =
  check_value ~label:"compute-half-up-odd"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 5 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "3")

(* Oracle: 7/3 = 2.333... below half -> 2. *)
let compute_below_half _ =
  check_value ~label:"compute-below-half"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / 3.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "2")

(* Oracle: 8/3 = 2.666... above half -> 3. *)
let compute_above_half _ =
  check_value ~label:"compute-above-half"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 8 / 3.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "3")

(* Oracle: 0 - 7/2 = -3.5, half away from zero -> -4. *)
let compute_neg_half _ =
  check_value ~label:"compute-neg-half"
    ~source:
      (prog ws_ns
         "       MAIN.\n\
         \           COMPUTE WS-S ROUNDED = 0 - 7 / 2.\n\
         \           GOBACK RETURNING WS-S.")
    ~expected:(int_result "-4")

(* Oracle: 0 - 5/2 = -2.5 -> -3. *)
let compute_neg_half_odd _ =
  check_value ~label:"compute-neg-half-odd"
    ~source:
      (prog ws_ns
         "       MAIN.\n\
         \           COMPUTE WS-S ROUNDED = 0 - 5 / 2.\n\
         \           GOBACK RETURNING WS-S.")
    ~expected:(int_result "-3")

(* Oracle: 0 - 7/3 = -2.333... -> -2. *)
let compute_neg_below_half _ =
  check_value ~label:"compute-neg-below-half"
    ~source:
      (prog ws_ns
         "       MAIN.\n\
         \           COMPUTE WS-S ROUNDED = 0 - 7 / 3.\n\
         \           GOBACK RETURNING WS-S.")
    ~expected:(int_result "-2")

(* Oracle: 0 - 8/3 = -2.666... -> -3. *)
let compute_neg_above_half _ =
  check_value ~label:"compute-neg-above-half"
    ~source:
      (prog ws_ns
         "       MAIN.\n\
         \           COMPUTE WS-S ROUNDED = 0 - 8 / 3.\n\
         \           GOBACK RETURNING WS-S.")
    ~expected:(int_result "-3")

(* Oracle: exact division needs no rounding: 6/2 = 3. *)
let compute_exact _ =
  check_value ~label:"compute-exact"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 6 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "3")

(* Oracle: nested expression rounds once at the store:
   7/2*2 = 7.0 exact -> 7 (a per-operation truncation would give 6). *)
let compute_nested_exact _ =
  check_value ~label:"compute-nested-exact"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / 2 * 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "7")

(* Oracle: (7/2+1)/2 = 2.25 -> 2. *)
let compute_nested_frac _ =
  check_value ~label:"compute-nested-frac"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = (7 / 2 + 1) / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "2")

(* Oracle: 1/3 into 9V9: (1/3)*10 = 3.33 -> 3, i.e. 0.3. *)
let compute_v_third _ =
  check_value ~label:"compute-v-third"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 1 / 3.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "3")

(* Oracle: 2/3 into 9V9: (2/3)*10 = 6.67 -> 7, i.e. 0.7. *)
let compute_v_twothirds _ =
  check_value ~label:"compute-v-twothirds"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 2 / 3.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "7")

(* Oracle: 1/2 into 9V9: exact 0.5, no rounding needed, stored 5. *)
let compute_v_half_exact _ =
  check_value ~label:"compute-v-half-exact"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 1 / 2.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "5")

(* Oracle: 1/4 into 9V9: 2.5 at the last digit, half away -> 3 (0.3). *)
let compute_v_quarter _ =
  check_value ~label:"compute-v-quarter"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 1 / 4.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "3")

(* Oracle: 3/4 into 9V9: 7.5 at the last digit -> 8 (0.8). *)
let compute_v_threequarters _ =
  check_value ~label:"compute-v-threequarters"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 3 / 4.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "8")

(* Oracle: 1/8 into 9V99: 12.5 at the last digit -> 13 (0.13). *)
let compute_vv_eighth _ =
  check_value ~label:"compute-vv-eighth"
    ~source:
      (prog "       01 WS-M PIC 9(3)V99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 1 / 8.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "13")

(* Oracle: 2/3 into 9(3)V99: 66.67 -> 67 (0.67). *)
let compute_vv_twothirds _ =
  check_value ~label:"compute-vv-twothirds"
    ~source:
      (prog "       01 WS-M PIC 9(3)V99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 2 / 3.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "67")

(* Oracle: negative V receiver: 0 - 1/4 into S9V9: -2.5 -> -3 (-0.3). *)
let compute_neg_v _ =
  check_value ~label:"compute-neg-v"
    ~source:
      (prog "       01 WS-M PIC S9V9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 0 - 1 / 4.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "-3")

(* Oracle: integer into V receiver aligns decimals (COBOL MOVE rules):
   5 into 9V99 is 5.00, stored 500. *)
let compute_int_into_vv _ =
  check_value ~label:"compute-int-into-vv"
    ~source:
      (prog "       01 WS-M PIC 9V99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 5.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "500")

(* Oracle (17(1)): MOVE 5 into 9V99 aligns to 5.00 (raw 500);
   into 9V9 ROUNDED: 5.0 -> 50. *)
let compute_v99_source _ =
  check_value ~label:"compute-v99-source"
    ~source:
      (prog
         "       01 WS-X PIC 9V99 VALUE 0.\n\
         \       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           MOVE 5 TO WS-X.\n\
         \           COMPUTE WS-M ROUNDED = WS-X.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "50")

(* Oracle: numeric-edited receiver ZZ9.99: 2/3 -> 0.67, stored 67. *)
let compute_edited_zz _ =
  check_value ~label:"compute-edited-zz"
    ~source:
      (prog "       01 WS-E PIC ZZ9.99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-E ROUNDED = 2 / 3.\n\
         \           GOBACK RETURNING WS-E.")
    ~expected:(int_result "67")

(* Oracle: edited receiver ZZ9.99: 1/8 = 0.125 -> 12.5 -> 13 (0.13). *)
let compute_edited_eighth _ =
  check_value ~label:"compute-edited-eighth"
    ~source:
      (prog "       01 WS-E PIC ZZ9.99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-E ROUNDED = 1 / 8.\n\
         \           GOBACK RETURNING WS-E.")
    ~expected:(int_result "13")

(* Oracle: trailing-P receiver 9PP rounds at the last (100s) position:
   750 -> 7.5 -> 8, stored 800. *)
let compute_trailing_p _ =
  check_value ~label:"compute-trailing-p"
    ~source:
      (prog "       01 WS-P PIC 9PP VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-P ROUNDED = 750.\n\
         \           GOBACK RETURNING WS-P.")
    ~expected:(int_result "800")

(* Oracle: trailing-P below half: 749 -> 700. *)
let compute_trailing_p_down _ =
  check_value ~label:"compute-trailing-p-down"
    ~source:
      (prog "       01 WS-P PIC 9PP VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-P ROUNDED = 749.\n\
         \           GOBACK RETURNING WS-P.")
    ~expected:(int_result "700")

(* Oracle: below-1 receiver PP9: 1/2000 = 0.0005, at 3 fraction
   digits 0.5 half away -> 1 (0.001). *)
let compute_leading_p _ =
  check_value ~label:"compute-leading-p"
    ~source:
      (prog "       01 WS-P PIC PP9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-P ROUNDED = 1 / 2000.\n\
         \           GOBACK RETURNING WS-P.")
    ~expected:(int_result "1")

(* Oracle: mixed receivers, first rounded: A gets 4, B keeps the
   truncation 3; return A * 10 + B = 43. *)
let compute_mixed_first _ =
  check_value ~label:"compute-mixed-first"
    ~source:
      (prog
         "       01 WS-A PIC 9 VALUE 0.\n\
         \       01 WS-B PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A ROUNDED WS-B = 7 / 2.\n\
         \           COMPUTE WS-L = WS-A * 10 + WS-B.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "43")

(* Oracle: mixed receivers, second rounded: A keeps 3, B gets 4. *)
let compute_mixed_second _ =
  check_value ~label:"compute-mixed-second"
    ~source:
      (prog
         "       01 WS-A PIC 9 VALUE 0.\n\
         \       01 WS-B PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A WS-B ROUNDED = 7 / 2.\n\
         \           COMPUTE WS-L = WS-A * 10 + WS-B.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "34")

(* Oracle: both rounded: 44. *)
let compute_mixed_both _ =
  check_value ~label:"compute-mixed-both"
    ~source:
      (prog
         "       01 WS-A PIC 9 VALUE 0.\n\
         \       01 WS-B PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A ROUNDED WS-B ROUNDED = 7 / 2.\n\
         \           COMPUTE WS-L = WS-A * 10 + WS-B.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "44")

(* Oracle (17(1)): A (9) rounds 7/2 -> 4; M (9V9) rounds 3.5 ->
   35 (3.5); the fold reads M at its scale: 4 * 100 + 3.5 = 403.5
   -> 403. *)
let compute_mixed_scales _ =
  check_value ~label:"compute-mixed-scales"
    ~source:
      (prog
         "       01 WS-A PIC 9 VALUE 0.\n\
         \       01 WS-M PIC 9V9 VALUE 0.\n\
         \       01 WS-L PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A ROUNDED WS-M ROUNDED = 7 / 2.\n\
         \           COMPUTE WS-L = WS-A * 100 + WS-M.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "403")

(* Lane 86 r33 (ADDENDUM 18, user decision 2026-11-26): the whole
   expression evaluates with an exact intermediate (`7 / 2 * 2`
   is 7 exact) and truncates once at the store: B stores 7 (was
   the per-operation truncation 6); A ROUNDED stores 7. *)
let compute_mixed_trunc_kept _ =
  check_value ~label:"compute-mixed-trunc-kept"
    ~source:
      (prog
         "       01 WS-A PIC 9 VALUE 0.\n\
         \       01 WS-B PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A ROUNDED WS-B = 7 / 2 * 2.\n\
         \           COMPUTE WS-L = WS-A * 10 + WS-B.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "77")

(* Oracle: ADD aligns the source at the receiver scale: M (9V9) is 0,
   ADD 1 (1.00) stores 10, i.e. 1.0. *)
let add_aligns_scale _ =
  check_value ~label:"add-aligns-scale"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-M ROUNDED.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "10")

(* Oracle (17(1)): MOVE 5 into 9V99 aligns to 5.00; N is 7;
   7 + 5.00 = 12.00 rounds to 12. *)
let add_v_source _ =
  check_value ~label:"add-v-source"
    ~source:
      (prog
         "       01 WS-X PIC 9V99 VALUE 0.\n\
         \       01 WS-N PIC 9 VALUE 7."
         "       MAIN.\n\
         \           MOVE 5 TO WS-X.\n\
         \           ADD WS-X TO WS-N ROUNDED.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "12")

(* Oracle (17(1)): VALUE 4 into 9V9 aligns to 4.0; ADD 1
   gives 5.0 -> 50. *)
let add_v_half _ =
  check_value ~label:"add-v-half"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 4."
         "       MAIN.\n\
         \           ADD 1 TO WS-M ROUNDED.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "50")

(* Lane 86 r32 (review r30 B3): VALUE 10 into 9V9 refuses with a
   located CBL-80 (two integer digits into one integer slot), so the
   17(1) runtime oracle (SUBTRACT 1 gives 9.0 -> 90) no longer applies:
   its premise — that the source compiles — was the r29 total-digit
   rule B3 corrected. COBOL refuses the same-shape VALUE 12 (reviewer
   COBOL table); VALUE 10 is the identical shape and refuses the same
   way. Runtime SUBTRACT alignment stays covered by the s01 family. *)
let subtract_aligns_scale _ =
  check_refused_cbl80 ~label:"subtract-aligns-scale"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 10."
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-M ROUNDED.\n\
         \           GOBACK RETURNING WS-M.")
    ~line:8 ~col:30
    ~body:
      "numeric item WS-M (PIC 9V9) cannot have the VALUE 10: 10 needs 2 \
       digits but PIC 9V9 holds 1; use a wider PIC or a smaller VALUE"

(* Lane 86 r32 (review r30 B3): VALUE 15 into 9V9 refuses with a
   located CBL-80, same reason as above (the 17(1) oracle expected
   14.0 -> 140 under the old accept). *)
let subtract_v_half _ =
  check_refused_cbl80 ~label:"subtract-v-half"
    ~source:
      (prog "       01 WS-M PIC 9V9 VALUE 15."
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-M ROUNDED.\n\
         \           GOBACK RETURNING WS-M.")
    ~line:8 ~col:30
    ~body:
      "numeric item WS-M (PIC 9V9) cannot have the VALUE 15: 15 needs 2 \
       digits but PIC 9V9 holds 1; use a wider PIC or a smaller VALUE"

(* Oracle: 19/2 into PIC 9 with ON SIZE ERROR: 9.5 rounds to 10,
   which overflows; N keeps 0 and the ON body runs (F = 7). *)
let size_error_boundary _ =
  check_value ~label:"size-error-boundary"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 19 / 2 ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-N = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "7")

(* Oracle: fit with both handlers: 7/2 -> 4 fits; N = 4, F = 1. *)
let size_fit_both _ =
  check_value ~label:"size-fit-both"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / 2 ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-N = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "41")

(* Oracle: NOT-only overflow stores the ROUNDED value truncated to the
   receiver width (the low-order digits that fit, like the classic
   NOT-only rule): 19/2*2 = 19.0 exact rounds to 19, which overflows
   PIC 9; N stores 9 and the NOT body is skipped (F stays 0);
   return 90. *)
let size_notonly_trunc _ =
  check_value ~label:"size-notonly-trunc"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 19 / 2 * 2 NOT ON SIZE ERROR \n\
         \           MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-N = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "90")

(* Oracle: V-receiver capacity is scale-aware: 199/20 = 9.95 into 9V9
   rounds to 100 (10.0); |100| >= 10^(1+1) overflows; M keeps 0. *)
let size_v_overflow _ =
  check_value ~label:"size-v-overflow"
    ~source:
      (prog
         "       01 WS-M PIC 9V9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 199 / 20 ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-F = WS-M * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* Oracle (17(1)): 199/200 = 0.995 into 9V9 rounds to 10 (1.0);
   10 < 10^2 fits (a naive scaled check `10 > 9` would wrongly
   overflow); M = 10, F = 1; the fold reads M at its scale:
   1.0 * 10 + 1 = 11. *)
let size_v_fit _ =
  check_value ~label:"size-v-fit"
    ~source:
      (prog
         "       01 WS-M PIC 9V9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-M ROUNDED = 199 / 200 ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-F = WS-M * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "11")

(* Oracle: ADD overflow uses the rounded value: N (9) is 9;
   ADD 1 ROUNDED gives 10 -> overflow; N keeps 9, F = 7; return 97. *)
let add_size_overflow _ =
  check_value ~label:"add-size-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ROUNDED ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           COMPUTE WS-N = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "97")

(* Oracle: SUBTRACT into unsigned underflows on the rounded value:
   N (9) is 0; SUBTRACT 1 gives -1 -> size error; N keeps 0, F = 7. *)
let subtract_size_underflow _ =
  check_value ~label:"subtract-size-underflow"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-N ROUNDED ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-SUBTRACT.\n\
         \           COMPUTE WS-N = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "7")

(* Oracle: mixed receivers with the clause: A (9) ROUNDED B (9),
   19/2: A rounds to 10 -> overflow (A keeps 0); B truncates to 9
   (fits, B = 9); the ON body runs once (F = 7); return 97. *)
let size_mixed_overflow _ =
  check_value ~label:"size-mixed-overflow"
    ~source:
      (prog
         "       01 WS-A PIC 9 VALUE 0.\n\
         \       01 WS-B PIC 9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A ROUNDED WS-B = 19 / 2 ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-A * 100 + WS-B * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "97")

(* Oracle: an exact-zero dynamic divisor with the clause runs the ON
   body (the classic guard on the truncated divisor value 0 fires, and
   the exact-zero guard routes to the same ON body); N keeps 0. *)
let dynamic_zero_flag _ =
  check_value ~label:"dynamic-zero-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 0.\n\
         \       01 WS-D PIC 9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F \n\
         \           NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-N = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "7")

(* Oracle: an exact-zero dynamic divisor without the clause faults,
   like a classic division by zero. *)
let dynamic_zero_noflag _ =
  let source =
    prog
      "       01 WS-N PIC 9 VALUE 0.\n\
      \       01 WS-D PIC 9 VALUE 0."
      "       MAIN.\n\
      \           COMPUTE WS-N ROUNDED = 7 / WS-D.\n\
      \           GOBACK RETURNING WS-N."
  in
  require_pluc ();
  let uplc = compile_source ~label:"dynamic-zero-noflag" ~source Opt.O3 in
  let status, out = eval_uplc uplc spending_arg in
  assert_bool
    "exact-zero divisor without the clause must fault"
    (status <> 0);
  assert_bool "fault mentions division by zero"
    (let needle = "ivision by zero" in
     let h = String.length out and n = String.length needle in
     let rec go i =
       if i + n > h then false
       else if String.sub out i n = needle then true
       else go (i + 1)
     in
     go 0)

(* Oracle: `IF` sees the ROUNDED value (N = 4). *)
(* Oracle: ROUNDED in an IF arm (CABOL IF takes no THEN; arms live on
   their own lines, corpus style): 7/2 = 3.5 rounds to 4. *)
let if_rounded _ =
  check_value ~label:"if-rounded"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           IF 1 = 1\n\
         \              COMPUTE WS-N ROUNDED = 7 / 2\n\
         \           ELSE\n\
         \              MOVE 9 TO WS-N\n\
         \           END-IF.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "4")

(* Oracle: ROUNDED in a VARYING loop: after I runs 1..2, I = 3 and
   N = 4; return N * 10 + I = 43. Loop-carried at both budgets. *)
let loop_varying_rounded _ =
  check_value_budgets ~timeout_s:600 ~label:"loop-varying-rounded"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 2 COMPUTE WS-N ROUNDED = 7 / 2 END-PERFORM.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-I.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "43")

(* Oracle (17(1)): ROUNDED in an UNTIL loop with a V accumulator:
   M (9V9) is 0; twice ADD 1 (1.0) gives M = 20 (2.0); I = 2;
   the fold reads M at its scale: 2.0 * 10 + 2 = 22. *)
let loop_until_add _ =
  check_value_budgets ~timeout_s:600 ~label:"loop-until-add"
    ~source:
      (prog
         "       01 WS-M PIC 9V9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           PERFORM UNTIL WS-I > 1 ADD 1 TO WS-M ROUNDED ADD 1 TO WS-I END-PERFORM.\n\
         \           COMPUTE WS-L = WS-M * 10 + WS-I.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "22")

(* Oracle (lane 86 r34, review r33 B2, probe x5): ROUNDED division
   accumulating into its own receiver inside a TIMES loop. The r33
   rational-intermediate route lost the loop-carried store, so N
   never advanced; the lane-86 join repair threads the stored name
   through the arm exit pack: 0 + 2/3 -> 1, 1 + 2/3 -> 2,
   2 + 2/3 -> 3 (exact intermediate rounded once at the store);
   N = 3, C = 3, L = 33. *)
let loop_times_rounded_accum _ =
  check_value_budgets ~timeout_s:600
    ~label:"loop-times-rounded-accum"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 0.\n\
         \       01 WS-C PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           PERFORM 3 TIMES COMPUTE WS-N ROUNDED = WS-N + 2 / 3 ADD 1 TO WS-C END-PERFORM.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-C.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "33")

(* Oracle: ROUNDED in a TIMES loop: 3 times COMPUTE N ROUNDED = 5/2
   (2.5 -> 3); N = 3. *)
let loop_times_rounded _ =
  check_value_budgets ~timeout_s:600 ~label:"loop-times-rounded"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           PERFORM 3 TIMES COMPUTE WS-N ROUNDED = 5 / 2 END-PERFORM.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "3")

(* Oracle: ROUNDED in a performed paragraph (pasted and shared paths):
   PERFORM P stores 4 via the paragraph. *)
let para_rounded _ =
  check_value_budgets ~timeout_s:600 ~label:"para-rounded"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           PERFORM P.\n\
         \           GOBACK RETURNING WS-N.\n\
         \       P.\n\
         \           COMPUTE WS-N ROUNDED = 7 / 2.")
    ~expected:(int_result "4")

(* Oracle: ROUNDED with ON SIZE ERROR in a performed paragraph with a
   loop: each pass fits (7/2 -> 4); F counts NOT-takes; N = 4, F = 2. *)
let para_loop_size_rounded _ =
  check_value_budgets ~timeout_s:600 ~label:"para-loop-size-rounded"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           PERFORM P.\n\
         \           COMPUTE WS-L = WS-N * 100 + WS-F * 10 + WS-I.\n\
         \           GOBACK RETURNING WS-L.\n\
         \       P.\n\
         \           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 2 COMPUTE WS-N ROUNDED = 7 / 2 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR ADD 1 TO WS-F END-COMPUTE END-PERFORM.")
    ~expected:(int_result "423")

(* Oracle: ROUNDED inside recursive PERFORM (shared storage): P adds
   1 to N while N < 3; at the deepest call (N = 3) M rounds
   N / 2 = 3/2 = 1.5 -> 2; N = 3, M = 2; return 32. *)
let recursive_rounded _ =
  check_value_budgets ~timeout_s:600 ~label:"recursive-rounded"
    ~source:
      (prog
         "       01 WS-N PIC 9 VALUE 0.\n\
         \       01 WS-M PIC 9 VALUE 0.\n\
         \       01 WS-L PIC 99 VALUE 0."
         "       MAIN.\n\
         \           PERFORM P.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-M.\n\
         \           GOBACK RETURNING WS-L.\n\
         \       P.\n\
         \           ADD 1 TO WS-N.\n\
         \           IF WS-N < 3 PERFORM P ELSE COMPUTE WS-M ROUNDED = WS-N / 2 END-IF.")
    ~expected:(int_result "32")

(* Malformed twins: ROUNDED with no preceding receiver is a located
   refusal, never a second field. *)
let rounded_bare_is_refused _ =
  expect_parse_refusal ~code:(Some "CBL-86")
    ~label:"rounded-bare-is-refused"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE ROUNDED = 5 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"reserved word"

let rounded_double_is_refused _ =
  expect_parse_refusal ~code:(Some "CBL-86")
    ~label:"rounded-double-is-refused"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED ROUNDED = 5 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"Duplicate ROUNDED phrase"

let rounded_dest_is_refused _ =
  expect_parse_refusal ~code:(Some "CBL-86")
    ~label:"rounded-dest-is-refused"
    ~source:
      (prog ws_n
         "       MAIN.\n\
         \           ADD 1 TO ROUNDED.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"reserved word"

let rounded_field_decl_is_refused _ =
  expect_parse_refusal ~code:(Some "CBL-86")
    ~label:"rounded-field-decl-is-refused"
    ~source:
      (prog
         "       01 ROUNDED PIC 9 VALUE 0.\n\
         \       01 WS-N PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 1.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"reserved word"

(** Paragraph pasted sizes via [CABOL_DEBUG_PERFORM_SIZES=1] in a
    forked child (mirrors reg_CBL86), reaped with the same compile
    bound as [compile_isolated]. *)
let paragraph_sizes ~timeout_s ~label ~source =
  let err_path = Filename.temp_file "reg_c86r_sizes_" ".txt" in
  (match Unix.fork () with
  | 0 -> (
      try
        Unix.putenv "CABOL_DEBUG_PERFORM_SIZES" "1";
        let fd =
          Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
        in
        Unix.dup2 fd Unix.stderr;
        Unix.close fd;
        ignore (compile_source ~label ~source Opt.O3);
        exit 0
      with exn ->
        (try
           let oc = open_out_bin (err_path ^ ".exn") in
           output_string oc (Printexc.to_string exn);
           close_out_noerr oc
         with Sys_error _ -> ());
        exit 1)
  | pid ->
      let deadline = Unix.gettimeofday () +. float_of_int timeout_s in
      let rec reap () =
        match Unix.waitpid [ Unix.WNOHANG ] pid with
        | 0, _ ->
            if Unix.gettimeofday () >= deadline then (
              (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
              ignore (Unix.waitpid [] pid);
              assert_failure
                (Printf.sprintf "%s: sizes probe exceeded %ds bound" label
                   timeout_s))
            else (
              Unix.sleepf 0.5;
              reap ())
        | _, status -> status
      in
      (match reap () with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure (label ^ ": sizes probe compile failed")));
  let text = read_file err_path in
  (try Sys.remove err_path with Sys_error _ -> ());
  text

(** Assert the named paragraph's pasted size exceeds the default
    shared-function budget (7000 nodes). *)
let assert_shared_at_default ~timeout_s ~label ~source ~para =
  let text = paragraph_sizes ~timeout_s ~label ~source in
  let pasted =
    let lines = String.split_on_char '\n' text in
    let prefix = Printf.sprintf "cabol-perform-size para=%s " para in
    let rec find = function
      | [] -> None
      | l :: ls -> (
          if
            String.length l > String.length prefix
            && String.sub l 0 (String.length prefix) = prefix
          then (
            match String.split_on_char ' ' l with
            | _ :: _ :: _ :: _ :: pasted :: _ -> (
                let digits =
                  String.sub pasted 7 (String.length pasted - 7)
                in
                (try Some (int_of_string digits) with _ -> None))
            | _ -> None)
          else find ls)
    in
    find lines
  in
  match pasted with
  | None -> assert_failure (label ^ ": no SIZES line for " ^ para)
  | Some n ->
      assert_bool
        (Printf.sprintf "%s: %s pasted=%d, want > 7000" label para n)
        (n > 7000)

(* Oracle: ROUNDED in an over-budget paragraph (shared path at the
   default budget): 2000 ones + 7/2 = 2003.5 rounds to 2004.
   The paragraph is asserted shared (2000 exact-chain addends are
   ~8200 pasted nodes, over the 7000-node sharing budget). The
   denominator-one fast path keeps this near classic compile cost
   (~2x the identical chain without ROUNDED at O3); every compile in
   this cell carries a 1500s bound (an unbounded run of the old shape
   spun 30+ min in textual codegen — see lane report). *)
let para_overbudget_source =
  let buf = Buffer.create 16384 in
  for i = 1 to 2000 do
    if i > 1 then Buffer.add_string buf " + ";
    Buffer.add_string buf "1"
  done;
  prog
    "       01 WS-N PIC 9(8) VALUE 0."
    (Printf.sprintf
       "       MAIN.\n\
       \           PERFORM P.\n\
       \           PERFORM P.\n\
       \           GOBACK RETURNING WS-N.\n\
       \       P.\n\
       \           COMPUTE WS-N ROUNDED = %s + 7 / 2."
       (Buffer.contents buf))

let para_overbudget_rounded _ =
  assert_shared_at_default ~timeout_s:1500 ~label:"para-overbudget-rounded"
    ~source:para_overbudget_source ~para:"P";
  check_value_budgets ~timeout_s:1500 ~label:"para-overbudget-rounded"
    ~source:para_overbudget_source ~expected:(int_result "2004")

let suite =
  "reg-CBL86-rounded"
  >::: [
         "compute-half-up" >:: compute_half_up;
         "compute-half-up-odd" >:: compute_half_up_odd;
         "compute-below-half" >:: compute_below_half;
         "compute-above-half" >:: compute_above_half;
         "compute-neg-half" >:: compute_neg_half;
         "compute-neg-half-odd" >:: compute_neg_half_odd;
         "compute-neg-below-half" >:: compute_neg_below_half;
         "compute-neg-above-half" >:: compute_neg_above_half;
         "compute-exact" >:: compute_exact;
         "compute-nested-exact" >:: compute_nested_exact;
         "compute-nested-frac" >:: compute_nested_frac;
         "compute-v-third" >:: compute_v_third;
         "compute-v-twothirds" >:: compute_v_twothirds;
         "compute-v-half-exact" >:: compute_v_half_exact;
         "compute-v-quarter" >:: compute_v_quarter;
         "compute-v-threequarters" >:: compute_v_threequarters;
         "compute-vv-eighth" >:: compute_vv_eighth;
         "compute-vv-twothirds" >:: compute_vv_twothirds;
         "compute-neg-v" >:: compute_neg_v;
         "compute-int-into-vv" >:: compute_int_into_vv;
         "compute-v99-source" >:: compute_v99_source;
         "compute-edited-zz" >:: compute_edited_zz;
         "compute-edited-eighth" >:: compute_edited_eighth;
         "compute-trailing-p" >:: compute_trailing_p;
         "compute-trailing-p-down" >:: compute_trailing_p_down;
         "compute-leading-p" >:: compute_leading_p;
         "compute-mixed-first" >:: compute_mixed_first;
         "compute-mixed-second" >:: compute_mixed_second;
         "compute-mixed-both" >:: compute_mixed_both;
         "compute-mixed-scales" >:: compute_mixed_scales;
         "compute-mixed-trunc-kept" >:: compute_mixed_trunc_kept;
         "add-aligns-scale" >:: add_aligns_scale;
         "add-v-source" >:: add_v_source;
         "add-v-half" >:: add_v_half;
         "subtract-aligns-scale" >:: subtract_aligns_scale;
         "subtract-v-half" >:: subtract_v_half;
         "size-error-boundary" >:: size_error_boundary;
         "size-fit-both" >:: size_fit_both;
         "size-notonly-trunc" >:: size_notonly_trunc;
         "size-v-overflow" >:: size_v_overflow;
         "size-v-fit" >:: size_v_fit;
         "add-size-overflow" >:: add_size_overflow;
         "subtract-size-underflow" >:: subtract_size_underflow;
         "size-mixed-overflow" >:: size_mixed_overflow;
         "dynamic-zero-flag" >:: dynamic_zero_flag;
         "dynamic-zero-noflag" >:: dynamic_zero_noflag;
         "if-rounded" >:: if_rounded;
         "loop-varying-rounded" >:: loop_varying_rounded;
         "loop-until-add" >:: loop_until_add;
         "loop-times-rounded" >:: loop_times_rounded;
         "loop-times-rounded-accum" >:: loop_times_rounded_accum;
         "para-rounded" >:: para_rounded;
         "para-loop-size-rounded" >:: para_loop_size_rounded;
         "recursive-rounded" >:: recursive_rounded;
         "rounded-bare-is-refused" >:: rounded_bare_is_refused;
         "rounded-double-is-refused" >:: rounded_double_is_refused;
         "rounded-dest-is-refused" >:: rounded_dest_is_refused;
         "rounded-field-decl-is-refused" >:: rounded_field_decl_is_refused;
         "para-overbudget-rounded" >:: para_overbudget_rounded;
       ]

let _ = run_test_tt_main suite
