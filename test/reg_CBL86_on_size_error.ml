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
    in the lane report). CABOL has no MULTIPLY/DIVIDE statements and
    no GIVING. ROUNDED is a per-receiver phrase since lane 86 r25
    (ADDENDUM 14(1)): `COMPUTE WS-N ROUNDED = 5 / 2` stores 3
    (cell rounded-word-is-phrase); the full phrase matrix lives in
    test/reg_CBL86_rounded.ml. *)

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
        Cir_fixture.lower_with_locations program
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
            (Printf.sprintf "%s (%s, budget %s): isolated compile failed: %s"
               label (Opt.to_string level)
               (match budget with None -> "default" | Some n -> string_of_int n)
               msg));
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

(* Lane 86 r29 (ADDENDUM 17(1)): COMPUTE stores align; 123 into 9(3)V99 is 123.00. *)
let vpic_fit _ =
  check_value ~label:"vpic-fit"
    ~source:
      (prog
         "       01 WS-N PIC 9(3)V99 VALUE 0.\n       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 123 ON SIZE ERROR MOVE 7 TO WS-F NOT ON \
          SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "12300")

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

(* Lane 86 r24 (review r22 B2): a USAGE DATA receiver has no PIC
   bound, so a checked statement into it is refused with [CBL-86]
   (the historical lowering would silently drop the ON body). *)
let usage_data_receiver _ =
  expect_transform_error ~label:"usage-data-receiver"
    ~source:
      (prog
         "       01 WS-D USAGE DATA.\n       01 WS-N PIC 9(8) VALUE 5."
         "       MAIN.\n\
         \           COMPUTE WS-D = 1000000 ON SIZE ERROR MOVE 7 TO WS-N NOT \
          ON SIZE ERROR MOVE 1 TO WS-N END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"[CBL-86]"

(* Lane 86 r24 (review r22 B2): an alphanumeric COMPUTE receiver
   is refused by the [TYPE005] destination check before the size
   plan runs, so the ON body cannot be dropped on that path
   either. *)
let unbounded_alphanumeric_receiver _ =
  expect_transform_error ~label:"unbounded-alphanumeric-receiver"
    ~source:
      (prog
         "       01 WS-X PIC X(5).\n       01 WS-N PIC 9(8) VALUE 5."
         "       MAIN.\n\
         \           COMPUTE WS-X = 4 ON SIZE ERROR MOVE 7 TO WS-N NOT \
          ON SIZE ERROR MOVE 1 TO WS-N END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"[TYPE005]"

(* Lane 86 r24 (review r22 B2): an undeclared receiver with no
   divisor guard to run is refused (a zero divisor keeps the
   guards-only plan and still runs the ON body). *)
let unbounded_undeclared_receiver _ =
  expect_transform_error ~label:"unbounded-undeclared-receiver"
    ~source:
      (prog "       01 WS-N PIC 9(8) VALUE 5."
         "       MAIN.\n\
         \           COMPUTE WS-U = 4 ON SIZE ERROR MOVE 7 TO WS-N NOT \
          ON SIZE ERROR MOVE 1 TO WS-N END-COMPUTE.\n\
         \           GOBACK RETURNING WS-N.")
    ~needle:"[CBL-86]"

(* Lane 86 r24 (review r22 B1): sign-edited receivers are signed
   with three integer digits: -5 fits and the NOT body runs. *)
let edited_sign_minus _ =
  check_value ~label:"edited-sign-minus"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC -999 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

let edited_sign_trailing _ =
  check_value ~label:"edited-sign-trailing"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 999- VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

let edited_sign_plus _ =
  check_value ~label:"edited-sign-plus"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC +999 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

let edited_sign_cr _ =
  check_value ~label:"edited-sign-cr"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 999CR VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

let edited_sign_db _ =
  check_value ~label:"edited-sign-db"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 999DB VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

let edited_float_minus _ =
  check_value ~label:"edited-float-minus"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ---9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

(* Lane 86 r24 (review r22 B1): the floating [$$$9] string counts
   its positions minus one as digit positions: 50 fits. *)
let edited_float_dollar_fit _ =
  check_value ~label:"edited-float-dollar-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$$9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 50 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "1")

(* Lane 86 r24 (review r22 B1/B2): the editing point is the decimal
   point: [ZZ9.99] has three integer digits, so 5000 overflows. *)
let edited_point_overflow _ =
  check_value ~label:"edited-point-overflow"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r24 (review r22 B1): [,] is an insertion character, not a
   digit: [9,999] holds four digits, so 5000 fits. *)
let edited_comma_fit _ =
  check_value ~label:"edited-comma-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9,999 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "1")

(* Lane 86 r28 (review r26 B2): [,] rides inside the floating [$]
   string, so [$$,$$9] holds four digits: 5000 fits. COBOL 50001. *)
let edited_float_comma_5000_fit _ =
  check_value ~label:"edited-float-comma-5000-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$,$$9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "50001")

(* Lane 86 r28 (review r26 B2): [$$,$$9] boundary fit: 9999 fits. COBOL 99991. *)
let edited_float_comma_9999_fit _ =
  check_value ~label:"edited-float-comma-9999-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$,$$9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 9999 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "99991")

(* Lane 86 r28 (review r26 B2): [$$,$$9] overflow twin: 10000 runs ON. *)
let edited_float_comma_10000_ovf _ =
  check_value ~label:"edited-float-comma-10000-ovf"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$,$$9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 10000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r28 (review r26 B2): the big currency float
   [$$,$$$,$$9.99] holds its integer digits through two commas:
   1234567 fits. COBOL 1 (returns F). *)
let edited_float_big_currency_fit _ =
  check_value ~label:"edited-float-big-currency-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$,$$$,$$9.99.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 1234567 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "1")

(* Lane 86 r28 (review r26 B2): big currency overflow twin. *)
let edited_float_big_currency_ovf _ =
  check_value ~label:"edited-float-big-currency-ovf"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$,$$$,$$9.99.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 100000000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r28 (review r26 B2): floating minus with an embedded
   comma: [---,--9] holds five digits, so -99999 fits. COBOL -999989. *)
let edited_float_minus_comma_fit _ =
  check_value ~label:"edited-float-minus-comma-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ---,--9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 0 - 99999 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-999989")

(* Lane 86 r28 (review r26 B2): minus-comma-float overflow twin. *)
let edited_float_minus_comma_ovf _ =
  check_value ~label:"edited-float-minus-comma-ovf"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ---,--9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 100000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r32 (review r30 B5): [0] rides inside the floating [$]
   string, so [$$0$$9] holds four digits: 5000 fits. COBOL 50001. *)
let edited_float_zero_5000_fit _ =
  check_value ~label:"edited-float-zero-5000-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$0$$9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "50001")

(* Lane 86 r32 (review r30 B5): [/] rides inside the floating [$]
   string, so [$$/$$9] holds four digits: 5000 fits. COBOL 50001. *)
let edited_float_slash_5000_fit _ =
  check_value ~label:"edited-float-slash-5000-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC $$/$$9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "50001")

(* Lane 86 r28 (review r26 B2): floating plus with an embedded
   comma: [++,++9] holds four digits, so -5000 fits. COBOL -49999. *)
let edited_float_plus_comma_fit _ =
  check_value ~label:"edited-float-plus-comma-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ++,++9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 0 - 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49999")

(* Lane 86 r28 (review r26 B2): B rides inside the floating minus
   string: [--B--9] holds four digits, so -5000 fits. COBOL -49999. *)
let edited_float_minus_b_fit _ =
  check_value ~label:"edited-float-minus-b-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC --B--9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 0 - 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49999")

(* Lane 86 r28 (review r26 B3): COBOL -3.5 rounds to -4: 7 / -2 with a variable divisor keeps the sign. *)
let neg_div_7d_var _ =
  check_value ~label:"neg-div-7d-var"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-D PIC S9 VALUE -2."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-39")

(* Lane 86 r28 (review r26 B3): -6 / -2 = +3: double negation stays positive. *)
let neg_div_neg_over_neg _ =
  check_value ~label:"neg-div-neg-over-neg"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = (0 - 6) / (0 - 2) ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "31")

(* Lane 86 r28 (review r26 B3): -7 / -2 = +3.5 rounds to +4. *)
let neg_div_neg_num _ =
  check_value ~label:"neg-div-neg-num"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-D PIC S9 VALUE -2."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = (0 - 7) / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "41")

(* Lane 86 r28 (review r26 B3): Literal negative divisor twin of nd1. *)
let neg_div_literal _ =
  check_value ~label:"neg-div-literal"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / (0 - 2) ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-39")

(* Lane 86 r28 (review r26 B3): 1 / -3 into S9V9: -0.33 rounds to -0.3. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads at its own scale (-0.3), so WS-L is -30 + 1. *)
let neg_div_v9 _ =
  check_value ~label:"neg-div-v9"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9V9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 1 / (0 - 3) ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 100 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-29")

(* Lane 86 r28 (review r26 B3): 10 / -4 * 2 = -5: sign survives the multiply. *)
let neg_div_then_mul _ =
  check_value ~label:"neg-div-then-mul"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 10 / (0 - 4) * 2 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-49")

(* Lane 86 r28 (review r26 B3): Control without ROUNDED: 7 / -2 truncates to -3. *)
let neg_div_classic_twin _ =
  check_value ~label:"neg-div-classic-twin"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-D PIC S9 VALUE -2."
         "       MAIN.\n\
         \           COMPUTE WS-N = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-29")

(* Lane 86 r28 (review r26 B3): -4 into unsigned PIC 9 runs ON and keeps 7. *)
let neg_div_unsigned_recv _ =
  check_value ~label:"neg-div-unsigned-recv"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-D PIC S9 VALUE -2."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r28 (review r26 B3): No clause: -4 stores directly. *)
let neg_div_no_clause _ =
  check_value ~label:"neg-div-no-clause"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC S9 VALUE 0.\n\
         \       01 WS-D PIC S9 VALUE -2."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 7 / WS-D.\n\
         \           COMPUTE WS-L = WS-N.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-4")

(* Lane 86 r28 (review r26 B3): Multi-receiver: A and B both take -4, F stays 1. COBOL -429. *)
let neg_div_multi_recv _ =
  check_value ~label:"neg-div-multi-recv"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-A PIC S9 VALUE 0.\n\
         \       01 WS-B PIC S9 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-D PIC S9 VALUE -2."
         "       MAIN.\n\
         \           COMPUTE WS-A ROUNDED WS-B = 7 / WS-D ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-A * 100 + WS-B * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-429")

(* Lane 86 r28 (review r26 B4): DB is a sign suffix, not a fraction digit: ZZ9.99DB rounds 1/8 at two places. COBOL 13001. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads 0.13 at scale 2; 0.13 * 1000 + 1 = 131. *)
let rx_db_fit _ =
  check_value ~label:"rx-db-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99DB.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 1 / 8 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "131")

(* Lane 86 r28 (review r26 B4): Negative twin: 0 - 1/8 rounds to -0.13. COBOL -12999. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads -0.13 at scale 2; -0.13 * 1000 + 1 = -129. *)
let rx_db_neg _ =
  check_value ~label:"rx-db-neg"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99DB.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 0 - 1 / 8 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-129")

(* Lane 86 r28 (review r26 B4): B is insertion: 9.9B9 rounds 1/8 at two places. COBOL 13001. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads 0.13 at scale 2; 0.13 * 1000 + 1 = 131. *)
let rx_b_fit _ =
  check_value ~label:"rx-b-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.9B9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 1 / 8 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "131")

(* Lane 86 r28 (review r26 B4): 0 is insertion: 9.90 has one fraction digit, 1/8 rounds to 0.1. COBOL 1001. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads 0.1 at scale 1; 0.1 * 1000 + 1 = 101. *)
let rx_zero_fit _ =
  check_value ~label:"rx-zero-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.90.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 1 / 8 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "101")

(* Lane 86 r28 (review r26 B4): CR control: ZZ9.99CR rounds -1/8 to -0.13. COBOL -12999. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads -0.13 at scale 2; -0.13 * 1000 + 1 = -129. *)
let rx_cr_neg _ =
  check_value ~label:"rx-cr-neg"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99CR.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 0 - 1 / 8 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "-129")

(* Lane 86 r28 (review r26 B4): Overflow twin: 19999/2000 into 9.99DB runs ON. *)
let rx_db_ovf _ =
  check_value ~label:"rx-db-ovf"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.99DB.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 19999 / 2000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r28 (review r26 B4): Plain overflow control: 9.99 overflow twin runs ON. *)
let rx_plain_ovf _ =
  check_value ~label:"rx-plain-ovf"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.99.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 19999 / 2000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r28 (review r26 B4): / is insertion: 9.9/9 rounds 1/8 at two places. COBOL 13001. *)
(* Lane 86 r29 (ADDENDUM 17(1)): WS-N reads 0.13 at scale 2; 0.13 * 1000 + 1 = 131. *)
let rx_slash_fit _ =
  check_value ~label:"rx-slash-fit"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.9/9.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 1 / 8 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 1000 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "131")

(* Lane 86 r28 (review r26 B4): Classic (unrounded) store into ZZ9.99DB keeps the DB convention. COBOL 51. *)
let rx_classic_db_store _ =
  check_value ~label:"rx-classic-db-store"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99DB VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "51")

(* Lane 86 r28 (review r26 B4): Classic store control into ZZ9.99. COBOL 51. *)
let rx_classic_plain_store _ =
  check_value ~label:"rx-classic-plain-store"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "51")

(* Lane 86 r28 (review r26 B4): ADD ROUNDED into 9.99DB: 0 + 1 rounds at two places to 1.00. COBOL 1001. *)
(* Lane 86 r29 (ADDENDUM 17(1)): ADD ROUNDED 1 aligns WS-N to 1.00; 1.00 * 10 + 1 = 11. *)
let rx_add_db_recv _ =
  check_value ~label:"rx-add-db-recv"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9.99DB VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 1 TO WS-N ROUNDED ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "11")

(* Lane 86 r24 (review r22 B1): a trailing-sign-edited receiver from
   an expression: 0 - 5 fits. *)
let edited_trailing_sign_expr _ =
  check_value ~label:"edited-trailing-sign-expr"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 999- VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 0 - 5 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "1")

(* Lane 86 r24 (review r22 B2): [ZZ9.99] is unsigned, so a negative
   result is a size error by the 2026-11-13 decision. *)
let edited_point_neg_unsigned _ =
  check_value ~label:"edited-point-neg-unsigned"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZ9.99 VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r24 (review r22 B2): [ZZZ] has three digit positions and
   gets the check: 5000 overflows. *)
let edited_no9_zzz_overflow _ =
  check_value ~label:"edited-no9-zzz-overflow"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZZ VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

let edited_no9_star_overflow _ =
  check_value ~label:"edited-no9-star-overflow"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC *** VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N = 5000 ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r24 (review r22 B2): ADD into a no-9 edited field is
   checked too: 5000 overflows three digits. *)
let edited_no9_add_overflow _ =
  check_value ~label:"edited-no9-add-overflow"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZZ VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
         \           ADD 5000 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-ADD.\n\
         \           COMPUTE WS-L = WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r24 (review r22 B2): [ZZZ] is unsigned and now binds
   integer zero, so a preserved negative still reads as zero. *)
let edited_no9_neg_unsigned _ =
  check_value ~label:"edited-no9-neg-unsigned"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC ZZZ VALUE 0.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-V PIC S9(5) VALUE -5."
         "       MAIN.\n\
         \           COMPUTE WS-N = WS-V ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE ERROR MOVE 1 TO WS-F END-COMPUTE.\n\
         \           COMPUTE WS-L = WS-N * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "7")

(* Lane 86 r24 (review r22 B3): a SEARCH in the ON SIZE ERROR body
   inside an inline loop keeps its stepped index after the loop. *)
let search_on_handler_in_loop _ =
  check_value_budgets ~label:"search-on-handler-in-loop"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9(3) VALUE 950.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-G OCCURS 3 TIMES INDEXED BY WS-GI.\n\
         \          05 WS-INPUT-N PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           MOVE 5 TO WS-INPUT-N(1).\n\
         \           MOVE 7 TO WS-INPUT-N(2).\n\
         \           MOVE 9 TO WS-INPUT-N(3).\n\
         \           SET WS-GI TO 1.\n\
         \           PERFORM 1 TIMES\n\
         \           ADD 100 TO WS-N ON SIZE ERROR SEARCH WS-G WHEN WS-INPUT-N(WS-GI) = 7 MOVE 7 TO WS-F END-SEARCH END-ADD\n\
         \           END-PERFORM.\n\
         \           COMPUTE WS-L = WS-GI * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "27")

let search_on_handler_in_varying _ =
  check_value_budgets ~label:"search-on-handler-in-varying"
    ~source:
      (prog
         "       01 WS-L PIC S9(18) VALUE 0.\n\
         \       01 WS-N PIC 9(3) VALUE 950.\n\
         \       01 WS-F PIC 9 VALUE 0.\n\
         \       01 WS-G OCCURS 3 TIMES INDEXED BY WS-GI.\n\
         \          05 WS-INPUT-N PIC 9(3) VALUE 0.\n\
         \       01 WS-I PIC 9 VALUE 0."
         "       MAIN.\n\
         \           MOVE 5 TO WS-INPUT-N(1).\n\
         \           MOVE 7 TO WS-INPUT-N(2).\n\
         \           MOVE 9 TO WS-INPUT-N(3).\n\
         \           SET WS-GI TO 1.\n\
         \           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 1\n\
         \           ADD 100 TO WS-N ON SIZE ERROR SEARCH WS-G WHEN WS-INPUT-N(WS-GI) = 7 MOVE 7 TO WS-F END-SEARCH END-ADD\n\
         \           END-PERFORM.\n\
         \           COMPUTE WS-L = WS-GI * 10 + WS-F.\n\
         \           GOBACK RETURNING WS-L.")
    ~expected:(int_result "27")

(* Lane 86 r25 (ADDENDUM 14(1)): ROUNDED is a phrase now: 5/2 rounds
   half away from zero to 3 (was: parsed as a second receiving
   field, storing the truncation 2). *)
let rounded_word_is_phrase _ =
  check_value ~label:"rounded-word-is-phrase"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0."
         "       MAIN.\n\
         \           COMPUTE WS-N ROUNDED = 5 / 2.\n\
         \           GOBACK RETURNING WS-N.")
    ~expected:(int_result "3")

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

(* Lane 86 r3: blocking-loop.cabol. *)
let f6_blocking_loop _ =
  check_value_budgets ~label:"f6-blocking-loop"
    ~source:(prog
       "01 M PIC 9(3) VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J ON SIZE ERROR CONTINUE NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT CONTINUE END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: blocking-stale-loop.cabol. *)
let f6_blocking_stale_loop _ =
  check_value_budgets ~label:"f6-blocking-stale-loop"
    ~source:(prog
       "01 M PIC 9(3) VALUE 7.\n\
         \       01 J PIC 9 VALUE 8.\n\
         \       01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \       PERFORM WITH TEST AFTER UNTIL F = 1 ADD 1 TO J ON SIZE ERROR MOVE 1 TO F NOT ON SIZE ERROR MOVE 42 TO M END-ADD END-PERFORM. GOBACK RETURNING M.")
    ~expected:(int_result "42")

(* Lane 86 r3: blocking-partial.cabol. *)
let f6_blocking_partial _ =
  check_value_budgets ~label:"f6-blocking-partial"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 0.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. COMPUTE N M = 100 ON SIZE ERROR MOVE N TO A(1) END-COMPUTE. GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: blocking-notonly.cabol. *)
let f6_blocking_notonly _ =
  check_value_budgets ~label:"f6-blocking-notonly"
    ~source:(prog
       "01 N PIC 9 VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 12 NOT ON SIZE ERROR CONTINUE END-COMPUTE. GOBACK RETURNING N.")
    ~expected:(int_result "2")

(* Lane 86 r3: blocking-data-add.cabol. *)
let f6_blocking_data_add _ =
  check_value_budgets ~label:"f6-blocking-data-add"
    ~source:(prog
       "01 N PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. ADD 1 TO N ON SIZE ERROR CONTINUE END-ADD. GOBACK RETURNING 0.")
    ~expected:(int_result "0")

(* Lane 86 r3: data-arith-add.cabol. *)
let f6_data_arith_add _ =
  check_value_budgets ~label:"f6-data-arith-add"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. ADD 1 TO N ON SIZE ERROR CONTINUE NOT ON SIZE ERROR CONTINUE END-ADD. GOBACK RETURNING F.")
    ~expected:(int_result "0")

(* Lane 86 r3: f2-notonly-fit.cabol. *)
let f6_f2_fit _ =
  check_value_budgets ~label:"f6-f2-fit"
    ~source:(prog
       "01 N PIC 9(3) VALUE 0.\n\
         \       01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \       ADD 12 TO N NOT ON SIZE ERROR MOVE 1 TO F END-ADD. GOBACK RETURNING F.")
    ~expected:(int_result "1")

(* Lane 86 r6 (review r5 B2): f2-notonly-sub.cabol. NOT-only
   overflow of a negative result (-7) into an unsigned picture stores
   the COBOL truncation: per the MOVE rules the absolute value is
   moved and high-order digits are dropped, so N stores 7. *)
let f6_f2_sub _ =
  check_value_budgets ~label:"f6-f2-sub"
    ~source:(prog
       "01 N PIC 9 VALUE 5."
       "       MAIN.\n\
         \       SUBTRACT 12 FROM N NOT ON SIZE ERROR CONTINUE END-SUBTRACT. GOBACK RETURNING N.")
    ~expected:(int_result "7")

(* Lane 86 r6 (review r5 B2): f2-notonly-neg.cabol. NOT-only
   overflow of a negative result (-1) into an unsigned picture stores
   the COBOL truncation: per the MOVE rules the absolute value is
   moved, so N stores 1. *)
let f6_f2_neg _ =
  check_value_budgets ~label:"f6-f2-neg"
    ~source:(prog
       "01 N PIC 9 VALUE 0."
       "       MAIN.\n\
         \       SUBTRACT 1 FROM N NOT ON SIZE ERROR CONTINUE END-SUBTRACT. GOBACK RETURNING N.")
    ~expected:(int_result "1")

(* Lane 86 r3: f2-notonly-signed.cabol. *)
let f6_f2_signed _ =
  check_value_budgets ~label:"f6-f2-signed"
    ~source:(prog
       "01 N PIC S9(2) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 123 NOT ON SIZE ERROR CONTINUE END-COMPUTE. GOBACK RETURNING N.")
    ~expected:(int_result "23")

(* Lane 86 r3: f2-notonly-signed-neg.cabol. *)
let f6_f2_signed_neg _ =
  check_value_budgets ~label:"f6-f2-signed-neg"
    ~source:(prog
       "01 N PIC S9(2) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = -123 NOT ON SIZE ERROR CONTINUE END-COMPUTE. GOBACK RETURNING N.")
    ~expected:(int_result "-23")

(* Lane 86 r3: f2-notonly-add.cabol. *)
let f6_f2_add _ =
  check_value_budgets ~label:"f6-f2-add"
    ~source:(prog
       "01 N PIC 9 VALUE 0."
       "       MAIN.\n\
         \       ADD 12 TO N NOT ON SIZE ERROR CONTINUE END-ADD. GOBACK RETURNING N.")
    ~expected:(int_result "2")

(* Lane 86 r3: f4-leading-pp9.cabol. *)
let f6_f4_leading_pp9 _ =
  check_value_budgets ~label:"f6-f4-leading-pp9"
    ~source:(prog
       "       01 N PIC PP9 VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 1 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "7")

(* Lane 86 r3: f4-p29.cabol. *)
let f6_f4_p29 _ =
  check_value_budgets ~label:"f6-f4-p29"
    ~source:(prog
       "       01 N PIC P(2)9 VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 1 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "7")

(* Lane 86 r3: f4-p9.cabol. *)
let f6_f4_p9 _ =
  check_value_budgets ~label:"f6-f4-p9"
    ~source:(prog
       "       01 N PIC P9 VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 1 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "7")

(* Lane 86 r3: f4-pp9.cabol. *)
let f6_f4_pp9 _ =
  check_value_budgets ~label:"f6-f4-pp9"
    ~source:(prog
       "       01 N PIC PP9 VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 1 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "7")

(* Lane 86 r3: f4-vpp9.cabol. *)
let f6_f4_vpp9 _ =
  check_value_budgets ~label:"f6-f4-vpp9"
    ~source:(prog
       "       01 N PIC VPP9 VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 1 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "7")

(* Lane 86 r3: f4-pp9-fit.cabol. *)
let f6_f4_pp9_fit _ =
  check_value_budgets ~label:"f6-f4-pp9-fit"
    ~source:(prog
       "       01 N PIC PP9 VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 0 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "1")

(* Lane 86 r3: f4-9pp.cabol. *)
let f6_f4_9pp _ =
  check_value_budgets ~label:"f6-f4-9pp"
    ~source:(prog
       "       01 N PIC 9PP VALUE 0.\n\
         \              01 F PIC 9 VALUE 0."
       "       MAIN.\n\
         \                  COMPUTE N = 900 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \                  GOBACK RETURNING F.")
    ~expected:(int_result "1")

(* Lane 86 r3: loop-after.cabol. *)
let f6_loop_after _ =
  check_value_budgets ~label:"f6-loop-after"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-after-multi.cabol. *)
let f6_loop_after_multi _ =
  check_value_budgets ~label:"f6-loop-after-multi"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT CONTINUE END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-nested-after.cabol. *)
let f6_loop_nested_after _ =
  check_value_budgets ~label:"f6-loop-nested-after"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-nested3-after.cabol. Triple-nested takes fault on
   BASE (Type mismatch) and lack the depth-3 tuple repack chain on
   HEAD, so HEAD refuses with a located [CBL-86] diagnostic instead
   of faulting. *)
let f6_loop_nested3_after _ =
  expect_transform_error ~label:"f6-loop-nested3-after"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT END-PERFORM END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~needle:"[CBL-86]"

(* Lane 86 r8 (review r6 B2/N1/N2): loop-nested-div0.cabol. M holds
   Data (MOVE FUNCTION I-DATA(7)) just before the nested loops and
   the ON body stores a native over it on the zero-divisor arm. The
   r6 gate refused this shape; the r8 root fix resolves each arm end
   through the entry-refined body end (an arm that stores a native
   no longer inherits the pre-loop Data fact, and untouched names
   agree), so the zero/overflow pack serves the zero path and the
   fit pack the fit path. The ON body runs (J = 0): M becomes 7 and
   reads back as Data downstream: data (I 7). Division by zero
   faults on BASE here; HEAD lowering it is an improvement. The
   located [CBL-86] backstop stays for genuinely-Unknown arm tags,
   which no sweep shape reaches. *)
let f6_loop_nested_div0 _ =
  check_value_budgets ~label:"f6-loop-nested-div0"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE N = 5 / J ON SIZE ERROR MOVE 7 TO M END-COMPUTE END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r8 (review r6 N1): the r6 gate's false refusal. Same shape
   as f6-loop-nested-div0 but the divisor is never zero (J PIC 9
   VALUE 1), so BASE is correct (data (I 7)) and any refusal is
   unsound. The ON arm stores a native over the Data-holding M while
   the fit path keeps the pre-loop Data; entry resolution makes the
   zero and overflow ends agree and the takeless two-way serves each
   path precisely: data (I 7). *)
let f6_loop_nested_div_nonzero_data _ =
  check_value_budgets ~label:"f6-loop-nested-div-nonzero-data"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 1."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE N = 5 / J ON SIZE ERROR MOVE 7 TO M END-COMPUTE END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r8 B1 matrix cell m8_U2s_IM_both_trail: inner TEST AFTER
   (multi-iteration) in an outer UNTIL (2 iterations) with a trailing
   statement, BOTH-clause COMPUTE 10 * Z. Hand-computed COBOL value
   20402 (A=20, S=4 NOT writes, F=0, K=2 trailing writes); BASE loses
   the writes. Inner TEST BEFORE neighbours keep their values. *)
let f6_b1_ta_outer_until_trail _ =
  check_value_budgets ~label:"f6-b1-ta-outer-until-trail"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 T PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 0.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 Z0 PIC 9 VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM WITH TEST AFTER UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE END-PERFORM ADD 1 TO K END-PERFORM. COMPUTE R = A * 1000 + S * 100 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "20402")

(* Lane 86 r8 B1 matrix cell m8_V2_IM_divrt_trail: inner TEST AFTER
   (multi-iteration) in an outer VARYING (2 iterations) with a
   trailing statement, BOTH-clause COMPUTE 10 / Z (runtime
   divisor). Hand-computed COBOL value 5402 (A=5, S=4, F=0, K=2). *)
let f6_b1_ta_outer_varying_trail _ =
  check_value_budgets ~label:"f6-b1-ta-outer-varying-trail"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 T PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 0.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 Z0 PIC 9 VALUE 0."
       "       MAIN.\n\
         \       PERFORM VARYING I FROM 0 BY 1 UNTIL I > 1 MOVE 0 TO J PERFORM WITH TEST AFTER UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / Z ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE END-PERFORM ADD 1 TO K END-PERFORM. COMPUTE R = A * 1000 + S * 100 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "5402")

(* Lane 86 r8 B2: the takeless export pack mis-refinement beyond
   divisors. COMPUTE MV = 75 * Z (Z = 2, fits) over a Data-holding
   MV in nested TEST AFTER loops: the fitting store is native, so
   the takeless pack must read MV as native on every arm rather
   than inheriting the pre-loop Data fact (which faulted with an
   mkCons element mismatch). 1500, where BASE is correct. *)
let f6_b2_takeless_data_recv _ =
  check_value_budgets ~label:"f6-b2-takeless-data-recv"
    ~source:(prog
       "01 MV PIC 9(4) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO MV. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE MV = 75 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = MV * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "1500")

(* Lane 86 r8 N3: P-scaled unsigned truncation. 0 - 7 into PIC 9PP
   is a size error (negative into unsigned), so NOT ON SIZE ERROR is
   skipped (F stays 0) and COBOL stores 0 (the 7 falls into the
   assumed-zero P positions), not 70 (raw absolute storage).
   R = N * 10 + F pins the stored 0. *)
(* Lane 86 r29 (ADDENDUM 17(1)): aligned(-7 at 9PP) is 0, which fits, so the NOT body runs (F = 1, R = 1). *)
let f6_n3_trailing_p_neg _ =
  check_value ~label:"f6-n3-trailing-p-neg"
    ~source:(prog
       "01 N PIC 9PP VALUE 0.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \           COMPUTE N = 0 - 7 NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.\n\
         \           COMPUTE R = N * 10 + F.\n\
         \           GOBACK RETURNING R.")
    ~expected:(int_result "1")

(* Lane 86 r8 N4: literal-zero divisor in nested loops with ON only.
   The literal zero keeps its size-error arm (STMT002 fires only for
   the bare literal form): the ON body runs and the receiver keeps
   its value, 507. Refusing it was the r6 gate's N1-adjacent
   over-reach; BASE refuses via STMT002, HEAD lowers. *)
let f6_n4_literal_zero_nested _ =
  check_value_budgets ~label:"f6-n4-literal-zero-nested"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 5.\n\
         \       01 Z PIC 9 VALUE 0.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / 0 ON SIZE ERROR MOVE 7 TO F END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100 + F. GOBACK RETURNING R.")
    ~expected:(int_result "507")

(* Lane 86 r8 N7: the dangling-NOT grammar ambiguity. In
   [ON SIZE ERROR ADD 1 TO T NOT ON SIZE ERROR ...] the NOT clause
   binds to the inner ADD, so the enclosing COMPUTE has no NOT
   clause and the trailing END-COMPUTE is a located
   CABOL-SYNTAX-ERROR at the END-COMPUTE position (verified 15:96
   on the probe layout, same on BASE, same dangling rule as COBOL)
   — not a lane issue. *)
let f6_n7_dangling_not _ =
  expect_syntax_error ~label:"f6-n7-dangling-not"
    ~source:(prog
       "01 A PIC 9(3) VALUE 0.\n\
         \       01 T PIC 9 VALUE 9.\n\
         \       01 S PIC 9 VALUE 9.\n\
         \       01 Z PIC 9 VALUE 2."
       "       MAIN.\n\
         \       COMPUTE A = 10 / Z ON SIZE ERROR ADD 1 TO T NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE.\n\
         \       GOBACK RETURNING A.")

(* Lane 86 r9 (review r8 B1): a statement after the checked take
   inside an inner TEST AFTER body, under an outer UNTIL loop. The
   inner until-exit used to fall back to the bare arm flag (the
   outer recursed with stale accumulators and spun); it now keeps
   the default exit and the enclosing splice threads the outer
   continuation through. 1 outer x 1 inner iteration: A = 20,
   S = 1. *)
let f6_b1_take_trailing_until _ =
  check_value_budgets ~label:"f6-b1-take-trailing-until"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 3.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 1 ADD 1 TO I PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE ADD 1 TO S END-PERFORM END-PERFORM. COMPUTE R = A * 100000 + S * 1000 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "2001000")

(* Lane 86 r9 (review r8 B1): NOT-only take with a trailing
   statement (the NOT arm writes every iteration). A = 20,
   S = 1 (NOT), K = 1 (trail). *)
let f6_b1_take_trailing_not _ =
  check_value_budgets ~label:"f6-b1-take-trailing-not"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 3.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 1 ADD 1 TO I PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE A = 10 * Z NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE ADD 1 TO K END-PERFORM END-PERFORM. COMPUTE R = A * 100000 + S * 1000 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "2001001")

(* Lane 86 r9 (review r8 B1): same shape under a VARYING outer
   (covers the VARYING lowering's copy of the fix). 1 outer x 1
   inner iteration: A = 20, S = 1. *)
let f6_b1_take_trailing_varying _ =
  check_value_budgets ~label:"f6-b1-take-trailing-varying"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 3.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 MOVE 0 TO J PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE ADD 1 TO S END-PERFORM END-PERFORM. COMPUTE R = A * 100000 + S * 1000 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "2001000")

(* Lane 86 r9 (review r8 B1): overflow take followed by a trailing
   rewrite (the f_u1ta_native_ovf_add_a shape). 505 * 2 overflows
   twice (A preserved: 3 -> 4 -> 5); the review's hand value 4
   undercounts the second iteration. *)
let f6_b1_ovf_then_add _ =
  check_value_budgets ~label:"f6-b1-ovf-then-add"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 3.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 1 ADD 1 TO I PERFORM WITH TEST AFTER UNTIL J = 2 ADD 1 TO J COMPUTE A = 505 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE ADD 1 TO A END-PERFORM END-PERFORM. GOBACK RETURNING A.")
    ~expected:(int_result "5")

(* Lane 86 r9 (review r8 B2): an IF inside the ON handler body used
   to yield unit () on the handler arm (the splice stopped at the
   user's unmarked IF join); fixed by the NEW-ITEM splice, pinned
   here. ON runs once (505 * 2 overflows 9(3)): F = 7, A = 3. *)
let f6_b2_handler_if _ =
  check_value_budgets ~label:"f6-b2-handler-if"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 3.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 1 ADD 1 TO I PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE A = 505 * Z ON SIZE ERROR IF F = 0 MOVE 7 TO F ELSE ADD 1 TO F END-IF END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100000 + S * 1000 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "300070")

(* Lane 86 r9 (review r8 B2): IF/ELSE in the ON handler with a NOT
   clause present (the h_u1is_on_ifelse_not shape). F = 7, A = 3. *)
let f6_b2_handler_ifelse_not _ =
  check_value_budgets ~label:"f6-b2-handler-ifelse-not"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 3.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 1 ADD 1 TO I PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE A = 505 * Z ON SIZE ERROR IF F = 0 MOVE 7 TO F ELSE ADD 1 TO F END-IF NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100000 + S * 1000 + F * 10 + K. GOBACK RETURNING R.")
    ~expected:(int_result "300070")

(* Lane 86 r9 (review r8 B3): P-scaling capacity is high-order loss
   only — 949 into PIC 9PP fits (stores 900, runs NOT), while 1000
   overflows. R = N * 10 + F = 9001. *)
let f6_b3_p_band _ =
  check_value_budgets ~label:"f6-b3-p-band"
    ~source:(prog
       "01 N PIC 9PP VALUE 0.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 949 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE. COMPUTE R = N * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "9001")

(* Lane 86 r9 (review r8 B3): the fit store scales too — 7 into
   PIC 9PP stores 0 (ON skipped, F stays 0, R = 0). *)
let f6_b3_p_fit _ =
  check_value_budgets ~label:"f6-b3-p-fit"
    ~source:(prog
       "01 N PIC 9PP VALUE 0.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 7 ON SIZE ERROR MOVE 7 TO F END-COMPUTE. COMPUTE R = N * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "0")

(* Lane 86 r9 (review r8 B3): bare (unchecked) arithmetic stores
   scale as well — COMPUTE N = 1234 into PIC 9PP stores 200. *)
let f6_b3_p_bare _ =
  check_value_budgets ~label:"f6-b3-p-bare"
    ~source:(prog
       "01 N PIC 9PP VALUE 0.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 1234. COMPUTE R = N * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "2000")

(* Lane 86 r9 (review r8 B3): leading-P (below-1) pictures truncate
   every non-zero integer to 0, bare included. *)
let f6_b3_p_leading_bare _ =
  check_value_budgets ~label:"f6-b3-p-leading-bare"
    ~source:(prog
       "01 N PIC PP9 VALUE 0.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 5. COMPUTE R = N * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "0")

(* Lane 86 r9 (review r8 B3): a negative into an unsigned P picture
   stays a size error (decided rule); N keeps 0, ON runs F = 7. *)
(* Lane 86 r29 (ADDENDUM 17(1)): the check runs on the ALIGNED value:
   aligned(-7 at 9PP) is 0, which fits, so no size error fires and the
   ON body is skipped (N = 0, F = 0, R = 0). The r9 decided rule still
   holds whenever the aligned value stays negative. *)
let f6_b3_p_neg_unsigned _ =
  check_value_budgets ~label:"f6-b3-p-neg-unsigned"
    ~source:(prog
       "01 N PIC 9PP VALUE 0.\n\
         \       01 F PIC 9(2) VALUE 0.\n\
         \       01 R PIC S9(15) VALUE 0."
       "       MAIN.\n\
         \       COMPUTE N = 0 - 7 ON SIZE ERROR MOVE 7 TO F END-COMPUTE. COMPUTE R = N * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "0")

(* Lane 86 r3: loop-div0-depth1.cabol. A divisor take with no
   enclosing loop lowers locally (the take's own loop handles the
   three arms): DIVIDE BY zero is a size error, the ON body runs
   (M 0 -> 7) and the receiver keeps its value. Neighbour of the
   nested-div0 refusal, which needs an enclosing loop. *)
let f6_loop_div0_depth1 _ =
  check_value_budgets ~label:"f6-loop-div0-depth1"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 0.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE N = 5 / J ON SIZE ERROR MOVE 7 TO M END-COMPUTE END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r6 (review r5 B1): nested_div_nonzero_on_only.cabol. A
   with-clause COMPUTE containing / inside two inline loops, divisor
   a constant 2 (the ON body never runs): BASE ACCEPTs integer 500
   and so must HEAD. All arm representations stay native, so the
   take lowers like at depth 0/1. *)
let f6_loop_nested_div_const _ =
  check_value_budgets ~label:"f6-loop-nested-div-const"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100 + S * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "500")

(* Lane 86 r6 (review r5 B1): nested_div_literal_nonzero_on_only.
   A non-zero integer literal divisor needs no zero check at all;
   same 500 as the constant-variable neighbour. *)
let f6_loop_nested_div_literal _ =
  check_value_budgets ~label:"f6-loop-nested-div-literal"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / 2 ON SIZE ERROR MOVE 7 TO F END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100 + S * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "500")

(* Lane 86 r6 (review r5 B1): nested_div_nonzero_both.cabol. The
   BOTH-clause neighbour: every iteration fits (10 / 2), so the NOT
   body runs four times (S = 4), A = 5, F stays 0: 540. *)
let f6_loop_nested_div_both _ =
  check_value_budgets ~label:"f6-loop-nested-div-both"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / Z ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100 + S * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "540")

(* Lane 86 r6 (review r5 B1): nested_div_nonzero_not_only.cabol. The
   NOT-only neighbour: same 540 (NOT body runs, F stays 0). *)
let f6_loop_nested_div_notonly _ =
  check_value_budgets ~label:"f6-loop-nested-div-notonly"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 0.\n\
         \       01 Z PIC 9 VALUE 2.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / Z NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 100 + S * 10 + F. GOBACK RETURNING R.")
    ~expected:(int_result "540")

(* Lane 86 r6 (review r5 B1): loop_div0_nested.cabol. The zero
   divisor nested (Z = 0 throughout, all-native arms): division by
   zero is a size error, so the ON body runs every iteration
   (T = 2), A keeps 5, S stays 0: 5202. BASE faults Division by
   zero here; HEAD applies the depth-0/1 div0 semantics. *)
let f6_loop_nested_div_zero _ =
  check_value_budgets ~label:"f6-loop-nested-div-zero"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 T PIC 9(3) VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 5.\n\
         \       01 Z PIC 9 VALUE 0."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / Z ON SIZE ERROR MOVE I TO T NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE END-PERFORM END-PERFORM. COMPUTE R = A * 1000 + T * 100 + S * 10 + I. GOBACK RETURNING R.")
    ~expected:(int_result "5202")

(* Lane 86 r6 (review r5 B1): loop_div0_nested_nonzero_then_zero.
   A runtime divisor crossing zero inside two inline loops, with a
   second statement in the inner body: 10/2 = 5, 10/1 = 10 (S = 2),
   then /0 (ON body, A stays 10, T = 2), then a bare SUBTRACT takes
   Z negative (unbounded, no clause) so 10/-1 and 10/-2 are negative
   quotients into the unsigned A (size error, ON body, A kept):
   R = 10 * 1000 + 2 * 100 + 2 * 10 + 2 = 10222. BASE faults at the
   /0 iteration. *)
let f6_loop_nested_div_runtime _ =
  check_value_budgets ~label:"f6-loop-nested-div-runtime"
    ~source:(prog
       "01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0.\n\
         \       01 K PIC 9 VALUE 0.\n\
         \       01 S PIC 9(3) VALUE 0.\n\
         \       01 T PIC 9(3) VALUE 0.\n\
         \       01 R PIC S9(9) VALUE 0.\n\
         \       01 A PIC 9(3) VALUE 5.\n\
         \       01 Z PIC 9 VALUE 2."
       "       MAIN.\n\
         \       PERFORM UNTIL I = 2 ADD 1 TO I MOVE 0 TO J PERFORM UNTIL J = 2 ADD 1 TO J COMPUTE A = 10 / Z ON SIZE ERROR MOVE I TO T NOT ON SIZE ERROR ADD 1 TO S END-COMPUTE SUBTRACT 1 FROM Z END-PERFORM END-PERFORM. COMPUTE R = A * 1000 + T * 100 + S * 10 + I. GOBACK RETURNING R.")
    ~expected:(int_result "10222")

(* Lane 86 r3: loop-seq-two.cabol. *)
let f6_loop_seq_two _ =
  check_value_budgets ~label:"f6-loop-seq-two"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT END-PERFORM PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-nested-multi-inner.cabol. *)
let f6_loop_nested_multi_inner _ =
  check_value_budgets ~label:"f6-loop-nested-multi-inner"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT CONTINUE END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-nested-multi-recv.cabol. N is PIC 9 (one digit),
   so COMPUTE M N = 99 overflows N: the statement overflows, the
   NOT-only body is skipped (statement-level ON/NOT per F5), and each
   receiver keeps its truncated computed value. M (PIC 9(3)) holds 99.
   BASE runs the NOT body on overflow (I7); HEAD stores 99 (I99). *)
let f6_loop_nested_multi_recv _ =
  check_value_budgets ~label:"f6-loop-nested-multi-recv"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 COMPUTE M N = 99 NOT ON SIZE ERROR MOVE 7 TO M END-COMPUTE END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 99)")

(* Lane 86 r3: loop-nested-on-only.cabol. *)
let f6_loop_nested_on_only _ =
  check_value_budgets ~label:"f6-loop-nested-on-only"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J ON SIZE ERROR CONTINUE END-SUBTRACT END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-nested-idata-handler.cabol. J starts 0, so
   SUBTRACT 1 FROM J overflows: the ON SIZE ERROR body runs and stores
   I-DATA(5) (Data 5) into M. BASE drops the ON body (I7); HEAD runs
   it (I5). *)
let f6_loop_nested_idata_handler _ =
  check_value_budgets ~label:"f6-loop-nested-idata-handler"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J ON SIZE ERROR MOVE FUNCTION I-DATA(5) TO M END-SUBTRACT END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 5)")

(* Lane 86 r3: loop-nested-after-rest.cabol. *)
let f6_loop_nested_after_rest _ =
  check_value_budgets ~label:"f6-loop-nested-after-rest"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT END-PERFORM ADD 1 TO F END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: outpara-8.cabol. *)
let f6_outpara_8 _ =
  check_value_budgets ~label:"f6-outpara-8"
    ~source:(prog
       "01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM P END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).\n\
         \       P. SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT. MOVE 1 TO I.")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: multi-MN-M-handler.cabol. *)
let f6_multi_mn_m_handler _ =
  check_value_budgets ~label:"f6-multi-mn-m-handler"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE M N = 100 ON SIZE ERROR MOVE M TO A(1) END-COMPUTE. GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 100)")

(* Lane 86 r3: multi-MN-N-handler.cabol. *)
let f6_multi_mn_n_handler _ =
  check_value_budgets ~label:"f6-multi-mn-n-handler"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE M N = 100 ON SIZE ERROR MOVE N TO A(1) END-COMPUTE. GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: multi-MN-N-rest.cabol. *)
let f6_multi_mn_n_rest _ =
  check_value_budgets ~label:"f6-multi-mn-n-rest"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE M N = 100 ON SIZE ERROR CONTINUE END-COMPUTE. MOVE N TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: multi-MN-M-rest.cabol. *)
let f6_multi_mn_m_rest _ =
  check_value_budgets ~label:"f6-multi-mn-m-rest"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE M N = 100 ON SIZE ERROR CONTINUE END-COMPUTE. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 100)")

(* Lane 86 r3: multi-NM-M-handler.cabol. *)
let f6_multi_nm_m_handler _ =
  check_value_budgets ~label:"f6-multi-nm-m-handler"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE N M = 100 ON SIZE ERROR MOVE M TO A(1) END-COMPUTE. GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 100)")

(* Lane 86 r3: multi-NM-N-handler.cabol. *)
let f6_multi_nm_n_handler _ =
  check_value_budgets ~label:"f6-multi-nm-n-handler"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE N M = 100 ON SIZE ERROR MOVE N TO A(1) END-COMPUTE. GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: multi-NM-N-rest.cabol. *)
let f6_multi_nm_n_rest _ =
  check_value_budgets ~label:"f6-multi-nm-n-rest"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE N M = 100 ON SIZE ERROR CONTINUE END-COMPUTE. MOVE N TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: multi-NM-M-rest.cabol. *)
let f6_multi_nm_m_rest _ =
  check_value_budgets ~label:"f6-multi-nm-m-rest"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO N. MOVE FUNCTION I-DATA(7) TO M. COMPUTE N M = 100 ON SIZE ERROR CONTINUE END-COMPUTE. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 100)")

(* Lane 86 r3: loop-after-multi-basecorrect.cabol. *)
let f6_loop_after_multi_bc _ =
  check_value_budgets ~label:"f6-loop-after-multi-bc"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT CONTINUE END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-nested-after-basecorrect.cabol. *)
let f6_loop_nested_after_bc _ =
  check_value_budgets ~label:"f6-loop-nested-after-bc"
    ~source:(prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).")
    ~expected:(data_result "(I 7)")

(* Lane 86 r3: loop-before.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_loop_before _ =
  require_pluc ();
  let source = (prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM UNTIL I > 0 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT ADD 1 TO I END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-loop-before" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-loop-before: must fault") (status <> 0);
      assert_bool
        ("f6-loop-before: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: loop-times.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_loop_times _ =
  require_pluc ();
  let source = (prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM 1 TIMES SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-loop-times" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-loop-times: must fault") (status <> 0);
      assert_bool
        ("f6-loop-times: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r34 (review r33 B2, probe x4): a COMPUTE containing a
   division keeps its store on every loop iteration. The r33
   rational-intermediate route dropped the loop-carried store, so
   PERFORM 3 TIMES COMPUTE N = N + 4 / 3 left N at 0 (33 became 3
   on the TIMES form and the UNTIL twin diverged); the lane-86 join
   repair threads the stored name through the arm exit pack, so each
   iteration stores N + 1 (exact 4 / 3 truncated once at the store):
   N = 3, C = 3. COBOL 33 at O3/O1, default and shared budgets. *)
let f6_loop_times_div_store _ =
  check_value_budgets ~label:"f6-loop-times-div-store"
    ~source:(prog
       "       01 N PIC 9 VALUE 0.\n\
         \       01 C PIC 9 VALUE 0.\n\
         \       01 L PIC S9(18) VALUE 0."
       "       MAIN.\n\
         \       PERFORM 3 TIMES COMPUTE N = N + 4 / 3 ADD 1 TO C END-PERFORM. COMPUTE L = N * 10 + C. GOBACK RETURNING L.")
    ~expected:(int_result "33")

(* Lane 86 r3: loop-varying.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_loop_varying _ =
  require_pluc ();
  let source = (prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-loop-varying" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-loop-varying: must fault") (status <> 0);
      assert_bool
        ("f6-loop-varying: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: loop-nested-times.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_loop_nested_times _ =
  require_pluc ();
  let source = (prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM 1 TIMES PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-loop-nested-times" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-loop-nested-times: must fault") (status <> 0);
      assert_bool
        ("f6-loop-nested-times: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: loop-nested-varying.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_loop_nested_varying _ =
  require_pluc ();
  let source = (prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT END-PERFORM END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-loop-nested-varying" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-loop-nested-varying: must fault") (status <> 0);
      assert_bool
        ("f6-loop-nested-varying: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: loop-out-times.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_loop_out_times _ =
  require_pluc ();
  let source = (prog
       "01 N PIC 9 VALUE 0.\n\
         \       01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 F PIC 9 VALUE 0.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM P 1 TIMES. MOVE M TO A(1). GOBACK RETURNING A(1).\n\
         \       P. SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO M END-SUBTRACT. ADD 1 TO I.") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-loop-out-times" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-loop-out-times: must fault") (status <> 0);
      assert_bool
        ("f6-loop-out-times: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: outpara-9.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_outpara_9 _ =
  require_pluc ();
  let source = (prog
       "01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM UNTIL I > 0 PERFORM P END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).\n\
         \       P. SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT. MOVE 1 TO I.") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-outpara-9" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-outpara-9: must fault") (status <> 0);
      assert_bool
        ("f6-outpara-9: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: outpara-10.cabol faults like BASE (Type mismatch); asserts a
   terminating fault with that diagnostic, not a hang. *)
let f6_outpara_10 _ =
  require_pluc ();
  let source = (prog
       "01 M PIC 9(3) VALUE 7.\n\
         \       01 A USAGE DATA OCCURS 1 TIMES.\n\
         \       01 I PIC 9 VALUE 0.\n\
         \       01 J PIC 9 VALUE 0."
       "       MAIN.\n\
         \       MOVE FUNCTION I-DATA(7) TO M. PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1 PERFORM P END-PERFORM. MOVE M TO A(1). GOBACK RETURNING A(1).\n\
         \       P. SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 7 TO M END-SUBTRACT. MOVE 1 TO I.") in
  List.iter
    (fun (level, budget) ->
      let uplc =
        compile_isolated ~label:"f6-outpara-10" ~source ~budget level
      in
      let status, out = eval_uplc uplc spending_arg in
      assert_bool ("f6-outpara-10: must fault") (status <> 0);
      assert_bool
        ("f6-outpara-10: fault mentions Type mismatch")
        (str_contains out "Type mismatch"))
    [ (Opt.O3, None); (Opt.O3, Some 0) ]

(* Lane 86 r3: data-0.cabol is refused exactly like BASE. *)
let f6_data_0 _ =
  expect_transform_error ~label:"f6-data-0" ~source:(prog
       "       01 MV PIC 9(3) VALUE 0.\n\
         \              01 GD.\n\
         \                 05 GA PIC 9(3) VALUE 7."
       "       MAIN.\n\
         \                  MOVE FUNCTION I-DATA(42) TO MV.\n\
         \                  MOVE MV TO GD.\n\
         \                  GOBACK RETURNING GA.") ~needle:"[CBL-85]"

(* Lane 86 r3: f1-noclause-group.cabol is refused exactly like BASE. *)
let f6_f1_noclause_group _ =
  expect_transform_error ~label:"f6-f1-noclause-group" ~source:(prog
       "       01 MV PIC 9(3) VALUE 0.\n\
         \              01 GD.\n\
         \                 05 GA PIC 9(3) VALUE 7."
       "       MAIN.\n\
         \                  MOVE FUNCTION I-DATA(42) TO MV.\n\
         \                  MOVE MV TO GD.\n\
         \                  GOBACK RETURNING GA.") ~needle:"[CBL-85]"

(* Lane 86 r3: odd-12.cabol is refused exactly like BASE. *)
let f6_odd_12 _ =
  expect_transform_error ~label:"f6-odd-12" ~source:(prog
       "       01 MV PIC 9(3) VALUE 0.\n\
         \              01 GD.\n\
         \                 05 GA PIC 9(3) VALUE 7."
       "       MAIN.\n\
         \                  MOVE FUNCTION B-DATA(\"42\") TO MV.\n\
         \                  MOVE MV TO GD.\n\
         \                  GOBACK RETURNING GA.") ~needle:"[CBL-85]"

(** Lane 86 r11 (review r9 B2/B3): assert a located transform refusal
    mentioning [needle] at one (level, budget) route. The budgeted
    (shared-route) compile runs in a forked child like
    [compile_isolated]. *)
let expect_transform_error_at ~label ~source ~level ~budget ~needle =
  let tag =
    Printf.sprintf "%s (%s, budget %s)" label (Opt.to_string level)
      (match budget with None -> "default" | Some n -> string_of_int n)
  in
  let detail =
    match budget with
    | None -> (
        match
          (try Ok (compile_source ~label ~source level)
           with Cabol_cps.Transform_error.Error err -> Error err)
        with
        | Ok _ -> None
        | Error err -> Some (Cabol_cps.Transform_error.to_string err))
    | Some n -> (
        let err_path = Filename.temp_file "reg_c86_rerr_" ".txt" in
        let outcome =
          match Unix.fork () with
          | 0 -> (
              let refused =
                try
                  Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
                    (string_of_int n);
                  ignore (compile_source ~label ~source level);
                  None
                with Cabol_cps.Transform_error.Error err ->
                  Some (Cabol_cps.Transform_error.to_string err)
              in
              (match refused with
              | Some msg -> (
                  try
                    let oc = open_out_bin err_path in
                    Fun.protect
                      ~finally:(fun () -> close_out_noerr oc)
                      (fun () -> output_string oc msg)
                  with Sys_error _ -> ())
              | None -> ());
              exit (match refused with None -> 0 | Some _ -> 1))
          | pid ->
              let _, status = Unix.waitpid [] pid in
              status
        in
        let detail =
          match outcome with
          | Unix.WEXITED 1 -> (
              try read_file err_path with Sys_error _ -> "")
          | _ -> ""
        in
        (try Sys.remove err_path with Sys_error _ -> ());
        match outcome with
        | Unix.WEXITED 0 -> None
        | Unix.WEXITED 1 -> Some detail
        | _ ->
            assert_failure (tag ^ ": budgeted child failed, got: " ^ detail))
  in
  match detail with
  | None -> assert_failure (tag ^ ": expected a transform refusal, compiled")
  | Some msg ->
      assert_bool
        (tag ^ ": refusal mentions " ^ needle ^ ", got: " ^ msg)
        (str_contains msg needle)

(** Lane 86 r11 (review r9 B2): double-PERFORM paragraph whose loop
    body is ADD-then-EXIT-PERFORM-CYCLE. Exact COBOL value 123123 at
    both budgets (was: located [CBL-84] shared-route refusal). *)
let f6_r11_b2_loop_take_shared _ =
  let source =
    prog
      "       01 L PIC 9(18) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           COMPUTE QQ = 0.\n\
       \           PERFORM P\n\
       \           PERFORM P.\n\
       \           COMPUTE L = QQ.\n\
       \           GOBACK RETURNING L.\n\
       \       P.\n\
       \           PERFORM R\n\
       \           MOVE 0 TO K\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \             ADD 1 TO K\n\
       \             COMPUTE QQ = QQ * 10 + 2\n\
       \             EXIT PERFORM CYCLE\n\
       \           END-PERFORM\n\
       \           PERFORM T.\n\
       \       R.\n\
       \           COMPUTE QQ = QQ * 10 + 1.\n\
       \       S.\n\
       \           COMPUTE QQ = QQ * 10 + 2.\n\
       \       T.\n\
       \           COMPUTE QQ = QQ * 10 + 3.\n"
  in
  check_value ~label:"f6-r11-b2-loop-take-shared" ~source
    ~expected:(int_result "123123");
  check_value_budgets ~label:"f6-r11-b2-loop-take-shared" ~source
    ~expected:(int_result "123123")

(* The single-site callee defines ZZ before use. A shared caller
   must see the same local binding. Keep a real use-before-write
   control at the same source position. *)
let f6_r11_b2_undeclared_shared _ =
  let label = "f6-r11-b2-undeclared-shared" in
  let source ~define_first ~guard =
    prog "       01 L PIC 9(3) VALUE 0."
      (Printf.sprintf
         "       MAIN-LOGIC.\n\
          \           COMPUTE QQ = 0.\n\
          \           PERFORM P.\n\
          \           PERFORM P.\n\
          \           IF QQ NOT = %d\n\
          \              REJECT BECAUSE \"QQ mismatch\"\n\
          \           END-IF.\n\
          \           COMPUTE L = QQ.\n\
          \           GOBACK RETURNING L.\n\
          \       P.\n\
          \           COMPUTE QQ = 1.\n\
          \           PERFORM R.\n\
          \       R.\n\
          \           %s\n\
          \           COMPUTE QQ = QQ + ZZ.\n\
          %s"
         guard (if define_first then "COMPUTE ZZ = 2." else "CONTINUE.")
         (if define_first then "" else "           COMPUTE ZZ = 2.\n"))
  in
  check_value_budgets ~label ~source:(source ~define_first:true ~guard:3)
    ~expected:(int_result "3");
  List.iter (fun budget ->
    let uplc = compile_isolated ~label ~budget
        ~source:(source ~define_first:true ~guard:99) Opt.O3 in
    let status, out = eval_uplc uplc spending_arg in
    assert_equal ~msg:out 6 status;
    assert_bool out (str_contains out "Evaluation error: Encountered error term");
    expect_transform_error_at ~label ~budget ~level:Opt.O3
      ~source:(source ~define_first:false ~guard:3)
      ~needle:"f6-r11-b2-undeclared-shared.cabol:24:30: error: [BE-CPS-WF] ZZ \
               is read where no declaration or loop counter reaches it")
    [None; Some 0]

(* A VARYING counter reaches an invoked paragraph, but a differently
   spelled reference must still be refused. *)
let f6_r11_b2_caseonly_nomain _ =
  let label = "f6-r11-b2-caseonly-nomain" in
  let source name =
    prog
      "       01 L PIC 9(3) VALUE 0.\n\
       \       01 T PIC 9 OCCURS 2 TIMES VALUE 7."
      ("       MAIN-LOGIC.\n\
        \           PERFORM P.\n\
        \           PERFORM P.\n\
        \           GOBACK RETURNING L.\n\
        \       P.\n\
        \           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n\
        \           PERFORM S\n\
        \           END-PERFORM.\n\
        \       S.\n\
        \           COMPUTE L = " ^ name ^ ".\n")
  in
  check_value_budgets ~label ~source:(source "QQ") ~expected:(int_result "1");
  List.iter (fun budget ->
    expect_transform_error_at ~label ~budget ~level:Opt.O3 ~source:(source "Qq")
      ~needle:"f6-r11-b2-caseonly-nomain.cabol:20:24: error: [CBL-84] Qq is not declared; did you mean QQ")
    [None; Some 0]

(** Lane 86 r11 (review r9 B3): take with a trailing statement nested
    two loops deep under a PERFORM 1 TIMES middle loop. Former
    all-route located [CBL-86] refusal; both budgets now require
    the COBOL fit value in the cell below. *)
let f6_r11_b3_triple_times_middle _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9 VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL I = 1\n\
       \           ADD 1 TO I\n\
       \           PERFORM 1 TIMES\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R.\n"
  in
  (* COBOL: A=10*2=20 fits 9(3) (F stays 0), S=1, so R=20*10^7+1*10^4+0=200010000 at both budgets (was all-route [CBL-86] refusal). *)
  check_value ~label:"f6-r11-b3-triple-times-middle" ~source
    ~expected:(int_result "200010000");
  check_value_budgets ~label:"f6-r11-b3-triple-times-middle" ~source
    ~expected:(int_result "200010000")

(** Lane 86 r11 (review r9 B3): same boundary with a PERFORM UNTIL
    middle loop. Former all-route [CBL-86] refusal. *)
let f6_r11_b3_triple_until_middle _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9 VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL I = 1\n\
       \           ADD 1 TO I\n\
       \           PERFORM UNTIL J = 1\n\
       \           ADD 1 TO J\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R.\n"
  in
  (* COBOL: same single inner pass, A=20, S=1, F=0, so R=200010000 at both budgets (was all-route [CBL-86] refusal). *)
  check_value ~label:"f6-r11-b3-triple-until-middle" ~source
    ~expected:(int_result "200010000");
  check_value_budgets ~label:"f6-r11-b3-triple-until-middle" ~source
    ~expected:(int_result "200010000")

(** Lane 86 r11 (review r9 B3, t2_u1): the take sits last in a
    two-statement TEST AFTER body two loops deep under a custom
    single-nested-loop middle splice. Former all-route located
    [CBL-86] refusal. *)
let f6_r11_b3_triple_splice_middle _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9 VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM UNTIL I = 1\n\
       \           ADD 1 TO I\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           ADD 1 TO S\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           END-PERFORM\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R.\n"
  in
  (* COBOL: same single inner pass, A=20, S=1, F=0, so R=200010000 at both budgets (was all-route [CBL-86] refusal). *)
  check_value ~label:"f6-r11-b3-triple-splice-middle" ~source
    ~expected:(int_result "200010000");
  check_value_budgets ~label:"f6-r11-b3-triple-splice-middle" ~source
    ~expected:(int_result "200010000")

(** Lane 86 r12 (review r11 B1): double nest TEST AFTER over
    PERFORM 2 TIMES with a checked take plus a trailing statement.
    The TIMES exit drops its own top-level take record, so the outer
    exit keeps the default joined-state lowering: COBOL value on
    every route (was a located CBL-86 refusal where BASE gives the
    fit value). *)
let f6_r12_b1_double_times_add_fit _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9(3) VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM 2 TIMES\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R."
  in
  check_value ~label:"f6-r12-b1-double-times-add-fit" ~source
    ~expected:(int_result "200020000");
  check_value_budgets ~label:"f6-r12-b1-double-times-add-fit" ~source
    ~expected:(int_result "200020000")

(** Lane 86 r12 (review r11 B1): the overflow twin (Z = 200 runs the
    ON branch: A keeps 3, F becomes 7). *)
let f6_r12_b1_double_times_add_ovf _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9(3) VALUE 200.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM 2 TIMES\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R."
  in
  check_value ~label:"f6-r12-b1-double-times-add-ovf" ~source
    ~expected:(int_result "30020700");
  check_value_budgets ~label:"f6-r12-b1-double-times-add-ovf" ~source
    ~expected:(int_result "30020700")

(** Lane 86 r12 (review r11 B1): trailing PERFORM paragraph under
    the TIMES inner loop, TEST AFTER outer with a live counter. *)
let f6_r12_b1_double_times_perf_fit _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9(3) VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL I = 1\n\
       \           ADD 1 TO I\n\
       \           PERFORM 2 TIMES\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           PERFORM T\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R.\n\
       \       T.\n\
       \           ADD 1 TO S."
  in
  check_value_budgets ~label:"f6-r12-b1-double-times-perf-fit" ~source
    ~expected:(int_result "200020000")

(** Lane 86 r12 (review r11 B1): runtime TIMES count neighbour (N =
    2 in WORKING-STORAGE). *)
let f6_r12_b1_double_times_runtime_fit _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 N PIC 9 VALUE 2.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9(3) VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM N TIMES\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R."
  in
  check_value_budgets ~label:"f6-r12-b1-double-times-runtime-fit" ~source
    ~expected:(int_result "200020000")

(** Lane 86 r12 (review r11 B1): single-iteration TIMES neighbour
    (S runs once, so R carries one trailing write). *)
let f6_r12_b1_double_times_once_fit _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9(3) VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM 1 TIMES\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R."
  in
  check_value_budgets ~label:"f6-r12-b1-double-times-once-fit" ~source
    ~expected:(int_result "200010000")

(** Lane 86 r12 (review r11 B2): PERFORM 1 TIMES over two TEST
    AFTER loops, take-only shape. Former all-route empty-uncaptured-
    rest refusal (stale A=3 silently gave 30000000). *)
let f6_r12_b2_times_tata_none _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9 VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM 1 TIMES\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           END-PERFORM\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R."
  in
  (* COBOL: A=10*2=20 fits, S=0 untouched, F=0, so R=20*10^7=200000000 at both budgets (was all-route empty-rest refusal; stale A=3 gave 30000000). *)
  check_value ~label:"f6-r12-b2-times-tata-none" ~source
    ~expected:(int_result "200000000");
  check_value_budgets ~label:"f6-r12-b2-times-tata-none" ~source
    ~expected:(int_result "200000000")

(** Lane 86 r12 (review r11 B2): the take-plus-trailing twin (take
    then ADD 1 TO S); same former empty-rest refusal. *)
let f6_r12_b2_times_tata_adds _ =
  let source =
    prog
      "       01 I PIC 9 VALUE 0.\n\
       \       01 J PIC 9 VALUE 0.\n\
       \       01 S PIC 9(3) VALUE 0.\n\
       \       01 A PIC 9(3) VALUE 3.\n\
       \       01 F PIC 9(2) VALUE 0.\n\
       \       01 Z PIC 9 VALUE 2.\n\
       \       01 R PIC S9(15) VALUE 0."
      "       MAIN-LOGIC.\n\
       \           PERFORM 1 TIMES\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
       \           COMPUTE A = 10 * Z ON SIZE ERROR MOVE 7 TO F END-COMPUTE\n\
       \           ADD 1 TO S\n\
       \           END-PERFORM\n\
       \           END-PERFORM\n\
       \           END-PERFORM.\n\
       \           COMPUTE R = A * 10000000 + S * 10000 + F * 100.\n\
       \           GOBACK RETURNING R."
  in
  (* COBOL: A=10*2=20 fits, S=1, F=0, so R=20*10^7+1*10^4=200010000 at both budgets (was all-route empty-rest refusal). *)
  check_value ~label:"f6-r12-b2-times-tata-adds" ~source
    ~expected:(int_result "200010000");
  check_value_budgets ~label:"f6-r12-b2-times-tata-adds" ~source
    ~expected:(int_result "200010000")

(** Lane 86 r11 (review r9 N1): checked arithmetic into a P-scaled
    array element scales like the scalar case. *)
let f6_r11_n1_array_checked_add _ =
  check_value_budgets ~label:"f6-r11-n1-array-checked-add"
    ~source:
      (prog
         "       01 WS-A PIC 9PP OCCURS 2 TIMES.\n\
          \       01 WS-R PIC 9(5) VALUE 0."
         "       MAIN-LOGIC.\n\
          \           ADD 949 TO WS-A (1) ON SIZE ERROR CONTINUE NOT ON SIZE ERROR CONTINUE END-ADD.\n\
          \           COMPUTE WS-R = WS-A (1).\n\
          \           GOBACK RETURNING WS-R.")
    ~expected:(int_result "900")

(** Lane 86 r33 (ADDENDUM 17(1) completion; closes the GAPS r29
    MOVE gap): MOVE into an array element aligns to the element
    picture — MOVE 949 into 9PP stores 900 (was the 949 raw
    store). DATA, alphanumeric and group destinations keep the
    historical store. *)
let f6_r11_n1_array_move_raw _ =
  check_value_budgets ~label:"f6-r11-n1-array-move-raw"
    ~source:
      (prog
         "       01 WS-A PIC 9PP OCCURS 2 TIMES.\n\
          \       01 WS-R PIC 9(5) VALUE 0."
         "       MAIN-LOGIC.\n\
          \           MOVE 949 TO WS-A (1).\n\
          \           COMPUTE WS-R = WS-A (1).\n\
          \           GOBACK RETURNING WS-R.")
    ~expected:(int_result "900")

(* ------------------------------------------------------------------ *)
(* B7 (lane 86 r37, review r36): stale PERFORM read across exact      *)
(* COMPUTE and ON SIZE ERROR joins. A receiver stored by an          *)
(* exact-path COMPUTE or by an ON/NOT ON SIZE ERROR arm and read      *)
(* only inside a paragraph PERFORMed afterwards must read the stored  *)
(* value: the join carries the receiver as a parameter instead of    *)
(* leaving the join body on the stale pre-statement binding. Covers  *)
(* transitive nesting (the read sits two PERFORMs deep) at O3, O1    *)
(* and O0, each at the default budget (pasted route) and call budget *)
(* 0 (shared route).                                                  *)
(* ------------------------------------------------------------------ *)

(** B7 value assertion at O3, O1 and O0, each at the default budget
    and at call budget 0 (shared PERFORM path) in a forked child. *)
let check_b7 ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun (level, budget) ->
      let uplc = compile_isolated ~label ~source ~budget level in
      let status, out = eval_uplc uplc spending_arg in
      assert_equal ~msg:(label ^ ": pluc exit") 0 status;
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
    [ (Opt.O3, None); (Opt.O1, None); (Opt.O0, None);
      (Opt.O3, Some 0); (Opt.O1, Some 0); (Opt.O0, Some 0) ]

let b7_ws =
  "       01 WS-N PIC S9(18) VALUE 0.\n\
   \       01 WS-A PIC S9(4) VALUE 7.\n\
   \       01 WS-B PIC S9(4) VALUE 2.\n\
   \       01 WS-R PIC S9(9) VALUE 0.\n\
   \       01 WS-M PIC S9(18) VALUE 0.\n\
   \       01 WS-F PIC 9 VALUE 0."

(* B7 core: exact-path COMPUTE stores 7/2*2 = 7, read only in the
   PERFORMed paragraph (review r36 reproducer). Stale route gives 0. *)
let b7_compute_exact _ =
  check_b7 ~label:"b7-compute-exact"
    ~source:
      (prog b7_ws
         "       MAIN.\n\
          \           COMPUTE WS-R = WS-A / WS-B * 2.\n\
          \           PERFORM SHOW-R.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       SHOW-R.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "7")

(* B7 ROUNDED: 7/2 = 3.5 rounds to 4, read only in the paragraph. *)
let b7_compute_rounded _ =
  check_b7 ~label:"b7-compute-rounded"
    ~source:
      (prog b7_ws
         "       MAIN.\n\
          \           COMPUTE WS-R ROUNDED = WS-A / WS-B.\n\
          \           PERFORM SHOW-R.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       SHOW-R.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "4")

(* B7 V receiver: 7/2*2 = 7.00 into 9(3)V99 reads back scaled. *)
let b7_compute_v _ =
  check_b7 ~label:"b7-compute-v"
    ~source:
      (prog
         "       01 WS-N PIC S9(9)V99 VALUE 0.\n\
          \       01 WS-A PIC S9(4) VALUE 7.\n\
          \       01 WS-B PIC S9(4) VALUE 2.\n\
          \       01 WS-V PIC S9(3)V99 VALUE 0."
         "       MAIN.\n\
          \           COMPUTE WS-V = WS-A / WS-B * 2.\n\
          \           PERFORM SHOW-V.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       SHOW-V.\n\
          \           MOVE WS-V TO WS-N.")
    ~expected:(int_result "700")

(* B7 ADD with handler: the fit store (WS-N = 1) is read only in the
   PERFORMed paragraph. *)
let b7_add_receiver _ =
  check_b7 ~label:"b7-add-receiver"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
          \       01 WS-M PIC S9(18) VALUE 0.\n\
          \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
          \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F NOT ON SIZE \
           ERROR MOVE 1 TO WS-F END-ADD.\n\
          \           PERFORM SHOW-N.\n\
          \           GOBACK RETURNING WS-M.\n\
          \       SHOW-N.\n\
          \           MOVE WS-N TO WS-M.")
    ~expected:(int_result "1")

(* B7 ON handler store: overflow sets WS-F = 7, read only in the
   PERFORMed paragraph. *)
let b7_on_flag _ =
  check_b7 ~label:"b7-on-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n\
          \       01 WS-M PIC S9(18) VALUE 0.\n\
          \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
          \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F END-ADD.\n\
          \           PERFORM SHOW-F.\n\
          \           GOBACK RETURNING WS-M.\n\
          \       SHOW-F.\n\
          \           MOVE WS-F TO WS-M.")
    ~expected:(int_result "7")

(* B7 NOT handler store: the fit path sets WS-F = 9, read only in
   the PERFORMed paragraph. *)
let b7_not_flag _ =
  check_b7 ~label:"b7-not-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
          \       01 WS-M PIC S9(18) VALUE 0.\n\
          \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
          \           ADD 1 TO WS-N NOT ON SIZE ERROR MOVE 9 TO WS-F END-ADD.\n\
          \           PERFORM SHOW-F.\n\
          \           GOBACK RETURNING WS-M.\n\
          \       SHOW-F.\n\
          \           MOVE WS-F TO WS-M.")
    ~expected:(int_result "9")

(* B7 COMPUTE with handler: overflow keeps WS-N at 999 and sets
   WS-F = 7, read only in the PERFORMed paragraph. *)
let b7_compute_on_flag _ =
  check_b7 ~label:"b7-compute-on-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n\
          \       01 WS-K PIC 9(3) VALUE 999.\n\
          \       01 WS-M PIC S9(18) VALUE 0.\n\
          \       01 WS-F PIC 9 VALUE 0."
         "       MAIN.\n\
          \           COMPUTE WS-N = WS-K + 1 ON SIZE ERROR MOVE 7 TO WS-F \
           END-COMPUTE.\n\
          \           PERFORM SHOW-F.\n\
          \           GOBACK RETURNING WS-M.\n\
          \       SHOW-F.\n\
          \           MOVE WS-F TO WS-M.")
    ~expected:(int_result "7")

(* B7 transitive nesting: SHOW-R PERFORMs SHOW-R2, which alone reads
   the exact-path receiver. Stale route gives 0 at both depths. *)
let b7_nested _ =
  check_b7 ~label:"b7-nested"
    ~source:
      (prog b7_ws
         "       MAIN.\n\
          \           COMPUTE WS-R = WS-A / WS-B * 2.\n\
          \           PERFORM SHOW-R.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       SHOW-R.\n\
          \           PERFORM SHOW-R2.\n\
          \       SHOW-R2.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "7")

(* B7 control: the entry tail also reads the receiver, so the join
   already carries it — this shape always worked and must keep
   working. *)
let b7_tail_also_reads _ =
  check_b7 ~label:"b7-tail-also-reads"
    ~source:
      (prog
         (b7_ws ^ "\n\
          \       01 WS-X PIC S9(9) VALUE 0.")
         "       MAIN.\n\
          \           COMPUTE WS-R = WS-A / WS-B * 2.\n\
          \           MOVE WS-R TO WS-X.\n\
          \           PERFORM SHOW-R.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       SHOW-R.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "7")

(* B7' (lane 86 r38, review r37): the same stale read one level down,
   inside a PERFORMed paragraph. The exact-path COMPUTE sits in WORK
   and SHOW-R reads the receiver: without the paragraph-body repair
   SHOW-R reads stale 0 at the default budget (O3, O1 and O0).
   Covers exact multi-op division, ROUNDED, a V receiver, transitive
   nesting through two PERFORMed paragraphs, and ON/NOT ON SIZE ERROR
   inside a PERFORMed paragraph as sanity controls (those already
   agreed on both budgets). Each cell runs at O3, O1 and O0, each at
   the default budget (pasted route) and call budget 0 (shared route).
   review r37 reproducer: MAIN-LOGIC -> PERFORM WORK -> SHOW-R. *)
(* ------------------------------------------------------------------ *)

(* B7' core: exact-path COMPUTE 7/2*2 = 7 in WORK, read only in the
   PERFORMed SHOW-R. Stale route gives 0. *)
let b7p_para_exact _ =
  check_b7 ~label:"b7p-para-exact"
    ~source:
      (prog b7_ws
         "       MAIN-LOGIC.\n\
          \           PERFORM WORK.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       WORK.\n\
          \           COMPUTE WS-R = WS-A / WS-B * 2.\n\
          \           PERFORM SHOW-R.\n\
          \       SHOW-R.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "7")

(* B7' ROUNDED: 7/2 = 3.5 rounds to 4 in WORK, read only in SHOW-R. *)
let b7p_para_rounded _ =
  check_b7 ~label:"b7p-para-rounded"
    ~source:
      (prog b7_ws
         "       MAIN-LOGIC.\n\
          \           PERFORM WORK.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       WORK.\n\
          \           COMPUTE WS-R ROUNDED = WS-A / WS-B.\n\
          \           PERFORM SHOW-R.\n\
          \       SHOW-R.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "4")

(* B7' V receiver: 7/2*2 = 7.00 into 9(3)V99 in WORK, read in SHOW-V. *)
let b7p_para_v _ =
  check_b7 ~label:"b7p-para-v"
    ~source:
      (prog
         "       01 WS-N PIC S9(9)V99 VALUE 0.\n\
          \       01 WS-A PIC S9(4) VALUE 7.\n\
          \       01 WS-B PIC S9(4) VALUE 2.\n\
          \       01 WS-V PIC S9(3)V99 VALUE 0."
         "       MAIN-LOGIC.\n\
          \           PERFORM WORK.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       WORK.\n\
          \           COMPUTE WS-V = WS-A / WS-B * 2.\n\
          \           PERFORM SHOW-V.\n\
          \       SHOW-V.\n\
          \           MOVE WS-V TO WS-N.")
    ~expected:(int_result "700")

(* B7' transitive nesting: WORK stores, SHOW-R PERFORMs SHOW-R2, which
   alone reads the receiver. Stale route gives 0. *)
let b7p_para_nested _ =
  check_b7 ~label:"b7p-para-nested"
    ~source:
      (prog b7_ws
         "       MAIN-LOGIC.\n\
          \           PERFORM WORK.\n\
          \           GOBACK RETURNING WS-N.\n\
          \       WORK.\n\
          \           COMPUTE WS-R = WS-A / WS-B * 2.\n\
          \           PERFORM SHOW-R.\n\
          \       SHOW-R.\n\
          \           PERFORM SHOW-R2.\n\
          \       SHOW-R2.\n\
          \           MOVE WS-R TO WS-N.")
    ~expected:(int_result "7")

(* B7' control: ON SIZE ERROR inside the PERFORMed paragraph (overflow
   sets WS-F = 7, read only in SHOW-F). *)
let b7p_para_on_flag _ =
  check_b7 ~label:"b7p-para-on-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 999.\n\
          \       01 WS-M PIC S9(18) VALUE 0.\n\
          \       01 WS-F PIC 9 VALUE 0."
         "       MAIN-LOGIC.\n\
          \           PERFORM WORK.\n\
          \           GOBACK RETURNING WS-M.\n\
          \       WORK.\n\
          \           ADD 1 TO WS-N ON SIZE ERROR MOVE 7 TO WS-F END-ADD.\n\
          \           PERFORM SHOW-F.\n\
          \       SHOW-F.\n\
          \           MOVE WS-F TO WS-M.")
    ~expected:(int_result "7")

(* B7' control: NOT ON SIZE ERROR inside the PERFORMed paragraph (the
   fit path sets WS-F = 9, read only in SHOW-F). *)
let b7p_para_not_flag _ =
  check_b7 ~label:"b7p-para-not-flag"
    ~source:
      (prog
         "       01 WS-N PIC 9(3) VALUE 0.\n\
          \       01 WS-M PIC S9(18) VALUE 0.\n\
          \       01 WS-F PIC 9 VALUE 0."
         "       MAIN-LOGIC.\n\
          \           PERFORM WORK.\n\
          \           GOBACK RETURNING WS-M.\n\
          \       WORK.\n\
          \           ADD 1 TO WS-N NOT ON SIZE ERROR MOVE 9 TO WS-F END-ADD.\n\
          \           PERFORM SHOW-F.\n\
          \       SHOW-F.\n\
          \           MOVE WS-F TO WS-M.")
    ~expected:(int_result "9")

let suite =
  "cbl86-on-size-error"
  >::: [
         "f6-loop-div0-depth1" >:: f6_loop_div0_depth1;
         "f6-loop-nested-div-const" >:: f6_loop_nested_div_const;
         "f6-loop-nested-div-literal" >:: f6_loop_nested_div_literal;
         "f6-loop-nested-div-both" >:: f6_loop_nested_div_both;
         "f6-loop-nested-div-notonly" >:: f6_loop_nested_div_notonly;
         "f6-loop-nested-div-zero" >:: f6_loop_nested_div_zero;
         "f6-loop-nested-div-runtime" >:: f6_loop_nested_div_runtime;
         "f6-loop-nested-div0" >:: f6_loop_nested_div0;
         "f6-loop-nested-div-nonzero-data" >:: f6_loop_nested_div_nonzero_data;
         "f6-b1-ta-outer-until-trail" >:: f6_b1_ta_outer_until_trail;
         "f6-b1-ta-outer-varying-trail" >:: f6_b1_ta_outer_varying_trail;
         "f6-b2-takeless-data-recv" >:: f6_b2_takeless_data_recv;
         "f6-n3-trailing-p-neg" >:: f6_n3_trailing_p_neg;
         "f6-n4-literal-zero-nested" >:: f6_n4_literal_zero_nested;
         "f6-n7-dangling-not" >:: f6_n7_dangling_not;
         "f6-b1-take-trailing-until" >:: f6_b1_take_trailing_until;
         "f6-b1-take-trailing-not" >:: f6_b1_take_trailing_not;
         "f6-b1-take-trailing-varying" >:: f6_b1_take_trailing_varying;
         "f6-b1-ovf-then-add" >:: f6_b1_ovf_then_add;
         "f6-b2-handler-if" >:: f6_b2_handler_if;
         "f6-b2-handler-ifelse-not" >:: f6_b2_handler_ifelse_not;
         "f6-b3-p-band" >:: f6_b3_p_band;
         "f6-b3-p-fit" >:: f6_b3_p_fit;
         "f6-b3-p-bare" >:: f6_b3_p_bare;
         "f6-b3-p-leading-bare" >:: f6_b3_p_leading_bare;
         "f6-b3-p-neg-unsigned" >:: f6_b3_p_neg_unsigned;
         "f6-loop-seq-two" >:: f6_loop_seq_two;
         "f6-loop-nested-multi-inner" >:: f6_loop_nested_multi_inner;
         "f6-loop-nested-idata-handler" >:: f6_loop_nested_idata_handler;
         "f6-loop-nested-after-rest" >:: f6_loop_nested_after_rest;
         "f6-loop-nested-after-bc" >:: f6_loop_nested_after_bc;
         "f6-loop-times-div-store" >:: f6_loop_times_div_store;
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
         "f6-r11-b2-loop-take-shared" >:: f6_r11_b2_loop_take_shared;
         "f6-r11-b2-undeclared-shared" >:: f6_r11_b2_undeclared_shared;
         "f6-r11-b2-caseonly-nomain" >:: f6_r11_b2_caseonly_nomain;
         "f6-r11-b3-triple-times-middle" >:: f6_r11_b3_triple_times_middle;
         "f6-r11-b3-triple-until-middle" >:: f6_r11_b3_triple_until_middle;
         "f6-r11-b3-triple-splice-middle" >:: f6_r11_b3_triple_splice_middle;
         "f6-r12-b1-double-times-add-fit" >:: f6_r12_b1_double_times_add_fit;
         "f6-r12-b1-double-times-add-ovf" >:: f6_r12_b1_double_times_add_ovf;
         "f6-r12-b1-double-times-perf-fit" >:: f6_r12_b1_double_times_perf_fit;
         "f6-r12-b1-double-times-runtime-fit" >:: f6_r12_b1_double_times_runtime_fit;
         "f6-r12-b1-double-times-once-fit" >:: f6_r12_b1_double_times_once_fit;
         "f6-r12-b2-times-tata-none" >:: f6_r12_b2_times_tata_none;
         "f6-r12-b2-times-tata-adds" >:: f6_r12_b2_times_tata_adds;
         "f6-r11-n1-array-checked-add" >:: f6_r11_n1_array_checked_add;
         "f6-r11-n1-array-move-raw" >:: f6_r11_n1_array_move_raw;
         "unbounded-alphanumeric-receiver" >:: unbounded_alphanumeric_receiver;
         "unbounded-undeclared-receiver" >:: unbounded_undeclared_receiver;
         "edited-sign-minus" >:: edited_sign_minus;
         "edited-sign-trailing" >:: edited_sign_trailing;
         "edited-sign-plus" >:: edited_sign_plus;
         "edited-sign-cr" >:: edited_sign_cr;
         "edited-sign-db" >:: edited_sign_db;
         "edited-float-minus" >:: edited_float_minus;
         "edited-float-dollar-fit" >:: edited_float_dollar_fit;
         "edited-point-overflow" >:: edited_point_overflow;
         "edited-comma-fit" >:: edited_comma_fit;
         "edited-float-comma-5000-fit" >:: edited_float_comma_5000_fit;
         "edited-float-comma-9999-fit" >:: edited_float_comma_9999_fit;
         "edited-float-comma-10000-ovf" >:: edited_float_comma_10000_ovf;
         "edited-float-big-currency-fit" >:: edited_float_big_currency_fit;
         "edited-float-big-currency-ovf" >:: edited_float_big_currency_ovf;
         "edited-float-minus-comma-fit" >:: edited_float_minus_comma_fit;
         "edited-float-minus-comma-ovf" >:: edited_float_minus_comma_ovf;
         "edited-float-zero-5000-fit" >:: edited_float_zero_5000_fit;
         "edited-float-slash-5000-fit" >:: edited_float_slash_5000_fit;
         "edited-float-plus-comma-fit" >:: edited_float_plus_comma_fit;
         "edited-float-minus-b-fit" >:: edited_float_minus_b_fit;
         "neg-div-7d-var" >:: neg_div_7d_var;
         "neg-div-neg-over-neg" >:: neg_div_neg_over_neg;
         "neg-div-neg-num" >:: neg_div_neg_num;
         "neg-div-literal" >:: neg_div_literal;
         "neg-div-v9" >:: neg_div_v9;
         "neg-div-then-mul" >:: neg_div_then_mul;
         "neg-div-classic-twin" >:: neg_div_classic_twin;
         "neg-div-unsigned-recv" >:: neg_div_unsigned_recv;
         "neg-div-no-clause" >:: neg_div_no_clause;
         "neg-div-multi-recv" >:: neg_div_multi_recv;
         "rx-db-fit" >:: rx_db_fit;
         "rx-db-neg" >:: rx_db_neg;
         "rx-b-fit" >:: rx_b_fit;
         "rx-zero-fit" >:: rx_zero_fit;
         "rx-cr-neg" >:: rx_cr_neg;
         "rx-db-ovf" >:: rx_db_ovf;
         "rx-plain-ovf" >:: rx_plain_ovf;
         "rx-slash-fit" >:: rx_slash_fit;
         "rx-classic-db-store" >:: rx_classic_db_store;
         "rx-classic-plain-store" >:: rx_classic_plain_store;
         "rx-add-db-recv" >:: rx_add_db_recv;
         "edited-trailing-sign-expr" >:: edited_trailing_sign_expr;
         "edited-point-neg-unsigned" >:: edited_point_neg_unsigned;
         "edited-no9-zzz-overflow" >:: edited_no9_zzz_overflow;
         "edited-no9-star-overflow" >:: edited_no9_star_overflow;
         "edited-no9-add-overflow" >:: edited_no9_add_overflow;
         "edited-no9-neg-unsigned" >:: edited_no9_neg_unsigned;
         "search-on-handler-in-loop" >:: search_on_handler_in_loop;
         "search-on-handler-in-varying" >:: search_on_handler_in_varying;
         "rounded-word-is-phrase" >:: rounded_word_is_phrase;
         "b7-compute-exact" >:: b7_compute_exact;
         "b7-compute-rounded" >:: b7_compute_rounded;
         "b7-compute-v" >:: b7_compute_v;
         "b7-add-receiver" >:: b7_add_receiver;
         "b7-on-flag" >:: b7_on_flag;
         "b7-not-flag" >:: b7_not_flag;
         "b7-compute-on-flag" >:: b7_compute_on_flag;
         "b7-nested" >:: b7_nested;
         "b7-tail-also-reads" >:: b7_tail_also_reads;
         "b7p-para-exact" >:: b7p_para_exact;
         "b7p-para-rounded" >:: b7p_para_rounded;
         "b7p-para-v" >:: b7p_para_v;
         "b7p-para-nested" >:: b7p_para_nested;
         "b7p-para-on-flag" >:: b7p_para_on_flag;
         "b7p-para-not-flag" >:: b7p_para_not_flag;
       ]

let () = run_test_tt_main suite

(* TEMP r4 bisect only; WILL RESTORE: keep unregistered cells referenced. *)
let _ = (add_fit, add_overflow, add_overflow_flag, add_boundary_exact, subtract_fit, subtract_unsigned_negative, subtract_signed_fit, subtract_signed_overflow, compute_fit, compute_overflow, compute_multi_partial, compute_multi_partial_b, compute_multi_partial_f, compute_multi_fit, divide_dynamic_zero, divide_dynamic_zero_n, divide_literal_zero, divide_fit, divide_one_by_one, divide_neg_one_by_zero, not_only_fit, not_only_overflow, on_only_fit, on_only_overflow, nested_handlers, nested_handlers_m, loop_fit, loop_overflow, loop_until_overflow, loop_times_overflow, loop_test_after_overflow, performed_over_budget_n, performed_over_budget_f, malformed_twin, performed_bump, performed_bump_flag, comp5_wide_overflow, comp5_wide_fit, vpic_overflow, vpic_fit, pic_repeat_overflow, pic_repeat_boundary, pic_repeat_mixed_overflow, pic_repeat_mixed_boundary, pic_repeat_signed_overflow, pic_repeat_signed_boundary, pic_repeat_unsigned_negative, data_zero_guard, data_zero_guard_single, data_nonzero_fit, usage_data_receiver, unbounded_alphanumeric_receiver, unbounded_undeclared_receiver, edited_sign_minus, edited_sign_trailing, edited_sign_plus, edited_sign_cr, edited_sign_db, edited_float_minus, edited_float_dollar_fit, edited_point_overflow, edited_comma_fit, edited_trailing_sign_expr, edited_point_neg_unsigned, edited_no9_zzz_overflow, edited_no9_star_overflow, edited_no9_add_overflow, edited_no9_neg_unsigned, search_on_handler_in_loop, search_on_handler_in_varying, rounded_word_is_phrase, divide_zero_no_clause_faults, stmt002_not_only_runtime, stmt002_bare, stmt002_with_clause, array_receiver, f6_blocking_loop, f6_blocking_stale_loop, f6_blocking_partial, f6_blocking_notonly, f6_blocking_data_add, f6_data_arith_add, f6_f2_fit, f6_f2_sub, f6_f2_neg, f6_f2_signed, f6_f2_signed_neg, f6_f2_add, f6_f4_leading_pp9, f6_f4_p29, f6_f4_p9, f6_f4_pp9, f6_f4_vpp9, f6_f4_pp9_fit, f6_f4_9pp, f6_loop_after, f6_loop_after_multi, f6_loop_nested_after, f6_loop_nested3_after, f6_loop_nested_div0, f6_loop_nested_div_nonzero_data, f6_b1_ta_outer_until_trail, f6_b1_ta_outer_varying_trail, f6_b2_takeless_data_recv, f6_n3_trailing_p_neg, f6_n4_literal_zero_nested, f6_n7_dangling_not, f6_loop_div0_depth1, f6_loop_nested_div_const, f6_loop_nested_div_literal, f6_loop_nested_div_both, f6_loop_nested_div_notonly, f6_loop_nested_div_zero, f6_loop_nested_div_runtime, f6_loop_seq_two, f6_loop_nested_multi_inner, f6_loop_nested_multi_recv, f6_loop_nested_on_only, f6_loop_nested_idata_handler, f6_loop_nested_after_rest, f6_outpara_8, f6_multi_mn_m_handler, b7_compute_exact,
  b7_compute_rounded, b7_compute_v, b7_add_receiver, b7_on_flag, b7_not_flag,
  b7_compute_on_flag, b7_nested, b7_tail_also_reads, b7p_para_exact,
  b7p_para_rounded, b7p_para_v, b7p_para_nested, b7p_para_on_flag,
  b7p_para_not_flag, f6_multi_mn_n_handler, f6_multi_mn_n_rest, f6_multi_mn_m_rest, f6_multi_nm_m_handler, f6_multi_nm_n_handler, f6_multi_nm_n_rest, f6_multi_nm_m_rest, f6_loop_after_multi_bc, f6_loop_nested_after_bc, f6_loop_times_div_store, f6_loop_before, f6_loop_times, f6_loop_varying, f6_loop_nested_times, f6_loop_nested_varying, f6_loop_out_times, f6_outpara_9, f6_outpara_10, f6_data_0, f6_f1_noclause_group, f6_odd_12)
