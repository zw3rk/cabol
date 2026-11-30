(** Lane 86 r23 (ADDENDUM 13 (1)): recursive PERFORM is supported with
    call/return semantics and shared WORKING-STORAGE.

    Each cell compiles a small recursive-PERFORM program in-process at
    O3, O1 and O0 and evaluates the UPLC with the exact nix [pluc]
    binary, asserting the exact program value. The oracle beside each
    cell is a hand execution of the source as COBOL (shared
    WORKING-STORAGE, PERFORM runs the paragraph(s) and returns to the
    statement after the PERFORM, at any depth). Value cells
    additionally run at call budget 0 (the shared route) in a forked
    child, mirroring reg_CBL86: a cycle member always takes the shared
    call/return path, so the value must be budget-independent. The two
    refusal cells assert located diagnostics naming the cycle; the
    no-base-case cell asserts the compile succeeds and evaluation
    fails on the execution budget (never a compile hang). *)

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
      "reg_CBL86_recursive_perform requires the exact pluc binary; install \
       the nix dev shell (direnv exec) and retry"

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
    environment). Mirrors reg_CBL86. *)
let compile_isolated ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_r23_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_r23_err_" ".txt" in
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
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      match status with
      | Unix.WEXITED 0 -> read_file out_path
      | Unix.WEXITED 1 -> (
          let detail =
            try read_file err_path with Sys_error _ -> ""
          in
          assert_failure
            (Printf.sprintf "%s: isolated compile failed: %s" label detail))
      | _ ->
          assert_failure
            (Printf.sprintf "%s: isolated compile crashed" label))

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_r23_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_r23_" ".out" in
      let stderr_path = Filename.temp_file "reg_r23_" ".err" in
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

let src lines = String.concat "\n" lines ^ "\n"

let prog ws_div main_paragraphs =
  src
    [
      "       IDENTIFICATION DIVISION.";
      "       CONTRACT-ID. RECPERF.";
      "       ENVIRONMENT DIVISION.";
      "       CONFIGURATION SECTION.";
      "       COMPILER-TARGET. CARDANO-UPLC-V3.";
      "       DATA DIVISION.";
      "       WORKING-STORAGE SECTION.";
      ws_div;
      "       PROCEDURE DIVISION.";
      main_paragraphs;
      "       END CONTRACT RECPERF.";
    ]

let int_result s = Printf.sprintf "(program 1.1.0 (con integer %s))" s

let str_contains hay needle =
  let h = String.length hay and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

(** Assert the evaluated value at the default budget and at call
    budget 0 (the shared PERFORM route), each at O3 and O1, plus the
    unoptimized O0 level. A cycle member always takes the shared
    call/return path, so the value must be budget-independent. *)
let check_value_budgets ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun (level, budget) ->
      let uplc = compile_isolated ~label ~source ~budget level in
      let status, out = eval_uplc uplc spending_arg in
      assert_equal
        ~msg:(label ^ ": pluc exit (budget)")
        0 status;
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
    [ (Opt.O3, None);
      (Opt.O3, Some 0);
      (Opt.O1, None);
      (Opt.O1, Some 0);
      (Opt.O0, None) ]

(** Assert the program compiles but evaluation fails (a live cycle
    with no base case runs until the execution budget is gone). *)
let check_budget_fail ~label ~source =
  require_pluc ();
  let uplc = compile_source ~label ~source Opt.O3 in
  let status, out = eval_uplc uplc spending_arg in
  assert_bool
    (Printf.sprintf "%s: expected a budget failure, evaluated cleanly: %s"
       label out)
    (status <> 0)

(** Assert a located transform refusal whose message names [needle]
    and never the old unlocated "does not converge" text. *)
let expect_cycle_refusal ~label ~source ~needle =
  (try
     ignore (compile_source ~label ~source Opt.O3);
     assert_failure (label ^ ": expected a transform refusal, compiled")
   with Cabol_cps.Transform_error.Error err -> (
     match err with
     | Cabol_cps.Transform_error.Located (None, _) ->
         assert_failure (label ^ ": refusal is unlocated")
     | _ -> ();
         let msg = Cabol_cps.Transform_error.to_string err in
         assert_bool
           (label ^ ": refusal names " ^ needle ^ ", got: " ^ msg)
           (str_contains msg needle);
         assert_bool
           (label ^ ": refusal must not say `does not converge`, got: " ^ msg)
           (not (str_contains msg "does not converge"))))

(* ------------------------------------------------------------------ *)
(* Cells                                                              *)
(* ------------------------------------------------------------------ *)

let ws_n = "       01 N PIC 9(3) VALUE 0."
let ws_nm = ws_n ^ "\n       01 M PIC 9(3) VALUE 0."

(* User's worked example: N counts 1,2,3 down the recursion; M folds
   10 per unwind, so M = 30. Hand trace: entry 1 N=1, entry 2 N=2,
   entry 3 N=3 (3 < 3 false, M=10); unwind: M=20, M=30. *)
let user_ex ret _ =
  check_value_budgets ~label:("user-ex-" ^ ret)
    ~source:
      (prog ws_nm
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              Printf.sprintf "           GOBACK RETURNING %s." ret;
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 3 PERFORM P END-IF.";
              "           ADD 10 TO M.";
            ]))
    ~expected:(int_result (if ret = "N" then "3" else "30"))

(* Depth-3 self-recursion under IF: entries see N=1,2,3. *)
let self_if_depth3 _ =
  check_value_budgets ~label:"self-if-depth3"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 3 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "3")

(* Depth-0 control: the N < 1 guard never fires, single entry N=1. *)
let self_if_depth0 _ =
  check_value_budgets ~label:"self-if-depth0"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 1 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "1")

(* Self-recursion with one EVALUATE arm per depth; WHEN OTHER stops. *)
let self_evaluate _ =
  check_value_budgets ~label:"self-evaluate"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           EVALUATE N";
              "             WHEN 1";
              "               PERFORM P";
              "             WHEN 2";
              "               PERFORM P";
              "             WHEN OTHER";
              "               CONTINUE";
              "           END-EVALUATE.";
            ]))
    ~expected:(int_result "3")

(* EVALUATE with the stop in WHEN 3 and the call in WHEN OTHER. *)
let evaluate_guarded_self _ =
  check_value_budgets ~label:"evaluate-guarded-self"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           EVALUATE N";
              "             WHEN 3";
              "               CONTINUE";
              "             WHEN OTHER";
              "               PERFORM P";
              "           END-EVALUATE.";
            ]))
    ~expected:(int_result "3")

(* Mutual recursion with both IF arms taken across levels: P THEN ->
   R, P ELSE -> S. P1 (N=1) takes THEN to R1 (N=11) back to P2 (N=12)
   which takes ELSE to S1 (N=112). *)
let mutual_under_if_both_arms _ =
  check_value_budgets ~label:"mutual-under-if-both-arms"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N = 1 PERFORM R ELSE PERFORM S END-IF.";
              "       R.";
              "           ADD 10 TO N.";
              "           PERFORM P.";
              "       S.";
              "           ADD 100 TO N.";
            ]))
    ~expected:(int_result "112")

(* Mutual P <-> R where P opens with a test-before UNTIL loop; the
   loop zero-trips on re-entry (N already >= 2), so the cycle still
   ends in R: P1 trips N=1,2 then R1 N=12 then P2 zero-trips. *)
let until_guarded_mutual _ =
  check_value_budgets ~label:"until-guarded-mutual"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           PERFORM UNTIL N >= 2";
              "             ADD 1 TO N";
              "           END-PERFORM.";
              "           IF N < 5 PERFORM R END-IF.";
              "       R.";
              "           ADD 10 TO N.";
              "           IF N < 15 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "12")

(* Mutual 2-cycle P <-> R: P1 N=1, R1 N=11, P2 N=12 (12 < 4 false). *)
let mutual_2cycle _ =
  check_value_budgets ~label:"mutual-2cycle"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 4 PERFORM R END-IF.";
              "       R.";
              "           ADD 10 TO N.";
              "           IF N < 20 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "12")

(* Mutual 3-cycle P -> R -> S -> P: six visits, N=6 stops the cycle. *)
let mutual_3cycle _ =
  check_value_budgets ~label:"mutual-3cycle"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 6 PERFORM R END-IF.";
              "       R.";
              "           ADD 1 TO N.";
              "           IF N < 6 PERFORM S END-IF.";
              "       S.";
              "           ADD 1 TO N.";
              "           IF N < 6 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "6")

(* PERFORM P THRU R where R PERFORMs P under a guard: the range runs
   P (N=1), Q (N=11), R; the bare PERFORM P runs P's body only
   (N=12) and returns to R. *)
let thru_into_cycle _ =
  check_value_budgets ~label:"thru-into-cycle"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P THRU R.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "       Q.";
              "           ADD 10 TO N.";
              "       R.";
              "           IF N < 12 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "12")

(* PERFORM P THRU S spanning a 2-cycle R <-> S mid-range: P runs
   (N=1); outer R PERFORMs S once (Sa: N=11) which PERFORMs R once
   (Ra declines, 11 < 3 false); outer S runs (N=21, Rb declines);
   Q never runs (1021 would prove it did). *)
let thru_range_crossing_cycle _ =
  check_value_budgets ~label:"thru-range-crossing-cycle"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P THRU S.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "       R.";
              "           IF N < 3 PERFORM S END-IF.";
              "       S.";
              "           ADD 10 TO N.";
              "           IF N < 25 PERFORM R END-IF.";
              "       Q.";
              "           ADD 1000 TO N.";
            ]))
    ~expected:(int_result "21")

(* Test-before PERFORM UNTIL driving recursive P: the recursion bites
   only in the first trip (N=1,2); the second trip adds N=3. *)
let perform_until_of_recursive _ =
  check_value_budgets ~label:"perform-until-of-recursive"
    ~source:
      (prog ("       01 N PIC 9(3) VALUE 0.\n       01 I PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM UNTIL I >= 2";
              "             PERFORM P";
              "             ADD 1 TO I";
              "           END-PERFORM.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 2 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "3")

(* PERFORM 3 TIMES driving recursive P: trips add N=1,2 then N=3,4. *)
let perform_times_of_recursive _ =
  check_value_budgets ~label:"perform-times-of-recursive"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM 3 TIMES";
              "             PERFORM P";
              "           END-PERFORM.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 2 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "4")

(* PERFORM VARYING driving recursive P: K=1 trip adds N=1,2; K=2
   trip adds N=3. *)
let perform_varying_of_recursive _ =
  check_value_budgets ~label:"perform-varying-of-recursive"
    ~source:
      (prog ("       01 N PIC 9(3) VALUE 0.\n       01 K PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2";
              "             PERFORM P";
              "           END-PERFORM.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 2 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "3")

(* PERFORM VARYING counter K read inside recursive P: the shared
   counter is visible at every depth (K=1 folds three +1s to N=3;
   K=2 adds 2; K=3 adds 3; N=9). *)
let varying_counter_shared _ =
  check_value_budgets ~label:"varying-counter-shared"
    ~source:
      (prog ("       01 N PIC 9(3) VALUE 0.\n       01 K PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 3";
              "             PERFORM P";
              "           END-PERFORM.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD K TO N.";
              "           IF N < 4 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "9")

(* Shared WORKING-STORAGE countdown: C=5 gives five entries, N=5 and
   M=50 on the side; the C=0 entry stops the guard. *)
let counter_ws _ =
  check_value_budgets ~label:"counter-ws"
    ~source:
      (prog
         ("       01 N PIC 9(3) VALUE 0.\n"
        ^ "       01 M PIC 9(3) VALUE 0.\n       01 C PIC 9(3) VALUE 5.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           ADD 10 TO M.";
              "           COMPUTE C = C - 1.";
              "           IF C > 0 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "5")

(* Factorial-like accumulation on shared WS: F folds 1*4*3*2 = 24
   while D counts 4,3,2 down to 1. No per-call locals exist. *)
let accum_ws _ =
  check_value_budgets ~label:"accum-ws"
    ~source:
      (prog
         ("       01 F PIC 9(3) VALUE 1.\n       01 D PIC 9(3) VALUE 4.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING F.";
              "       P.";
              "           COMPUTE F = F * D.";
              "           COMPUTE D = D - 1.";
              "           IF D > 1 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "24")

(* Depth ladder: countdown to C=0 at depths 1, 5, 10 and 20. *)
let countdown depth _ =
  check_value_budgets ~label:(Printf.sprintf "countdown-%d" depth)
    ~source:
      (prog
         ("       01 N PIC 9(3) VALUE 0.\n       01 C PIC 9(3) VALUE "
         ^ string_of_int depth
         ^ ".")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           COMPUTE C = C - 1.";
              "           IF C > 0 PERFORM P END-IF.";
            ]))
    ~expected:(int_result (string_of_int depth))

(* Dead cycle T <-> U never PERFORMed: performed P returns to MAIN
   instead of falling through, so N=3. *)
let dead_cycle _ =
  check_value_budgets ~label:"dead-cycle"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 3 PERFORM P END-IF.";
              "       T.";
              "           PERFORM U.";
              "       U.";
              "           PERFORM T.";
            ]))
    ~expected:(int_result "3")

(* Live cycle with no base case: compiles, then evaluation runs until
   the execution budget is gone (never a compile hang). *)
let no_base_case _ =
  check_budget_fail ~label:"no-base-case"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           PERFORM P.";
            ]))

(* ADD with ON SIZE ERROR inside self-recursive P: nine ADDs succeed
   (N=1..9, NOT arm CONTINUEs, G=0 recurses); the tenth overflows
   PIC 9(1) so the arm PERFORMs Q once (F=7, G=1) and the unwind
   guards all fail. *)
let onsizeerror_recursive _ =
  check_value_budgets ~label:"onsizeerror-recursive"
    ~source:
      (prog
         ("       01 N PIC 9(1) VALUE 0.\n"
        ^ "       01 F PIC 9(3) VALUE 0.\n       01 G PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING F.";
              "       P.";
              "           ADD 1 TO N ON SIZE ERROR PERFORM Q NOT ON SIZE ERROR \
               CONTINUE END-ADD.";
              "           IF G = 0 PERFORM P END-IF.";
              "       Q.";
              "           IF G = 0";
              "             ADD 7 TO F";
              "           END-IF.";
              "           MOVE 1 TO G.";
            ]))
    ~expected:(int_result "7")

(* ON SIZE ERROR body PERFORMs a cycle member: R is self-recursive
   (R -> R). Nine P entries fit (NOT arm CONTINUEs); the tenth
   overflows so the arm runs R twice (F=10, F=20, guard fails, G=1)
   and the unwind guards all fail. *)
let onsizeerror_on_calls_cycler _ =
  check_value_budgets ~label:"onsizeerror-on-calls-cycler"
    ~source:
      (prog
         ("       01 N PIC 9(1) VALUE 0.\n"
        ^ "       01 F PIC 9(3) VALUE 0.\n       01 G PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING F.";
              "       P.";
              "           ADD 1 TO N ON SIZE ERROR PERFORM R NOT ON SIZE ERROR \
               CONTINUE END-ADD.";
              "           IF G = 0 PERFORM P END-IF.";
              "       R.";
              "           ADD 10 TO F.";
              "           IF F < 20 PERFORM R END-IF.";
              "           MOVE 1 TO G.";
            ]))
    ~expected:(int_result "20")

(* NOT ON SIZE ERROR body PERFORMs a cycle member: entry 1 runs R
   twice nested (F=10, F=20); entries 2..9 run R once each
   (F=30..100); the tenth ADD overflows so the ON arm sets G=1 and
   the unwind ends. *)
let onsizeerror_not_on_calls_cycler _ =
  check_value_budgets ~label:"onsizeerror-not-on-calls-cycler"
    ~source:
      (prog
         ("       01 N PIC 9(1) VALUE 0.\n"
        ^ "       01 F PIC 9(3) VALUE 0.\n       01 G PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING F.";
              "       P.";
              "           ADD 1 TO N ON SIZE ERROR MOVE 1 TO G NOT ON SIZE ERROR \
               PERFORM R END-ADD.";
              "           IF G = 0 PERFORM P END-IF.";
              "       R.";
              "           ADD 10 TO F.";
              "           IF F < 20 PERFORM R END-IF.";
            ]))
    ~expected:(int_result "100")

(* ON SIZE ERROR body PERFORMs into a nested mutual cycle: T <-> U.
   The tenth P entry overflows so the arm runs T once (F=1), U once
   (F=11), T again (F=12, guard fails, G=1); the unwind guards fail. *)
let onsizeerror_on_calls_mutual_cycle _ =
  check_value_budgets ~label:"onsizeerror-on-calls-mutual-cycle"
    ~source:
      (prog
         ("       01 N PIC 9(1) VALUE 0.\n"
        ^ "       01 F PIC 9(3) VALUE 0.\n       01 G PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING F.";
              "       P.";
              "           ADD 1 TO N ON SIZE ERROR PERFORM T NOT ON SIZE ERROR \
               CONTINUE END-ADD.";
              "           IF G = 0 PERFORM P END-IF.";
              "       T.";
              "           ADD 1 TO F.";
              "           IF F < 3 PERFORM U END-IF.";
              "           MOVE 1 TO G.";
              "       U.";
              "           ADD 10 TO F.";
              "           IF F < 33 PERFORM T END-IF.";
            ]))
    ~expected:(int_result "12")

(* ON SIZE ERROR body PERFORMS a THRU range into a cycle: T THRU U
   with self-recursive T, from self-recursive P's ON arm. N starts at
   9 so the first ADD overflows; the range runs T three times (F=10,
   20, 30, guard fails) then U (G=1), so the P guard fails and P
   returns F=30. The trailing Z never runs (1030 would prove it did);
   it keeps the range end off the program end. *)
let onsizeerror_on_thru_into_cycle _ =
  check_value_budgets ~label:"onsizeerror-on-thru-into-cycle"
    ~source:
      (prog
         ("       01 N PIC 9(1) VALUE 9.\n"
        ^ "       01 F PIC 9(3) VALUE 0.\n       01 G PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING F.";
              "       P.";
              "           ADD 1 TO N ON SIZE ERROR PERFORM T THRU U NOT ON SIZE ERROR \
               CONTINUE END-ADD.";
              "           IF G = 0 PERFORM P END-IF.";
              "       T.";
              "           ADD 10 TO F.";
              "           IF F < 30 PERFORM T END-IF.";
              "       U.";
              "           MOVE 1 TO G.";
              "       Z.";
              "           ADD 1000 TO F.";
            ]))
    ~expected:(int_result "30")

(* SEARCH whose WHEN arm PERFORMs self-recursive Q: the T(1)=4 match
   gates the recursion (Q counts N=1,2,3), then the SEARCH ends. *)
let search_when_recursive _ =
  check_value_budgets ~label:"search-when-recursive"
    ~source:
      (prog
         ("       01 N PIC 9(3) VALUE 0.\n"
        ^ "       01 T PIC 9 OCCURS 3 TIMES VALUE 4.\n"
        ^ "       01 T-IDX PIC 9(3) VALUE 0.")
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           SEARCH T VARYING T-IDX";
              "               WHEN T(T-IDX) = 4 PERFORM Q";
              "           END-SEARCH.";
              "       Q.";
              "           ADD 1 TO N.";
              "           IF N < 3 PERFORM Q END-IF.";
            ]))
    ~expected:(int_result "3")

(* GOBACK inside the live P -> P cycle: under call/return semantics
   it cannot abandon the PERFORM stack, so it is a located refusal
   naming the cycle (never the unlocated "does not converge"). *)
let goback_in_recursive _ =
  expect_cycle_refusal ~label:"goback-in-recursive"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 3 PERFORM P END-IF.";
              "           IF N > 2 GOBACK RETURNING N END-IF.";
            ]))
    ~needle:"PERFORM cycle (P -> P)"

(* Fallthrough check: PERFORM P where P textually precedes Q; Q must
   NOT run (101 would prove it did). *)
let fallthrough_after_perform _ =
  check_value_budgets ~label:"fallthrough-after-perform"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "       Q.";
              "           ADD 100 TO N.";
            ]))
    ~expected:(int_result "1")

(* Nested recursion with a non-cyclic outer: O drives P to 32, then
   O1 drives P again to 42. *)
let nested_recursive _ =
  check_value_budgets ~label:"nested-recursive"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM O.";
              "           GOBACK RETURNING N.";
              "       O.";
              "           ADD 1 TO N.";
              "           IF N < 2 PERFORM O END-IF.";
              "           PERFORM P.";
              "       P.";
              "           ADD 10 TO N.";
              "           IF N < 25 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "42")

(* Lane 86 r32 (review r30 B1): a checked statement inside IF (or
   EVALUATE, or with guarded arms) whose arm PERFORMs a cycle member,
   followed by another statement, must keep the outer frame's state.
   The r28 join continuation carried only the tail-read names, so the
   join body read the pre-call values of the other frame fields
   (rr02b gave 140 for the COBOL 30440). repair_joins now extends
   every lane-86 join with body-read names the arms rebind. Hand
   traces count shared WORKING-STORAGE frames: each frame runs the
   statements in order, PERFORM runs the paragraph and returns. *)
let ws_b1 =
  "       01 L PIC S9(18) VALUE 0.\n"
  ^ "       01 N PIC 9 VALUE 0.\n       01 D PIC 99 VALUE 0.\n       01 C \
     PIC 9(3) VALUE 0."

(* B1 shape 1: IF-wrapped checked ADD, both arms PERFORM P, then
   ADD 10 TO C. Frames D=1..5 recurse (N=4,8,1,5,9: the third
   overflows, ON sets N=1); D=6 skips; C=60. L =
   9*10000+6*100+60 = 90660. *)
let checked_if_both_arms_then_tail _ =
  check_value_budgets ~label:"checked-if-both-arms-then-tail"
    ~source:
      (prog ws_b1
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           COMPUTE L = N * 10000 + D * 100 + C.";
              "           GOBACK RETURNING L.";
              "       P.";
              "           ADD 1 TO D.";
              "           IF D < 6 ADD 4 TO N ON SIZE ERROR MOVE 1 TO N PERFORM P NOT ON SIZE ERROR PERFORM P END-ADD END-IF.";
              "           ADD 10 TO C.";
            ]))
    ~expected:(int_result "90660")

(* B1 shape 2: no IF; both arms guarded by IF D < 6 PERFORM P, then
   ADD 10 TO C. Frames D=1..5 recurse as above; D=6 overflows, the ON
   arm sets N=1 but the guard stops the recursion. N=1, D=6, C=60:
   L = 10660. *)
let checked_guarded_arms_then_tail _ =
  check_value_budgets ~label:"checked-guarded-arms-then-tail"
    ~source:
      (prog ws_b1
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           COMPUTE L = N * 10000 + D * 100 + C.";
              "           GOBACK RETURNING L.";
              "       P.";
              "           ADD 1 TO D.";
              "           ADD 4 TO N ON SIZE ERROR MOVE 1 TO N IF D < 6 PERFORM P END-IF NOT ON SIZE ERROR IF D < 6 PERFORM P END-IF END-ADD.";
              "           ADD 10 TO C.";
            ]))
    ~expected:(int_result "10660")

(* B1 shape 3 (rr02b): IF-wrapped checked ADD, NOT arm PERFORMs P,
   then ADD 10 TO C. Frames D=1..3 recurse (N=1,2,3); D=4 skips;
   C=40. L = 3*10000+4*100+40 = 30440. *)
let checked_if_not_arm_then_tail _ =
  check_value_budgets ~label:"checked-if-not-arm-then-tail"
    ~source:
      (prog ws_b1
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           COMPUTE L = N * 10000 + D * 100 + C.";
              "           GOBACK RETURNING L.";
              "       P.";
              "           ADD 1 TO D.";
              "           IF D < 4 ADD 1 TO N ON SIZE ERROR MOVE 9 TO N NOT ON SIZE ERROR PERFORM P END-ADD END-IF.";
              "           ADD 10 TO C.";
            ]))
    ~expected:(int_result "30440")

(* B1 shape 4: IF-wrapped checked ADD, ON arm PERFORMs P, then
   ADD 10 TO C, driven by three MAIN-LOGIC PERFORMs. D runs 1..3
   across the calls; the third call's frames recurse to D=4 with
   N=5; C=40. L = 50440. *)
let checked_if_on_arm_then_tail _ =
  check_value_budgets ~label:"checked-if-on-arm-then-tail"
    ~source:
      (prog ws_b1
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           PERFORM P.";
              "           PERFORM P.";
              "           COMPUTE L = N * 10000 + D * 100 + C.";
              "           GOBACK RETURNING L.";
              "       P.";
              "           ADD 1 TO D.";
              "           IF D < 6 ADD 4 TO N ON SIZE ERROR MOVE 1 TO N PERFORM P END-ADD END-IF.";
              "           ADD 10 TO C.";
            ]))
    ~expected:(int_result "50440")

(* B1 shape 5: EVALUATE-wrapped checked COMPUTE, NOT arm PERFORMs P,
   then ADD 10 TO C. Same frame walk as shape 3: L = 30440. *)
let checked_evaluate_not_arm_then_tail _ =
  check_value_budgets ~label:"checked-evaluate-not-arm-then-tail"
    ~source:
      (prog ws_b1
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           COMPUTE L = N * 10000 + D * 100 + C.";
              "           GOBACK RETURNING L.";
              "       P.";
              "           ADD 1 TO D.";
              "           EVALUATE TRUE WHEN D < 4 COMPUTE N = N + 1 ON SIZE ERROR MOVE 9 TO N NOT ON SIZE ERROR PERFORM P END-COMPUTE WHEN OTHER CONTINUE END-EVALUATE.";
              "           ADD 10 TO C.";
            ]))
    ~expected:(int_result "30440")

(* PERFORM the same recursive P twice: the N < 2 recursion bites
   only in the first call (N=1,2); the second call adds N=3. *)
let double_perform_same_recursive _ =
  check_value_budgets ~label:"double-perform-same-recursive"
    ~source:
      (prog ws_n
         (src
            [
              "       MAIN-LOGIC.";
              "           PERFORM P.";
              "           PERFORM P.";
              "           GOBACK RETURNING N.";
              "       P.";
              "           ADD 1 TO N.";
              "           IF N < 2 PERFORM P END-IF.";
            ]))
    ~expected:(int_result "3")

let suite =
  "reg_CBL86_recursive_perform"
  >::: [
         "user-ex-n" >:: user_ex "N";
         "user-ex-m" >:: user_ex "M";
         "self-if-depth3" >:: self_if_depth3;
         "self-if-depth0" >:: self_if_depth0;
         "self-evaluate" >:: self_evaluate;
         "evaluate-guarded-self" >:: evaluate_guarded_self;
         "mutual-2cycle" >:: mutual_2cycle;
         "mutual-3cycle" >:: mutual_3cycle;
         "mutual-under-if-both-arms" >:: mutual_under_if_both_arms;
         "until-guarded-mutual" >:: until_guarded_mutual;
         "thru-into-cycle" >:: thru_into_cycle;
         "thru-range-crossing-cycle" >:: thru_range_crossing_cycle;
         "perform-until-of-recursive" >:: perform_until_of_recursive;
         "perform-times-of-recursive" >:: perform_times_of_recursive;
         "perform-varying-of-recursive" >:: perform_varying_of_recursive;
         "varying-counter-shared" >:: varying_counter_shared;
         "counter-ws" >:: counter_ws;
         "accum-ws" >:: accum_ws;
         "countdown-1" >:: countdown 1;
         "countdown-5" >:: countdown 5;
         "countdown-10" >:: countdown 10;
         "countdown-20" >:: countdown 20;
         "dead-cycle" >:: dead_cycle;
         "no-base-case" >:: no_base_case;
         "onsizeerror-recursive" >:: onsizeerror_recursive;
         "onsizeerror-on-calls-cycler" >:: onsizeerror_on_calls_cycler;
         "onsizeerror-not-on-calls-cycler" >:: onsizeerror_not_on_calls_cycler;
         "onsizeerror-on-calls-mutual-cycle"
         >:: onsizeerror_on_calls_mutual_cycle;
         "onsizeerror-on-thru-into-cycle" >:: onsizeerror_on_thru_into_cycle;
         "search-when-recursive" >:: search_when_recursive;
         "goback-in-recursive" >:: goback_in_recursive;
         "fallthrough-after-perform" >:: fallthrough_after_perform;
         "nested-recursive" >:: nested_recursive;
         "double-perform-same-recursive" >:: double_perform_same_recursive;
         "checked-if-both-arms-then-tail" >:: checked_if_both_arms_then_tail;
         "checked-guarded-arms-then-tail" >:: checked_guarded_arms_then_tail;
         "checked-if-not-arm-then-tail" >:: checked_if_not_arm_then_tail;
         "checked-if-on-arm-then-tail" >:: checked_if_on_arm_then_tail;
         "checked-evaluate-not-arm-then-tail"
         >:: checked_evaluate_not_arm_then_tail;
       ]

let () = run_test_tt_main suite
