(* CardaLog check-class directives on the locked vesting route. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Surface = Cabol_cardalog.Locked_surface
module Lower = Cabol_cardalog.Locked_lower
module Tooling = Cabol_cardalog.Cardalog_tooling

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

let test_surface_refuses ctx =
  let dir = bracket_tmpdir ctx in
  let path = Filename.concat dir "other.clog" in
  Out_channel.with_open_text path (fun oc ->
      Out_channel.output_string oc ":- unchecked(purpose).\n");
  match
    Tooling.compile_bounded_auth_structured ~params_sidecar:None ~input_file:path
  with
  | Ok _ -> assert_failure "surface route accepted an unchecked class"
  | Error failure ->
      let text = Tooling.format_compile_failure failure in
      assert_bool "code" (contains text "CLOG-E2840");
      assert_bool "refusal" (contains text "refuses unchecked check classes");
      assert_bool "route" (contains text "surface");
      assert_bool "class" (contains text "purpose")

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

let assert_bounded_refused ~label path =
  match
    Tooling.compile_bounded_auth_structured ~params_sidecar:None
      ~input_file:path
  with
  | Ok _ -> assert_failure (label ^ ": bounded route accepted an unchecked class")
  | Error failure ->
      let text = Tooling.format_compile_failure failure in
      assert_bool (label ^ ": code") (contains text "CLOG-E2840");
      assert_bool (label ^ ": refusal")
        (contains text "refuses unchecked check classes");
      assert_bool (label ^ ": route") (contains text "route typed")

let test_bounded_refuses_ledger_context ctx =
  assert_bounded_refused ~label:"ledger-context"
    (bounded_source_with_directive ~directive:":- unchecked(ledger_context)." ctx)

let test_bounded_refuses_fault_guards ctx =
  assert_bounded_refused ~label:"fault-guards"
    (bounded_source_with_directive ~directive:":- unchecked(fault_guards)." ctx)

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
         "command line origin" >:: test_command_line_origin;
         "default identical" >:: test_default_identical;
         "classes change uplc" >:: test_classes_change_uplc;
         "directive changes uplc" >:: test_directive_changes_uplc;
       ]

let () = run_test_tt_main suite
