(** Lane 86 r9 (NEW-ITEM, found by the lane-69 review r15): the
    default (pasted) route lost writes made in a PERFORMed paragraph
    that precede a post-test (TEST AFTER) loop or an EXIT PERFORM
    CYCLE — the caller rest fell back outside the loop's accumulator
    scope — while the b0 (shared) route gave the COBOL value (and
    crashed unlocated on an undeclared VARYING counter).

    Each cell compiles in-process at O3 (default), O1 and O0 and at
    call budget 0 (shared path, forked child like reg_CBL58) and
    evaluates the UPLC with the exact nix [pluc] binary, asserting the
    exact COBOL value. Shapes: paragraph writes before (via a
    PERFORMed setter) / inside (dead and live IF arms) / after
    (trailing write) TEST AFTER UNTIL, TEST AFTER VARYING, n TIMES
    loops, inline loops, nested loops, paragraph chains, EXIT PERFORM
    and EXIT PERFORM CYCLE, one and many iterations. *)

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
      "reg_CBL86b_pasted_loop_writes requires the exact pluc binary; \
       install the nix dev shell (direnv exec) and retry"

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
    environment). Mirrors reg_CBL58 / reg_CBL86_on_size_error. *)
let compile_isolated ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_c86b_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c86b_err_" ".txt" in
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
      | Unix.WEXITED 0 -> (
          let uplc = read_file out_path in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          uplc)
      | _ ->
          let msg =
            try read_file err_path with Sys_error _ -> "unknown error"
          in
          assert_failure
            (Printf.sprintf "%s: isolated compile failed: %s" label msg))

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_c86b_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c86b_" ".out" in
      let stderr_path = Filename.temp_file "reg_c86b_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "%s --timeout 60 %s --arg %s > %s 2> %s"
                 (Filename.quote pluc_bin)
                 (Filename.quote uplc_path)
                 (Filename.quote arg) (Filename.quote stdout_path)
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
    \       CONTRACT-ID. LOOP86B.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
     %s\n\
    \       PROCEDURE DIVISION.\n\
     %s\n\
    \       END CONTRACT LOOP86B.\n"
    ws_division main_paragraphs

let ws_plain = "       01 L PIC 9(3) VALUE 0."
let ws_decl_i = "       01 L PIC 9(3) VALUE 0.\n       01 I PIC 9(2) VALUE 0."
let ws_decl_k = "       01 L PIC 9(3) VALUE 0.\n       01 K PIC 9(3) VALUE 0."

let main_twice p_body extra_paras =
  Printf.sprintf
    "       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
     %s\
    \           PERFORM P.\n\
    \           PERFORM P.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
     %s\
     %s\
    \       R.\n\
    \           COMPUTE QQ = 2.\n"
    "" p_body extra_paras

let main_inline stmts =
  Printf.sprintf
    "       MAIN-LOGIC.\n%s       COMPUTE L = QQ.\n       GOBACK RETURNING L.\n"
    stmts

(** Assert the exact COBOL value at default and shared (b0) routes,
    O3/O1/O0 (O0 only at the default budget: the matrix evidence
    covers O0 x b0). *)
let check_value ~label ~source ~expected =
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
    [
      (Opt.O3, None);
      (Opt.O3, Some 0);
      (Opt.O1, None);
      (Opt.O1, Some 0);
      (Opt.O0, None);
    ]

let cell name ws body expected =
  name >:: fun _ -> check_value ~label:name ~source:(prog ws body) ~expected

let cell_inline name ws stmts expected =
  name >:: fun _ ->
  check_value ~label:name ~source:(prog ws (main_inline stmts)) ~expected

let ws_big = "       01 L PIC 9(18) VALUE 0."
let ws_big_m = "       01 L PIC 9(18) VALUE 0.\n       01 M PIC 9(3) VALUE 0."
let ws_big_k = "       01 L PIC 9(18) VALUE 0.\n       01 K PIC 9(3) VALUE 0."
let ws_big_j = "       01 L PIC 9(18) VALUE 0.\n       01 J PIC 9(3) VALUE 0."
let ws_big_qq = "       01 L PIC 9(18) VALUE 0.\n       01 QQ PIC 9(4) VALUE 0."
let ws_big_qq_j =
  "       01 L PIC 9(18) VALUE 0.\n       01 QQ PIC 9(4) VALUE 0.\n       01 J PIC 9(4) VALUE 0."

(** Assert the exact COBOL value at default O3/O1/O0 and that the
    shared route (budget 0, O3 and O1) refuses with a located error:
    the undeclared-counter take performed from inside the loop (the
    decided R15 take class) reads the COBOL value on the pasted
    routes while the shared route keeps lane 69's refusal. *)
let check_value_def_and_b0_refusal ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun level ->
      let uplc = compile_isolated ~label ~source ~budget:None level in
      let status, out = eval_uplc uplc spending_arg in
      assert_equal ~msg:(label ^ ": pluc exit") 0 status;
      let first =
        match String.split_on_char '\n' out with
        | h :: _ -> String.trim h
        | [] -> ""
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s (%s, default budget): value" label
             (Opt.to_string level))
        expected first)
    [ Opt.O3; Opt.O1; Opt.O0 ];
  List.iter
    (fun level ->
      (try
         let _uplc =
           compile_isolated ~label ~source ~budget:(Some 0) level
         in
         assert_failure
           (Printf.sprintf "%s (%s): shared route compiled (expected refusal)"
              label (Opt.to_string level))
       with
       | Unix.Unix_error _ as e -> raise e
       | Sys_error _ as e -> raise e
       | _ -> ()))
    [ Opt.O3; Opt.O1 ]

let cell_def_value_b0_refusal name ws body expected =
  name >:: fun _ ->
  check_value_def_and_b0_refusal ~label:name ~source:(prog ws body) ~expected

(** Assert the shared route (budget 0, O3 and O1) gives the exact
    COBOL value while the default route (O3/O1/O0) refuses with a
    located error: the execution-order keep (Lane 86 r19, review r17
    B1 residue) silences the keep for reads the performs graph
    reaches from the loop onwards, which lane 69 still refuses on the
    pasted route. *)
let check_b0_value_def_refusal ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun level ->
      let uplc = compile_isolated ~label ~source ~budget:(Some 0) level in
      let status, out = eval_uplc uplc spending_arg in
      assert_equal ~msg:(label ^ ": pluc exit") 0 status;
      let first =
        match String.split_on_char '\n' out with
        | h :: _ -> String.trim h
        | [] -> ""
      in
      assert_equal
        ~msg:
          (Printf.sprintf "%s (%s, budget 0): value" label
             (Opt.to_string level))
        expected first)
    [ Opt.O3; Opt.O1 ];
  List.iter
    (fun level ->
      (try
         let _uplc = compile_isolated ~label ~source ~budget:None level in
         assert_failure
           (Printf.sprintf "%s (%s): default route compiled (expected refusal)"
              label (Opt.to_string level))
       with
       | Unix.Unix_error _ as e -> raise e
       | Sys_error _ as e -> raise e
       | _ -> ()))
    [ Opt.O3; Opt.O1; Opt.O0 ]

let cell_def_refusal_b0_value name ws body expected =
  name >:: fun _ ->
  check_b0_value_def_refusal ~label:name ~source:(prog ws body) ~expected

(** Assert only that the shared route (budget 0, O3 and O1) refuses
    with a located error (the decided rule-2 class, Lane 86 r19):
    no assertion on the default route. *)
let check_b0_refusal_only ~label ~source =
  require_pluc ();
  List.iter
    (fun level ->
      (try
         let _uplc =
           compile_isolated ~label ~source ~budget:(Some 0) level
         in
         assert_failure
           (Printf.sprintf "%s (%s): shared route compiled (expected refusal)"
              label (Opt.to_string level))
       with
       | Unix.Unix_error _ as e -> raise e
       | Sys_error _ as e -> raise e
       | _ -> ()))
    [ Opt.O3; Opt.O1 ]

let cell_b0_refusal_only name ws body =
  name >:: fun _ ->
  check_b0_refusal_only ~label:name ~source:(prog ws body)

(** Compile isolated, returning the refusal text instead of failing:
    for exact located-refusal pins on the shared route. *)
let refusal_isolated ~label ~source ~budget level =
  let err_path = Filename.temp_file "reg_c86b_err_" ".txt" in
  match Unix.fork () with
  | 0 -> (
      (try
         (match budget with
         | Some n ->
             Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
               (string_of_int n)
         | None -> ())
       with _ -> ());
      (try
         let _uplc = compile_source ~label ~source level in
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
         exit 1))
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      let text = try read_file err_path with Sys_error _ -> "" in
      (try Sys.remove err_path with Sys_error _ -> ());
      match status with
      | Unix.WEXITED 0 -> `Compiled
      | _ -> `Refused text)
  | exception _ -> assert_failure (label ^ ": fork failed")

(** Assert the shared route (budget 0, O3 and O1) refuses with exactly
    [expected] (the located [CBL-84] shared-route wording at the read
    span): no assertion on the default route. Lane 86 r21 (review
    r19 B2): continuation-less shared splices at budget 0. *)
let check_b0_exact_refusal ~label ~source ~expected =
  require_pluc ();
  List.iter
    (fun level ->
      match refusal_isolated ~label ~source ~budget:(Some 0) level with
      | `Compiled ->
          assert_failure
            (Printf.sprintf "%s (%s): shared route compiled (expected refusal)"
               label (Opt.to_string level))
      | `Refused text ->
          assert_equal
            ~msg:
              (Printf.sprintf "%s (%s, budget 0): refusal text" label
                 (Opt.to_string level))
            expected text)
    [ Opt.O3; Opt.O1 ]

let cell_b0_exact_refusal name ws body expected =
  name >:: fun _ ->
  check_b0_exact_refusal ~label:name ~source:(prog ws body) ~expected

let int n = Printf.sprintf "(program 1.1.0 (con integer %d))" n

let ta_dead =
  "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
  \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
  \           END-PERFORM.\n"

let ta_live =
  "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
  \           COMPUTE QQ = 1\n\
  \           END-PERFORM.\n"

let tav_dead =
  "           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 1\n\
  \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
  \           END-PERFORM.\n"

let tav_live =
  "           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 1\n\
  \           COMPUTE QQ = 1\n\
  \           END-PERFORM.\n"

let trail3 = "           COMPUTE QQ = 3.\n"
let perform_r = "           PERFORM R.\n"

let suite =
  "reg_CBL86b_pasted_loop_writes"
  >::: [
         (* The four review-r15 shapes. *)
         cell "m1-postuntil-dead" ws_plain (main_twice (perform_r ^ ta_dead) "") (int 2);
         cell "m1-postvary-dead" ws_plain (main_twice (perform_r ^ tav_dead) "") (int 2);
         cell "n2-in-post-until"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           END-PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "m2-times-cycle"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM CYCLE\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         (* TEST AFTER UNTIL matrix. *)
         cell "a1-ta-dead" ws_plain (main_twice (perform_r ^ ta_dead) "") (int 2);
         cell "a2-ta-live" ws_plain (main_twice (perform_r ^ ta_live) "") (int 1);
         cell "a3-ta-dead-trail" ws_plain (main_twice (perform_r ^ ta_dead ^ trail3) "") (int 3);
         cell "a4-ta-live-trail" ws_plain (main_twice (perform_r ^ ta_live ^ trail3) "") (int 3);
         cell "a5-ta-nested-times"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           END-PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "a6-ta-ifelse"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           IF 1 = 2 COMPUTE QQ = 1 ELSE COMPUTE QQ = 4 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 4);
         cell "a7-ta-live-if"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           IF 1 = 1 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "a8-ta-counter"
           ws_decl_i
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL I > 2\n\
                \           IF 1 = 2 COMPUTE QQ = 1 ELSE ADD 1 TO I END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         (* TEST AFTER VARYING matrix. *)
         cell "b1-tav-dead" ws_plain (main_twice (perform_r ^ tav_dead) "") (int 2);
         cell "b2-tav-live" ws_plain (main_twice (perform_r ^ tav_live) "") (int 1);
         cell "b3-tav-dead-trail" ws_plain (main_twice (perform_r ^ tav_dead ^ trail3) "") (int 3);
         cell "b4-tav-dead-3iter"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 2\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "b5-tav-dead-decl" ws_decl_i (main_twice (perform_r ^ tav_dead) "") (int 2);
         (* TIMES matrix. *)
         cell "c1-times-live"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "c2-times-cycle"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM CYCLE\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "c3-times1-cycle"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 1 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM CYCLE\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "c4-times-dead"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "c5-times-dead-trail"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n\
                \           COMPUTE QQ = 3.\n")
              "")
           (int 3);
         cell "c6-times-exit"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "c7-times-exit-deadarm"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           IF 1 = 2 EXIT PERFORM END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "c8-times3-live"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 3 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         (* TEST BEFORE controls. *)
         cell "d1-tb-dead"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST BEFORE UNTIL 1 = 1\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "d2-tb-counter"
           ws_decl_i
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST BEFORE UNTIL I > 1\n\
                \           ADD 1 TO I\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "d3-tbv-dead"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST BEFORE VARYING I FROM 1 BY 1 UNTIL I > 1\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "d4-tbv-live"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST BEFORE VARYING I FROM 1 BY 1 UNTIL I > 1\n\
                \           COMPUTE QQ = 1\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         (* Inline loops in MAIN. *)
         cell_inline "e1-inline-ta-dead" ws_plain
           "           COMPUTE QQ = 0.\n\
           \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
           \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
           \           END-PERFORM.\n"
           (int 0);
         cell_inline "e2-inline-ta-dead2" ws_plain
           "           COMPUTE QQ = 2.\n\
           \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
           \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
           \           END-PERFORM.\n"
           (int 2);
         cell_inline "e3-inline-cycle" ws_plain
           "           COMPUTE QQ = 0.\n\
           \           PERFORM 2 TIMES\n\
           \           COMPUTE QQ = 1\n\
           \           EXIT PERFORM CYCLE\n\
           \           END-PERFORM.\n"
           (int 1);
         cell_inline "e4-inline-ta-nested" ws_plain
           "           COMPUTE QQ = 2.\n\
           \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
           \           PERFORM 2 TIMES\n\
           \           COMPUTE QQ = 1\n\
           \           END-PERFORM\n\
           \           END-PERFORM.\n"
           (int 1);
         cell_inline "e5-inline-tav-dead" ws_decl_i
           "           COMPUTE QQ = 2.\n\
           \           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 1\n\
           \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
           \           END-PERFORM.\n"
           (int 2);
         cell_inline "e6-inline-tb-dead" ws_plain
           "           COMPUTE QQ = 2.\n\
           \           PERFORM WITH TEST BEFORE UNTIL 1 = 1\n\
           \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
           \           END-PERFORM.\n"
           (int 2);
         cell_inline "e7-inline-times-live" ws_plain
           "           COMPUTE QQ = 0.\n\
           \           PERFORM 2 TIMES\n\
           \           COMPUTE QQ = 1\n\
           \           END-PERFORM.\n"
           (int 1);
         (* Nested loops and paragraph chains. *)
         cell "f1-ta-ta-dead"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "f2-times-ta-dead"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "f3-ta-times-dead"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           PERFORM 2 TIMES\n\
                \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
                \           END-PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "f4-chain-s"
           ws_plain
           (main_twice "           PERFORM R.\n           PERFORM S.\n"
              "       S.\n\
              \           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
              \           IF 1 = 2 COMPUTE QQ = 1 END-IF\n\
              \           END-PERFORM.\n")
           (int 2);
         (* EXIT PERFORM. *)
         cell "g1-ta-exit"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "g2-ta-exit-else"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           IF 1 = 2 COMPUTE QQ = 1 ELSE EXIT PERFORM END-IF\n\
                \           END-PERFORM.\n")
              "")
           (int 2);
         cell "g3-ta-nested-exit"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n\
                \           PERFORM 2 TIMES\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM\n\
                \           END-PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "g4-tb-exit"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST BEFORE UNTIL 1 = 2\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "g5-tav-exit"
           ws_plain
           (main_twice
              (perform_r
              ^ "           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 1\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         (* Lane 86 r11 (review r9 B1): loop bodies ending in ADD then
            an unconditional EXIT PERFORM CYCLE. ends_in_jump used to
            miss the jump after an ADD, so the default route lost the
            loop writes and the write after the loop. *)
         cell "r11-b1-times-add-cycle"
           ws_decl_k
           (main_twice
              (perform_r
              ^ "           PERFORM 2 TIMES\n\
                \           ADD 1 TO K\n\
                \           COMPUTE QQ = 1\n\
                \           EXIT PERFORM CYCLE\n\
                \           END-PERFORM.\n")
              "")
           (int 1);
         cell "r11-b1-tb-add-cycle"
           ws_decl_k
           (main_twice
              (perform_r
              ^ "           MOVE 0 TO K.\n\
                \           PERFORM UNTIL K >= 2\n\
                \           ADD 1 TO K\n\
                \           COMPUTE QQ = QQ + 1\n\
                \           EXIT PERFORM CYCLE\n\
                \           END-PERFORM.\n")
              "")
           (int 4);
         (* Lane 86 r11 (review r9 B2): double-PERFORM paragraph with
            an ADD before the shared PERFORM. The shared route used to
            crash unlocated (BE-CPS-WF Free variable K); it now gives
            the COBOL value. *)
         cell "r11-b2-double-paste-add"
           ws_plain
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P.\n\
           \           PERFORM P.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           MOVE 0 TO K.\n\
           \           ADD 1 TO K.\n\
           \           PERFORM S.\n\
           \       R.\n\
           \           COMPUTE QQ = QQ * 10 + 1.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + 2.\n"
           (int 22);
         (* Lane 86 r17 (review r15 B1): THRU-range loop-counter continuation. The shared route threads the loop exit binding to a later read in the same spliced body (same paragraph, later range paragraph, or a paragraph those perform); the keep stays silent and the COBOL value results. Seven shapes also compile on the default routes; six are rejected there by lane 69 and pinned as b0-only cells, plus four own mutants. *)
         cell "r17-b1-thru-loop-read-in-S-and-P-after"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 3333);
         cell "r17-b1-thru-exitperform-read-in-S"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           IF K = 2 EXIT PERFORM END-IF\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 22);
         cell "r17-b1-thru-three-performs"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 333333);
         cell "r17-b1-thru-rt06-lowercase"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING k FROM 1 BY 1 UNTIL k > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + k.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + k.\n"
           (int 3333);
         cell "r17-b1-thru-testafter-exitperform"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM WITH TEST AFTER VARYING K FROM 1 BY 1 UNTIL K > 5\n\
           \           IF K = 2 EXIT PERFORM END-IF\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 22);
         cell "r17-b1-thru-loop-read-in-S-then-T-nested"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \       S.\n\
           \           PERFORM T.\n\
           \       T.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 3333);
         cell "r17-b1-thru-exitperform-read-in-P-and-S"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           IF K = 2 EXIT PERFORM END-IF\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 2222);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here; now every route gives the COBOL value. *)
         cell "r17-b1-thru-loop-then-read"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 33);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here; now every route gives the COBOL value. *)
         cell "r17-b1-thru-three-paras-loop-P-read-T"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU T.\n\
           \           PERFORM P THRU T.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           CONTINUE.\n\
           \       T.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 33);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here; now every route gives the COBOL value. *)
         cell "r17-b1-thru-loop-read-in-S-nested-T"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           PERFORM T.\n\
           \       T.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 33);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here; now every route gives the COBOL value. *)
         cell "r17-b1-thru-loop-move-K-to-M-read-in-S"
           ws_big_m
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           MOVE K TO M.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 33);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here; now every route gives the COBOL value. *)
         cell "r17-b1-thru-loop-if-read-in-P-read-in-S"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           IF K > 0 CONTINUE END-IF.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 33);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here; now every route gives the COBOL value. *)
         cell "r17-b1-thru-loop-read-in-S-twice"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 3333);
         cell "r17-m1-thru-read-P-S-and-T"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \           PERFORM T.\n\
           \       T.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 333333);
         cell "r17-m2-thru-exitperform-at-1"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           IF K = 1 EXIT PERFORM END-IF\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 11);
         (* Lane 86 r18 (N2): the default route lost the loop's exit
            state here (main def gave the unreached-counter refusal);
            now every route gives the COBOL value 55. *)
         cell "r17-m3-thru-varying-by-2"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 2 UNTIL K > 3\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \       S.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 55);
         cell "r17-m4-thru-depth3-perform-chain"
           ws_big
           "       MAIN-LOGIC.\n\
           \           COMPUTE QQ = 0.\n\
           \           PERFORM P THRU S.\n\
           \           PERFORM P THRU S.\n\
           \           COMPUTE L = QQ.\n\
           \           GOBACK RETURNING L.\n\
           \       P.\n\
           \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
           \           CONTINUE\n\
           \           END-PERFORM.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n\
           \       S.\n\
           \           PERFORM T.\n\
           \       T.\n\
           \           PERFORM U.\n\
           \       U.\n\
           \           COMPUTE QQ = QQ * 10 + K.\n"
           (int 3333);
         (* Lane 86 r18 (N2): THRU range + inline loop loses the loop's
            exit state on the pasted routes. Exact COBOL values at
            default O3/O1/O0 and shared O3/O1 (rk12 keeps the decided
            shared-route take refusal). *)
         cell "r18-rt04" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-rt05" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           MOVE 9 TO K.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-rt11" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           PERFORM T\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n\
    \       T.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 1212);
         cell "r18-rt14" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM 2 TIMES\n\
    \           PERFORM T\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n\
    \       T.\n\
    \           COMPUTE QQ = QQ * 10 + 1.\n" (int 1111);
         cell_def_value_b0_refusal "r18-rk12" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           PERFORM T\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n\
    \       T.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 1212);
         cell "r18-n201-until-add-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM UNTIL K > 2\n\
    \           ADD 1 TO K\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n202-times-add-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM 3 TIMES\n\
    \           ADD 1 TO K\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 36);
         cell "r18-n203-testafter-varying-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM WITH TEST AFTER VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n204-take-inside-range-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           PERFORM Q\n\
    \           END-PERFORM.\n\
    \       Q.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 12331233);
         cell "r18-n205-read-same-para-and-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3333);
         cell "r18-n206-varying-read-later-para-once" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3);
         cell "r18-n207-range-performed-in-loop" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM 2 TIMES\n\
    \           PERFORM P THRU S\n\
    \           END-PERFORM.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n208-nested-thru-read-in-inner-range-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM Q THRU R.\n\
    \       Q.\n\
    \           CONTINUE.\n\
    \       R.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n209-range-performs-take-read-declared-K-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM T.\n\
    \       T.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n210-until-main-write-loop-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           MOVE 1 TO K.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM UNTIL K > 2\n\
    \           ADD 1 TO K\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n211-times-take-outside-range-twice" ws_big_j
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM 2 TIMES\n\
    \           ADD 1 TO J\n\
    \           PERFORM T\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n\
    \       T.\n\
    \           COMPUTE QQ = QQ * 10 + J.\n" (int 1234);
         cell "r18-n212-three-para-range-loop-in-middle-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU R.\n\
    \           PERFORM P THRU R.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           CONTINUE.\n\
    \       Q.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       R.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r18-n213-varying-by2-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 0 BY 2 UNTIL K > 3\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 44);
         cell "r18-n214-testafter-until-read-later-para-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM WITH TEST AFTER UNTIL K > 2\n\
    \           ADD 1 TO K\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 34);
         (* Lane 86 r19 (review r17 B2): a THRU range whose later
            paragraph reads the counter and contains a loop statement.
            The pasted routes give the COBOL value; the shared
            (budget-0) route cannot thread the caller rest past the
            loop-ending splice, so the r19 safety net refuses located
            instead of emitting the rest as a unit stub. *)
         cell_def_value_b0_refusal "r19-x27-bound-of-second-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 123123);
         cell_def_value_b0_refusal "r19-x27c-from-of-second-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM K BY 1 UNTIL J > 4\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 3434);
         cell_def_value_b0_refusal "r19-x27d-until-of-perform-until" ws_big_m
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           MOVE 0 TO M.\n\
    \           PERFORM UNTIL M >= K\n\
    \           ADD 1 TO M\n\
    \           COMPUTE QQ = QQ * 10 + M\n\
    \           END-PERFORM.\n" (int 123123);
         cell_def_value_b0_refusal "r19-x27e-times-count" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM K TIMES\n\
    \           ADD 1 TO QQ\n\
    \           END-PERFORM.\n" (int 6);
         cell_def_value_b0_refusal "r19-x27f-bound-and-read" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 31233123);
         cell_def_value_b0_refusal "r19-x27g-plain-read-plus-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 312312);
         cell_def_value_b0_refusal "r19-x27i-loop-body-reads-K" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           COMPUTE QQ = QQ * 10 + K\n\
    \           END-PERFORM.\n" (int 3333);
         (* B2 controls: the same shapes without the K read in the
            later paragraph (x27h), without THRU (x27j), and with the
            K-bounded loop in the loop paragraph itself (x27b) thread
            on every route. *)
         cell "r19-x27h-loop-no-K-read" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 1212);
         cell "r19-x27j-nonthru-K-bounded-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P.\n\
    \           PERFORM S.\n\
    \           PERFORM P.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 123123);
         cell "r19-x27b-bound-in-same-para" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P.\n\
    \           PERFORM P.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n" (int 123123);
         (* Lane 86 r19 (review r17 B1 residue): execution-order
            reachability through the performs graph. A reader
            paragraph textually before the loop paragraph is reached
            when execution carries the exit binding to it: performed
            from MAIN after the range (x20 with and without THRU,
            x20c with the read inside an IF, x20e through a later
            paragraph). The pasted routes still refuse (lane 69). *)
         cell_def_refusal_b0_value "r19-x20-reader-before-loop-thru" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM Q.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM Q.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       Q.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3333);
         cell_def_refusal_b0_value "r19-x20b-reader-before-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P.\n\
    \           PERFORM Q.\n\
    \           PERFORM P.\n\
    \           PERFORM Q.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       Q.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 33);
         cell_def_refusal_b0_value "r19-x20c-read-in-IF" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM Q.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM Q.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       Q.\n\
    \           IF K = 3\n\
    \           COMPUTE QQ = QQ * 10 + K\n\
    \           END-IF.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n" (int 33);
         cell_def_refusal_b0_value "r19-x20e-reader-through-R" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM R.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM R.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       Q.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n\
    \       R.\n\
    \           PERFORM Q.\n" (int 33);
         cell "r19-x20d-reader-once-after-ranges" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM Q.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       Q.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n" (int 3);
         (* Nested THRU ranges: the inner range's performer completes,
            so the outer range continues after it with the loop's exit
            state (x06c/x06d). x06/x06b (the inner range also reads)
            give the COBOL value on every route. *)
         cell "r19-x06c-inner-from-middle-outer-reads" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM A THRU C.\n\
    \           PERFORM A THRU C.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       A.\n\
    \           CONTINUE.\n\
    \       B.\n\
    \           PERFORM P THRU S.\n\
    \       C.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n" (int 33);
         cell "r19-x06d-inner-from-first-outer-reads" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM A THRU C.\n\
    \           PERFORM A THRU C.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       A.\n\
    \           PERFORM P THRU S.\n\
    \       B.\n\
    \           CONTINUE.\n\
    \       C.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           CONTINUE.\n" (int 33);
         cell "r19-x06-inner-reads-too" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM A THRU C.\n\
    \           PERFORM A THRU C.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       A.\n\
    \           PERFORM P THRU S.\n\
    \       B.\n\
    \           CONTINUE.\n\
    \       C.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3333);
         cell "r19-x06b-inner-reads-too-swap" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM A THRU C.\n\
    \           PERFORM A THRU C.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       A.\n\
    \           PERFORM P THRU S.\n\
    \       B.\n\
    \           CONTINUE.\n\
    \       C.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3333);
         (* Rule 2 (decided): the loop paragraph performed by a single
            PERFORM from a performed paragraph stays refused on the
            shared route. x08e's pasted routes give the COBOL value;
            x08c's pasted routes give 33 since lane 86 r20 (r18
            wrongly gave 3 for COBOL 33 on def/-O1/-O0: the gate kept
            the rest outside the loop's scope and the second copy's
            QQ write was dropped; r19 misreported it as inherited).
            The r20 value cell sits with the r20 block below. *)
         cell_b0_refusal_only "r19-x08c-thru-S-performs-P" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM P.\n";
         cell_def_value_b0_refusal "r19-x08e-T-performs-P" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM T.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \       T.\n\
    \           PERFORM P.\n" (int 33);
         (* Lane 86 r19 (controller ALSO): review r17's inherited x38 —
            a declared counter's post-loop state without THRU. MAIN
            performs S, P, S; S reads K: 0 then 3. Plus 3 variants. *)
         cell "r19-x38-declared-K-post-loop" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           PERFORM P.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3);
         cell "r19-x38a-declared-K-alternating" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P.\n\
    \           PERFORM S.\n\
    \           PERFORM P.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         cell "r19-x38b-declared-K-once-each" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 3);
         cell "r19-x38c-declared-K-thru-twice" ws_big_k
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n" (int 33);
         (* Lane 86 r20 (B1+B4, review r19 REVISE): wrong values from
            dropped pre-loop writes. The gate pushed the caller rest
            into a loop's exits only when the rest read a variable the
            loop itself binds; writes a pasted paragraph makes before
            its final loop were then dropped (the paste is bound to an
            ignore binder). The descent now records the dominating
            spine binders and loop-tail sites consult the enclosing
            spine's TLet bindings, so a rest reading a paste-path
            write is threaded into the loop's exits where that write
            is in scope. Non-counter reads push unconditionally;
            counter-only matches keep the r18/r19 cover veto. *)
         (* B1 (r18 regression, BLOCKING): x08c gave 3 for COBOL 33 on
            def/-O1/-O0; variants q1c (34 for 334), q1e (3 for 33). *)
         cell_def_value_b0_refusal "r20-x08c-pasted-value" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM P.\n" (int 33);
         cell "r20-q1a-once" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM P.\n" (int 3);
         cell_def_value_b0_refusal "r20-q1b-thrice" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM P.\n" (int 333);
         cell_def_value_b0_refusal "r20-q1c-return-K" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ * 10 + K + 1.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM P.\n" (int 334);
         cell_def_value_b0_refusal "r20-q1e-perform-Q" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM Q.\n\
    \       Q.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 33);
         (* B4 (inherited from main, same cause): a performed paragraph
            ending in a loop lost its pre-loop writes on every route:
            t01 gave 0 for COBOL 1; s11-s13, s19, s20, t02-t06 likewise.
            t05 is the control (the loop body itself writes QQ). *)
         cell "r20-t01-write-then-loop-once" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 1);
         cell "r20-t02-twice" ws_big_qq
"       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-t03-declared-J-twice" ws_big_qq_j
"       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-t04-times-twice" ws_big_qq
"       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM 2 TIMES\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-t05-loop-body-write-control" ws_big_qq
"       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM 3 TIMES\n\
    \           ADD 1 TO QQ\n\
    \           END-PERFORM.\n" (int 8);
         cell "r20-t06-read-between" ws_big_qq
"       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ * 10.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = L + QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 12);
         cell "r20-s11-write-then-loop-para" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM Q.\n\
    \       Q.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-s12-plain-write-then-loop-para" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM Q.\n\
    \       Q.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-s13-plain-write-then-inline-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-s19-scale-then-J-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + 2.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 22);
         cell "r20-s20-write-after-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \           COMPUTE QQ = QQ * 10 + 1.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + 2.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 1212);
         cell_def_value_b0_refusal "r20-s15-read-K-then-times" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM 2 TIMES\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 33);
         cell_def_value_b0_refusal "r20-s16-read-K-then-J-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 33);
         cell_def_value_b0_refusal "r20-s18-three-ranges" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 333);
         (* 10 new shapes of the class (COBOL values hand-traced first):
            a write before a final loop in a pasted/performed
            paragraph — single and repeated PERFORM, THRU ranges
            (two- and three-paragraph), nested loops, absolute and
            accumulating stores, declared and undeclared receivers. *)
         cell "r20-u01-single-absolute-store" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           COMPUTE QQ = 10.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 10);
         cell "r20-u02-twice-add-times" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 2 TO QQ.\n\
    \           PERFORM 2 TIMES\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 4);
         cell "r20-u03-thru-add-then-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           ADD 3 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 6);
         cell "r20-u04-thru-compute-then-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ + 100.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 200);
         cell "r20-u05-single-nested-loops" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM\n\
    \           END-PERFORM.\n" (int 1);
         cell "r20-u06-thrice-add-then-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 3);
         cell "r20-u07-thru3-move-then-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM A THRU C.\n\
    \           PERFORM A THRU C.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       A.\n\
    \           MOVE 5 TO QQ.\n\
    \       B.\n\
    \           CONTINUE.\n\
    \       C.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 5);
         cell "r20-u08-thru-test-after" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           PERFORM WITH TEST AFTER VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 2);
         cell "r20-u09-declared-move-then-loop" ws_big_qq
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           MOVE 42 TO QQ.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 42);
         cell "r20-u10-two-writes-then-loop" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           ADD 1 TO QQ.\n\
    \           COMPUTE QQ = QQ * 10.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n" (int 10);
         (* Lane 86 r21 (review r19 B2): shared splices whose pasted
            body has a completion path with no continuation for the caller
            rest (loop exits via EXIT PERFORM / EXIT PERFORM CYCLE, or a
            loop buried in an IF/EVALUATE arm). The structural net refuses
            them located on the shared route instead of emitting
            (con unit ()). Exact [CBL-84] pins at budget 0, O3 and O1. *)
         cell_b0_exact_refusal "r21-b2-z02" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           IF J = 2 EXIT PERFORM CYCLE END-IF\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM." "r21-b2-z02.cabol:21:52: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-z30" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           IF J = 2 EXIT PERFORM END-IF\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM." "r21-b2-z30.cabol:25:52: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-z31" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           IF J = 2 EXIT PERFORM END-IF\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM." "r21-b2-z31.cabol:21:52: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-z32" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           IF J = 2 EXIT PERFORM CYCLE END-IF\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM." "r21-b2-z32.cabol:21:52: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-n10" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           MOVE 0 TO M.\n\
    \           PERFORM UNTIL M >= K\n\
    \           ADD 1 TO M\n\
    \           IF M = 2 EXIT PERFORM CYCLE END-IF\n\
    \           COMPUTE QQ = QQ * 10 + M\n\
    \           END-PERFORM." "r21-b2-n10.cabol:22:31: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-z04" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           IF K > 1\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM\n\
    \           ELSE\n\
    \           COMPUTE QQ = 9\n\
    \           END-IF." "r21-b2-z04.cabol:21:15: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-z13" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           EVALUATE K\n\
    \           WHEN 3\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM\n\
    \           WHEN OTHER\n\
    \           COMPUTE QQ = 9\n\
    \           END-EVALUATE." "r21-b2-z13.cabol:22:17: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-z33" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           IF K > 5\n\
    \           COMPUTE QQ = 9\n\
    \           ELSE\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM\n\
    \           END-IF." "r21-b2-z33.cabol:21:15: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
         cell_b0_exact_refusal "r21-b2-n14" ws_big
"       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           IF K > 5\n\
    \           COMPUTE QQ = 9\n\
    \           ELSE\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 3\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM\n\
    \           END-IF." "r21-b2-n14.cabol:21:15: error: [CBL-84] K is read in the shared-route splice of paragraph S, whose body ends with no continuation for the rest of the program; the shared route cannot thread the caller rest past it.";
       ]

let () = run_test_tt_main suite
