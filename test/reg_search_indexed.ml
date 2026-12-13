(** Lane 65 regression: SEARCH honours INDEXED BY, and LENGTH OF a
    PIC X/A USAGE BYTE-STRING LINKAGE leaf measures run-time bytes.
    Round 2 adds the COBOL-rule cells: SEARCH ALL ignoring the entry
    index (B1), VARYING stepping in parallel (B2), nested SEARCH in a
    shared paragraph (B3), and SEARCH inside inline loops (B4).

    Every value case compiles a program in-process and evaluates it
    with the real [pluc] on PATH (fail closed when absent), at the
    ambient budget (pasted path) and at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] (shared path). Datum
    [5, 7] is [Constr 0 [List [Constr 0 [I 5], Constr 0 [I 7]]]:
    each table element is a one-field group holding the integer. *)

open OUnit2

module Parse = Cabol_parser.Parse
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

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let spending_arg datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo datum_data

let datum57 = "Constr 0 [List [Constr 0 [I 5], Constr 0 [I 7]]]"
let datum75 = "Constr 0 [List [Constr 0 [I 7], Constr 0 [I 5]]]"
let datum55 = "Constr 0 [List [Constr 0 [I 5], Constr 0 [I 5]]]"
let datum_filler = "Constr 0 [B #00]"
let datum_3bytes = "Constr 0 [Constr 0 [B #616263]]"
let datum_5bytes = "Constr 0 [Constr 0 [B #6162636465]]"

let compile_source ~label ~source =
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

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

(** Compile with [CABOL_DEBUG_PERFORM_CALL_BUDGET] set to [budget] in
    a forked child only (OUnit2 fails tests that mutate their own
    environment). Mirrors reg_CBL58_perform_occurs_capture. *)
let compile_isolated ~label ~source ~budget =
  let out_path = Filename.temp_file "reg_sidx_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_sidx_err_" ".txt" in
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

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_sidx_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_sidx_" ".out" in
      let stderr_path = Filename.temp_file "reg_sidx_" ".err" in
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
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

let first_line s =
  match String.split_on_char '\n' (String.trim s) with
  | first :: _ -> String.trim first
  | [] -> ""

let check_value ~label ~uplc ~arg ~want =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s" label
       status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal ~msg:(label ^ ": value") want (first_line out)

let count_sub needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* Count only the paragraph functions declared by these programs.
   Generic helper functions and loop combinators are not PERFORMs. *)
let shared_paragraphs uplc =
  List.fold_left (fun n name -> n + count_sub ("cir_fn_" ^ name ^ "_") uplc)
    0 [ "M"; "MEASURE" ]

let linkage_table_prog ~id ~returns ~setup ~search =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s%s           GOBACK RETURNING %s.\n       END CONTRACT %s.\n"
    id setup search returns id

let find_l_prog ~id ~set_to =
  linkage_table_prog ~id ~returns:"L"
    ~setup:(Printf.sprintf "           SET GI TO %d.\n" set_to)
    ~search:
      "           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n"

let find_gi_prog ~id ~set_to =
  linkage_table_prog ~id ~returns:"GI"
    ~setup:(Printf.sprintf "           SET GI TO %d.\n" set_to)
    ~search:
      "           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n"

let atend_prog ~id ~set_to ~returns =
  linkage_table_prog ~id ~returns
    ~setup:(Printf.sprintf "           SET GI TO %d.\n" set_to)
    ~search:
      "           SEARCH G\n               AT END COMPUTE L = 9\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n"

let twowhen_prog =
  linkage_table_prog ~id:"REG-SIDX-TWO" ~returns:"L"
    ~setup:"           SET GI TO 1.\n"
    ~search:
      "           SEARCH G\n               WHEN INPUT-N(GI) = 9\n                   COMPUTE L = 1\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 2\n           END-SEARCH.\n"

let ws_prog ~id ~returns =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 G OCCURS 2 TIMES INDEXED BY GI.\n          05 INPUT-N PIC 9(3) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 FILLER PIC X(1).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           MOVE 5 TO INPUT-N(1).\n           MOVE 7 TO INPUT-N(2).\n           SET GI TO 1.\n           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           GOBACK RETURNING %s.\n       END CONTRACT %s.\n"
    id returns id

let implicit_prog =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. REG-SIDX-IMPL.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           SET GI TO 1.\n           SEARCH G\n               WHEN INPUT-N(G_IDX) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           GOBACK RETURNING L.\n       END CONTRACT REG-SIDX-IMPL.\n"

let shared_prog =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. REG-SIDX-SHARED.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM MEASURE.\n           PERFORM MEASURE.\n           GOBACK RETURNING L.\n       MEASURE.\n           SET GI TO 1.\n           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n       END CONTRACT REG-SIDX-SHARED.\n"

let sall_prog ~id ~returns =
  linkage_table_prog ~id ~returns
    ~setup:"           SET GI TO 1.\n"
    ~search:
      "           SEARCH ALL G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n"

(* Lane 65 r2: single-table programs with a VARYING item. [jval] is
   the VALUE of the WS item J; [setup]/[search] are the procedure
   body before GOBACK RETURNING R. *)
let vary_prog ~id ~jval ~setup ~search =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       01 J PIC 9(3) VALUE %d.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s%s           GOBACK RETURNING R.\n       END CONTRACT %s.\n"
    id jval setup search id

(* Lane 65 r2: two tables G (INPUT-N) and H (INPUT-M) with their own
   indexes GI and HI. *)
let twotable_prog ~id ~setup ~search =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n             15 H OCCURS 2 TIMES INDEXED BY HI.\n                20 INPUT-M PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s%s           GOBACK RETURNING R.\n       END CONTRACT %s.\n"
    id setup search id

(* Lane 65 r2: nested SEARCH in a shared paragraph (B3), performed
   twice so budget 0 takes the shared path. *)
let nested_shared_prog =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. REG-SIDX-NEST.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n             15 H OCCURS 2 TIMES INDEXED BY HI.\n                20 INPUT-M PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           SET HI TO 1.\n           PERFORM M.\n           PERFORM M.\n           COMPUTE R = L * 100 + GI * 10 + HI.\n           GOBACK RETURNING R.\n       M.\n           SET GI TO 1.\n           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   SEARCH H\n                       WHEN INPUT-M(HI) = 5\n                           ADD 1 TO L\n                   END-SEARCH\n           END-SEARCH.\n       END CONTRACT REG-SIDX-NEST.\n"

(* Lane 65 r2: SEARCH inside an inline loop (B4); GI must hold its
   last value after END-PERFORM. *)
let loop_varying_prog =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. REG-SIDX-LPV.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       01 K PIC 9(3) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           SET GI TO 1.\n           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1\n               SEARCH G\n                   WHEN INPUT-N(GI) = 7\n                       ADD 1 TO L\n               END-SEARCH\n           END-PERFORM.\n           COMPUTE R = L * 10 + GI.\n           GOBACK RETURNING R.\n       END CONTRACT REG-SIDX-LPV.\n"

let loop_times_prog =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. REG-SIDX-LPT.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           SET GI TO 1.\n           PERFORM 1 TIMES\n               SEARCH G\n                   WHEN INPUT-N(GI) = 7\n                       ADD 1 TO L\n               END-SEARCH\n           END-PERFORM.\n           COMPUTE R = L * 10 + GI.\n           GOBACK RETURNING R.\n       END CONTRACT REG-SIDX-LPT.\n"

(* Lane 65 r3: LINKAGE VARYING programs (B5). DATUM holds JJ and the
   G table with its GI index; the pasted program SEARCHes inline, the
   shared one in a twice-performed paragraph (shared lowering route at
   budget 0). Both are refused CBL-57 at the VARYING operand. *)
let vary_link_prog ~id ~shared =
  let body =
    if shared then
      "           PERFORM M.\n           PERFORM M.\n           COMPUTE R = L * 100 + GI * 10 + JJ.\n           GOBACK RETURNING R.\n       M.\n           SET GI TO 1.\n           SEARCH G VARYING JJ\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n"
    else
      "           SET GI TO 1.\n           SEARCH G VARYING JJ\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 100 + GI * 10 + JJ.\n           GOBACK RETURNING R.\n"
  in
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 JJ PIC 9(3).\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s       END CONTRACT %s.\n"
    id body id

(* Lane 65 r3: undeclared VARYING name on an INDEXED BY table (N1).
   Refused CBL-83 at the VARYING operand. *)
let vary_undecl_prog ~id =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           SET GI TO 2.\n           SEARCH G VARYING Q\n               WHEN INPUT-N(Q) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 10 + GI.\n           GOBACK RETURNING R.\n       END CONTRACT %s.\n"
    id id

(* Lane 65 r3: WORKING-STORAGE VARYING in a twice-performed paragraph.
   Compiles on both paths (WS writes are allowed); entry J = 5,
   datum [5, 7] hits at 2 each pass, so J steps 5 -> 6 -> 7. *)
let vary_ws_shared_prog =
  "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. REG-SIDX-VWS.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       01 J PIC 9(3) VALUE 5.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES INDEXED BY GI.\n                20 INPUT-N PIC 9(3).\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM M.\n           PERFORM M.\n           COMPUTE R = L * 100 + GI * 10 + J.\n           GOBACK RETURNING R.\n       M.\n           SET GI TO 1.\n           SEARCH G VARYING J\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n       END CONTRACT REG-SIDX-VWS.\n"

(* Lane 65 r2: a WHEN body that modifies the index; the body runs
   inside the position binding, so GI reads 9 after the search.
   (Built on [vary_prog] for the declared R; J is unused here.) *)
let bodyset_prog =
  vary_prog ~id:"REG-SIDX-BSET" ~jval:0
    ~setup:"           SET GI TO 1.\n"
    ~search:
      "           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n                   SET GI TO 9\n           END-SEARCH.\n           COMPUTE R = L * 10 + GI.\n"

let datum_G57_H75 =
  "Constr 0 [List [Constr 0 [I 5], Constr 0 [I 7]], List [Constr 0 [I 7], Constr 0 [I 5]]]"

let len_prog ~id =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n       01 L PIC 9(3) VALUE 0.\n       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G.\n                20 TX-ID PIC X(32) USAGE BYTE-STRING.\n       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM MEASURE.\n           PERFORM MEASURE.\n           GOBACK RETURNING L.\n       MEASURE.\n           COMPUTE L = LENGTH OF TX-ID.\n       END CONTRACT %s.\n"
    id id

(* Budget modes: ambient (pasted path) and 0 (shared path). *)
let budgets = [ ("default", None); ("b0", Some 0) ]

(* [~shares]: the program PERFORMs a paragraph twice, so budget 0
   must take the shared path (asserted); straight-line programs
   paste at every budget. *)
let test_value ~label ~source ~datum ~want ?(shares = false) _ =
  require_pluc ();
  List.iter
    (fun (budget_name, budget) ->
      let uplc =
        compile_isolated
          ~label:(label ^ "-" ^ budget_name)
          ~source ~budget
      in
      (if shares && budget = Some 0 then
         assert_bool
           (label ^ ": budget 0 must take the shared path")
           (shared_paragraphs uplc > 0));
      check_value
        ~label:(label ^ " " ^ budget_name)
        ~uplc ~arg:(spending_arg datum) ~want)
    budgets

(** Lane 65 r3: refusal cells across budgets. Forks an isolated child
    (same discipline as [compile_isolated]), compiles [source], and
    expects the transform to refuse with [code] naming [name] — at
    ambient (pasted path) and at [CABOL_DEBUG_PERFORM_CALL_BUDGET=0].
    The twice-performed ([shared]) programs take the shared lowering
    route at budget 0; the refusal fires before the split, in
    [transform_search_unrolled], on both routes. *)
let compile_refusal ~label ~source ~budget ~code ~name =
  let out_path = Filename.temp_file "reg_sidx_ref_" ".txt" in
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
         exit 2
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
             (fun () -> output_string oc ("OTHER: " ^ Printexc.to_string exn));
           exit 1))
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      let text = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          assert_failure
            (Printf.sprintf "%s: expected refusal, child failed: %s" label
               text));
      assert_bool
        (Printf.sprintf "%s: expected [%s] naming %s, got: %s" label code
           name text)
        (count_sub ("[" ^ code ^ "]") text > 0 && count_sub name text > 0))
  | exception _ -> assert_failure (label ^ ": fork failed")

let test_refusal ~label ~source ~code ~name _ =
  List.iter
    (fun (budget_name, budget) ->
      compile_refusal
        ~label:(label ^ "-" ^ budget_name)
        ~source ~budget ~code ~name)
    budgets

(** 1-based line, 0-based column of the [needle] occurrence: the lexer
    reports a token where it starts. *)
let line_col_of_index source idx =
  let before = String.sub source 0 idx in
  let line = 1 + (List.length (String.split_on_char '\n' before) - 1) in
  let bol =
    match String.rindex_opt before '\n' with Some i -> i + 1 | None -> 0
  in
  (line, idx - bol)

let index_of ~label source needle =
  let n = String.length needle in
  let rec find i =
    if i + n > String.length source then
      assert_failure (label ^ ": needle not found: " ^ needle)
    else if String.sub source i n = needle then i
    else find (i + 1)
  in
  find 0

(** Lane 65 r3: the refusal text and the VARYING operand location.
    Parses, requires clean validation (the CLI validates before
    lowering), lowers in-process, and pins the exact
    [file:line:col: error: [CODE] message] line for a [SEARCH ...
    VARYING <varying>] program ([varying] is the written operand). *)
let check_refused ~label ~source ~varying ~code ~message _ =
  let program =
    match Parse.parse_string ~filename:(label ^ ".cabol") source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" label
             (Parse.format_error err))
    | Ok program -> program
  in
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      assert_failure
        (Printf.sprintf "%s: expected clean validation before lowering, got: %s"
           label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  let err =
    match
      (try
         let _ = Cir_fixture.lower program in
         None
       with Cabol_cps.Transform_error.Error err ->
         Some (Cabol_cps.Transform_error.to_string err))
    with
    | None ->
        assert_failure
          (Printf.sprintf "%s: expected refusal, the program lowered" label)
    | Some err -> err
  in
  let operand_idx =
    index_of ~label source ("VARYING " ^ varying) + String.length "VARYING "
  in
  let expected_line, expected_col0 = line_col_of_index source operand_idx in
  let expected =
    Printf.sprintf "%s.cabol:%d:%d: error: [%s] %s" label expected_line
      (expected_col0 + 1)
      code message
  in
  assert_equal expected err
    ~msg:(Printf.sprintf "%s: refusal text and location" label)

let suite =
  "reg_search_indexed"
  >::: [
         (* [5,7] found at 2. *)
         "found-at-2" >:: test_value ~label:"found-at-2"
           ~source:(find_l_prog ~id:"REG-SIDX-F2" ~set_to:1)
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 1))";
         "gi-after-found" >:: test_value ~label:"gi-after-found"
           ~source:(find_gi_prog ~id:"REG-SIDX-GI2" ~set_to:1)
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 2))";
         (* [7,5] found at 1. *)
         "found-at-1" >:: test_value ~label:"found-at-1"
           ~source:(find_l_prog ~id:"REG-SIDX-F1" ~set_to:1)
           ~datum:datum75 ~want:"(program 1.1.0 (con integer 1))";
         "gi-after-found-1" >:: test_value ~label:"gi-after-found-1"
           ~source:(find_gi_prog ~id:"REG-SIDX-GI1" ~set_to:1)
           ~datum:datum75 ~want:"(program 1.1.0 (con integer 1))";
         (* [5,5] AT END, GI one past the end. *)
         "at-end" >:: test_value ~label:"at-end"
           ~source:(atend_prog ~id:"REG-SIDX-AE" ~set_to:1 ~returns:"L")
           ~datum:datum55 ~want:"(program 1.1.0 (con integer 9))";
         "gi-after-at-end" >:: test_value ~label:"gi-after-at-end"
           ~source:(atend_prog ~id:"REG-SIDX-AEG" ~set_to:1 ~returns:"GI")
           ~datum:datum55 ~want:"(program 1.1.0 (con integer 3))";
         (* SET GI TO 2 with [7,5]: position 1 skipped, no retreat. *)
         "start-at-2" >:: test_value ~label:"start-at-2"
           ~source:(find_l_prog ~id:"REG-SIDX-S2" ~set_to:2)
           ~datum:datum75 ~want:"(program 1.1.0 (con integer 0))";
         (* Two WHENs tested in order at each position. *)
         "two-when" >:: test_value ~label:"two-when" ~source:twowhen_prog
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 2))";
         (* WORKING-STORAGE table. *)
         "ws-found" >:: test_value ~label:"ws-found"
           ~source:(ws_prog ~id:"REG-SIDX-WS" ~returns:"L")
           ~datum:datum_filler
           ~want:"(program 1.1.0 (con integer 1))";
         "ws-gi" >:: test_value ~label:"ws-gi"
           ~source:(ws_prog ~id:"REG-SIDX-WSG" ~returns:"GI")
           ~datum:datum_filler
           ~want:"(program 1.1.0 (con integer 2))";
         (* Implicit G_IDX compatibility alias. *)
         "implicit-idx" >:: test_value ~label:"implicit-idx"
           ~source:implicit_prog ~datum:datum57
           ~want:"(program 1.1.0 (con integer 1))";
         (* SEARCH ALL: found position in GI. *)
         "search-all" >:: test_value ~label:"search-all"
           ~source:(sall_prog ~id:"REG-SIDX-SA" ~returns:"L")
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 1))";
         "search-all-gi" >:: test_value ~label:"search-all-gi"
           ~source:(sall_prog ~id:"REG-SIDX-SAG" ~returns:"GI")
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 2))";
         (* Lane 65 r2 B1: SEARCH ALL ignores the entry index.
            (Built on [vary_prog] for the declared R; J is unused.) *)
         "search-all-start2" >:: test_value ~label:"search-all-start2"
           ~source:
             (vary_prog ~id:"REG-SIDX-SA2" ~jval:0
                ~setup:"           SET GI TO 2.\n"
                ~search:
                  "           SEARCH ALL G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 10 + GI.\n"
             )
           ~datum:datum75 ~want:"(program 1.1.0 (con integer 11))";
         (* Lane 65 r2 B2: VARYING steps in parallel with the table
            index (offset from the entry values). *)
         "vary-off" >:: test_value ~label:"vary-off"
           ~source:
             (vary_prog ~id:"REG-SIDX-VOFF" ~jval:1
                ~setup:"           SET GI TO 2.\n"
                ~search:
                  "           SEARCH G VARYING J\n               WHEN INPUT-N(J) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 100 + GI * 10 + J.\n"
             )
           ~datum:datum75 ~want:"(program 1.1.0 (con integer 121))";
         "vary-par" >:: test_value ~label:"vary-par"
           ~source:
             (vary_prog ~id:"REG-SIDX-VPAR" ~jval:5
                ~setup:"           SET GI TO 1.\n"
                ~search:
                  "           SEARCH G VARYING J\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 100 + GI * 10 + J.\n"
             )
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 126))";
         "vary-same-index" >:: test_value ~label:"vary-same-index"
           ~source:
             (vary_prog ~id:"REG-SIDX-VGI" ~jval:0
                ~setup:"           SET GI TO 1.\n"
                ~search:
                  "           SEARCH G VARYING GI\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 10 + GI.\n"
             )
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 12))";
         (* Exhaustion steps the VARYING item too: entry GI = 2,
            J = 1, [5, 5] misses, so GI = 3 and J = 1 + (3 - 2). *)
         "vary-miss" >:: test_value ~label:"vary-miss"
           ~source:
             (vary_prog ~id:"REG-SIDX-VMISS" ~jval:1
                ~setup:"           SET GI TO 2.\n"
                ~search:
                  "           SEARCH G VARYING J\n               WHEN INPUT-N(J) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 100 + GI * 10 + J.\n"
             )
           ~datum:datum55 ~want:"(program 1.1.0 (con integer 32))";
         (* Lane 65 r2 B2: VARYING an index of another table. *)
         "vary-other-index" >:: test_value ~label:"vary-other-index"
           ~source:
             (twotable_prog ~id:"REG-SIDX-VHI"
                ~setup:"           SET GI TO 1.\n           SET HI TO 5.\n"
                ~search:
                  "           SEARCH G VARYING HI\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 100 + GI * 10 + HI.\n"
             )
           ~datum:datum_G57_H75
           ~want:"(program 1.1.0 (con integer 126))";
         (* Lane 65 r2: entry above the size runs AT END with the
            entry value untouched (L = 9, GI = 3). *)
         "start-above" >:: test_value ~label:"start-above"
           ~source:
             (vary_prog ~id:"REG-SIDX-SAB" ~jval:0
                ~setup:"           SET GI TO 3.\n"
                ~search:
                  "           SEARCH G\n               AT END COMPUTE L = 9\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           COMPUTE R = L * 10 + GI.\n"
             )
           ~datum:datum57 ~want:"(program 1.1.0 (con integer 93))";
         (* Shared paragraph at budget 0. *)
         "shared" >:: test_value ~label:"shared" ~source:shared_prog
           ~shares:true ~datum:datum57
           ~want:"(program 1.1.0 (con integer 1))";
         (* Lane 65 r2: two tables with their own indexes. *)
         "two-tables" >:: test_value ~label:"two-tables"
           ~source:
             (twotable_prog ~id:"REG-SIDX-2T"
                ~setup:"           SET GI TO 1.\n           SET HI TO 1.\n"
                ~search:
                  "           SEARCH G\n               WHEN INPUT-N(GI) = 7\n                   COMPUTE L = 1\n           END-SEARCH.\n           SEARCH H\n               WHEN INPUT-M(HI) = 7\n                   ADD 1 TO L\n           END-SEARCH.\n           COMPUTE R = GI * 10 + HI.\n"
             )
           ~datum:datum_G57_H75
           ~want:"(program 1.1.0 (con integer 21))";
         (* Lane 65 r2 B3: nested SEARCH in a shared paragraph. *)
         "nested-shared" >:: test_value ~label:"nested-shared"
           ~source:nested_shared_prog ~shares:true ~datum:datum_G57_H75
           ~want:"(program 1.1.0 (con integer 222))";
         (* Lane 65 r2 B4: SEARCH inside an inline loop leaves the
            last value in GI after END-PERFORM. *)
         "loop-varying" >:: test_value ~label:"loop-varying"
           ~source:loop_varying_prog ~datum:datum57
           ~want:"(program 1.1.0 (con integer 12))";
         "loop-times" >:: test_value ~label:"loop-times"
           ~source:loop_times_prog ~datum:datum57
           ~want:"(program 1.1.0 (con integer 12))";
         (* Lane 65 r2: a WHEN body that modifies the index. *)
         "when-sets-gi" >:: test_value ~label:"when-sets-gi"
           ~source:bodyset_prog ~datum:datum57
           ~want:"(program 1.1.0 (con integer 19))";
         (* LENGTH OF a BYTE-STRING LINKAGE leaf: run-time bytes. *)
         "len-bytes-3" >:: test_value ~label:"len-bytes-3"
           ~source:(len_prog ~id:"REG-SIDX-LEN")
           ~shares:true ~datum:datum_3bytes
           ~want:"(program 1.1.0 (con integer 3))";
         "len-bytes-5" >:: test_value ~label:"len-bytes-5"
           ~source:(len_prog ~id:"REG-SIDX-LEN")
           ~shares:true ~datum:datum_5bytes
           ~want:"(program 1.1.0 (con integer 5))";
         (* Lane 65 r3 B5: VARYING a LINKAGE item refuses CBL-57 at the
            VARYING operand, pasted and shared, at default and b0. *)
         "vary-link-pasted-refuses" >:: test_refusal
           ~label:"REG-SIDX-VLINK"
           ~source:(vary_link_prog ~id:"REG-SIDX-VLINK" ~shared:false)
           ~code:"CBL-57" ~name:"JJ";
         "vary-link-shared-refuses" >:: test_refusal
           ~label:"REG-SIDX-VLINKS"
           ~source:(vary_link_prog ~id:"REG-SIDX-VLINKS" ~shared:true)
           ~code:"CBL-57" ~name:"JJ";
         (* Lane 65 r3 N1: VARYING an undeclared name on an INDEXED BY
            table refuses CBL-83, at default and b0. *)
         "vary-undeclared-refuses" >:: test_refusal
           ~label:"REG-SIDX-VUNDECL"
           ~source:(vary_undecl_prog ~id:"REG-SIDX-VUNDECL")
           ~code:"CBL-83" ~name:"Q";
         (* Lane 65 r3: exact refusal text and VARYING-operand
            location, in-process with clean validation. *)
         "vary-link-located" >:: check_refused
           ~label:"REG-SIDX-VLINKLOC"
           ~source:(vary_link_prog ~id:"REG-SIDX-VLINKLOC" ~shared:false)
           ~varying:"JJ" ~code:"CBL-57"
           ~message:
             "JJ is a LINKAGE item (read-only transaction input); MOVE it \
              into a WORKING-STORAGE item and write that.";
         "vary-undeclared-located" >:: check_refused
           ~label:"REG-SIDX-VUNDECLLOC"
           ~source:(vary_undecl_prog ~id:"REG-SIDX-VUNDECLLOC")
           ~varying:"Q" ~code:"CBL-83"
           ~message:
             "Q is not declared (no DATA DIVISION item, INDEXED BY index, \
              or flow-local binder spells it); SEARCH VARYING needs a \
              declared data item or index name.";
         (* Lane 65 r3: WORKING-STORAGE VARYING still compiles on the
            shared path with the parallel offset. The paragraph runs
            twice: J = 5 steps to 6 on the first pass and to 7 on the
            second (entry GI = 1 both times), so R = 127 — the COBOL
            value, one past the pasted single-pass 126. *)
         "vary-shared-ws" >:: test_value ~label:"vary-shared-ws"
           ~source:vary_ws_shared_prog ~shares:true ~datum:datum57
           ~want:"(program 1.1.0 (con integer 127))";
       ]

let () = run_test_tt_main suite
