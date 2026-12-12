(** Lane 69 regression: CABOL user-defined names are case-sensitive
    (user decision 2026-11-11). A reference whose spelling differs from
    a declaration only in letter case is a located CBL-84 naming the
    declared spelling and location; declarations differing only by case
    keep CBL-61/CBL-77, keywords stay case-insensitive, and Midnight
    targets are unchanged.

    Refusal cells pin the exact [file:line:col: error: [CBL-84] ...]
    text per name class (WS write/read, LINKAGE read/write, OF/IN
    qualifier field and qualifier sides, INDEXED BY index in SET,
    SEARCH VARYING, PERFORM VARYING counter, 88 condition name,
    paragraph target, REDEFINES alias use and REDEFINES target) at the
    ambient budget (pasted path) and at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0], pasted and twice-performed
    ([shared]: the refusal fires in the reference pre-pass, before the
    pasted/shared split, on both routes). Round 2 adds the
    controller-ruling classes (SCRIPT-PARAMETERS read, SELECT read
    and SELECT SEARCH VARYING, undeclared PERFORM VARYING counter
    UNTIL use, MATCHING arm bind use, MAP-OF key write, SEARCH
    VARYING over a table without INDEXED BY, PROCEDURE DIVISION
    USING use) with the same four cells each, plus exact-spelling
    compile controls. Round 4 adds the performed-paragraph binder
    cells (R3-B1): a case-only reference in a performed paragraph to
    a flow-local binder live at a PERFORM site refuses at the
    reference, read and write, pasted and shared, default and
    budget-0, covering PERFORM THRU, nested PERFORMs, and MAP-OF /
    MATCHING binders as well as counters, with exact twins that
    compile and evaluate. Round 5 adds the conflicting-call-site
    cells (R4-B1: two loops / two MATCHING arms binding case-differing
    counters, refusing at default and budget-0) and the shadow-counter
    cells (R4-B2, user decision 2026-11-12: inner VARYING qq under
    outer QQ compiles inline and in a paragraph and evaluates to 18).
    Paragraph refusals sit at the target name;
    index "declared at" points at the INDEXED BY index name. Twins pin the kept behavior:
    declarations differing only by case still refuse CBL-77, an
    undeclared SEARCH VARYING name still refuses CBL-83, and a
    case-variant name under MIDNIGHT-ZKIR-V1 lowers with no CBL-84.
    Exact-spelling controls compile and evaluate with the real [pluc]
    on PATH (fail closed when absent). Every refusal cell fails on the
    base compiler, which compiles or crashes there (see the lane
    probes).
    Lane 69 r21 (controller correction 2026-11-12): PERFORM VARYING
    over a declared WS item is a case-only reference refusing CBL-84
    at the VARYING operand (PERF-VARYING, R17-B3 declared shapes,
    R18A-ws, review-r20 c44/c45); case-only writes refuse wherever
    they sit, live or dead (THRU-EXIT-WRITE, R12-qq-EXACT); free-var
    pins name the read's own span (R11-shared-b0, R15-B2-b0). *)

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

let datum0 = spending_arg "Constr 0 [I 0]"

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
  let uplc_path = Filename.temp_file "reg_c84_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c84_" ".out" in
      let stderr_path = Filename.temp_file "reg_c84_" ".err" in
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

(** Compile [source] in a forked child with [budget] installed, return
    the refusal text (or "COMPILED" / "OTHER: ..."). *)
let refusal_text_isolated ~label ~source ~budget =
  let out_path = Filename.temp_file "reg_c84_ref_" ".txt" in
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
             (fun () -> output_string oc ("OTHER: " ^ Printexc.to_string exn));
           exit 0))
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      let text = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure (label ^ ": fork child failed"));
      text)
  | exception _ -> assert_failure (label ^ ": fork failed")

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

let contains_sub needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  go 0

let index_of_last ~label source needle =
  let n = String.length needle in
  let last = ref None in
  let i = ref 0 in
  while !i + n <= String.length source do
    (if String.sub source !i n = needle then last := Some !i);
    incr i
  done;
  match !last with
  | Some i -> i
  | None -> assert_failure (label ^ ": needle not found: " ^ needle)

(** Shared DATA DIVISION: every declaration used by the refusal cells.
    Declaration lines are fixed so the "declared at" rendering is
    stable: WS-X 9:11, G 11:11, MATCHED 14:11, A-BASE 15:11, A-ALIAS
    16:11, WS-I 17:11, J 18:11, TBL 19:11, INPUT-N 29:17. *)
let ws_prologue ~redefines_alias =
  "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-X PIC 9(3) VALUE 0.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 G.\n"
  ^ "          05 N PIC 9(3) VALUE 4.\n"
  ^ "       01 FLAG-A PIC 9 VALUE 1.\n"
  ^ "          88 MATCHED VALUE 1.\n"
  ^ "       01 A-BASE PIC 9(3) VALUE 0.\n"
  ^ Printf.sprintf "       01 %s PIC 9(3).\n" redefines_alias
  ^ "       01 WS-I PIC 9(3) VALUE 0.\n"
  ^ "       01 J PIC 9(3) VALUE 5.\n"
  ^ "       01 TBL OCCURS 2 TIMES INDEXED BY TI.\n"
  ^ "          05 E PIC 9(3) VALUE 0.\n"

let linkage_epilogue =
  "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "       05 TX.\n"
  ^ "          10 FILLER PIC X.\n"
  ^ "       05 RDM.\n"
  ^ "          10 FILLER PIC X.\n"
  ^ "       05 SCRIPT-INFO.\n"
  ^ "          10 DATUM.\n"
  ^ "             15 INPUT-N PIC 9(3).\n"

let prog ~id ~main_body ~extra_paras
    ?(redefines_alias = "A-ALIAS REDEFINES A-BASE") () =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ ws_prologue ~redefines_alias
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** [main_body] runs inline; [shared_body] runs in a twice-performed
    paragraph M (the shared lowering route at budget 0). *)
let shared_of ~main_tail key_stmts =
  ( Printf.sprintf "           PERFORM M.\n           PERFORM M.\n%s" main_tail,
    Printf.sprintf "       M.\n%s" key_stmts )

(** Four cells per class: pasted/shared × default/budget-0. [mk]
    returns the key statements (without GOBACK); shared runs them in a
    twice-performed paragraph M. *)
let refusal_cells ~tag ~mk ~ref_needle ~ref_offset ~ref_name ~decl_name
    ~decl_at ?(redefines_alias = "A-ALIAS REDEFINES A-BASE") () =
  let goback = "           GOBACK RETURNING L.\n" in
  let cases =
    [
      ("-pasted", `Pasted, None);
      ("-pasted-b0", `Pasted, Some 0);
      ("-shared", `Shared, None);
      ("-shared-b0", `Shared, Some 0);
    ]
  in
  List.map
    (fun (suffix, which, budget) ->
      let key = mk which in
      let main_body, extra_paras =
        match which with
        | `Pasted -> (key ^ goback, "")
        | `Shared -> shared_of ~main_tail:goback key
      in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source = prog ~id ~redefines_alias ~main_body ~extra_paras () in
      let label = id in
      (tag ^ suffix) >:: (fun _ ->
          let text =
            refusal_text_isolated ~label ~source ~budget
          in
          let ref_idx = index_of ~label source ref_needle + ref_offset in
          let line, col0 = line_col_of_index source ref_idx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; did \
               you mean %s (declared at %s)? Names are case-sensitive."
              label line (col0 + 1) ref_name decl_name decl_at
          in
          assert_equal expected text
            ~msg:(Printf.sprintf "%s: refusal text and location" label)))
    cases

(** Paragraph-target cells (custom "declared at": the label). *)
let para_cells =
  let key_main = "           PERFORM my-para.\n" in
  let my_para =
    "       MY-PARA.\n"
    ^ "           MOVE 5 TO WS-X.\n"
    ^ "           COMPUTE L = WS-X + 1.\n"
  in
  let shared_main =
    "           PERFORM P.\n           PERFORM P.\n"
    ^ "           GOBACK RETURNING L.\n"
  in
  let shared_extra =
    "       P.\n           PERFORM my-para.\n" ^ my_para
  in
  let cases =
    [
      ( "para-pasted",
        "REG-C84-PARA",
        prog ~id:"REG-C84-PARA"
          ~main_body:(key_main ^ "           GOBACK RETURNING L.\n")
          ~extra_paras:my_para () ,
        None );
      ( "para-pasted-b0",
        "REG-C84-PARA-B0",
        prog ~id:"REG-C84-PARA-B0"
          ~main_body:(key_main ^ "           GOBACK RETURNING L.\n")
          ~extra_paras:my_para () ,
        Some 0 );
      ( "para-shared",
        "REG-C84-PARA-SH",
        prog ~id:"REG-C84-PARA-SH" ~main_body:shared_main
          ~extra_paras:shared_extra () ,
        None );
      ( "para-shared-b0",
        "REG-C84-PARA-SHB0",
        prog ~id:"REG-C84-PARA-SHB0" ~main_body:shared_main
          ~extra_paras:shared_extra () ,
        Some 0 );
    ]
  in
  List.map
    (fun (tag, label, source, budget) ->
      tag >:: (fun _ ->
          let text = refusal_text_isolated ~label ~source ~budget in
          (* Lane 69 r2: the refusal sits at the target NAME (past
             "PERFORM "), so the plain, THRU, and TIMES forms all
             locate at the name — review N4. *)
          let ref_idx = index_of ~label source "PERFORM my-para" + 8 in
          let line, col0 = line_col_of_index source ref_idx in
          let lab_idx = index_of ~label source "MY-PARA." in
          let lab_line, lab_col0 = line_col_of_index source lab_idx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] my-para is not declared; \
               did you mean MY-PARA (declared at %d:%d)? Names are \
               case-sensitive."
              label line (col0 + 1) lab_line (lab_col0 + 1)
          in
          assert_equal expected text
            ~msg:(Printf.sprintf "%s: refusal text and location" label)))
    cases

let idx_set_key =
  "           MOVE 7 TO E(1).\n"
  ^ "           MOVE 5 TO E(2).\n"
  ^ "           SET ti TO 2.\n"
  ^ "           SEARCH TBL\n"
  ^ "               WHEN E(TI) = 7\n"
  ^ "                   COMPUTE L = 1\n"
  ^ "           END-SEARCH.\n"

let search_varying_key =
  "           SET TI TO 1.\n"
  ^ "           SEARCH TBL VARYING j\n"
  ^ "               WHEN E(TI) = 7\n"
  ^ "                   COMPUTE L = 1\n"
  ^ "           END-SEARCH.\n"

let perf_varying_key =
  "           PERFORM VARYING ws-i FROM 1 BY 1 UNTIL ws-i > 3\n"
  ^ "               COMPUTE L = L + ws-i\n"
  ^ "           END-PERFORM.\n"

let cond88_key =
  "           IF matched\n"
  ^ "               COMPUTE L = 1\n"
  ^ "           ELSE\n"
  ^ "               COMPUTE L = 2\n"
  ^ "           END-IF.\n"

let classes =
  [
    refusal_cells ~tag:"WS-WRITE"
      ~mk:(fun _ -> "           MOVE 5 TO ws-x.\n")
      ~ref_needle:"TO ws-x" ~ref_offset:3 ~ref_name:"ws-x"
      ~decl_name:"WS-X" ~decl_at:"9:11" ();
    refusal_cells ~tag:"WS-READ"
      ~mk:(fun _ ->
        "           MOVE 5 TO WS-X.\n" ^ "           COMPUTE L = Ws-X + 1.\n")
      ~ref_needle:"= Ws-X" ~ref_offset:2 ~ref_name:"Ws-X" ~decl_name:"WS-X"
      ~decl_at:"9:11" ();
    refusal_cells ~tag:"LK-READ"
      ~mk:(fun _ -> "           COMPUTE L = input-n + 1.\n")
      ~ref_needle:"= input-n" ~ref_offset:2 ~ref_name:"input-n"
      ~decl_name:"INPUT-N" ~decl_at:"29:17" ();
    refusal_cells ~tag:"LK-WRITE"
      ~mk:(fun _ ->
        "           MOVE 5 TO input-n.\n"
        ^ "           COMPUTE L = INPUT-N + 1.\n")
      ~ref_needle:"TO input-n" ~ref_offset:3 ~ref_name:"input-n"
      ~decl_name:"INPUT-N" ~decl_at:"29:17" ();
    refusal_cells ~tag:"QUAL"
      ~mk:(fun _ -> "           COMPUTE L = N OF g + 1.\n")
      ~ref_needle:"OF g" ~ref_offset:3 ~ref_name:"g" ~decl_name:"G"
      ~decl_at:"11:11" ();
    (* Lane 69 r2: "declared at" points at the INDEXED BY index NAME
       (19:41, the TI of the INDEXED BY clause), not the table entry
       start — user decision 2026-11-11 round 2, review N5. *)
    refusal_cells ~tag:"IDX-SET" ~mk:(fun _ -> idx_set_key)
      ~ref_needle:"SET ti" ~ref_offset:4 ~ref_name:"ti" ~decl_name:"TI"
      ~decl_at:"19:41" ();
    refusal_cells ~tag:"COND88" ~mk:(fun _ -> cond88_key)
      ~ref_needle:"IF matched" ~ref_offset:3 ~ref_name:"matched"
      ~decl_name:"MATCHED" ~decl_at:"14:11" ();
    refusal_cells ~tag:"REDEF-ALIAS"
      ~mk:(fun _ ->
        "           MOVE 5 TO a-alias.\n"
        ^ "           COMPUTE L = A-ALIAS + 1.\n")
      ~ref_needle:"TO a-alias" ~ref_offset:3 ~ref_name:"a-alias"
      ~decl_name:"A-ALIAS" ~decl_at:"16:11" ();
    refusal_cells ~tag:"REDEF-TARGET"
      ~redefines_alias:"A-ALIAS REDEFINES a-base"
      ~mk:(fun _ -> "           MOVE 5 TO WS-X.\n")
      ~ref_needle:"REDEFINES a-base" ~ref_offset:10 ~ref_name:"a-base"
      ~decl_name:"A-BASE" ~decl_at:"15:11" ();
  ]

(** Lane 69 r2 builders and cells: SCRIPT-PARAMETERS, SELECT, MAP-OF,
    non-INDEXED search tables, and PROCEDURE DIVISION USING. Each
    builder fixes its own line numbers; each class pins its reference
    and "declared at" rendering pasted/shared x default/budget-0. *)

let prog_sp ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       SCRIPT-PARAMETERS SECTION.\n"
  ^ "       05 K USAGE DATA.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let prog_sel ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       ON-CHAIN-IO SECTION.\n"
  ^ "       REFERENCE-SCRIPT-CONTROL.\n"
  ^ "       SELECT SLX ASSIGN TO KEY-HASH \"" ^ String.make 56 '4' ^ "\".\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 T OCCURS 2 TIMES.\n"
  ^ "          05 TV PIC 9(3) VALUE 0.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let prog_map ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 WS-B PIC X(4).\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "       05 TX.\n"
  ^ "          10 FILLER PIC X.\n"
  ^ "       05 RDM.\n"
  ^ "          10 FILLER PIC X.\n"
  ^ "       05 SCRIPT-INFO.\n"
  ^ "       10 DATUM.\n"
  ^ "          15 M MAP-OF BYTESTRING TO BYTESTRING.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let prog_t2 ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 WS-I PIC 9(3) VALUE 0.\n"
  ^ "       01 T2 OCCURS 2 TIMES.\n"
  ^ "          05 F PIC 9(3) VALUE 0.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let prog_using ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION USING SCRIPT-CONTEXT.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Lane 69 r3: the same program with a case-only USING clause. The
    LINKAGE 01 stays exact; only the clause differs in letter
    case. *)
let prog_using_lower ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION USING script-context.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Four cells per class on a custom builder: pasted/shared x
    default/budget-0. [build] takes the test id, main body, and extra
    paragraphs; [decl_at]/[decl_at_shared] are the "declared at"
    renderings on the pasted and shared routes (binder sites move
    into M on the shared route; DATA and ENVIRONMENT sites stay).
    [expect_pasted]/[expect_shared] override the default CBL-84
    refusal pin per route: [Compiled value] pins silent compilation
    (plus the unit-arg value when given). Lane 69 r20: the r7
    [LegacyFail] category (unlocated BE-CPS-WF the base compiler
    also dies with) is gone — every such program now either compiles
    with main's value or refuses located (CBL-84 for case-only, the
    located free-variable error for exact). *)
type custom_expect =
  | Refuse
  | Compiled of string option

(** Forked compile returning the UPLC text (r7: hoisted above
    [custom_cells], which calls it for [Compiled (Some v)] cells). *)
let compile_isolated ~label ~source ~budget =
  let out_path = Filename.temp_file "reg_c84_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c84_err_" ".txt" in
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

let custom_cells ~tag ~build ~key ~ref_needle ~ref_offset ~ref_name
    ~decl_name ~decl_at ~decl_at_shared
    ?(expect_pasted = Refuse) ?(expect_shared = Refuse) () =
  let goback = "           GOBACK RETURNING L.\n" in
  let cases =
    [
      ("-pasted", `Pasted, None);
      ("-pasted-b0", `Pasted, Some 0);
      ("-shared", `Shared, None);
      ("-shared-b0", `Shared, Some 0);
    ]
  in
  List.map
    (fun (suffix, which, budget) ->
      let main_body, extra_paras =
        match which with
        | `Pasted -> (key ^ goback, "")
        | `Shared -> shared_of ~main_tail:goback key
      in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source = build ~id ~main_body ~extra_paras in
      let label = id in
      let expect =
        match which with `Pasted -> expect_pasted | `Shared -> expect_shared
      in
      let expect_at =
        match which with `Pasted -> decl_at | `Shared -> decl_at_shared
      in
      (tag ^ suffix) >:: (fun _ ->
          let text =
            refusal_text_isolated ~label ~source ~budget
          in
          match expect with
          | Refuse ->
              let ref_idx =
                index_of ~label source ref_needle + ref_offset
              in
              let line, col0 = line_col_of_index source ref_idx in
              let expected =
                Printf.sprintf
                  "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; \
                   did you mean %s (declared at %s)? Names are \
                   case-sensitive."
                  label line (col0 + 1) ref_name decl_name expect_at
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: refusal text and location" label)
          | Compiled value ->
              assert_equal "COMPILED" text
                ~msg:(Printf.sprintf "%s: silent compile" label);
              (match value with
              | None -> ()
              | Some v ->
                  require_pluc ();
                  let uplc = compile_isolated ~label ~source ~budget in
                  let status, out = eval_uplc uplc "(con unit ())" in
                  assert_bool
                    (Printf.sprintf "%s: expected ACCEPT, got %d out %s"
                       label status
                       (String.sub out 0 (min 200 (String.length out))))
                    (status = 0);
                  assert_equal v (first_line out)
                    ~msg:(label ^ ": value"))))
    cases

(** Lane 69 r2 refusal classes (controller ruling: SCRIPT-PARAMETERS,
    SELECT binders, and flow-local binders are user-defined names).
    An undeclared PERFORM VARYING counter, a MATCHING arm bind, a
    MAP-OF key, a SELECT name, and a SCRIPT-PARAMETERS item used with
    a case-differing spelling refuse; so does a SEARCH VARYING name
    over a table without INDEXED BY matching a declaration. *)
let r2_classes =
  [
    custom_cells ~tag:"SP-READ" ~build:prog_sp
      ~key:"           IF k = K COMPUTE L = 1 END-IF.\n"
      ~ref_needle:"IF k =" ~ref_offset:3 ~ref_name:"k" ~decl_name:"K"
      ~decl_at:"9:11" ~decl_at_shared:"9:11" ();
    custom_cells ~tag:"SELECT-READ" ~build:prog_sel
      ~key:"           IF slx = SLX COMPUTE L = 1 END-IF.\n"
      ~ref_needle:"IF slx =" ~ref_offset:3 ~ref_name:"slx"
      ~decl_name:"SLX" ~decl_at:"4:8" ~decl_at_shared:"4:8" ();
    (* Lane 69 r9 FIX-3: SEARCH/SELECT VARYING introductions
       shadowing a declaration compile (the loop steps its own
       flow-local). Values are not pinned: SPENDING-mode
       VARYING+COMPUTE evaluation is a pre-existing runtime repr gap
       (exact programs fail identically), tracked in the backlog.
       Lane 69 r21 (controller correction 2026-11-12): PERFORM VARYING
       over a DECLARED WS item is a case-only REFERENCE, not an
       introduction, so the PERF-VARYING class below re-pins to the
       default CBL-84 refusal at the VARYING operand. *)
    custom_cells ~tag:"SEARCH-VARYING"
      ~build:(fun ~id ~main_body ~extra_paras ->
        prog ~id ~main_body ~extra_paras ())
      ~key:search_varying_key ~ref_needle:"VARYING j" ~ref_offset:8
      ~ref_name:"j" ~decl_name:"J" ~decl_at:"18:11" ~decl_at_shared:"18:11"
      ~expect_pasted:(Compiled None) ~expect_shared:(Compiled None) ();
    (* Lane 69 r21 (controller correction 2026-11-12, second
       sentence): `PERFORM VARYING ws-i` over declared `01 WS-I` is a
       case-only REFERENCE, refusing CBL-84 at the VARYING operand on
       both routes — the r9 FIX-3 introduction reading is wrong for
       PERFORM VARYING over a declared WS item. The new-counter rule
       applies only with no declaration in any case (PERF-UNDECL). *)
    custom_cells ~tag:"PERF-VARYING"
      ~build:(fun ~id ~main_body ~extra_paras ->
        prog ~id ~main_body ~extra_paras ())
      ~key:perf_varying_key ~ref_needle:"VARYING ws-i" ~ref_offset:8
      ~ref_name:"ws-i" ~decl_name:"WS-I" ~decl_at:"17:11"
      ~decl_at_shared:"17:11" ();
    (* Lane 69 r9 FIX-3: the SELECT-VARYING introduction shadows
       the SELECT name with a flow-local (values not pinned: see the
       note on the SEARCH-VARYING class above). *)
    custom_cells ~tag:"SELECT-VARYING" ~build:prog_sel
      ~key:
        ("           SEARCH T VARYING slx\n"
        ^ "           AT END CONTINUE\n"
        ^ "           WHEN TV(slx) = 7 CONTINUE\n"
        ^ "           END-SEARCH.\n")
      ~ref_needle:"VARYING slx" ~ref_offset:8 ~ref_name:"slx"
      ~decl_name:"SLX" ~decl_at:"4:8" ~decl_at_shared:"4:8"
      ~expect_pasted:(Compiled None) ~expect_shared:(Compiled None) ();
    custom_cells ~tag:"PERF-UNDECL"
      ~build:(fun ~id ~main_body ~extra_paras ->
        prog ~id ~main_body ~extra_paras ())
      ~key:
        ("           PERFORM VARYING QQ FROM 1 BY 1 UNTIL qq > 3\n"
        ^ "               COMPUTE L = L + QQ\n"
        ^ "           END-PERFORM.\n")
      ~ref_needle:"UNTIL qq" ~ref_offset:6 ~ref_name:"qq" ~decl_name:"QQ"
      ~decl_at:"32:28" ~decl_at_shared:"36:28" ();
    custom_cells ~tag:"MATCH-BIND"
      ~build:(fun ~id ~main_body ~extra_paras ->
        prog ~id ~main_body ~extra_paras ())
      ~key:
        ("           EVALUATE MATCHING RDM\n"
        ^ "               WHEN CONSTR 0 (amt) COMPUTE L = AMT\n"
        ^ "               WHEN OTHER CONTINUE\n"
        ^ "           END-EVALUATE.\n")
      ~ref_needle:"= AMT" ~ref_offset:2 ~ref_name:"AMT" ~decl_name:"amt"
      ~decl_at:"32:12" ~decl_at_shared:"36:12" ();
    custom_cells ~tag:"MAP-BIND" ~build:prog_map
      ~key:
        ("           PERFORM VARYING k, v IN M\n"
        ^ "               MOVE K TO WS-B\n"
        ^ "           END-PERFORM.\n")
      ~ref_needle:"MOVE K TO" ~ref_offset:5 ~ref_name:"K" ~decl_name:"k"
      ~decl_at:"22:28" ~decl_at_shared:"26:28" ();
    (* Lane 69 r20 (controller decision, rule 1): a case-variant
       MAP-OF binder use after its loop refuses on both routes —
       live or dead. The MAP loop drops its binders at END-PERFORM,
       so the post-loop read never denotes them in scope; the r20
       binder-introduction table names the binder token. Previously
       the pasted route compiled silently (dead write dropped) and
       the shared route died unlocated. *)
    custom_cells ~tag:"MAP-AFTER" ~build:prog_map
      ~key:
        ("           PERFORM VARYING k, v IN M\n"
        ^ "               MOVE k TO WS-B\n"
        ^ "           END-PERFORM.\n"
        ^ "           MOVE K TO WS-B.\n")
      ~ref_needle:"MOVE K TO" ~ref_offset:5 ~ref_name:"K" ~decl_name:"k"
      ~decl_at:"22:28" ~decl_at_shared:"26:28" ();
    custom_cells ~tag:"MAP-AFTER-V" ~build:prog_map
      ~key:
        ("           PERFORM VARYING k, v IN M\n"
        ^ "               MOVE k TO WS-B\n"
        ^ "           END-PERFORM.\n"
        ^ "           MOVE V TO WS-B.\n")
      ~ref_needle:"MOVE V TO" ~ref_offset:5 ~ref_name:"V" ~decl_name:"v"
      ~decl_at:"22:31" ~decl_at_shared:"26:31" ();
    custom_cells ~tag:"PV-AFTER-UNDECL"
      ~build:(fun ~id ~main_body ~extra_paras ->
        prog ~id ~main_body ~extra_paras ())
      ~key:
        ("           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
        ^ "               COMPUTE L = L + QQ\n"
        ^ "           END-PERFORM.\n"
        ^ "           COMPUTE L = L + qq.\n")
      ~ref_needle:"L + qq" ~ref_offset:4 ~ref_name:"qq" ~decl_name:"QQ"
      ~decl_at:"32:28" ~decl_at_shared:"36:28" ();
    (* Lane 69 r9 FIX-3: the VARYING introduction over a
       non-INDEXED BY table shadows the declaration (values not
       pinned: see the note on the SEARCH-VARYING class above). *)
    custom_cells ~tag:"SEARCH-NONIDX" ~build:prog_t2
      ~key:
        ("           SEARCH T2 VARYING ws-i\n"
        ^ "           AT END CONTINUE\n"
        ^ "           WHEN F(ws-i) = 7 CONTINUE\n"
        ^ "           END-SEARCH.\n")
      ~ref_needle:"VARYING ws-i" ~ref_offset:8 ~ref_name:"ws-i"
      ~decl_name:"WS-I" ~decl_at:"10:11" ~decl_at_shared:"10:11"
      ~expect_pasted:(Compiled None) ~expect_shared:(Compiled None) ();
    custom_cells ~tag:"USING-PROC" ~build:prog_using
      ~key:"           DISPLAY script-context.\n"
      ~ref_needle:"DISPLAY script-context" ~ref_offset:8
      ~ref_name:"script-context" ~decl_name:"SCRIPT-CONTEXT"
      ~decl_at:"11:11" ~decl_at_shared:"11:11" ();
  ]

(** Lane 69 r3 USING-clause cells: the case-only clause is refused by
    validation (PURP004 owns the clause), pasted and shared. The
    clause check runs once before lowering, so it is
    route- and budget-independent: two variants pin the same text.
    The exact clause stays validation-clean (control). *)
let using_clause_cells ~tag ~key ~ref_needle ~ref_offset ~ref_name
    ~decl_name ~decl_at () =
  let goback = "           GOBACK RETURNING L.\n" in
  let cases = [ ("-pasted", `Pasted); ("-shared", `Shared) ] in
  List.map
    (fun (suffix, which) ->
      let main_body, extra_paras =
        match which with
        | `Pasted -> (key ^ goback, "")
        | `Shared -> shared_of ~main_tail:goback key
      in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source = prog_using_lower ~id ~main_body ~extra_paras in
      let label = id in
      (tag ^ suffix) >:: (fun _ ->
          let program =
            match Parse.parse_string ~filename:(label ^ ".cabol") source
            with
            | Error err ->
                assert_failure
                  (Printf.sprintf "%s: test program must parse: %s" label
                     (Parse.format_error err))
            | Ok program -> program
          in
          let ref_idx = index_of ~label source ref_needle + ref_offset in
          let line, col0 = line_col_of_index source ref_idx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; did \
               you mean %s (declared at %s)? Names are case-sensitive."
              label line (col0 + 1) ref_name decl_name decl_at
          in
          let errors =
            match Cabol_validation.Validator.validate_program program with
            | Cabol_validation.Validator.Valid -> []
            | Cabol_validation.Validator.Invalid errors -> errors
          in
          let errs =
            List.filter
              (fun (e : Cabol_validation.Validator.validation_error) ->
                e.severity = Cabol_validation.Validator.Error)
              errors
          in
          (match errs with
          | [ err ] ->
              let actual =
                Printf.sprintf "%s:%d:%d: error: [%s] %s"
                  err.location.filename err.location.line_start
                  (err.location.col_start + 1)
                  err.code err.message
              in
              assert_equal expected actual
                ~msg:(Printf.sprintf "%s: clause refusal text and location"
                        label)
          | _ ->
              assert_failure
                (Printf.sprintf
                   "%s: expected a single CBL-84 error, got: %s" label
                   (String.concat "; "
                      (List.map
                         (fun
                           (e :
                             Cabol_validation.Validator.validation_error) ->
                           Printf.sprintf "[%s] %s" e.code e.message)
                         errs))))))
    cases

let using_clause_suite =
  [
    using_clause_cells ~tag:"USING-CLAUSE"
      ~key:"           CONTINUE.\n"
      ~ref_needle:"USING script-context" ~ref_offset:6
      ~ref_name:"script-context" ~decl_name:"SCRIPT-CONTEXT"
      ~decl_at:"11:11" ();
  ]

(** The exact USING clause stays validation-clean (control for the
    clause cells above: the CBL-84 is case-specific). *)
let test_using_clause_exact _ =
  let label = "REG-C84-USING-CLAUSE-EXACT" in
  let source =
    prog_using ~id:label
      ~main_body:"           CONTINUE.\n           GOBACK RETURNING L.\n"
      ~extra_paras:""
  in
  let program =
    match Parse.parse_string ~filename:(label ^ ".cabol") source with
    | Error err ->
        assert_failure
          (Printf.sprintf "%s: test program must parse: %s" label
             (Parse.format_error err))
    | Ok program -> program
  in
  match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      let errs =
        List.filter
          (fun (e : Cabol_validation.Validator.validation_error) ->
            e.severity = Cabol_validation.Validator.Error)
          errors
      in
      assert_equal [] (List.map (fun e -> e.Cabol_validation.Validator.code) errs)
        ~msg:(Printf.sprintf "%s: exact clause must validate clean" label)

(** Lane 69 r2 exact-spelling controls: the twin of each new refusal
    class compiles (pasted, default budget). Byte identity against
    the base compiler is shown by the tracked-source sweep; these
    cells pin that exact uses keep compiling. *)
let r2_exact_sources =
  [
    ( "SP-EXACT",
      prog_sp ~id:"REG-C84-SP-EXACT"
        ~main_body:
          ("           IF K = K COMPUTE L = 1 ELSE COMPUTE L = 2 END-IF.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" );
    ( "SELECT-EXACT",
      prog_sel ~id:"REG-C84-SELECT-EXACT"
        ~main_body:
          ("           IF SLX = SLX COMPUTE L = 1 END-IF.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" );
    ( "PERF-UNDECL-EXACT",
      prog ~id:"REG-C84-PERF-UNDECL-EXACT"
        ~main_body:
          ("           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
          ^ "               COMPUTE L = L + QQ\n"
          ^ "           END-PERFORM.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" () );
    ( "MATCH-EXACT",
      prog ~id:"REG-C84-MATCH-EXACT"
        ~main_body:
          ("           EVALUATE MATCHING RDM\n"
          ^ "               WHEN CONSTR 0 (amt) COMPUTE L = amt\n"
          ^ "               WHEN OTHER CONTINUE\n"
          ^ "           END-EVALUATE.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" () );
    ( "MAP-EXACT",
      prog_map ~id:"REG-C84-MAP-EXACT"
        ~main_body:
          ("           PERFORM VARYING k, v IN M\n"
          ^ "               MOVE k TO WS-B\n"
          ^ "           END-PERFORM.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" );
    ( "SEARCH-NONIDX-EXACT",
      prog_t2 ~id:"REG-C84-SEARCH-NONIDX-EXACT"
        ~main_body:
          ("           SEARCH T2 VARYING WS-I\n"
          ^ "           AT END CONTINUE\n"
          ^ "           WHEN F(WS-I) = 7 CONTINUE\n"
          ^ "           END-SEARCH.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" );
    ( "USING-EXACT",
      prog_using ~id:"REG-C84-USING-EXACT"
        ~main_body:
          ("           DISPLAY SCRIPT-CONTEXT.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" );
    (* An exact use of a bound name never refuses, even with a
       case-differing co-binder in scope (MAP binder K above the
       MATCHING bind k): the shadowing binder is used exactly. *)
    ( "COBINDER-EXACT",
      prog_map ~id:"REG-C84-COBINDER-EXACT"
        ~main_body:
          ("           PERFORM VARYING K, V IN M\n"
          ^ "               EVALUATE MATCHING RDM\n"
          ^ "                   WHEN CONSTR 0 (k) COMPUTE L = k\n"
          ^ "                   WHEN OTHER CONTINUE\n"
          ^ "               END-EVALUATE\n"
          ^ "           END-PERFORM.\n"
          ^ "           GOBACK RETURNING L.\n")
        ~extra_paras:"" );
  ]

let r2_exact_cells =
  List.map
    (fun (tag, source) ->
      ("exact-" ^ tag) >:: (fun _ ->
          let text =
            refusal_text_isolated ~label:tag ~source ~budget:None
          in
          assert_equal "COMPILED" text
            ~msg:(Printf.sprintf "%s: exact spelling must compile" tag)))
    r2_exact_sources

(** Lane 69 r4 (R3-B1): a case-only reference in a performed paragraph
    to a flow-local binder live at a PERFORM site of that paragraph is
    a located CBL-84 at the reference, naming the binder and its site
    (the lowering pastes or shares the paragraph body inside the loop,
    so the body can resolve those binders; the pre-pass re-checks each
    paragraph body against the union of the live binder sets of all its
    call sites). Four cells per class: once-performed P (pasted) and
    twice-performed P (shared), default and budget-0 — the refusal
    fires in the reference pre-pass, before the pasted/shared split, on
    every route. THRU covers a paragraph range, NESTED a paragraph
    performed from a paragraph performed inside the loop (transitive
    call-site union), MAP a MAP-OF key binder, MATCH a MATCHING arm
    bind. Exact-spelling twins compile on all four route/budget
    combinations; the counter read twins also evaluate (6
    once-performed, 12 twice-performed, both budgets). *)

let called_main loop_performs =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ loop_performs
  ^ "           END-PERFORM.\n"
  ^ "           GOBACK RETURNING L.\n"

let called_prog ~id ~loop_performs ~extra_paras () =
  prog ~id ~main_body:(called_main loop_performs) ~extra_paras ()

let called_map_main loop_performs =
  "           PERFORM VARYING k, v IN M\n"
  ^ loop_performs
  ^ "           END-PERFORM.\n"
  ^ "           GOBACK RETURNING L.\n"

let called_map_prog ~id ~loop_performs ~extra_paras () =
  prog_map ~id ~main_body:(called_map_main loop_performs) ~extra_paras

let called_match_main loop_performs =
  "           EVALUATE MATCHING RDM\n"
  ^ "               WHEN CONSTR 0 (amt)\n"
  ^ loop_performs
  ^ "               WHEN OTHER CONTINUE\n"
  ^ "           END-EVALUATE.\n"
  ^ "           GOBACK RETURNING L.\n"

let called_match_prog ~id ~loop_performs ~extra_paras () =
  prog ~id ~main_body:(called_match_main loop_performs) ~extra_paras ()

let called_performs n name =
  (* Loop and arm bodies carry no sentence periods (the enclosing
     END-PERFORM / END-EVALUATE closes them). *)
  String.concat ""
    (List.init n (fun _ -> Printf.sprintf "           PERFORM %s\n" name))

let called_cases = [ ("-pasted", 1, None); ("-pasted-b0", 1, Some 0) ]

let called_shared_cases = [ ("-shared", 2, None); ("-shared-b0", 2, Some 0) ]

(** Lane 69 r8 (review r7 B4): on the shared route (twice-performed
    paragraph) the lowering reports the case-only mismatch at the
    body's own operand span — the call-site argument carries the
    operand through ([build_call] records it) — never at the
    shared-call construction site. Statements lower tail-first, so
    the textually LAST sequential call site is still the first error
    in lowering order (ruling 5), but every call site reports the
    same operand. The binder is unchanged, so the declaration
    needles default to the standard ones. *)
let called_refusal_cells ~tag ~build ~loop_name ~para_body ~ref_needle
    ~ref_offset ~ref_name ~decl_name ~decl_needle ~decl_offset () =
  List.map
    (fun (suffix, nperforms, budget) ->
      let id = "REG-C84-" ^ tag ^ suffix in
      let source =
        build ~id
          ~loop_performs:(called_performs nperforms loop_name)
          ~extra_paras:para_body ()
      in
      let label = id in
      (tag ^ suffix) >:: (fun _ ->
          let text =
            refusal_text_isolated ~label ~source ~budget
          in
          let ref_idx = index_of ~label source ref_needle + ref_offset in
          let line, col0 = line_col_of_index source ref_idx in
          let decl_idx = index_of ~label source decl_needle + decl_offset in
          let decl_line, decl_col0 = line_col_of_index source decl_idx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; did \
               you mean %s (declared at %d:%d)? Names are case-sensitive."
              label line (col0 + 1) ref_name decl_name decl_line
              (decl_col0 + 1)
          in
          assert_equal ~printer:(fun s -> s) expected text
            ~msg:(Printf.sprintf "%s: refusal text and location" label)))
    (called_cases @ called_shared_cases)

let r4_called_classes =
  [
    called_refusal_cells ~tag:"CALLED-READ" ~build:called_prog
      ~loop_name:"P"
      ~para_body:"       P.\n           COMPUTE L = L + qq.\n"
      ~ref_needle:"L + qq" ~ref_offset:4 ~ref_name:"qq" ~decl_name:"QQ"
      ~decl_needle:"VARYING QQ" ~decl_offset:8 ();
    called_refusal_cells ~tag:"CALLED-WRITE" ~build:called_prog
      ~loop_name:"P"
      ~para_body:"       P.\n           MOVE QQ TO qq.\n"
      ~ref_needle:"TO qq" ~ref_offset:3 ~ref_name:"qq" ~decl_name:"QQ"
      ~decl_needle:"VARYING QQ" ~decl_offset:8 ();
    called_refusal_cells ~tag:"CALLED-THRU" ~build:called_prog
      ~loop_name:"P THRU Q"
      ~para_body:
        ("       P.\n           MOVE 0 TO L.\n"
        ^ "       Q.\n           COMPUTE L = L + qq.\n")
      ~ref_needle:"L + qq" ~ref_offset:4 ~ref_name:"qq" ~decl_name:"QQ"
      ~decl_needle:"VARYING QQ" ~decl_offset:8 ();
    called_refusal_cells ~tag:"CALLED-NESTED" ~build:called_prog
      ~loop_name:"Q"
      ~para_body:
        ("       Q.\n           PERFORM R.\n"
        ^ "       R.\n           COMPUTE L = L + qq.\n")
      ~ref_needle:"L + qq" ~ref_offset:4 ~ref_name:"qq" ~decl_name:"QQ"
      ~decl_needle:"VARYING QQ" ~decl_offset:8 ();
    called_refusal_cells ~tag:"CALLED-MAP" ~build:called_map_prog
      ~loop_name:"P"
      ~para_body:"       P.\n           MOVE K TO WS-B.\n"
      ~ref_needle:"MOVE K TO" ~ref_offset:5 ~ref_name:"K" ~decl_name:"k"
      ~decl_needle:"VARYING k, v" ~decl_offset:8 ();
    called_refusal_cells ~tag:"CALLED-MATCH" ~build:called_match_prog
      ~loop_name:"P"
      ~para_body:"       P.\n           COMPUTE L = AMT.\n"
      ~ref_needle:"= AMT" ~ref_offset:2 ~ref_name:"AMT" ~decl_name:"amt"
      ~decl_needle:"EVALUATE MATCHING RDM" ~decl_offset:0 ();
  ]

(** Lane 69 r4 exact-spelling twins: the exact control of each called
    class compiles on all four route/budget combinations. *)
let r4_called_exact =
  [
    ("CALLED-READ-EXACT", "P", "       P.\n           COMPUTE L = L + QQ.\n");
    ("CALLED-WRITE-EXACT", "P", "       P.\n           MOVE QQ TO QQ.\n");
    ( "CALLED-THRU-EXACT",
      "P THRU Q",
      "       P.\n           MOVE 0 TO L.\n"
      ^ "       Q.\n           COMPUTE L = L + QQ.\n" );
    ( "CALLED-NESTED-EXACT",
      "Q",
      "       Q.\n           PERFORM R.\n"
      ^ "       R.\n           COMPUTE L = L + QQ.\n" );
    ("CALLED-MAP-EXACT", "P", "       P.\n           MOVE k TO WS-B.\n");
    ("CALLED-MATCH-EXACT", "P", "       P.\n           COMPUTE L = amt.\n");
  ]

let r4_called_exact_cells =
  List.concat_map
    (fun (tag, loop_name, para_body) ->
      List.map
        (fun (suffix, nperforms, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let build =
            if tag = "CALLED-MAP-EXACT" then called_map_prog
            else if tag = "CALLED-MATCH-EXACT" then called_match_prog
            else called_prog
          in
          let loop_performs = called_performs nperforms loop_name in
          let source =
            build ~id ~loop_performs ~extra_paras:para_body ()
          in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              assert_equal "COMPILED" text
                ~msg:(Printf.sprintf "%s: exact spelling must compile" tag)))
        (called_cases @ called_shared_cases))
    r4_called_exact

(** Twins: behavior the decision keeps. *)

(** Declarations differing only by case stay CBL-77 (own DATA
    DIVISION: WS-X line 9, ws-x line 11). *)
let twin77_source =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. REG-C84-TWIN77.\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-X PIC 9(3) VALUE 0.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 ws-x PIC 9(3) VALUE 0.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           MOVE 5 TO WS-X.\n"
  ^ "           COMPUTE L = WS-X + 1.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       END CONTRACT REG-C84-TWIN77.\n"

let twin77_message =
  "ws-x is declared twice in record ws-x (WS-X (WORKING-STORAGE, \
   declared 2 times)); rename one"

let test_twin77 _ =
  let label = "REG-C84-TWIN77" in
  let text = refusal_text_isolated ~label ~source:twin77_source ~budget:None in
  let ref_idx = index_of_last ~label twin77_source "01 ws-x" + 3 in
  let line, col0 = line_col_of_index twin77_source ref_idx in
  let expected =
    Printf.sprintf "%s.cabol:%d:%d: error: [CBL-77] %s" label line
      (col0 + 1) twin77_message
  in
  assert_equal expected text ~msg:"twin77: CBL-77 text and location";
  assert_bool "twin77: no CBL-84" (not (contains_sub "[CBL-84]" text))

(** An undeclared SEARCH VARYING name stays CBL-83 (pasted and shared,
    default and budget 0). *)
let twin83_key =
  "           SET TI TO 2.\n"
  ^ "           SEARCH TBL VARYING Q\n"
  ^ "               WHEN E(Q) = 7\n"
  ^ "                   COMPUTE L = 1\n"
  ^ "           END-SEARCH.\n"

let twin83_message =
  "Q is not declared (no DATA DIVISION item, INDEXED BY index, or \
   flow-local binder spells it); SEARCH VARYING needs a declared data \
   item or index name."

let twin83_cells =
  let goback = "           GOBACK RETURNING L.\n" in
  let cases =
    [
      ("-pasted", `Pasted, None);
      ("-shared", `Shared, Some 0);
    ]
  in
  List.map
    (fun (suffix, which, budget) ->
      let main_body, extra_paras =
        match which with
        | `Pasted -> (twin83_key ^ goback, "")
        | `Shared -> shared_of ~main_tail:goback twin83_key
      in
      let id = "REG-C84-TWIN83" ^ suffix in
      let source = prog ~id ~main_body ~extra_paras () in
      ("twin83" ^ suffix) >:: (fun _ ->
          let text = refusal_text_isolated ~label:id ~source ~budget in
          let ref_idx = index_of ~label:id source "VARYING Q" + 8 in
          let line, col0 = line_col_of_index source ref_idx in
          let expected =
            Printf.sprintf "%s.cabol:%d:%d: error: [CBL-83] %s" id line
              (col0 + 1) twin83_message
          in
          assert_equal expected text
            ~msg:(Printf.sprintf "%s: CBL-83 text and location" id)))
    cases

(** Lane 69 r17 (review r15 B4): a SELECT binder with a
    case-differing WORKING-STORAGE declaration — an exact-spelled read
    denotes the WS TLet (lane 80 r3), never the SELECT binder. Two
    builders, one per direction. *)
let prog_sel_low ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       ON-CHAIN-IO SECTION.\n"
  ^ "       REFERENCE-SCRIPT-CONTROL.\n"
  ^ "       SELECT n ASSIGN TO KEY-HASH \"4142\".\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 N PIC 9(3) VALUE 7.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let prog_sel_up ~id ~main_body ~extra_paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       ON-CHAIN-IO SECTION.\n"
  ^ "       REFERENCE-SCRIPT-CONTROL.\n"
  ^ "       SELECT N ASSIGN TO KEY-HASH \"4142\".\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 n PIC 9(3) VALUE 7.\n"
  ^ linkage_epilogue
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main_body ^ extra_paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Lane 69 r17 (review r15 B4): an exact-spelled reference to a
    declared name resolves to that declaration, even when another
    binder kind in scope carries the name in another case. SELECT,
    SEARCH VARYING, MATCHING and MAP-OF shapes compile on all four
    routes (pasted/shared x default/budget-0); the r16 false refusal
    of the SELECT shapes is gone. The SELECT shapes' values are
    pinned by reg_ws_databind_flows; the binder shapes pin silent
    compilation like the neighboring FIX-3 cells. (USING-clause and
    SCRIPT-PARAMETERS probes: a case-differing cross-section pair
    keeps CBL-77 / PARSE-044 by the decided declaration rules — no
    CBL-84 path, so no cell here; see the r17 scratch probes.) *)
let r17_b4_cells =
  List.concat
    [
      custom_cells ~tag:"SELECT-EXACT-WS-FWD" ~build:prog_sel_low
        ~key:"           COMPUTE L = N.\n" ~ref_needle:"COMPUTE L = N"
        ~ref_offset:12 ~ref_name:"N" ~decl_name:"N" ~decl_at:"4:8"
        ~decl_at_shared:"4:8" ~expect_pasted:(Compiled None)
        ~expect_shared:(Compiled None) ();
      custom_cells ~tag:"SELECT-EXACT-WS-REV" ~build:prog_sel_up
        ~key:"           COMPUTE L = n.\n" ~ref_needle:"COMPUTE L = n"
        ~ref_offset:12 ~ref_name:"n" ~decl_name:"n" ~decl_at:"4:8"
        ~decl_at_shared:"4:8" ~expect_pasted:(Compiled None)
        ~expect_shared:(Compiled None) ();
      custom_cells ~tag:"SEARCH-EXACT-WS" ~build:prog_t2
        ~key:
          ("           SEARCH T2 VARYING ws-i\n"
          ^ "           AT END CONTINUE\n"
          ^ "           WHEN F(ws-i) = 7 CONTINUE\n"
          ^ "           END-SEARCH.\n"
          ^ "           COMPUTE L = WS-I.\n")
        ~ref_needle:"COMPUTE L = WS-I" ~ref_offset:12 ~ref_name:"WS-I"
        ~decl_name:"WS-I" ~decl_at:"10:11" ~decl_at_shared:"10:11"
        ~expect_pasted:(Compiled None) ~expect_shared:(Compiled None) ();
      custom_cells ~tag:"MATCH-EXACT-WS"
        ~build:(fun ~id ~main_body ~extra_paras ->
          prog ~id ~main_body ~extra_paras ())
        ~key:
          ("           EVALUATE MATCHING RDM\n"
          ^ "               WHEN CONSTR 0 (ws-x) COMPUTE L = ws-x\n"
          ^ "               WHEN OTHER CONTINUE\n"
          ^ "           END-EVALUATE.\n"
          ^ "           COMPUTE L = WS-X.\n")
        ~ref_needle:"COMPUTE L = WS-X" ~ref_offset:12 ~ref_name:"WS-X"
        ~decl_name:"WS-X" ~decl_at:"9:11" ~decl_at_shared:"9:11"
        ~expect_pasted:(Compiled None) ~expect_shared:(Compiled None) ();
      custom_cells ~tag:"MAP-EXACT-WS" ~build:prog_map
        ~key:
          ("           PERFORM VARYING ws-b, v IN M\n"
          ^ "               MOVE ws-b TO WS-B\n"
          ^ "           END-PERFORM.\n"
          ^ "           MOVE WS-B TO WS-B.\n")
        ~ref_needle:"MOVE WS-B TO" ~ref_offset:5 ~ref_name:"WS-B"
        ~decl_name:"WS-B" ~decl_at:"10:11" ~decl_at_shared:"10:11"
        ~expect_pasted:(Compiled None) ~expect_shared:(Compiled None) ();
    ]

(** Lane 69 r16 (DEBT-NAMECASE-R15-CALL-NOTHING): a dynamic CALL
    target nothing declares — in any letter case, with or without a
    USING clause — is a located refusal at the CALL operand naming
    the undeclared program (it used to lower to a free CPS variable
    and die unlocated as [BE-CPS-WF]). Default and budget 0. *)
let call_nothing_cells =
  let goback = "           GOBACK RETURNING L.\n" in
  let cases =
    [
      ("-lower", "nothing", false, None);
      ("-lower-b0", "nothing", false, Some 0);
      ("-upper", "NOTHING", false, None);
      ("-upper-b0", "NOTHING", false, Some 0);
      ("-mixed", "NoThInG", false, None);
      ("-mixed-b0", "NoThInG", false, Some 0);
      ("-using", "nothing", true, None);
      ("-using-b0", "nothing", true, Some 0);
    ]
  in
  List.map
    (fun (suffix, target, with_using, budget) ->
      let id = "REG-C84-CALL-NOTHING" ^ suffix in
      let key =
        if with_using then
          Printf.sprintf "           CALL %s USING WS-X RETURNING L.\n"
            target
        else Printf.sprintf "           CALL %s RETURNING L.\n" target
      in
      let source = prog ~id ~main_body:(key ^ goback) ~extra_paras:"" () in
      ("call-nothing" ^ suffix) >:: (fun _ ->
          let text = refusal_text_isolated ~label:id ~source ~budget in
          let needle = "CALL " ^ target in
          let ref_idx = index_of ~label:id source needle + 5 in
          let line, col0 = line_col_of_index source ref_idx in
          let expected =
            Printf.sprintf "%s.cabol:%d:%d: Invalid CALL usage: Unknown \
                            function: %s"
              id line (col0 + 1) target
          in
          assert_equal expected text
            ~msg:(Printf.sprintf "%s: CALL-operand refusal text" id)))
    cases

(** Midnight targets are unchanged: a case-variant name lowers with no
    CBL-84. Minimal ENTRY-POINT program in the r7_dyn_until shape. *)
module Midnight_ir = Cabol_midnight.Midnight_ir

let midnight_prog ~id ~counter_write =
  "IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "CONTRACT-ID. %s.\n" id
  ^ "\nENVIRONMENT DIVISION.\nCONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n"
  ^ "\nDATA DIVISION.\nWORKING-STORAGE SECTION.\n"
  ^ "01 COUNTER PIC 9 VALUE 0.\nLINKAGE SECTION.\n01 RUN-INPUTS.\n"
  ^ "   05 LIMIT-VALUE PIC 9.\n\nPROCEDURE DIVISION.\n"
  ^ "ENTRY-POINT RUN USING LIMIT-VALUE.\n"
  ^ "    PERFORM UNTIL COUNTER > LIMIT-VALUE\n"
  ^ Printf.sprintf "        ADD 1 TO %s\n" counter_write
  ^ "    END-PERFORM.\n    GOBACK RETURNING COUNTER.\n\n"
  ^ Printf.sprintf "END CONTRACT %s.\n" id

let test_midnight_no_c84 ~label ~counter_write _ =
  let source = midnight_prog ~id:label ~counter_write in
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
        (Printf.sprintf "%s: expected clean validation, got: %s" label
           (String.concat "; "
              (List.map Cabol_validation.Validator.format_validation_error
                 errors))));
  let ir = Midnight_ir.lower_program program in
  List.iter
    (fun (d : Midnight_ir.diagnostic) ->
      assert_bool
        (Printf.sprintf "%s: unexpected CBL-84 on Midnight: %s %s" label
           d.code d.message)
        (d.code <> "CBL-84"))
    ir.diagnostics

(** Exact-spelling controls compile and evaluate (lowercase keywords
    pin keyword case-insensitivity): 5 + 1 = 6. *)
let exact_ok_source =
  prog ~id:"REG-C84-EXACT-OK"
    ~main_body:
      ("           move 5 to WS-X.\n"
      ^ "           compute L = WS-X + 1.\n"
      ^ "           GOBACK RETURNING L.\n")
    ~extra_paras:"" ()

(** [compile_isolated] is hoisted above [custom_cells] (r7); the
    value tests below use that early definition. *)
let test_exact_value ~budget_name ~budget _ =
  require_pluc ();
  let label = "REG-C84-EXACT-OK-" ^ budget_name in
  let uplc = compile_isolated ~label ~source:exact_ok_source ~budget in
  let status, out = eval_uplc uplc datum0 in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %d out %s" label status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal "(program 1.1.0 (con integer 6))" (first_line out)
    ~msg:(label ^ ": value")

(** The lane 69 r4 exact counter read twins evaluate: 6
    once-performed, 12 twice-performed, at both budgets. *)
let test_called_exact_value ~tag ~nperforms ~budget ~expected _ =
  require_pluc ();
  let id = "REG-C84-" ^ tag in
  let source =
    called_prog ~id
      ~loop_performs:(called_performs nperforms "P")
      ~extra_paras:"       P.\n           COMPUTE L = L + QQ.\n"
      ()
  in
  let uplc = compile_isolated ~label:id ~source ~budget in
  let status, out = eval_uplc uplc datum0 in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal
    (Printf.sprintf "(program 1.1.0 (con integer %d))" expected)
    (first_line out)
    ~msg:(id ^ ": value")

let r4_called_value_cells =
  [
    "exact-called-read-pasted"
    >:: test_called_exact_value ~tag:"CALLED-READ-EVAL-PASTED" ~nperforms:1
         ~budget:None ~expected:6;
    "exact-called-read-pasted-b0"
    >:: test_called_exact_value ~tag:"CALLED-READ-EVAL-PASTED-B0"
         ~nperforms:1 ~budget:(Some 0) ~expected:6;
    "exact-called-read-shared"
    >:: test_called_exact_value ~tag:"CALLED-READ-EVAL-SHARED" ~nperforms:2
         ~budget:None ~expected:12;
    "exact-called-read-shared-b0"
    >:: test_called_exact_value ~tag:"CALLED-READ-EVAL-SHARED-B0"
         ~nperforms:2 ~budget:(Some 0) ~expected:12;
  ]

(** Lane 69 r5 (R4-B1): conflicting call-site binders. P is performed
    from two loops (or two MATCHING arms) binding case-differing
    counters; a reference exact under one site but case-only under the
    other is a CBL-84 naming the mismatched site's binder, at default
    and budget-0. The two-loops sources mirror the review-r4 minimals
    line for line (R1 preamble, no LINKAGE): only the CONTRACT-ID
    differs, so the refusal positions are literal (write 23:22, read
    23:28, both naming qq at 17:28). The two-arms source mirrors
    minimal-match-read.cbl (SPENDING with LINKAGE): the read at 35:28
    names the AMT arm binder at 27:12. *)

let r5_two_loops ~id ~para_body =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           IF 1 = 1\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           PERFORM P\n"
  ^ "           END-PERFORM\n"
  ^ "           END-IF.\n"
  ^ "           IF 1 = 1\n"
  ^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3\n"
  ^ "           PERFORM P\n"
  ^ "           END-PERFORM\n"
  ^ "           END-IF.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n" ^ para_body
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r5_two_arms ~id =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "          05 TX.\n"
  ^ "             10 FILLER PIC X.\n"
  ^ "          05 RDM.\n"
  ^ "             10 FILLER PIC X.\n"
  ^ "          05 SCRIPT-INFO.\n"
  ^ "             10 DATUM.\n"
  ^ "                15 N PIC 9.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           EVALUATE MATCHING RDM\n"
  ^ "               WHEN CONSTR 0 (amt)\n"
  ^ "           PERFORM P\n"
  ^ "               WHEN OTHER CONTINUE\n"
  ^ "           END-EVALUATE\n"
  ^ ".\n"
  ^ "           EVALUATE MATCHING RDM\n"
  ^ "               WHEN CONSTR 0 (AMT)\n"
  ^ "           PERFORM P\n"
  ^ "               WHEN OTHER CONTINUE\n"
  ^ "           END-EVALUATE\n"
  ^ ".\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           COMPUTE L = L + amt.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Lane 69 r8 (review r7 B4): [ref_pos_b0] is the reference rendering
    on the budget-0 shared route — the body's own operand span, the
    same as pasted (the call-site argument carries the operand
    through). Statements lower tail-first, so the textually LAST
    sequential call site is still the first error in lowering order
    (ruling 5), but every call site reports the same operand, with
    the same binding. *)
let r5_conflict_specs =
  [
    ( "TWO-LOOPS-WRITE",
      (fun ~id -> r5_two_loops ~id ~para_body:"           MOVE 1 TO QQ.\n"),
      "23:22",
      "23:22",
      "QQ",
      "qq",
      "17:28" );
    ( "TWO-LOOPS-READ",
      (fun ~id ->
        r5_two_loops ~id ~para_body:"           COMPUTE L = L + QQ.\n"),
      "23:28",
      "23:28",
      "QQ",
      "qq",
      "17:28" );
    ( "TWO-ARMS-MATCH-READ",
      r5_two_arms,
      "35:28",
      "35:28",
      "amt",
      "AMT",
      "27:12" );
  ]

let r5_conflict_cells =
  List.concat_map
    (fun (tag, source_of, ref_pos, ref_pos_b0, ref_name, decl_name,
          decl_pos) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = source_of ~id in
          let label = id in
          let ref_at =
            match budget with Some _ -> ref_pos_b0 | None -> ref_pos
          in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              let expected =
                Printf.sprintf
                  "%s.cabol:%s: error: [CBL-84] %s is not declared; did \
                   you mean %s (declared at %s)? Names are case-sensitive."
                  label ref_at ref_name decl_name decl_pos
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: refusal text and location" label)))
        [ ("", None); ("-b0", Some 0) ])
    r5_conflict_specs

(** Lane 69 r5 (R4-B2, user decision 2026-11-12): a shadow counter —
    an inner VARYING qq under an outer QQ — is a NEW, separate
    counter. Both the inline and the performed-paragraph forms compile
    (default and budget-0) and evaluate to 18 with the real pluc (the
    R1 context argument is unused, so the unit constant applies). *)

let r5_shadow_para ~id =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           PERFORM P\n"
  ^ "           END-PERFORM\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3\n"
  ^ "           COMPUTE L = L + qq\n"
  ^ "           END-PERFORM.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r5_shadow_inline ~id =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3\n"
  ^ "           COMPUTE L = L + qq\n"
  ^ "           END-PERFORM\n"
  ^ "           END-PERFORM\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r5_shadow_specs =
  [
    ("SHADOW-PARA", r5_shadow_para);
    ("SHADOW-INLINE", r5_shadow_inline);
  ]

let r5_shadow_compile_cells =
  List.concat_map
    (fun (tag, source_of) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = source_of ~id in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              assert_equal "COMPILED" text
                ~msg:(Printf.sprintf "%s: shadow counter must compile" tag)))
        [ ("", None); ("-b0", Some 0) ])
    r5_shadow_specs

let test_r5_shadow_value ~tag ~source_of ~budget _ =
  require_pluc ();
  let id = "REG-C84-" ^ tag in
  let source = source_of ~id in
  let uplc = compile_isolated ~label:id ~source ~budget in
  let status, out = eval_uplc uplc "(con unit ())" in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal "(program 1.1.0 (con integer 18))" (first_line out)
    ~msg:(id ^ ": value")

let r5_shadow_value_cells =
  List.concat_map
    (fun (tag, source_of) ->
      [
        "shadow-value-" ^ tag
        >:: test_r5_shadow_value ~tag:("SHADOW-EVAL-" ^ tag)
             ~source_of ~budget:None;
        "shadow-value-" ^ tag ^ "-b0"
        >:: test_r5_shadow_value ~tag:("SHADOW-EVAL-" ^ tag ^ "-B0")
             ~source_of ~budget:(Some 0);
      ])
    r5_shadow_specs

(** Lane 69 r6 (R5-B1): a counter a performed paragraph exposes after
    it returns is visible to the statements that follow. The lowering
    splices each performed body inline (its terminal unit becomes the
    rest), so the VARYING counter retained at the loop exit stays in
    scope past the return: through a plain PERFORM, through the later
    members of a PERFORM THRU range, and into a later PERFORMed
    paragraph. A case-variant use there is a located CBL-84 naming the
    counter's introduction; the exact twin compiles and evaluates to 7
    (P adds 3 to L, the exposed counter exits at 4). Each refusal
    shape is pinned at default and budget-0; the read twins also pin
    value 7 with the real pluc at both budgets, the write twins pin
    compilation (their values are 3, and 0 for the THRU write twin,
    matching the lowering on every revision). *)

let r6_return_prog ~id ~tail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P.\n" ^ tail
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r6_thru_prog ~id ~qtail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P THRU Q.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM.\n"
  ^ "       Q.\n" ^ qtail
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r6_sequential_prog ~id ~qtail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P.\n"
  ^ "           PERFORM Q.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM.\n"
  ^ "       Q.\n" ^ qtail
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Lane 69 r7: the IF / EVALUATE / MATCHING completing-branch
    shapes (R6-B1). The binder lives on a branch of an IF /
    EVALUATE / EVALUATE MATCHING inside the performed paragraph P
    whose other branch GOBACKs; the completing branch exposes it
    at P's exit, so a case-variant use in the caller is a located
    CBL-84 naming the introduction. Read twins evaluate to 7,
    write twins to 3 (P adds 3 to L). *)

let r6_if_prog ~id ~tail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P.\n" ^ tail
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           IF L = 0\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM\n"
  ^ "           ELSE GOBACK RETURNING L END-IF.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r6_evaluate_prog ~id ~tail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P.\n" ^ tail
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           EVALUATE L\n"
  ^ "           WHEN 0\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM\n"
  ^ "           WHEN OTHER GOBACK RETURNING L\n"
  ^ "           END-EVALUATE.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r6_match_prog ~id ~tail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "       05 TX.\n"
  ^ "          10 FILLER PIC X.\n"
  ^ "       05 RDM.\n"
  ^ "          10 FILLER PIC X.\n"
  ^ "       05 SCRIPT-INFO.\n"
  ^ "          10 DATUM.\n"
  ^ "             15 M MAP-OF INTEGER TO INTEGER.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P.\n" ^ tail
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           EVALUATE MATCHING RDM\n"
  ^ "           WHEN CONSTR 0 (QQ)\n"
  ^ "           ADD 1 TO L\n"
  ^ "           WHEN OTHER GOBACK RETURNING L\n"
  ^ "           END-EVALUATE.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Lane 69 r7: the post-test wrapper shapes (R6-B2). The caller
    performs P (which exposes its VARYING counter) through a
    post-test UNTIL wrapper; a case-variant use after the wrapper
    is a located CBL-84 naming the counter. The shadow twin
    performs a second paragraph R with its own qq counter after P
    and reads the exact qq: it compiles on every revision and
    evaluates to 10 (P adds 3, the wrapper runs R once for 3
    more, the exposed R counter exits at 4). *)

let r6_wrapper_prog ~id ~tail =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM WITH TEST AFTER UNTIL L > 0\n"
  ^ "           PERFORM P\n"
  ^ "           END-PERFORM.\n" ^ tail
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r6_shadow_prog ~id =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM P.\n"
  ^ "           PERFORM WITH TEST AFTER UNTIL L > 3\n"
  ^ "           PERFORM R\n"
  ^ "           END-PERFORM.\n"
  ^ "           COMPUTE L = L + qq.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM.\n"
  ^ "       R.\n"
  ^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3\n"
  ^ "           ADD 1 TO L\n"
  ^ "           END-PERFORM.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r6_read_tail = "           COMPUTE L = L + qq.\n"
let r6_write_tail = "           MOVE 1 TO qq.\n"
let r6_read_exact_tail = "           COMPUTE L = L + QQ.\n"
let r6_write_exact_tail = "           MOVE 1 TO QQ.\n"

(** Tag, program builder, bad-statement tails, reference needle and
    offset, reference name, binder needle and offset. Positions are
    computed from the needles, so the CONTRACT-ID substitution cannot
    shift them. *)
let r6_refusal_specs =
  [
    ( "RETURN-READ",
      (fun ~id tail -> r6_return_prog ~id ~tail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "VARYING QQ",
      8 );
    ( "RETURN-WRITE",
      (fun ~id tail -> r6_return_prog ~id ~tail),
      r6_write_tail,
      "TO qq",
      3,
      "qq",
      "VARYING QQ",
      8 );
    ( "THRU-EXIT-READ",
      (fun ~id qtail -> r6_thru_prog ~id ~qtail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "VARYING QQ",
      8 );
    (* Lane 69 r21 (rules 1, R20-B1(b)): the exit-paragraph write is
       case-only against the loop-counter binder, so the dead write
       refuses — liveness no longer saves it. The r18 compile-with-0
       judgement call is superseded: the write names the VARYING QQ
       binder as the declaration. *)
    ( "THRU-EXIT-WRITE",
      (fun ~id qtail -> r6_thru_prog ~id ~qtail),
      r6_write_tail,
      "TO qq",
      3,
      "qq",
      "VARYING QQ",
      8 );
    ( "SEQUENTIAL-READ",
      (fun ~id qtail -> r6_sequential_prog ~id ~qtail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "VARYING QQ",
      8 );
    ( "SEQUENTIAL-WRITE",
      (fun ~id qtail -> r6_sequential_prog ~id ~qtail),
      r6_write_tail,
      "TO qq",
      3,
      "qq",
      "VARYING QQ",
      8 );
    ( "IF-EXIT-READ",
      (fun ~id tail -> r6_if_prog ~id ~tail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "VARYING QQ",
      8 );
    ( "IF-EXIT-WRITE",
      (fun ~id tail -> r6_if_prog ~id ~tail),
      r6_write_tail,
      "TO qq",
      3,
      "qq",
      "VARYING QQ",
      8 );
    ( "EVALUATE-EXIT-READ",
      (fun ~id tail -> r6_evaluate_prog ~id ~tail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "VARYING QQ",
      8 );
    ( "EVALUATE-EXIT-WRITE",
      (fun ~id tail -> r6_evaluate_prog ~id ~tail),
      r6_write_tail,
      "TO qq",
      3,
      "qq",
      "VARYING QQ",
      8 );
    ( "MATCH-HALT-READ",
      (fun ~id tail -> r6_match_prog ~id ~tail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "EVALUATE MATCHING",
      0 );
    ( "MATCH-HALT-WRITE",
      (fun ~id tail -> r6_match_prog ~id ~tail),
      r6_write_tail,
      "TO qq",
      3,
      "qq",
      "EVALUATE MATCHING",
      0 );
    ( "WRAPPER-EXIT-READ",
      (fun ~id tail -> r6_wrapper_prog ~id ~tail),
      r6_read_tail,
      "L + qq",
      4,
      "qq",
      "VARYING QQ",
      8 );
  ]

let r6_refusal_cells =
  List.concat_map
    (fun ( tag,
           build,
           tail,
           ref_needle,
           ref_offset,
           ref_name,
           decl_needle,
           decl_offset ) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = build ~id tail in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              let ref_idx = index_of ~label source ref_needle + ref_offset in
              let line, col0 = line_col_of_index source ref_idx in
              let decl_idx =
                index_of ~label source decl_needle + decl_offset
              in
              let decl_line, decl_col0 = line_col_of_index source decl_idx in
              let expected =
                Printf.sprintf
                  "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; did \
                   you mean QQ (declared at %d:%d)? Names are \
                   case-sensitive."
                  label line (col0 + 1) ref_name decl_line (decl_col0 + 1)
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: refusal text and location" label)))
        [ ("", None); ("-b0", Some 0) ])
    r6_refusal_specs

let r6_exact_specs =
  [
    ("RETURN-READ-EXACT", r6_read_exact_tail, true);
    ("RETURN-WRITE-EXACT", r6_write_exact_tail, false);
    ("THRU-EXIT-READ-EXACT", r6_read_exact_tail, true);
    ("THRU-EXIT-WRITE-EXACT", r6_write_exact_tail, false);
    ("SEQUENTIAL-READ-EXACT", r6_read_exact_tail, true);
    ("SEQUENTIAL-WRITE-EXACT", r6_write_exact_tail, false);
  ]

let r6_exact_build tag tail ~id =
  match tag with
  | "RETURN-READ-EXACT" | "RETURN-WRITE-EXACT" ->
      r6_return_prog ~id ~tail
  | "THRU-EXIT-READ-EXACT" | "THRU-EXIT-WRITE-EXACT" ->
      r6_thru_prog ~id ~qtail:tail
  | _ -> r6_sequential_prog ~id ~qtail:tail

let test_r6_exact_value ~tag ~suffix ~tail ~budget _ =
  require_pluc ();
  let id = "REG-C84-" ^ tag ^ suffix in
  let source = r6_exact_build tag tail ~id in
  let uplc = compile_isolated ~label:id ~source ~budget in
  let status, out = eval_uplc uplc "(con unit ())" in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal "(program 1.1.0 (con integer 7))" (first_line out)
    ~msg:(id ^ ": value")

let test_r6_exact_compiles ~tag ~suffix ~tail ~budget _ =
  let id = "REG-C84-" ^ tag ^ suffix in
  let source = r6_exact_build tag tail ~id in
  let text = refusal_text_isolated ~label:id ~source ~budget in
  assert_equal "COMPILED" text
    ~msg:(Printf.sprintf "%s: exact twin must compile" tag)

let r6_exact_cells =
  List.concat_map
    (fun (tag, tail, pins_value) ->
      List.map
        (fun (suffix, budget) ->
          if pins_value then
            tag ^ suffix
            >:: test_r6_exact_value ~tag ~suffix ~tail ~budget
          else
            tag ^ suffix
            >:: test_r6_exact_compiles ~tag ~suffix ~tail ~budget)
        [ ("", None); ("-b0", Some 0) ])
    r6_exact_specs

(** Lane 69 r7 exact twins for the new refusal shapes: IF /
    EVALUATE / wrapper reads evaluate to 7 and writes to 3 (P adds
    3 to L); the MATCHING twins pin compilation (their datum comes
    from the script context, covered with the real V3 context by
    the r7 probe driver); the wrapper-shadow twin pins 10. Each
    at default and budget-0. *)

let r6_new_exact_specs =
  [
    ("IF-EXIT-READ-EXACT", (fun ~id tail -> r6_if_prog ~id ~tail),
     r6_read_exact_tail, Some "(program 1.1.0 (con integer 7))");
    ("IF-EXIT-WRITE-EXACT", (fun ~id tail -> r6_if_prog ~id ~tail),
     r6_write_exact_tail, Some "(program 1.1.0 (con integer 3))");
    ("EVALUATE-EXIT-READ-EXACT",
     (fun ~id tail -> r6_evaluate_prog ~id ~tail),
     r6_read_exact_tail, Some "(program 1.1.0 (con integer 7))");
    ("EVALUATE-EXIT-WRITE-EXACT",
     (fun ~id tail -> r6_evaluate_prog ~id ~tail),
     r6_write_exact_tail, Some "(program 1.1.0 (con integer 3))");
    ("MATCH-HALT-READ-EXACT", (fun ~id tail -> r6_match_prog ~id ~tail),
     r6_read_exact_tail, None);
    ("MATCH-HALT-WRITE-EXACT", (fun ~id tail -> r6_match_prog ~id ~tail),
     r6_write_exact_tail, None);
    ("WRAPPER-EXIT-READ-EXACT",
     (fun ~id tail -> r6_wrapper_prog ~id ~tail),
     r6_read_exact_tail, Some "(program 1.1.0 (con integer 7))");
    (* Lane 69 r21: THRU-EXIT-WRITE moved to [r6_refusal_specs] —
       the dead case-only write refuses (rules 1, R20-B1(b)). *)
    ("WRAPPER-SHADOW-EXACT", (fun ~id _tail -> r6_shadow_prog ~id),
     "", Some "(program 1.1.0 (con integer 10))");
  ]

let test_r6_new_exact ~tag ~build ~tail ~value ~suffix ~budget _ =
  let id = "REG-C84-" ^ tag ^ suffix in
  let source = build ~id tail in
  match value with
  | None ->
      (* Compilation-only twin (MATCHING twins take script-context
         arguments; the r7 probe driver covers them with the real V3
         context). *)
      let text = refusal_text_isolated ~label:id ~source ~budget in
      assert_equal "COMPILED" text ~msg:(id ^ ": compiles")
  | Some v ->
      require_pluc ();
      let uplc = compile_isolated ~label:id ~source ~budget in
      let status, out = eval_uplc uplc "(con unit ())" in
      assert_bool
        (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id status
           (String.sub out 0 (min 200 (String.length out))))
        (status = 0);
      assert_equal v (first_line out) ~msg:(id ^ ": value")

let r6_new_exact_cells =
  List.concat_map
    (fun (tag, build, tail, value) ->
      List.map
        (fun (suffix, budget) ->
          tag ^ suffix
          >:: test_r6_new_exact ~tag ~build ~tail ~value ~suffix
               ~budget)
        [ ("", None); ("-b0", Some 0) ])
    r6_new_exact_specs

(** Lane 69 r8 (review r7 blockers): the review's minimal
    programs, pinned with exact positions. Each bad program
    refuses identically at the default and b0 budgets (the
    diagnostic is budget-independent); exact twins compile, with
    pluc values where the review measured them. *)
let r7_review_bad_specs =
  [
    ( "R7-TWO-SPELLINGS",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + qQ\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3\n"
^ "           COMPUTE L = L + qQ\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "16:28", "qQ", "qq", "15:28" );
    ( "R7-SEARCH-INLINE",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. AFTER-PARA.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           SEARCH T VARYING qq\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(qq) = 7 CONTINUE\n"
^ "           END-SEARCH\n"
^ "           END-PERFORM\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT AFTER-PARA.\n"
^ "",
      "13:29", "qq", "QQ", "12:28" );
    ( "R7-SEARCH-PASTED",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           PERFORM P\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           SEARCH T VARYING qq\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(qq) = 7 CONTINUE\n"
^ "           END-SEARCH.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "17:29", "qq", "QQ", "12:28" );
    ( "R7-SEARCH-EXIT",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. AFTER-PARA.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM P.\n"
^ "           SEARCH T VARYING qq\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(qq) = 7 CONTINUE\n"
^ "           END-SEARCH.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM.\n"
^ "       END CONTRACT AFTER-PARA.\n"
^ "",
      "13:29", "qq", "QQ", "19:28" );
    ( "R7-PARAGRAPH-BINDING-SITE",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM R.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM.\n"
^ "       R.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + qq\n"
^ "           END-PERFORM.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "20:28", "qq", "QQ", "19:28" );
    ( "R7-BINDING-SITE",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           IF L = 0\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM\n"
^ "           ELSE\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + qq\n"
^ "           END-PERFORM\n"
^ "           END-IF.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "18:28", "qq", "QQ", "17:28" );
    ( "R7-REPEAT-SITE",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 OUT PIC X(20) VALUE \"\".\n"
^ "       01 ARR PIC 9 OCCURS 5 TIMES.\n"
^ "       01 GRP.\n"
^ "          05 FIELD PIC 9 VALUE 2.\n"
^ "       01 FLAG PIC 9 VALUE 1.\n"
^ "          88 YES-FLAG VALUE 1.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + qq\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "21:28", "qq", "QQ", "20:28" );
    ( "R7-SHARED-READ",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           PERFORM P\n"
^ "           PERFORM P\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           COMPUTE L = L + qq.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "18:28", "qq", "QQ", "12:28" );
    ( "R7-INSPECT-REPLACE-INLINE",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 OUT PIC X(20) VALUE \"\".\n"
^ "       01 ARR PIC 9 OCCURS 5 TIMES.\n"
^ "       01 GRP.\n"
^ "          05 FIELD PIC 9 VALUE 2.\n"
^ "       01 FLAG PIC 9 VALUE 1.\n"
^ "          88 YES-FLAG VALUE 1.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           INSPECT qq REPLACING ALL \"a\" BY \"b\"\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "18:20", "qq", "QQ", "17:28" );
    ( "R7-INSPECT-TALLY-GOOD",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 OUT PIC X(20) VALUE \"\".\n"
^ "       01 ARR PIC 9 OCCURS 5 TIMES.\n"
^ "       01 GRP.\n"
^ "          05 FIELD PIC 9 VALUE 2.\n"
^ "       01 FLAG PIC 9 VALUE 1.\n"
^ "          88 YES-FLAG VALUE 1.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           INSPECT OUT TALLYING qq FOR ALL FLAG\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "18:33", "qq", "QQ", "17:28" );
    ( "R7-ORDER-EXACT-USE",
      "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + qQ\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING RR FROM 1 BY 1 UNTIL RR > 3\n"
^ "           COMPUTE L = L + rR\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING qQ FROM 1 BY 1 UNTIL qQ > 3\n"
^ "           COMPUTE L = L + qQ\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "",
      "16:28", "rR", "RR", "15:28" );
  ]

let r7_review_bad_cells =
  List.concat_map
    (fun (tag, source, ref_pos, ref_name, decl_name, decl_pos) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let expected =
            Printf.sprintf "%s.cabol:%s: error: [CBL-84] %s is not declared; did you mean %s (declared at %s)? Names are case-sensitive."
              id ref_pos ref_name decl_name decl_pos
          in
          (tag ^ suffix)
          >:: (fun _ ->
                assert_equal expected
                  (refusal_text_isolated ~label:id ~source ~budget)
                  ~msg:(id ^ ": review r7 refusal")))
        [ ("", None); ("-b0", Some 0) ])
    r7_review_bad_specs

(** Lane 69 r10 (R9-B1): the shared SEARCH reference is planted at
    the call site and evaluated in the caller scope there, so the
    shared route refuses exactly like the inline route: the
    reference's own operand (18:29) against the caller's live binder
    QQ (12:28). The callee's own check is skipped under the sharing
    conduit. *)
let r7_search_shared_source =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. AFTER-PARA.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           PERFORM P\n"
  ^ "           PERFORM P\n"
  ^ "           END-PERFORM.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           SEARCH T VARYING qq\n"
  ^ "               AT END CONTINUE\n"
  ^ "               WHEN T(qq) = 7 CONTINUE\n"
  ^ "           END-SEARCH.\n"
  ^ "       END CONTRACT AFTER-PARA.\n"

let r7_search_shared_split =
  [
    ("R7-SEARCH-SHARED" >:: fun _ ->
      assert_equal
        "REG-C84-R7-SEARCH-SHARED.cabol:18:29: error: [CBL-84] qq is \
         not declared; did you mean QQ (declared at 12:28)? Names are \
         case-sensitive."
        (refusal_text_isolated ~label:"REG-C84-R7-SEARCH-SHARED"
           ~source:r7_search_shared_source ~budget:None)
        ~msg:"REG-C84-R7-SEARCH-SHARED: review r7 refusal (inline)");
    ("R7-SEARCH-SHARED-b0" >:: fun _ ->
      assert_equal
        "REG-C84-R7-SEARCH-SHARED-b0.cabol:18:29: error: [CBL-84] qq is \
         not declared; did you mean QQ (declared at 12:28)? Names are \
         case-sensitive."
        (refusal_text_isolated ~label:"REG-C84-R7-SEARCH-SHARED-b0"
           ~source:r7_search_shared_source ~budget:(Some 0))
        ~msg:"REG-C84-R7-SEARCH-SHARED-b0: shared route refuses (R9-B1)");
  ]

let r7_review_exact_value_specs =
  [
    ( "R7-TWO-SPELLINGS-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + QQ\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 3\n"
^ "           COMPUTE L = L + qq\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "", "12" );
    ( "R7-BINDING-SITE-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           IF L = 0\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM\n"
^ "           ELSE\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + QQ\n"
^ "           END-PERFORM\n"
^ "           END-IF.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "", "3" );
    ( "R7-SHARED-READ-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           PERFORM P\n"
^ "           PERFORM P\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           COMPUTE L = L + QQ.\n"
^ "       END CONTRACT PROBE.\n"
^ "", "12" );
  ]

let r7_review_exact_value_cells =
  List.concat_map
    (fun (tag, source, value) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          (tag ^ suffix)
          >:: (fun _ ->
                require_pluc ();
                let uplc = compile_isolated ~label:id ~source ~budget in
                let status, out = eval_uplc uplc "(con unit ())" in
                assert_bool
                  (Printf.sprintf "%s: expected ACCEPT, got %d" id
                     status)
                  (status = 0);
                assert_equal ("(program 1.1.0 (con integer " ^ value ^ "))")
                  (first_line out) ~msg:(id ^ ": value")))
        [ ("", None); ("-b0", Some 0) ])
    r7_review_exact_value_specs

let r7_review_exact_compile_specs =
  [
    ( "R7-SEARCH-INLINE-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. AFTER-PARA.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           SEARCH T VARYING QQ\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(QQ) = 7 CONTINUE\n"
^ "           END-SEARCH\n"
^ "           END-PERFORM\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT AFTER-PARA.\n"
^ "" );
    ( "R7-SEARCH-PASTED-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           PERFORM P\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           SEARCH T VARYING QQ\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(QQ) = 7 CONTINUE\n"
^ "           END-SEARCH.\n"
^ "       END CONTRACT PROBE.\n"
^ "" );
    ( "R7-SEARCH-SHARED-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. AFTER-PARA.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           PERFORM P\n"
^ "           PERFORM P\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           SEARCH T VARYING QQ\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(QQ) = 7 CONTINUE\n"
^ "           END-SEARCH.\n"
^ "       END CONTRACT AFTER-PARA.\n"
^ "" );
    ( "R7-SEARCH-EXIT-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. AFTER-PARA.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM P.\n"
^ "           SEARCH T VARYING QQ\n"
^ "               AT END CONTINUE\n"
^ "               WHEN T(QQ) = 7 CONTINUE\n"
^ "           END-SEARCH.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM.\n"
^ "       END CONTRACT AFTER-PARA.\n"
^ "" );
    ( "R7-PARAGRAPH-BINDING-SITE-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM R.\n"
^ "           GOBACK RETURNING L.\n"
^ "       P.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM.\n"
^ "       R.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + QQ\n"
^ "           END-PERFORM.\n"
^ "       END CONTRACT PROBE.\n"
^ "" );
    ( "R7-REPEAT-SITE-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 OUT PIC X(20) VALUE \"\".\n"
^ "       01 ARR PIC 9 OCCURS 5 TIMES.\n"
^ "       01 GRP.\n"
^ "          05 FIELD PIC 9 VALUE 2.\n"
^ "       01 FLAG PIC 9 VALUE 1.\n"
^ "          88 YES-FLAG VALUE 1.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           ADD 1 TO L\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + QQ\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "" );
    ( "R7-INSPECT-REPLACE-INLINE-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 OUT PIC X(20) VALUE \"\".\n"
^ "       01 ARR PIC 9 OCCURS 5 TIMES.\n"
^ "       01 GRP.\n"
^ "          05 FIELD PIC 9 VALUE 2.\n"
^ "       01 FLAG PIC 9 VALUE 1.\n"
^ "          88 YES-FLAG VALUE 1.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           INSPECT QQ REPLACING ALL \"a\" BY \"b\"\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "" );
    ( "R7-INSPECT-TALLY-GOOD-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 OUT PIC X(20) VALUE \"\".\n"
^ "       01 ARR PIC 9 OCCURS 5 TIMES.\n"
^ "       01 GRP.\n"
^ "          05 FIELD PIC 9 VALUE 2.\n"
^ "       01 FLAG PIC 9 VALUE 1.\n"
^ "          88 YES-FLAG VALUE 1.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           INSPECT OUT TALLYING QQ FOR ALL FLAG\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "" );
    ( "R7-ORDER-EXACT-USE-EXACT", "       IDENTIFICATION DIVISION.\n"
^ "       CONTRACT-ID. PROBE.\n"
^ "       ENVIRONMENT DIVISION.\n"
^ "       CONFIGURATION SECTION.\n"
^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
^ "       DATA DIVISION.\n"
^ "       WORKING-STORAGE SECTION.\n"
^ "       01 L PIC 9(3) VALUE 0.\n"
^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
^ "       PROCEDURE DIVISION.\n"
^ "       MAIN-LOGIC.\n"
^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
^ "           COMPUTE L = L + QQ\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING RR FROM 1 BY 1 UNTIL RR > 3\n"
^ "           COMPUTE L = L + RR\n"
^ "           END-PERFORM.\n"
^ "           PERFORM VARYING qQ FROM 1 BY 1 UNTIL qQ > 3\n"
^ "           COMPUTE L = L + qQ\n"
^ "           END-PERFORM.\n"
^ "           GOBACK RETURNING L.\n"
^ "       END CONTRACT PROBE.\n"
^ "" );
  ]

let r7_review_exact_compile_cells =
  List.concat_map
    (fun (tag, source) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          (tag ^ suffix)
          >:: (fun _ ->
                assert_equal "COMPILED"
                  (refusal_text_isolated ~label:id ~source ~budget)
                  ~msg:(id ^ ": exact twin compiles")))
        [ ("", None); ("-b0", Some 0) ])
    r7_review_exact_compile_specs

(** Lane 69 r11 (review r10 B1/B2/B3: the identity-design completion).
    SET destinations are installations/writes like any other write, so
    a case-only SET destination refuses and an exact SET no longer
    hides provenance from later references (B2); SEARCH records are
    selected by occurrence identity only, so two COPY REPLACING
    expansions of one SEARCH line never cross — exact programs compile
    (B1); every shared-paragraph result binder carries the
    installation sequences of the body installations it returns,
    assigned when the shared function is built, so two ordinary
    COMPUTE writes (or two copybook expansions) keep provenance (B3).
    Refusal pins derive both positions from the source text itself
    (the reference needle and the genuine binder needle), so a wrong
    binding or a silent compile fails. *)

let r11_key_set_dest =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           SET qq TO 99\n" ^ "           END-PERFORM.\n"

let r11_key_set_read =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "               SET QQ TO 99\n" ^ "               COMPUTE L = qq\n"
  ^ "           END-PERFORM.\n"

let r11_key_set_write =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "               SET QQ TO 99\n" ^ "               MOVE 1 TO qq\n"
  ^ "           END-PERFORM.\n"

let r11_key_set_read_exact =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "               SET QQ TO 99\n" ^ "               COMPUTE L = QQ\n"
  ^ "           END-PERFORM.\n"

let r11_key_mw_read =
  "           COMPUTE QQ = 1.\n" ^ "           COMPUTE QQ = 2.\n"
  ^ "           COMPUTE L = qq.\n"

let r11_key_mw_write =
  "           COMPUTE QQ = 1.\n" ^ "           COMPUTE QQ = 2.\n"
  ^ "           MOVE 1 TO qq.\n"

let r11_key_mw_read_exact =
  "           COMPUTE QQ = 1.\n" ^ "           COMPUTE QQ = 2.\n"
  ^ "           COMPUTE L = QQ.\n"

(** Four cells per class on the [prog] builder: pasted/shared x
    default/budget-0. Both positions are derived from the built
    source: the reference needle (the case-only use) and the binder
    needle (the genuine installation the diagnostic must name —
    [decl_last] selects the last occurrence for the two-COMPUTE
    classes, where the live installation is the second write; the
    MW-WRITE shared cells instead pin the lane 69 r13 B1 rule: the
    previous call's MOVE reaches the next call's first COMPUTE, so
    the first write in lowering order is reported against the
    textually last reaching installation (reference first COMPUTE,
    binder MOVE). The pasted cells keep the single-instance verdict
    (reference MOVE, binder second COMPUTE). *)
let r11_refusal ~tag ~key ~ref_needle ~ref_offset ~decl_needle ~decl_last
    ~decl_offset ?(shared_ref_needle = "") ?(shared_ref_offset = 0)
    ?(shared_decl_needle = "") ?(shared_decl_last = false)
    ?(shared_decl_offset = 0) ?(shared_ref_tok = "") ?(shared_decl_tok = "")
    () =
  let goback = "           GOBACK RETURNING L.\n" in
  List.map
    (fun (suffix, which, budget) ->
      let main_body, extra_paras =
        match which with
        | `Pasted -> (key ^ goback, "")
        | `Shared -> shared_of ~main_tail:goback key
      in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source = prog ~id ~main_body ~extra_paras () in
      let label = id in
      (tag ^ suffix) >:: (fun _ ->
          let text =
            refusal_text_isolated ~label ~source ~budget
          in
          let shared = which = `Shared && shared_ref_needle <> "" in
          let rn, ro =
            if shared then (shared_ref_needle, shared_ref_offset)
            else (ref_needle, ref_offset)
          in
          let dn, dl, doff =
            if shared then
              (shared_decl_needle, shared_decl_last, shared_decl_offset)
            else (decl_needle, decl_last, decl_offset)
          in
          let rtok, dtok =
            if shared && shared_ref_tok <> "" then
              (shared_ref_tok, shared_decl_tok)
            else ("qq", "QQ")
          in
          let ref_idx = index_of ~label source rn + ro in
          let rline, rcol0 = line_col_of_index source ref_idx in
          let didx =
            (if dl then index_of_last ~label source dn
             else index_of ~label source dn)
            + doff
          in
          let dline, dcol0 = line_col_of_index source didx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; did \
               you mean %s (declared at %d:%d)? Names are \
               case-sensitive."
              label rline (rcol0 + 1) rtok dtok dline (dcol0 + 1)
          in
          assert_equal expected text
            ~msg:(Printf.sprintf "%s: refusal text and location" label)))
    [
      ("-pasted", `Pasted, None);
      ("-pasted-b0", `Pasted, Some 0);
      ("-shared", `Shared, None);
      ("-shared-b0", `Shared, Some 0);
    ]

let r11_refusal_cells =
  List.concat
    [
      r11_refusal ~tag:"R11-SET-DEST" ~key:r11_key_set_dest
        ~ref_needle:"SET qq TO" ~ref_offset:4 ~decl_needle:"VARYING QQ"
        ~decl_last:false ~decl_offset:8 ();
      r11_refusal ~tag:"R11-SET-READ" ~key:r11_key_set_read
        ~ref_needle:"COMPUTE L = qq" ~ref_offset:12
        ~decl_needle:"SET QQ TO" ~decl_last:false ~decl_offset:4 ();
      r11_refusal ~tag:"R11-SET-WRITE" ~key:r11_key_set_write
        ~ref_needle:"MOVE 1 TO qq" ~ref_offset:10
        ~decl_needle:"SET QQ TO" ~decl_last:false ~decl_offset:4 ();
      r11_refusal ~tag:"R11-MW-READ" ~key:r11_key_mw_read
        ~ref_needle:"COMPUTE L = qq" ~ref_offset:12
        ~decl_needle:"COMPUTE QQ" ~decl_last:true ~decl_offset:8 ();
      r11_refusal ~tag:"R11-MW-WRITE" ~key:r11_key_mw_write
        ~ref_needle:"MOVE 1 TO qq" ~ref_offset:10
        ~decl_needle:"COMPUTE QQ" ~decl_last:true ~decl_offset:8
        ~shared_ref_needle:"COMPUTE QQ" ~shared_ref_offset:8
        ~shared_decl_needle:"MOVE 1 TO qq" ~shared_decl_last:false
        ~shared_decl_offset:10 ~shared_ref_tok:"QQ" ~shared_decl_tok:"qq"
        ();
    ]

(** Exact twins compile and evaluate: the SET loop reads back 99, the
    two-COMPUTE body reads back 2. Pasted/shared x default/budget-0.
    [legacy_var] documents a BASE-identical backend limitation: the
    twice-pasted two-COMPUTE exact twin dies with the same verdict
    class on BASE and HEAD (no CBL-84 on either): unlocated BE-CPS-WF
    on BASE, the located free-variable error on HEAD (lane 69 r20,
    rule 3). The cell pins the located refusal rather than a value. *)
let r11_exact_specs =
  [
    ("R11-SET-READ-EXACT", r11_key_set_read_exact, "(con integer 99)", None);
    ( "R11-MW-READ-EXACT",
      r11_key_mw_read_exact,
      "(con integer 2)",
      Some "QQ" );
  ]

let r11_exact_cells =
  List.concat_map
    (fun (tag, key, value, legacy_var) ->
      List.map
        (fun (suffix, which, budget) ->
          let goback = "           GOBACK RETURNING L.\n" in
          let main_body, extra_paras =
            match which with
            | `Pasted -> (key ^ goback, "")
            | `Shared -> shared_of ~main_tail:goback key
          in
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = prog ~id ~main_body ~extra_paras () in
          (tag ^ suffix) >:: (fun _ ->
              require_pluc ();
              let text =
                refusal_text_isolated ~label:id ~source ~budget
              in
              if text = "COMPILED" then (
                let uplc = compile_isolated ~label:id ~source ~budget in
                let status, out = eval_uplc uplc datum0 in
                assert_bool
                  (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id
                     status
                     (String.sub out 0 (min 200 (String.length out))))
                  (status = 0);
                assert_equal
                  (Printf.sprintf "(program 1.1.0 %s)" value)
                  (first_line out) ~msg:(id ^ ": value"))
              else
                match legacy_var with
                | Some v when which = `Shared && budget = Some 0 ->
                    (* Lane 69 r20 (controller decision, rules 2-3):
                       exact spelling — the name checker stays silent
                       and the lowering dies where BASE dies, now
                       located.
                       Lane 69 r21 (R20-B3): the validator carries the
                       read's own span, so the pin names the `COMPUTE
                       L = QQ` read in M rather than the caller's
                       `PERFORM M` statement span. *)
                    let ref_idx =
                      index_of ~label:id source "COMPUTE L = QQ" + 12
                    in
                    let rline, rcol0 = line_col_of_index source ref_idx in
                    let expected =
                      Printf.sprintf
                        "%s.cabol:%d:%d: error: [BE-CPS-WF] %s is read \
                         where no declaration or loop counter reaches it"
                        id rline (rcol0 + 1) v
                    in
                    assert_bool
                      (Printf.sprintf
                         "%s: expected located free-variable refusal, \
                          got %s"
                         id text)
                      (contains_sub expected text)
                | _ ->
                    assert_equal "COMPILED" text
                      ~msg:(id ^ ": exact twin must compile")))
        [
          ("-pasted", `Pasted, None);
          ("-pasted-b0", `Pasted, Some 0);
          ("-shared", `Shared, None);
          ("-shared-b0", `Shared, Some 0);
        ])
    r11_exact_specs

(** File-based COPY cells: [parse_file] with a copybook directory, so
    two expansions of one copybook line share a span but keep distinct
    parser occurrence identities. *)

let r11_write_temp ~label ~name ~content =
  let dir_base = Filename.temp_file label "" in
  (try Sys.remove dir_base with Sys_error _ -> ());
  Unix.mkdir dir_base 0o700;
  let path = Filename.concat dir_base name in
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content);
  (dir_base, path)

let r11_backend_compile ~label ~program ~source_files =
  let cps, _synthetic_locs =
    Transform.transform_program_with_locations program
  in
  let field_info = Field_analysis.analyze_program program cps in
  let input : Backend.Backend_input.t =
    {
      program = cps;
      source_files;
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
      raise
        (Failure
           (Printf.sprintf "%s: compile failed: %s" label
              (String.concat "; "
                 (List.map Backend.Diagnostic.to_string
                    outcome.diagnostics))))

let r11_parse_file ~label ~copy_dirs ~main_path =
  match Parse.parse_file ~copy_dirs main_path with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> program

(** Forked compile of a file-based source: the refusal text (or
    "COMPILED"), mirroring [refusal_text_isolated]. *)
let r11_file_text_isolated ~label ~copy_dirs ~main_path ~main_content
    ~extra_sources ~budget =
  let out_path = Filename.temp_file "reg_c84_file_" ".txt" in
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
         let program = r11_parse_file ~label ~copy_dirs ~main_path in
         let source_files =
           ( Backend.Backend_input.
             { path = main_path; content = Some main_content }
           :: extra_sources )
         in
         let _ = r11_backend_compile ~label ~program ~source_files in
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
             (fun () -> output_string oc ("OTHER: " ^ Printexc.to_string exn));
           exit 0))
  | pid -> (
      let _, status = Unix.waitpid [] pid in
      let text = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure (label ^ ": fork child failed"));
      text)
  | exception _ -> assert_failure (label ^ ": fork failed")

(** Forked file-based compile returning the UPLC text, mirroring
    [compile_isolated]. *)
let r11_file_uplc_isolated ~label ~copy_dirs ~main_path ~main_content
    ~extra_sources ~budget =
  let out_path = Filename.temp_file "reg_c84_file_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c84_file_err_" ".txt" in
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
         let program = r11_parse_file ~label ~copy_dirs ~main_path in
         let source_files =
           ( Backend.Backend_input.
             { path = main_path; content = Some main_content }
           :: extra_sources )
         in
         let uplc =
           r11_backend_compile ~label ~program ~source_files
         in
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

let r11_cpsrch_copybook =
  "           SEARCH T VARYING qQ\n"
  ^ "               AT END CONTINUE\n"
  ^ "               WHEN 1 = 1 CONTINUE\n"
  ^ "           END-SEARCH\n"

(** Lane 69 r11 B1: two COPY REPLACING expansions of the one SEARCH
    line spell their own loop counters exactly. The exact program
    compiles (the r10 false refusal) and evaluates to 0. *)
let r11_b1_main ~loop1 ~repl1 ~loop2 ~repl2 =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. PROBE.\n" ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n" ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
  ^ "       PROCEDURE DIVISION.\n" ^ "       MAIN-LOGIC.\n"
  ^ "           IF 1 = 1\n"
  ^ Printf.sprintf
      "           PERFORM VARYING %s FROM 1 BY 1 UNTIL %s > 1\n" loop1
      loop1
  ^ Printf.sprintf "           COPY cpsrch REPLACING ==qQ== BY ==%s==.\n"
      repl1
  ^ "           END-PERFORM\n" ^ "           END-IF.\n"
  ^ "           IF 1 = 1\n"
  ^ Printf.sprintf
      "           PERFORM VARYING %s FROM 1 BY 1 UNTIL %s > 1\n" loop2
      loop2
  ^ Printf.sprintf "           COPY cpsrch REPLACING ==qQ== BY ==%s==.\n"
      repl2
  ^ "           END-PERFORM\n" ^ "           END-IF.\n"
  ^ "           GOBACK RETURNING L.\n" ^ "       END CONTRACT PROBE.\n"

let r11_b1_exact_main =
  r11_b1_main ~loop1:"QQ" ~repl1:"QQ" ~loop2:"qq" ~repl2:"qq"

let test_r11_b1_exact ~suffix ~budget _ =
  require_pluc ();
  let id = "REG-C84-R11-B1-EXACT" ^ suffix in
  let dir, copy_path =
    r11_write_temp ~label:id ~name:"cpsrch.cpy"
      ~content:r11_cpsrch_copybook
  in
  let _, main_path =
    r11_write_temp ~label:(id ^ "-main") ~name:"main.cbl"
      ~content:r11_b1_exact_main
  in
  let copy_dirs = [ dir ] in
  let extra_sources =
    [
      Backend.Backend_input.
        { path = copy_path; content = Some r11_cpsrch_copybook };
    ]
  in
  let text =
    r11_file_text_isolated ~label:id ~copy_dirs ~main_path
      ~main_content:r11_b1_exact_main ~extra_sources ~budget
  in
  assert_equal "COMPILED" text ~msg:(id ^ ": exact twin must compile");
  let uplc =
    r11_file_uplc_isolated ~label:id ~copy_dirs ~main_path
      ~main_content:r11_b1_exact_main ~extra_sources ~budget
  in
  let status, out = eval_uplc uplc "(con unit ())" in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal "(program 1.1.0 (con integer 0))" (first_line out)
    ~msg:(id ^ ": value")

let r11_loopr10_copybook =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 3\n"
  ^ "           ADD 1 TO L\n" ^ "           END-PERFORM.\n"

let r11_b3copy_main ~tail_read =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. PROBE.\n" ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n" ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n" ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n" ^ "           COMPUTE QQ = 0.\n"
  ^ "           PERFORM P.\n" ^ "           PERFORM P.\n" ^ tail_read
  ^ "           PERFORM R.\n" ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n" ^ "           COPY loopr10.\n" ^ "       R.\n"
  ^ "           COPY loopr10.\n" ^ "       END CONTRACT PROBE.\n"

let r11_b3copy_bad_main = r11_b3copy_main ~tail_read:"           COMPUTE L = qq.\n"

let r11_b3copy_exact_main =
  r11_b3copy_main ~tail_read:"           COMPUTE L = QQ.\n"

(** Lane 69 r11 B3 (COPY/shared path): two paragraphs expanding one
    loop copybook keep provenance — the case-only read after two
    shared calls refuses naming the copybook VARYING installation,
    and the exact twin evaluates to 7. *)
let test_r11_b3copy_bad ~suffix ~budget _ =
  let id = "REG-C84-R11-B3COPY-READ" ^ suffix in
  let dir, copy_path =
    r11_write_temp ~label:id ~name:"loopr10.cpy"
      ~content:r11_loopr10_copybook
  in
  let _, main_path =
    r11_write_temp ~label:(id ^ "-main") ~name:"main.cbl"
      ~content:r11_b3copy_bad_main
  in
  let copy_dirs = [ dir ] in
  let extra_sources =
    [
      Backend.Backend_input.
        { path = copy_path; content = Some r11_loopr10_copybook };
    ]
  in
  let text =
    r11_file_text_isolated ~label:id ~copy_dirs ~main_path
      ~main_content:r11_b3copy_bad_main ~extra_sources ~budget
  in
  let ref_idx =
    index_of ~label:id r11_b3copy_bad_main "COMPUTE L = qq" + 12
  in
  let rline, rcol0 = line_col_of_index r11_b3copy_bad_main ref_idx in
  let didx = index_of ~label:id r11_loopr10_copybook "VARYING QQ" + 8 in
  let dline, dcol0 = line_col_of_index r11_loopr10_copybook didx in
  let expected =
    Printf.sprintf
      "%s:%d:%d: error: [CBL-84] qq is not declared; did you mean QQ \
       (declared at %s:%d:%d)? Names are case-sensitive."
      main_path rline (rcol0 + 1) copy_path dline (dcol0 + 1)
  in
  assert_equal expected text ~msg:(id ^ ": refusal text and location")

let test_r11_b3copy_exact ~suffix ~budget _ =
  require_pluc ();
  let id = "REG-C84-R11-B3COPY-EXACT" ^ suffix in
  let dir, copy_path =
    r11_write_temp ~label:id ~name:"loopr10.cpy"
      ~content:r11_loopr10_copybook
  in
  let _, main_path =
    r11_write_temp ~label:(id ^ "-main") ~name:"main.cbl"
      ~content:r11_b3copy_exact_main
  in
  let copy_dirs = [ dir ] in
  let extra_sources =
    [
      Backend.Backend_input.
        { path = copy_path; content = Some r11_loopr10_copybook };
    ]
  in
  let text =
    r11_file_text_isolated ~label:id ~copy_dirs ~main_path
      ~main_content:r11_b3copy_exact_main ~extra_sources ~budget
  in
  assert_equal "COMPILED" text ~msg:(id ^ ": exact twin must compile");
  let uplc =
    r11_file_uplc_isolated ~label:id ~copy_dirs ~main_path
      ~main_content:r11_b3copy_exact_main ~extra_sources ~budget
  in
  let status, out = eval_uplc uplc "(con unit ())" in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %d out %s" id status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal "(program 1.1.0 (con integer 7))" (first_line out)
    ~msg:(id ^ ": value")

let r11_file_cells =
  List.concat_map
    (fun (suffix, budget) ->
      [
        ("R11-B1-EXACT" ^ suffix)
        >:: test_r11_b1_exact ~suffix ~budget;
        ("R11-B3COPY-READ" ^ suffix)
        >:: test_r11_b3copy_bad ~suffix ~budget;
        ("R11-B3COPY-EXACT" ^ suffix)
        >:: test_r11_b3copy_exact ~suffix ~budget;
      ])
    [ ("", None); ("-b0", Some 0) ]

(** Lane 69 r12 (review r11 B1): a caller that overwrites its nested
    callee's result through shared calls — the reported binding is
    the installation that reaches the use (the caller's later write),
    at default and budget-0, for the read and write twins. *)
let r12_nested_overwrite_source ~id ~use_line =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           COMPUTE QQ = 0.\n"
  ^ "           PERFORM P.\n"
  ^ "           PERFORM P.\n"
  ^ use_line
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM R.\n"
  ^ "           COMPUTE QQ = 1.\n"
  ^ "       R.\n"
  ^ "           COMPUTE QQ = 2.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r12_nested_overwrite_cells =
  List.concat_map
    (fun (tag, use_line, ref_needle, ref_offset) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = r12_nested_overwrite_source ~id ~use_line in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              let ref_idx =
                index_of ~label source ref_needle + ref_offset
              in
              let rline, rcol0 = line_col_of_index source ref_idx in
              let didx =
                index_of ~label source "COMPUTE QQ = 1." + 8
              in
              let dline, dcol0 = line_col_of_index source didx in
              let expected =
                Printf.sprintf
                  "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                   you mean QQ (declared at %d:%d)? Names are \
                   case-sensitive."
                  label rline (rcol0 + 1) dline (dcol0 + 1)
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: live binding, not the \
                       overwritten callee install" label)))
        [ ("", None); ("-b0", Some 0) ])
    [
      ("R12-NESTED-AFTER-READ", "           COMPUTE L = qq.\n",
       "COMPUTE L = qq", 12);
      ("R12-NESTED-AFTER-WRITE", "           MOVE 9 TO qq.\n",
       "MOVE 9 TO qq", 10);
    ]

(** Lane 69 r12 (review r11 B2): a SEARCH nested two paragraphs deep
    is evaluated only where its own binder is live. R's SEARCH spells
    P's VARYING counter: the exact spelling compiles at both budgets
    (b0: improvement over the backend free-variable failure), the
    case-only spelling refuses against P's installation — never
    against MAIN's same-spelled-or-not binding. *)
let r12_nested_search_source ~id ~outer ~step =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ Printf.sprintf "           COMPUTE %s = 0.\n" outer
  ^ "           PERFORM P.\n"
  ^ "           PERFORM P.\n"
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
  ^ "           PERFORM R\n"
  ^ "           END-PERFORM.\n"
  ^ "       R.\n"
  ^ Printf.sprintf "           SEARCH T VARYING %s\n" step
  ^ "               AT END CONTINUE\n"
  ^ "               WHEN 1 = 1 CONTINUE\n"
  ^ "           END-SEARCH.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

(** Lane 69 r21 (rules 1, R20-B1(b)): the outer=qq "EXACT" program
    mixes spellings — `COMPUTE qq = 0` in MAIN is a case-only write
    against the QQ binders below — so it refuses CBL-84 at the write,
    naming the SEARCH VARYING QQ binder. The outer=QQ/Z programs stay
    exact and compile with value 0. *)
let r12_nested_search_qq_exact_bad_cells =
  List.map
    (fun (suffix, budget) ->
      let tag = "R12-NESTED-SEARCH-qq-EXACT" in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source =
        r12_nested_search_source ~id ~outer:"qq" ~step:"QQ"
      in
      let label = id in
      (tag ^ suffix) >:: (fun _ ->
          let text =
            refusal_text_isolated ~label ~source ~budget
          in
          let ref_idx = index_of ~label source "COMPUTE qq" + 8 in
          let rline, rcol0 = line_col_of_index source ref_idx in
          let didx =
            index_of ~label source "SEARCH T VARYING QQ" + 17
          in
          let dline, dcol0 = line_col_of_index source didx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did you \
               mean QQ (declared at %d:%d)? Names are case-sensitive."
              label rline (rcol0 + 1) dline (dcol0 + 1)
          in
          assert_equal expected text
            ~msg:(label ^ ": mixed-spelling write refuses located")))
    [ ("", None); ("-b0", Some 0) ]

let r12_nested_search_exact_cells =
  List.concat_map
    (fun outer ->
      List.map
        (fun (suffix, budget) ->
          let tag =
            Printf.sprintf "R12-NESTED-SEARCH-%s-EXACT" outer
          in
          let id = "REG-C84-" ^ tag ^ suffix in
          let source =
            r12_nested_search_source ~id ~outer ~step:"QQ"
          in
          (tag ^ suffix) >:: (fun _ ->
              require_pluc ();
              let text =
                refusal_text_isolated ~label:id ~source ~budget
              in
              assert_equal "COMPILED" text
                ~msg:(id ^ ": P-bound SEARCH compiles");
              let uplc = compile_isolated ~label:id ~source ~budget in
              let status, out = eval_uplc uplc "(con unit ())" in
              assert_bool
                (Printf.sprintf "%s: expected ACCEPT, got %d" id status)
                (status = 0);
              assert_equal "(program 1.1.0 (con integer 0))" (first_line out)
                ~msg:(id ^ ": value")))
        [ ("", None); ("-b0", Some 0) ])
    [ "QQ"; "Z" ]

let r12_nested_search_bad_cells =
  (* Lane 69 r13 B1: MAIN's exact binder never settles the SEARCH
     anchor when P's loop overwrites it on every path — the reaching
     installation is P's counter, so every bad cell (including the
     default outer=qq control) refuses against P's installation,
     never MAIN's. *)
  List.concat_map
    (fun (outer, def_expect) ->
      List.concat_map
        (fun (suffix, budget, expect) ->
          let tag = Printf.sprintf "R12-NESTED-SEARCH-%s-BAD" outer in
          let id = "REG-C84-" ^ tag ^ suffix in
          let source =
            r12_nested_search_source ~id ~outer ~step:"qq"
          in
          let label = id in
          let want =
            if suffix = "" then def_expect else "REFUSE"
          in
          [ (tag ^ suffix) >:: (fun _ ->
              if want = "COMPILED" then (
                require_pluc ();
                let text =
                  refusal_text_isolated ~label ~source ~budget
                in
                assert_equal "COMPILED" text
                  ~msg:(id ^ ": default control compiles");
                let uplc = compile_isolated ~label ~source ~budget in
                let status, out = eval_uplc uplc "(con unit ())" in
                assert_bool
                  (Printf.sprintf "%s: expected ACCEPT, got %d" id status)
                  (status = 0);
                assert_equal "(program 1.1.0 (con integer 0))" (first_line out)
                  ~msg:(id ^ ": value"))
              else (
                ignore expect;
                let text =
                  refusal_text_isolated ~label ~source ~budget
                in
                let ref_idx =
                  index_of ~label source "VARYING qq" + 8
                in
                let rline, rcol0 = line_col_of_index source ref_idx in
                let didx =
                  index_of ~label source "VARYING QQ FROM" + 8
                in
                let dline, dcol0 = line_col_of_index source didx in
                let expected =
                  Printf.sprintf
                    "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                     you mean QQ (declared at %d:%d)? Names are \
                     case-sensitive."
                    label rline (rcol0 + 1) dline (dcol0 + 1)
                in
                assert_equal expected text
                  ~msg:(Printf.sprintf "%s: P-scope binding, not MAIN" label))) ])
        [ ("", None, def_expect); ("-b0", Some 0, "REFUSE") ])
    [ ("qq", "REFUSE"); ("QQ", "REFUSE"); ("Z", "REFUSE") ]

(** Lane 69 r15 (review r14 B1a): a callee write that overwrites the
    caller's write on every path is reported against the callee's
    installation at default and budget-0, for the read and write
    twins. Shapes: straight-line call, live IF arm, ELSE arm,
    guaranteed TEST AFTER loop, three-deep with a live-IF leaf; a
    dead IF arm never binds. *)
let r15_b1a_source ~id ~useline ~para =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           COMPUTE QQ = 0.\n"
  ^ "           PERFORM P.\n"
  ^ "           PERFORM P.\n"
  ^ useline
  ^ "           GOBACK RETURNING L.\n"
  ^ para
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r15_b1a_shapes =
  [
    ( "R15-B1A-PLAIN",
      "           COMPUTE L = qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           COMPUTE QQ = 2.\n",
      "COMPUTE L = qq",
      12,
      "COMPUTE QQ = 2.",
      8 );
    ( "R15-B1A-LIVEIF",
      "           COMPUTE L = qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           IF 1 = 1 COMPUTE QQ = 2 END-IF.\n",
      "COMPUTE L = qq",
      12,
      "COMPUTE QQ = 2",
      8 );
    ( "R15-B1A-ELSE",
      "           COMPUTE L = qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 5 ELSE COMPUTE QQ = 2 END-IF.\n",
      "COMPUTE L = qq",
      12,
      "ELSE COMPUTE QQ = 2",
      13 );
    ( "R15-B1A-POSTUNTIL",
      "           COMPUTE L = qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n"
      ^ "           COMPUTE QQ = 2\n"
      ^ "           END-PERFORM.\n",
      "COMPUTE L = qq",
      12,
      "COMPUTE QQ = 2",
      8 );
    ( "R15-B1A-DEEP3",
      "           COMPUTE L = qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           COMPUTE QQ = 2.\n"
      ^ "           PERFORM S.\n"
      ^ "       S.\n"
      ^ "           IF 1 = 1 COMPUTE QQ = 3 END-IF.\n",
      "COMPUTE L = qq",
      12,
      "COMPUTE QQ = 3",
      8 );
    ( "R15-B1A-DEADIF",
      "           COMPUTE L = qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 9 END-IF.\n",
      "COMPUTE L = qq",
      12,
      "COMPUTE QQ = 1.",
      8 );
  ]

let r15_b1a_write_shapes =
  [
    ( "R15-B1A-PLAIN-WRITE",
      "           MOVE 9 TO qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           COMPUTE QQ = 2.\n",
      "MOVE 9 TO qq",
      10,
      "COMPUTE QQ = 2.",
      8 );
    ( "R15-B1A-DEEP3-WRITE",
      "           MOVE 9 TO qq.\n",
      "       P.\n"
      ^ "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R.\n"
      ^ "       R.\n"
      ^ "           COMPUTE QQ = 2.\n"
      ^ "           PERFORM S.\n"
      ^ "       S.\n"
      ^ "           IF 1 = 1 COMPUTE QQ = 3 END-IF.\n",
      "MOVE 9 TO qq",
      10,
      "COMPUTE QQ = 3",
      8 );
  ]

let r15_b1a_cells =
  List.concat_map
    (fun (tag, useline, para, ref_needle, ref_offset, bind_needle,
          bind_offset) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = r15_b1a_source ~id ~useline ~para in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              let ref_idx = index_of ~label source ref_needle + ref_offset in
              let rline, rcol0 = line_col_of_index source ref_idx in
              let didx = index_of ~label source bind_needle + bind_offset in
              let dline, dcol0 = line_col_of_index source didx in
              let expected =
                Printf.sprintf
                  "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                   you mean QQ (declared at %d:%d)? Names are \
                   case-sensitive."
                  label rline (rcol0 + 1) dline (dcol0 + 1)
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: callee reaching install" label)))
        [ ("", None); ("-b0", Some 0) ])
    (r15_b1a_shapes @ r15_b1a_write_shapes)

(** Lane 69 r15 (review r14 B1b): `n TIMES` loops record reaching
    installations. A literal count of at least 1 runs the body (the
    body write wins); a literal count below 1 never runs it (the
    pre-loop write wins); a runtime count takes the deterministic
    body choice; an out-of-line call body establishes the callee's
    write. Read twins at default and budget-0. *)
let r15_times_source ~id ~ws_extra ~useline ~pbody ~rbody =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ ws_extra
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           COMPUTE QQ = 0.\n"
  ^ "           PERFORM P.\n"
  ^ "           PERFORM P.\n"
  ^ useline
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ pbody
  ^ "       R.\n"
  ^ rbody
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r15_times_shapes =
  [
    ( "R15-TIMES-DIRECT",
      "",
      "           COMPUTE L = qq.\n",
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 1",
      8 );
    ( "R15-TIMES-ONE",
      "",
      "           COMPUTE L = qq.\n",
      "           PERFORM R.\n"
      ^ "           PERFORM 1 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 1",
      8 );
    ( "R15-TIMES-ZERO",
      "",
      "           COMPUTE L = qq.\n",
      "           PERFORM R.\n"
      ^ "           PERFORM 0 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2.",
      8 );
    ( "R15-TIMES-RUNTIME",
      "       01 N PIC 9 VALUE 2.\n",
      "           COMPUTE L = qq.\n",
      "           PERFORM R.\n"
      ^ "           PERFORM N TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 1",
      8 );
    ( "R15-TIMES-NOR",
      "",
      "           COMPUTE L = qq.\n",
      "           PERFORM 2 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 1",
      8 );
    ( "R15-TIMES-OUTLINE",
      "",
      "           COMPUTE L = qq.\n",
      "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM R 2 TIMES.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2.",
      8 );
  ]

let r15_times_cells =
  List.concat_map
    (fun (tag, ws_extra, useline, pbody, rbody, bind_needle, bind_offset) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source =
            r15_times_source ~id ~ws_extra ~useline ~pbody ~rbody
          in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text =
                refusal_text_isolated ~label ~source ~budget
              in
              let ref_idx =
                index_of ~label source "COMPUTE L = qq" + 12
              in
              let rline, rcol0 = line_col_of_index source ref_idx in
              let didx = index_of ~label source bind_needle + bind_offset in
              let dline, dcol0 = line_col_of_index source didx in
              let expected =
                Printf.sprintf
                  "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                   you mean QQ (declared at %d:%d)? Names are \
                   case-sensitive."
                  label rline (rcol0 + 1) dline (dcol0 + 1)
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: TIMES reaching install" label)))
        [ ("", None); ("-b0", Some 0) ])
    r15_times_shapes

(** Lane 69 r15 (review r14 B1b): the exact TIMES twins compile at
    both budgets with the body's value. *)
let r15_times_exact_cells =
  List.concat_map
    (fun (tag, ws_extra, pbody, rbody, value) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source =
            r15_times_source ~id ~ws_extra
              ~useline:"           COMPUTE L = QQ.\n"
              ~pbody ~rbody
          in
          (tag ^ suffix) >:: (fun _ ->
              require_pluc ();
              let text =
                refusal_text_isolated ~label:id ~source ~budget
              in
              assert_equal "COMPILED" text
                ~msg:(id ^ ": exact TIMES twin compiles");
              let uplc = compile_isolated ~label:id ~source ~budget in
              let status, out = eval_uplc uplc "(con unit ())" in
              assert_bool
                (Printf.sprintf "%s: expected ACCEPT, got %d" id status)
                (status = 0);
              assert_equal value (first_line out) ~msg:(id ^ ": value")))
        [ ("", None); ("-b0", Some 0) ])
    [
      ( "R15-TIMES-DIRECT-EXACT",
        "",
        "           PERFORM R.\n"
        ^ "           PERFORM 2 TIMES\n"
        ^ "           COMPUTE QQ = 1\n"
        ^ "           END-PERFORM.\n",
        "           COMPUTE QQ = 2.\n",
        "(program 1.1.0 (con integer 1))" );
      ( "R15-TIMES-ZERO-EXACT",
        "",
        "           PERFORM R.\n"
        ^ "           PERFORM 0 TIMES\n"
        ^ "           COMPUTE QQ = 1\n"
        ^ "           END-PERFORM.\n",
        "           COMPUTE QQ = 2.\n",
        "(program 1.1.0 (con integer 2))" );
      ( "R15-TIMES-OUTLINE-EXACT",
        "",
        "           COMPUTE QQ = 1.\n"
        ^ "           PERFORM R 2 TIMES.\n",
        "           COMPUTE QQ = 2.\n",
        "(program 1.1.0 (con integer 2))" );
    ]

(** Lane 69 r15 (review r14 B2): an exact-spelled undeclared VARYING
    counter read in a performed paragraph compiles with BASE's value
    when MAIN writes the name; without MAIN's write the shared route
    refuses located (never a backend crash) without framing the exact
    spelling as a misspelling of itself. *)
let r15_b2_source ~id ~main ~sbody =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ main
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
  ^ "           PERFORM S\n"
  ^ "           END-PERFORM.\n"
  ^ "       S.\n"
  ^ sbody
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r15_b2_exact_cells =
  List.concat_map
    (fun (tag, main, sbody, value) ->
      List.map
        (fun (suffix, budget) ->
          let id = "REG-C84-" ^ tag ^ suffix in
          let source = r15_b2_source ~id ~main ~sbody in
          (tag ^ suffix) >:: (fun _ ->
              require_pluc ();
              let text =
                refusal_text_isolated ~label:id ~source ~budget
              in
              assert_equal "COMPILED" text
                ~msg:(id ^ ": exact counter read compiles");
              let uplc = compile_isolated ~label:id ~source ~budget in
              let status, out = eval_uplc uplc "(con unit ())" in
              assert_bool
                (Printf.sprintf "%s: expected ACCEPT, got %d" id status)
                (status = 0);
              assert_equal value (first_line out) ~msg:(id ^ ": value")))
        [ ("", None); ("-b0", Some 0) ])
    [
      ( "R15-B2-PLAIN-MAINQQ",
        "           COMPUTE QQ = 0.\n"
        ^ "           PERFORM P.\n"
        ^ "           PERFORM P.\n",
        "           COMPUTE L = QQ.\n",
        "(program 1.1.0 (con integer 1))" );
      ( "R15-B2-SEARCH-MAINQQ",
        "           COMPUTE QQ = 0.\n"
        ^ "           PERFORM P.\n"
        ^ "           PERFORM P.\n",
        "           SEARCH ALL T\n"
        ^ "               WHEN T(T_IDX) = 7 COMPUTE L = QQ\n"
        ^ "           END-SEARCH.\n",
        "(program 1.1.0 (con integer 1))" );
    ]

(** Lane 69 r15 (review r14 B2): without MAIN's write the exact
    counter read compiles at default with BASE's value. *)
let r15_b2_nomain_default =
  ("R15-B2-PLAIN-NOMAIN-default" >:: fun _ ->
    let label = "REG-C84-R15-B2-PLAIN-NOMAIN-default" in
    let source =
      r15_b2_source ~id:label
        ~main:("           PERFORM P.\n" ^ "           PERFORM P.\n")
        ~sbody:"           COMPUTE L = QQ.\n"
    in
    require_pluc ();
    let text = refusal_text_isolated ~label ~source ~budget:None in
    assert_equal "COMPILED" text ~msg:(label ^ ": default compiles");
    let uplc = compile_isolated ~label ~source ~budget:None in
    let status, out = eval_uplc uplc "(con unit ())" in
    assert_bool
      (Printf.sprintf "%s: expected ACCEPT, got %d" label status)
      (status = 0);
    assert_equal "(program 1.1.0 (con integer 1))" (first_line out)
      ~msg:(label ^ ": value"))

(** Lane 69 r20 (controller decision, rules 2-3): without MAIN's
    write the exact counter read compiles at default with BASE's
    value (cell above) and dies at budget-0 where BASE dies — now
    with the located free-variable error.
    Lane 69 r21 (R20-B3): the validator carries the read's own span,
    so the pin names the orphaned loop-condition read (`UNTIL QQ` in
    P) rather than the caller's `PERFORM P` statement span. *)
let r15_b2_nomain_bad =
  ("R15-B2-PLAIN-NOMAIN-b0" >:: fun _ ->
    let label = "REG-C84-R15-B2-PLAIN-NOMAIN-b0" in
    let source =
      r15_b2_source ~id:label
        ~main:("           PERFORM P.\n" ^ "           PERFORM P.\n")
        ~sbody:"           COMPUTE L = QQ.\n"
    in
    let text = refusal_text_isolated ~label ~source ~budget:(Some 0) in
    let ref_idx = index_of ~label source "UNTIL QQ" + 6 in
    let rline, rcol0 = line_col_of_index source ref_idx in
    let expected =
      Printf.sprintf
        "%s.cabol:%d:%d: error: [BE-CPS-WF] QQ is read where no \
         declaration or loop counter reaches it"
        label rline (rcol0 + 1)
    in
    assert_bool
      (Printf.sprintf "%s: located free-variable refusal, got %s" label
         text)
      (contains_sub expected text))

(** Lane 69 r17 (review r15 B1): a loop body writing the name only in
    a literal-dead arm changes nothing — the reaching pre-loop
    installation answers on the default and budget-0 routes (default
    used to name MAIN's stale write). All loop kinds, read and write
    twins reusing [r15_times_source].
    Lane 69 r18 (review r17 B1): the TIMES exit-continuation prune —
    a dead-only TIMES body establishes nothing even when the kernel
    embeds the post-loop continuation (paragraph performed twice), so
    the no-R write twin now refuses at default exactly as at b0 (it
    used to settle silently against its own install). *)
let r17_b1_loops =
  [
    ( "TIMES",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "TIMES-N",
      "       01 N PIC 9 VALUE 2.\n",
      "           PERFORM R.\n"
      ^ "           PERFORM N TIMES\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "TIMES-0",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM 0 TIMES\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "POST-UNTIL",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "PRE-UNTIL",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM UNTIL QQ > 0\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "POST-VARY",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 1\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "PRE-VARY",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 2",
      8 );
    ( "PWRITE",
      "",
      "           COMPUTE QQ = 1.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           CONTINUE.\n",
      "COMPUTE QQ = 1",
      8 );
    ( "LIVE-DEAD",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 3 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 1",
      8 );
    (* Unknown-guard control: the live unknown arm's write wins at
       both pins (the documented unknown-branch rule, untouched). *)
    ( "UNK",
      "",
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           IF L = 0 COMPUTE QQ = 3 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           COMPUTE QQ = 2.\n",
      "COMPUTE QQ = 3",
      8 );
    (* Lane 69 r18 (review r17 B1): no reaching write but MAIN's,
       and no established write even in the spliced continuation —
       both pins name it for reads and writes alike. *)
    ( "NOR",
      "",
      "           PERFORM 2 TIMES\n"
      ^ "           IF 1 = 2 COMPUTE QQ = 1 END-IF\n"
      ^ "           END-PERFORM.\n",
      "           CONTINUE.\n",
      "COMPUTE QQ = 0",
      8 );
  ]

let r17_b1_cells =
  List.concat_map
    (fun (loop, ws_extra, pbody, rbody, bind_needle, bind_offset) ->
      let uses =
        [
          ("READ", "           COMPUTE L = qq.\n", "COMPUTE L = qq", 12);
          ("WRITE", "           MOVE 9 TO qq.\n", "MOVE 9 TO qq", 10);
        ]
      in
      List.concat_map
        (fun (use, useline, ref_needle, ref_offset) ->
          List.map
            (fun (suffix, budget) ->
              let tag = "R17-B1-" ^ loop ^ "-" ^ use in
              let id = "REG-C84-" ^ tag ^ suffix in
              let source =
                r15_times_source ~id ~ws_extra ~useline ~pbody ~rbody
              in
              let label = id in
              (tag ^ suffix) >:: (fun _ ->
                  let text =
                    refusal_text_isolated ~label ~source ~budget
                  in
                  let ref_idx =
                    index_of ~label source ref_needle + ref_offset
                  in
                  let rline, rcol0 = line_col_of_index source ref_idx in
                  let didx =
                    index_of ~label source bind_needle + bind_offset
                  in
                  let dline, dcol0 = line_col_of_index source didx in
                  let expected =
                    Printf.sprintf
                      "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                       you mean QQ (declared at %d:%d)? Names are \
                       case-sensitive."
                      label rline (rcol0 + 1) dline (dcol0 + 1)
                  in
                  assert_equal expected text
                    ~msg:
                      (Printf.sprintf "%s: dead-arm loop reaching install"
                         label)))
            [ ("", None); ("-b0", Some 0) ])
        uses)
    r17_b1_loops

(** Lane 69 r17 (review r15 B2): an EXIT PERFORM inside a loop hides
    the mixed-case use from CBL-84 at the default route (the read
    crashed with BE-CPS-WF, the MOVE silently compiled) while the
    budget-0 route refused. The loop-exit join's accumulator
    parameters carry no binder tag, and the join's body is visited
    before its argument — untagged parameters now fill from the
    recorded loop post-state (established names from the body's
    installs, others from the reaching pre-loop install the B1
    refresh records). Every loop kind, read and write twins; the
    in-P read stays default-only (its budget-0 refusal is the
    pre-existing may-halt, identical on BASE). *)
let r17_b2_source ~id ~performs ~useline ~ploop ~rbody =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           COMPUTE QQ = 0.\n"
  ^ performs ^ useline
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ ploop
  ^ "       R.\n"
  ^ rbody
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r17_b2_main_source ~id ~useline ~mloop =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN-LOGIC.\n"
  ^ "           COMPUTE QQ = 0.\n"
  ^ mloop ^ useline
  ^ "           GOBACK RETURNING L.\n"
  ^ "       P.\n"
  ^ "           CONTINUE.\n"
  ^ "       R.\n"
  ^ "           CONTINUE.\n"
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r17_b2_performs = "           PERFORM P.\n           PERFORM P.\n"
let r17_b2_single = "           PERFORM P.\n"
let r17_b2_rbody = "           COMPUTE QQ = 2.\n"
let r17_b2_nobody = "           CONTINUE.\n"

let r17_b2_loops =
  [
    ( "TIMES2",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "LIT1-AFTER",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM 1 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "LIT1-BEFORE",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM 1 TIMES\n"
      ^ "           IF 1 = 1 EXIT PERFORM END-IF\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 2",
      8 );
    ( "POST-UNTIL",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM WITH TEST AFTER UNTIL 1 = 1\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "PRE-UNTIL",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM UNTIL QQ > 0\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "POST-VARY",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 1\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "PRE-VARY",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "UNK",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           IF L = 0 EXIT PERFORM END-IF\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
    ( "SINGLE",
      r17_b2_single,
      "           PERFORM 2 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM\n"
      ^ "           END-PERFORM.\n",
      r17_b2_nobody,
      "COMPUTE QQ = 1",
      8 );
    (* EXIT CYCLE control: the cycle join never hid the use. *)
    ( "CYCLE",
      r17_b2_performs,
      "           PERFORM R.\n"
      ^ "           PERFORM 2 TIMES\n"
      ^ "           COMPUTE QQ = 1\n"
      ^ "           EXIT PERFORM CYCLE\n"
      ^ "           END-PERFORM.\n",
      r17_b2_rbody,
      "COMPUTE QQ = 1",
      8 );
  ]

let r17_b2_cells =
  List.concat_map
    (fun (loop, performs, ploop, rbody, bind_needle, bind_offset) ->
      List.concat_map
        (fun (use, useline, ref_needle, ref_offset) ->
          List.map
            (fun (suffix, budget) ->
              let tag = "R17-B2-" ^ loop ^ "-" ^ use in
              let id = "REG-C84-" ^ tag ^ suffix in
              let source =
                r17_b2_source ~id ~performs ~useline ~ploop ~rbody
              in
              let label = id in
              (tag ^ suffix) >:: (fun _ ->
                  let text =
                    refusal_text_isolated ~label ~source ~budget
                  in
                  let ref_idx =
                    index_of ~label source ref_needle + ref_offset
                  in
                  let rline, rcol0 = line_col_of_index source ref_idx in
                  let didx =
                    index_of ~label source bind_needle + bind_offset
                  in
                  let dline, dcol0 = line_col_of_index source didx in
                  let expected =
                    Printf.sprintf
                      "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                       you mean QQ (declared at %d:%d)? Names are \
                       case-sensitive."
                      label rline (rcol0 + 1) dline (dcol0 + 1)
                  in
                  assert_equal expected text
                    ~msg:
                      (Printf.sprintf "%s: exit-loop reaching install" label)))
            [ ("", None); ("-b0", Some 0) ])
        [
          ("READ", "           COMPUTE L = qq.\n", "COMPUTE L = qq", 12);
          ("WRITE", "           MOVE 9 TO qq.\n", "MOVE 9 TO qq", 10);
        ])
    r17_b2_loops

(** Lane 69 r17 (review r15 B2, loop-in-MAIN and in-P reads): the
    same exit-join coverage with the loop inline in MAIN, plus the
    read after the loop inside the performed paragraph (default
    route only — budget 0 keeps the pre-existing may-halt, identical
    on BASE). *)
let r17_b2_extra_cells =
  List.concat
    [
      List.map
        (fun (suffix, budget) ->
          let tag = "R17-B2-MAIN-READ" in
          let id = "REG-C84-" ^ tag ^ suffix in
          let source =
            r17_b2_main_source ~id
              ~useline:"           COMPUTE L = qq.\n"
              ~mloop:
                ("           PERFORM 2 TIMES\n"
                ^ "           COMPUTE QQ = 1\n"
                ^ "           EXIT PERFORM\n"
                ^ "           END-PERFORM.\n")
          in
          let label = id in
          (tag ^ suffix) >:: (fun _ ->
              let text = refusal_text_isolated ~label ~source ~budget in
              let ref_idx = index_of ~label source "COMPUTE L = qq" + 12 in
              let rline, rcol0 = line_col_of_index source ref_idx in
              let didx = index_of ~label source "COMPUTE QQ = 1" + 8 in
              let dline, dcol0 = line_col_of_index source didx in
              let expected =
                Printf.sprintf
                  "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did \
                   you mean QQ (declared at %d:%d)? Names are \
                   case-sensitive."
                  label rline (rcol0 + 1) dline (dcol0 + 1)
              in
              assert_equal expected text
                ~msg:(Printf.sprintf "%s: exit-loop reaching install" label)))
        [ ("", None); ("-b0", Some 0) ];
      [
        ("R17-B2-READ-IN-P" >:: fun _ ->
          let id = "REG-C84-R17-B2-READ-IN-P" in
          let source =
            r17_b2_source ~id ~performs:r17_b2_performs
              ~useline:""
              ~ploop:
                ("           PERFORM R.\n"
                ^ "           PERFORM 2 TIMES\n"
                ^ "           COMPUTE QQ = 1\n"
                ^ "           EXIT PERFORM\n"
                ^ "           END-PERFORM.\n"
                ^ "           COMPUTE L = qq.\n")
              ~rbody:r17_b2_rbody
          in
          let label = id in
          let text = refusal_text_isolated ~label ~source ~budget:None in
          let ref_idx = index_of ~label source "COMPUTE L = qq" + 12 in
          let rline, rcol0 = line_col_of_index source ref_idx in
          let didx = index_of ~label source "COMPUTE QQ = 1" + 8 in
          let dline, dcol0 = line_col_of_index source didx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] qq is not declared; did you \
               mean QQ (declared at %d:%d)? Names are case-sensitive."
              label rline (rcol0 + 1) dline (dcol0 + 1)
          in
          assert_equal expected text
            ~msg:(label ^ ": exit-loop in-paragraph read"));
      ];
    ]

(** Lane 69 r17 (review r15 B3): the 2026-11-12 "new counter" is
    refused by its own exact spelling outside the loop statement when
    a WORKING-STORAGE item differs only by case — while BASE compiles
    (values 2/1). The counter's exact spelling resolves to the
    counter wherever the flow carries it: after the loop in the same
    paragraph or a straight-line caller, and in a performed paragraph
    wherever it sits in source order (before, between, after) or
    transitively under the loop — while NO WS item of that name is
    declared in any case (the new-counter rule). Uses the flow cannot
    carry the counter to (before any PERFORM, under a conditional
    PERFORM, via a transitive caller) refuse located CBL-84 naming
    the WS item — where BASE crashes unlocated.
    Lane 69 r21 (controller correction 2026-11-12, second sentence):
    with a WS item declared in any case, `PERFORM VARYING QQ` is a
    case-only REFERENCE to the declared item, so every declared
    shape below refuses CBL-84 at the VARYING operand (the pre-pass
    reports the first case-only reference; the flow-carried reads
    after the loop settle silently). The b0 route matches BASE values
    everywhere BASE compiles, improving three BASE b0 crashes to the
    default route's value. *)
let r17_b3_source ~id ~ws ~paras =
  "       IDENTIFICATION DIVISION.\n"
  ^ Printf.sprintf "       CONTRACT-ID. %s.\n" id
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ ws
  ^ "       PROCEDURE DIVISION.\n"
  ^ paras
  ^ Printf.sprintf "       END CONTRACT %s.\n" id

let r17_b3_ws_qq = "       01 qq PIC 9 VALUE 5.\n"
let r17_b3_ws_QQ = "       01 QQ PIC 9 VALUE 5.\n"
let r17_b3_ws_none = ""

let r17_b3_main_inline =
  "       MAIN-LOGIC.\n"
  ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
  ^ "           CONTINUE\n"
  ^ "           END-PERFORM.\n"
  ^ "           COMPUTE L = QQ.\n"
  ^ "           GOBACK RETURNING L.\n"

let r17_b3_p_continue = "       P.\n" ^ "           CONTINUE.\n"

let r17_b3_value_cell ~tag ~ws ~paras ~value (suffix, budget) =
  let id = "REG-C84-" ^ tag ^ suffix in
  let source = r17_b3_source ~id ~ws ~paras in
  (tag ^ suffix) >:: (fun _ ->
      require_pluc ();
      let text = refusal_text_isolated ~label:id ~source ~budget in
      assert_equal "COMPILED" text ~msg:(id ^ ": counter read compiles");
      let uplc = compile_isolated ~label:id ~source ~budget in
      let status, out = eval_uplc uplc "(con unit ())" in
      assert_bool
        (Printf.sprintf "%s: expected ACCEPT, got %d" id status)
        (status = 0);
      assert_equal value (first_line out) ~msg:(id ^ ": value"))

let r17_b3_bad_cell ~tag ~ws ~paras (suffix, budget) =
  let id = "REG-C84-" ^ tag ^ suffix in
  let source = r17_b3_source ~id ~ws ~paras in
  let label = id in
  (tag ^ suffix) >:: (fun _ ->
      let text = refusal_text_isolated ~label ~source ~budget in
      let ref_idx = index_of ~label source "COMPUTE L = QQ" + 12 in
      let rline, rcol0 = line_col_of_index source ref_idx in
      let didx = index_of ~label source "01 qq" + 3 in
      let dline, dcol0 = line_col_of_index source didx in
      let expected =
        Printf.sprintf
          "%s.cabol:%d:%d: error: [CBL-84] QQ is not declared; did you mean \
           qq (declared at %d:%d)? Names are case-sensitive."
          label rline (rcol0 + 1) dline (dcol0 + 1)
      in
      assert_equal expected text
        ~msg:(label ^ ": unreached counter refuses located"))

(** Lane 69 r21 (controller correction 2026-11-12): with the WS item
    declared, the VARYING operand itself is the case-only reference,
    so these cells pin the CBL-84 refusal at the VARYING operand
    (naming the declared spelling) rather than a value. [varying] is
    the VARYING-operand needle (e.g. "VARYING QQ"), [varying_off] its
    offset to the operand, [decl] the declaration needle ("01 qq" /
    "01 QQ"). *)
let r17_b3_varying_cell ~tag ~ws ~paras ~varying ~varying_off ~ref_name
    ~decl_name ~decl (suffix, budget) =
  let id = "REG-C84-" ^ tag ^ suffix in
  let source = r17_b3_source ~id ~ws ~paras in
  let label = id in
  (tag ^ suffix) >:: (fun _ ->
      let text = refusal_text_isolated ~label ~source ~budget in
      let ref_idx = index_of ~label source varying + varying_off in
      let rline, rcol0 = line_col_of_index source ref_idx in
      let didx = index_of ~label source decl + 3 in
      let dline, dcol0 = line_col_of_index source didx in
      let expected =
        Printf.sprintf
          "%s.cabol:%d:%d: error: [CBL-84] %s is not declared; did you mean \
           %s (declared at %d:%d)? Names are case-sensitive."
          label rline (rcol0 + 1) ref_name decl_name dline (dcol0 + 1)
      in
      assert_equal expected text
        ~msg:(label ^ ": VARYING over declared item refuses located"))

let r17_b3_budgets = [ ("", None); ("-b0", Some 0) ]

let r17_b3_cells =
  List.concat
    [
      (* Loop inline in MAIN over declared `01 qq`: the VARYING QQ
         operand itself refuses (controller correction 2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-MAIN-AFTER" ~ws:r17_b3_ws_qq
           ~paras:(r17_b3_main_inline ^ r17_b3_p_continue)
           ~varying:"VARYING QQ" ~varying_off:8 ~ref_name:"QQ"
           ~decl_name:"qq" ~decl:"01 qq")
        r17_b3_budgets;
      (* Loop in P over declared `01 qq`: the VARYING QQ operand
         itself refuses (controller correction 2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-P-AFTER" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           CONTINUE\n"
             ^ "           END-PERFORM.\n"
             ^ "           COMPUTE L = QQ.\n")
           ~varying:"VARYING QQ" ~varying_off:8 ~ref_name:"QQ"
           ~decl_name:"qq" ~decl:"01 qq")
        r17_b3_budgets;
      (* Read in S performed from the loop over declared `01 qq`:
         the VARYING QQ operand itself refuses (controller correction
         2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-S-SINGLE" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           PERFORM S\n"
             ^ "           END-PERFORM.\n"
             ^ "       S.\n"
             ^ "           COMPUTE L = QQ.\n")
           ~varying:"VARYING QQ" ~varying_off:8 ~ref_name:"QQ"
           ~decl_name:"qq" ~decl:"01 qq")
        r17_b3_budgets;
      (* Read in S performed twice from the loop over declared `01
         qq`: the VARYING QQ operand itself refuses (controller
         correction 2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-S-DOUBLE" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           PERFORM S\n"
             ^ "           END-PERFORM.\n"
             ^ "       S.\n"
             ^ "           COMPUTE L = QQ.\n")
           ~varying:"VARYING QQ" ~varying_off:8 ~ref_name:"QQ"
           ~decl_name:"qq" ~decl:"01 qq")
        [ ("", None) ];
      (* Mirror spellings (01 QQ, VARYING qq, read qq in S): the
         VARYING qq operand itself refuses (controller correction
         2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-MIRROR" ~ws:r17_b3_ws_QQ
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING qq FROM 1 BY 1 UNTIL qq > 1\n"
             ^ "           PERFORM S\n"
             ^ "           END-PERFORM.\n"
             ^ "       S.\n"
             ^ "           COMPUTE L = qq.\n")
           ~varying:"VARYING qq" ~varying_off:8 ~ref_name:"qq"
           ~decl_name:"QQ" ~decl:"01 QQ")
        r17_b3_budgets;
      (* Performed paragraph textually before the loop over declared
         `01 qq`: the VARYING QQ operand itself refuses (controller
         correction 2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-S-BEFORE" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       S.\n"
             ^ "           COMPUTE L = QQ.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           PERFORM S\n"
             ^ "           END-PERFORM.\n")
           ~varying:"VARYING QQ" ~varying_off:8 ~ref_name:"QQ"
           ~decl_name:"qq" ~decl:"01 qq")
        r17_b3_budgets;
      (* Performed paragraph reached transitively under the loop
         over declared `01 qq` (loop performs Q, Q performs S): the
         VARYING QQ operand itself refuses (controller correction
         2026-11-12). *)
      List.map
        (r17_b3_varying_cell ~tag:"R17-B3-S-UNDER" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           PERFORM Q\n"
             ^ "           END-PERFORM.\n"
             ^ "       Q.\n"
             ^ "           PERFORM S.\n"
             ^ "       S.\n"
             ^ "           COMPUTE L = QQ.\n")
           ~varying:"VARYING QQ" ~varying_off:8 ~ref_name:"QQ"
           ~decl_name:"qq" ~decl:"01 qq")
        r17_b3_budgets;
      (* No WS item at all, read after the loop in P: value 2 (BASE
         default; BASE b0 crashes — HEAD improves). *)
      List.map
        (r17_b3_value_cell ~tag:"R17-B3-UNDECL-AFTER" ~ws:r17_b3_ws_none
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           CONTINUE\n"
             ^ "           END-PERFORM.\n"
             ^ "           COMPUTE L = QQ.\n")
           ~value:"(program 1.1.0 (con integer 2))")
        r17_b3_budgets;
      (* The flow cannot carry the counter here: a read before any
         PERFORM, under a conditional PERFORM, or via a transitive
         caller refuses located (BASE crashes unlocated on all
         three). *)
      List.map
        (r17_b3_bad_cell ~tag:"R17-B3-BEFORE-LOOP" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           COMPUTE L = QQ.\n"
             ^ "           PERFORM P.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           CONTINUE\n"
             ^ "           END-PERFORM.\n"))
        r17_b3_budgets;
      List.map
        (r17_b3_bad_cell ~tag:"R17-B3-COND-PERFORM" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           IF L = 0 PERFORM P END-IF.\n"
             ^ "           COMPUTE L = QQ.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           CONTINUE\n"
             ^ "           END-PERFORM.\n"))
        r17_b3_budgets;
      List.map
        (r17_b3_bad_cell ~tag:"R17-B3-TRANSITIVE-CALLER" ~ws:r17_b3_ws_qq
           ~paras:
             ("       MAIN-LOGIC.\n"
             ^ "           PERFORM R.\n"
             ^ "           COMPUTE L = QQ.\n"
             ^ "           GOBACK RETURNING L.\n"
             ^ "       R.\n"
             ^ "           PERFORM P.\n"
             ^ "       P.\n"
             ^ "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
             ^ "           CONTINUE\n"
             ^ "           END-PERFORM.\n"))
        r17_b3_budgets;
    ]

(** Lane 69 r18 (a), re-pinned in r20 (controller decision): reads
    after the paragraph or range returns — a straight-line read, a
    THRU use, a second loop, an unperformed paragraph.
    With `[01 qq]` declared the read is case-only against a reachable
    declaration and refuses located `CBL-84` naming it (rule 1; the
    r18 counter candidate is gone under rule 2). Without a
    declaration the read is exact: the name checker stays silent and
    the lowering dies where BASE dies — with the located free-
    variable error (rule 3), since the read is live (`COMPUTE L =
    QQ`, `L` returned). Compiling shapes (flow-carried exact uses,
    exact writes) are untouched: the check settles them silently as
    today. *)
let r18a_header ws_extra =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. PROBE.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 L PIC 9(3) VALUE 0.\n"
  ^ "       01 T PIC 9 OCCURS 2 TIMES VALUE 7.\n"
  ^ ws_extra
  ^ "       PROCEDURE DIVISION.\n"

let r18a_loop =
  "           PERFORM VARYING QQ FROM 1 BY 1 UNTIL QQ > 1\n"
  ^ "           CONTINUE\n"
  ^ "           END-PERFORM.\n"

let r18a_bodies =
  [
    ( "after",
      "       MAIN-LOGIC.\n"
      ^ "           PERFORM P.\n"
      ^ "           COMPUTE L = QQ.\n"
      ^ "           GOBACK RETURNING L.\n"
      ^ "       P.\n"
      ^ r18a_loop );
    ( "thru",
      "       MAIN-LOGIC.\n"
      ^ "           PERFORM P THRU S.\n"
      ^ "           COMPUTE L = QQ.\n"
      ^ "           GOBACK RETURNING L.\n"
      ^ "       P.\n"
      ^ r18a_loop
      ^ "       S.\n"
      ^ "           CONTINUE.\n" );
    ( "safter",
      "       MAIN-LOGIC.\n"
      ^ "           PERFORM P.\n"
      ^ "           PERFORM S.\n"
      ^ "           GOBACK RETURNING L.\n"
      ^ "       P.\n"
      ^ r18a_loop
      ^ "       S.\n"
      ^ "           COMPUTE L = QQ.\n" );
    ( "twoloop",
      "       MAIN-LOGIC.\n"
      ^ "           PERFORM P.\n"
      ^ "           PERFORM P2.\n"
      ^ "           COMPUTE L = QQ.\n"
      ^ "           GOBACK RETURNING L.\n"
      ^ "       P.\n"
      ^ r18a_loop
      ^ "       P2.\n"
      ^ "           PERFORM VARYING QQ FROM 3 BY 1 UNTIL QQ > 4\n"
      ^ "           CONTINUE\n"
      ^ "           END-PERFORM.\n" );
  ]

let r18a_cells =
  let budgets = [ ("", None); ("-b0", Some 0) ] in
  List.concat_map
    (fun (shape, pbody) ->
      List.concat_map
        (fun (ws_tag, ws_extra) ->
          List.map
            (fun (suffix, budget) ->
              let tag =
                "R18A-" ^ shape ^ "-"
                ^ (if ws_tag = "ws" then "ws" else "nows")
              in
              let id = "REG-C84-" ^ tag ^ suffix in
              let source =
                r18a_header ws_extra ^ pbody ^ "       END CONTRACT " ^ id
                ^ ".\n"
              in
              let label = id in
              (tag ^ suffix) >:: (fun _ ->
                  let text =
                    refusal_text_isolated ~label ~source ~budget
                  in
                  match ws_tag with
                  | "ws" ->
                      (* Lane 69 r20 (controller decision, rule 1):
                         case-only against the reachable `01 qq`
                         declaration — the counter candidate is gone
                         (rule 2), so the declaration is named.
                         Lane 69 r21 (controller correction
                         2026-11-12): `PERFORM VARYING QQ` over the
                         declared item is itself the case-only
                         reference, so the refusal sits at the VARYING
                         operand (the first `VARYING QQ`, P's loop);
                         the straight-line `COMPUTE L = QQ` reads
                         settle against the flow-carried counter. *)
                      let ref_idx =
                        index_of ~label source "VARYING QQ" + 8
                      in
                      let rline, rcol0 =
                        line_col_of_index source ref_idx
                      in
                      let didx =
                        index_of ~label source "01 qq PIC 9 VALUE 5." + 3
                      in
                      let dline, dcol0 = line_col_of_index source didx in
                      let expected =
                        Printf.sprintf
                          "%s.cabol:%d:%d: error: [CBL-84] QQ is not \
                           declared; did you mean qq (declared at \
                           %d:%d)? Names are case-sensitive."
                          label rline (rcol0 + 1) dline (dcol0 + 1)
                      in
                      assert_equal expected text
                        ~msg:
                          (Printf.sprintf "%s: case-only names declaration"
                             label)
                  | _ ->
                      (* Lane 69 r20 (controller decision, rules 2-3):
                         exact spelling, no declaration — the name
                         checker stays silent and the lowering dies
                         where main dies, now located at the COMPUTE
                         read. *)
                      let noref_idx =
                        index_of ~label source "COMPUTE L = QQ" + 12
                      in
                      let rline, rcol0 =
                        line_col_of_index source noref_idx
                      in
                      let expected =
                        Printf.sprintf
                          "%s.cabol:%d:%d: error: [BE-CPS-WF] QQ is read \
                           where no declaration or loop counter reaches \
                           it"
                          label rline (rcol0 + 1)
                      in
                      assert_bool
                        (Printf.sprintf "%s: located free-variable refusal"
                           label)
                        (contains_sub expected text)))
            budgets)
        [ ("ws", "       01 qq PIC 9 VALUE 5.\n"); ("nows", "") ])
    r18a_bodies

(** Lane 69 r18 (b): the THRU-before-loop judgement call, pinned.
    [PERFORM P THRU S] where P reads QQ before S's VARYING QQ loop
    introduces it, with [01 qq] declared: BASE compiles with value 0
    while HEAD refuses [CBL-84] against [qq]. HEAD is correct per
    the 2026-11-11 decision (a case-only declaration reference
    refuses) supported by 2026-11-12 (the counter's scope begins at
    its introduction, so the earlier read cannot be the counter).
    The -nows twin (no declaration) compiles with value 0 on both
    compilers (pinned in [r19_nows_cells] below): the THRU splice
    confines P's write under a dead sequence binding, main's O1
    substitution drops it along with the free read, and the reader
    observes the pre-existing [L] binding (0). The write
    confinement itself is the lane-86 lost-write area, not this
    lane. *)
let r18b_cells =
  let budgets = [ ("", None); ("-b0", Some 0) ] in
  List.map
    (fun (suffix, budget) ->
      let tag = "R18B-BEFORE" in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source =
        r18a_header "       01 qq PIC 9 VALUE 5.\n"
        ^ "       MAIN-LOGIC.\n"
        ^ "           PERFORM P THRU S.\n"
        ^ "           GOBACK RETURNING L.\n"
        ^ "       P.\n"
        ^ "           COMPUTE L = QQ.\n"
        ^ "       S.\n"
        ^ r18a_loop ^ "       END CONTRACT " ^ id ^ ".\n"
      in
      let label = id in
      (tag ^ suffix) >:: (fun _ ->
          let text = refusal_text_isolated ~label ~source ~budget in
          let ref_idx = index_of ~label source "COMPUTE L = QQ" + 12 in
          let rline, rcol0 = line_col_of_index source ref_idx in
          let didx =
            index_of ~label source "01 qq PIC 9 VALUE 5." + 3
          in
          let dline, dcol0 = line_col_of_index source didx in
          let expected =
            Printf.sprintf
              "%s.cabol:%d:%d: error: [CBL-84] QQ is not declared; did \
               you mean qq (declared at %d:%d)? Names are case-sensitive."
              label rline (rcol0 + 1) dline (dcol0 + 1)
          in
          assert_equal expected text
            ~msg:(Printf.sprintf "%s: thru-use-before-loop pin" label)))
    budgets

(** Lane 69 r19 (review r18 B1), re-pinned per controller ruling
    2026-11-23 (lane 86 r20 Q1, option a): the -nows twin's read is a
    GIGO read in lane 69's DECIDED class (no declaration; the only
    counter is loop-local and before its loop), so both budgets refuse
    with lane 69's exact [BE-CPS-WF] text at the recorded read span
    (15:24) — the old value-0 pin recorded main's lucky zero and is
    superseded. The with-declaration twin above still refuses
    (rule 1). *)
let r19_nows_cells =
  let budgets = [ ("", None); ("-b0", Some 0) ] in
  List.map
    (fun (suffix, budget) ->
      let tag = "R19-NOWS" in
      let id = "REG-C84-" ^ tag ^ suffix in
      let source =
        r18a_header ""
        ^ "       MAIN-LOGIC.\n"
        ^ "           PERFORM P THRU S.\n"
        ^ "           GOBACK RETURNING L.\n"
        ^ "       P.\n"
        ^ "           COMPUTE L = QQ.\n"
        ^ "       S.\n"
        ^ r18a_loop ^ "       END CONTRACT " ^ id ^ ".\n"
      in
      let label = id in
      (tag ^ suffix)
      >:: (fun _ ->
            (* Controller ruling 2026-11-23 (lane 86 r20 Q1-a): GIGO read — lane 69's decided [BE-CPS-WF] refusal at the recorded read span, re-pinned from value 0. *)
            let text = refusal_text_isolated ~label ~source ~budget in
            (* Backend-diagnostic refusal surfaces wrapped (as in
               reg_CBL84_r21_probes' check_cell); the pinned bare
               diagnostic must appear verbatim inside. *)
            let want =
              Printf.sprintf
                "%s.cabol:15:24: error: [BE-CPS-WF] QQ is read \
                 where no declaration or loop counter reaches it"
                label
            in
            assert_bool
              (Printf.sprintf "%s: GIGO read refusal pin" label)
              (contains_sub want text)))
    budgets

let suite =
  "reg_CBL84_case_sensitive_names"
  >::: List.concat
         [
           List.concat classes;
           para_cells;
           List.concat r2_classes;
           List.concat r4_called_classes;
           r4_called_exact_cells;
           r4_called_value_cells;
           r5_conflict_cells;
           r5_shadow_compile_cells;
           r5_shadow_value_cells;
           r6_refusal_cells;
           r6_exact_cells;
           r6_new_exact_cells;
           r7_review_bad_cells;
         r7_search_shared_split;
           r7_review_exact_value_cells;
           r7_review_exact_compile_cells;
           r11_refusal_cells;
           r11_exact_cells;
           r11_file_cells;
           r12_nested_overwrite_cells;
           r12_nested_search_exact_cells;
           r12_nested_search_qq_exact_bad_cells;
           r12_nested_search_bad_cells;
           r15_b1a_cells;
           r15_times_cells;
           r15_times_exact_cells;
           r15_b2_exact_cells;
           [ r15_b2_nomain_default; r15_b2_nomain_bad ];
           List.concat using_clause_suite;
           [ "using-clause-exact" >:: test_using_clause_exact ];
           r17_b4_cells;
           r17_b1_cells;
           r17_b2_cells;
           r17_b2_extra_cells;
           r17_b3_cells;
           r18a_cells;
           r18b_cells;
           r19_nows_cells;
           call_nothing_cells;
           r2_exact_cells;
           [ "twin77" >:: test_twin77 ];
           twin83_cells;
           [
             "midnight-ok"
             >:: test_midnight_no_c84 ~label:"REG-C84-MID-OK"
                  ~counter_write:"COUNTER";
             "midnight-case-variant"
             >:: test_midnight_no_c84 ~label:"REG-C84-MID-CASE"
                  ~counter_write:"counter";
             "exact-value-default"
             >:: test_exact_value ~budget_name:"default" ~budget:None;
             "exact-value-b0"
             >:: test_exact_value ~budget_name:"b0" ~budget:(Some 0);
           ];
         ]

let () = run_test_tt_main suite
