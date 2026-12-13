(** reg_CBL58_perform_occurs_capture — lane 58 K1: a shared PERFORM must
    capture an OCCURS table as a table, PIC or not.

    The shared-function selector classified any LINKAGE name with a PIC
    as a scalar capture and unwrapped its whole Data list at the call
    site (unIData for PIC 9, unBData for PIC X). A checked
    [TBL PIC 9 USAGE BYTE-STRING OCCURS 2 TIMES] holding bytes passes the
    datum gate and ACCEPTs pasted, but the shared form faulted with
    [Type mismatch: unIData((List [B #616263, B #616263]))]; the
    [PIC X(3) USAGE INTEGER] twin applied [unBData] to [List [I 7, I 7]].
    The no-PIC twin always ACCEPTed (no PIC, no unwrap) — it stays as
    the control against overcorrection.

    Each case compiles a small two-PERFORM program in-process at the
    ambient budget (pasted, as today) and at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0] (every multi-site paragraph a
    shared function) and evaluates both with the real [pluc] on PATH
    (fail closed when absent), at default (O3) and O1: accept and reject
    inputs must give equal verdicts in both modes, and rejects must come
    from the script's own error term, never a builtin fault. The
    byte-inequality assertion pins that the forced run actually took the
    function path, so the verdict parity below is not vacuous. *)

open OUnit2
open Cabol_parser
open Cabol_cps

module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  if Sys.command "command -v pluc >/dev/null 2>&1" <> 0 then
    assert_failure
      "reg_CBL58_perform_occurs_capture requires pluc on PATH; refusing \
       to silently skip"

let linkage_of datum_group =
  Printf.sprintf
    {|       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
%s|}
    datum_group

let prog ~id ~table_decl ~check =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. %s.
       AUTHOR. "LANE-58-CABOL".
       DATE-WRITTEN. "2026-11-04".
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WS-PAD PIC 9.
%s
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN-LOGIC.
           PERFORM HELPER.
           PERFORM HELPER.
           ACCEPT.
       HELPER.
           IF FUNCTION %s
               CONTINUE
           ELSE
               REJECT
           END-IF.
       END CONTRACT %s.
|}
    id
    (linkage_of
       (Printf.sprintf
          {|             03 D USAGE DATA TAG 0 OPTIONAL.
                04 TBL %s OCCURS 2 TIMES.
|}
          table_decl))
    check id

(* Sixteen-field TxInfo template (field 7: the validity interval;
   field 8: the signatory list, empty here). *)
let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

(* Spending context whose datum is [datum_data] (UPLC Data text). *)
let spending_arg datum_data =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo datum_data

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

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

(** Compile with [CABOL_DEBUG_PERFORM_CALL_BUDGET] set to [budget] in a
    forked child only. OUnit2 fails tests that mutate their own
    environment, so the override must never touch this process's env;
    the child writes the UPLC to a file and the parent reads it back.
    [budget=None] compiles with the ambient environment (the pasted
    path unless the caller exported an override, which the suite never
    does). Mirrors reg_D9_perform_calls. *)
let compile_isolated ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_c58_uplc_" ".uplc" in
  let err_path = Filename.temp_file "reg_c58_err_" ".txt" in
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
  let uplc_path = Filename.temp_file "reg_c58_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "reg_c58_" ".out" in
      let stderr_path = Filename.temp_file "reg_c58_" ".err" in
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

let accept_unit = "(program 1.1.0 (con unit ()))"

let check_accept ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s" label
       status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal ~msg:(label ^ ": accept yields unit") accept_unit
    (first_line out)

let count_sub needle haystack =
  let n = String.length needle and h = String.length haystack in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub haystack i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

(* The reject must come from the script's own error term (the datum
   gate or the policy REJECT), not from a builtin fault: a fault means
   the shared capture still disagrees with the pasted reader on the
   wire shape. *)
(* Check the repeated paragraph itself. A single-use N or Q called
   inside M has its own sharing decision, independent of M's budget. *)
let shared_paragraphs uplc =
  List.fold_left (fun n name -> n + count_sub ("cir_fn_" ^ name ^ "_") uplc)
    0 [ "M"; "MEASURE"; "HELPER" ]

let check_reject ~label ~uplc ~arg =
  let status, out = eval_uplc uplc arg in
  let head = String.sub out 0 (min 300 (String.length out)) in
  assert_bool
    (Printf.sprintf "%s: expected REJECT (status <> 0), got %d out %s"
       label status head)
    (status <> 0);
  assert_bool
    (Printf.sprintf
       "%s: reject must be the script error term, not a type mismatch, \
        got %s" label head)
    (count_sub "Type mismatch" out = 0 && count_sub "Expected " out = 0);
  assert_bool
    (Printf.sprintf "%s: reject must reach the script error term, got %s"
       label head)
    (count_sub "Encountered error term" out > 0)

(* One PIC/USAGE shape: the table declaration, the element comparison,
   and accept/reject datum bodies. *)
type shape = {
  name : string;
  table_decl : string;
  check : string;
  accept_datum : string;
  bad_used_datum : string;
  short_datum : string;
}

let bytes_shape =
  {
    name = "9-bytes";
    table_decl = "PIC 9 USAGE BYTE-STRING";
    check = "EQUALS-BYTES(TBL(2), \"abc\")";
    accept_datum = "Constr 0 [List [B #616263, B #616263]]";
    bad_used_datum = "Constr 0 [List [I 7, B #616263]]";
    short_datum = "Constr 0 [List [B #616263]]";
  }

let int_shape =
  {
    name = "x-int";
    table_decl = "PIC X(3) USAGE INTEGER";
    check = "EQ-INTEGER(TBL(2), 7)";
    accept_datum = "Constr 0 [List [I 7, I 7]]";
    bad_used_datum = "Constr 0 [List [B #61, I 7]]";
    short_datum = "Constr 0 [List [I 7]]";
  }

(* Control: no PIC, so the old classifier never unwrapped. A fix that
   accidentally routes every table through the unwrap would break this
   twin instead. *)
let nopick_shape =
  {
    name = "no-pic";
    table_decl = "USAGE BYTE-STRING";
    check = "EQUALS-BYTES(TBL(2), \"abc\")";
    accept_datum = "Constr 0 [List [B #616263, B #616263]]";
    bad_used_datum = "Constr 0 [List [I 7, B #616263]]";
    short_datum = "Constr 0 [List [B #616263]]";
  }

let levels = [ ("default", Opt.O3); ("O1", Opt.O1) ]

let test_shape shape _ =
  require_pluc ();
  let source =
    prog ~id:("REG-C58-" ^ String.uppercase_ascii shape.name)
      ~table_decl:shape.table_decl ~check:shape.check
  in
  List.iter
    (fun (level_name, level) ->
      let pasted =
        compile_isolated
          ~label:("c58-" ^ shape.name ^ "-pasted-" ^ level_name)
          ~source ~budget:None level
      in
      let shared =
        compile_isolated
          ~label:("c58-" ^ shape.name ^ "-shared-" ^ level_name)
          ~source ~budget:(Some 0) level
      in
      (* The forced budget must actually take the function path, or the
         verdict parity below proves nothing. *)
      assert_bool
        (Printf.sprintf "%s %s: forced budget shares the helper"
           shape.name level_name)
        (pasted <> shared);
      let accept = spending_arg shape.accept_datum in
      check_accept
        ~label:(shape.name ^ " " ^ level_name ^ " pasted accept")
        ~uplc:pasted ~arg:accept;
      check_accept
        ~label:(shape.name ^ " " ^ level_name ^ " shared accept")
        ~uplc:shared ~arg:accept;
      let bad_used = spending_arg shape.bad_used_datum in
      check_reject
        ~label:(shape.name ^ " " ^ level_name ^ " pasted reject-used")
        ~uplc:pasted ~arg:bad_used;
      check_reject
        ~label:(shape.name ^ " " ^ level_name ^ " shared reject-used")
        ~uplc:shared ~arg:bad_used;
      let short = spending_arg shape.short_datum in
      check_reject
        ~label:(shape.name ^ " " ^ level_name ^ " pasted reject-short")
        ~uplc:pasted ~arg:short;
      check_reject
        ~label:(shape.name ^ " " ^ level_name ^ " shared reject-short")
        ~uplc:shared ~arg:short)
    levels

(** Lane 62 round 2: subscripted OCCURS-leaf reads navigate the
    table chain identically pasted and shared, so the capture keeps
    a subscripted-only leaf OUT of the linkage params (no leaf
    parameter is passed); a bare (unsubscripted) OCCURS leaf has no
    defined value on either path and refuses located CBL-81
    instead (pinned below at both budgets).

    Lane 58 K1 dropped every PIC-bearing K_table mention from the
    shared-function capture set, so a shared body reading an OCCURS
    leaf (here [INPUT-N(1)], where [INPUT-N] sits under
    [G OCCURS 2 TIMES]) kept a bare reference with no binder and the
    compile died with [[BE-CPS-WF] Free variable INPUT-N] — at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0], and in any paragraph large
    enough to exceed the ambient call budget with no override at all.

    Each value case compiles a two-PERFORM program in-process at O3
    and O1 and evaluates it with the real [pluc] on PATH (fail
    closed when absent): the forced-shared run must agree with the
    ambient-pasted run value-for-value on the well-formed datum
    (5, 7, 12 across the sub1/sub2/sum/redef shapes) and
    fault-for-fault on the short datum ([Encountered error term] for
    the index-2 shapes). The over-budget twin (800 pads) shares
    naturally at the ambient budget and must agree with the forced
    run for verdict. *)

let occurs_leaf_linkage =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES.\n                20 INPUT-N PIC 9(3).\n"

let occurs_leaf_ws = "       01 L PIC 9(3) VALUE 0.\n"

let occurs_leaf_linkage_redef =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES.\n                20 INPUT-N PIC 9(3).\n                20 INPUT-R REDEFINES INPUT-N PIC X(3).\n"

let occurs_leaf_measure_body pads tail =
  String.concat "\n"
    ([ "           PERFORM MEASURE."; "           PERFORM MEASURE.";
       "           GOBACK RETURNING L."; "           MEASURE." ]
    @ List.map (fun s -> "           " ^ s) pads
    @ List.map (fun s -> "           " ^ s) tail)

let occurs_leaf_prog ~id ~linkage ~pads ~tail =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s       END CONTRACT %s.\n"
    id occurs_leaf_ws linkage (occurs_leaf_measure_body pads tail) id

(* Well-formed datum: two table elements holding 5 and 7. Short datum:
   one element holding 5 (index-2 reads fault exactly as pasted). *)
let occurs_leaf_datum_well = "Constr 0 [List [Constr 0 [I 5], Constr 0 [I 7]]]"
let occurs_leaf_datum_short = "Constr 0 [List [Constr 0 [I 5]]]"

(* One value shape: the MEASURE tail, the wanted first stdout line on
   the well-formed datum, the short-datum verdict, and whether the
   ambient (default-budget) run must take the shared path. All verdicts
   are pinned to the pasted path and MAIN. *)
type occurs_leaf_value_shape = {
  vname : string;
  vlinkage : string;
  vpads : string list;
  vtail : string list;
  vwell : string;
  vshort : [ `Value of string | `Fault of string ];
  vambient_shared : bool;
}

let occurs_leaf_short_fault = "Evaluation error: Encountered error term"

let occurs_leaf_value_shapes =
  [ { vname = "sub1"; vlinkage = occurs_leaf_linkage; vpads = [];
      vtail = [ "COMPUTE L = INPUT-N(1)." ];
      vwell = "(program 1.1.0 (con integer 5))";
      vshort = `Value "(program 1.1.0 (con integer 5))";
      vambient_shared = false };
    { vname = "sub2"; vlinkage = occurs_leaf_linkage; vpads = [];
      vtail = [ "COMPUTE L = INPUT-N(2)." ];
      vwell = "(program 1.1.0 (con integer 7))";
      vshort = `Fault occurs_leaf_short_fault;
      vambient_shared = false };
    { vname = "sum"; vlinkage = occurs_leaf_linkage; vpads = [];
      vtail = [ "COMPUTE L = INPUT-N(1) + INPUT-N(2)." ];
      vwell = "(program 1.1.0 (con integer 12))";
      vshort = `Fault occurs_leaf_short_fault;
      vambient_shared = false };
    { vname = "redef"; vlinkage = occurs_leaf_linkage_redef; vpads = [];
      vtail = [ "COMPUTE L = INPUT-N(1)." ];
      vwell = "(program 1.1.0 (con integer 5))";
      vshort = `Value "(program 1.1.0 (con integer 5))";
      vambient_shared = false };
    { vname = "cmp-big"; vlinkage = occurs_leaf_linkage;
      vpads = List.init 800 (fun _ -> "COMPUTE L = L + 1.");
      vtail =
        [ "IF INPUT-N(2) = 7"; "COMPUTE L = 1"; "ELSE"; "COMPUTE L = 2";
          "END-IF." ];
      vwell = "(program 1.1.0 (con integer 1))";
      vshort = `Fault occurs_leaf_short_fault;
      vambient_shared = true } ]

let assert_shared_path ~label uplc =
  assert_bool
    (label ^ ": expected the shared PERFORM function in the output")
    (shared_paragraphs uplc > 0)

let check_stdout_first ~label ~uplc ~arg ~want =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s" label
       status
       (String.sub out 0 (min 200 (String.length out))))
    (status = 0);
  assert_equal ~msg:(label ^ ": value") want (first_line out)

let check_stderr_first ~label ~uplc ~arg ~want =
  let status, out = eval_uplc uplc arg in
  assert_bool
    (Printf.sprintf "%s: expected FAULT (status <> 0), got %d" label
       status)
    (status <> 0);
  let lines = String.split_on_char '\n' out in
  let rec after_marker = function
    | [] -> assert_failure (label ^ ": no [stderr] section in pluc output")
    | l :: rest ->
        if String.trim l = "[stderr]" then (
          match rest with
          | f :: _ -> String.trim f
          | [] -> assert_failure (label ^ ": empty [stderr] section"))
        else after_marker rest
  in
  (* The evaluator prefixes the message with the generated temporary
     file and UPLC position. Remove exactly that variable prefix. *)
  let line = after_marker lines in
  let actual = match String.split_on_char ':' line with
    | file :: row :: col :: message
      when Filename.check_suffix file ".uplc"
        && int_of_string_opt row <> None && int_of_string_opt col <> None ->
        String.trim (String.concat ":" message)
    | _ -> line in
  assert_equal ~printer:Fun.id ~msg:(label ^ ": fault first line") want actual

let test_occurs_leaf_value shape _ =
  require_pluc ();
  let source =
    occurs_leaf_prog
      ~id:("REG-C62-" ^ String.uppercase_ascii shape.vname)
      ~linkage:shape.vlinkage ~pads:shape.vpads ~tail:shape.vtail
  in
  List.iter
    (fun (level_name, level) ->
      let forced =
        compile_isolated
          ~label:("c62-leaf-" ^ shape.vname ^ "-forced-" ^ level_name)
          ~source ~budget:(Some 0) level
      in
      (* The forced budget must actually take the function path, or
         the verdict parity below proves nothing. *)
      assert_shared_path
        ~label:(shape.vname ^ " " ^ level_name ^ " forced")
        forced;
      let ambient =
        compile_isolated
          ~label:("c62-leaf-" ^ shape.vname ^ "-ambient-" ^ level_name)
          ~source ~budget:None level
      in
      if shape.vambient_shared then
        (* The over-budget twin must share with no override at all. *)
        assert_shared_path
          ~label:(shape.vname ^ " " ^ level_name ^ " ambient")
          ambient
      else
        assert_bool
          (shape.vname ^ " " ^ level_name
         ^ " ambient: expected the pasted path")
          (shared_paragraphs ambient = 0);
      let well = spending_arg occurs_leaf_datum_well in
      let short = spending_arg occurs_leaf_datum_short in
      check_stdout_first
        ~label:(shape.vname ^ " " ^ level_name ^ " forced well")
        ~uplc:forced ~arg:well ~want:shape.vwell;
      check_stdout_first
        ~label:(shape.vname ^ " " ^ level_name ^ " ambient well")
        ~uplc:ambient ~arg:well ~want:shape.vwell;
      (match shape.vshort with
      | `Value want ->
          check_stdout_first
            ~label:(shape.vname ^ " " ^ level_name ^ " forced short")
            ~uplc:forced ~arg:short ~want;
          check_stdout_first
            ~label:(shape.vname ^ " " ^ level_name ^ " ambient short")
            ~uplc:ambient ~arg:short ~want
      | `Fault want ->
          check_stderr_first
            ~label:(shape.vname ^ " " ^ level_name ^ " forced short")
            ~uplc:forced ~arg:short ~want;
          check_stderr_first
            ~label:(shape.vname ^ " " ^ level_name ^ " ambient short")
            ~uplc:ambient ~arg:short ~want))
    levels

(** Lane 68: loops inside shared PERFORM paragraphs (loop tails).

    A shared-function body ending in an inline loop dropped its return
    continuation: loop exits sit in an argument position of the fix
    spine, invisible to the chunk-level terminal-unit splice, so the
    call evaluated to the body's value and the caller never resumed
    (every loop-tailed paragraph gave [(con unit ())] at b0, with or
    without SEARCH). And a TEST BEFORE ([PerformUntil]/[PerformTimes])
    loop whose body ends in an accumulator write lost that
    accumulator from the copy dataflow gate ([rebound_drivers]
    mistook the body write for the machinery counter increment), so
    the second pasted copy fell back outside the first copy's scope
    and its loop inits restarted from stale outer bindings
    ([until_add]: 333 not 663; [until_search]: 111 not 221).

    Each value case compiles a two-PERFORM program in-process at O3
    and O1 and evaluates it with the real [pluc] on PATH (fail closed
    when absent): the forced-shared run must agree with the
    ambient-pasted run value-for-value on the well-formed datum, and
    the over-budget twin (1500 neutral pads) shares naturally at the
    ambient budget and must agree with the forced run. SEARCH rows
    also pin the not-found datum value and fault-for-fault on the
    short datum. Non-SEARCH rows read no datum, so they have no
    malformed twins. Every cell fails on MAIN or BASE: the shared
    legs gave [(con unit ())], the [until_add]/[until_search]
    ambient legs gave 333/111.

    Lane 68 r2 adds one cell per review-r1 shape and row class. The
    [until_compute*] cells pin the B1 fix (a COMPUTE-written
    accumulator stays in the gate however it is lowered); the
    [varying_compute]/[times_compute]/[until_move] cells pin the
    machinery path (the VARYING/TIMES counter is still stripped);
    the [until_then_*] cells pin the B2 fix (the chunk tail runs
    after a paragraph call, THRU, nested loop, or call-armed IF);
    [until_setcond] pins an 88-condition SET last write and
    [until_search_compute] a COMPUTE inside SEARCH WHEN. *)

let loop_tail_ws =
  "       01 L PIC 9(3) VALUE 0.\n       01 S PIC 9(5) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       01 K PIC 9(3) VALUE 0.\n"

let loop_tail_prog ~extra_ws ~id ~main ~paras =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s%s       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s%s       END CONTRACT %s.\n"
    id loop_tail_ws extra_ws occurs_leaf_linkage
    (String.concat ""
       (List.map (fun l -> "           " ^ l ^ "\n") main))
    (String.concat ""
       (List.map
          (fun (name, body) ->
            "       " ^ name ^ ".\n"
            ^ String.concat ""
                (List.map (fun l -> "           " ^ l ^ "\n") body))
          paras))
    id

(* Not-found datum: two table elements holding 5 and 5 (no 7, so no
   WHEN fires and every SEARCH exhausts). *)
let loop_tail_datum_notfound =
  "Constr 0 [List [Constr 0 [I 5], Constr 0 [I 5]]]"

(* One loop-tail shape: the full MAIN-LOGIC lines, the named
   paragraphs, the wanted first stdout line on the well-formed
   datum, the optional not-found value, the optional short-datum
   verdict, and whether the over-budget twin runs. *)
type loop_tail_shape = {
  lname : string;
  lmain : string list;
  lparas : (string * string list) list;
  lwell : string;
  lnotfound : string option;
  lshort : [ `Value of string | `Fault of string ] option;
  lbig : bool;
  lextra_ws : string;
}

let loop_tail_big_pads = List.init 1500 (fun _ -> "ADD 0 TO L.")

let loop_tail_value name =
  "(program 1.1.0 (con integer " ^ name ^ "))"

let loop_tail_shapes =
  [
    {
      lname = "times-add";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 3 TIMES";
              "ADD 1 TO L";
              "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
        ];
      lwell = loop_tail_value "606";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-add";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "663";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "varying-add";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM VARYING K FROM 1 BY 1 UNTIL K > 3";
              "ADD 1 TO L";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "664";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "testafter-add";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 5 TO K.";
              "PERFORM WITH TEST AFTER UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 10 TO L";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "2206";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "times-zero";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 0 TIMES";
              "ADD 1 TO L";
              "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
        ];
      lwell = loop_tail_value "0";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-immediate";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 5 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 10 TO L";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "5";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "times-search";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 1 TIMES";
              "SEARCH G";
              "WHEN INPUT-N(G_IDX) = 7";
              "ADD 1 TO L";
              "END-SEARCH";
              "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
        ];
      lwell = loop_tail_value "202";
      lnotfound = None;
      lshort = Some (`Fault occurs_leaf_short_fault);
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-search";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K = 1";
              "ADD 1 TO K";
              "SEARCH G";
              "WHEN INPUT-N(G_IDX) = 7";
              "ADD 1 TO L";
              "END-SEARCH";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "221";
      lnotfound = Some (loop_tail_value "1");
      lshort = Some (`Fault occurs_leaf_short_fault);
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "varying-search";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM VARYING K FROM 1 BY 1 UNTIL K > 1";
              "SEARCH G";
              "WHEN INPUT-N(G_IDX) = 7";
              "ADD 1 TO L";
              "END-SEARCH";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "222";
      lnotfound = None;
      lshort = Some (`Fault occurs_leaf_short_fault);
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "nested-times";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 2 TIMES";
              "PERFORM 3 TIMES";
              "ADD 1 TO L";
              "END-PERFORM";
              "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
        ];
      lwell = loop_tail_value "1212";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "loop-calls-para";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "PERFORM N.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 2 TIMES"; "PERFORM N"; "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
          ("N", [ "ADD 1 TO L." ]);
        ];
      lwell = loop_tail_value "504";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "exit-perform";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 5 TIMES";
              "ADD 1 TO L";
              "IF L = 2";
              "EXIT PERFORM";
              "END-IF";
              "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
        ];
      lwell = loop_tail_value "707";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "exit-cycle";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 3 TIMES";
              "ADD 1 TO K";
              "IF K = 2";
              "EXIT PERFORM CYCLE";
              "END-IF";
              "ADD 10 TO L";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "5506";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-notail";
      lmain = [ "PERFORM M."; "PERFORM M."; "COMPUTE R = L."; "GOBACK RETURNING R." ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
            ] );
        ];
      lwell = loop_tail_value "6";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "times-tailonly";
      lmain = [ "PERFORM M."; "PERFORM M."; "COMPUTE R = L."; "GOBACK RETURNING R." ];
      lparas =
        [ ("M", [ "PERFORM 3 TIMES"; "ADD 1 TO L"; "END-PERFORM." ]) ];
      lwell = loop_tail_value "6";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "testafter-tailonly";
      lmain = [ "PERFORM M."; "PERFORM M."; "COMPUTE R = L."; "GOBACK RETURNING R." ];
      lparas =
        [
          ( "M",
            [
              "PERFORM WITH TEST AFTER UNTIL L > 2";
              "ADD 1 TO L";
              "END-PERFORM.";
            ] );
        ];
      lwell = loop_tail_value "4";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    (* Lane 68 r2 B1: COMPUTE as the last body write (was stripped as
       machinery; HEAD default gave the stale-restart values). *)
    {
      lname = "until-compute";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "COMPUTE L = L + 1";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "663";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-compute-mul";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "COMPUTE L = L * 2 + 1";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "6933";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-compute-div";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "COMPUTE L = (L + 10) / 2";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "993";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-compute-k";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "COMPUTE L = L + K";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "1323";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    (* Lane 68 r2 machinery guards: the VARYING/TIMES counter is
       still stripped (nothing about these values changes, but an
       over-correction that kept every rebound name would push here
       and change the shared path). *)
    {
      lname = "varying-compute";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM VARYING K FROM 1 BY 1 UNTIL K > 3";
              "COMPUTE L = L + 1";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "664";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "times-compute";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 3 TIMES";
              "COMPUTE L = L + 1";
              "END-PERFORM.";
              "COMPUTE S = L.";
            ] );
        ];
      lwell = loop_tail_value "606";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-move";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "MOVE K TO L";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "333";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-ifarm-compute";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "IF K > 1";
              "COMPUTE L = L * 10";
              "ELSE";
              "COMPUTE L = L + 1";
              "END-IF";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "1111003";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-search-compute";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K = 1";
              "ADD 1 TO K";
              "SEARCH G";
              "WHEN INPUT-N(G_IDX) = 7";
              "COMPUTE L = L + 1";
              "END-SEARCH";
              "END-PERFORM.";
              "COMPUTE S = L * 10 + K.";
            ] );
        ];
      lwell = loop_tail_value "221";
      lnotfound = Some (loop_tail_value "1");
      lshort = Some (`Fault occurs_leaf_short_fault);
      lbig = true;
      lextra_ws = "";
    };
    (* Lane 68 r2 B2: a loop followed by a paragraph call at the tail
       of a shared paragraph (every shared leg gave unit). *)
    {
      lname = "until-then-para";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
              "PERFORM N.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K." ]);
        ];
      lwell = loop_tail_value "663";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-then-para-shared";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "PERFORM N.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
              "PERFORM N.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K." ]);
        ];
      lwell = loop_tail_value "663";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "times-then-para";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM 3 TIMES";
              "ADD 1 TO L";
              "END-PERFORM.";
              "PERFORM N.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K."; "ADD 10 TO S." ]);
        ];
      lwell = loop_tail_value "670";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "varying-then-para";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "PERFORM VARYING K FROM 1 BY 1 UNTIL K > 3";
              "ADD 1 TO L";
              "END-PERFORM.";
              "PERFORM N.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K." ]);
        ];
      lwell = loop_tail_value "664";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "testafter-then-para";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 5 TO K.";
              "PERFORM WITH TEST AFTER UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 10 TO L";
              "END-PERFORM.";
              "PERFORM N.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K." ]);
        ];
      lwell = loop_tail_value "2206";
      lnotfound = None;
      lshort = None;
      lbig = true;
      lextra_ws = "";
    };
    {
      lname = "until-then-thru";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
              "PERFORM N THRU O.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K." ]);
          ("O", [ "ADD 100 TO S." ]);
        ];
      lwell = loop_tail_value "763";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-then-nested";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
              "PERFORM 2 TIMES";
              "ADD 1 TO S";
              "END-PERFORM.";
            ] );
        ];
      lwell = loop_tail_value "604";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-then-ifpara";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "END-PERFORM.";
              "IF K > 2";
              "PERFORM N";
              "ELSE";
              "PERFORM O";
              "END-IF.";
            ] );
          ("N", [ "COMPUTE S = L * 10 + K." ]);
          ("O", [ "COMPUTE S = 0." ]);
        ];
      lwell = loop_tail_value "663";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws = "";
    };
    {
      lname = "until-setcond";
      lmain =
        [
          "PERFORM M.";
          "PERFORM M.";
          "COMPUTE R = L * 100 + S.";
          "GOBACK RETURNING R.";
        ];
      lparas =
        [
          ( "M",
            [
              "MOVE 0 TO K.";
              "PERFORM UNTIL K > 2";
              "ADD 1 TO K";
              "ADD 1 TO L";
              "SET F-ON TO TRUE";
              "END-PERFORM.";
              "IF F-ON";
              "COMPUTE S = L * 10 + K";
              "ELSE";
              "COMPUTE S = 0";
              "END-IF.";
            ] );
        ];
      lwell = loop_tail_value "663";
      lnotfound = None;
      lshort = None;
      lbig = false;
      lextra_ws =
        "       01 F PIC 9 VALUE 0.\n          88 F-ON VALUE 1.\n";
    };
  ]

let test_loop_tail_value shape _ =
  require_pluc ();
  let small =
    loop_tail_prog
      ~id:("REG-C68-" ^ String.uppercase_ascii shape.lname)
      ~main:shape.lmain ~paras:shape.lparas ~extra_ws:shape.lextra_ws
  in
  let big_src =
    loop_tail_prog
      ~id:("REG-C68-" ^ String.uppercase_ascii shape.lname ^ "-BIG")
      ~extra_ws:shape.lextra_ws
      ~main:shape.lmain
      ~paras:
        (List.map
           (fun (n, b) ->
             if n = "M" then (n, loop_tail_big_pads @ b) else (n, b))
           shape.lparas)
  in
  (* The IF-arm twin has 18 expanded nodes, above the default 16.
     Exercise it under a larger budget too so both paths run. *)
  let small_cases =
    if shape.lname = "until-ifarm-compute" then
      [ ("", small, None, true); ("-pasted", small, Some 512, false) ]
    else [ ("", small, None, false) ]
  in
  let sources =
    if shape.lbig then small_cases @ [ ("-big", big_src, None, true) ]
    else small_cases
  in
  List.iter
    (fun (level_name, level) ->
      List.iter
        (fun (tag, source, budget, ambient_shared) ->
          let forced =
            compile_isolated
              ~label:
                ("c68-loop-" ^ shape.lname ^ tag ^ "-forced-"
               ^ level_name)
              ~source ~budget:(Some 0) level
          in
          (* The forced budget must actually take the function path,
             or the value below proves nothing. *)
          assert_shared_path
            ~label:(shape.lname ^ tag ^ " " ^ level_name ^ " forced")
            forced;
          let ambient =
            compile_isolated
              ~label:
                ("c68-loop-" ^ shape.lname ^ tag ^ "-ambient-"
               ^ level_name)
              ~source ~budget level
          in
          if ambient_shared then
            (* The over-budget twin must share with no override. *)
            assert_shared_path
              ~label:(shape.lname ^ tag ^ " " ^ level_name ^ " ambient")
              ambient
          else
            assert_bool
              (shape.lname ^ tag ^ " " ^ level_name
             ^ " ambient: expected the pasted path")
              (shared_paragraphs ambient = 0);
          let well = spending_arg occurs_leaf_datum_well in
          check_stdout_first
            ~label:(shape.lname ^ tag ^ " " ^ level_name ^ " forced well")
            ~uplc:forced ~arg:well ~want:shape.lwell;
          check_stdout_first
            ~label:(shape.lname ^ tag ^ " " ^ level_name ^ " ambient well")
            ~uplc:ambient ~arg:well ~want:shape.lwell;
          (match shape.lnotfound with
          | None -> ()
          | Some want ->
              let arg = spending_arg loop_tail_datum_notfound in
              check_stdout_first
                ~label:
                  (shape.lname ^ tag ^ " " ^ level_name ^ " forced notfound")
                ~uplc:forced ~arg ~want;
              check_stdout_first
                ~label:
                  (shape.lname ^ tag ^ " " ^ level_name ^ " ambient notfound")
                ~uplc:ambient ~arg ~want);
          (match shape.lshort with
          | None -> ()
          | Some (`Value want) ->
              let arg = spending_arg occurs_leaf_datum_short in
              check_stdout_first
                ~label:
                  (shape.lname ^ tag ^ " " ^ level_name ^ " forced short")
                ~uplc:forced ~arg ~want;
              check_stdout_first
                ~label:
                  (shape.lname ^ tag ^ " " ^ level_name ^ " ambient short")
                ~uplc:ambient ~arg ~want
          | Some (`Fault want) ->
              let arg = spending_arg occurs_leaf_datum_short in
              check_stderr_first
                ~label:
                  (shape.lname ^ tag ^ " " ^ level_name ^ " forced short")
                ~uplc:forced ~arg ~want;
              check_stderr_first
                ~label:
                  (shape.lname ^ tag ^ " " ^ level_name ^ " ambient short")
                ~uplc:ambient ~arg ~want))
        sources)
    levels

(** Lane 64: the combination — a nested read [INPUT-N(1)] ([G OCCURS
    2 TIMES] > [H] > leaf) in an over-budget shared paragraph that also
    contains a lane-62 subscripted flat read [F-LEAF(2)]. The paragraph
    is padded past the ambient call budget so both the default and the
    budget-0 compile take the shared-PERFORM path (asserted by marker);
    both must evaluate to 9 on the well-formed datum ([INPUT-N(1)] = 5
    through the [H] wrapper, [F-LEAF(2)] = 4 direct). On MAIN the same
    program compiles and faults on every datum (probed r2:
    [unConstrData] on the table list at default and budget 0). *)

let combo_linkage =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES.\n                20 H.\n                   25 INPUT-N PIC 9(3).\n             15 F OCCURS 2 TIMES.\n                20 F-LEAF PIC 9(3).\n"

(* G elements hold 5 and 7 through the H wrapper; F elements hold 3
   and 4 directly: 5 + 4 = 9. *)
let combo_datum_well =
  "Constr 0 [List [Constr 0 [Constr 0 [I 5]], Constr 0 [Constr 0 [I 7]]], \
   List [Constr 0 [I 3], Constr 0 [I 4]]]"

let test_combo_nested_flat _ =
  require_pluc ();
  let source =
    occurs_leaf_prog ~id:"REG-C64-COMBO" ~linkage:combo_linkage
      ~pads:(List.init 800 (fun _ -> "COMPUTE L = L + 1."))
      ~tail:[ "COMPUTE L = INPUT-N(1) + F-LEAF(2)." ]
  in
  List.iter
    (fun (level_name, level) ->
      let forced =
        compile_isolated
          ~label:("c64-combo-forced-" ^ level_name)
          ~source ~budget:(Some 0) level
      in
      assert_shared_path
        ~label:("combo " ^ level_name ^ " forced")
        forced;
      let ambient =
        compile_isolated
          ~label:("c64-combo-ambient-" ^ level_name)
          ~source ~budget:None level
      in
      (* The over-budget twin shares with no override at all. *)
      assert_shared_path
        ~label:("combo " ^ level_name ^ " ambient")
        ambient;
      let well = spending_arg combo_datum_well in
      check_stdout_first
        ~label:("combo " ^ level_name ^ " forced well")
        ~uplc:forced ~arg:well ~want:"(program 1.1.0 (con integer 9))";
      check_stdout_first
        ~label:("combo " ^ level_name ^ " ambient well")
        ~uplc:ambient ~arg:well ~want:"(program 1.1.0 (con integer 9))")
    levels

(* Forked-child compile expecting a refusal: the child sets the budget
   override, runs the transform, and reports the outcome back as text;
   the parent asserts the located CBL-81 refusal. Mirrors
   compile_isolated, which asserts success instead. *)
let compile_isolated_refusal ~label ~source ~budget level =
  let out_path = Filename.temp_file "reg_c62_ref_" ".txt" in
  let err_path = Filename.temp_file "reg_c62_ref_" ".err" in
  (match Unix.fork () with
  | 0 -> (
      (match budget with
      | Some n ->
          Unix.putenv "CABOL_DEBUG_PERFORM_CALL_BUDGET"
            (string_of_int n)
      | None -> ());
      let verdict =
        match Parse.parse_string ~filename:(label ^ ".cabol") source with
        | Error err -> "PARSE-ERROR: " ^ Parse.format_error err
        | Ok program -> (
            (try
               let cps, _ =
                 Cir_fixture.lower_with_locations program
               in
                 let field_info =
                   Field_analysis.analyze_program program cps
                 in
                 let input : Backend.Backend_input.t =
                   { program = cps;
                     source_files =
                       [ { path = label ^ ".cabol";
                           content = Some source } ];
                     field_strategy =
                       Backend.Backend_input.Cabol_fields field_info;
                     language_id = "cabol";
                     language_version = "0.0.0";
                     purpose = None;
                     source_map_locs = None }
                 in
                 let config =
                   { (Backend.Backend_config.default ()) with
                     optimization = level }
                 in
                 let outcome =
                   Backend.Compile.compile_from_cps config input
                 in
                 match outcome.artifacts with
                 | Some _ -> "COMPILED"
                 | None ->
                     "BACKEND-REFUSAL: "
                     ^ String.concat "; "
                         (List.map Backend.Diagnostic.to_string
                            outcome.diagnostics)
               with
              | Transform_error.Error err ->
                  "REFUSAL: " ^ Transform_error.to_string err
              | exn -> "EXN: " ^ Printexc.to_string exn))
      in
      (try
         let oc = open_out_bin out_path in
         Fun.protect
           ~finally:(fun () -> close_out_noerr oc)
           (fun () -> output_string oc verdict)
       with Sys_error _ -> ());
      exit 0)
  | pid ->
      let _, status = Unix.waitpid [] pid in
      (match status with
      | Unix.WEXITED 0 -> ()
      | _ ->
          (try Sys.remove out_path with Sys_error _ -> ());
          (try Sys.remove err_path with Sys_error _ -> ());
          assert_failure
            (Printf.sprintf "%s: refusal child failed" label)));
  let verdict = read_file out_path in
  (try Sys.remove out_path with Sys_error _ -> ());
  (try Sys.remove err_path with Sys_error _ -> ());
  verdict

let index_sub needle hay =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then None
    else if String.sub hay i n = needle then Some i
    else go (i + 1)
  in
  go 0

(* 1-based (line, col) of [needle] in [source]. *)
let locate_in_source ~label source needle =
  let lines = String.split_on_char '\n' source in
  let rec go n = function
    | [] -> assert_failure (label ^ ": needle not in source: " ^ needle)
    | l :: rest -> (
        match index_sub needle l with
        | Some i -> (n, i + 1)
        | None -> go (n + 1) rest)
  in
  go 1 lines

let occurs_leaf_bare_source =
  occurs_leaf_prog ~id:"REG-C62-BARE" ~linkage:occurs_leaf_linkage
    ~pads:[] ~tail:[ "COMPUTE L = LENGTH OF INPUT-N." ]

let occurs_leaf_bare_message =
  "error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2 \
   TIMES); use a subscript, e.g. INPUT-N(1)"

let test_occurs_leaf_bare_refusal ~budget_name ~budget _ =
  List.iter
    (fun (level_name, level) ->
      let label = "c62-leaf-bare-" ^ budget_name ^ "-" ^ level_name in
      let verdict =
        compile_isolated_refusal ~label ~source:occurs_leaf_bare_source
          ~budget level
      in
      (* The diagnostic locates at the LENGTH OF expression. *)
      let line, col =
        locate_in_source ~label occurs_leaf_bare_source "LENGTH OF"
      in
      let want =
        Printf.sprintf "REFUSAL: %s.cabol:%d:%d: %s" label line col
          occurs_leaf_bare_message
      in
      assert_equal ~printer:Fun.id ~msg:(label ^ ": refusal") want verdict)
    levels

(** Lane 68 r2: VARYING MAP loops inside shared PERFORM paragraphs.
    Same value contract as [loop_tail_shapes] but over a MAP-OF table:
    [map_compute] pins the B1 fix (a COMPUTE-written accumulator stays
    in the gate; the second pasted copy restarted from zero), and
    [map_then_para] pins the B2 fix (the chunk tail runs after the
    paragraph call; the shared legs gave unit). Datum: one entry
    1 -> 9, so N goes 9 then 18 and R is 18. *)

let loop_tail_map_ws =
  "       01 N PIC 9(5) VALUE 0.\n       01 R PIC 9(5) VALUE 0.\n       01 KK PIC 9(5) VALUE 0.\n       01 VV PIC 9(5) VALUE 0.\n"

let loop_tail_map_linkage =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 INPUT-DATA.\n             15 MP MAP-OF INTEGER TO INTEGER.\n"

let loop_tail_map_prog ~id ~paras =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n           PERFORM M.\n           PERFORM M.\n           COMPUTE R = N.\n           GOBACK RETURNING R.\n%s       END CONTRACT %s.\n"
    id loop_tail_map_ws loop_tail_map_linkage
    (String.concat ""
       (List.map
          (fun (name, body) ->
            "       " ^ name ^ ".\n"
            ^ String.concat ""
                (List.map (fun l -> "           " ^ l ^ "\n") body))
          paras))
    id

let loop_tail_map_datum = "Constr 0 [Map [(I 1, I 9)]]"

type loop_tail_map_shape = {
  mname : string;
  mparas : (string * string list) list;
}

let loop_tail_map_shapes =
  [
    {
      mname = "map-compute";
      mparas =
        [
          ( "M",
            [
              "PERFORM VARYING KK, VV IN MP";
              "COMPUTE N = N + VV";
              "END-PERFORM.";
            ] );
        ];
    };
    {
      mname = "map-then-para";
      mparas =
        [
          ( "M",
            [
              "PERFORM VARYING KK, VV IN MP";
              "COMPUTE N = N + VV";
              "END-PERFORM.";
              "PERFORM Q.";
            ] );
          ("Q", [ "COMPUTE R = N." ]);
        ];
    };
  ]

let loop_tail_map_big_pads = List.init 1500 (fun _ -> "ADD 0 TO N.")

let test_loop_tail_map_value shape _ =
  require_pluc ();
  let small =
    loop_tail_map_prog
      ~id:("REG-C68-" ^ String.uppercase_ascii shape.mname)
      ~paras:shape.mparas
  in
  let big_src =
    loop_tail_map_prog
      ~id:("REG-C68-" ^ String.uppercase_ascii shape.mname ^ "-BIG")
      ~paras:
        (List.map
           (fun (n, b) ->
             if n = "M" then (n, loop_tail_map_big_pads @ b) else (n, b))
           shape.mparas)
  in
  let want = loop_tail_value "18" in
  List.iter
    (fun (level_name, level) ->
      List.iter
        (fun (tag, source, ambient_shared) ->
          let forced =
            compile_isolated
              ~label:("c68-map-" ^ shape.mname ^ tag ^ "-forced-" ^ level_name)
              ~source ~budget:(Some 0) level
          in
          assert_shared_path
            ~label:(shape.mname ^ tag ^ " " ^ level_name ^ " forced")
            forced;
          let ambient =
            compile_isolated
              ~label:("c68-map-" ^ shape.mname ^ tag ^ "-ambient-" ^ level_name)
              ~source ~budget:None level
          in
          if ambient_shared then
            assert_shared_path
              ~label:(shape.mname ^ tag ^ " " ^ level_name ^ " ambient")
              ambient
          else
            assert_bool
              (shape.mname ^ tag ^ " " ^ level_name
             ^ " ambient: expected the pasted path")
              (shared_paragraphs ambient = 0);
          let well = spending_arg loop_tail_map_datum in
          check_stdout_first
            ~label:(shape.mname ^ tag ^ " " ^ level_name ^ " forced well")
            ~uplc:forced ~arg:well ~want;
          check_stdout_first
            ~label:(shape.mname ^ tag ^ " " ^ level_name ^ " ambient well")
            ~uplc:ambient ~arg:well ~want)
        [ ("", small, false); ("-big", big_src, true) ])
    levels

let () =
  run_test_tt_main
    ("reg_CBL58_perform_occurs_capture"
    >::: (([
             "PIC 9 USAGE BYTE-STRING table capture"
             >:: test_shape bytes_shape;
             "PIC X(3) USAGE INTEGER table capture"
             >:: test_shape int_shape;
             "no-PIC table capture control" >:: test_shape nopick_shape;
           ]
           @ List.map
               (fun shape ->
                 ("lane62 shared PERFORM subscripted OCCURS-leaf value: "
                ^ shape.vname)
                 >:: test_occurs_leaf_value shape)
               occurs_leaf_value_shapes
           @ [ "lane64 nested+flat combo in shared paragraph"
                 >:: test_combo_nested_flat;
               "lane62 bare OCCURS-leaf LENGTH refusal (default budget)"
               >:: test_occurs_leaf_bare_refusal ~budget_name:"default"
                    ~budget:None;
               "lane62 bare OCCURS-leaf LENGTH refusal (budget 0)"
               >:: test_occurs_leaf_bare_refusal ~budget_name:"b0"
                    ~budget:(Some 0);
             ]
           @ List.map
               (fun shape ->
                 ("lane68 shared PERFORM loop tail value: " ^ shape.lname)
                 >:: test_loop_tail_value shape)
               loop_tail_shapes
           @ List.map
               (fun shape ->
                 ("lane68 shared PERFORM map loop tail value: " ^ shape.mname)
                 >:: test_loop_tail_map_value shape)
               loop_tail_map_shapes)))
