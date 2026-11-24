(* Lane 94 r23 (ADDENDUM 13(6)): the R1 always-accept located warning.

   - [CLOG-W3105] with the exact sentence fires (as [r1_warning]) exactly
     on accept-everything artifacts: [main(_).] and its shapes (named
     head variable, literal-only bodies, pure helpers, negation over a
     failing context-free goal, count over a pure helper, multi-clause
     with an unconditional accept, any entry name).
   - Reject-all programs ([(lam ctx (error))]), R2 variable-head
     programs that read the context, and purposeful programs get NO
     warning.
   - The warning is located at the first entry clause (file:line:col);
     the artifact is byte-identical with and without the warning
     (asserted by the sweep evidence, not here). *)

open OUnit2

module Lower = Cabol_cardalog.Locked_lower
module R1 = Cabol_cardalog.R1_warning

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

let assert_no_warning ~filename source =
  let compiled = compile_exn ~filename source in
  match compiled.Lower.r1_warning with
  | None -> ()
  | Some _ -> assert_failure (filename ^ ": unexpected R1 warning")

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

let test_reject_all_silent _ =
  let source = skeleton ~module_name:"m" "main(_) :- 3 <= 2." in
  assert_rejects_or_reads ~filename:"strict.clog" source;
  assert_no_warning ~filename:"strict.clog" source

let test_reject_helper_silent _ =
  let source = skeleton ~module_name:"m" "main(_) :- ok(). ok() :- 3 <= 2." in
  assert_rejects_or_reads ~filename:"strict-helper.clog" source;
  assert_no_warning ~filename:"strict-helper.clog" source

let test_r2_silent _ =
  (* R2: a variable-head entry that reads the transaction. The artifact
     inspects its script-context argument, so no warning fires. *)
  let source =
    skeleton ~entry:"go/1" ~module_name:"m"
      "go(script_context(Tx, _, P)) :- tx_validity_start(Tx, From), \
       From >= 0."
  in
  assert_rejects_or_reads ~filename:"r2-var.clog" source;
  assert_no_warning ~filename:"r2-var.clog" source

let test_purposeful_silent _ =
  (* Imports resolve relative to the importing file, so the real path
     is the filename. *)
  let path =
    Filename.concat project_root
      "test/family/ledgershape/cardalog-unused-spending.clog"
  in
  let source = read_file path in
  assert_rejects_or_reads ~filename:path source;
  assert_no_warning ~filename:path source

let test_context_reader_silent _ =
  let path =
    Filename.concat project_root "test/cardalog/boundary_id/owner_wins.clog"
  in
  let source = read_file path in
  assert_rejects_or_reads ~filename:path source;
  assert_no_warning ~filename:path source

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
         "reject-all-silent" >:: test_reject_all_silent;
         "reject-helper-silent" >:: test_reject_helper_silent;
         "r2-silent" >:: test_r2_silent;
         "purposeful-silent" >:: test_purposeful_silent;
         "context-reader-silent" >:: test_context_reader_silent;
         "tracked-r1-after" >:: test_tracked_r1_after;
         "tracked-r1-before" >:: test_tracked_r1_before;
         "malformed-twin" >:: test_malformed_twin;
       ]

let () = run_test_tt_main suite
