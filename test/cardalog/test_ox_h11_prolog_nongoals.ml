(** OX-H11 — Prolog non-goal negatives.

    Cut, dynamic-database assert/retract, meta-call, and unbounded recursive
    public routes fail at the earliest correct phase with stable
    [CLOG-E281x] diagnostics. Ordinary declared relations named
    [assertion], [assert], [retracted_value], or [callback_allowed] remain
    legal and have no magic semantics.

    Cyclic/self-containing [X = f(X)] is not given a dedicated H11 code:
    bare [=] stays the pre-existing located generic lex refusal pending the
    OX-H05 equality freeze (approval-gated). *)

open OUnit2
open Cabol_cardalog

let cut_code = "CLOG-E2811"
let dynamic_code = "CLOG-E2812"
let meta_code = "CLOG-E2813"
let unbounded_code = "CLOG-E2815"
let generic_parse_code = "CLOG-LC2-E-PARSE"

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe =
  Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

type command_result = { stdout : string; stderr : string; status : int }

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status =
    status_code
      (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel))
  in
  { stdout; stderr; status }

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents)

let with_temp_source ~prefix source f =
  let path = Filename.temp_file prefix ".clog" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () ->
      write_file path source;
      f path)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let assert_no_artifacts ~uplc ~map =
  assert_bool "no UPLC artifact on refusal" (not (Sys.file_exists uplc));
  assert_bool "no source-map artifact on refusal" (not (Sys.file_exists map))

let assert_public_refusal ~code ~line source =
  with_temp_source ~prefix:"ox_h11_" source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ uplc; map ];
      let check = run_cli [ "check"; path ] in
      assert_bool "check exits nonzero" (check.status <> 0);
      assert_equal ~msg:"check stdout empty" "" check.stdout;
      assert_bool ("check stderr carries " ^ code)
        (contains check.stderr code);
      assert_bool "check stderr carries source path"
        (contains check.stderr path);
      assert_bool "check stderr carries line"
        (contains check.stderr (Printf.sprintf ":%d:" line)
         || contains check.stderr (Printf.sprintf "line %d" line)
         || contains check.stderr (string_of_int line));
      assert_bool "check has no fallback stamp"
        (not (contains check.stderr "stamp="));
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "compile exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"compile stdout empty" "" compile.stdout;
      assert_bool ("compile stderr carries " ^ code)
        (contains compile.stderr code);
      assert_bool "compile stderr carries source path"
        (contains compile.stderr path);
      assert_bool "compile has no fallback stamp"
        (not (contains compile.stderr "stamp="));
      assert_no_artifacts ~uplc ~map)

let assert_parse_code ~code ~line ~column source =
  match Syntax.parse ~filename:"ox-h11.clog" source with
  | Ok _ -> assert_failure ("expected parse refusal for " ^ code)
  | Error error ->
      assert_equal ~msg:"parse line" line error.span.start_pos.line;
      assert_equal ~msg:"parse column" column error.span.start_pos.column;
      let classified = Nongoal.parse_code_from_message error.message in
      assert_bool ("parse message classifies as " ^ code)
        (classified = Some code
        || contains error.message code
        || contains (Syntax.format_error error) code)

let assert_checked_code ~code ~line source =
  match Syntax.parse ~filename:"ox-h11.clog" source with
  | Error error ->
      assert_failure ("expected parse ok before checked " ^ code ^ ": "
                     ^ error.message)
  | Ok program -> (
      match Checked.check_program program with
      | Ok _ -> assert_failure ("expected checked refusal for " ^ code)
      | Error error ->
          assert_equal ~msg:"checked code" code error.code;
          assert_equal ~msg:"checked line" line error.span.start_pos.line;
          assert_equal ~msg:"checked filename" "ox-h11.clog"
            error.span.start_pos.filename)

let assert_checked_ok source =
  match Syntax.parse ~filename:"ox-h11-ok.clog" source with
  | Error error -> assert_failure ("legal parse failed: " ^ error.message)
  | Ok program -> (
      match Checked.check_program program with
      | Error error ->
          assert_failure
            (Printf.sprintf "legal check failed %s: %s" error.code error.message)
      | Ok _ -> ())

let cut_source =
  "pred edge(integer::in, integer::out) is multi.\n\
   pred path(integer::in, integer::out) is multi.\n\
   path(X, Y) :- edge(X, Y), !.\n"

let assert_goal_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- assert(known(1)).\n"

let asserta_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- asserta(known(1)).\n"

let assertz_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- assertz(known(1)).\n"

let retract_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- retract(known(1)).\n"

let call_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- call(known(1)).\n"

let assert_fact_source = "assert(known(1)).\n"

(** Residual (WO): [X = f(X)] cannot get a dedicated cyclic-term diagnostic
    without deciding general equality/unification spelling (OX-H05). Pin the
    existing located generic lex refusal instead of inventing CLOG-E2814. *)
let cyclic_source =
  "pred wrap(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(X) :- wrap(X), X = f(X).\n"

let recursive_path_source =
  "pred path(integer::out) is nondet.\n\
   path(1).\n\
   path(X) :- path(X).\n"

let legal_assertion_source =
  "pred assertion(integer::in) is det.\nassertion(1).\n"

let legal_assert_source =
  "pred assert(integer::in) is det.\nassert(1).\n"

let legal_retracted_source =
  "pred retracted_value(integer::in) is det.\nretracted_value(1).\n"

let legal_callback_source =
  "pred callback_allowed(integer::in) is det.\ncallback_allowed(1).\n"

let legal_acyclic_source =
  "pred edge(integer::out, integer::out) is multi.\n\
   pred hop(integer::out, integer::out) is multi.\n\
   edge(1, 2).\n\
   hop(X, Y) :- edge(X, Y).\n"

let test_cut_parse _ =
  assert_parse_code ~code:cut_code ~line:3 ~column:27 cut_source

let test_cut_public _ = assert_public_refusal ~code:cut_code ~line:3 cut_source

let test_assert_goal_checked _ =
  assert_checked_code ~code:dynamic_code ~line:3 assert_goal_source

let test_asserta_checked _ =
  assert_checked_code ~code:dynamic_code ~line:3 asserta_source

let test_assertz_checked _ =
  assert_checked_code ~code:dynamic_code ~line:3 assertz_source

let test_retract_checked _ =
  assert_checked_code ~code:dynamic_code ~line:3 retract_source

let test_assert_fact_checked _ =
  assert_checked_code ~code:dynamic_code ~line:1 assert_fact_source

let test_assert_public _ =
  assert_public_refusal ~code:dynamic_code ~line:3 assert_goal_source

let test_call_checked _ =
  assert_checked_code ~code:meta_code ~line:3 call_source

let test_call_public _ =
  assert_public_refusal ~code:meta_code ~line:3 call_source

let test_cyclic_parse_generic _ =
  match Syntax.parse ~filename:"ox-h11.clog" cyclic_source with
  | Ok _ -> assert_failure "expected generic located refusal for '='"
  | Error error ->
      assert_equal ~msg:"parse line" 3 error.span.start_pos.line;
      assert_equal ~msg:"parse column" 21 error.span.start_pos.column;
      assert_bool "message is generic invalid character '='"
        (contains error.message "invalid character '='");
      assert_equal ~msg:"must not classify as H11 cyclic code"
        None
        (Nongoal.parse_code_from_message error.message)

let test_cyclic_public_generic _ =
  (* Check maps generic lex to CLOG-LC2-E-PARSE. Compile still falls through
     to Surface for non-H11 prepare failures (preserves FC05 family-port
     behavior); pin the same located `invalid character '='` text, not a
     fabricated CLOG-E2814. *)
  with_temp_source ~prefix:"ox_h11_cyclic_" cyclic_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let check = run_cli [ "check"; path ] in
      assert_bool "check exits nonzero" (check.status <> 0);
      assert_equal ~msg:"check stdout empty" "" check.stdout;
      assert_bool "check carries CLOG-LC2-E-PARSE"
        (contains check.stderr generic_parse_code);
      assert_bool "check carries invalid character '='"
        (contains check.stderr "invalid character '='");
      assert_bool "check carries source path" (contains check.stderr path);
      assert_bool "check carries line"
        (contains check.stderr (Printf.sprintf ":%d:" 3));
      assert_bool "check has no fallback stamp"
        (not (contains check.stderr "stamp="));
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "compile exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"compile stdout empty" "" compile.stdout;
      assert_bool "compile carries invalid character '='"
        (contains compile.stderr "invalid character '='");
      assert_bool "compile must not invent CLOG-E2814"
        (not (contains compile.stderr "CLOG-E2814"));
      assert_bool "compile has no fallback stamp"
        (not (contains compile.stderr "stamp="));
      assert_no_artifacts ~uplc ~map)

let test_recursive_path_plans_deferred _ =
  match Syntax.parse ~filename:"path.clog" recursive_path_source with
  | Error error -> assert_failure ("recursive parse: " ^ error.message)
  | Ok program -> (
      match Checked.check_declarative_program program with
      | Error error ->
          assert_failure
            (Printf.sprintf "recursive check: %s %s" error.code error.message)
      | Ok checked -> (
          match
            Planner.analyze
              ~bounds:[ { Planner.predicate = "path"; maximum = Z.of_int 8 } ]
              checked
          with
          | Error error ->
              assert_failure
                (Printf.sprintf "recursive plan: %s %s" error.code error.message)
          | Ok plan ->
              let path =
                List.find
                  (fun (p : Planner.predicate_plan) -> p.name = "path")
                  plan.predicates
              in
              assert_equal Planner.Positive_recursion_deferred path.recursion))

let test_recursive_path_public _ =
  assert_public_refusal ~code:unbounded_code ~line:1 recursive_path_source

let test_legal_assertion _ = assert_checked_ok legal_assertion_source
let test_legal_assert_name _ = assert_checked_ok legal_assert_source
let test_legal_retracted_value _ = assert_checked_ok legal_retracted_source
let test_legal_callback_allowed _ = assert_checked_ok legal_callback_source
let test_legal_acyclic_rule _ = assert_checked_ok legal_acyclic_source

let test_legal_assert_has_no_magic _ =
  (* Declared [assert/1] is an ordinary relation: facts type-check and are
     not rewritten into dynamic-database operations. *)
  match Syntax.parse ~filename:"legal-assert.clog" legal_assert_source with
  | Error error -> assert_failure error.message
  | Ok program -> (
      match Checked.check_program program with
      | Error error -> assert_failure (error.code ^ ": " ^ error.message)
      | Ok checked ->
          let facts =
            List.filter_map
              (fun (statement : Checked.statement) ->
                match statement.form with
                | Checked.Fact atom -> Some atom.predicate
                | _ -> None)
              checked
          in
          assert_equal [ "assert" ] facts)

let suite =
  "OX-H11 Prolog non-goals"
  >::: [
         "cut parse CLOG-E2811" >:: test_cut_parse;
         "cut public check/compile" >:: test_cut_public;
         "assert goal checked CLOG-E2812" >:: test_assert_goal_checked;
         "asserta checked CLOG-E2812" >:: test_asserta_checked;
         "assertz checked CLOG-E2812" >:: test_assertz_checked;
         "retract checked CLOG-E2812" >:: test_retract_checked;
         "assert fact checked CLOG-E2812" >:: test_assert_fact_checked;
         "assert public check/compile" >:: test_assert_public;
         "call checked CLOG-E2813" >:: test_call_checked;
         "call public check/compile" >:: test_call_public;
         "cyclic = residual generic lex refusal" >:: test_cyclic_parse_generic;
         "cyclic = public generic refuse (no E2814)" >:: test_cyclic_public_generic;
         "recursive path plans deferred" >:: test_recursive_path_plans_deferred;
         "recursive path public refuses unbounded"
         >:: test_recursive_path_public;
         "legal assertion identifier" >:: test_legal_assertion;
         "legal declared assert relation" >:: test_legal_assert_name;
         "legal retracted_value identifier" >:: test_legal_retracted_value;
         "legal callback_allowed identifier" >:: test_legal_callback_allowed;
         "legal acyclic typed-Horn rule" >:: test_legal_acyclic_rule;
         "declared assert has no magic semantics"
         >:: test_legal_assert_has_no_magic;
       ]

let () = run_test_tt_main suite
