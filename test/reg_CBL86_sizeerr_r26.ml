(** Lane 86 r26 (review r22 B4 + B5): SHARED-PARAGRAPH STATE on the
    default and -O1 routes.

    B4: a paragraph performed from two sites with a loop inside an
    IF/EVALUATE arm compiled to [(con unit ())] once shared (over the
    node budget at default; always at b0): the arm-loop exit never
    applied the return continuation. Cells [b4_u1] (IF-arm VARYING
    loop, S performed twice) and [b4_s71] (checked ADD inside the
    arm loop with ON SIZE ERROR) pin the COBOL values.

    B5a: writes made inside an earlier loop of a performed paragraph
    were lost when another loop followed. Cells [b5a_m1] (one S, loop
    writing then a second loop), [b5a_m2] (S twice) and [b5a_b4r]
    (QQ accumulator then a second loop) pin the COBOL values.

    B5b: a THRU range whose S paragraph is over budget (shared) while
    P stays pasted lost S's state. Cells [b5b_v1_plain] (small,
    pasted sanity), [b5b_v1_shared_S] (S inflated past the sharing
    budget so P stays pasted while S goes shared — the mixed shape
    that gave 0 for 33) and [b5b_n3m_shared_S] (IF-arm loop with S
    shared) pin the COBOL values at default and -O1.

    Cell [net_bites] proves the B4 structural check fires: with the
    return threading deliberately disabled
    ([CABOL_DEBUG_NO_SHARED_TAIL_THREAD=1], the same knob the lane
    uses to demonstrate the net) the shared body must fail the
    compile with the located [CBL-86] internal error naming the
    paragraph instead of emitting a unit stub.

    Every value cell compiles in-process at O3 (default), O1 and O0
    and at call budget 0 (shared path, forked child like reg_CBL58)
    and evaluates the UPLC with the exact nix [pluc] binary, asserting
    the exact hand-computed COBOL value written next to each cell. *)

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
      "reg_CBL86_sizeerr_r26 requires the exact pluc binary; install \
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

(** Compile with extra environment set in a forked child only (OUnit2
    fails tests that mutate their own environment). [budget] sets
    [CABOL_DEBUG_PERFORM_CALL_BUDGET]; [extra_env] sets additional
    variables (used by the net-bites cell). Mirrors reg_CBL58 /
    reg_CBL86_on_size_error. *)
let compile_isolated_env ~label ~source ~budget ~extra_env level =
  let out_path = Filename.temp_file "reg_c86r26_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c86r26_err_" ".txt" in
  match Unix.fork () with
  | 0 -> (
      (try
         (match budget with
         | Some n ->
             Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
               (string_of_int n)
         | None -> ());
         List.iter (fun (k, v) -> Unix.putenv k v) extra_env;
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
         exit 1))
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

(** Result-returning variant (for cells that assert a refusal): [Ok
    uplc] on success, [Error detail] on compile refusal. *)
let try_compile_isolated_env ~label ~source ~budget ~extra_env level =
  try Ok (compile_isolated_env ~label ~source ~budget ~extra_env level)
  with exn -> (
    match exn with
    | Unix.Unix_error _ | Sys_error _ -> raise exn
    | _ ->
        Error
          (Printf.sprintf "%s: %s" label (Printexc.to_string exn)))

let compile_isolated ~label ~source ~budget level =
  compile_isolated_env ~label ~source ~budget ~extra_env:[] level

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_c86r26_" ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c86r26_" ".out" in
      let stderr_path = Filename.temp_file "reg_c86r26_" ".err" in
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
    \       CONTRACT-ID. LOOP86R26.\n\
    \       ENVIRONMENT DIVISION.\n\
    \       CONFIGURATION SECTION.\n\
    \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
    \       DATA DIVISION.\n\
    \       WORKING-STORAGE SECTION.\n\
     %s\n\
    \       PROCEDURE DIVISION.\n\
     %s\n\
    \       END CONTRACT LOOP86R26.\n"
    ws_division main_paragraphs

(** Assert the exact COBOL value at default O3/O1/O0 and at the shared
    route (budget 0, O3 and O1). *)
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

let cell name source expected =
  name >:: fun _ -> check_value ~label:name ~source ~expected

let int n = Printf.sprintf "(program 1.1.0 (con integer %d))" n

(* S inflation past the sharing budget (mirrors the review's gen_inf:
   each COMPUTE is ~82 CPS nodes; 100 give ~8200, over the 7000-node
   budget, so S goes shared while P stays pasted; the ZZ scratch
   field is never read, so the COBOL value is unchanged). *)
let inflate_s n =
  String.concat ""
    (List.init n (fun _ ->
       "           COMPUTE ZZS = ZZS * 2 + ZZS * 3 + ZZS * 4 + ZZS * 5 \
        + ZZS * 6 + 1.\n"))

(* Hand oracle 33 (same trace as v1 plain): the ZZ inflation is never
   read. This is the mixed pasted-P / shared-S shape. *)
let src_b5b_v1_shared =
  prog
    "       01 ZZS PIC 9(9) VALUE 0.\n\
    \       01 L PIC 9(18) VALUE 0.\n\
    \       01 QQ PIC 9(9) VALUE 0.\n\
    \       01 K PIC 9(2) VALUE 0."
    ("       MAIN-LOGIC.\n\
     \           PERFORM P THRU S.\n\
     \           PERFORM P THRU S.\n\
     \           COMPUTE L = QQ.\n\
     \           GOBACK RETURNING L.\n\
     \       P.\n\
     \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
     \           CONTINUE\n\
     \           END-PERFORM.\n\
     \       S.\n"
    ^ inflate_s 100
    ^ "           COMPUTE QQ = QQ * 10 + K.")

(* Hand oracle 123123: the K loop ends at 3, the IF arm loops
   J = 1..3 with QQ = QQ * 10 + J, twice. ZZ inflation unread. *)
let src_b5b_n3m_shared =
  prog
    "       01 ZZS PIC 9(9) VALUE 0.\n\
    \       01 L PIC 9(18) VALUE 0.\n\
    \       01 QQ PIC 9(18) VALUE 0.\n\
    \       01 K PIC 9(2) VALUE 0.\n\
    \       01 J PIC 9(2) VALUE 0.\n\
    \       01 M PIC 9(2) VALUE 0."
    ("       MAIN-LOGIC.\n\
     \           COMPUTE QQ = 0.\n\
     \           PERFORM P THRU S.\n\
     \           PERFORM P THRU S.\n\
     \           COMPUTE L = QQ.\n\
     \           GOBACK RETURNING L.\n\
     \       P.\n\
     \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
     \           CONTINUE\n\
     \           END-PERFORM.\n\
     \       S.\n"
    ^ inflate_s 100
    ^ "           IF K = 3\n\
      \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
      \           COMPUTE QQ = QQ * 10 + J\n\
      \           END-PERFORM\n\
      \           END-IF.")



(** Assert the compile is refused, and that the refusal is the located
    B4 structural internal error (not a silent unit stub and not an
    unlocated failure). *)
let check_net_bites ~label ~source =
  require_pluc ();
  let contains_sub needle hay =
    let n = String.length needle and h = String.length hay in
    let rec go i =
      if i + n > h then false
      else if String.sub hay i n = needle then true
      else go (i + 1)
    in
    go 0
  in
  let has_loc msg =
    let h = String.length msg in
    let rec go i =
      if i + 4 > h then false
      else if msg.[i] = ':' && msg.[i + 1] >= '0' && msg.[i + 1] <= '9'
      then true
      else go (i + 1)
    in
    go 0
  in
  match
    try_compile_isolated_env ~label ~source ~budget:None
      ~extra_env:[ ("CABOL_DEBUG_NO_SHARED_TAIL_THREAD", "1") ]
      Opt.O3
  with
  | Ok _ ->
      assert_failure
        (Printf.sprintf
           "%s: compiled with threading disabled (expected the \
            structural no-unit refusal)"
           label)
  | Error msg ->
      assert_bool (label ^ ": refusal names CBL-86: " ^ msg)
        (contains_sub "CBL-86" msg);
      assert_bool (label ^ ": refusal is located: " ^ msg) (has_loc msg)

(* Hand oracle 123123: S runs twice; each run loops J = 1..3 with
   QQ = QQ * 10 + J, so QQ goes 0 -> 123 -> 123123. *)
let src_b4_u1 =
  prog
    "       01 L PIC 9(18) VALUE 0.\n\
    \       01 QQ PIC 9(9) VALUE 0.\n\
    \       01 J PIC 9(2) VALUE 0.\n\
    \       01 K PIC 9(2) VALUE 3."
    "       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           IF K = 3\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
    \           COMPUTE QQ = QQ * 10 + J\n\
    \           END-PERFORM\n\
    \           END-IF."

(* Hand oracle 901: P runs twice; each run loops J = 1..2 adding 30
   to N with ON SIZE ERROR. N is PIC 9(2): P1 takes N 0 -> 60; P2
   takes N 60 -> 90 then the 90 + 30 = 120 addition overflows, so C
   becomes 1 and N stays 90. L = N * 10 + C = 901. *)
let src_b4_s71 =
  prog
    "       01 L PIC S9(18) VALUE 0.\n\
    \       01 N PIC 9(2) VALUE 0.\n\
    \       01 C PIC 9 VALUE 0.\n\
    \       01 J PIC 9 VALUE 0."
    "       MAIN-LOGIC.\n\
    \           PERFORM P.\n\
    \           PERFORM P.\n\
    \           COMPUTE L = N * 10 + C.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           IF N < 99\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           ADD 30 TO N ON SIZE ERROR ADD 1 TO C END-ADD\n\
    \           END-PERFORM\n\
    \           END-IF."

(* Hand oracle 30: S runs once; the first loop adds 30 to N (one
   iteration J = 1..1), the second loop only continues. L = N = 30. *)
let src_b5a_m1 =
  prog
    "       01 L PIC 9(18) VALUE 0.\n\
    \       01 N PIC 9(3) VALUE 0."
    "       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = N.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           ADD 30 TO N\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM."

(* Hand oracle 60: as m1 but S runs twice, so N = 30 + 30. *)
let src_b5a_m2 =
  prog
    "       01 L PIC 9(18) VALUE 0.\n\
    \       01 N PIC 9(3) VALUE 0."
    "       MAIN-LOGIC.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = N.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 1\n\
    \           ADD 30 TO N\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM."

(* Hand oracle 4: S runs twice; each run adds 1 to QQ twice
   (J = 1..2), so QQ goes 0 -> 2 -> 4. *)
let src_b5a_b4r =
  prog "       01 L PIC 9(18) VALUE 0."
    "       MAIN-LOGIC.\n\
    \           COMPUTE QQ = 0.\n\
    \           PERFORM S.\n\
    \           PERFORM S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       S.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           ADD 1 TO QQ\n\
    \           END-PERFORM.\n\
    \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM."

(* Hand oracle 33: P THRU S runs twice; each pass runs the K loop
   (K ends at 3) then QQ = QQ * 10 + K, so QQ goes 0 -> 3 -> 33. *)
let src_b5b_v1 =
  prog
    "       01 ZZS PIC 9(9) VALUE 0.\n\
    \       01 L PIC 9(18) VALUE 0.\n\
    \       01 QQ PIC 9(9) VALUE 0.\n\
    \       01 K PIC 9(2) VALUE 0."
    "       MAIN-LOGIC.\n\
    \           PERFORM P THRU S.\n\
    \           PERFORM P THRU S.\n\
    \           COMPUTE L = QQ.\n\
    \           GOBACK RETURNING L.\n\
    \       P.\n\
    \           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 2\n\
    \           CONTINUE\n\
    \           END-PERFORM.\n\
    \       S.\n\
    \           COMPUTE QQ = QQ * 10 + K."

(* Shared-route twin of u1 (S past the sharing budget, ZZ unread):
   hand oracle 123123, same trace. *)
let src_b4_u1_shared =
  prog
    "       01 ZZS PIC 9(9) VALUE 0.\n\
    \       01 L PIC 9(18) VALUE 0.\n\
    \       01 QQ PIC 9(9) VALUE 0.\n\
    \       01 J PIC 9(2) VALUE 0.\n\
    \       01 K PIC 9(2) VALUE 3."
    ("       MAIN-LOGIC.\n\
     \           PERFORM S.\n\
     \           PERFORM S.\n\
     \           COMPUTE L = QQ.\n\
     \           GOBACK RETURNING L.\n\
     \       S.\n"
    ^ inflate_s 100
    ^ "           IF K = 3\n\
      \           PERFORM VARYING J FROM 1 BY 1 UNTIL J > K\n\
      \           COMPUTE QQ = QQ * 10 + J\n\
      \           END-PERFORM\n\
      \           END-IF.")

let suite =
  "reg_CBL86_sizeerr_r26"
  >::: [
         cell "b4_u1_if_arm_loop_twice" src_b4_u1 (int 123123);
         cell "b4_u1_if_arm_loop_shared" src_b4_u1_shared (int 123123);
         cell "b4_s71_checked_add" src_b4_s71 (int 901);
         cell "b5a_m1_loop_then_loop" src_b5a_m1 (int 30);
         cell "b5a_m2_twice" src_b5a_m2 (int 60);
         cell "b5a_b4r_write_then_loop" src_b5a_b4r (int 4);
         cell "b5b_v1_thru_plain" src_b5b_v1 (int 33);
         cell "b5b_v1_thru_shared_S" src_b5b_v1_shared (int 33);
         cell "b5b_n3m_if_arm_shared_S" src_b5b_n3m_shared (int 123123);
         "net_bites_u1"
         >:: (fun _ ->
               check_net_bites ~label:"net_bites_u1"
                 ~source:src_b4_u1_shared);
       ]

let () = run_test_tt_main suite
