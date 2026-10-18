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
let compile_isolated ~label ~source ~budget level =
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

let cu229_path =
  "examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.cabol"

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
        (Printf.sprintf "cu229 UPLC parses (status %d err %s)" status
           (String.sub err 0 (min 200 (String.length err))))
        (status = 0))

let suite =
  "reg_D9_perform_calls"
  >::: [
         "chain accepts at default budget" >:: test_chain_mode ~budget:None;
         "chain accepts at forced budget 0" >:: test_chain_mode ~budget:(Some 0);
         "chain default/forced parity" >:: test_chain_parity;
         "cu229 compiles within CPU bound" >:: test_cu229_compiles;
       ]

let () = run_test_tt_main suite
