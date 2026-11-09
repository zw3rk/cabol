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

(** Lane 62: a shared PERFORM must capture an OCCURS *leaf* read as
    a raw table parameter.

    Lane 58 K1 dropped every PIC-bearing K_table mention from the
    shared-function capture set, so a shared body reading an OCCURS
    leaf (here [LENGTH OF INPUT-N], where [INPUT-N] sits under
    [G OCCURS 2 TIMES]) kept a bare reference with no binder and the
    compile died with [[BE-CPS-WF] Free variable INPUT-N] — at
    [CABOL_DEBUG_PERFORM_CALL_BUDGET=0], and in any paragraph large
    enough to exceed the ambient call budget with no override at all.
    The fixed selector keeps every PIC-bearing LINKAGE read a
    parameter and only withholds the PIC-directed unwrap from K_table
    names, so the call site passes the raw chain.

    Each case compiles a two-PERFORM program in-process at O3 and O1
    and evaluates it with the real [pluc] on PATH (fail closed when
    absent). The pasted form of this shape never compiles (the same
    bare reference is free there too — pinned Identical by
    reg_CBL37's [f2-len-occ-thr]), so there is no pasted twin to
    compare against: the test pins that the forced function path
    compiles (it died at compile time before the fix) and faults
    identically in every mode on datum shapes the chain cannot
    navigate. The over-budget twin shares naturally at the ambient
    budget and must agree with the forced run verdict for verdict. *)

let occurs_leaf_linkage =
  "       LINKAGE SECTION.\n       01 SCRIPT-CONTEXT.\n       05 TX.\n          10 FILLER PIC X.\n       05 RDM.\n          10 FILLER PIC X.\n       05 SCRIPT-INFO.\n          10 DATUM.\n             15 G OCCURS 2 TIMES.\n                20 INPUT-N PIC 9(3).\n"

let occurs_leaf_ws = "       01 L PIC 9(3) VALUE 0.\n"

let occurs_leaf_measure_body pads =
  String.concat "\n"
    ([ "           PERFORM MEASURE."; "           PERFORM MEASURE.";
       "           GOBACK RETURNING L."; "           MEASURE." ]
    @ List.map (fun s -> "           " ^ s) pads
    @ [ "           COMPUTE L = LENGTH OF INPUT-N." ])

let occurs_leaf_prog ~id ~pads =
  Printf.sprintf
    "       IDENTIFICATION DIVISION.\n       CONTRACT-ID. %s.\n       SCRIPT-PURPOSE. SPENDING.\n       ENVIRONMENT DIVISION.\n       CONFIGURATION SECTION.\n       COMPILER-TARGET. CARDANO-UPLC-V3.\n       DATA DIVISION.\n       WORKING-STORAGE SECTION.\n%s%s       PROCEDURE DIVISION.\n       MAIN-LOGIC.\n%s       END CONTRACT %s.\n"
    id occurs_leaf_ws occurs_leaf_linkage (occurs_leaf_measure_body pads) id

let occurs_leaf_small = occurs_leaf_prog ~id:"REG-C62-LEAF" ~pads:[]

let occurs_leaf_big =
  occurs_leaf_prog ~id:"REG-C62-LEAF-BIG"
    ~pads:(List.init 800 (fun _ -> "COMPUTE L = L + 1."))

let occurs_leaf_datum_zero = "Constr 0 [I 0]"
let occurs_leaf_datum_42 = "Constr 0 [I 42]"

(* Pinned first stderr lines on the datum shapes the DATUM.G.INPUT-N
   chain cannot navigate (the unfixed compiler died one stage
   earlier, refusing to compile at all). *)
let occurs_leaf_fault_zero =
  "Type mismatch: unConstrData() failed: empty Data"
let occurs_leaf_fault_42 =
  "Type mismatch: unConstrData((I 42)) failed: expected Constr, got \
   non-tagged data"

let assert_shared_path ~label uplc =
  assert_bool
    (label ^ ": expected the shared PERFORM function in the output")
    (count_sub "__cabol_perf_fn_" uplc > 0)

let check_fault ~label ~uplc ~arg ~want =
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
  assert_equal ~msg:(label ^ ": fault first line") want
    (after_marker lines)

let test_occurs_leaf_shared ~big _ =
  require_pluc ();
  let source = if big then occurs_leaf_big else occurs_leaf_small in
  let sname = if big then "over-budget" else "small" in
  List.iter
    (fun (level_name, level) ->
      let forced =
        compile_isolated
          ~label:("c62-occurs-leaf-" ^ sname ^ "-" ^ level_name)
          ~source ~budget:(Some 0) level
      in
      (* The forced budget must actually take the function path, or
         the verdict parity below proves nothing. *)
      assert_shared_path
        ~label:(sname ^ " " ^ level_name ^ " forced")
        forced;
      let ambient =
        if big then
          let uplc =
            compile_isolated
              ~label:("c62-occurs-leaf-" ^ sname ^ "-ambient-"
                     ^ level_name)
              ~source ~budget:None level
          in
          (* The over-budget twin must share with no override at all. *)
          assert_shared_path
            ~label:(sname ^ " " ^ level_name ^ " ambient")
            uplc;
          Some uplc
        else None
      in
      let zero = spending_arg occurs_leaf_datum_zero in
      let fortytwo = spending_arg occurs_leaf_datum_42 in
      check_fault
        ~label:(sname ^ " " ^ level_name ^ " forced zero")
        ~uplc:forced ~arg:zero ~want:occurs_leaf_fault_zero;
      check_fault
        ~label:(sname ^ " " ^ level_name ^ " forced 42")
        ~uplc:forced ~arg:fortytwo ~want:occurs_leaf_fault_42;
      (match ambient with
      | None -> ()
      | Some uplc ->
          check_fault
            ~label:(sname ^ " " ^ level_name ^ " ambient zero")
            ~uplc ~arg:zero ~want:occurs_leaf_fault_zero;
          check_fault
            ~label:(sname ^ " " ^ level_name ^ " ambient 42")
            ~uplc ~arg:fortytwo ~want:occurs_leaf_fault_42))
    levels

let () =
  run_test_tt_main
    ("reg_CBL58_perform_occurs_capture"
    >::: [
           "PIC 9 USAGE BYTE-STRING table capture" >:: test_shape bytes_shape;
           "PIC X(3) USAGE INTEGER table capture" >:: test_shape int_shape;
           "no-PIC table capture control" >:: test_shape nopick_shape;
           "lane62 OCCURS-leaf LENGTH shared capture (budget 0)"
           >:: test_occurs_leaf_shared ~big:false;
           "lane62 OCCURS-leaf LENGTH shared capture (over budget, ambient)"
           >:: test_occurs_leaf_shared ~big:true;
         ])
