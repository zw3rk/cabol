(* Lane 94 r23 (ADDENDUM 13(6)): the R1 always-accept located warning,
   extended in lane 94 r27 B5 (review r25 + controller ruling under
   ADDENDUM 15) from whole-artifact accept-everything to per-entry-clause
   accept-everything and to purpose-agnostic (R2) unconditional-accept
   scripts.

   - [CLOG-W3105] with the exact sentence fires (as [r1_warning]) exactly
     on accept-everything artifacts: [main(_).] and its shapes (named
     head variable, literal-only bodies, pure helpers, negation over a
     failing context-free goal, count over a pure helper, any entry
     name), multi-clause programs with an unconditional clause in either
     position (at every -O level), and R2 variable-head programs whose
     body accepts unconditionally (bare destructure, named destructure,
     negation over an empty relation).
   - Reject-all programs ([(lam ctx (error))]), R2 variable-head
     programs that read the transaction, and purposeful programs get NO
     warning (at any level, on [check] or [compile]).
   - The warning is located at the first entry clause (file:line:col);
     the artifact is byte-identical with and without the warning
     (asserted by the sweep evidence, not here).
   - The semantic battery below proves the warned artifacts accept all
     six Plutus V3 purposes through the pinned pluc (R1 shapes also
     accept a bare integer argument; R2 shapes reject it — the
     well-formedness boundary), and that silent programs reject a
     well-formed context of another purpose. *)

open OUnit2

module Lower = Cabol_cardalog.Locked_lower
module R1 = Cabol_cardalog.R1_warning
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process
module OL = Cabol_common.Optimization_level

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path = In_channel.with_open_text path In_channel.input_all

let skeleton ?(entry = "main/1") ~module_name body =
  Printf.sprintf
    ":- module(%s, [%s]).\n\
     :- use_module(cardano_plutus_v3).\n\
     :- plutus(v3).\n\
     :- export_validator(%s).\n\
     %s\n"
    module_name entry entry body

let compile_exn ~filename source =
  match Lower.compile ~filename source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s must lower: %s: %s" filename error.Lower.code
           error.Lower.message)
  | Ok compiled -> compiled

let artifacts_exn ~filename source =
  let compiled = compile_exn ~filename source in
  match compiled.Lower.outcome.Cabol_backend.Compile.artifacts with
  | None -> assert_failure (filename ^ ": compile returned no artifacts")
  | Some arts -> (compiled, arts)

let assert_accepts ~filename source =
  let _, arts = artifacts_exn ~filename source in
  assert_bool
    (filename ^ " accepts every transaction")
    (R1.accepts_everything arts)

let assert_rejects_or_reads ~filename source =
  let _, arts = artifacts_exn ~filename source in
  assert_bool
    (filename ^ " is not R1")
    (not (R1.accepts_everything arts))

let assert_warn_span ~filename ~line ~column source =
  let compiled = compile_exn ~filename source in
  match compiled.Lower.r1_warning with
  | None -> assert_failure (filename ^ ": expected an R1 warning")
  | Some span ->
      let pos = span.Cabol_cardalog.Syntax.start_pos in
      assert_equal ~msg:(filename ^ ": warning line") line pos.Cabol_cardalog.Syntax.line;
      assert_equal ~msg:(filename ^ ": warning column") column
        pos.Cabol_cardalog.Syntax.column

let test_code_and_message _ =
  assert_equal ~msg:"warning code" "CLOG-W3105" R1.code;
  assert_equal ~msg:"warning sentence"
    "this script accepts every transaction (no purpose declared)" R1.message

let test_format _ =
  let span =
    {
      Cabol_cardalog.Syntax.start_pos =
        { filename = "f.clog"; line = 5; column = 1 };
      end_pos = { filename = "f.clog"; line = 5; column = 8 };
    }
  in
  assert_equal ~msg:"compile line"
    "cardalog compile: warning: CLOG-W3105: f.clog:5:1: this script \
     accepts every transaction (no purpose declared)"
    (R1.format ~command:"compile" span);
  assert_equal ~msg:"check line"
    "cardalog check: warning: CLOG-W3105: f.clog:5:1: this script accepts \
     every transaction (no purpose declared)"
    (R1.format ~command:"check" span)

let test_bare_ignore _ =
  let source = skeleton ~module_name:"m" "main(_)." in
  assert_accepts ~filename:"r1-bare.clog" source;
  assert_warn_span ~filename:"r1-bare.clog" ~line:5 ~column:1 source

let test_named_head _ =
  let source = skeleton ~module_name:"m" "main(X)." in
  assert_accepts ~filename:"r1-named.clog" source;
  assert_warn_span ~filename:"r1-named.clog" ~line:5 ~column:1 source

let test_literal_body _ =
  let source = skeleton ~module_name:"m" "main(_) :- 1 <= 2." in
  assert_accepts ~filename:"r1-literal.clog" source;
  assert_warn_span ~filename:"r1-literal.clog" ~line:5 ~column:1 source

let test_ground_equal _ =
  let source = skeleton ~module_name:"m" "main(_) :- 1 = 1." in
  assert_accepts ~filename:"r1-equal.clog" source;
  assert_warn_span ~filename:"r1-equal.clog" ~line:5 ~column:1 source

let test_pure_helper _ =
  let source = skeleton ~module_name:"m" "main(_) :- ok(). ok()." in
  assert_accepts ~filename:"r1-helper.clog" source;
  assert_warn_span ~filename:"r1-helper.clog" ~line:5 ~column:1 source

let test_negation _ =
  let source = skeleton ~module_name:"m" "main(_) :- not(bad()). bad() :- 3 <= 2." in
  assert_accepts ~filename:"r1-negation.clog" source;
  assert_warn_span ~filename:"r1-negation.clog" ~line:5 ~column:1 source

let test_count _ =
  let source =
    skeleton ~module_name:"m" "main(_) :- count(ok(), N), N >= 1. ok()."
  in
  assert_accepts ~filename:"r1-count.clog" source;
  assert_warn_span ~filename:"r1-count.clog" ~line:5 ~column:1 source

let test_multi_clause _ =
  let source = skeleton ~module_name:"m" "main(_). main(_) :- 3 <= 2." in
  assert_accepts ~filename:"r1-multi.clog" source;
  assert_warn_span ~filename:"r1-multi.clog" ~line:5 ~column:1 source

let levels =
  [ ("default", None);
    ("-O 0", Some OL.O0);
    ("-O 1", Some OL.O1);
    ("-O 2", Some OL.O2);
    ("-O 3", Some OL.O3) ]

let warning_at ~filename ?(level = None) source =
  match
    Lower.compile_with ?requested_optimization:level ~quiet:true ~filename
      source
  with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s must lower: %s: %s" filename error.Lower.code
           error.Lower.message)
  | Ok compiled -> compiled.Lower.r1_warning

let assert_warns_everywhere ~filename ~line ~column source =
  List.iter
    (fun (lname, level) ->
      match warning_at ~filename ~level source with
      | None ->
          assert_failure
            (Printf.sprintf "%s: expected an R1 warning at %s" filename lname)
      | Some span ->
          let pos = span.Cabol_cardalog.Syntax.start_pos in
          assert_equal ~msg:(filename ^ " warning line at " ^ lname) line
            pos.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(filename ^ " warning column at " ^ lname) column
            pos.Cabol_cardalog.Syntax.column)
    levels;
  (match Lower.r1_check_warning ~filename source with
  | None ->
      assert_failure (filename ^ ": expected an R1 warning on check")
  | Some _ -> ())

let assert_silent_everywhere ~filename source =
  List.iter
    (fun (lname, level) ->
      match warning_at ~filename ~level source with
      | None -> ()
      | Some _ ->
          assert_failure
            (Printf.sprintf "%s: unexpected R1 warning at %s" filename lname))
    levels;
  (match Lower.r1_check_warning ~filename source with
  | None -> ()
  | Some _ -> assert_failure (filename ^ ": unexpected R1 warning on check"))

let test_reject_all_silent _ =
  let source = skeleton ~module_name:"m" "main(_) :- 3 <= 2." in
  assert_rejects_or_reads ~filename:"strict.clog" source;
  assert_silent_everywhere ~filename:"strict.clog" source

let test_reject_helper_silent _ =
  let source = skeleton ~module_name:"m" "main(_) :- ok(). ok() :- 3 <= 2." in
  assert_rejects_or_reads ~filename:"strict-helper.clog" source;
  assert_silent_everywhere ~filename:"strict-helper.clog" source

let test_r2_silent _ =
  (* R2: a variable-head entry that reads the transaction. The artifact
     inspects its script-context argument, so no warning fires — at any
     -O level or on check. *)
  let source =
    skeleton ~entry:"go/1" ~module_name:"m"
      "go(script_context(Tx, _, P)) :- tx_validity_start(Tx, From), \
       From >= 0."
  in
  assert_silent_everywhere ~filename:"r2-var.clog" source

(* B5 (lane 94 r27): a multi-clause entry with an unconditional clause
   warns at every -O level and on check, whichever position the
   unconditional clause takes. *)
let test_multi_clause_unconditional_first _ =
  let source =
    skeleton ~entry:"go/1" ~module_name:"m"
      "go(_). go(script_context(_, _, spending_script(_, _)))."
  in
  assert_warns_everywhere ~filename:"r1-or-spend.clog" ~line:5 ~column:1
    source

let test_multi_clause_unconditional_second _ =
  let source =
    skeleton ~entry:"go/1" ~module_name:"m"
      "go(script_context(_, _, spending_script(_, _))). go(_)."
  in
  assert_warns_everywhere ~filename:"spend-or-r1.clog" ~line:5 ~column:1
    source

(* B5 (lane 94 r27, controller ruling under ADDENDUM 15): a
   purpose-agnostic (R2) entry whose body accepts unconditionally warns
   at every -O level and on check — it accepts every well-formed
   transaction. *)
let test_r2_unconditional_wild _ =
  let source = skeleton ~entry:"go/1" ~module_name:"m" "go(script_context(_, _, _))." in
  assert_warns_everywhere ~filename:"r2-wild.clog" ~line:5 ~column:1 source

let test_r2_unconditional_named _ =
  let source =
    skeleton ~entry:"go/1" ~module_name:"m" "go(script_context(Tx, R, I))."
  in
  assert_warns_everywhere ~filename:"r2-named.clog" ~line:5 ~column:1 source

let test_r2_unconditional_negation _ =
  (* The [bad/1] relation is empty on every well-formed transaction:
     its single clause fails on the ground input, so the negation
     always succeeds. *)
  let source =
    skeleton ~entry:"go/1" ~module_name:"m"
      "go(script_context(_, _, _)) :- not(bad(1)). bad(1) :- 1 > 2."
  in
  assert_warns_everywhere ~filename:"r2-neg.clog" ~line:5 ~column:1 source

let test_purposeful_silent _ =
  (* Imports resolve relative to the importing file, so the real path
     is the filename. *)
  let path =
    Filename.concat project_root
      "test/family/ledgershape/cardalog-unused-spending.clog"
  in
  let source = read_file path in
  assert_rejects_or_reads ~filename:path source;
  assert_silent_everywhere ~filename:path source

let test_context_reader_silent _ =
  let path =
    Filename.concat project_root "test/cardalog/boundary_id/owner_wins.clog"
  in
  let source = read_file path in
  assert_rejects_or_reads ~filename:path source;
  assert_silent_everywhere ~filename:path source

let test_tracked_r1_after _ =
  let path =
    Filename.concat project_root
      "test/cardalog/boundary_id/unused_ctx_after.clog"
  in
  let source = read_file path in
  assert_accepts ~filename:path source;
  assert_warn_span ~filename:path ~line:6 ~column:1 source

let test_tracked_r1_before _ =
  let path =
    Filename.concat project_root
      "test/cardalog/boundary_id/unused_ctx_before.clog"
  in
  let source = read_file path in
  assert_accepts ~filename:path source;
  assert_warn_span ~filename:path ~line:6 ~column:1 source

let test_malformed_twin _ =
  let source = skeleton ~module_name:"m" "main(_) :- 1 <= ." in
  match Lower.compile ~filename:"malformed.clog" source with
  | Error _ -> ()
  | Ok _ -> assert_failure "malformed body must refuse, not warn"

(* ---------- semantic battery: warned artifacts accept every purpose ---------- *)

(* The only evaluator (common rules): pinned store path, not PATH. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes s = U.B (Bytes.of_string s)

(* Well-formed ScriptInfo per Plutus V3 purpose (tags and shapes follow
   the review-r25 Q6 encodings, also pinned by test_purpose_evidence). *)
let si_spending = constr 1 [ constr 0 [ bytes (String.make 32 't'); U.I Z.zero ]; constr 1 [] ]
let si_minting = constr 0 [ bytes (String.make 28 'd') ]
let si_rewarding = constr 2 [ constr 1 [ bytes (String.make 28 's') ] ]
let si_certifying =
  constr 3 [ U.I Z.zero; constr 0 [ constr 0 [ bytes (String.make 28 'c') ]; constr 1 [] ] ]
let si_voting =
  constr 4 [ constr 1 [ constr 0 [ bytes (String.make 28 'v') ] ] ]
let si_proposing =
  constr 5
    [ U.I (Z.of_int 7);
      constr 0 [ U.I Z.zero; constr 0 [ bytes (String.make 28 'r') ]; constr 6 [] ] ]

let purposes =
  [ ("spending", si_spending);
    ("minting", si_minting);
    ("rewarding", si_rewarding);
    ("certifying", si_certifying);
    ("voting", si_voting);
    ("proposing", si_proposing) ]

let spending_fixture =
  F.Spending
    {
      tx_id = "tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 0;
      lovelace_have = 0;
      lovelace_need = 0;
      datum_beneficiary = "cust";
    }

let base_ctx = F.to_script_context_data spending_fixture

let ctx_with_info info =
  match base_ctx with
  | U.Constr (tag, [ txinfo; redeemer; U.Constr _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pinned pluc is required") (Sys.file_exists pluc_bin);
  match
    Pluc.with_temp_files ~prefix:"clog_r1bat_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:pluc_bin
                ~argv:[| pluc_bin; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_pluc_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && contains_sub ~sub:"(con unit ())" output)

let assert_pluc_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected rejection, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output))

let program_text ~label ?(level = None) source =
  match Lower.compile_with ?requested_optimization:level ~filename:label source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.Lower.code
           error.Lower.message)
  | Ok lowered -> (
      match lowered.Lower.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

(* Every warned shape accepts all six purposes at default and -O1;
   [also_i0] pins the R1/R2 boundary (R1 accepts a bare integer
   argument, R2 rejects it as malformed). *)
let battery ~label ~also_i0 source =
  let default_program = program_text ~label source in
  let o1_program = program_text ~label ~level:(Some OL.O1) source in
  List.iter
    (fun (pname, info) ->
      assert_pluc_accept ~label:(label ^ " " ^ pname ^ " default")
        default_program (ctx_with_info info);
      assert_pluc_accept ~label:(label ^ " " ^ pname ^ " O1") o1_program
        (ctx_with_info info))
    purposes;
  let i0 = U.I Z.zero in
  (if also_i0 then assert_pluc_accept ~label:(label ^ " bare-I0") default_program i0
   else assert_pluc_reject ~label:(label ^ " bare-I0") default_program i0)

let test_battery_r1 _ =
  battery ~label:"r1" ~also_i0:true (skeleton ~module_name:"m" "main(_).")

let test_battery_r1_or_spend _ =
  battery ~label:"r1-or-spend" ~also_i0:true
    (skeleton ~entry:"go/1" ~module_name:"m"
       "go(_). go(script_context(_, _, spending_script(_, _))).")

let test_battery_spend_or_r1 _ =
  battery ~label:"spend-or-r1" ~also_i0:true
    (skeleton ~entry:"go/1" ~module_name:"m"
       "go(script_context(_, _, spending_script(_, _))). go(_).")

let test_battery_r2_wild _ =
  battery ~label:"r2-wild" ~also_i0:false
    (skeleton ~entry:"go/1" ~module_name:"m" "go(script_context(_, _, _)).")

let test_battery_r2_named _ =
  battery ~label:"r2-named" ~also_i0:false
    (skeleton ~entry:"go/1" ~module_name:"m" "go(script_context(Tx, R, I)).")

let test_battery_r2_neg _ =
  battery ~label:"r2-neg" ~also_i0:false
    (skeleton ~entry:"go/1" ~module_name:"m"
       "go(script_context(_, _, _)) :- not(bad(1)). bad(1) :- 1 > 2.")

(* Silence is correct, not just absent: a purposeful program rejects a
   well-formed context of another purpose. *)
let test_silent_rejects_other_purpose _ =
  let path =
    Filename.concat project_root
      "test/family/ledgershape/cardalog-unused-spending.clog"
  in
  let program = program_text ~label:"purposeful" (read_file path) in
  assert_pluc_reject ~label:"purposeful spending rejects minting" program
    (ctx_with_info si_minting)

let suite =
  "r1-warning"
  >::: [
         "code-and-message" >:: test_code_and_message;
         "format" >:: test_format;
         "bare-ignore" >:: test_bare_ignore;
         "named-head" >:: test_named_head;
         "literal-body" >:: test_literal_body;
         "ground-equal" >:: test_ground_equal;
         "pure-helper" >:: test_pure_helper;
         "negation" >:: test_negation;
         "count" >:: test_count;
         "multi-clause" >:: test_multi_clause;
         "multi-clause-unconditional-first-warns-everywhere"
         >:: test_multi_clause_unconditional_first;
         "multi-clause-unconditional-second-warns-everywhere"
         >:: test_multi_clause_unconditional_second;
         "r2-unconditional-wild-warns-everywhere"
         >:: test_r2_unconditional_wild;
         "r2-unconditional-named-warns-everywhere"
         >:: test_r2_unconditional_named;
         "r2-unconditional-negation-warns-everywhere"
         >:: test_r2_unconditional_negation;
         "reject-all-silent" >:: test_reject_all_silent;
         "reject-helper-silent" >:: test_reject_helper_silent;
         "r2-silent" >:: test_r2_silent;
         "purposeful-silent" >:: test_purposeful_silent;
         "context-reader-silent" >:: test_context_reader_silent;
         "tracked-r1-after" >:: test_tracked_r1_after;
         "tracked-r1-before" >:: test_tracked_r1_before;
         "malformed-twin" >:: test_malformed_twin;
         "battery-r1-accepts-all-purposes" >:: test_battery_r1;
         "battery-r1-or-spend-accepts-all-purposes"
         >:: test_battery_r1_or_spend;
         "battery-spend-or-r1-accepts-all-purposes"
         >:: test_battery_spend_or_r1;
         "battery-r2-wild-accepts-all-purposes" >:: test_battery_r2_wild;
         "battery-r2-named-accepts-all-purposes" >:: test_battery_r2_named;
         "battery-r2-neg-accepts-all-purposes" >:: test_battery_r2_neg;
         "silent-purposeful-rejects-other-purpose"
         >:: test_silent_rejects_other_purpose;
       ]

let () = run_test_tt_main suite
