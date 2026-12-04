(** Lane 69 r21: regression pins for the review-r20 c-probes
    (c01-c62, plain and -X twins), the R19-B1 shapes (y03, y15, y22),
    the R19-B2 shapes (x09-x13), and the six r20-gap shapes (y01,
    c17, c26, c59, c62, q1-loop-then-stmt-move). GENERATED — do not
    hand-edit; regenerate with T/namecase/r21/gen_r21_cells.py from
    judged survey verdicts. Each cell pins the default- and b0-route
    verdicts at O3 (the suite's optimization level): [Refused text]
    pins the exact refusal text, [CompiledNone] pins silent
    compilation (pre-existing runtime repr gaps shared with BASE),
    [CompiledValue v] pins silent compilation plus the pluc unit-arg
    value. Parse-level failures are not pinned here (survey parity
    covers them). *)

open OUnit2

module Parse = Cabol_parser.Parse
module Transform = Cabol_cps.Transform
module Field_analysis = Cabol_cps.Field_analysis
module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  match Sys.getenv_opt "PATH" with
  | None -> assert_failure "PATH is not set; cannot find pluc"
  | Some _ -> (
      match Unix.system "command -v pluc >/dev/null 2>&1" with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure "pluc is not on PATH")

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let compile_source ~label ~source =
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
        { (Backend.Backend_config.default ()) with optimization = Opt.O3 }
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
  let uplc_path = Filename.temp_file "reg_r21_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_r21_" ".out" in
      let stderr_path = Filename.temp_file "reg_r21_" ".err" in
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
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          let out =
            try read_file stdout_path with Sys_error _ -> ""
          in
          (status, out, err)))

let contains_sub needle haystack =
  let hn = String.length haystack and nn = String.length needle in
  if nn = 0 then true
  else if nn > hn then false
  else (
    let found = ref false in
    let i = ref 0 in
    while (not !found) && !i + nn <= hn do
      if String.sub haystack !i nn = needle then found := true;
      incr i
    done;
    !found)

let first_line s =
  match String.split_on_char '\n' s with h :: _ -> h | [] -> ""

let refusal_text_isolated ~label ~source ~budget =
  let out_path = Filename.temp_file "reg_r21_ref_" ".txt" in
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
         let _ = compile_source ~label ~source in
         let oc = open_out_bin out_path in
         Fun.protect
           ~finally:(fun () -> close_out_noerr oc)
           (fun () -> output_string oc "COMPILED");
         exit 0
       with
       | Cabol_cps.Transform_error.Error err ->
           let oc = open_out_bin out_path in
           Fun.protect
             ~finally:(fun () -> close_out_noerr oc)
             (fun () ->
               output_string oc
                 (Cabol_cps.Transform_error.to_string err));
           exit 0
       | exn ->
           let oc = open_out_bin out_path in
           Fun.protect
             ~finally:(fun () -> close_out_noerr oc)
            (fun () ->
              output_string oc ("OTHER: " ^ Printexc.to_string exn));
          exit 0))
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          assert_failure (label ^ ": isolated compile crashed"));
      let text = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      text)
  | exception _ -> assert_failure (label ^ ": fork failed")

let compile_isolated ~label ~source ~budget =
  let out_path = Filename.temp_file "reg_r21_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_r21_err_" ".txt" in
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
         let uplc = compile_source ~label ~source in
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
         exit 1))
  | pid -> (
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
      uplc)
  | exception _ -> assert_failure (label ^ ": fork failed")

type expect =
  | Refused of string
  | CompiledNone
  | CompiledValue of string


(* Probe [c01-ws-read-live-X]. *)
let r21_source_c01_ws_read_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE L = Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c01-ws-read-live]. *)
let r21_source_c01_ws_read_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE L = AB.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c02-ws-read-dead-X]. *)
let r21_source_c02_ws_read_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE M = Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c02-ws-read-dead]. *)
let r21_source_c02_ws_read_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE M = AB.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c03-ws-write-live-X]. *)
let r21_source_c03_ws_write_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           MOVE 3 TO Ab.\n           COMPUTE L = Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c03-ws-write-live]. *)
let r21_source_c03_ws_write_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           MOVE 3 TO ab.\n           COMPUTE L = Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c04-ws-write-dead-X]. *)
let r21_source_c04_ws_write_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           MOVE 3 TO Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c04-ws-write-dead]. *)
let r21_source_c04_ws_write_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           MOVE 3 TO ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c05-ws-if-false-arm-X]. *)
let r21_source_c05_ws_if_false_arm_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           IF 1 = 0\n           COMPUTE L = Ab\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c05-ws-if-false-arm]. *)
let r21_source_c05_ws_if_false_arm =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           IF 1 = 0\n           COMPUTE L = AB\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c06-ws-eval-dead-arm-X]. *)
let r21_source_c06_ws_eval_dead_arm_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE TRUE\n           WHEN 1 = 0\n           COMPUTE L = Ab\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c06-ws-eval-dead-arm]. *)
let r21_source_c06_ws_eval_dead_arm =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE TRUE\n           WHEN 1 = 0\n           COMPUTE L = AB\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c07-ws-unperformed-para-X]. *)
let r21_source_c07_ws_unperformed_para_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE L = Ab.\n       END CONTRACT PROBE.\n"

(* Probe [c07-ws-unperformed-para]. *)
let r21_source_c07_ws_unperformed_para =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE L = AB.\n       END CONTRACT PROBE.\n"

(* Probe [c08-ws-display-X]. *)
let r21_source_c08_ws_display_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           DISPLAY Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c08-ws-display]. *)
let r21_source_c08_ws_display =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           DISPLAY AB.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c09-ws-mixed-case-X]. *)
let r21_source_c09_ws_mixed_case_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE M = Ab.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c09-ws-mixed-case]. *)
let r21_source_c09_ws_mixed_case =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE M = aB.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c10-ws-in-thru-mid-X]. *)
let r21_source_c10_ws_in_thru_mid_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           CONTINUE.\n       Q.\n           COMPUTE M = Ab.\n       S.\n           CONTINUE.\n       END CONTRACT PROBE.\n"

(* Probe [c10-ws-in-thru-mid]. *)
let r21_source_c10_ws_in_thru_mid =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 Ab PIC 9(3) VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           CONTINUE.\n       Q.\n           COMPUTE M = AB.\n       S.\n           CONTINUE.\n       END CONTRACT PROBE.\n"

(* Probe [c11-ctr-until-caseonly-X]. *)
let r21_source_c11_ctr_until_caseonly_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c11-ctr-until-caseonly]. *)
let r21_source_c11_ctr_until_caseonly =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c12-ctr-nested-outer-dead-X]. *)
let r21_source_c12_ctr_nested_outer_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING ii FROM 1 BY 1 UNTIL ii > 1\n           PERFORM VARYING jj FROM 1 BY 1 UNTIL jj > 1\n           COMPUTE M = ii\n           END-PERFORM\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c12-ctr-nested-outer-dead]. *)
let r21_source_c12_ctr_nested_outer_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING ii FROM 1 BY 1 UNTIL ii > 1\n           PERFORM VARYING jj FROM 1 BY 1 UNTIL jj > 1\n           COMPUTE M = II\n           END-PERFORM\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c13-ctr-subscript-dead-X]. *)
let r21_source_c13_ctr_subscript_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           COMPUTE M = T(qq)\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c13-ctr-subscript-dead]. *)
let r21_source_c13_ctr_subscript_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           COMPUTE M = T(QQ)\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c14-ctr-write-in-loop-X]. *)
let r21_source_c14_ctr_write_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           MOVE 5 TO qq\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c14-ctr-write-in-loop]. *)
let r21_source_c14_ctr_write_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           MOVE 5 TO QQ\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c15-ctr-write-after-loop-dead-X]. *)
let r21_source_c15_ctr_write_after_loop_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           MOVE 5 TO qq.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c15-ctr-write-after-loop-dead]. *)
let r21_source_c15_ctr_write_after_loop_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           MOVE 5 TO QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c16-ctr-write-after-loop-live-X]. *)
let r21_source_c16_ctr_write_after_loop_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           COMPUTE qq = 5.\n           COMPUTE L = qq.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c16-ctr-write-after-loop-live]. *)
let r21_source_c16_ctr_write_after_loop_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           COMPUTE QQ = 5.\n           COMPUTE L = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c17-ctr-thru-twice-read-before-X]. *)
let r21_source_c17_ctr_thru_twice_read_before_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = qq.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c17-ctr-thru-twice-read-before]. *)
let r21_source_c17_ctr_thru_twice_read_before =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = QQ.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c18-ctr-thru-in-times-read-before-dead-X]. *)
let r21_source_c18_ctr_thru_in_times_read_before_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM 2 TIMES\n           PERFORM P THRU S\n           END-PERFORM.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE M = qq.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c18-ctr-thru-in-times-read-before-dead]. *)
let r21_source_c18_ctr_thru_in_times_read_before_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM 2 TIMES\n           PERFORM P THRU S\n           END-PERFORM.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE M = QQ.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c19-ctr-goback-returning-X]. *)
let r21_source_c19_ctr_goback_returning_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING qq.\n       END CONTRACT PROBE.\n"

(* Probe [c19-ctr-goback-returning]. *)
let r21_source_c19_ctr_goback_returning =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING QQ.\n       END CONTRACT PROBE.\n"

(* Probe [c20-ctr-from-of-next-loop-X]. *)
let r21_source_c20_ctr_from_of_next_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           PERFORM VARYING KK FROM qq BY 1 UNTIL KK > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c20-ctr-from-of-next-loop]. *)
let r21_source_c20_ctr_from_of_next_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           PERFORM VARYING KK FROM QQ BY 1 UNTIL KK > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c21-ctr-add-in-loop-dead-X]. *)
let r21_source_c21_ctr_add_in_loop_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           ADD qq TO M\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c21-ctr-add-in-loop-dead]. *)
let r21_source_c21_ctr_add_in_loop_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           ADD QQ TO M\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c22-ctr-if-false-in-loop-X]. *)
let r21_source_c22_ctr_if_false_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           IF 1 = 0\n           COMPUTE L = qq\n           END-IF\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c22-ctr-if-false-in-loop]. *)
let r21_source_c22_ctr_if_false_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           IF 1 = 0\n           COMPUTE L = QQ\n           END-IF\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c23-ctr-eval-dead-arm-in-loop-X]. *)
let r21_source_c23_ctr_eval_dead_arm_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           EVALUATE TRUE\n           WHEN 1 = 0\n           COMPUTE L = qq\n           END-EVALUATE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c23-ctr-eval-dead-arm-in-loop]. *)
let r21_source_c23_ctr_eval_dead_arm_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           EVALUATE TRUE\n           WHEN 1 = 0\n           COMPUTE L = QQ\n           END-EVALUATE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c24-ctr-times-after-loop-X]. *)
let r21_source_c24_ctr_times_after_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           PERFORM qq TIMES\n           ADD 1 TO L\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c24-ctr-times-after-loop]. *)
let r21_source_c24_ctr_times_after_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           PERFORM QQ TIMES\n           ADD 1 TO L\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c25-ctr-perform-x-zero-times-X]. *)
let r21_source_c25_ctr_perform_x_zero_times_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X 0 TIMES\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE M = qq.\n       END CONTRACT PROBE.\n"

(* Probe [c25-ctr-perform-x-zero-times]. *)
let r21_source_c25_ctr_perform_x_zero_times =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X 0 TIMES\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE M = QQ.\n       END CONTRACT PROBE.\n"

(* Probe [c26-ctr-thru-mid-dead-twice-X]. *)
let r21_source_c26_ctr_thru_mid_dead_twice_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           CONTINUE.\n       Q.\n           COMPUTE M = qq.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c26-ctr-thru-mid-dead-twice]. *)
let r21_source_c26_ctr_thru_mid_dead_twice =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           CONTINUE.\n       Q.\n           COMPUTE M = QQ.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c27-ctr-in-loop-perform-x-live-X]. *)
let r21_source_c27_ctr_in_loop_perform_x_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE L = qq.\n       END CONTRACT PROBE.\n"

(* Probe [c27-ctr-in-loop-perform-x-live]. *)
let r21_source_c27_ctr_in_loop_perform_x_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE L = QQ.\n       END CONTRACT PROBE.\n"

(* Probe [c28-ctr-para-loop-main-read-dead-X]. *)
let r21_source_c28_ctr_para_loop_main_read_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE M = qq.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c28-ctr-para-loop-main-read-dead]. *)
let r21_source_c28_ctr_para_loop_main_read_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE M = QQ.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c29-ctr-two-loops-second-caseonly-X]. *)
let r21_source_c29_ctr_two_loops_second_caseonly_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           COMPUTE M = qq\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c29-ctr-two-loops-second-caseonly]. *)
let r21_source_c29_ctr_two_loops_second_caseonly =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           COMPUTE M = qq\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c30-ctr-display-in-loop-X]. *)
let r21_source_c30_ctr_display_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           DISPLAY qq\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c30-ctr-display-in-loop]. *)
let r21_source_c30_ctr_display_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           DISPLAY QQ\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c31-impl-read-live-X]. *)
let r21_source_c31_impl_read_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 4.\n           COMPUTE L = zz.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c31-impl-read-live]. *)
let r21_source_c31_impl_read_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 4.\n           COMPUTE L = ZZ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c32-impl-read-dead-X]. *)
let r21_source_c32_impl_read_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 4.\n           COMPUTE M = zz.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c32-impl-read-dead]. *)
let r21_source_c32_impl_read_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 4.\n           COMPUTE M = ZZ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c33-impl-para-then-main-X]. *)
let r21_source_c33_impl_para_then_main_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE L = zz.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE zz = 4.\n       END CONTRACT PROBE.\n"

(* Probe [c33-impl-para-then-main]. *)
let r21_source_c33_impl_para_then_main =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE L = ZZ.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE zz = 4.\n       END CONTRACT PROBE.\n"

(* Probe [c34-impl-case-write-dead-X]. *)
let r21_source_c34_impl_case_write_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 1.\n           COMPUTE zz = 2.\n           COMPUTE L = zz.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c34-impl-case-write-dead]. *)
let r21_source_c34_impl_case_write_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 1.\n           COMPUTE ZZ = 2.\n           COMPUTE L = zz.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c35-match-live-X]. *)
let r21_source_c35_match_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE L = amt\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c35-match-live]. *)
let r21_source_c35_match_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE L = AMT\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c36-match-if-inside-X]. *)
let r21_source_c36_match_if_inside_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt)\n                 IF 1 = 0\n                   COMPUTE M = amt\n                 END-IF\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c36-match-if-inside]. *)
let r21_source_c36_match_if_inside =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt)\n                 IF 1 = 0\n                   COMPUTE M = AMT\n                 END-IF\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c37-map-value-binder-dead-X]. *)
let r21_source_c37_map_value_binder_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING KK, vv IN MP\n               MOVE vv TO WS-B\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c37-map-value-binder-dead]. *)
let r21_source_c37_map_value_binder_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING KK, vv IN MP\n               MOVE VV TO WS-B\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c38-map-key-after-loop-live-X]. *)
let r21_source_c38_map_key_after_loop_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING kk, VV IN MP\n               CONTINUE\n           END-PERFORM.\n           MOVE kk TO WS-B.\n           IF WS-B = \"ab\"\n             MOVE 1 TO L\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c38-map-key-after-loop-live]. *)
let r21_source_c38_map_key_after_loop_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING kk, VV IN MP\n               CONTINUE\n           END-PERFORM.\n           MOVE KK TO WS-B.\n           IF WS-B = \"ab\"\n             MOVE 1 TO L\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c39-linkage-matching-caseonly-X]. *)
let r21_source_c39_linkage_matching_caseonly_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c39-linkage-matching-caseonly]. *)
let r21_source_c39_linkage_matching_caseonly =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING rdm\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c40-map-key-in-loop-perform-x-X]. *)
let r21_source_c40_map_key_in_loop_perform_x_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING kk, VV IN MP\n               PERFORM X\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           MOVE kk TO WS-B.\n       END CONTRACT PROBE.\n"

(* Probe [c40-map-key-in-loop-perform-x]. *)
let r21_source_c40_map_key_in_loop_perform_x =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING kk, VV IN MP\n               PERFORM X\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           MOVE KK TO WS-B.\n       END CONTRACT PROBE.\n"

(* Probe [c41-search-varying-caseonly-X]. *)
let r21_source_c41_search_varying_caseonly_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           SEARCH T VARYING qq\n               AT END CONTINUE\n               WHEN 1 = 1 CONTINUE\n           END-SEARCH\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c41-search-varying-caseonly]. *)
let r21_source_c41_search_varying_caseonly =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           SEARCH T VARYING QQ\n               AT END CONTINUE\n               WHEN 1 = 1 CONTINUE\n           END-SEARCH\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c42-ctr-shared-callee-twice-X]. *)
let r21_source_c42_ctr_shared_callee_twice_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           PERFORM P.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X\n           END-PERFORM.\n       X.\n           COMPUTE M = qq.\n       END CONTRACT PROBE.\n"

(* Probe [c42-ctr-shared-callee-twice]. *)
let r21_source_c42_ctr_shared_callee_twice =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           PERFORM P.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X\n           END-PERFORM.\n       X.\n           COMPUTE M = QQ.\n       END CONTRACT PROBE.\n"

(* Probe [c43-dead-arm-caseonly-write-X]. *)
let r21_source_c43_dead_arm_caseonly_write_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE QQ = 1.\n           IF 1 = 0\n           COMPUTE QQ = 2\n           END-IF.\n           COMPUTE L = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c43-dead-arm-caseonly-write]. *)
let r21_source_c43_dead_arm_caseonly_write =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE QQ = 1.\n           IF 1 = 0\n           COMPUTE qq = 2\n           END-IF.\n           COMPUTE L = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c44-ws-lo-ctr-up-read-up-in-loop-X]. *)
let r21_source_c44_ws_lo_ctr_up_read_up_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 QQ PIC 9 VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           COMPUTE L = QQ\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c44-ws-lo-ctr-up-read-up-in-loop]. *)
let r21_source_c44_ws_lo_ctr_up_read_up_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 qq PIC 9 VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           COMPUTE L = QQ\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c45-ws-lo-ctr-up-read-lo-in-loop-X]. *)
let r21_source_c45_ws_lo_ctr_up_read_lo_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 qq PIC 9 VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           COMPUTE L = qq\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c45-ws-lo-ctr-up-read-lo-in-loop]. *)
let r21_source_c45_ws_lo_ctr_up_read_lo_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       01 qq PIC 9 VALUE 5.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           COMPUTE L = qq\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c46-ctr-caseonly-write-in-performed-X]. *)
let r21_source_c46_ctr_caseonly_write_in_performed_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE qq = 1.\n       END CONTRACT PROBE.\n"

(* Probe [c46-ctr-caseonly-write-in-performed]. *)
let r21_source_c46_ctr_caseonly_write_in_performed =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           PERFORM X\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE QQ = 1.\n       END CONTRACT PROBE.\n"

(* Probe [c47-two-map-loops-mixed-X]. *)
let r21_source_c47_two_map_loops_mixed_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING KK, VV IN MP\n               CONTINUE\n           END-PERFORM.\n           PERFORM VARYING KK, VV IN MP\n               CONTINUE\n           END-PERFORM.\n           MOVE KK TO WS-B.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c47-two-map-loops-mixed]. *)
let r21_source_c47_two_map_loops_mixed =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING KK, VV IN MP\n               CONTINUE\n           END-PERFORM.\n           PERFORM VARYING kk, vv IN MP\n               CONTINUE\n           END-PERFORM.\n           MOVE KK TO WS-B.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c48-impl-until-caseonly-X]. *)
let r21_source_c48_impl_until_caseonly_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 0.\n           PERFORM UNTIL zz > 0\n           ADD 1 TO L\n           COMPUTE zz = 1\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c48-impl-until-caseonly]. *)
let r21_source_c48_impl_until_caseonly =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 0.\n           PERFORM UNTIL ZZ > 0\n           ADD 1 TO L\n           COMPUTE zz = 1\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c49-match-after-live-X]. *)
let r21_source_c49_match_after_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE M = amt\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           COMPUTE L = amt.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c49-match-after-live]. *)
let r21_source_c49_match_after_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE M = amt\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           COMPUTE L = AMT.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c50-ctr-thru-read-before-live-plus-X]. *)
let r21_source_c50_ctr_thru_read_before_live_plus_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = qq + 1.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c50-ctr-thru-read-before-live-plus]. *)
let r21_source_c50_ctr_thru_read_before_live_plus =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = QQ + 1.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c51-ctr-para-loop-main-read-live-X]. *)
let r21_source_c51_ctr_para_loop_main_read_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE L = qq.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c51-ctr-para-loop-main-read-live]. *)
let r21_source_c51_ctr_para_loop_main_read_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE L = QQ.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c52-match-in-para-main-read-live-X]. *)
let r21_source_c52_match_in_para_main_read_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE L = amt.\n           GOBACK RETURNING L.\n       P.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE M = amt\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n       END CONTRACT PROBE.\n"

(* Probe [c52-match-in-para-main-read-live]. *)
let r21_source_c52_match_in_para_main_read_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           COMPUTE L = AMT.\n           GOBACK RETURNING L.\n       P.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE M = amt\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n       END CONTRACT PROBE.\n"

(* Probe [c53-ctr-unperformed-para-read-X]. *)
let r21_source_c53_ctr_unperformed_para_read_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE L = qq.\n       END CONTRACT PROBE.\n"

(* Probe [c53-ctr-unperformed-para-read]. *)
let r21_source_c53_ctr_unperformed_para_read =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       X.\n           COMPUTE L = QQ.\n       END CONTRACT PROBE.\n"

(* Probe [c54-ctr-live-if-in-loop-X]. *)
let r21_source_c54_ctr_live_if_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           IF L = 0\n           COMPUTE L = qq\n           END-IF\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c54-ctr-live-if-in-loop]. *)
let r21_source_c54_ctr_live_if_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           IF L = 0\n           COMPUTE L = QQ\n           END-IF\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c55-ctr-if-false-after-loop-X]. *)
let r21_source_c55_ctr_if_false_after_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           IF 1 = 0\n           COMPUTE L = qq\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c55-ctr-if-false-after-loop]. *)
let r21_source_c55_ctr_if_false_after_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           IF 1 = 0\n           COMPUTE L = QQ\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c56-map-if-false-in-loop-X]. *)
let r21_source_c56_map_if_false_in_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING kk, VV IN MP\n               IF 1 = 0\n                 MOVE kk TO WS-B\n               END-IF\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c56-map-if-false-in-loop]. *)
let r21_source_c56_map_if_false_in_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING kk, VV IN MP\n               IF 1 = 0\n                 MOVE KK TO WS-B\n               END-IF\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c57-live-arm-caseonly-write-X]. *)
let r21_source_c57_live_arm_caseonly_write_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE QQ = 1.\n           IF L = 0\n           COMPUTE QQ = 2\n           END-IF.\n           COMPUTE L = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c57-live-arm-caseonly-write]. *)
let r21_source_c57_live_arm_caseonly_write =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE QQ = 1.\n           IF L = 0\n           COMPUTE qq = 2\n           END-IF.\n           COMPUTE L = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c58-main-read-before-loop-live-X]. *)
let r21_source_c58_main_read_before_loop_live_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE L = qq.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c58-main-read-before-loop-live]. *)
let r21_source_c58_main_read_before_loop_live =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE L = QQ.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c59-main-read-before-loop-dead-X]. *)
let r21_source_c59_main_read_before_loop_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE M = qq.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c59-main-read-before-loop-dead]. *)
let r21_source_c59_main_read_before_loop_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE M = QQ.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c60-impl-if-false-read-X]. *)
let r21_source_c60_impl_if_false_read_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 4.\n           IF 1 = 0\n           COMPUTE L = zz\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c60-impl-if-false-read]. *)
let r21_source_c60_impl_if_false_read =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE zz = 4.\n           IF 1 = 0\n           COMPUTE L = ZZ\n           END-IF.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [c61-ctr-para-loop-main-write-X]. *)
let r21_source_c61_ctr_para_loop_main_write_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           MOVE 3 TO qq.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c61-ctr-para-loop-main-write]. *)
let r21_source_c61_ctr_para_loop_main_write =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           MOVE 3 TO QQ.\n           GOBACK RETURNING L.\n       P.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c62-ctr-para-twice-read-in-para-before-loop-X]. *)
let r21_source_c62_ctr_para_twice_read_in_para_before_loop_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           PERFORM P.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = qq.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [c62-ctr-para-twice-read-in-para-before-loop]. *)
let r21_source_c62_ctr_para_twice_read_in_para_before_loop =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P.\n           PERFORM P.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = QQ.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [x09-thru-M-chain-direct]. *)
let r21_source_x09_thru_M_chain_direct =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE M = QQ.\n           COMPUTE L = M.\n       S.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [x10-thru-M-evaluate-deadarm]. *)
let r21_source_x10_thru_M_evaluate_deadarm =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE M = QQ.\n           EVALUATE TRUE\n           WHEN 1 = 0\n           COMPUTE L = M\n           END-EVALUATE.\n       S.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [x11-thru-M-runtime-if]. *)
let r21_source_x11_thru_M_runtime_if =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE M = QQ.\n           IF L > 5\n           COMPUTE L = M\n           END-IF.\n       S.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [x12-thru-L-reread]. *)
let r21_source_x12_thru_L_reread =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = QQ.\n           COMPUTE L = L + 1.\n       S.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [x13-thru-M-perform-X]. *)
let r21_source_x13_thru_M_perform_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE M = QQ.\n           PERFORM X.\n       S.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n       X.\n           COMPUTE L = M.\n       END CONTRACT PROBE.\n"

(* Probe [y01-thru-before-lo-counter]. *)
let r21_source_y01_thru_before_lo_counter =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = QQ.\n       S.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [y01-thru-before-lo-counter-X]. *)
let r21_source_y01_thru_before_lo_counter_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM P THRU S.\n           GOBACK RETURNING L.\n       P.\n           COMPUTE L = QQ.\n       S.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n       END CONTRACT PROBE.\n"

(* Probe [y03-main-after-loop-M]. *)
let r21_source_y03_main_after_loop_M =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n           CONTINUE\n           END-PERFORM.\n           COMPUTE M = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [y03-main-after-loop-M-X]. *)
let r21_source_y03_main_after_loop_M_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n           COMPUTE M = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [y15-rev-after-loop-M]. *)
let r21_source_y15_rev_after_loop_M =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n           COMPUTE M = qq.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [y15-rev-after-loop-M-X]. *)
let r21_source_y15_rev_after_loop_M_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n           CONTINUE\n           END-PERFORM.\n           COMPUTE M = QQ.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [y22-matching-in-dead]. *)
let r21_source_y22_matching_in_dead =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (amt) COMPUTE M = AMT\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [y22-matching-in-dead-X]. *)
let r21_source_y22_matching_in_dead_X =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 M PIC 9(3) VALUE 0.\n       01 WS-B PIC X(4).\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 MP MAP-OF BYTESTRING TO BYTESTRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           EVALUATE MATCHING RDM\n               WHEN CONSTR 0 (AMT) COMPUTE M = AMT\n               WHEN OTHER CONTINUE\n           END-EVALUATE.\n           GOBACK RETURNING L.\n       END CONTRACT PROBE.\n"

(* Probe [q1-loop-then-stmt-move]. *)
let r21_source_q1_loop_then_stmt_move =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 N PIC 9 VALUE 2.\n       01 I PIC 9 VALUE 0.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE QQ = 0.\n           PERFORM P.\n           PERFORM P.\n           MOVE 9 TO qq.\n           GOBACK RETURNING L.\n       P.\n           PERFORM 2 TIMES\n           IF 1 = 2 COMPUTE QQ = 1 END-IF\n           END-PERFORM\n           COMPUTE L = L + 1.\n       END CONTRACT PROBE.\n"

(* Probe [q1-loop-then-stmt-move-readlo]. *)
let r21_source_q1_loop_then_stmt_move_readlo =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. PROBE.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 N PIC 9 VALUE 2.\n       01 I PIC 9 VALUE 0.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           COMPUTE QQ = 0.\n           PERFORM P.\n           PERFORM P.\n           MOVE 9 TO qq.\n           COMPUTE L = qq.\n           GOBACK RETURNING L.\n       P.\n           PERFORM 2 TIMES\n           IF 1 = 2 COMPUTE QQ = 1 END-IF\n           END-PERFORM\n           COMPUTE L = L + 1.\n       END CONTRACT PROBE.\n"

let r21_cells =
  [
    ("R21-c01-ws-read-live-X", "REG-C84-R21-c01-ws-read-live-X", r21_source_c01_ws_read_live_X,
     CompiledValue "(program 1.1.0 (con integer 5))",
     CompiledValue "(program 1.1.0 (con integer 5))");
    ("R21-c01-ws-read-live", "REG-C84-R21-c01-ws-read-live", r21_source_c01_ws_read_live,
     Refused "REG-C84-R21-c01-ws-read-live.cabol:14:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c01-ws-read-live.cabol:14:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c02-ws-read-dead-X", "REG-C84-R21-c02-ws-read-dead-X", r21_source_c02_ws_read_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c02-ws-read-dead", "REG-C84-R21-c02-ws-read-dead", r21_source_c02_ws_read_dead,
     Refused "REG-C84-R21-c02-ws-read-dead.cabol:14:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c02-ws-read-dead.cabol:14:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c03-ws-write-live-X", "REG-C84-R21-c03-ws-write-live-X", r21_source_c03_ws_write_live_X,
     CompiledValue "(program 1.1.0 (con integer 3))",
     CompiledValue "(program 1.1.0 (con integer 3))");
    ("R21-c03-ws-write-live", "REG-C84-R21-c03-ws-write-live", r21_source_c03_ws_write_live,
     Refused "REG-C84-R21-c03-ws-write-live.cabol:14:22: error: [CBL-84] ab is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c03-ws-write-live.cabol:14:22: error: [CBL-84] ab is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c04-ws-write-dead-X", "REG-C84-R21-c04-ws-write-dead-X", r21_source_c04_ws_write_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c04-ws-write-dead", "REG-C84-R21-c04-ws-write-dead", r21_source_c04_ws_write_dead,
     Refused "REG-C84-R21-c04-ws-write-dead.cabol:14:22: error: [CBL-84] ab is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c04-ws-write-dead.cabol:14:22: error: [CBL-84] ab is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c05-ws-if-false-arm-X", "REG-C84-R21-c05-ws-if-false-arm-X", r21_source_c05_ws_if_false_arm_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c05-ws-if-false-arm", "REG-C84-R21-c05-ws-if-false-arm", r21_source_c05_ws_if_false_arm,
     Refused "REG-C84-R21-c05-ws-if-false-arm.cabol:15:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c05-ws-if-false-arm.cabol:15:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c06-ws-eval-dead-arm-X", "REG-C84-R21-c06-ws-eval-dead-arm-X", r21_source_c06_ws_eval_dead_arm_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c06-ws-eval-dead-arm", "REG-C84-R21-c06-ws-eval-dead-arm", r21_source_c06_ws_eval_dead_arm,
     Refused "REG-C84-R21-c06-ws-eval-dead-arm.cabol:16:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c06-ws-eval-dead-arm.cabol:16:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c07-ws-unperformed-para-X", "REG-C84-R21-c07-ws-unperformed-para-X", r21_source_c07_ws_unperformed_para_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c07-ws-unperformed-para", "REG-C84-R21-c07-ws-unperformed-para", r21_source_c07_ws_unperformed_para,
     Refused "REG-C84-R21-c07-ws-unperformed-para.cabol:16:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c07-ws-unperformed-para.cabol:16:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c08-ws-display-X", "REG-C84-R21-c08-ws-display-X", r21_source_c08_ws_display_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c08-ws-display", "REG-C84-R21-c08-ws-display", r21_source_c08_ws_display,
     Refused "REG-C84-R21-c08-ws-display.cabol:14:20: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c08-ws-display.cabol:14:20: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c09-ws-mixed-case-X", "REG-C84-R21-c09-ws-mixed-case-X", r21_source_c09_ws_mixed_case_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c09-ws-mixed-case", "REG-C84-R21-c09-ws-mixed-case", r21_source_c09_ws_mixed_case,
     Refused "REG-C84-R21-c09-ws-mixed-case.cabol:14:24: error: [CBL-84] aB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c09-ws-mixed-case.cabol:14:24: error: [CBL-84] aB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c10-ws-in-thru-mid-X", "REG-C84-R21-c10-ws-in-thru-mid-X", r21_source_c10_ws_in_thru_mid_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c10-ws-in-thru-mid", "REG-C84-R21-c10-ws-in-thru-mid", r21_source_c10_ws_in_thru_mid,
     Refused "REG-C84-R21-c10-ws-in-thru-mid.cabol:19:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c10-ws-in-thru-mid.cabol:19:24: error: [CBL-84] AB is not declared; did you mean Ab (declared at 11:11)? Names are case-sensitive.");
    ("R21-c11-ctr-until-caseonly-X", "REG-C84-R21-c11-ctr-until-caseonly-X", r21_source_c11_ctr_until_caseonly_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c11-ctr-until-caseonly", "REG-C84-R21-c11-ctr-until-caseonly", r21_source_c11_ctr_until_caseonly,
     Refused "REG-C84-R21-c11-ctr-until-caseonly.cabol:13:49: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c11-ctr-until-caseonly.cabol:13:49: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c12-ctr-nested-outer-dead-X", "REG-C84-R21-c12-ctr-nested-outer-dead-X", r21_source_c12_ctr_nested_outer_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c12-ctr-nested-outer-dead", "REG-C84-R21-c12-ctr-nested-outer-dead", r21_source_c12_ctr_nested_outer_dead,
     Refused "REG-C84-R21-c12-ctr-nested-outer-dead.cabol:15:24: error: [CBL-84] II is not declared; did you mean ii (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c12-ctr-nested-outer-dead.cabol:15:24: error: [CBL-84] II is not declared; did you mean ii (declared at 13:28)? Names are case-sensitive.");
    ("R21-c13-ctr-subscript-dead-X", "REG-C84-R21-c13-ctr-subscript-dead-X", r21_source_c13_ctr_subscript_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c13-ctr-subscript-dead", "REG-C84-R21-c13-ctr-subscript-dead", r21_source_c13_ctr_subscript_dead,
     Refused "REG-C84-R21-c13-ctr-subscript-dead.cabol:14:26: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c13-ctr-subscript-dead.cabol:14:26: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c14-ctr-write-in-loop-X", "REG-C84-R21-c14-ctr-write-in-loop-X", r21_source_c14_ctr_write_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c14-ctr-write-in-loop", "REG-C84-R21-c14-ctr-write-in-loop", r21_source_c14_ctr_write_in_loop,
     Refused "REG-C84-R21-c14-ctr-write-in-loop.cabol:14:22: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c14-ctr-write-in-loop.cabol:14:22: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c15-ctr-write-after-loop-dead-X", "REG-C84-R21-c15-ctr-write-after-loop-dead-X", r21_source_c15_ctr_write_after_loop_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c15-ctr-write-after-loop-dead", "REG-C84-R21-c15-ctr-write-after-loop-dead", r21_source_c15_ctr_write_after_loop_dead,
     Refused "REG-C84-R21-c15-ctr-write-after-loop-dead.cabol:16:22: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c15-ctr-write-after-loop-dead.cabol:16:22: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c16-ctr-write-after-loop-live-X", "REG-C84-R21-c16-ctr-write-after-loop-live-X", r21_source_c16_ctr_write_after_loop_live_X,
     CompiledValue "(program 1.1.0 (con integer 5))",
     CompiledValue "(program 1.1.0 (con integer 5))");
    ("R21-c16-ctr-write-after-loop-live", "REG-C84-R21-c16-ctr-write-after-loop-live", r21_source_c16_ctr_write_after_loop_live,
     Refused "REG-C84-R21-c16-ctr-write-after-loop-live.cabol:16:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c16-ctr-write-after-loop-live.cabol:16:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-c17-ctr-thru-twice-read-before-X", "REG-C84-R21-c17-ctr-thru-twice-read-before-X", r21_source_c17_ctr_thru_twice_read_before_X,
     Refused "REG-C84-R21-c17-ctr-thru-twice-read-before-X.cabol:17:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c17-ctr-thru-twice-read-before-X.cabol:17:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c17-ctr-thru-twice-read-before", "REG-C84-R21-c17-ctr-thru-twice-read-before", r21_source_c17_ctr_thru_twice_read_before,
     Refused "REG-C84-R21-c17-ctr-thru-twice-read-before.cabol:17:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 19:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c17-ctr-thru-twice-read-before.cabol:17:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 19:28)? Names are case-sensitive.");
    ("R21-c18-ctr-thru-in-times-read-before-dead-X", "REG-C84-R21-c18-ctr-thru-in-times-read-before-dead-X", r21_source_c18_ctr_thru_in_times_read_before_dead_X,
     Refused "REG-C84-R21-c18-ctr-thru-in-times-read-before-dead-X.cabol:18:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c18-ctr-thru-in-times-read-before-dead-X.cabol:18:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c18-ctr-thru-in-times-read-before-dead", "REG-C84-R21-c18-ctr-thru-in-times-read-before-dead", r21_source_c18_ctr_thru_in_times_read_before_dead,
     Refused "REG-C84-R21-c18-ctr-thru-in-times-read-before-dead.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 20:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c18-ctr-thru-in-times-read-before-dead.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 20:28)? Names are case-sensitive.");
    ("R21-c19-ctr-goback-returning-X", "REG-C84-R21-c19-ctr-goback-returning-X", r21_source_c19_ctr_goback_returning_X,
     CompiledValue "(program 1.1.0 (con integer 2))",
     CompiledValue "(program 1.1.0 (con integer 2))");
    ("R21-c19-ctr-goback-returning", "REG-C84-R21-c19-ctr-goback-returning", r21_source_c19_ctr_goback_returning,
     Refused "REG-C84-R21-c19-ctr-goback-returning.cabol:16:29: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c19-ctr-goback-returning.cabol:16:29: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c20-ctr-from-of-next-loop-X", "REG-C84-R21-c20-ctr-from-of-next-loop-X", r21_source_c20_ctr_from_of_next_loop_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c20-ctr-from-of-next-loop", "REG-C84-R21-c20-ctr-from-of-next-loop", r21_source_c20_ctr_from_of_next_loop,
     Refused "REG-C84-R21-c20-ctr-from-of-next-loop.cabol:16:36: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c20-ctr-from-of-next-loop.cabol:16:36: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c21-ctr-add-in-loop-dead-X", "REG-C84-R21-c21-ctr-add-in-loop-dead-X", r21_source_c21_ctr_add_in_loop_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c21-ctr-add-in-loop-dead", "REG-C84-R21-c21-ctr-add-in-loop-dead", r21_source_c21_ctr_add_in_loop_dead,
     Refused "REG-C84-R21-c21-ctr-add-in-loop-dead.cabol:14:16: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c21-ctr-add-in-loop-dead.cabol:14:16: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c22-ctr-if-false-in-loop-X", "REG-C84-R21-c22-ctr-if-false-in-loop-X", r21_source_c22_ctr_if_false_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c22-ctr-if-false-in-loop", "REG-C84-R21-c22-ctr-if-false-in-loop", r21_source_c22_ctr_if_false_in_loop,
     Refused "REG-C84-R21-c22-ctr-if-false-in-loop.cabol:15:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c22-ctr-if-false-in-loop.cabol:15:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c23-ctr-eval-dead-arm-in-loop-X", "REG-C84-R21-c23-ctr-eval-dead-arm-in-loop-X", r21_source_c23_ctr_eval_dead_arm_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c23-ctr-eval-dead-arm-in-loop", "REG-C84-R21-c23-ctr-eval-dead-arm-in-loop", r21_source_c23_ctr_eval_dead_arm_in_loop,
     Refused "REG-C84-R21-c23-ctr-eval-dead-arm-in-loop.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c23-ctr-eval-dead-arm-in-loop.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c24-ctr-times-after-loop-X", "REG-C84-R21-c24-ctr-times-after-loop-X", r21_source_c24_ctr_times_after_loop_X,
     CompiledValue "(program 1.1.0 (con integer 2))",
     CompiledValue "(program 1.1.0 (con integer 2))");
    ("R21-c24-ctr-times-after-loop", "REG-C84-R21-c24-ctr-times-after-loop", r21_source_c24_ctr_times_after_loop,
     Refused "REG-C84-R21-c24-ctr-times-after-loop.cabol:16:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c24-ctr-times-after-loop.cabol:16:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c25-ctr-perform-x-zero-times-X", "REG-C84-R21-c25-ctr-perform-x-zero-times-X", r21_source_c25_ctr_perform_x_zero_times_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c25-ctr-perform-x-zero-times", "REG-C84-R21-c25-ctr-perform-x-zero-times", r21_source_c25_ctr_perform_x_zero_times,
     Refused "REG-C84-R21-c25-ctr-perform-x-zero-times.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c25-ctr-perform-x-zero-times.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c26-ctr-thru-mid-dead-twice-X", "REG-C84-R21-c26-ctr-thru-mid-dead-twice-X", r21_source_c26_ctr_thru_mid_dead_twice_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     Refused "REG-C84-R21-c26-ctr-thru-mid-dead-twice-X.cabol:19:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c26-ctr-thru-mid-dead-twice", "REG-C84-R21-c26-ctr-thru-mid-dead-twice", r21_source_c26_ctr_thru_mid_dead_twice,
     Refused "REG-C84-R21-c26-ctr-thru-mid-dead-twice.cabol:19:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 21:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c26-ctr-thru-mid-dead-twice.cabol:19:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 21:28)? Names are case-sensitive.");
    ("R21-c27-ctr-in-loop-perform-x-live-X", "REG-C84-R21-c27-ctr-in-loop-perform-x-live-X", r21_source_c27_ctr_in_loop_perform_x_live_X,
     CompiledValue "(program 1.1.0 (con integer 1))",
     CompiledValue "(program 1.1.0 (con integer 1))");
    ("R21-c27-ctr-in-loop-perform-x-live", "REG-C84-R21-c27-ctr-in-loop-perform-x-live", r21_source_c27_ctr_in_loop_perform_x_live,
     Refused "REG-C84-R21-c27-ctr-in-loop-perform-x-live.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c27-ctr-in-loop-perform-x-live.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c28-ctr-para-loop-main-read-dead-X", "REG-C84-R21-c28-ctr-para-loop-main-read-dead-X", r21_source_c28_ctr_para_loop_main_read_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c28-ctr-para-loop-main-read-dead", "REG-C84-R21-c28-ctr-para-loop-main-read-dead", r21_source_c28_ctr_para_loop_main_read_dead,
     Refused "REG-C84-R21-c28-ctr-para-loop-main-read-dead.cabol:14:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c28-ctr-para-loop-main-read-dead.cabol:14:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.");
    ("R21-c29-ctr-two-loops-second-caseonly-X", "REG-C84-R21-c29-ctr-two-loops-second-caseonly-X", r21_source_c29_ctr_two_loops_second_caseonly_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c29-ctr-two-loops-second-caseonly", "REG-C84-R21-c29-ctr-two-loops-second-caseonly", r21_source_c29_ctr_two_loops_second_caseonly,
     Refused "REG-C84-R21-c29-ctr-two-loops-second-caseonly.cabol:17:24: error: [CBL-84] qq is not declared; did you mean QQ (declared at 16:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c29-ctr-two-loops-second-caseonly.cabol:17:24: error: [CBL-84] qq is not declared; did you mean QQ (declared at 16:28)? Names are case-sensitive.");
    ("R21-c30-ctr-display-in-loop-X", "REG-C84-R21-c30-ctr-display-in-loop-X", r21_source_c30_ctr_display_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c30-ctr-display-in-loop", "REG-C84-R21-c30-ctr-display-in-loop", r21_source_c30_ctr_display_in_loop,
     Refused "REG-C84-R21-c30-ctr-display-in-loop.cabol:14:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c30-ctr-display-in-loop.cabol:14:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c31-impl-read-live-X", "REG-C84-R21-c31-impl-read-live-X", r21_source_c31_impl_read_live_X,
     CompiledValue "(program 1.1.0 (con integer 4))",
     CompiledValue "(program 1.1.0 (con integer 4))");
    ("R21-c31-impl-read-live", "REG-C84-R21-c31-impl-read-live", r21_source_c31_impl_read_live,
     Refused "REG-C84-R21-c31-impl-read-live.cabol:14:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c31-impl-read-live.cabol:14:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.");
    ("R21-c32-impl-read-dead-X", "REG-C84-R21-c32-impl-read-dead-X", r21_source_c32_impl_read_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c32-impl-read-dead", "REG-C84-R21-c32-impl-read-dead", r21_source_c32_impl_read_dead,
     Refused "REG-C84-R21-c32-impl-read-dead.cabol:14:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c32-impl-read-dead.cabol:14:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.");
    ("R21-c33-impl-para-then-main-X", "REG-C84-R21-c33-impl-para-then-main-X", r21_source_c33_impl_para_then_main_X,
     CompiledValue "(program 1.1.0 (con integer 4))",
     CompiledValue "(program 1.1.0 (con integer 4))");
    ("R21-c33-impl-para-then-main", "REG-C84-R21-c33-impl-para-then-main", r21_source_c33_impl_para_then_main,
     Refused "REG-C84-R21-c33-impl-para-then-main.cabol:14:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 17:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c33-impl-para-then-main.cabol:14:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 17:20)? Names are case-sensitive.");
    ("R21-c34-impl-case-write-dead-X", "REG-C84-R21-c34-impl-case-write-dead-X", r21_source_c34_impl_case_write_dead_X,
     CompiledValue "(program 1.1.0 (con integer 2))",
     CompiledValue "(program 1.1.0 (con integer 2))");
    ("R21-c34-impl-case-write-dead", "REG-C84-R21-c34-impl-case-write-dead", r21_source_c34_impl_case_write_dead,
     Refused "REG-C84-R21-c34-impl-case-write-dead.cabol:14:20: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c34-impl-case-write-dead.cabol:14:20: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.");
    ("R21-c35-match-live-X", "REG-C84-R21-c35-match-live-X", r21_source_c35_match_live_X,
     CompiledNone,
     CompiledNone);
    ("R21-c35-match-live", "REG-C84-R21-c35-match-live", r21_source_c35_match_live,
     Refused "REG-C84-R21-c35-match-live.cabol:24:48: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.",
     Refused "REG-C84-R21-c35-match-live.cabol:24:48: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.");
    ("R21-c36-match-if-inside-X", "REG-C84-R21-c36-match-if-inside-X", r21_source_c36_match_if_inside_X,
     CompiledNone,
     CompiledNone);
    ("R21-c36-match-if-inside", "REG-C84-R21-c36-match-if-inside", r21_source_c36_match_if_inside,
     Refused "REG-C84-R21-c36-match-if-inside.cabol:26:32: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.",
     Refused "REG-C84-R21-c36-match-if-inside.cabol:26:32: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.");
    ("R21-c37-map-value-binder-dead-X", "REG-C84-R21-c37-map-value-binder-dead-X", r21_source_c37_map_value_binder_dead_X,
     CompiledNone,
     CompiledNone);
    ("R21-c37-map-value-binder-dead", "REG-C84-R21-c37-map-value-binder-dead", r21_source_c37_map_value_binder_dead,
     Refused "REG-C84-R21-c37-map-value-binder-dead.cabol:24:21: error: [CBL-84] VV is not declared; did you mean vv (declared at 23:32)? Names are case-sensitive.",
     Refused "REG-C84-R21-c37-map-value-binder-dead.cabol:24:21: error: [CBL-84] VV is not declared; did you mean vv (declared at 23:32)? Names are case-sensitive.");
    ("R21-c38-map-key-after-loop-live-X", "REG-C84-R21-c38-map-key-after-loop-live-X", r21_source_c38_map_key_after_loop_live_X,
     Refused "REG-C84-R21-c38-map-key-after-loop-live-X.cabol:26:17: error: [BE-CPS-WF] kk is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c38-map-key-after-loop-live-X.cabol:26:17: error: [BE-CPS-WF] kk is read where no declaration or loop counter reaches it");
    ("R21-c38-map-key-after-loop-live", "REG-C84-R21-c38-map-key-after-loop-live", r21_source_c38_map_key_after_loop_live,
     Refused "REG-C84-R21-c38-map-key-after-loop-live.cabol:26:17: error: [CBL-84] KK is not declared; did you mean kk (declared at 23:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c38-map-key-after-loop-live.cabol:26:17: error: [CBL-84] KK is not declared; did you mean kk (declared at 23:28)? Names are case-sensitive.");
    ("R21-c39-linkage-matching-caseonly-X", "REG-C84-R21-c39-linkage-matching-caseonly-X", r21_source_c39_linkage_matching_caseonly_X,
     CompiledNone,
     CompiledNone);
    ("R21-c39-linkage-matching-caseonly", "REG-C84-R21-c39-linkage-matching-caseonly", r21_source_c39_linkage_matching_caseonly,
     Refused "REG-C84-R21-c39-linkage-matching-caseonly.cabol:23:30: error: [CBL-84] rdm is not declared; did you mean RDM (declared at 16:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c39-linkage-matching-caseonly.cabol:23:30: error: [CBL-84] rdm is not declared; did you mean RDM (declared at 16:11)? Names are case-sensitive.");
    ("R21-c40-map-key-in-loop-perform-x-X", "REG-C84-R21-c40-map-key-in-loop-perform-x-X", r21_source_c40_map_key_in_loop_perform_x_X,
     CompiledNone,
     CompiledNone);
    ("R21-c40-map-key-in-loop-perform-x", "REG-C84-R21-c40-map-key-in-loop-perform-x", r21_source_c40_map_key_in_loop_perform_x,
     Refused "REG-C84-R21-c40-map-key-in-loop-perform-x.cabol:28:17: error: [CBL-84] KK is not declared; did you mean kk (declared at 23:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c40-map-key-in-loop-perform-x.cabol:28:17: error: [CBL-84] KK is not declared; did you mean kk (declared at 23:28)? Names are case-sensitive.");
    ("R21-c41-search-varying-caseonly-X", "REG-C84-R21-c41-search-varying-caseonly-X", r21_source_c41_search_varying_caseonly_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c41-search-varying-caseonly", "REG-C84-R21-c41-search-varying-caseonly", r21_source_c41_search_varying_caseonly,
     Refused "REG-C84-R21-c41-search-varying-caseonly.cabol:14:29: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c41-search-varying-caseonly.cabol:14:29: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c42-ctr-shared-callee-twice-X", "REG-C84-R21-c42-ctr-shared-callee-twice-X", r21_source_c42_ctr_shared_callee_twice_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     Refused "REG-C84-R21-c42-ctr-shared-callee-twice-X.cabol:17:49: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c42-ctr-shared-callee-twice", "REG-C84-R21-c42-ctr-shared-callee-twice", r21_source_c42_ctr_shared_callee_twice,
     Refused "REG-C84-R21-c42-ctr-shared-callee-twice.cabol:21:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.",
     Refused "cannot lower PERFORM of P: it may halt and the caller continues; please restructure");
    ("R21-c43-dead-arm-caseonly-write-X", "REG-C84-R21-c43-dead-arm-caseonly-write-X", r21_source_c43_dead_arm_caseonly_write_X,
     CompiledValue "(program 1.1.0 (con integer 1))",
     CompiledValue "(program 1.1.0 (con integer 1))");
    ("R21-c43-dead-arm-caseonly-write", "REG-C84-R21-c43-dead-arm-caseonly-write", r21_source_c43_dead_arm_caseonly_write,
     Refused "REG-C84-R21-c43-dead-arm-caseonly-write.cabol:15:20: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c43-dead-arm-caseonly-write.cabol:15:20: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.");
    ("R21-c44-ws-lo-ctr-up-read-up-in-loop-X", "REG-C84-R21-c44-ws-lo-ctr-up-read-up-in-loop-X", r21_source_c44_ws_lo_ctr_up_read_up_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 1))",
     CompiledValue "(program 1.1.0 (con integer 1))");
    ("R21-c44-ws-lo-ctr-up-read-up-in-loop", "REG-C84-R21-c44-ws-lo-ctr-up-read-up-in-loop", r21_source_c44_ws_lo_ctr_up_read_up_in_loop,
     Refused "REG-C84-R21-c44-ws-lo-ctr-up-read-up-in-loop.cabol:14:28: error: [CBL-84] QQ is not declared; did you mean qq (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c44-ws-lo-ctr-up-read-up-in-loop.cabol:14:28: error: [CBL-84] QQ is not declared; did you mean qq (declared at 11:11)? Names are case-sensitive.");
    ("R21-c45-ws-lo-ctr-up-read-lo-in-loop-X", "REG-C84-R21-c45-ws-lo-ctr-up-read-lo-in-loop-X", r21_source_c45_ws_lo_ctr_up_read_lo_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 1))",
     CompiledValue "(program 1.1.0 (con integer 1))");
    ("R21-c45-ws-lo-ctr-up-read-lo-in-loop", "REG-C84-R21-c45-ws-lo-ctr-up-read-lo-in-loop", r21_source_c45_ws_lo_ctr_up_read_lo_in_loop,
     Refused "REG-C84-R21-c45-ws-lo-ctr-up-read-lo-in-loop.cabol:14:28: error: [CBL-84] QQ is not declared; did you mean qq (declared at 11:11)? Names are case-sensitive.",
     Refused "REG-C84-R21-c45-ws-lo-ctr-up-read-lo-in-loop.cabol:14:28: error: [CBL-84] QQ is not declared; did you mean qq (declared at 11:11)? Names are case-sensitive.");
    ("R21-c46-ctr-caseonly-write-in-performed-X", "REG-C84-R21-c46-ctr-caseonly-write-in-performed-X", r21_source_c46_ctr_caseonly_write_in_performed_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c46-ctr-caseonly-write-in-performed", "REG-C84-R21-c46-ctr-caseonly-write-in-performed", r21_source_c46_ctr_caseonly_write_in_performed,
     Refused "REG-C84-R21-c46-ctr-caseonly-write-in-performed.cabol:18:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c46-ctr-caseonly-write-in-performed.cabol:18:20: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c47-two-map-loops-mixed-X", "REG-C84-R21-c47-two-map-loops-mixed-X", r21_source_c47_two_map_loops_mixed_X,
     CompiledNone,
     CompiledNone);
    ("R21-c47-two-map-loops-mixed", "REG-C84-R21-c47-two-map-loops-mixed", r21_source_c47_two_map_loops_mixed,
     Refused "REG-C84-R21-c47-two-map-loops-mixed.cabol:29:17: error: [CBL-84] KK is not declared; did you mean kk (declared at 26:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c47-two-map-loops-mixed.cabol:29:17: error: [CBL-84] KK is not declared; did you mean kk (declared at 26:28)? Names are case-sensitive.");
    ("R21-c48-impl-until-caseonly-X", "REG-C84-R21-c48-impl-until-caseonly-X", r21_source_c48_impl_until_caseonly_X,
     CompiledValue "(program 1.1.0 (con integer 1))",
     CompiledValue "(program 1.1.0 (con integer 1))");
    ("R21-c48-impl-until-caseonly", "REG-C84-R21-c48-impl-until-caseonly", r21_source_c48_impl_until_caseonly,
     Refused "REG-C84-R21-c48-impl-until-caseonly.cabol:14:26: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 16:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c48-impl-until-caseonly.cabol:14:26: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 16:20)? Names are case-sensitive.");
    ("R21-c49-match-after-live-X", "REG-C84-R21-c49-match-after-live-X", r21_source_c49_match_after_live_X,
     Refused "REG-C84-R21-c49-match-after-live-X.cabol:27:24: error: [BE-CPS-WF] amt is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c49-match-after-live-X.cabol:27:24: error: [BE-CPS-WF] amt is read where no declaration or loop counter reaches it");
    ("R21-c49-match-after-live", "REG-C84-R21-c49-match-after-live", r21_source_c49_match_after_live,
     Refused "REG-C84-R21-c49-match-after-live.cabol:27:24: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.",
     Refused "REG-C84-R21-c49-match-after-live.cabol:27:24: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.");
    ("R21-c50-ctr-thru-read-before-live-plus-X", "REG-C84-R21-c50-ctr-thru-read-before-live-plus-X", r21_source_c50_ctr_thru_read_before_live_plus_X,
     Refused "REG-C84-R21-c50-ctr-thru-read-before-live-plus-X.cabol:16:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c50-ctr-thru-read-before-live-plus-X.cabol:16:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c50-ctr-thru-read-before-live-plus", "REG-C84-R21-c50-ctr-thru-read-before-live-plus", r21_source_c50_ctr_thru_read_before_live_plus,
     Refused "REG-C84-R21-c50-ctr-thru-read-before-live-plus.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 18:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c50-ctr-thru-read-before-live-plus.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 18:28)? Names are case-sensitive.");
    ("R21-c51-ctr-para-loop-main-read-live-X", "REG-C84-R21-c51-ctr-para-loop-main-read-live-X", r21_source_c51_ctr_para_loop_main_read_live_X,
     Refused "REG-C84-R21-c51-ctr-para-loop-main-read-live-X.cabol:14:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c51-ctr-para-loop-main-read-live-X.cabol:14:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c51-ctr-para-loop-main-read-live", "REG-C84-R21-c51-ctr-para-loop-main-read-live", r21_source_c51_ctr_para_loop_main_read_live,
     Refused "REG-C84-R21-c51-ctr-para-loop-main-read-live.cabol:14:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c51-ctr-para-loop-main-read-live.cabol:14:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.");
    ("R21-c52-match-in-para-main-read-live-X", "REG-C84-R21-c52-match-in-para-main-read-live-X", r21_source_c52_match_in_para_main_read_live_X,
     Refused "REG-C84-R21-c52-match-in-para-main-read-live-X.cabol:24:24: error: [BE-CPS-WF] amt is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c52-match-in-para-main-read-live-X.cabol:24:24: error: [BE-CPS-WF] amt is read where no declaration or loop counter reaches it");
    ("R21-c52-match-in-para-main-read-live", "REG-C84-R21-c52-match-in-para-main-read-live", r21_source_c52_match_in_para_main_read_live,
     Refused "REG-C84-R21-c52-match-in-para-main-read-live.cabol:24:24: error: [CBL-84] AMT is not declared; did you mean amt (declared at 27:12)? Names are case-sensitive.",
     Refused "REG-C84-R21-c52-match-in-para-main-read-live.cabol:24:24: error: [CBL-84] AMT is not declared; did you mean amt (declared at 27:12)? Names are case-sensitive.");
    ("R21-c53-ctr-unperformed-para-read-X", "REG-C84-R21-c53-ctr-unperformed-para-read-X", r21_source_c53_ctr_unperformed_para_read_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c53-ctr-unperformed-para-read", "REG-C84-R21-c53-ctr-unperformed-para-read", r21_source_c53_ctr_unperformed_para_read,
     Refused "REG-C84-R21-c53-ctr-unperformed-para-read.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c53-ctr-unperformed-para-read.cabol:18:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c54-ctr-live-if-in-loop-X", "REG-C84-R21-c54-ctr-live-if-in-loop-X", r21_source_c54_ctr_live_if_in_loop_X,
     CompiledValue "(program 1.1.0 (con integer 1))",
     CompiledValue "(program 1.1.0 (con integer 1))");
    ("R21-c54-ctr-live-if-in-loop", "REG-C84-R21-c54-ctr-live-if-in-loop", r21_source_c54_ctr_live_if_in_loop,
     Refused "REG-C84-R21-c54-ctr-live-if-in-loop.cabol:15:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c54-ctr-live-if-in-loop.cabol:15:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c55-ctr-if-false-after-loop-X", "REG-C84-R21-c55-ctr-if-false-after-loop-X", r21_source_c55_ctr_if_false_after_loop_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c55-ctr-if-false-after-loop", "REG-C84-R21-c55-ctr-if-false-after-loop", r21_source_c55_ctr_if_false_after_loop,
     Refused "REG-C84-R21-c55-ctr-if-false-after-loop.cabol:17:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c55-ctr-if-false-after-loop.cabol:17:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-c56-map-if-false-in-loop-X", "REG-C84-R21-c56-map-if-false-in-loop-X", r21_source_c56_map_if_false_in_loop_X,
     CompiledNone,
     CompiledNone);
    ("R21-c56-map-if-false-in-loop", "REG-C84-R21-c56-map-if-false-in-loop", r21_source_c56_map_if_false_in_loop,
     Refused "REG-C84-R21-c56-map-if-false-in-loop.cabol:25:23: error: [CBL-84] KK is not declared; did you mean kk (declared at 23:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c56-map-if-false-in-loop.cabol:25:23: error: [CBL-84] KK is not declared; did you mean kk (declared at 23:28)? Names are case-sensitive.");
    ("R21-c57-live-arm-caseonly-write-X", "REG-C84-R21-c57-live-arm-caseonly-write-X", r21_source_c57_live_arm_caseonly_write_X,
     CompiledValue "(program 1.1.0 (con integer 2))",
     CompiledValue "(program 1.1.0 (con integer 2))");
    ("R21-c57-live-arm-caseonly-write", "REG-C84-R21-c57-live-arm-caseonly-write", r21_source_c57_live_arm_caseonly_write,
     Refused "REG-C84-R21-c57-live-arm-caseonly-write.cabol:15:20: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c57-live-arm-caseonly-write.cabol:15:20: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.");
    ("R21-c58-main-read-before-loop-live-X", "REG-C84-R21-c58-main-read-before-loop-live-X", r21_source_c58_main_read_before_loop_live_X,
     Refused "REG-C84-R21-c58-main-read-before-loop-live-X.cabol:13:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c58-main-read-before-loop-live-X.cabol:13:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c58-main-read-before-loop-live", "REG-C84-R21-c58-main-read-before-loop-live", r21_source_c58_main_read_before_loop_live,
     Refused "REG-C84-R21-c58-main-read-before-loop-live.cabol:13:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 14:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c58-main-read-before-loop-live.cabol:13:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 14:28)? Names are case-sensitive.");
    ("R21-c59-main-read-before-loop-dead-X", "REG-C84-R21-c59-main-read-before-loop-dead-X", r21_source_c59_main_read_before_loop_dead_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c59-main-read-before-loop-dead", "REG-C84-R21-c59-main-read-before-loop-dead", r21_source_c59_main_read_before_loop_dead,
     Refused "REG-C84-R21-c59-main-read-before-loop-dead.cabol:13:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 14:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c59-main-read-before-loop-dead.cabol:13:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 14:28)? Names are case-sensitive.");
    ("R21-c60-impl-if-false-read-X", "REG-C84-R21-c60-impl-if-false-read-X", r21_source_c60_impl_if_false_read_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c60-impl-if-false-read", "REG-C84-R21-c60-impl-if-false-read", r21_source_c60_impl_if_false_read,
     Refused "REG-C84-R21-c60-impl-if-false-read.cabol:15:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-c60-impl-if-false-read.cabol:15:24: error: [CBL-84] ZZ is not declared; did you mean zz (declared at 13:20)? Names are case-sensitive.");
    ("R21-c61-ctr-para-loop-main-write-X", "REG-C84-R21-c61-ctr-para-loop-main-write-X", r21_source_c61_ctr_para_loop_main_write_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-c61-ctr-para-loop-main-write", "REG-C84-R21-c61-ctr-para-loop-main-write", r21_source_c61_ctr_para_loop_main_write,
     Refused "REG-C84-R21-c61-ctr-para-loop-main-write.cabol:14:22: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c61-ctr-para-loop-main-write.cabol:14:22: error: [CBL-84] QQ is not declared; did you mean qq (declared at 17:28)? Names are case-sensitive.");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-c62-ctr-para-twice-read-in-para-before-loop-X", "REG-C84-R21-c62-ctr-para-twice-read-in-para-before-loop-X", r21_source_c62_ctr_para_twice_read_in_para_before_loop_X,
     Refused "REG-C84-R21-c62-ctr-para-twice-read-in-para-before-loop-X.cabol:17:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-c62-ctr-para-twice-read-in-para-before-loop-X.cabol:17:24: error: [BE-CPS-WF] qq is read where no declaration or loop counter reaches it");
    ("R21-c62-ctr-para-twice-read-in-para-before-loop", "REG-C84-R21-c62-ctr-para-twice-read-in-para-before-loop", r21_source_c62_ctr_para_twice_read_in_para_before_loop,
     Refused "REG-C84-R21-c62-ctr-para-twice-read-in-para-before-loop.cabol:17:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 18:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-c62-ctr-para-twice-read-in-para-before-loop.cabol:17:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 18:28)? Names are case-sensitive.");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-x09-thru-M-chain-direct", "REG-C84-R21-x09-thru-M-chain-direct", r21_source_x09_thru_M_chain_direct,
     Refused "REG-C84-R21-x09-thru-M-chain-direct.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-x09-thru-M-chain-direct.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-x10-thru-M-evaluate-deadarm", "REG-C84-R21-x10-thru-M-evaluate-deadarm", r21_source_x10_thru_M_evaluate_deadarm,
     Refused "REG-C84-R21-x10-thru-M-evaluate-deadarm.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-x10-thru-M-evaluate-deadarm.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-x11-thru-M-runtime-if", "REG-C84-R21-x11-thru-M-runtime-if", r21_source_x11_thru_M_runtime_if,
     Refused "REG-C84-R21-x11-thru-M-runtime-if.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-x11-thru-M-runtime-if.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it");
    ("R21-x12-thru-L-reread", "REG-C84-R21-x12-thru-L-reread", r21_source_x12_thru_L_reread,
     Refused "REG-C84-R21-x12-thru-L-reread.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-x12-thru-L-reread.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-x13-thru-M-perform-X", "REG-C84-R21-x13-thru-M-perform-X", r21_source_x13_thru_M_perform_X,
     Refused "REG-C84-R21-x13-thru-M-perform-X.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-x13-thru-M-perform-X.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it");
    ("R21-y01-thru-before-lo-counter", "REG-C84-R21-y01-thru-before-lo-counter", r21_source_y01_thru_before_lo_counter,
     Refused "REG-C84-R21-y01-thru-before-lo-counter.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 18:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-y01-thru-before-lo-counter.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 18:28)? Names are case-sensitive.");
    (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
    ("R21-y01-thru-before-lo-counter-X", "REG-C84-R21-y01-thru-before-lo-counter-X", r21_source_y01_thru_before_lo_counter_X,
     Refused "REG-C84-R21-y01-thru-before-lo-counter-X.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it",
     Refused "REG-C84-R21-y01-thru-before-lo-counter-X.cabol:16:24: error: [BE-CPS-WF] QQ is read where no declaration or loop counter reaches it");
    ("R21-y03-main-after-loop-M", "REG-C84-R21-y03-main-after-loop-M", r21_source_y03_main_after_loop_M,
     Refused "REG-C84-R21-y03-main-after-loop-M.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-y03-main-after-loop-M.cabol:16:24: error: [CBL-84] QQ is not declared; did you mean qq (declared at 13:28)? Names are case-sensitive.");
    ("R21-y03-main-after-loop-M-X", "REG-C84-R21-y03-main-after-loop-M-X", r21_source_y03_main_after_loop_M_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-y15-rev-after-loop-M", "REG-C84-R21-y15-rev-after-loop-M", r21_source_y15_rev_after_loop_M,
     Refused "REG-C84-R21-y15-rev-after-loop-M.cabol:16:24: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:28)? Names are case-sensitive.",
     Refused "REG-C84-R21-y15-rev-after-loop-M.cabol:16:24: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:28)? Names are case-sensitive.");
    ("R21-y15-rev-after-loop-M-X", "REG-C84-R21-y15-rev-after-loop-M-X", r21_source_y15_rev_after_loop_M_X,
     CompiledValue "(program 1.1.0 (con integer 0))",
     CompiledValue "(program 1.1.0 (con integer 0))");
    ("R21-y22-matching-in-dead", "REG-C84-R21-y22-matching-in-dead", r21_source_y22_matching_in_dead,
     Refused "REG-C84-R21-y22-matching-in-dead.cabol:24:48: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.",
     Refused "REG-C84-R21-y22-matching-in-dead.cabol:24:48: error: [CBL-84] AMT is not declared; did you mean amt (declared at 23:12)? Names are case-sensitive.");
    ("R21-y22-matching-in-dead-X", "REG-C84-R21-y22-matching-in-dead-X", r21_source_y22_matching_in_dead_X,
     CompiledNone,
     CompiledNone);
    ("R21-q1-loop-then-stmt-move", "REG-C84-R21-q1-loop-then-stmt-move", r21_source_q1_loop_then_stmt_move,
     Refused "REG-C84-R21-q1-loop-then-stmt-move.cabol:16:22: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-q1-loop-then-stmt-move.cabol:16:22: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.");
    ("R21-q1-loop-then-stmt-move-readlo", "REG-C84-R21-q1-loop-then-stmt-move-readlo", r21_source_q1_loop_then_stmt_move_readlo,
     Refused "REG-C84-R21-q1-loop-then-stmt-move-readlo.cabol:16:22: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.",
     Refused "REG-C84-R21-q1-loop-then-stmt-move-readlo.cabol:16:22: error: [CBL-84] qq is not declared; did you mean QQ (declared at 13:20)? Names are case-sensitive.");
  ]

let check_cell (tag, label, source, expect_default, expect_b0) =
  tag
  >:: (fun _ ->
        let check budget expect =
          let text =
            refusal_text_isolated ~label ~source ~budget
          in
          match expect with
          | Refused want ->
              (* Backend-diagnostic refusals surface wrapped as
                 [OTHER: OUnit_failure(...)]; the pinned bare
                 diagnostic must appear verbatim inside. *)
              assert_bool
                (Printf.sprintf "%s: refusal text and location" label)
                (contains_sub want text)
          | CompiledNone ->
              assert_equal "COMPILED" text
                ~msg:(Printf.sprintf "%s: must compile" label)
          | CompiledValue want ->
              assert_equal "COMPILED" text
                ~msg:(Printf.sprintf "%s: must compile" label);
              require_pluc ();
              let uplc = compile_isolated ~label ~source ~budget in
              let status, out, err = eval_uplc uplc "(con unit ())" in
              assert_bool
                (Printf.sprintf "%s: expected ACCEPT, got %d err %s" label
                   status
                   (String.sub err 0 (min 200 (String.length err))))
                (status = 0);
              assert_equal want (first_line out)
                ~msg:(label ^ ": value")
        in
        check None expect_default;
        check (Some 0) expect_b0)

let suite = "reg_CBL84_r21_probes" >::: List.map check_cell r21_cells
let () = run_test_tt_main suite
