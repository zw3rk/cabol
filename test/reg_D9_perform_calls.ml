(** reg_D9_perform_calls — DEBT-D9 hybrid PERFORM regression.

    (i) A nested multi-site PERFORM chain (MAIN -2x-> LVL-A -2x->
    LVL-B -2x-> LVL-C; LVL-A writes WS-X, read after the PERFORMs)
    that exceeds a small forced budget is compiled in-process at the
    default budget (pasted, as today) and at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] (every multi-site paragraph a
    shared function) and evaluated with the real [pluc] on PATH (fail
    closed when absent): both modes accept at WS-LIMIT 200 and reject
    at 201 with the same result payload. The byte-inequality
    assertion pins that the forced run actually took the function
    path, so the verdict parity below is not vacuous.

    (ii) CU-229 (17 paragraphs, 105 PERFORM sites, depth ~7) compiles
    end to end at -O1 inside a CPU bound justified in lode/DEBT.md
    DEBT-D9, and the emitted UPLC passes [pluc --parse-only]. The
    pasted form never finishes (transform past a 600 s cap). *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let chain_source =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. CHAIN-TEST.
       AUTHOR. "CABOL-EXAMPLES".
       DATE-WRITTEN. "2026-10-18".
       SCRIPT-PURPOSE. SPENDING.
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
      *
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-X PIC 9(5) VALUE 0.
       01 WS-Y PIC 9(5) VALUE 0.
       01 WS-Z PIC 9(5) VALUE 0.
      *
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 FILLER PIC X(1).
       05 FILLER PIC X(1).
       05 SCRIPT-INFO.

       10 INPUT-DATA.
          15 WS-LIMIT PIC 9(5).
      *
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           PERFORM LVL-A.
           PERFORM LVL-A.
           IF WS-X IS GREATER THAN OR EQUAL TO WS-LIMIT
               ACCEPT
           ELSE
               REJECT
           END-IF.
      *
       LVL-A.
           PERFORM LVL-B.
           PERFORM LVL-B.
           ADD 100 TO WS-X.
      *
       LVL-B.
           PERFORM LVL-C.
           PERFORM LVL-C.
           ADD 10 TO WS-Y.
      *
       LVL-C.
           ADD 1 TO WS-Z.
      *
       END CONTRACT CHAIN-TEST.
|}

(* WS-X after both LVL-A calls: 2 * 100 = 200. WS-LIMIT 200 accepts,
   201 rejects. *)

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "DEBT-D9 regression requires pluc on PATH; refusing to silently skip"

let compile_source ~label ~source ?check_cli level =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      let cps, _synthetic_locs =
        Cir_fixture.lower_with_locations ?check_cli program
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

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

(** Compile with [CABOL_DEBUG_PERFORM_CALL_BUDGET] set to [budget]
    in a forked child only. OUnit2 fails tests that mutate their own
    environment, so the override must never touch this process's env;
    the child writes the UPLC to a file and the parent reads it back.
    [budget=None] compiles with the ambient environment (default
    budget unless the caller exported an override, which the suite
    never does). *)
let compile_isolated ~label ~source ~budget ?check_cli level =
  let out_path = Filename.temp_file "reg_d9_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_d9_err_" ".txt" in
  match Unix.fork () with
  | 0 -> (
      try
        (match budget with
        | Some n ->
            Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
              (string_of_int n)
        | None -> ());
        let uplc = compile_source ~label ~source ?check_cli level in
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

(** Hang guard for pluc evaluation: CPU seconds via [ulimit -t], not wall
    clock. Measured eval CPU is centiseconds (user+sys round to 0.00 s on
    all three f10 artifacts), while wall stretches arbitrarily with host
    contention, so a wall-clock guard false-reds under load. 60 CPU seconds
    is thousands-fold headroom yet catches a spin as fast as the old wall
    guard did unloaded; the 600 s wall remains only as a backstop for
    stalls that burn no CPU. A hang still exits nonzero, so every
    accept/reject verdict is unchanged. *)
let eval_uplc_cpu_seconds = 60
let eval_uplc_wall_seconds = 600

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "reg_d9_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_d9_" ".out" in
      let stderr_path = Filename.temp_file "reg_d9_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "ulimit -t %d; pluc --timeout %d %s --arg %s > %s 2>%s"
                 eval_uplc_cpu_seconds eval_uplc_wall_seconds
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

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let spending_arg limit =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [Constr 0 [I %d]]]]))"
    txinfo limit

let accept_unit = "(program 1.1.0 (con unit ()))"

let test_chain_mode ~budget _ =
  require_pluc ();
  let label =
    match budget with
    | Some n -> Printf.sprintf "chain-b%d" n
    | None -> "chain-default"
  in
  let uplc =
    compile_isolated ~label ~source:chain_source ~budget Opt.O1
  in
  let accept_status, accept_out =
    eval_uplc uplc (spending_arg 200)
  in
  assert_bool
    (Printf.sprintf "%s: limit 200 accepts (status %d out %s)" label
       accept_status (String.sub accept_out 0 (min 120 (String.length accept_out))))
    (accept_status = 0);
  assert_equal ~msg:(label ^ ": accept yields unit") accept_unit
    (first_line accept_out);
  let reject_status, reject_out = eval_uplc uplc (spending_arg 201) in
  assert_bool
    (Printf.sprintf "%s: limit 201 rejects (status %d out %s)" label
       reject_status (String.sub reject_out 0 (min 120 (String.length reject_out))))
    (reject_status <> 0)

let test_chain_parity _ =
  require_pluc ();
  let pasted =
    compile_isolated ~label:"chain-default" ~source:chain_source
      ~budget:None Opt.O1
  in
  let forced =
    compile_isolated ~label:"chain-b0" ~source:chain_source
      ~budget:(Some 0) Opt.O1
  in
  (* The forced budget must actually take the function path, or the
     verdict parity below proves nothing. *)
  assert_bool "forced budget shares multi-site paragraphs" (pasted <> forced);
  let check limit expect_accept =
    let arg = spending_arg limit in
    let s1, o1 = eval_uplc pasted arg in
    let s2, o2 = eval_uplc forced arg in
    assert_bool
      (Printf.sprintf
         "limit %d: same status (default=%d %s forced=%d %s)" limit
         s1 (String.sub o1 0 (min 80 (String.length o1))) s2 (String.sub o2 0 (min 80 (String.length o2))))
      ((s1 = 0) = (s2 = 0));
    assert_equal
      ~msg:(Printf.sprintf "limit %d: same result" limit)
      (first_line o1) (first_line o2);
    assert_equal
      ~msg:(Printf.sprintf "limit %d: accept=%b" limit expect_accept)
      expect_accept (s1 = 0)
  in
  check 200 true;
  check 201 false

(* Relative to the dune test directory (_build/default/test); the stanza
   declares the source as a dependency. *)
let cu229_path =
  "../examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol"

(** CPU bound (process seconds) for the CU-229 end-to-end compile.
    Justification: the pasted form never finishes — its transform
    phase alone passes the 600 s cap of DEBT-D9 — while the hybrid
    measures ~7 s at -O1 / ~11 s at -O3 on the same host. 900 s is
    ~80x headroom over the slowest measured level, so only a return
    to blowup growth can trip it; host contention alone cannot. *)
let cu229_cpu_bound_s = 900.0

(** Process CPU including forked children (the compile itself runs
    in a forked child, so [Sys.time] alone would read ~0). *)
let cpu_with_children () =
  let t = Unix.times () in
  t.Unix.tms_utime +. t.Unix.tms_stime +. t.Unix.tms_cutime
  +. t.Unix.tms_cstime

let ledger_context_off =
  { Cabol_common.Check_policy.empty_cli with
    unchecked = [ Cabol_common.Check_policy.Ledger_context ] }

let assert_uplc_parses ~label uplc =
  let uplc_path = Filename.temp_file "reg_d9_cu229_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc);
      let err_path = Filename.temp_file "reg_d9_" ".err" in
      let status =
        Sys.command
          (Printf.sprintf "pluc --parse-only %s 2>%s"
             (Filename.quote uplc_path) (Filename.quote err_path))
      in
      let err =
        try read_file err_path with Sys_error _ -> ""
      in
      (try Sys.remove err_path with Sys_error _ -> ());
      assert_bool
        (Printf.sprintf "%s UPLC parses (status %d err %s)" label status
           (String.sub err 0 (min 200 (String.length err))))
        (status = 0))

(* This is the pretty O1 test artifact, not the on-chain Flat budget.
   With scalar pattern fields passed as normal paragraph arguments it
   is about 1.36 MB. Copying the entire call tree grew it to 62 MB. *)
let check_cu229_sharing label uplc =
  let bytes = String.length uplc in
  assert_bool (Printf.sprintf "%s: expanded paragraph bodies (%d bytes)" label bytes)
    (bytes <= 2_000_000)

let test_cu229_compiles _ =
  require_pluc ();
  let source = read_file cu229_path in
  let t0 = cpu_with_children () in
  let uplc =
    compile_isolated ~label:"cu229" ~source ~budget:None Opt.O1
  in
  let dt = cpu_with_children () -. t0 in
  Printf.printf "cu229 -O1 compile cpu=%.1fs uplc_bytes=%d\n%!" dt
    (String.length uplc);
  assert_bool
    (Printf.sprintf "cu229 compiles within %.0fs CPU (took %.1fs)"
       cu229_cpu_bound_s dt)
    (dt < cu229_cpu_bound_s);
  check_cu229_sharing "cu229" uplc;
  (* Ledger-context off: the same D9 lowering without the gate prefix.
     The gate adds ~62 nesting levels (main 969 -> head 1031), past
     pluc's 1024 text-parser guard (a parser recursion limit, not a
     chain limit), so the parse comparison runs here; the lowering
     under test is identical on both sides. *)
  let t1 = cpu_with_children () in
  let uplc_off =
    compile_isolated ~label:"cu229-unchecked" ~source ~budget:None
      ~check_cli:ledger_context_off Opt.O1
  in
  let dt_off = cpu_with_children () -. t1 in
  Printf.printf "cu229 -O1 unchecked compile cpu=%.1fs uplc_bytes=%d\n%!"
    dt_off (String.length uplc_off);
  assert_bool
    (Printf.sprintf "cu229 unchecked compiles within %.0fs CPU (took %.1fs)"
       cu229_cpu_bound_s dt_off)
    (dt_off < cu229_cpu_bound_s);
  check_cu229_sharing "cu229 unchecked" uplc_off;
  assert_uplc_parses ~label:"cu229 unchecked" uplc_off

(** {2 Round-1 review regressions (F1-F10)}

    Each finding below is a small CABOL probe compiled in-process at
    the default budget (pasted, as today) and at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] (every multi-site paragraph a
    shared function), then evaluated with the real [pluc] on PATH.
    The byte-inequality assertion pins that the forced run actually
    took the function path, so verdict parity is never vacuous.
    Sources mirror the independent reviewer's probes. *)

let probe_prefix =
  "       IDENTIFICATION DIVISION.\n"
  ^ "       CONTRACT-ID. REVIEW-PROBE.\n"
  ^ "       AUTHOR. \"CABOL-TEST\".\n"
  ^ "       DATE-WRITTEN. \"2026-10-18\".\n"
  ^ "       SCRIPT-PURPOSE. SPENDING.\n"
  ^ "       ENVIRONMENT DIVISION.\n"
  ^ "       CONFIGURATION SECTION.\n"
  ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
  ^ "       DATA DIVISION.\n"
  ^ "       WORKING-STORAGE SECTION.\n"
  ^ "       01 WS-X PIC 9(5) VALUE 0.\n"
  ^ "       01 WS-Y PIC 9(5) VALUE 0.\n"
  ^ "       01 WS-Z PIC 9(5) VALUE 0.\n"
  ^ "       01 WS-I PIC 9(5) VALUE 0.\n"
  ^ "       01 WS-FLAG PIC 9 VALUE 0.\n"
  ^ "          88 FLAG-ON VALUE 1.\n"
  ^ "       LINKAGE SECTION.\n"
  ^ "       01 SCRIPT-CONTEXT.\n"
  ^ "       05 FILLER PIC X(1).\n"
  ^ "       05 FILLER PIC X(1).\n"
  ^ "       05 SCRIPT-INFO.\n"
  ^ "       10 INPUT-DATA.\n"
  ^ "          15 INPUT-N PIC 9(5).\n"
  ^ "       PROCEDURE DIVISION.\n"
  ^ "       MAIN.\n"

let probe_lines s =
  String.concat ""
    (List.map (fun l -> "           " ^ l ^ "\n") (String.split_on_char '\n' s))

let probe_source main paras =
  probe_prefix ^ probe_lines main
  ^ String.concat ""
      (List.map (fun (name, body) -> "       " ^ name ^ ".\n" ^ probe_lines body) paras)
  ^ "       END CONTRACT REVIEW-PROBE.\n"

(** Same, with extra WORKING-STORAGE declarations (for user variables
    that must live in DATA DIVISION). *)
let probe_source_extra_ws ws main paras =
  let with_ws =
    "       IDENTIFICATION DIVISION.\n"
    ^ "       CONTRACT-ID. REVIEW-PROBE.\n"
    ^ "       AUTHOR. \"CABOL-TEST\".\n"
    ^ "       DATE-WRITTEN. \"2026-10-18\".\n"
    ^ "       SCRIPT-PURPOSE. SPENDING.\n"
    ^ "       ENVIRONMENT DIVISION.\n"
    ^ "       CONFIGURATION SECTION.\n"
    ^ "       COMPILER-TARGET. CARDANO-UPLC-V3.\n"
    ^ "       DATA DIVISION.\n"
    ^ "       WORKING-STORAGE SECTION.\n"
    ^ "       01 WS-X PIC 9(5) VALUE 0.\n"
    ^ "       01 WS-Y PIC 9(5) VALUE 0.\n"
    ^ "       01 WS-Z PIC 9(5) VALUE 0.\n"
    ^ "       01 WS-I PIC 9(5) VALUE 0.\n"
    ^ "       01 WS-FLAG PIC 9 VALUE 0.\n"
    ^ "          88 FLAG-ON VALUE 1.\n" ^ ws
    ^ "       LINKAGE SECTION.\n"
    ^ "       01 SCRIPT-CONTEXT.\n"
    ^ "       05 FILLER PIC X(1).\n"
    ^ "       05 FILLER PIC X(1).\n"
    ^ "       05 SCRIPT-INFO.\n"
    ^ "       10 INPUT-DATA.\n"
    ^ "          15 INPUT-N PIC 9(5).\n"
    ^ "       PROCEDURE DIVISION.\n"
    ^ "       MAIN.\n"
  in
  with_ws ^ probe_lines main
  ^ String.concat ""
      (List.map (fun (name, body) -> "       " ^ name ^ ".\n" ^ probe_lines body) paras)
  ^ "       END CONTRACT REVIEW-PROBE.\n"

let check_ws var =
  Printf.sprintf "IF %s = INPUT-N\nACCEPT\nELSE\nREJECT\nEND-IF." var

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_inf needle hay =
  let needle = String.lowercase_ascii needle in
  let hay = String.lowercase_ascii hay in
  let n = String.length needle in
  let h = String.length hay in
  h >= n
  && (let rec loop i =
        i + n <= h
        && (String.sub hay i n = needle || loop (i + 1))
      in
      loop 0)

(** Compile at both budgets; assert the forced run took the function
    path; check each input's accept/reject in the requested modes.
    Empty check lists skip that mode's verdicts (used where the
    pasted form has a known pre-existing failure the change leaves). *)
let run_modes ~label ~source ~default_checks ~forced_checks =
  require_pluc ();
  let pasted =
    compile_isolated ~label:(label ^ "-default") ~source ~budget:None Opt.O1
  in
  let forced =
    compile_isolated ~label:(label ^ "-forced") ~source ~budget:(Some 0) Opt.O1
  in
  assert_bool
    (label ^ ": forced budget takes the function path")
    (pasted <> forced);
  let check uplc (limit, expect) =
    let status, out = eval_uplc uplc (spending_arg limit) in
    assert_equal
      ~msg:(Printf.sprintf "%s: input %d accept=%b (status %d %s)" label limit
              expect status out)
      expect (status = 0)
  in
  List.iter (check pasted) default_checks;
  List.iter (check forced) forced_checks

(** Same, plus error-kind parity: both modes must reject with the same
    error text and payload shape. *)
let run_modes_error_kind ~label ~source ~inputs ~must_contain ~must_not_contain =
  require_pluc ();
  let pasted =
    compile_isolated ~label:(label ^ "-default") ~source ~budget:None Opt.O1
  in
  let forced =
    compile_isolated ~label:(label ^ "-forced") ~source ~budget:(Some 0) Opt.O1
  in
  assert_bool
    (label ^ ": forced budget takes the function path")
    (pasted <> forced);
  List.iter
    (fun limit ->
      let s1, o1 = eval_uplc pasted (spending_arg limit) in
      let s2, o2 = eval_uplc forced (spending_arg limit) in
      assert_bool
        (Printf.sprintf "%s: input %d both reject (default=%d forced=%d)" label limit s1 s2)
        (s1 <> 0 && s2 <> 0);
      assert_equal ~msg:(label ^ ": same payload") (first_line o1) (first_line o2);
      List.iter
        (fun sub ->
          assert_bool
            (Printf.sprintf "%s: input %d default error mentions %s" label limit sub)
            (let rec contains h n =
               String.length h >= n
               && (String.sub h 0 n = sub
                  || contains (String.sub h 1 (String.length h - 1)) n)
             in
             contains o1 (String.length sub));
          assert_bool
            (Printf.sprintf "%s: input %d forced error mentions %s" label limit sub)
            (let rec contains h n =
               String.length h >= n
               && (String.sub h 0 n = sub
                  || contains (String.sub h 1 (String.length h - 1)) n)
             in
             contains o2 (String.length sub)))
        must_contain;
      List.iter
        (fun sub ->
          let rec contains h n =
            String.length h >= n
            && (String.sub h 0 n = sub
               || contains (String.sub h 1 (String.length h - 1)) n)
          in
          assert_bool
            (Printf.sprintf "%s: input %d default error avoids %s" label limit sub)
            (not (contains o1 (String.length sub)));
          assert_bool
            (Printf.sprintf "%s: input %d forced error avoids %s" label limit sub)
            (not (contains o2 (String.length sub))))
        must_not_contain)
    inputs

(* F1: transitive reads through pasted and selected callees. MAIN
   changes WS-X between two OUTER calls; OUTER calls INNER twice and
   INNER reads WS-X. Round-1 forced mode rejected 14 (and accepted 0,
   which default rejects). *)
let f1_source =
  probe_source
    "MOVE 2 TO WS-X.\nPERFORM OUTER.\nMOVE 5 TO WS-X.\nPERFORM OUTER.\nIF WS-Y = INPUT-N\nACCEPT\nELSE\nREJECT\nEND-IF."
    [
      ("OUTER", "PERFORM INNER.\nPERFORM INNER.");
      ("INNER", "ADD WS-X TO WS-Y.");
    ]

let test_f1_nested_read _ =
  run_modes ~label:"f1-nested-read" ~source:f1_source
    ~default_checks:[ (14, true); (15, false); (0, false) ]
    ~forced_checks:[ (14, true); (15, false); (0, false) ]

(* F2: THRU sequences use the shared function at every site with the
   caller's continuation. Round-1 forced mode rejected 8. *)
let f2_thru_source =
  probe_source
    ("PERFORM CHANGE-A THRU CHANGE-B.\nPERFORM CHANGE-A THRU CHANGE-B.\n"
    ^ check_ws "WS-X")
    [ ("CHANGE-A", "ADD 1 TO WS-X."); ("CHANGE-B", "ADD 3 TO WS-X.") ]

let test_f2_thru _ =
  run_modes ~label:"f2-thru" ~source:f2_thru_source
    ~default_checks:[ (8, true); (9, false) ]
    ~forced_checks:[ (8, true); (9, false); (0, false); (4, false) ]

(* F2: MAIN-plus-pasted-caller. Round-1 forced mode rejected 2. *)
let f2_main_para_source =
  probe_source
    ("PERFORM INNER.\nPERFORM OUTER.\n" ^ check_ws "WS-X")
    [ ("OUTER", "PERFORM INNER."); ("INNER", "ADD 1 TO WS-X.") ]

let test_f2_main_and_para _ =
  run_modes ~label:"f2-main-and-para" ~source:f2_main_para_source
    ~default_checks:[ (2, true); (3, false) ]
    ~forced_checks:[ (2, true); (3, false) ]

(* F2: a paragraph call as the last statement of a VARYING/UNTIL body
   keeps the loop tail. Forced mode must accept 4 and reject 5. The
   pasted form has a known pre-existing failure here (default rejects
   4 / exhausts the arena), which this change leaves, so default
   verdicts are not pinned. *)
let f2_varying_source =
  probe_source
    ("PERFORM CHANGE.\nPERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3\nPERFORM CHANGE\nEND-PERFORM.\n"
    ^ check_ws "WS-X")
    [ ("CHANGE", "ADD 1 TO WS-X.") ]

let test_f2_varying_tail _ =
  run_modes ~label:"f2-varying-tail" ~source:f2_varying_source ~default_checks:[]
    ~forced_checks:[ (4, true); (5, false) ]

let f2_until_source =
  probe_source
    ("PERFORM CHANGE.\nPERFORM UNTIL WS-X >= 4\nPERFORM CHANGE\nEND-PERFORM.\n"
    ^ check_ws "WS-X")
    [ ("CHANGE", "ADD 1 TO WS-X.") ]

let test_f2_until_tail _ =
  run_modes ~label:"f2-until-tail" ~source:f2_until_source ~default_checks:[]
    ~forced_checks:[ (4, true); (5, false) ]

(* F3: a caller's rejection after a loop-ending function still runs.
   Round-1 forced mode accepted 2 (bypassing the caller test). *)
let f3_loop_reject_source =
  probe_source
    "PERFORM CHANGE.\nPERFORM CHANGE.\nIF INPUT-N = 1\nACCEPT\nELSE\nREJECT\nEND-IF."
    [
      ( "CHANGE",
        "PERFORM BUMP.\nPERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3\nADD 1 TO WS-X\nEND-PERFORM."
      );
      ("BUMP", "ADD 1 TO WS-X.");
    ]

let test_f3_loop_reject_rest _ =
  run_modes ~label:"f3-loop-reject-rest" ~source:f3_loop_reject_source
    ~default_checks:[ (1, true); (2, false) ]
    ~forced_checks:[ (1, true); (2, false) ]

let f3_call_tail_source =
  probe_source
    ("PERFORM CHANGE.\nPERFORM CHANGE.\n" ^ check_ws "WS-X")
    [
      ( "CHANGE",
        "PERFORM BUMP.\nPERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3\nADD 1 TO WS-X\nEND-PERFORM."
      );
      ("BUMP", "ADD 1 TO WS-X.");
    ]

let test_f3_call_then_tail_loop _ =
  run_modes ~label:"f3-call-then-tail-loop" ~source:f3_call_tail_source
    ~default_checks:[] ~forced_checks:[ (8, true); (9, false) ]

(* F4: zero-result functions delay the caller continuation, so the
   paragraph's rejection (not the caller's later error) is observed.
   Round-1 forced mode reported Division by zero instead. *)
let f4_source =
  probe_source
    "PERFORM CHECK-IT.\nPERFORM CHECK-IT.\nCOMPUTE WS-X =\n    FUNCTION QUOTIENT-INTEGER(1, 0).\nACCEPT."
    [ ("CHECK-IT", "IF INPUT-N = 1\nCONTINUE\nELSE\nREJECT\nEND-IF.") ]

let test_f4_error_order _ =
  run_modes_error_kind ~label:"f4-error-order" ~source:f4_source ~inputs:[ 2 ]
    ~must_contain:[ "Encountered error term" ]
    ~must_not_contain:[ "Division by zero" ]

(* F5: mutating GOBACK paragraphs keep the pasted verdict, error kind,
   and returned value when shared. Round-1 forced mode succeeded
   with (con integer 37). Lane 41 (r6, N12 halt-drop): the pasted
   paragraph halts with its GOBACK value on every path, so the
   caller's trailing REJECT is dead and both modes return 37 at
   limit 1 — the same repair CBL41b b_goback_direct pins (BASE3/R4
   ran the tail past the halt). The REJECT arm at limit 2 still
   rejects in both. *)
let f5_source =
  probe_source "PERFORM CHECK-IT.\nPERFORM CHECK-IT.\nREJECT."
    [
      ( "CHECK-IT",
        "ADD 1 TO WS-X.\nIF INPUT-N = 1\nGOBACK RETURNING 37\nELSE\nREJECT\nEND-IF." );
    ]

(** THalt paragraphs stay pasted (byte-identical guard), so this pins
    verdict, error kind, and returned value parity instead of a
    function path. *)
let test_f5_goback_write _ =
  require_pluc ();
  let pasted =
    compile_isolated ~label:"f5-default" ~source:f5_source ~budget:None Opt.O1
  in
  let forced =
    compile_isolated ~label:"f5-forced" ~source:f5_source ~budget:(Some 0) Opt.O1
  in
  assert_equal ~msg:"GOBACK paragraph stays pasted (byte-identical)" pasted forced;
  List.iter
    (fun (limit, expect_accept) ->
      let s1, o1 = eval_uplc pasted (spending_arg limit) in
      let s2, o2 = eval_uplc forced (spending_arg limit) in
      if expect_accept then (
        assert_bool
          (Printf.sprintf "f5 limit %d both accept" limit)
          (s1 = 0 && s2 = 0);
        assert_equal ~msg:"f5 same payload" (first_line o1) (first_line o2);
        assert_equal ~msg:"f5 returns the GOBACK value"
          "(program 1.1.0 (con integer 37))" (first_line o2))
      else (
        assert_bool
          (Printf.sprintf "f5 limit %d both reject" limit)
          (s1 <> 0 && s2 <> 0);
        assert_equal ~msg:"f5 same payload" (first_line o1) (first_line o2);
        assert_bool "f5 error term, not a returned value"
          (contains_inf "Encountered error term" o2);
        assert_bool "f5 no leaked GOBACK value"
          (not (contains_inf "con integer 37" o2))))
    [ (1, true); (2, false) ]

(* F5-transitive (round 2): OUTER only pastes a mutating GOBACK
   paragraph, so its raw body carries no THalt — but its resolved body
   halts. Round-2 forced mode shared OUTER and succeeded with
   (con integer 37), bypassing the caller's REJECT. Lane 41 (r6, N12
   halt-drop): the resolved body halts with 37 on every path, so the
   caller's trailing REJECT is dead and both modes return 37 at
   limit 1; the REJECT arm at limit 2 still rejects in both. *)
let f5_transitive_source =
  probe_source "PERFORM OUTER.\nPERFORM OUTER.\nREJECT."
    [
      ("OUTER", "PERFORM CHECK-IT.");
      ( "CHECK-IT",
        "ADD 1 TO WS-X.\nIF INPUT-N = 1\nGOBACK RETURNING 37\nELSE\nREJECT\nEND-IF." );
    ]

(** A paragraph whose resolved body can reach THalt through pasted
    callees stays pasted (byte-identical guard), so this pins verdict,
    error kind, and returned value parity instead of a function path. *)
let test_f5_goback_transitive _ =
  require_pluc ();
  let pasted =
    compile_isolated ~label:"f5-transitive-default" ~source:f5_transitive_source
      ~budget:None Opt.O1
  in
  let forced =
    compile_isolated ~label:"f5-transitive-forced" ~source:f5_transitive_source
      ~budget:(Some 0) Opt.O1
  in
  assert_equal ~msg:"transitive halting caller stays pasted (byte-identical)"
    pasted forced;
  List.iter
    (fun (limit, expect_accept) ->
      let s1, o1 = eval_uplc pasted (spending_arg limit) in
      let s2, o2 = eval_uplc forced (spending_arg limit) in
      if expect_accept then (
        assert_bool
          (Printf.sprintf "f5-transitive limit %d both accept" limit)
          (s1 = 0 && s2 = 0);
        assert_equal ~msg:"f5-transitive same payload" (first_line o1)
          (first_line o2);
        assert_equal ~msg:"f5-transitive returns the GOBACK value"
          "(program 1.1.0 (con integer 37))" (first_line o2))
      else (
        assert_bool
          (Printf.sprintf "f5-transitive limit %d both reject" limit)
          (s1 <> 0 && s2 <> 0);
        assert_equal ~msg:"f5-transitive same payload" (first_line o1)
          (first_line o2);
        assert_bool "f5-transitive error term, not a returned value"
          (contains_inf "Encountered error term" o2);
        assert_bool "f5-transitive no leaked GOBACK value"
          (not (contains_inf "con integer 37" o2))))
    [ (1, true); (2, false) ]

(* F5-transitive at the shipping budget (round 2): 1,200 neutral ADDs
   push OUTER over the default sharing budget, so round-2 default mode
   also shared it and returned 37 where the reference rejects — a new
   default verdict/value regression on an over-budget source.
   Lane 41 (r6, N12 halt-drop): the resolved body halts with 37 on
   every path, so the caller's trailing REJECT is dead and both modes
   return 37 at limit 1; the REJECT arm at limit 2 still rejects. *)
let f5_transitive_shipping_source =
  let filler =
    String.concat "" (List.init 1200 (fun _ -> "ADD 0 TO WS-Z.\n"))
  in
  probe_source "PERFORM OUTER.\nPERFORM OUTER.\nREJECT."
    [
      ("OUTER", "PERFORM CHECK-IT.\n" ^ filler);
      ( "CHECK-IT",
        "ADD 1 TO WS-X.\nIF INPUT-N = 1\nGOBACK RETURNING 37\nELSE\nREJECT\nEND-IF." );
    ]

let test_f5_goback_transitive_shipping _ =
  require_pluc ();
  let pasted =
    compile_isolated ~label:"f5-shipping-default"
      ~source:f5_transitive_shipping_source ~budget:None Opt.O1
  in
  let forced =
    compile_isolated ~label:"f5-shipping-forced"
      ~source:f5_transitive_shipping_source ~budget:(Some 0) Opt.O1
  in
  assert_equal ~msg:"shipping-budget halting caller stays pasted (byte-identical)"
    pasted forced;
  List.iter
    (fun (limit, expect_accept) ->
      let s1, o1 = eval_uplc pasted (spending_arg limit) in
      let s2, o2 = eval_uplc forced (spending_arg limit) in
      if expect_accept then (
        assert_bool
          (Printf.sprintf "f5-shipping limit %d both accept" limit)
          (s1 = 0 && s2 = 0);
        assert_equal ~msg:"f5-shipping same payload" (first_line o1)
          (first_line o2);
        assert_equal ~msg:"f5-shipping returns the GOBACK value"
          "(program 1.1.0 (con integer 37))" (first_line o2))
      else (
        assert_bool
          (Printf.sprintf "f5-shipping limit %d both reject" limit)
          (s1 <> 0 && s2 <> 0);
        assert_equal ~msg:"f5-shipping same payload" (first_line o1)
          (first_line o2);
        assert_bool "f5-shipping error term, not a returned value"
          (contains_inf "Encountered error term" o2);
        assert_bool "f5-shipping no leaked GOBACK value"
          (not (contains_inf "con integer 37" o2))))
    [ (1, true); (2, false) ]

(* F6: generated function/return/continuation binders cannot collide
   with any source identifier: every binder containing the generator
   infix starts with a double underscore, which the lexer
   ([identifier = letter alphanumeric*]) cannot produce. Round-1
   binders used single-underscore prefixes a source variable can
   spell. The forced CPS must also actually share (non-vacuous). *)
let f6_source =
  probe_source
    ("PERFORM CHANGE.\nPERFORM CHANGE.\n" ^ check_ws "WS-X")
    [ ("CHANGE", "ADD 3 TO WS-X.") ]

let rec cps_binders acc = function
  | Cps_ast.TLocated (_, t) -> cps_binders acc t
  | Cps_ast.TValue _ | Cps_ast.TVar _ | Cps_ast.TError _ -> acc
  | Cps_ast.TLet (x, e, b) -> cps_binders (cps_binders (x :: acc) e) b
  | Cps_ast.TLetCont (k, ps, c, a) -> cps_binders (cps_binders (k :: ps @ acc) c) a
  | Cps_ast.TApp (f, args) -> (
      let acc = cps_binders acc f in
      match (f, args) with
      | Cps_ast.TValue (Cps_ast.VBuiltin "lambda"), [ Cps_ast.TVar p; body ] ->
          cps_binders (p :: acc) body
      | _ -> List.fold_left cps_binders acc args)
  | Cps_ast.TContApp (_, args) | Cps_ast.TPrimApp (_, args, _) ->
      List.fold_left cps_binders acc args
  | Cps_ast.TIf (c, t, e) -> cps_binders (cps_binders (cps_binders acc c) t) e
  | Cps_ast.TSelect (e, _) -> cps_binders acc e
  | Cps_ast.TConstr (_, fields) -> List.fold_left cps_binders acc fields
  | Cps_ast.TCase (s, branches) ->
      List.fold_left cps_binders (cps_binders acc s) branches
  | Cps_ast.THalt t -> cps_binders acc t

let cps_binders_isolated ~label ~source ~budget =
  let out_path = Filename.temp_file "reg_d9_binders_" ".txt" in
  let err_path = Filename.temp_file "reg_d9_err_" ".txt" in
  (match Unix.fork () with
  | 0 -> (
      (try
         (match budget with
         | Some n -> Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" (string_of_int n)
         | None -> ());
         let program =
           match Parse.parse_string ~filename:(label ^ ".cabol") source with
           | Error err -> failwith (Parse.format_error err)
           | Ok program -> program
         in
         let cps, _ = Cir_fixture.lower_with_locations program in
         let oc = open_out_bin out_path in
         Fun.protect
           ~finally:(fun () -> close_out_noerr oc)
           (fun () ->
             List.iter
               (fun b -> output_string oc (b ^ "\n"))
               (cps_binders [] cps.Cps_ast.body));
         exit 0
       with exn ->
         (try
            let oc = open_out_bin err_path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc (Printexc.to_string exn))
          with Sys_error _ -> ());
         exit 1))
  | pid ->
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          let msg = try read_file err_path with Sys_error _ -> "child failed" in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure (Printf.sprintf "%s: binder dump failed: %s" label msg));
      let text = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ());
      String.split_on_char '\n' text |> List.filter (fun s -> String.trim s <> ""))

let test_f6_names _ =
  require_pluc ();
  let binders =
    cps_binders_isolated ~label:"f6-names" ~source:f6_source ~budget:(Some 0)
  in
  (* IR equivalent of the legacy [__cabol_perf_*] binder pin: the
     forced run binds the shared paragraph function behind a
     backend-owned [cir_fn_CHANGE_<n>] binder. The [cir_] prefix is
     reserved by the IR validator (user binders with it are refused
     as CIR-E-RESERVED), so a generated binder can never collide
     with a source identifier. *)
  let generated =
    List.filter (fun b -> starts_with "cir_fn_CHANGE_" b) binders
  in
  assert_bool "forced run shares paragraphs (generated binders exist)"
    (generated <> []);
  List.iter
    (fun b ->
      assert_bool
        (Printf.sprintf "generated binder %s is backend-owned" b)
        (starts_with "cir_fn_CHANGE_" b
         && String.for_all
              (fun c -> (c >= '0' && c <= '9') || c = '_')
              (String.sub b (String.length "cir_fn_CHANGE_")
                 (String.length b - String.length "cir_fn_CHANGE_"))))
    generated;
  (* Old single-underscore prefixes stay spellable and harmless. *)
  run_modes ~label:"f6-old-prefix-parity"
    ~source:
      (probe_source_extra_ws
         "       01 cabol_perf_fn_OUTER PIC 9(5) VALUE 9.\n"
         "PERFORM CHANGE.\nPERFORM CHANGE.\nIF cabol_perf_fn_OUTER = INPUT-N\nACCEPT\nELSE\nREJECT\nEND-IF."
         [ ("CHANGE", "ADD 3 TO WS-X.") ])
    ~default_checks:[ (9, true); (10, false) ]
    ~forced_checks:[ (9, true); (10, false) ]

(* F7: LINKAGE reads arrive as value parameters; LINKAGE writes stay
   pasted (punt, byte-identical). Round-1 forced reads captured the
   definition-site chain instead of the call-site value. *)
let f7_read_source =
  probe_source
    "PERFORM CHANGE.\nPERFORM CHANGE.\nIF WS-X = 2\nACCEPT\nELSE\nREJECT\nEND-IF."
    [ ("CHANGE", "IF INPUT-N = 6\nADD 1 TO WS-X\nELSE\nREJECT\nEND-IF.") ]

let test_f7_linkage_read _ =
  run_modes ~label:"f7-linkage-read" ~source:f7_read_source
    ~default_checks:[ (6, true); (7, false) ]
    ~forced_checks:[ (6, true); (7, false); (2, false) ]

let f7_write_source =
  probe_source
    "PERFORM CHANGE.\nPERFORM CHANGE.\nIF INPUT-N = 9\nACCEPT\nELSE\nREJECT\nEND-IF."
    [ ("CHANGE", "MOVE 9 TO INPUT-N.") ]

(* CBL-57 (user decision 2026-10-24): a write to a LINKAGE item is a
   located compile error. The programs below used to pin the
   silently-lost write — invisible to later reads in both the pasted
   and the function forms (the write test accepted only input 9; the
   observe programs gave 666 for input 6 and 866 for 9 on a verified
   function path). The user decision converts them to refusal pins:
   each is refused naming the written item. *)
let linkage_refusal_msg name =
  Printf.sprintf
    "%s is a LINKAGE item (read-only transaction input); MOVE it into \
     a WORKING-STORAGE item and write that."
    name

(* Round 3: the CBL-57 refusal lives in the CPS transform, which
   fails fast — one lowering, one (first) refusal. Every program
   below is otherwise valid, so validation is clean and the
   transform raises the single [LinkageWrite] naming the written
   item. *)
let assert_linkage_refused ~label source name =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label (Parse.format_error err))
  | Ok program -> (
      match Cabol_validation.Validator.validate_program program with
      | Cabol_validation.Validator.Invalid errors ->
          assert_failure
            (Printf.sprintf "%s: expected clean validation, got: %s" label
               (String.concat "; "
                  (List.map
                     Cabol_validation.Validator.format_validation_error
                     errors)))
      | Cabol_validation.Validator.Valid -> (
          match
            (try
               let _ = Cir_fixture.lower program in
               None
             with Transform_error.Error (Transform_error.LinkageWrite (_, message)) ->
               Some message
                | Transform_error.Error err ->
                  assert_failure
                    (Printf.sprintf "%s: expected CBL-57 refusal, got: %s"
                       label
                       (Transform_error.to_string err)))
          with
          | None ->
              assert_failure (label ^ ": expected CBL-57 refusal, lowered")
          | Some message ->
              assert_equal (linkage_refusal_msg name) message
                ~msg:(label ^ ": CBL-57 refusal")))

let test_f7_linkage_write _ =
  assert_linkage_refused ~label:"f7-linkage-write" f7_write_source
    "INPUT-N"

(* F7-observe (round 2; contract clarified 2026-10-19): the function
   form is a size optimization of the pasted form, so its behaviour
   must equal the pasted form's for every program, including LINKAGE.
   In the pasted form (and the reference compiler) a MOVE to a LINKAGE
   item is not seen by later reads — they read the script-context
   field chain again. These programs snapshot a LINKAGE read, MOVE 7
   to INPUT-N, test whether the next read sees 7, MOVE 8, and MAIN
   tests for 8: invisible writes gave 666 for input 6 (866 for input
   9) in every mode on a verified function path. The user decision
   (CBL-57, 2026-10-24) refuses the first write instead — the
   transform fails fast with one (first) refusal. *)
let f7_observe_change =
  "IF INPUT-N = 6\nMOVE 6 TO WS-X\nELSE\nMOVE 8 TO WS-X\nEND-IF.\nMOVE 7 TO INPUT-N.\nIF INPUT-N = 7\nMOVE 7 TO WS-Y\nELSE\nMOVE 6 TO WS-Y\nEND-IF.\nMOVE 8 TO INPUT-N."

let f7_observe_tail =
  "IF INPUT-N = 8\nMOVE 8 TO WS-Z\nELSE\nMOVE 6 TO WS-Z\nEND-IF.\nCOMPUTE WS-FLAG = WS-X * 100 + WS-Y * 10 + WS-Z.\nGOBACK RETURNING WS-FLAG."

let test_f7_observe ~label ~main paras =
  assert_linkage_refused ~label
    (probe_source main paras)
    "INPUT-N"

let test_f7_observe_direct _ =
  test_f7_observe ~label:"f7-observe-direct"
    ~main:("PERFORM CHANGE.\nPERFORM CHANGE.\n" ^ f7_observe_tail)
    [ ("CHANGE", f7_observe_change) ]

let test_f7_observe_transitive _ =
  test_f7_observe ~label:"f7-observe-transitive"
    ~main:("PERFORM OUTER.\nPERFORM OUTER.\n" ^ f7_observe_tail)
    [
      ("OUTER", "PERFORM CHANGE.\nPERFORM CHANGE.");
      ("CHANGE", f7_observe_change);
    ]

let test_f7_observe_loop _ =
  test_f7_observe ~label:"f7-observe-loop"
    ~main:
      ("PERFORM CHANGE.\nPERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 2\nPERFORM CHANGE\nCONTINUE\nEND-PERFORM.\n"
      ^ f7_observe_tail)
    [ ("CHANGE", f7_observe_change) ]

(* F8: successful over-budget fallback compiles stay silent: no
   cabol-perform-* line on stderr without opt-in. Round-1 printed an
   unconditional punt. The positive control shows the diagnostic still
   exists behind CABOL_DEBUG_PERFORM_PUNTS=1. *)
let compile_isolated_full ~label ~source ~budget ~extra_env level =
  let out_path = Filename.temp_file "reg_d9_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_d9_err_" ".txt" in
  (match Unix.fork () with
  | 0 -> (
      (try
         (match budget with
         | Some n -> Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" (string_of_int n)
         | None -> ());
         List.iter (fun (k, v) -> Unix.putenv k v) extra_env;
         let err_oc = open_out_bin err_path in
         Unix.dup2 (Unix.descr_of_out_channel err_oc) Unix.stderr;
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
         exit 1))
  | pid ->
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          let msg = try read_file err_path with Sys_error _ -> "child failed" in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure (Printf.sprintf "%s: isolated compile failed: %s" label msg));
      let uplc = read_file out_path in
      let err = (try read_file err_path with Sys_error _ -> "") in
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ());
      (uplc, err))

(** An over-budget paragraph that cannot become a function (halting
    body): pasted fallback, silent without opt-in. *)
let f8_source =
  let filler = String.concat "" (List.init 1200 (fun _ -> "           ADD 0 TO WS-Z.\n")) in
  probe_prefix ^ probe_lines "PERFORM CHECK-IT.\nPERFORM CHECK-IT.\nREJECT."
  ^ "       CHECK-IT.\n" ^ probe_lines "ADD 1 TO WS-X." ^ filler
  ^ probe_lines "IF INPUT-N = 1\nGOBACK RETURNING 37\nELSE\nREJECT\nEND-IF."
  ^ "       END CONTRACT REVIEW-PROBE.\n"

let test_f8_silent_punt _ =
  require_pluc ();
  let _uplc, err =
    compile_isolated_full ~label:"f8-silent" ~source:f8_source ~budget:None
      ~extra_env:[] Opt.O1
  in
  assert_bool
    (Printf.sprintf "no cabol-perform-* on stderr without opt-in (got %s)" (String.sub err 0 (min 200 (String.length err))))
    (not (contains_inf "cabol-perform-" err));
  let _uplc2, err2 =
    compile_isolated_full ~label:"f8-gated" ~source:f8_source ~budget:None
      ~extra_env:[ ("CABOL_DEBUG_PERFORM_PUNTS", "1") ] Opt.O1
  in
  assert_bool "punt diagnostic present with opt-in"
    (contains_inf "cabol-perform-punt" err2)

(* F9: call-site source mappings. Both PERFORM sites and their call
   continuations map to the PERFORM lines (not the paragraph label);
   the shared body keeps the callee line. Round-1 mapped both calls
   to the MAIN label line. *)
let vlq_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let vlq_decode s =
  let vals = ref [] in
  let v = ref 0 in
  let shift = ref 0 in
  String.iter
    (fun c ->
      let n = String.index vlq_chars c in
      v := !v lor ((n land 31) lsl !shift);
      if n land 32 <> 0 then shift := !shift + 5
      else (
        vals := ((if !v land 1 <> 0 then -(!v lsr 1) else !v lsr 1) :: !vals);
        v := 0;
        shift := 0))
    s;
  List.rev !vals

let compile_with_map ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_d9_uplc_" ".uplc" in
  let map_path = Filename.temp_file "reg_d9_map_" ".json" in
  let err_path = Filename.temp_file "reg_d9_err_" ".txt" in
  (match Unix.fork () with
  | 0 -> (
      (try
         (match budget with
         | Some n -> Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET" (string_of_int n)
         | None -> ());
         let program =
           match Parse.parse_string ~filename:(label ^ ".cabol") source with
           | Error err -> failwith (Parse.format_error err)
           | Ok program -> program
         in
         let cps, _ = Cir_fixture.lower_with_locations program in
         let field_info = Field_analysis.analyze_program program cps in
         let input : Backend.Backend_input.t =
           {
             program = cps;
             source_files = [ { path = label ^ ".cabol"; content = Some source } ];
             field_strategy = Backend.Backend_input.Cabol_fields field_info;
             language_id = "cabol";
             language_version = "0.0.0";
             purpose = None;
             source_map_locs = None;
           }
         in
         let config =
           {
             (Backend.Backend_config.default ()) with
             Backend.Backend_config.emit_source_map = true;
             Backend.Backend_config.optimization = level;
           }
         in
         (match (Backend.Compile.compile_from_cps config input).artifacts with
         | None -> failwith "no artifacts"
         | Some arts ->
             let oc = open_out_bin out_path in
             Fun.protect
               ~finally:(fun () -> close_out_noerr oc)
               (fun () -> output_string oc arts.Backend.Backend_artifacts.uplc_text);
             (match arts.Backend.Backend_artifacts.source_map_v3 with
             | None -> failwith "no source map"
             | Some json ->
                 let mc = open_out_bin map_path in
                 Fun.protect
                   ~finally:(fun () -> close_out_noerr mc)
                   (fun () -> output_string mc json)));
         exit 0
       with exn ->
         (try
            let oc = open_out_bin err_path in
            Fun.protect
              ~finally:(fun () -> close_out_noerr oc)
              (fun () -> output_string oc (Printexc.to_string exn))
          with Sys_error _ -> ());
         exit 1))
  | pid ->
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          let msg = try read_file err_path with Sys_error _ -> "child failed" in
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove map_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure (Printf.sprintf "%s: map compile failed: %s" label msg));
      let uplc = read_file out_path in
      let map = read_file map_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove map_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ());
      (uplc, map))

let source_lines source =
  String.split_on_char '\n' source
  |> List.mapi (fun i l -> (i + 1, String.trim l))
  |> List.filter (fun (_, l) -> l <> "")

let test_f9_call_sites _ =
  require_pluc ();
  let source =
    probe_source
      ("PERFORM CHANGE.\nPERFORM CHANGE.\n" ^ check_ws "WS-X")
      [ ("CHANGE", "ADD 3 TO WS-X.") ]
  in
  let _uplc, map =
    compile_with_map ~label:"f9-map" ~source ~budget:(Some 0) Opt.O1
  in
  let json = Yojson.Safe.from_string map in
  let open Yojson.Safe.Util in
  let names = json |> member "names" |> to_list |> List.map to_string in
  let mappings = json |> member "mappings" |> to_string in
  let src = ref 0 in
  let ol = ref 0 in
  let oc = ref 0 in
  let nm = ref 0 in
  let found = ref [] in
  List.iter
    (fun line ->
      let gc = ref 0 in
      List.iter
        (fun seg ->
          if seg <> "" then (
            let d = vlq_decode seg in
            (match d with
            | g :: rest ->
                gc := !gc + g;
                (match rest with
                | s :: o :: c :: r ->
                    src := !src + s;
                    ol := !ol + o;
                    oc := !oc + c;
                    (match r with
                    | n :: _ ->
                        nm := !nm + n;
                        found := (!nm, !ol + 1) :: !found
                    | [] -> ())
                | _ -> ())
            | [] -> ())))
        (String.split_on_char ',' line))
    (String.split_on_char ';' mappings);
  let _ = src in
  let _ = oc in
  let _ = names in
  (* IR equivalent of the legacy [cabol_perf] name pin: call-site and
     shared-body segments carry the backend-owned shared-function
     binder [cir_fn_CHANGE_<n>] in the source-map names array. *)
  let perf_lines =
    List.fold_left
      (fun acc (n, line) ->
        if contains_inf "cir_fn_CHANGE" (List.nth names n) then line :: acc
        else acc)
      [] !found
    |> List.sort_uniq compare
  in
  let src_lines = source_lines source in
  let perform_lines =
    List.filter_map
      (fun (n, l) -> if starts_with "PERFORM" l then Some n else None)
      src_lines
  in
  let callee_lines =
    List.filter_map
      (fun (n, l) -> if l = "ADD 3 TO WS-X." then Some n else None)
      src_lines
  in
  List.iter
    (fun l ->
      assert_bool
        (Printf.sprintf "call site maps to PERFORM line %d" l)
        (List.mem l perf_lines))
    perform_lines;
  assert_bool "two distinct PERFORM call sites mapped"
    (List.length perform_lines = 2);
  (* The ADD in the shared body has its own operator span. Its
     binder names the function and both calls, not the ADD. *)
  assert_equal ~msg:"the shared body has one ADD" 1 (List.length callee_lines);
  List.iter
    (fun l ->
      assert_bool
        (Printf.sprintf "shared body keeps callee line %d" l)
        (List.for_all (fun expected ->
            List.exists (fun (n, line) ->
              line = l && List.nth names n = expected) !found) ["+"; "3"]))
    callee_lines

(* F10: the shipping-budget function form stays within the fixed
   evaluator's parser nesting limit on a source the old form
   compiled. Round-1 emitted 637,538 bytes failing with Term nesting
   too deep. *)
let f10_source =
  let filler = String.concat "" (List.init 800 (fun _ -> "           ADD 0 TO WS-Z.\n")) in
  probe_prefix
  ^ probe_lines
      "MOVE 2 TO WS-X.\nPERFORM OUTER.\nMOVE 5 TO WS-X.\nPERFORM OUTER.\nIF WS-Y = INPUT-N\nACCEPT\nELSE\nREJECT\nEND-IF."
  ^ "       OUTER.\n"
  ^ probe_lines "PERFORM INNER.\nPERFORM INNER."
  ^ "       INNER.\n" ^ probe_lines "ADD WS-X TO WS-Y." ^ filler
  ^ "       END CONTRACT REVIEW-PROBE.\n"

let test_f10_parseable _ =
  require_pluc ();
  let uplc = compile_isolated ~label:"f10-large" ~source:f10_source ~budget:None Opt.O1 in
  let uplc_path = Filename.temp_file "reg_d9_f10_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let err_path = Filename.temp_file "reg_d9_f10_" ".err" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove err_path with Sys_error _ -> ())
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --parse-only %s 2>%s" (Filename.quote uplc_path)
                 (Filename.quote err_path))
          in
          let err = try read_file err_path with Sys_error _ -> "" in
          assert_bool
            (Printf.sprintf "shipping-budget artifact parses (status %d err %s)" status (String.sub err 0 (min 200 (String.length err))))
            (status = 0)));
  let s14, o14 = eval_uplc uplc (spending_arg 14) in
  assert_bool "large nested read accepts 14" (s14 = 0);
  assert_equal ~msg:"accept yields unit" accept_unit (first_line o14);
  let s15, _ = eval_uplc uplc (spending_arg 15) in
  assert_bool "large nested read rejects 15" (s15 <> 0)

(* F10-nested (round 2): one large authored statement — 1,600 ADDs
   inside a single IF — bypasses the top-level statement chunking. The
   single-statement chunk was emitted as-is: 645,697 bytes failing
   pluc with Term nesting too deep at -O 1, where the pasted reference
   emits 92,148 parseable bytes. Round-2 default mode shared INNER,
   so this is a shipping-budget regression too. *)
let f10_nested_source =
  (* Nested statements carry no period — a period would end the IF's
     scope; indentation mirrors the reviewer's probe. *)
  let filler =
    String.concat "" (List.init 1600 (fun _ -> "               ADD 0 TO WS-Z\n"))
  in
  probe_prefix
  ^ probe_lines
      "MOVE 2 TO WS-X.\nPERFORM OUTER.\nMOVE 5 TO WS-X.\nPERFORM OUTER.\nIF WS-Y = INPUT-N\nACCEPT\nELSE\nREJECT\nEND-IF."
  ^ "       OUTER.\n"
  ^ probe_lines "PERFORM INNER.\nPERFORM INNER."
  ^ "       INNER.\n" ^ probe_lines "ADD WS-X TO WS-Y."
  ^ probe_lines "IF WS-X > 0" ^ filler ^ probe_lines "END-IF."
  ^ "       END CONTRACT REVIEW-PROBE.\n"

let check_parses_and_evaluates ~label uplc =
  let uplc_path = Filename.temp_file "reg_d9_f10n_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let oc = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () -> output_string oc uplc);
      let err_path = Filename.temp_file "reg_d9_f10n_" ".err" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove err_path with Sys_error _ -> ())
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --parse-only %s 2>%s" (Filename.quote uplc_path)
                 (Filename.quote err_path))
          in
          let err = try read_file err_path with Sys_error _ -> "" in
          assert_bool
            (Printf.sprintf "%s: artifact parses (status %d err %s)" label status
               (String.sub err 0 (min 200 (String.length err))))
            (status = 0)));
  let s14, o14 = eval_uplc uplc (spending_arg 14) in
  let brief output = String.sub output 0 (min 300 (String.length output)) in
  assert_bool
    (label ^ ": accepts 14 (status " ^ string_of_int s14 ^ " " ^ brief o14 ^ ")")
    (s14 = 0);
  assert_equal ~msg:(label ^ ": accept yields unit") accept_unit (first_line o14);
  let s15, o15 = eval_uplc uplc (spending_arg 15) in
  assert_bool
    (label ^ ": rejects 15 (status " ^ string_of_int s15 ^ " " ^ brief o15 ^ ")")
    (s15 <> 0)

let test_f10_nested_if _ =
  require_pluc ();
  let default_o1 =
    compile_isolated ~label:"f10-nested-default-O1" ~source:f10_nested_source
      ~budget:None Opt.O1
  in
  let default_o3 =
    compile_isolated ~label:"f10-nested-default-O3" ~source:f10_nested_source
      ~budget:None Opt.O3
  in
  let forced_o1 =
    compile_isolated ~label:"f10-nested-forced-O1" ~source:f10_nested_source
      ~budget:(Some 0) Opt.O1
  in
  (* The oversized single statement cannot stay shared at any budget:
     both modes fall back to the pasted form. *)
  assert_equal ~msg:"nested oversized statement stays pasted (byte-identical)"
    default_o1 forced_o1;
  check_parses_and_evaluates ~label:"f10-nested-default-O1" default_o1;
  check_parses_and_evaluates ~label:"f10-nested-default-O3" default_o3

(* Pre-existing pasted-form defects the reviewer found and this change
   left (recorded, not fixed here): EXIT PERFORM as a loop-body tail
   kept writes in forced mode while the pasted form lost them;
   non-terminal paragraphs lose writes in the pasted form. Forced-mode
   behavior here matches the round-1 table and must not change
   silently. Lane 40 (loop write threading for every program) repairs
   the EXIT PERFORM case in the pasted form: WS-X is 4 when the loop
   exits (1 before the loop, +1 per iteration, exit at 4), so the
   default mode now accepts 4 like the forced mode. Lane 41
   (loop-boundary write threading) repairs the nonterminal tail-loop
   case in the pasted form: CHANGE is a 3-iteration loop adding 1 to
   WS-X, performed twice, so WS-X is 6 and the default mode now
   accepts 6 like the forced mode. *)
let left_exit_source =
  probe_source
    ("PERFORM CHANGE.\nPERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10\nPERFORM CHANGE\nIF WS-X >= 4\nEXIT PERFORM\nEND-IF\nEND-PERFORM.\n"
    ^ check_ws "WS-X")
    [ ("CHANGE", "ADD 1 TO WS-X.") ]

let test_left_exit_perform _ =
  run_modes ~label:"left-exit" ~source:left_exit_source
    ~default_checks:[ (4, true); (5, false) ]
    ~forced_checks:[ (4, true); (5, false) ]

let left_tail_loop_source =
  probe_source
    ("PERFORM CHANGE.\nPERFORM CHANGE.\n" ^ check_ws "WS-X")
    [
      ( "CHANGE",
        "PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3\nADD 1 TO WS-X\nEND-PERFORM."
      );
    ]

let test_left_tail_loop _ =
  run_modes ~label:"left-tail-loop" ~source:left_tail_loop_source
    ~default_checks:[ (6, true); (7, false) ]
    ~forced_checks:[ (6, true); (7, false) ]

let suite =
  "reg_D9_perform_calls"
  >::: [
         "chain accepts at default budget" >:: test_chain_mode ~budget:None;
         "chain accepts at forced budget 0" >:: test_chain_mode ~budget:(Some 0);
         "chain default/forced parity" >:: test_chain_parity;
         "cu229 compiles within CPU bound" >:: test_cu229_compiles;
         "f1 nested read through callees" >:: test_f1_nested_read;
         "f2 thru uses shared function" >:: test_f2_thru;
         "f2 main plus pasted caller" >:: test_f2_main_and_para;
         "f2 varying loop tail call" >:: test_f2_varying_tail;
         "f2 until loop tail call" >:: test_f2_until_tail;
         "f3 loop reject rest runs" >:: test_f3_loop_reject_rest;
         "f3 call then tail loop" >:: test_f3_call_then_tail_loop;
         "f4 zero-result error order" >:: test_f4_error_order;
         "f5 goback write verdict" >:: test_f5_goback_write;
         "f5 transitive goback verdict" >:: test_f5_goback_transitive;
         "f5 shipping transitive goback verdict"
         >:: test_f5_goback_transitive_shipping;
         "f6 generated names cannot collide" >:: test_f6_names;
         "f7 linkage read as value parameter" >:: test_f7_linkage_read;
         "f7 linkage write refused (CBL-57)" >:: test_f7_linkage_write;
         "f7 observe direct refused (CBL-57)"
         >:: test_f7_observe_direct;
         "f7 observe transitive refused (CBL-57)"
         >:: test_f7_observe_transitive;
         "f7 observe loop refused (CBL-57)" >:: test_f7_observe_loop;
         "f8 over-budget punt stays silent" >:: test_f8_silent_punt;
         "f9 call-site source mappings" >:: test_f9_call_sites;
         "f10 budget artifact parses and evaluates" >:: test_f10_parseable;
         "f10 nested statement parses and evaluates" >:: test_f10_nested_if;
         "left-as-is exit perform" >:: test_left_exit_perform;
         "left-as-is nonterminal tail loop" >:: test_left_tail_loop;
       ]

let () = run_test_tt_main suite
