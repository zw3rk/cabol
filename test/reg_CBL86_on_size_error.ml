(** Lane 86 (user decision 2026-11-13: ON SIZE ERROR follows COBOL).

    Value cells for checked arithmetic: ADD / SUBTRACT / COMPUTE with
    ON SIZE ERROR and/or NOT ON SIZE ERROR. Each cell compiles
    in-process at O3 (default), O1 and O0 and evaluates the UPLC with
    the exact nix [pluc] binary, asserting the exact program value.
    Loop and performed-paragraph cells additionally run at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] (shared path) in a forked
    child, mirroring reg_CBL58; the over-budget paragraph cell also
    asserts its pasted size above the default shared-function budget
    via [CABOL_DEBUG_PERFORM_SIZES=1].

    Decided rule (see the report): the result is checked against each
    receiving field's PIC (integer digits, sign; an unsigned PIC
    rejects a negative result); on overflow the field keeps its old
    value and the ON body runs, else the value stores and the NOT body
    runs. DIVIDE by zero with the clause is a size error (hoisted
    divisor checks); without the clause it keeps today's fault.
    Statements without the clause are untouched (tracked-source sweep
    in the lane report). CABOL has no MULTIPLY/DIVIDE statements, no
    GIVING and no ROUNDED phrase: `COMPUTE WS-N ROUNDED = ...` parses
    ROUNDED as a second receiving field (cell rounded-word). *)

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
      "reg_CBL86_on_size_error requires the exact pluc binary; install the \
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
    environment). Mirrors reg_CBL58. *)
let compile_isolated ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_c86_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c86_err_" ".txt" in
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
             (fun () -> output_string oc (Printexc.to_string exn))
         with Sys_error _ -> ());
        exit 1)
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

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_c86_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c86_" ".out" in
      let stderr_path = Filename.temp_file "reg_c86_" ".err" in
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
    \       CONTRACT-ID. SIZE86.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
     %s\n\
    \       PROCEDURE DIVISION.\n\
     %s\n\
    \       END CONTRACT SIZE86.\n"
    ws_division main_paragraphs

(** Assert the evaluated value at O3, O1 and O0 (r1(d): default,
    -O1 and the unoptimized level). *)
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
    [ (Opt.O3, None); (Opt.O3, Some 0); (Opt.O1, None); (Opt.O1, Some 0) ]

(** Paragraph pasted sizes via [CABOL_DEBUG_PERFORM_SIZES=1] in a
    forked child (OUnit2 fails tests that mutate their own env). *)
let paragraph_sizes ~label ~source =
  let err_path = Filename.temp_file "reg_c86_sizes_" ".txt" in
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
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure (label ^ ": sizes probe compile failed")));
  let text = read_file err_path in
  (try Sys.remove err_path with Sys_error _ -> ());
  text

(** Assert the named paragraph's pasted size exceeds the default
    shared-function budget (7000 nodes), i.e. it is shared even at
    the default budget. *)
let assert_shared_at_default ~label ~source ~para =
  let text = paragraph_sizes ~label ~source in
  let pasted =
    let lines = String.split_on_char '\n' text in
    let prefix = Printf.sprintf "cabol-perform-size para=%s " para in
    let rec find = function
      | [] -> None
      | l :: ls -> (
          let n = String.length prefix in
          if String.length l > n && String.sub l 0 n = prefix then (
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

(** A malformed source next to an accept cell must be a located
    syntax refusal (r1(e)). *)
let expect_syntax_error ~label ~source =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Ok _ -> assert_failure (label ^ ": malformed source parsed")
  | Error _ -> ()

(* ------------------------------------------------------------------ *)
(* Cells                                                              *)
(* ------------------------------------------------------------------ *)

let ws_nf = "       01 WS-N PIC 9(3) VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
let int_result s = Printf.sprintf "(program 1.1.0 (con integer %s))" s
let data_result s = Printf.sprintf "(program 1.1.0 (con data %s))" s

let str_contains hay needle =
  let h = String.length hay and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0

(** A with-clause-free program BASE refuses must be refused identically:
    the CPS transform raises [Transform_error.Error]; assert the
    diagnostic needle (e.g. "[CBL-85]"). *)
let expect_transform_error ~label ~source ~needle =
  (try
     ignore (compile_source ~label ~source Opt.O3);
     assert_failure (label ^ ": expected a transform refusal, compiled")
   with Cabol_cps.Transform_error.Error err ->
     let msg = Cabol_cps.Transform_error.to_string err in
     assert_bool
       (label ^ ": refusal mentions " ^ needle ^ ", got: " ^ msg)
       (str_contains msg needle))

(* ADD fit: 0 + 1 into 9(3) stores and runs NOT ON SIZE ERROR. *)
let add_fit _ =
  check_value ~label:"add-fit"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
          ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "1")

(* ADD overflow: 999 + 1 into 9(3) leaves N at 999 and runs ON. *)
let add_overflow _ =
  check_value ~label:"add-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
          ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "999")

(* ADD overflow flag: the ON body ran (F = 7), the NOT body did not. *)
let add_overflow_flag _ =
  check_value ~label:"add-overflow-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
          ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* ADD boundary: 998 + 1 = 999 exactly fits 9(3). *)
let add_boundary_exact _ =
  check_value ~label:"add-boundary-exact"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 998.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
          ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "999")

(* SUBTRACT fit. *)
let subtract_fit _ =
  check_value ~label:"subtract-fit"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 10.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 6 FROM WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "4")

(* SUBTRACT unsigned negative: 0 - 1 into 9(3) is a size error. *)
let subtract_unsigned_negative _ =
  check_value ~label:"subtract-unsigned-negative"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* SUBTRACT signed fit: 0 - 1 into S9(3) stores -1. *)
let subtract_signed_fit _ =
  check_value ~label:"subtract-signed-fit"
    ~source:
      (prog
         "       01 WS-N PIC S9(3) VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 1 FROM WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "-1")

(* SUBTRACT signed overflow: 0 - 1000 needs 4 digits. *)
let subtract_signed_overflow _ =
  check_value ~label:"subtract-signed-overflow"
    ~source:
      (prog
         "       01 WS-N PIC S9(3) VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           SUBTRACT 1000 FROM WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-SUBTRACT.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* COMPUTE fit. *)
let compute_fit _ =
  check_value ~label:"compute-fit"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           COMPUTE WS-N = 5 * 6 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "30")

(* COMPUTE overflow. *)
let compute_overflow _ =
  check_value ~label:"compute-overflow"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           COMPUTE WS-N = 500 * 6 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* COMPUTE multi-receiver, one overflowing: A fits and stores, B keeps
   its old value, the ON body runs. *)
let compute_multi_partial _ =
  check_value ~label:"compute-multi-partial"
    ~source:
      (prog
         "       01 WS-A PIC 9(3) VALUE 0.\n\
         \       01 WS-B PIC 9(2) VALUE 5.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A WS-B = 500 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-A.")
    ~expected:(int_result "500")

let compute_multi_partial_b _ =
  check_value ~label:"compute-multi-partial-b"
    ~source:
      (prog
         "       01 WS-A PIC 9(3) VALUE 0.\n\
         \       01 WS-B PIC 9(2) VALUE 5.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A WS-B = 500 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-B.")
    ~expected:(int_result "5")

let compute_multi_partial_f _ =
  check_value ~label:"compute-multi-partial-f"
    ~source:
      (prog
         "       01 WS-A PIC 9(3) VALUE 0.\n\
         \       01 WS-B PIC 9(2) VALUE 5.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-A WS-B = 500 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* COMPUTE multi-receiver, all fitting: both store, NOT runs. *)
let compute_multi_fit _ =
  check_value ~label:"compute-multi-fit"
    ~source:
      (prog
         "       01 WS-A PIC 9(3) VALUE 0.\n\
         \       01 WS-B PIC 9(2) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 9."
         "       MAIN.\n\
         \           COMPUTE WS-A WS-B = 42 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "1")

(* DIVIDE by zero (dynamic divisor): size error, N unchanged. *)
let divide_dynamic_zero _ =
  check_value ~label:"divide-dynamic-zero"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 5.\n\
         \       01 WS-D PIC 9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let divide_dynamic_zero_n _ =
  check_value ~label:"divide-dynamic-zero-n"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 5.\n\
         \       01 WS-D PIC 9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "5")

(* DIVIDE by zero (literal divisor): STMT002 is skipped with the
   clause; runtime size error. *)
let divide_literal_zero _ =
  check_value ~label:"divide-literal-zero"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 5.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 7 / 0 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* DIVIDE nonzero still divides (quotient truncates toward zero). *)
let divide_fit _ =
  check_value ~label:"divide-fit"
    ~source:
      (prog
         "       01 WS-N PIC S9(8) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = -7 / 2 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "-3")

(* Lane 86 r2 (review r1 nonblocking): 1/1 is a fitting division —
   stores 1 and runs NOT (executable value, not a compile pin). *)
let divide_one_by_one _ =
  check_value ~label:"divide-one-by-one"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 1 / 1 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "1")

(* Lane 86 r2 (review r1 nonblocking): -1/0 is a zero-divisor size
   error — runs ON, leaves the receiver (executable value). *)
let divide_neg_one_by_zero _ =
  check_value ~label:"divide-neg-one-by-zero"
    ~source:
      (prog
         "       01 WS-N PIC S9(8) VALUE 5.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = -1 / 0 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* NOT ONLY, fitting: stores and runs NOT. *)
let not_only_fit _ =
  check_value ~label:"not-only-fit"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           ADD 1 TO WS-N NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "1")

(* NOT ONLY, overflowing: NOT body skipped, field stores the truncated
   value (1000 mod 1000 = 0 into PIC 9(3)); F stays 0. *)
let not_only_overflow _ =
  check_value ~label:"not-only-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "0")

(* ON ONLY, fitting: stores (NOT absent). *)
let on_only_fit _ =
  check_value ~label:"on-only-fit"
    ~source:
      (prog ws_nf
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "1")

(* ON ONLY, overflowing: field unchanged, ON runs. *)
let on_only_overflow _ =
  check_value ~label:"on-only-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* Nested handlers: the outer ON body marks F then runs an inner
   checked COMPUTE that overflows (M unchanged, inner NOT skipped). *)
let nested_handlers _ =
  check_value ~label:"nested-handlers"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n\
         \       01 WS-M PIC 9(2) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F COMPUTE WS-M \
          = 1000 NOT ON SIZE ERROR MOVE 2 TO WS-F END-COMPUTE END-ADD.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let nested_handlers_m _ =
  check_value ~label:"nested-handlers-m"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n\
         \       01 WS-M PIC 9(2) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F COMPUTE WS-M \
          = 1000 NOT ON SIZE ERROR MOVE 2 TO WS-F END-COMPUTE END-ADD.\n\
         \           GOBACK RETURNING WS-M.")
    ~expected:(int_result "0")

(* Loop: checked ADD inside PERFORM VARYING, all fitting. *)
let loop_fit _ =
  check_value ~label:"loop-fit"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0."
         "       MAIN.\n\
         \           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5 ADD 100 \
          TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO \
          WS-F END-ADD END-PERFORM.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "500")

(* Loop with overflow on iterations 10-11: stores skipped, N stays at
   900. Handler-only writes are iteration-local in loops (the loop
   threading carries direct destinations only — pre-existing design,
   same on the historical path), so only the threaded N is pinned. *)
let loop_overflow _ =
  check_value_budgets ~label:"loop-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0."
         "       MAIN.\n\
         \           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 11 ADD 100 \
          TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO \
          WS-F END-ADD END-PERFORM.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "900")

(* Loop exit values agree across inline forms (r1(b)): UNTIL with a
   manual counter overflows on iterations 10-11, same as VARYING. *)
let loop_until_overflow _ =
  check_value_budgets ~label:"loop-until-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0."
         "       MAIN.\n\
         \           PERFORM UNTIL WS-I > 11 ADD 1 TO WS-I ADD 100 TO WS-N ON \
          SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD \
          END-PERFORM.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "900")

(* PERFORM n TIMES: 11 iterations, the last two overflow. *)
let loop_times_overflow _ =
  check_value_budgets ~label:"loop-times-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           PERFORM 11 TIMES ADD 100 TO WS-N ON SIZE ERROR MOVE 7 \
          TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD END-PERFORM.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "900")

(* WITH TEST AFTER VARYING runs the body before the first test:
   11 iterations, the last two overflow. *)
let loop_test_after_overflow _ =
  check_value_budgets ~label:"loop-test-after-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0."
         "       MAIN.\n\
         \           PERFORM WITH TEST AFTER VARYING WS-I FROM 1 BY 1 UNTIL \
          WS-I > 11 ADD 100 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
          ERROR MOVE 1 TO WS-F END-ADD END-PERFORM.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "900")

(* Over-budget paragraph (r1(a)): BUMP2 is PERFORMed from two sites
   and its pasted size (one 1500-term COMPUTE with both handlers:
   own = pasted = 12035 stage-1 nodes, measured) sits above the
   7000-node default shared-function budget, so it is a shared
   function even at the default budget. Each call stores 1500 into
   WS-N and runs the NOT body: N = 1500, F = 1. *)
let over_budget_prog ret =
  let buf = Buffer.create 16384 in
  for i = 1 to 1500 do
    if i > 1 then Buffer.add_string buf " + ";
    Buffer.add_string buf "1"
  done;
  prog
    "       01 WS-N PIC 9(8) VALUE 0.\n\
    \       01 WS-F PIC 9 VALUE 0."
    (Printf.sprintf
       "       MAIN.\n\
       \           PERFORM BUMP2.\n\
       \           PERFORM BUMP2.\n\
       \           GOBACK RETURNING %s.\n\
       \       BUMP2.\n\
       \           COMPUTE WS-N = %s ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
        SIZE ERROR MOVE 1 TO WS-F END-COMPUTE."
       ret
       (Buffer.contents buf))

(** Value at the default budget and at call budget 0, at O3: the
    over-budget paragraph is shared on both. *)
let check_value_budgets_o3 ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun budget ->
      let uplc = compile_isolated ~label ~source ~budget Opt.O3 in
      let status, out = eval_uplc uplc spending_arg in
      assert_equal ~msg:(label ^ ": pluc exit (budget)") 0 status;
      let first =
        match String.split_on_char '\n' out with
        | h :: _ -> String.trim h
        | [] -> ""
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s (O3, budget %s): value" label
             (match budget with None -> "default" | Some n -> string_of_int n))
        expected first)
    [ None; Some 0 ]

let performed_over_budget_n _ =
  let source = over_budget_prog "WS-N" in
  assert_shared_at_default ~label:"over-budget-shared" ~source ~para:"BUMP2";
  check_value_budgets_o3 ~label:"performed-over-budget-n" ~source
    ~expected:(int_result "1500")

let performed_over_budget_f _ =
  check_value_budgets_o3 ~label:"performed-over-budget-f"
    ~source:(over_budget_prog "WS-F")
    ~expected:(int_result "1")

(* Malformed twins (r1(e)): empty ON / missing END-ADD / missing
   END-COMPUTE / empty NOT are all located syntax refusals. *)
let malformed_twins =
  [
    ( "empty-on",
      "           ADD 1 TO WS-N ON SIZE ERROR END-ADD.\n\
      \           GOBACK RETURNING WS-N." );
    ( "missing-end-add",
      "           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F.\n\
      \           GOBACK RETURNING WS-N." );
    ( "missing-end-compute",
      "           COMPUTE WS-N = 1 + 2 ON SIZE ERROR MOVE 7 TO WS-F.\n\
      \           GOBACK RETURNING WS-N." );
    ( "empty-not",
      "           ADD 1 TO WS-N NOT ON SIZE ERROR END-ADD.\n\
      \           GOBACK RETURNING WS-N." );
  ]

let malformed_twin _ =
  List.iter
    (fun (label, body) ->
      expect_syntax_error ~label:("malformed-" ^ label)
        ~source:(prog ws_nf ("       MAIN.\n" ^ body)))
    malformed_twins

(* Performed paragraph, pasted and shared: first call fits, second
   overflows. Both budgets must agree. *)
let performed_prog ret =
  prog
    "       01 WS-N PIC 9(3) VALUE 0.\n\
    \       01 WS-F PIC 9 VALUE 0.\n\
    \       01 WS-K PIC 9(3) VALUE 0."
    (Printf.sprintf
       "       MAIN.\n\
       \           MOVE 400 TO WS-K.\n\
       \           PERFORM BUMP.\n\
       \           MOVE 700 TO WS-K.\n\
       \           PERFORM BUMP.\n\
       \           GOBACK RETURNING %s.\n\
       \       BUMP.\n\
       \           ADD WS-K TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
        ERROR MOVE 1 TO WS-F END-ADD."
       ret)

let performed_bump _ =
  check_value_budgets ~label:"performed-bump"
    ~source:(performed_prog "WS-N")
    ~expected:(int_result "400")

let performed_bump_flag _ =
  check_value_budgets ~label:"performed-bump-flag"
    ~source:(performed_prog "WS-F")
    ~expected:(int_result "7")

(* Wide receiver (chunk path, > 18 digits): S9(19) factors can exceed
   10^36 - 1 ((2e18)^2 = 4e36); S9(18) factors cannot. *)
let comp5_wide_overflow _ =
  check_value ~label:"comp5-wide-overflow"
    ~source:
      (prog
         "       01 WS-N PIC S9(36) USAGE COMP-5 VALUE 0.\n\
         \       01 WS-B PIC S9(19) USAGE COMP-5 VALUE 2000000000000000000.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-B * WS-B ON SIZE ERROR MOVE 7 TO WS-F \
          NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* Wide receiver fitting: the same square into S9(72) stores. *)
let comp5_wide_fit _ =
  check_value ~label:"comp5-wide-fit"
    ~source:
      (prog
         "       01 WS-N PIC S9(72) USAGE COMP-5 VALUE 0.\n\
         \       01 WS-B PIC S9(19) USAGE COMP-5 VALUE 2000000000000000000.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-B * WS-B ON SIZE ERROR MOVE 7 TO WS-F \
          NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "4000000000000000000000000000000000000")

(* PIC with decimals: the integer part is what overflows. *)
let vpic_overflow _ =
  check_value ~label:"vpic-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(3)V99 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 12345 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let vpic_fit _ =
  check_value ~label:"vpic-fit"
    ~source:
      (prog
         "       01 WS-N PIC 9(3)V99 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 123 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "123")

(* PIC repetition counts the preceding symbol only (COBOL picture
   rules, lane 86 r2 review r1 B4): 99(3) is four digit positions,
   like 9(4); 9(2)9(3) is five; S9(3) is three signed. *)
let pic_repeat_overflow _ =
  check_value ~label:"pic-repeat-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 99(3) VALUE 5.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 10000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let pic_repeat_boundary _ =
  check_value ~label:"pic-repeat-boundary"
    ~source:
      (prog
         "       01 WS-N PIC 99(3) VALUE 5.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 9999 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "1")

let pic_repeat_mixed_overflow _ =
  check_value ~label:"pic-repeat-mixed-overflow"
    ~source:
      (prog
         "       01 WS-N PIC 9(2)9(3) VALUE 5.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 100000 ON SIZE ERROR MOVE 7 TO WS-F NOT \
          ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let pic_repeat_mixed_boundary _ =
  check_value ~label:"pic-repeat-mixed-boundary"
    ~source:
      (prog
         "       01 WS-N PIC 9(2)9(3) VALUE 5.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 99999 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "1")

let pic_repeat_signed_overflow _ =
  check_value ~label:"pic-repeat-signed-overflow"
    ~source:
      (prog
         "       01 WS-N PIC S9(3) VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = -1000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let pic_repeat_signed_boundary _ =
  check_value ~label:"pic-repeat-signed-boundary"
    ~source:
      (prog
         "       01 WS-N PIC S9(3) VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = -999 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "1")

let pic_repeat_unsigned_negative _ =
  check_value ~label:"pic-repeat-unsigned-negative"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = -1 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* USAGE DATA receivers with division: no PIC bound exempts the
   capacity check, but a zero divisor is still a size error with the
   clause present (lane 86 r2 review r1 B5). *)
let data_zero_guard _ =
  check_value ~label:"data-zero-guard"
    ~source:
      (prog
         "       01 WS-D USAGE DATA.\n       01 WS-E USAGE DATA.\n\
         \       01 WS-Z PIC 9 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-D WS-E = 7 / WS-Z ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let data_zero_guard_single _ =
  check_value ~label:"data-zero-guard-single"
    ~source:
      (prog
         "       01 WS-D USAGE DATA.\n       01 WS-Z PIC 9 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-D = 7 / WS-Z ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

(* USAGE DATA receivers, nonzero divisor: stores, NOT runs. *)
let data_nonzero_fit _ =
  check_value ~label:"data-nonzero-fit"
    ~source:
      (prog
         "       01 WS-D USAGE DATA.\n       01 WS-Z PIC 9 VALUE 2.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-D = 7 / WS-Z ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "1")

(* USAGE DATA receiver: not PIC-bounded, always stores, NOT runs. *)
let usage_data_receiver _ =
  check_value ~label:"usage-data-receiver"
    ~source:
      (prog
         "       01 WS-D USAGE DATA.\n       01 WS-N PIC 9(8) VALUE 5."
         "       MAIN.\n\
         \           COMPUTE WS-D = 1000000 ON SIZE ERROR MOVE 7 TO WS-N NOT \
          ON SIZE ERROR MOVE 1 TO WS-N END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "1")

(* ROUNDED is not a phrase: it parses as a second receiving field. *)
let rounded_word_is_target _ =
  check_value ~label:"rounded-word-is-target"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 5 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "2")

(* DIVIDE by zero without the clause keeps today's fault. *)
let divide_zero_no_clause_faults _ =
  require_pluc ();
  let source =
    prog
      "       01 WS-N PIC S9(8) VALUE 0.\n       01 WS-D PIC 9 VALUE 0."
      "       MAIN.\n\
      \           COMPUTE WS-N = 7 / WS-D.\n\
      \           GOBACK RETURNING WS-N."
  in
  let uplc = compile_source ~label:"div-zero-no-clause" ~source Opt.O3 in
  let status, out = eval_uplc uplc spending_arg in
  assert_bool
    "divide by zero without the clause must fault"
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

(* NOT-only with literal /0: clause present, so no STMT002 — runtime
   size error, NOT skipped, F unchanged. *)
let stmt002_not_only_runtime _ =
  let source =
    prog
      "       01 WS-N PIC 9(3) VALUE 5.\n       01 WS-F PIC 9 VALUE 0."
      "       MAIN.\n\
      \           COMPUTE WS-N = 7 / 0 NOT ON SIZE ERROR MOVE 1 TO WS-F \
       END-COMPUTE.\n\
      \           GOBACK RETURNING WS-F."
  in
  (* NOT-only IS a clause: STMT002 is skipped, runtime size error. *)
  check_value ~label:"stmt002-not-only-clause" ~source
    ~expected:(int_result "0")

(* STMT002 still fires for a bare literal /0 … *)
let vprog body =
  prog
    "       01 WS-N PIC 9(3) VALUE 5.\n       01 WS-F PIC 9 VALUE 0."
    ("       MAIN.\n" ^ body)

let validate_diags source =
  match Parse.parse_string ~filename:"cbl86.cabol" source with
  | Error e -> assert_failure ("parse: " ^ Parse.format_error e)
  | Ok p -> (
      match Cabol_validation.Validator.validate_program p with
      | Cabol_validation.Validator.Valid -> []
      | Cabol_validation.Validator.Invalid errors ->
          List.map
            (fun (e : Cabol_validation.Validator.validation_error) ->
              e.code ^ ":" ^ e.message)
            errors)

let has_code diags code =
  List.exists
    (fun d ->
      let n = String.length code and h = String.length d in
      let rec go i =
        if i + n > h then false
        else if String.sub d i n = code then true
        else go (i + 1)
      in
      go 0)
    diags

let stmt002_bare _ =
  let diags =
    validate_diags
      (vprog
         "           COMPUTE WS-N = 7 / 0.\n           GOBACK RETURNING WS-N.")
  in
  assert_bool
    ("bare literal /0 must report STMT002, got: " ^ String.concat ";" diags)
    (has_code diags "STMT002")

(* … and is skipped when either clause is present (runtime size error). *)
let stmt002_with_clause _ =
  let diags =
    validate_diags
      (vprog
         "           COMPUTE WS-N = 7 / 0 ON SIZE ERROR MOVE 7 TO WS-F \
          END-COMPUTE.\n\
         \           GOBACK RETURNING WS-F.")
  in
  assert_bool
    ("clause literal /0 must not report STMT002, got: "
   ^ String.concat ";" diags)
    (not (has_code diags "STMT002"))

(* Array element receiver: literal index, overflow leaves it. *)
let array_receiver _ =
  check_value ~label:"array-receiver"
    ~source:
      (prog
         "       01 WS-A PIC 9(2) OCCURS 2 TIMES VALUE 99.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-A (1) ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           GOBACK RETURNING WS-F.")
    ~expected:(int_result "7")

let suite =
  "cbl86-on-size-error"
  >::: [
         "add-fit" >:: add_fit;
         "add-overflow" >:: add_overflow;
         "add-overflow-flag" >:: add_overflow_flag;
         "add-boundary-exact" >:: add_boundary_exact;
         "subtract-fit" >:: subtract_fit;
         "subtract-unsigned-negative" >:: subtract_unsigned_negative;
         "subtract-signed-fit" >:: subtract_signed_fit;
         "subtract-signed-overflow" >:: subtract_signed_overflow;
         "compute-fit" >:: compute_fit;
         "compute-overflow" >:: compute_overflow;
         "compute-multi-partial" >:: compute_multi_partial;
         "compute-multi-partial-b" >:: compute_multi_partial_b;
         "compute-multi-partial-f" >:: compute_multi_partial_f;
         "compute-multi-fit" >:: compute_multi_fit;
         "divide-dynamic-zero" >:: divide_dynamic_zero;
         "divide-dynamic-zero-n" >:: divide_dynamic_zero_n;
         "divide-one-by-one" >:: divide_one_by_one;
         "divide-neg-one-by-zero" >:: divide_neg_one_by_zero;
         "divide-literal-zero" >:: divide_literal_zero;
         "divide-fit" >:: divide_fit;
         "not-only-fit" >:: not_only_fit;
         "not-only-overflow" >:: not_only_overflow;
         "on-only-fit" >:: on_only_fit;
         "on-only-overflow" >:: on_only_overflow;
         "nested-handlers" >:: nested_handlers;
         "nested-handlers-m" >:: nested_handlers_m;
         "loop-fit" >:: loop_fit;
         "loop-overflow" >:: loop_overflow;
         "loop-until-overflow" >:: loop_until_overflow;
         "loop-times-overflow" >:: loop_times_overflow;
         "loop-test-after-overflow" >:: loop_test_after_overflow;
         "performed-bump" >:: performed_bump;
         "performed-bump-flag" >:: performed_bump_flag;
         "performed-over-budget-n" >:: performed_over_budget_n;
         "performed-over-budget-f" >:: performed_over_budget_f;
         "malformed-twins" >:: malformed_twin;
         "comp5-wide-overflow" >:: comp5_wide_overflow;
         "comp5-wide-fit" >:: comp5_wide_fit;
         "vpic-overflow" >:: vpic_overflow;
         "vpic-fit" >:: vpic_fit;
         "pic-repeat-overflow" >:: pic_repeat_overflow;
         "pic-repeat-boundary" >:: pic_repeat_boundary;
         "pic-repeat-mixed-overflow" >:: pic_repeat_mixed_overflow;
         "pic-repeat-mixed-boundary" >:: pic_repeat_mixed_boundary;
         "pic-repeat-signed-overflow" >:: pic_repeat_signed_overflow;
         "pic-repeat-signed-boundary" >:: pic_repeat_signed_boundary;
         "pic-repeat-unsigned-negative" >:: pic_repeat_unsigned_negative;
         "data-zero-guard" >:: data_zero_guard;
         "data-zero-guard-single" >:: data_zero_guard_single;
         "data-nonzero-fit" >:: data_nonzero_fit;
         "usage-data-receiver" >:: usage_data_receiver;
         "rounded-word-is-target" >:: rounded_word_is_target;
         "divide-zero-no-clause-faults" >:: divide_zero_no_clause_faults;
         "stmt002-not-only-clause" >:: stmt002_not_only_runtime;
         "stmt002-bare" >:: stmt002_bare;
         "stmt002-with-clause" >:: stmt002_with_clause;
         "array-receiver" >:: array_receiver;
       ]

let () = run_test_tt_main suite
