(* CardaLog check-class directives on the locked vesting route. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Surface = Cabol_cardalog.Locked_surface
module Lower = Cabol_cardalog.Locked_lower
module Tooling = Cabol_cardalog.Cardalog_tooling
module FP = Cabol_cardalog.Family_ports

let fixture =
  let root =
    match Sys.getenv_opt "CARDALOG_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.clog"

let read path = In_channel.with_open_text path In_channel.input_all

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let insert_after_first line src =
  match String.index_opt src '\n' with
  | None -> src ^ "\n" ^ line ^ "\n"
  | Some i ->
      String.sub src 0 (i + 1)
      ^ line
      ^ "\n"
      ^ String.sub src (i + 1) (String.length src - i - 1)

let diag_text diags =
  String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string diags)

let uplc_of (compiled : Lower.compiled) =
  match compiled.outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error compiled.outcome.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      let diagnostics =
        match compiled.outcome.artifacts with
        | None -> compiled.outcome.diagnostics
        | Some _ -> compiled.outcome.diagnostics
      in
      assert_failure ("compile failed: " ^ diag_text diagnostics)

let compile ~filename src =
  match Lower.compile ~filename src with
  | Error error -> Error (Printf.sprintf "%s: %s" error.code error.message)
  | Ok compiled -> Ok compiled

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let directives_of ~filename src =
  match Surface.check_program_typed ~filename src with
  | Error error -> assert_failure error.message
  | Ok typed -> Surface.unchecked_directives ~filename typed

let test_source_directive _ =
  let src = insert_after_first ":- unchecked(ledger_context)." (read fixture) in
  let dirs = directives_of ~filename:"file.clog" src in
  let policy = CP.merge ~cli:CP.empty_cli ~source:dirs in
  assert_bool "ledger off" (not policy.CP.ledger_context);
  assert_bool "fault stays" policy.CP.fault_guards;
  assert_bool "purpose stays" policy.CP.purpose;
  let lines = CP.warning_lines policy in
  assert_equal ~printer:string_of_int 1 (List.length lines);
  assert_bool "location" (contains (List.hd lines) "file.clog:2:1");
  assert_bool "class" (contains (List.hd lines) "ledger-context")

let test_unknown_class _ =
  let src = ":- module(m, [c/1]).\n:- unchecked(nope).\n" in
  match Surface.check_program_typed ~filename:"bad.clog" src with
  | Ok _ -> assert_failure "unknown class was accepted"
  | Error error ->
      assert_bool "ledger" (contains error.message "ledger_context");
      assert_bool "fault" (contains error.message "fault_guards");
      assert_bool "purpose" (contains error.message "purpose")

let test_checked_beats_source _ =
  let src = insert_after_first ":- unchecked(ledger_context)." (read fixture) in
  let dirs = directives_of ~filename:"audit.clog" src in
  match CP.add_checked CP.empty_cli "all" with
  | Error msg -> assert_failure msg
  | Ok cli ->
      let policy = CP.merge ~cli ~source:dirs in
      assert_bool "all on" (not (CP.any_off policy));
      assert_equal [] (CP.warning_lines policy)

(* Lane 94 r25 (ADDENDUM 12(3)(7)): the retired bounded entry refuses
   every non-locked source with the one located CLOG-SURFACE-RETIRED
   diagnostic before any check-class logic runs. The CLI no-artifact
   half lives in test_locked_route.ml on the same retired fixture. *)
module Syn = Cabol_cardalog.Syntax

let assert_retired_refused ~label path =
  match
    Tooling.compile_bounded_auth_structured ~params_sidecar:None
      ~input_file:path
  with
  | Ok _ -> assert_failure (label ^ ": retired route accepted a non-locked source")
  | Error failure ->
      assert_equal ~msg:(label ^ ": code") "CLOG-SURFACE-RETIRED"
        failure.Tooling.code;
      assert_equal ~msg:(label ^ ": phase") Tooling.Phase_parse
        failure.Tooling.phase;
      let span = failure.Tooling.span in
      assert_equal ~msg:(label ^ ": located span at 1:1") (1, 1, 1, 1)
        ( span.Syn.start_pos.Syn.line,
          span.Syn.start_pos.Syn.column,
          span.Syn.end_pos.Syn.line,
          span.Syn.end_pos.Syn.column );
      assert_bool (label ^ ": guidance names the locked forward form")
        (contains
           (Tooling.format_compile_failure failure)
           "examples/cardalog/shared_signer.clog")

let test_surface_refuses ctx =
  let dir = bracket_tmpdir ctx in
  let path = Filename.concat dir "other.clog" in
  Out_channel.with_open_text path (fun oc ->
      Out_channel.output_string oc ":- unchecked(purpose).\n");
  assert_retired_refused ~label:"surface" path

(* Lane 78: the bounded-auth port threads no check policy, so a class
   it cannot drop is refused (CLOG-E2840, route typed) instead of
   compiling the checked program silently. The in-source directive
   origin is pinned here; the command line routes through the same
   effective policy. *)
let bounded_source_with_directive ~directive ctx =
  let root =
    match Sys.getenv_opt "CARDALOG_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  let path =
    Filename.concat root "test/cardalog/fixtures/lc2_bounded_auth.clog"
  in
  let source = read path in
  let dir = bracket_tmpdir ctx in
  let out_path = Filename.concat dir "bounded.clog" in
  Out_channel.with_open_text out_path (fun oc ->
      Out_channel.output_string oc (directive ^ "\n" ^ source));
  out_path

(* Lane 94 r25: the CLOG-E2840 typed-route contract survives only on the
   Family_ports exact ports (green cells below); the bounded entry now
   pins the retirement refusal at the same terminality. *)
let assert_bounded_refused ~label path =
  assert_retired_refused ~label path

let test_bounded_refuses_ledger_context ctx =
  assert_bounded_refused ~label:"ledger-context"
    (bounded_source_with_directive ~directive:":- unchecked(ledger_context)." ctx)

let test_bounded_refuses_fault_guards ctx =
  assert_bounded_refused ~label:"fault-guards"
    (bounded_source_with_directive ~directive:":- unchecked(fault_guards)." ctx)

(* Lane 78r2 B1: the fixed-fragment exact ports thread no check
   policy, so a class they cannot drop is refused (CLOG-E2840, route
   typed) instead of compiling the checked program silently — the same
   claim-then-refuse contract as the bounded-auth port. A miss still
   falls through to the next port. The checked twin proves the port
   claims the program, so the refusal cell cannot pass vacuously. *)
let exact_port_cases =
  [
    ( "constr-redeemer",
      "pred constr_redeemer(integer::in) is semidet.\n\
       pred claim() is semidet.\n\
       claim() :- constr_redeemer(1).\n" );
    (* The shipped shared_valid_from.clog moved to a locked module (FAM-1
       rewrite); the exact-port refusal below runs on its pre-rewrite
       typed form, which keeps the fixed-fragment shape the ports claim. *)
    ("validity-only",
     "pred tx_validity_lower(integer::out) is semidet.\n\
      pred shared_valid_from() is semidet.\n\
      shared_valid_from() :- tx_validity_lower(L), L >= 1000.\n");
    (* The shipped FC05 claim.clog moved to a locked module (FAM-1 rewrite);
       the exact-port refusal below runs on its pre-rewrite typed form with
       the beneficiary atom spelled as a validated key (FAM-2), which keeps
       the fixed-fragment shape the ports claim. *)
    ( "fc05-claim",
      "pred tx_signatory(payment_key_hash::out) is nondet.\n\
       pred beneficiary(payment_key_hash::in) is semidet.\n\
       pred tx_validity_lower(integer::out) is semidet.\n\
       pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
       pred fc05_claim(integer::out, integer::out) is semidet.\n\
       beneficiary(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
       fc05_claim(Paid, Lower) :-\n\
         beneficiary(Ben),\n\
         tx_signatory(Ben),\n\
         sum(tx_output(Ben, Amount), Amount, Paid),\n\
         Paid >= 40,\n\
         tx_validity_lower(Lower),\n\
         Lower >= 1000.\n" );
  ]

let assert_exact_checked ~label src =
  match FP.try_typed_residual_with ~filename:(label ^ ".clog") src with
  | None -> assert_failure (label ^ ": checked program claimed by no route")
  | Some outcome ->
      let open Cabol_backend in
      (match outcome.Compile.artifacts with
      | None ->
          assert_failure
            (label ^ ": checked program failed: " ^ diag_text outcome.Compile.diagnostics)
      | Some _ -> ())

let assert_exact_refused ~label src directive =
  match FP.try_typed_residual_with ~filename:(label ^ ".clog") (directive ^ "\n" ^ src) with
  | None -> assert_failure (label ^ ": no route claimed the program")
  | Some outcome ->
      let open Cabol_backend in
      (match outcome.Compile.artifacts with
      | Some _ ->
          assert_failure (label ^ ": exact port compiled under an unchecked class")
      | None -> ());
      assert_bool (label ^ ": expected a compile error")
        (Diagnostic.has_error outcome.Compile.diagnostics);
      let codes =
        List.map (fun (d : Diagnostic.t) -> d.Diagnostic.code) outcome.Compile.diagnostics
      in
      assert_bool (label ^ ": expected CLOG-E2840, got " ^ String.concat "," codes)
        (List.mem "CLOG-E2840" codes);
      assert_bool (label ^ ": route typed")
        (List.exists
           (fun (d : Diagnostic.t) -> contains d.Diagnostic.message "route typed refuses")
           outcome.Compile.diagnostics)

let test_exact_ports_refuse_ledger_context _ =
  List.iter
    (fun (label, src) ->
      assert_exact_checked ~label src;
      assert_exact_refused ~label:(label ^ "/ledger-context") src ":- unchecked(ledger_context).")
    exact_port_cases

let test_exact_ports_refuse_fault_guards _ =
  List.iter
    (fun (label, src) ->
      assert_exact_checked ~label src;
      assert_exact_refused ~label:(label ^ "/fault-guards") src ":- unchecked(fault_guards).")
    exact_port_cases

let test_command_line_origin _ =
  let lines = CP.warning_lines (policy_off "purpose") in
  assert_bool "command line" (contains (List.hd lines) "command line");
  match
    Lower.with_policy (policy_off "purpose") (fun () ->
        compile ~filename:fixture (read fixture))
  with
  | Error text -> assert_failure text
  | Ok compiled -> ignore (uplc_of compiled)

let test_default_identical _ =
  let src = read fixture in
  match compile ~filename:fixture src with
  | Error text -> assert_failure text
  | Ok plain -> (
      match
        Lower.with_policy CP.all_on (fun () -> compile ~filename:fixture src)
      with
      | Error text -> assert_failure text
      | Ok forced ->
          assert_equal ~printer:(fun s -> string_of_int (String.length s))
            (uplc_of plain) (uplc_of forced))

let test_classes_change_uplc _ =
  let src = read fixture in
  match compile ~filename:fixture src with
  | Error text -> assert_failure text
  | Ok base_compiled ->
      let base = uplc_of base_compiled in
      List.iter
        (fun name ->
          match
            Lower.with_policy (policy_off name) (fun () ->
                compile ~filename:fixture src)
          with
          | Error text -> assert_failure (name ^ ": " ^ text)
          | Ok compiled ->
              assert_bool (name ^ " UPLC unchanged") (uplc_of compiled <> base))
        [ "ledger-context"; "fault-guards"; "purpose" ]

let test_directive_changes_uplc ctx =
  let src = read fixture in
  let off_src = insert_after_first ":- unchecked(fault_guards)." src in
  let dir = bracket_tmpdir ctx in
  let path = Filename.concat dir "family_vesting_claim.clog" in
  Out_channel.with_open_text path (fun oc -> Out_channel.output_string oc off_src);
  match compile ~filename:fixture src with
  | Error text -> assert_failure text
  | Ok on_compiled -> (
      match compile ~filename:fixture off_src with
      | Error text -> assert_failure text
      | Ok off_compiled -> (
          assert_bool "directive dropped a guard"
            (uplc_of on_compiled <> uplc_of off_compiled);
          match
            Tooling.compile_bounded_auth_structured ~params_sidecar:None
              ~input_file:path
          with
          | Error failure ->
              assert_failure (Tooling.format_compile_failure failure)
          | Ok artifact ->
              assert_bool "map lists the class"
                (contains artifact.Tooling.source_map
                   "\"unchecked\":[\"fault-guards\"]")))

let suite =
  "cardalog check policy"
  >::: [
         "source directive" >:: test_source_directive;
         "unknown class" >:: test_unknown_class;
         "checked beats source" >:: test_checked_beats_source;
         "surface route refuses" >:: test_surface_refuses;
         "bounded refuses ledger-context" >:: test_bounded_refuses_ledger_context;
         "bounded refuses fault-guards" >:: test_bounded_refuses_fault_guards;
         "exact ports refuse ledger-context" >:: test_exact_ports_refuse_ledger_context;
         "exact ports refuse fault-guards" >:: test_exact_ports_refuse_fault_guards;
         "command line origin" >:: test_command_line_origin;
         "default identical" >:: test_default_identical;
         "classes change uplc" >:: test_classes_change_uplc;
         "directive changes uplc" >:: test_directive_changes_uplc;
       ]

let () = run_test_tt_main suite
