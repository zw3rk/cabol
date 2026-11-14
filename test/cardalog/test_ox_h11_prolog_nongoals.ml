(** OX-H11 — Prolog non-goal negatives + review-repair characterizations.

    Cut, dynamic-database assert/retract, meta-call, and unbounded recursive
    public routes fail at the earliest correct phase with stable
    [CLOG-E281x] diagnostics. Ordinary declared relations named
    [assertion], [assert], [call], [retracted_value], or [callback_allowed]
    remain legal and have no magic semantics.

    Cyclic/self-containing [X = f(X)] is not given a dedicated H11 code:
    bare [=] stays the pre-existing located generic lex refusal pending the
    OX-H05 equality freeze (approval-gated).

    Review repair (f3ff4345): typed fallback suppression, exact name+arity
    classification, recursion refusal independent of unrelated
    [tx_signatory], full public coverage, and exact structured diagnostics. *)

open OUnit2
open Cabol_cardalog

module Source_map = Cabol_backend.Source_map_v3

let cut_code = "CLOG-E2811"
let dynamic_code = "CLOG-E2812"
let meta_code = "CLOG-E2813"
let unbounded_code = "CLOG-E2815"
let undeclared_code = "CLOG-E2001"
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

type public_diagnostic = {
  code : string;
  path : string;
  line : int;
  column : int;
  end_line : int;
  end_column : int;
}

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

let with_named_temp_source ~basename source f =
  let dir = Filename.temp_file "ox_h11_dir_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let path = Filename.concat dir basename in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove path with _ -> ());
      try Unix.rmdir dir with _ -> ())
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

(** Parse [cardalog check|compile: CODE: path:line:col-eline:ecol: message].
    Path may contain spaces; it must not be matched by substring alone. *)
let parse_public_diagnostic ~command stderr =
  let prefix = Printf.sprintf "cardalog %s: " command in
  let lines = String.split_on_char '\n' stderr in
  let line =
    List.find_opt (fun l -> contains l prefix) lines
    |> Option.value ~default:stderr
  in
  let rest =
    if String.length line >= String.length prefix
       && String.sub line 0 (String.length prefix) = prefix
    then String.sub line (String.length prefix)
           (String.length line - String.length prefix)
    else line
  in
  match String.index_opt rest ':' with
  | None -> assert_failure ("missing diagnostic code: " ^ stderr)
  | Some code_end ->
      let code = String.sub rest 0 code_end in
      let after_code =
        let i = code_end + 1 in
        if i < String.length rest && rest.[i] = ' ' then i + 1 else i
      in
      let span_and_msg = String.sub rest after_code (String.length rest - after_code) in
      (* SPAN = path:line:col-eline:ecol — locate the terminal span marker. *)
      let re =
        Str.regexp {|:\([0-9]+\):\([0-9]+\)-\([0-9]+\):\([0-9]+\): |}
      in
      (try
         let _ = Str.search_forward re span_and_msg 0 in
         let path = String.sub span_and_msg 0 (Str.match_beginning ()) in
         {
           code;
           path;
           line = int_of_string (Str.matched_group 1 span_and_msg);
           column = int_of_string (Str.matched_group 2 span_and_msg);
           end_line = int_of_string (Str.matched_group 3 span_and_msg);
           end_column = int_of_string (Str.matched_group 4 span_and_msg);
         }
       with Not_found ->
         assert_failure
           ("structured diagnostic span/fields missing: " ^ stderr))

let assert_no_artifacts ~uplc ~map =
  assert_bool "no UPLC artifact on refusal" (not (Sys.file_exists uplc));
  assert_bool "no source-map artifact on refusal" (not (Sys.file_exists map))

let assert_public_refusal ~code ~line ~column source =
  with_temp_source ~prefix:"ox_h11_" source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ uplc; map ];
      let check = run_cli [ "check"; path ] in
      assert_bool "check exits nonzero" (check.status <> 0);
      assert_equal ~msg:"check stdout empty" "" check.stdout;
      let check_diag = parse_public_diagnostic ~command:"check" check.stderr in
      assert_equal ~msg:"check diagnostic code" code check_diag.code;
      assert_equal ~msg:"check diagnostic path" path check_diag.path;
      assert_equal ~msg:"check diagnostic line" line check_diag.line;
      assert_equal ~msg:"check diagnostic column" column check_diag.column;
      assert_bool "check has no fallback stamp"
        (not (contains check.stderr "stamp="));
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "compile exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"compile stdout empty" "" compile.stdout;
      let compile_diag =
        parse_public_diagnostic ~command:"compile" compile.stderr
      in
      assert_equal ~msg:"compile diagnostic code" code compile_diag.code;
      assert_equal ~msg:"compile diagnostic path" path compile_diag.path;
      assert_equal ~msg:"compile diagnostic line" line compile_diag.line;
      assert_equal ~msg:"compile diagnostic column" column compile_diag.column;
      assert_bool "compile has no fallback stamp"
        (not (contains compile.stderr "stamp="));
      assert_no_artifacts ~uplc ~map)

let assert_parse_code ~code ~line ~column source =
  match Syntax.parse ~filename:"ox-h11.clog" source with
  | Ok _ -> assert_failure ("expected parse refusal for " ^ code)
  | Error error ->
      assert_equal ~msg:"parse line" line error.span.start_pos.line;
      assert_equal ~msg:"parse column" column error.span.start_pos.column;
      assert_bool ("parse message is cut text for " ^ code)
        (String.equal error.message Nongoal.cut_message
        || contains error.message code)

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

let call2_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- call(known(1), known(1)).\n"

let assert2_source =
  "pred known(integer::in) is det.\n\
   pred ok(integer::in) is det.\n\
   ok(1) :- assert(known(1), known(1)).\n"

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

let recursive_path_with_signatory_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred path(integer::out) is nondet.\n\
   path(1).\n\
   path(X) :- path(X).\n"

(** Unrelated recursive payment_key_hash beside [tx_signatory] must still be
    CLOG-E2815 — not exempted merely because the predicate is auth-typed. *)
let recursive_pkh_with_signatory_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred ghost(payment_key_hash::out) is nondet.\n\
   ghost(\"616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   ghost(X) :- ghost(X).\n"

(** Review: recursive path + custodian beside signatory must not compile via
    the loose custodian recognizer. Positive recursion dominates (E2815);
    auth_rule_family must not weakly exempt this shape into LC2-only SHAPE. *)
let recursive_path_custodian_shape_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred blocked_member(payment_key_hash::in) is semidet.\n\
   pred path(payment_key_hash::out) is semidet.\n\
   custodian(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   path(Key) :- path(Key), tx_signatory(Key), not blocked_member(Key).\n"

(** Review: planner negative self-cycle must dominate compile (no UPLC/map). *)
let planner_negative_self_cycle_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred path(payment_key_hash::out) is semidet.\n\
   custodian(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   path(Key) :- tx_signatory(Key), not path(Key).\n"

(** Real successful specialization-miss fallback: exact custodian cancel.
    Bounded-auth returns SHAPE; Surface family port compiles residual SC. *)
let valid_fallback_custodian_cancel_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred cancel(payment_key_hash::out) is semidet.\n\
   custodian(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   cancel(Key) :- tx_signatory(Key), custodian(Key).\n"

(** Line residual-SC is Phase_parse and must remain final (no Surface
    fallthrough). *)
let residual_sc_parse_source =
  "% W9-003 vault Stage S3 residual SC cancel path.\n\
   tx_signed_by(cust).\n\
   :- residual_sc.\n"

let legal_assertion_source =
  "pred assertion(integer::in) is det.\nassertion(1).\n"

let legal_assert_source =
  "pred assert(integer::in) is det.\nassert(1).\n"

let legal_call_source =
  "pred call(integer::in) is det.\ncall(1).\n"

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

let test_cut_public _ =
  assert_public_refusal ~code:cut_code ~line:3 ~column:27 cut_source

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
  assert_public_refusal ~code:dynamic_code ~line:3 ~column:10 assert_goal_source

let test_asserta_public _ =
  assert_public_refusal ~code:dynamic_code ~line:3 ~column:10 asserta_source

let test_assertz_public _ =
  assert_public_refusal ~code:dynamic_code ~line:3 ~column:10 assertz_source

let test_retract_public _ =
  assert_public_refusal ~code:dynamic_code ~line:3 ~column:10 retract_source

let test_call_checked _ =
  assert_checked_code ~code:meta_code ~line:3 call_source

let test_call_public _ =
  assert_public_refusal ~code:meta_code ~line:3 ~column:10 call_source

let test_call2_not_meta_call _ =
  match Syntax.parse ~filename:"ox-h11.clog" call2_source with
  | Error error -> assert_failure error.message
  | Ok program -> (
      match Checked.check_program program with
      | Ok _ -> assert_failure "undeclared call/2 must not succeed"
      | Error error ->
          assert_equal ~msg:"call/2 is undeclared, not call/1 meta-call"
            undeclared_code error.code;
          assert_bool "must not claim CLOG-E2813 for call/2"
            (error.code <> meta_code))

let test_assert2_not_dynamic_db _ =
  match Syntax.parse ~filename:"ox-h11.clog" assert2_source with
  | Error error -> assert_failure error.message
  | Ok program -> (
      match Checked.check_program program with
      | Ok _ -> assert_failure "undeclared assert/2 must not succeed"
      | Error error ->
          assert_equal ~msg:"assert/2 is undeclared, not assert/1 dynamic-db"
            undeclared_code error.code;
          assert_bool "must not claim CLOG-E2812 for assert/2"
            (error.code <> dynamic_code))

let test_cyclic_parse_generic _ =
  match Syntax.parse ~filename:"ox-h11.clog" cyclic_source with
  | Ok _ -> assert_failure "expected generic located refusal for '='"
  | Error error ->
      assert_equal ~msg:"parse line" 3 error.span.start_pos.line;
      assert_equal ~msg:"parse column" 21 error.span.start_pos.column;
      (* G6: `=` is a comparison/equality token now, so the refusal is
         the specific comparison-operator parse error (still generic:
         no E2814). *)
      assert_bool "message names the comparison-operator refusal"
        (contains error.message "comparison operator");
      assert_equal ~msg:"must not classify as H11 cyclic code"
        None
        (Nongoal.parse_code_from_message error.message)

let test_cyclic_public_generic _ =
  with_temp_source ~prefix:"ox_h11_cyclic_" cyclic_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let check = run_cli [ "check"; path ] in
      assert_bool "check exits nonzero" (check.status <> 0);
      assert_equal ~msg:"check stdout empty" "" check.stdout;
      let check_diag = parse_public_diagnostic ~command:"check" check.stderr in
      assert_equal ~msg:"check generic parse code" generic_parse_code
        check_diag.code;
      assert_equal ~msg:"check path" path check_diag.path;
      assert_equal ~msg:"check line" 3 check_diag.line;
      assert_equal ~msg:"check column" 21 check_diag.column;
      assert_bool "check carries the comparison-operator refusal"
        (contains check.stderr "comparison operator");
      assert_bool "check has no fallback stamp"
        (not (contains check.stderr "stamp="));
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "compile exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"compile stdout empty" "" compile.stdout;
      assert_bool "compile carries the comparison-operator refusal"
        (contains compile.stderr "comparison operator");
      assert_bool "compile must not invent CLOG-E2814"
        (not (contains compile.stderr "CLOG-E2814"));
      let compile_diag =
        parse_public_diagnostic ~command:"compile" compile.stderr
      in
      assert_equal ~msg:"compile preserves generic parse code" generic_parse_code
        compile_diag.code;
      assert_equal ~msg:"compile preserves path" path compile_diag.path;
      assert_equal ~msg:"compile preserves line" 3 compile_diag.line;
      assert_equal ~msg:"compile preserves column" 21 compile_diag.column;
      assert_equal ~msg:"compile preserves end line" 3 compile_diag.end_line;
      (* The `=` token spans one column: 21-22. *)
      assert_equal ~msg:"compile preserves end column" 22
        compile_diag.end_column;
      assert_bool "compile has no fallback stamp"
        (not (contains compile.stderr "stamp="));
      assert_bool "compile must not use unstructured surface line message"
        (not (contains compile.stderr "cardalog surface line"));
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
  assert_public_refusal ~code:unbounded_code ~line:1 ~column:1
    recursive_path_source

let test_recursive_path_with_signatory_still_refused _ =
  assert_public_refusal ~code:unbounded_code ~line:2 ~column:1
    recursive_path_with_signatory_source

let test_recursive_pkh_with_signatory_still_refused _ =
  assert_public_refusal ~code:unbounded_code ~line:2 ~column:1
    recursive_pkh_with_signatory_source

let test_legal_assertion _ = assert_checked_ok legal_assertion_source
let test_legal_assert_name _ = assert_checked_ok legal_assert_source
let test_legal_call_name _ = assert_checked_ok legal_call_source
let test_legal_retracted_value _ = assert_checked_ok legal_retracted_source
let test_legal_callback_allowed _ = assert_checked_ok legal_callback_source
let test_legal_acyclic_rule _ = assert_checked_ok legal_acyclic_source

let test_legal_assert_has_no_magic _ =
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

let test_legal_call_has_no_magic _ =
  match Syntax.parse ~filename:"legal-call.clog" legal_call_source with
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
          assert_equal [ "call" ] facts)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let test_hostile_filename_same_compile_route _ =
  (* Prepare owns this source after successful typed parse (missing
     tx_signatory → LC2-SIGNATORY). Compile must preserve that structured
     failure for both basenames — never invent E2813 from the path text. *)
  let compile_named basename =
    with_named_temp_source ~basename legal_acyclic_source (fun path ->
        let uplc = Filename.chop_extension path ^ ".uplc" in
        let map = uplc ^ ".map" in
        List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
        let result =
          run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
        in
        assert_bool (basename ^ " compile exits nonzero") (result.status <> 0);
        assert_no_artifacts ~uplc ~map;
        (path, result.stderr))
  in
  let ctrl_path, ctrl = compile_named "control.clog" in
  let host_path, host = compile_named "Prolog meta-call.clog" in
  assert_bool "hostile name must not invent E2813 from path text"
    (not (contains host meta_code));
  let ctrl_diag = parse_public_diagnostic ~command:"compile" ctrl in
  let host_diag = parse_public_diagnostic ~command:"compile" host in
  assert_equal ~msg:"control path field" ctrl_path ctrl_diag.path;
  assert_equal ~msg:"hostile path field" host_path host_diag.path;
  assert_equal ~msg:"identical refusal code" ctrl_diag.code host_diag.code;
  assert_equal ~msg:"identical refusal line" ctrl_diag.line host_diag.line;
  assert_equal ~msg:"identical refusal column" ctrl_diag.column
    host_diag.column;
  assert_equal ~msg:"identical refusal end line" ctrl_diag.end_line
    host_diag.end_line;
  assert_equal ~msg:"identical refusal end column" ctrl_diag.end_column
    host_diag.end_column;
  assert_equal ~msg:"typed ownership retains LC2-SIGNATORY" "CLOG-LC2-E-SIGNATORY"
    ctrl_diag.code

let test_hostile_filename_success_same_uplc _ =
  (* Specialization-miss fallback seam: exact custodian cancel fails prepare
     with SHAPE, succeeds via the exact family port for both basenames.
     Both maps must be nonempty, decodable Source Map v3 naming the actual
     input with semantic locations — not a one-byte newline placeholder. *)
  let compile_named basename =
    with_named_temp_source ~basename valid_fallback_custodian_cancel_source
      (fun path ->
        let uplc = Filename.chop_extension path ^ ".uplc" in
        let map = uplc ^ ".map" in
        List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
        let result =
          run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
        in
        assert_equal ~msg:(basename ^ " compile exit") 0 result.status;
        assert_bool (basename ^ " wrote UPLC") (Sys.file_exists uplc);
        assert_bool (basename ^ " wrote map") (Sys.file_exists map);
        assert_bool (basename ^ " residual stamp")
          (contains result.stdout "stamp=" && contains result.stdout "ok");
        let uplc_text = read_file uplc in
        let map_text = read_file map in
        assert_bool (basename ^ " map is not a newline stub")
          (String.length (String.trim map_text) > 1);
        let decoded =
          match
            Source_map.decode ~empty_policy:Source_map.Require_nonempty map_text
          with
          | Ok decoded -> decoded
          | Error error ->
              assert_failure
                (basename ^ " map decode: " ^ Source_map.error_to_string error)
        in
        assert_bool (basename ^ " map has segments")
          (decoded.stats.segment_count > 0);
        assert_bool (basename ^ " map names the input path")
          (List.exists
             (fun (m : Source_map.named_mapping) ->
               m.Source_map.source = path || contains m.Source_map.source basename)
             decoded.named_mappings);
        assert_bool (basename ^ " map has named semantic sites")
          (decoded.named_mappings <> []);
        List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
        (result.stdout, uplc_text, map_text, result.stderr))
  in
  let ctrl_out, ctrl_uplc, ctrl_map, ctrl_err =
    compile_named "control.clog"
  in
  let host_out, host_uplc, host_map, host_err =
    compile_named "Prolog meta-call.clog"
  in
  assert_equal ~msg:"fallback stdout stamp identical" ctrl_out host_out;
  assert_equal ~msg:"fallback UPLC identical" ctrl_uplc host_uplc;
  (* Maps embed the actual input path in Source Map v3 sources/named sites, so
     basenames differ by provenance while UPLC term identity stays identical. *)
  assert_bool "control map nonempty" (String.length (String.trim ctrl_map) > 1);
  assert_bool "hostile map nonempty" (String.length (String.trim host_map) > 1);
  assert_equal ~msg:"fallback stderr identical" ctrl_err host_err;
  assert_bool "hostile success must not invent E2813"
    (not (contains host_err meta_code))

let test_parse_phase_residual_sc_is_final _ =
  (* Canonical syntax accepts tx_signed_by(cust). Checked owns the undeclared
     relation; the residual-SC scanner must not rewrite it as LC2-PARSE. *)
  with_temp_source ~prefix:"ox_h11_parse_" residual_sc_parse_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "checked undeclared relation exits nonzero"
        (compile.status <> 0);
      assert_equal ~msg:"checked undeclared stdout empty" "" compile.stdout;
      let diag = parse_public_diagnostic ~command:"compile" compile.stderr in
      assert_equal ~msg:"checked undeclared relation code" undeclared_code
        diag.code;
      assert_equal ~printer:string_of_int ~msg:"tx_signed_by span line" 2
        diag.line;
      assert_equal ~printer:string_of_int ~msg:"tx_signed_by span column" 1
        diag.column;
      assert_equal ~printer:string_of_int ~msg:"tx_signed_by span end line" 2
        diag.end_line;
      assert_equal ~printer:string_of_int ~msg:"tx_signed_by span end column" 13
        diag.end_column;
      assert_no_artifacts ~uplc ~map)

let assert_compile_refuses_no_artifacts source =
  with_temp_source ~prefix:"ox_h11_mut_" source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "mutant compile exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"mutant stdout empty" "" compile.stdout;
      assert_bool "mutant has no success stamp"
        (not (contains compile.stdout "stamp="));
      assert_no_artifacts ~uplc ~map)

let custodian_extra_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred cancel(payment_key_hash::out) is semidet.\n\
   custodian(cust).\n\
   cancel(Key) :- tx_signatory(Key), custodian(Key), ghost(Key).\n"

let custodian_extra_fact_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred cancel(payment_key_hash::out) is semidet.\n\
   custodian(cust).\n\
   ghost(other).\n\
   cancel(Key) :- tx_signatory(Key), custodian(Key).\n"

let fc01_refund_extra_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred fc01_refund(payment_key_hash::out) is semidet.\n\
   fc01_refund(cust) :- tx_signatory(cust), ghost(cust).\n"

let fc01_refund_extra_fact_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred fc01_refund(payment_key_hash::out) is semidet.\n\
   ghost(other).\n\
   fc01_refund(cust) :- tx_signatory(cust).\n"

let fc01_claim_extra_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred fc01_claim(integer::out) is semidet.\n\
   fc01_claim(Lower) :- tx_signatory(ben), tx_validity_lower(Lower), Lower >= \
1000, ghost(Lower).\n"

let fc01_claim_extra_fact_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred fc01_claim(integer::out) is semidet.\n\
   ghost(1).\n\
   fc01_claim(Lower) :- tx_signatory(ben), tx_validity_lower(Lower), Lower >= \
1000.\n"

let validity_extra_goal_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   shared_valid_from() :- tx_validity_lower(L), L >= 1000, ghost(L).\n"

let validity_extra_fact_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   ghost(1).\n\
   shared_valid_from() :- tx_validity_lower(L), L >= 1000.\n"

let paid_extra_goal_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40, ghost(Paid).\n"

let paid_extra_fact_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   ghost(1).\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40.\n"

let fc06_claim_extra_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(buyer).\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer), \
ghost(Buyer).\n"

let fc06_claim_extra_fact_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(buyer).\n\
   ghost(other).\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer).\n"

let fc06_refund_extra_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred seller(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred fc06_refund(payment_key_hash::out) is semidet.\n\
   seller(seller).\n\
   fc06_refund(Seller) :- seller(Seller), tx_signatory(Seller), \
tx_validity_lower(Lower), Lower >= 2000, ghost(Seller).\n"

let fc06_refund_extra_fact_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred seller(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred ghost(payment_key_hash::in) is semidet.\n\
   pred fc06_refund(payment_key_hash::out) is semidet.\n\
   seller(seller).\n\
   ghost(other).\n\
   fc06_refund(Seller) :- seller(Seller), tx_signatory(Seller), \
tx_validity_lower(Lower), Lower >= 2000.\n"

let fc05_claim_extra_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Lower >= 1000, ghost(Paid).\n"

let fc05_claim_extra_fact_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred ghost(integer::in) is semidet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   ghost(1).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Lower >= 1000.\n"

let custodian_duplicate_allowed_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred cancel(payment_key_hash::out) is semidet.\n\
   custodian(cust).\n\
   cancel(Key) :- tx_signatory(Key), custodian(Key), tx_signatory(Key).\n"

let fc01_refund_duplicate_allowed_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred fc01_refund(payment_key_hash::out) is semidet.\n\
   fc01_refund(cust) :- tx_signatory(cust), tx_signatory(cust).\n"

let validity_duplicate_allowed_goal_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   shared_valid_from() :- tx_validity_lower(L), L >= 1000, tx_validity_lower(L).\n"

let paid_duplicate_allowed_goal_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40, Paid >= 40.\n"

let fc06_claim_duplicate_allowed_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(buyer).\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer), \
tx_signatory(Buyer).\n"

let fc05_claim_duplicate_allowed_goal_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Lower >= 1000, beneficiary(Ben).\n"

(** Term-identity / variable-flow mutants: slot shape matches, but residual
    operands would be laundered from an unrelated fact or comparison target. *)
let fc06_claim_attacker_signer_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(buyer).\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(attacker).\n"

let fc06_refund_attacker_signer_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred seller(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred fc06_refund(payment_key_hash::out) is semidet.\n\
   seller(seller).\n\
   fc06_refund(Seller) :- seller(Seller), tx_signatory(attacker), \
tx_validity_lower(Lower), Lower >= 2000.\n"

let fc05_claim_attacker_signer_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(attacker), \
sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Lower >= 1000.\n"

let fc05_claim_attacker_output_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(attacker, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Lower >= 1000.\n"

let fc05_claim_unbound_paid_compare_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(Ben, Amount), Amount, Paid), Other >= 40, \
tx_validity_lower(Lower), Lower >= 1000.\n"

let fc05_claim_unbound_lower_compare_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(ben).\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Other >= 1000.\n"

let fc01_refund_attacker_signer_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred fc01_refund(payment_key_hash::out) is semidet.\n\
   fc01_refund(cust) :- tx_signatory(attacker).\n"

let fc01_claim_unbound_lower_compare_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred fc01_claim(integer::out) is semidet.\n\
   fc01_claim(Lower) :- tx_signatory(ben), tx_validity_lower(Lower), Other >= \
1000.\n"

let validity_unbound_compare_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   shared_valid_from() :- tx_validity_lower(L), Other >= 1000.\n"

let paid_unbound_compare_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Other >= \
40.\n"

let signer_count_unbound_threshold_compare_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred authorized_signer(payment_key_hash::in) is semidet.\n\
   pred present(payment_key_hash::out) is nondet.\n\
   pred threshold_met(integer::out) is semidet.\n\
   authorized_signer(a1).\n\
   authorized_signer(a2).\n\
   present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).\n\
   threshold_met(Count) :- count(present(_), Count), 2 <= Other.\n"

let signer_count_split_present_keys_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred authorized_signer(payment_key_hash::in) is semidet.\n\
   pred present(payment_key_hash::out) is nondet.\n\
   pred threshold_met(integer::out) is semidet.\n\
   authorized_signer(a1).\n\
   authorized_signer(a2).\n\
   present(Signer) :- authorized_signer(Signer), tx_signatory(attacker).\n\
   threshold_met(Count) :- count(present(_), Count), 2 <= Count.\n"

let custodian_attacker_head_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred cancel(payment_key_hash::out) is semidet.\n\
   custodian(cust).\n\
   cancel(attacker) :- tx_signatory(attacker), custodian(attacker).\n"

let paid_ben_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\", Amount), Amount, Paid), Paid >= \
40.\n"

let paid_attacker_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(\"61747461636b65725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\", Amount), Amount, Paid), Paid \
>= 40.\n"

let compile_uplc_text source =
  with_temp_source ~prefix:"ox_h11_src_" source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let result = run_cli [ "compile"; path; "-o"; uplc; "--source-map" ] in
      assert_equal ~msg:"source-sensitive compile exit" 0 result.status;
      assert_bool "source-sensitive wrote UPLC" (Sys.file_exists uplc);
      let text = read_file uplc in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      text)

let test_recognizer_mutants_refuse _ =
  List.iter assert_compile_refuses_no_artifacts
    [
      custodian_extra_goal_source;
      custodian_extra_fact_source;
      custodian_duplicate_allowed_goal_source;
      fc01_refund_extra_goal_source;
      fc01_refund_extra_fact_source;
      fc01_refund_duplicate_allowed_goal_source;
      fc01_claim_extra_goal_source;
      fc01_claim_extra_fact_source;
      validity_extra_goal_source;
      validity_extra_fact_source;
      validity_duplicate_allowed_goal_source;
      paid_extra_goal_source;
      paid_extra_fact_source;
      paid_duplicate_allowed_goal_source;
      fc06_claim_extra_goal_source;
      fc06_claim_extra_fact_source;
      fc06_claim_duplicate_allowed_goal_source;
      fc06_refund_extra_goal_source;
      fc06_refund_extra_fact_source;
      fc05_claim_extra_goal_source;
      fc05_claim_extra_fact_source;
      fc05_claim_duplicate_allowed_goal_source;
      fc06_claim_attacker_signer_source;
      fc06_refund_attacker_signer_source;
      fc05_claim_attacker_signer_source;
      fc05_claim_attacker_output_source;
      fc05_claim_unbound_paid_compare_source;
      fc05_claim_unbound_lower_compare_source;
      fc01_refund_attacker_signer_source;
      fc01_claim_unbound_lower_compare_source;
      validity_unbound_compare_source;
      paid_unbound_compare_source;
      signer_count_unbound_threshold_compare_source;
      signer_count_split_present_keys_source;
      custodian_attacker_head_source;
    ]

let test_paid_sum_extracts_payee_identity _ =
  (* Residual SC embeds validated 28-byte payee keys as bytestring constants. *)
  let ben_hex = "#62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f" in
  let attacker_hex =
    "#61747461636b65725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"
  in
  let ben_uplc = compile_uplc_text paid_ben_source in
  let attacker_uplc = compile_uplc_text paid_attacker_source in
  assert_bool "ben residual embeds ben bytes" (contains ben_uplc ben_hex);
  assert_bool "attacker residual embeds attacker bytes"
    (contains attacker_uplc attacker_hex);
  assert_bool "attacker residual must not keep hardcoded ben bytes"
    (not (contains attacker_uplc ben_hex));
  assert_bool "payee identity must change the residual artifact"
    (ben_uplc <> attacker_uplc)

let test_recursive_path_custodian_shape_refused_public _ =
  assert_public_refusal ~code:unbounded_code ~line:4 ~column:1
    recursive_path_custodian_shape_source

let test_planner_negative_self_cycle_refused_public _ =
  assert_public_refusal ~code:"CLOG-E2201" ~line:5 ~column:33
    planner_negative_self_cycle_source

let parse_family_diagnostic_json stderr =
  let line =
    String.split_on_char '\n' stderr
    |> List.find_opt (fun l -> contains l "cabol.family.diagnostic/v1")
    |> Option.value ~default:stderr
  in
  match Yojson.Safe.from_string (String.trim line) with
  | exception exn ->
      assert_failure
        ("family-diagnostic JSON parse failed: "
        ^ Printexc.to_string exn ^ " stderr=" ^ stderr)
  | `Assoc fields as json -> json, fields
  | _ -> assert_failure ("family-diagnostic root must be object: " ^ stderr)

(** Fourth rejection / D-DIAG: closed schema is schema+code+span only.
    Decode with the authoritative [Family_diagnostic_v1] decoder. *)
let assert_family_diagnostic_machine ~line ~column ~end_line ~end_column ~code
    stderr =
  let json, fields = parse_family_diagnostic_json stderr in
  List.iter
    (fun key ->
      assert_bool
        ("family-diagnostic must not emit extra field " ^ key)
        (not (List.mem_assoc key fields)))
    [ "path"; "phase"; "stage"; "notes"; "related" ];
  match Cabol_family_evidence.Family_diagnostic_v1.of_json
          (Yojson.Safe.to_basic json) with
  | Error error ->
      assert_failure
        (Printf.sprintf
           "authoritative Family_diagnostic_v1 rejected output: %s (%s) stderr=%s"
           (Cabol_family_evidence.Family_diagnostic_v1.string_of_error_code
              (Cabol_family_evidence.Family_diagnostic_v1.error_code error))
           (Cabol_family_evidence.Family_diagnostic_v1.error_message error)
           stderr)
  | Ok decoded ->
      let got_code =
        Cabol_family_evidence.Artifact_receipt_r2.Diagnostic_code.to_string
          (Cabol_family_evidence.Family_diagnostic_v1.code decoded)
      in
      assert_equal ~msg:"family-diagnostic code" code got_code;
      let span = Cabol_family_evidence.Family_diagnostic_v1.span decoded in
      let module Span = Cabol_family_evidence.Artifact_receipt_r2.Span in
      (* D-DIAG: Span columns are 1-based source columns from failure.span. *)
      assert_equal ~msg:"family-diagnostic line_start" line
        (Span.line_start span);
      assert_equal ~msg:"family-diagnostic column_start" column
        (Span.column_start span);
      assert_equal ~msg:"family-diagnostic line_end" end_line
        (Span.line_end span);
      assert_equal ~msg:"family-diagnostic column_end" end_column
        (Span.column_end span)

let test_family_diagnostic_emits_machine_fields _ =
  with_temp_source ~prefix:"ox_h11_fd_" assert_goal_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let check = run_cli [ "check"; "--family-diagnostic"; path ] in
      assert_bool "family-diagnostic check exits nonzero" (check.status <> 0);
      assert_equal ~msg:"family-diagnostic check stdout empty" "" check.stdout;
      assert_family_diagnostic_machine ~line:3 ~column:10 ~end_line:3
        ~end_column:16 ~code:dynamic_code check.stderr;
      let compile =
        run_cli
          [ "compile"; path; "--family-diagnostic"; "-o"; uplc; "--source-map" ]
      in
      assert_bool "family-diagnostic compile exits nonzero"
        (compile.status <> 0);
      assert_equal ~msg:"family-diagnostic compile stdout empty" ""
        compile.stdout;
      assert_family_diagnostic_machine ~line:3 ~column:10 ~end_line:3
        ~end_column:16 ~code:dynamic_code compile.stderr;
      assert_no_artifacts ~uplc ~map)

(** ---- Third-rejection RED characterizations (5a9c8f31c) ---- *)

let custodian_plus_query_source =
  valid_fallback_custodian_cancel_source ^ "?- custodian(cust).\n"

let fc05_dispatch_canonical_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_redeemer_constr(integer::out) is semidet.\n\
   pred claim_tag(integer::in) is semidet.\n\
   pred cancel_tag(integer::in) is semidet.\n\
   pred vault_datum(payment_key_hash::out, payment_key_hash::out, integer::out, \
integer::out) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred selected_claim(integer::out) is semidet.\n\
   pred selected_cancel(integer::out) is semidet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   pred fc05_cancel(payment_key_hash::out) is semidet.\n\
   claim_tag(0).\n\
   cancel_tag(1).\n\
   selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n\
   selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).\n\
   fc05_claim(Paid, Lower) :- selected_claim(Action), vault_datum(Ben, Cust, \
Deadline, Minimum), tx_signatory(Ben), sum(tx_output(Ben, Amount), Amount, \
Paid), Paid >= Minimum, tx_validity_lower(Lower), Lower >= Deadline.\n\
   fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, Deadline, \
Minimum), tx_signatory(Pkh).\n"

let fc05_dispatch_extra_decl_source =
  fc05_dispatch_canonical_source
  ^ "pred ghost(integer::in) is semidet.\n"

let paid_sum_semidet_source =
  "pred tx_output(payment_key_hash::out, integer::out) is semidet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40.\n"

let paid_sum_wrong_mode_source =
  "pred tx_output(payment_key_hash::in, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40.\n"

let paid_sum_wrong_arity_source =
  "pred tx_output(payment_key_hash::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben), Amount, Paid), Paid >= 40.\n"

let paid_sum_wrong_head_det_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is nondet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40.\n"

let paid_sum_extra_query_source =
  "pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred shared_paid_to(integer::out) is semidet.\n\
   shared_paid_to(Paid) :- sum(tx_output(ben, Amount), Amount, Paid), Paid >= \
40.\n\
   ?- shared_paid_to(Paid).\n"

let fc06_claim_extra_query_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(buyer).\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer).\n\
   ?- buyer(buyer).\n"

let fc01_refund_extra_rule_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred fc01_refund(payment_key_hash::out) is semidet.\n\
   pred ghost(payment_key_hash::out) is semidet.\n\
   fc01_refund(cust) :- tx_signatory(cust).\n\
   ghost(X) :- tx_signatory(X).\n"

let signer_count_extra_decl_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred authorized_signer(payment_key_hash::in) is semidet.\n\
   pred present(payment_key_hash::out) is nondet.\n\
   pred threshold_met(integer::out) is semidet.\n\
   pred ghost(integer::in) is semidet.\n\
   authorized_signer(a1).\n\
   authorized_signer(a2).\n\
   present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).\n\
   threshold_met(Count) :- count(present(_), Count), 2 <= Count.\n"

let validity_extra_query_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   shared_valid_from() :- tx_validity_lower(L), L >= 1000.\n\
   ?- shared_valid_from().\n"

let auth_eligible_other_self_call_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred allow_member(payment_key_hash::in) is semidet.\n\
   pred blocked_member(payment_key_hash::in) is semidet.\n\
   pred eligible(payment_key_hash::out) is semidet.\n\
   allow_member(\"616c6963655f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   eligible(Key) :- tx_signatory(Key), allow_member(Key), not \
blocked_member(Key), eligible(Other).\n"

let fc06_invalid_hashlock_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(\"62757965725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   hashlock(\"not-a-valid-sha256-digest\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer).\n"

(** Fact carries the portfolio digest; body uses a different valid 64-hex
    literal. Compiling the fact digest would accept a rule with no witness of
    that digest. *)
let fc06_claim_hashlock_body_literal_mismatch_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(\"62757965725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), \
hashlock(\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"), \
tx_signatory(Buyer).\n"

(** Body string literal exactly equals the singleton hashlock fact — still a
    valid declarative witness of the frozen digest. *)
let fc06_claim_hashlock_body_literal_match_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(\"62757965725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), \
hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\"), \
tx_signatory(Buyer).\n"

let assert_compile_refuses_public source =
  with_temp_source ~prefix:"ox_h11_inv_" source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      let flat = Filename.chop_extension path ^ ".flat" in
      let cbor = Filename.chop_extension path ^ ".cbor" in
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ uplc; map; flat; cbor ];
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_bool "inventory mutant exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"inventory mutant stdout empty" "" compile.stdout;
      assert_bool "inventory mutant has no stamp"
        (not (contains compile.stdout "stamp="));
      assert_no_artifacts ~uplc ~map;
      assert_bool "no Flat artifact" (not (Sys.file_exists flat));
      assert_bool "no CBOR artifact" (not (Sys.file_exists cbor)))

let test_custodian_plus_query_refuses _ =
  assert_compile_refuses_public custodian_plus_query_source

let test_fc05_dispatch_extra_decl_refuses _ =
  assert_compile_refuses_public fc05_dispatch_extra_decl_source

let test_complete_inventory_mutants_refuse _ =
  List.iter assert_compile_refuses_public
    [
      custodian_plus_query_source;
      fc05_dispatch_extra_decl_source;
      paid_sum_extra_query_source;
      fc06_claim_extra_query_source;
      fc01_refund_extra_rule_source;
      signer_count_extra_decl_source;
      validity_extra_query_source;
    ]

let test_paid_sum_declaration_signature_mutants_refuse _ =
  List.iter assert_compile_refuses_public
    [
      paid_sum_semidet_source;
      paid_sum_wrong_mode_source;
      paid_sum_wrong_arity_source;
      paid_sum_wrong_head_det_source;
    ]

let test_auth_eligible_other_keeps_e2815 _ =
  (* Positive recursion is reported on the [eligible] declaration span (line 4),
     matching other E2815 public refusals — not the recursive rule body. *)
  assert_public_refusal ~code:unbounded_code ~line:4 ~column:1
    auth_eligible_other_self_call_source

let test_fc06_invalid_hashlock_family_diagnostic_e2780 _ =
  with_temp_source ~prefix:"ox_h11_e2780_" fc06_invalid_hashlock_source
    (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let compile =
        run_cli
          [ "compile"; path; "--family-diagnostic"; "-o"; uplc; "--source-map" ]
      in
      assert_bool "invalid hashlock exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"invalid hashlock stdout empty" "" compile.stdout;
      assert_bool "invalid hashlock is not CLOG-SURFACE"
        (not (contains compile.stderr "CLOG-SURFACE"));
      (* hashlock fact is on line 6; span covers the full fact statement. *)
      assert_family_diagnostic_machine ~line:6 ~column:1 ~end_line:6
        ~end_column:38 ~code:"CLOG-E2780" compile.stderr;
      assert_no_artifacts ~uplc ~map)

let test_fc06_claim_hashlock_body_literal_mismatch_refuses _ =
  with_temp_source ~prefix:"ox_h11_hl_mm_"
    fc06_claim_hashlock_body_literal_mismatch_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let compile =
        run_cli
          [ "compile"; path; "--family-diagnostic"; "-o"; uplc; "--source-map" ]
      in
      assert_bool "hashlock body mismatch exits nonzero" (compile.status <> 0);
      assert_equal ~msg:"hashlock body mismatch stdout empty" "" compile.stdout;
      assert_bool "hashlock body mismatch has no success stamp"
        (not (contains compile.stdout "stamp="));
      assert_family_diagnostic_machine ~line:7 ~column:45 ~end_line:7
        ~end_column:111 ~code:"CLOG-E2782" compile.stderr;
      assert_no_artifacts ~uplc ~map)

let test_fc06_claim_hashlock_body_literal_match_compiles _ =
  with_temp_source ~prefix:"ox_h11_hl_eq_"
    fc06_claim_hashlock_body_literal_match_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let compile =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_equal ~msg:"hashlock body match compile exit" 0 compile.status;
      assert_bool "hashlock body match residual stamp"
        (contains compile.stdout "stamp=" && contains compile.stdout "ok");
      assert_bool "hashlock body match wrote UPLC" (Sys.file_exists uplc);
      assert_bool "hashlock body match wrote map" (Sys.file_exists map);
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ])

(** ---- Fourth-rejection RED characterizations (7575104ad) ---- *)

let shipped_fc05_cancel_path =
  Filename.concat project_root
    "examples/family/contracts/FC05-vault-claim-cancel/cardalog/cancel.clog"

let shipped_fc05_cancel_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred custodian(payment_key_hash::in) is semidet.\n\
   pred fc05_cancel(payment_key_hash::out) is semidet.\n\
   \n\
   custodian(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   \n\
   fc05_cancel(Pkh) :- custodian(Pkh), tx_signatory(Pkh).\n"

let test_shipped_fc05_cancel_compiles _ =
  assert_bool "shipped cancel.clog present"
    (Sys.file_exists shipped_fc05_cancel_path);
  let shipped = read_file shipped_fc05_cancel_path in
  assert_bool "shipped cancel declares cancel/1"
    (contains shipped "cancel/1");
  with_temp_source ~prefix:"ox_h11_fc05c_" shipped_fc05_cancel_source
    (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let result =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_equal ~msg:"shipped fc05_cancel compile exit" 0 result.status;
      assert_bool "shipped fc05_cancel residual stamp"
        (contains result.stdout "stamp=" && contains result.stdout "ok");
      assert_bool "shipped fc05_cancel wrote UPLC" (Sys.file_exists uplc);
      assert_bool "shipped fc05_cancel wrote map" (Sys.file_exists map);
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ]);
  (* Exact portfolio path must also compile. *)
  let uplc = Filename.temp_file "ox_h11_shipped_cancel_" ".uplc" in
  let map = uplc ^ ".map" in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
  let result =
    run_cli
      [ "compile"; shipped_fc05_cancel_path; "-o"; uplc; "--source-map" ]
  in
  assert_equal ~msg:"portfolio cancel.clog compile exit" 0 result.status;
  assert_bool "portfolio cancel residual stamp"
    (contains result.stdout "stamp=" && contains result.stdout "ok");
  assert_bool "portfolio cancel wrote UPLC" (Sys.file_exists uplc);
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ]

let unsupported_shape_base_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred weird(payment_key_hash::out) is semidet.\n\
   weird(X) :- tx_signatory(X).\n"

let unsupported_shape_comment_source =
  "pred tx_signatory(payment_key_hash::out) is nondet. % CLOG-E2780\n\
   pred weird(payment_key_hash::out) is semidet.\n\
   weird(X) :- tx_signatory(X).\n"

let test_comment_code_token_does_not_change_routing _ =
  with_temp_source ~prefix:"ox_h11_cmt0_" unsupported_shape_base_source
    (fun path_a ->
      with_temp_source ~prefix:"ox_h11_cmt1_" unsupported_shape_comment_source
        (fun path_b ->
          let run path =
            let uplc = Filename.chop_extension path ^ ".uplc" in
            let map = uplc ^ ".map" in
            List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
            let machine =
              run_cli
                [
                  "compile"; path; "--family-diagnostic"; "-o"; uplc;
                  "--source-map";
                ]
            in
            List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
            machine
          in
          let machine_a = run path_a in
          let machine_b = run path_b in
          assert_bool "base unsupported exits nonzero" (machine_a.status <> 0);
          assert_bool "commented unsupported exits nonzero"
            (machine_b.status <> 0);
          assert_equal ~msg:"comment must not change stdout" machine_a.stdout
            machine_b.stdout;
          let _, fields_a = parse_family_diagnostic_json machine_a.stderr in
          let _, fields_b = parse_family_diagnostic_json machine_b.stderr in
          let code_of fields =
            match List.assoc_opt "code" fields with
            | Some (`String s) -> s
            | _ -> assert_failure "missing machine code"
          in
          let code_a = code_of fields_a in
          let code_b = code_of fields_b in
          assert_equal ~msg:"comment must not change machine code" code_a
            code_b;
          assert_bool "same-line %% CLOG-E2780 must not invent SURFACE"
            (code_b <> "CLOG-SURFACE" || code_a = "CLOG-SURFACE")))

let oversized_valid_from_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   shared_valid_from() :- tx_validity_lower(L),\n\
                          L >= \
999999999999999999999999999999999999999999999999.\n"

let test_oversized_valid_from_no_z_overflow _ =
  with_temp_source ~prefix:"ox_h11_zov_" oversized_valid_from_source
    (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let result =
        run_cli
          [ "compile"; path; "--family-diagnostic"; "-o"; uplc; "--source-map" ]
      in
      assert_bool "oversized valid_from exits nonzero" (result.status <> 0);
      assert_equal ~msg:"oversized valid_from stdout empty" "" result.stdout;
      assert_bool "must not raise Z.Overflow"
        (not (contains result.stderr "Z.Overflow"));
      assert_bool "must not emit Fatal error exception"
        (not (contains result.stderr "Fatal error"));
      assert_bool "must emit machine or located diagnostic"
        (contains result.stderr "cabol.family.diagnostic/v1"
         || contains result.stderr "CLOG-");
      assert_no_artifacts ~uplc ~map)

let test_fallback_map_no_fabricated_residual_anchor _ =
  with_temp_source ~prefix:"ox_h11_map_" valid_fallback_custodian_cancel_source
    (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let result =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map" ]
      in
      assert_equal ~msg:"fallback compile exit" 0 result.status;
      assert_bool "fallback wrote map" (Sys.file_exists map);
      let map_text = read_file map in
      let decoded =
        match
          Source_map.decode ~empty_policy:Source_map.Require_nonempty map_text
        with
        | Ok decoded -> decoded
        | Error error ->
            assert_failure
              ("fallback map decode: " ^ Source_map.error_to_string error)
      in
      assert_bool "fallback map has segments"
        (decoded.stats.segment_count > 0);
      assert_bool "fallback map has named semantic sites"
        (decoded.named_mappings <> []);
      assert_bool "fallback map must not invent cardalog_residual anchor"
        (not
           (List.exists
              (fun (m : Source_map.named_mapping) ->
                m.Source_map.name = "cardalog_residual")
              decoded.named_mappings));
      assert_bool "fallback map must use exact input path provenance"
        (List.exists
           (fun (m : Source_map.named_mapping) ->
             m.Source_map.source = path)
           decoded.named_mappings);
      assert_bool
        "basename-only provenance is insufficient when path differs"
        (not
           (List.exists
              (fun (m : Source_map.named_mapping) ->
                m.Source_map.source <> path
                && Filename.basename m.Source_map.source
                   = Filename.basename path)
              decoded.named_mappings
            && not
                 (List.exists
                    (fun (m : Source_map.named_mapping) ->
                      m.Source_map.source = path)
                    decoded.named_mappings)));
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ])

(** ---- Fifth-rejection RED: UPLC/map coherence + semantic sites ---- *)

let base64_vlq_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let decode_base64_vlq text index =
  let result = ref 0 in
  let shift = ref 0 in
  let i = ref index in
  let rec loop () =
    if !i >= String.length text then None
    else
      match String.index_opt base64_vlq_alphabet text.[!i] with
      | None -> None
      | Some value ->
          incr i;
          result := !result lor ((value land 31) lsl !shift);
          if value land 32 <> 0 then (
            shift := !shift + 5;
            loop ())
          else
            let number =
              if !result land 1 <> 0 then -(!result lsr 1) else !result lsr 1
            in
            Some (number, !i)
  in
  loop ()

type generated_mapping = {
  generated_line : int;
  generated_column : int;
  name : string option;
  original_line : int option;
  original_column : int option;
}

(** Decode every Source Map v3 segment's generated coordinates from the raw
    [mappings] field. Does not pre-filter by source path. *)
let decode_generated_mappings map_text =
  let json = Yojson.Safe.from_string map_text in
  let fields =
    match json with
    | `Assoc fields -> fields
    | _ -> assert_failure "source map root must be an object"
  in
  let names =
    match List.assoc_opt "names" fields with
    | Some (`List names) ->
        List.map
          (function
            | `String name -> name
            | _ -> assert_failure "source map name must be a string")
          names
    | _ -> []
  in
  let mappings =
    match List.assoc_opt "mappings" fields with
    | Some (`String mappings) -> mappings
    | _ -> assert_failure "source map mappings must be a string"
  in
  let lines = String.split_on_char ';' mappings in
  let source_index = ref 0 in
  let original_line = ref 0 in
  let original_column = ref 0 in
  let name_index = ref 0 in
  let acc = ref [] in
  List.iteri
    (fun generated_line line ->
      let generated_column = ref 0 in
      if line <> "" then
        List.iter
          (fun segment ->
            if segment <> "" then
              let rec values index acc =
                match decode_base64_vlq segment index with
                | None -> List.rev acc
                | Some (value, next) -> values next (value :: acc)
              in
              match values 0 [] with
              | [] -> ()
              | generated_delta :: rest ->
                  generated_column := !generated_column + generated_delta;
                  let name, original_line_opt, original_column_opt =
                    match rest with
                    | source_delta :: line_delta :: column_delta :: name_rest ->
                        source_index := !source_index + source_delta;
                        original_line := !original_line + line_delta;
                        original_column := !original_column + column_delta;
                        let name =
                          match name_rest with
                          | [ name_delta ] ->
                              name_index := !name_index + name_delta;
                              if
                                !name_index >= 0
                                && !name_index < List.length names
                              then Some (List.nth names !name_index)
                              else None
                          | _ -> None
                        in
                        (name, Some !original_line, Some !original_column)
                    | _ -> (None, None, None)
                  in
                  acc :=
                    {
                      generated_line;
                      generated_column = !generated_column;
                      name;
                      original_line = original_line_opt;
                      original_column = original_column_opt;
                    }
                    :: !acc)
          (String.split_on_char ',' line))
    lines;
  List.rev !acc

let uplc_lines text = Array.of_list (String.split_on_char '\n' text)

let assert_generated_coords_within_uplc ~label ~uplc_text ~map_text =
  let lines = uplc_lines uplc_text in
  let mappings = decode_generated_mappings map_text in
  assert_bool (label ^ ": decoded generated mappings nonempty")
    (mappings <> []);
  List.iter
    (fun (m : generated_mapping) ->
      assert_bool
        (Printf.sprintf
           "%s: generated line %d out of range for %d-line UPLC" label
           m.generated_line (Array.length lines))
        (m.generated_line >= 0 && m.generated_line < Array.length lines);
      let line = lines.(m.generated_line) in
      assert_bool
        (Printf.sprintf
           "%s: generated %d:%d outside line length %d (name=%s)" label
           m.generated_line m.generated_column (String.length line)
           (Option.value m.name ~default:"-"))
        (m.generated_column >= 0 && m.generated_column <= String.length line))
    mappings;
  mappings

let uplc_builtin_names =
  [
    "unBData";
    "unConstrData";
    "unListData";
    "equalsByteString";
    "equalsInteger";
    "ifThenElse";
    "headList";
    "tailList";
    "nullList";
    "fstPair";
    "sndPair";
  ]

(** Documented fixed UPLC pretty-print prefixes that may immediately precede a
    named builtin token when the mapped generated column points at the wrapper
    rather than the identifier itself. No other prefixes are accepted. *)
let builtin_token_prefixes =
  [ ""; "(builtin "; "force (builtin "; "[(builtin "; "(force (builtin " ]

let substring_at line column =
  if column < 0 || column > String.length line then None
  else Some (String.sub line column (String.length line - column))

(** Prove [column] lands on [name], or on a documented fixed syntax prefix
    immediately followed by [name]. Same-line [contains] is intentionally
    rejected. *)
let assert_generated_column_on_builtin_token ~label ~line ~column ~name =
  match substring_at line column with
  | None ->
      assert_failure
        (Printf.sprintf "%s: column %d outside line for builtin %S" label column
           name)
  | Some rest ->
      let ok =
        List.exists
          (fun prefix ->
            let expected = prefix ^ name in
            String.length rest >= String.length expected
            && String.sub rest 0 (String.length expected) = expected)
          builtin_token_prefixes
      in
      assert_bool
        (Printf.sprintf
           "%s: builtin %S must start at generated column %d (or documented \
            prefix+token); rest=%S"
           label name column
           (String.sub rest 0 (min 40 (String.length rest))))
        ok

type exact_source_site = {
  (* Stable semantic Source Map name; may differ from the source token
     (e.g. paid_comparison over >=). *)
  name : string;
  (* Exact source bytes at line_1based:column_start_1based..column_end_1based. *)
  source_lexeme : string;
  (* 1-based source line of the lexeme. *)
  line_1based : int;
  (* 1-based inclusive start column of the lexeme. *)
  column_start_1based : int;
  (* 1-based inclusive end column of the lexeme (last character). *)
  column_end_1based : int;
}

let assert_exact_named_source_site ~label ~path
    (site : exact_source_site) (decoded : Source_map.decoded) =
  let want_line = site.line_1based - 1 in
  let want_col = site.column_start_1based - 1 in
  let span_width =
    site.column_end_1based - site.column_start_1based + 1
  in
  assert_equal
    ~msg:
      (Printf.sprintf "%s: %S span width must equal source_lexeme length" label
         site.name)
    span_width
    (String.length site.source_lexeme);
  let source_lines =
    Array.of_list (String.split_on_char '\n' (read_file path))
  in
  assert_bool
    (Printf.sprintf "%s: %S line %d out of range for source" label site.name
       site.line_1based)
    (site.line_1based >= 1 && site.line_1based <= Array.length source_lines);
  let source_line = source_lines.(want_line) in
  assert_bool
    (Printf.sprintf
       "%s: %S columns %d-%d outside source line length %d" label site.name
       site.column_start_1based site.column_end_1based
       (String.length source_line))
    (want_col >= 0 && want_col + span_width <= String.length source_line);
  let actual_lexeme = String.sub source_line want_col span_width in
  assert_equal
    ~msg:
      (Printf.sprintf "%s: %S source bytes at %d:%d..%d" label site.name
         site.line_1based site.column_start_1based site.column_end_1based)
    site.source_lexeme actual_lexeme;
  let hits =
    List.filter
      (fun (m : Source_map.named_mapping) ->
        m.Source_map.name = site.name && m.Source_map.source = path)
      decoded.named_mappings
  in
  assert_bool
    (Printf.sprintf "%s: named site %S with exact path must exist" label
       site.name)
    (hits <> []);
  assert_bool
    (Printf.sprintf
       "%s: %S must use exact original start %d:%d (1-based %d:%d..%d)" label
       site.name want_line want_col site.line_1based site.column_start_1based
       site.column_end_1based)
    (List.exists
       (fun (m : Source_map.named_mapping) ->
         m.Source_map.original_line = want_line
         && m.Source_map.original_column = want_col)
       hits)

let assert_meaningful_semantic_sites ~label ~path ~uplc_text ~map_text
    ~(exact_sites : exact_source_site list) ~min_distinct_original_sites =
  let lines = uplc_lines uplc_text in
  let mappings =
    assert_generated_coords_within_uplc ~label ~uplc_text ~map_text
  in
  let decoded =
    match Source_map.decode ~empty_policy:Source_map.Require_nonempty map_text with
    | Ok decoded -> decoded
    | Error error ->
        assert_failure (label ^ " decode: " ^ Source_map.error_to_string error)
  in
  assert_bool (label ^ ": exact input path provenance")
    (List.exists
       (fun (m : Source_map.named_mapping) -> m.Source_map.source = path)
       decoded.named_mappings);
  List.iter
    (fun site -> assert_exact_named_source_site ~label ~path site decoded)
    exact_sites;
  let original_sites =
    List.filter_map
      (fun (m : generated_mapping) ->
        match m.original_line, m.original_column with
        | Some line, Some column -> Some (line, column)
        | _ -> None)
      mappings
    |> List.sort_uniq compare
  in
  assert_bool
    (Printf.sprintf
       "%s: need >= %d distinct original sites (got %d); single rule-head \
        propagation is insufficient"
       label min_distinct_original_sites (List.length original_sites))
    (List.length original_sites >= min_distinct_original_sites);
  let builtin_hits =
    List.filter
      (fun (m : generated_mapping) ->
        match m.name with
        | Some name when List.mem name uplc_builtin_names -> true
        | _ -> false)
      mappings
  in
  assert_bool (label ^ ": map must name at least one UPLC builtin")
    (builtin_hits <> []);
  List.iter
    (fun (m : generated_mapping) ->
      match m.name with
      | Some name when List.mem name uplc_builtin_names ->
          let line = lines.(m.generated_line) in
          assert_generated_column_on_builtin_token ~label ~line
            ~column:m.generated_column ~name
      | _ -> ())
    builtin_hits

let two_rule_signer_count_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred authorized_signer(payment_key_hash::in) is semidet.\n\
   pred present(payment_key_hash::out) is nondet.\n\
   pred threshold_met(integer::out) is semidet.\n\
   \n\
   authorized_signer(\"070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3\").\n\
   authorized_signer(\"36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15\").\n\
   \n\
   present(Signer) :- authorized_signer(Signer), tx_signatory(Signer).\n\
   threshold_met(Count) :- count(present(_), Count), 2 <= Count.\n"

(* Ruling 25: map-coherence fidelity pins the O1 lowering. *)
let compile_with_map ~prefix source f =
  with_temp_source ~prefix source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let result =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map"; "-O"; "1" ]
      in
      assert_equal ~msg:(prefix ^ " compile exit") 0 result.status;
      assert_bool (prefix ^ " wrote UPLC") (Sys.file_exists uplc);
      assert_bool (prefix ^ " wrote map") (Sys.file_exists map);
      let uplc_text = read_file uplc in
      let map_text = read_file map in
      f ~path ~uplc_text ~map_text;
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ])

let test_shipped_fc05_cancel_map_coherent_with_uplc _ =
  compile_with_map ~prefix:"ox_h11_fc05map_" shipped_fc05_cancel_source
    (fun ~path ~uplc_text ~map_text ->
      (* Rule head [fc05_cancel] at 1-based 7:1-11 in the temp source. *)
      assert_meaningful_semantic_sites ~label:"fc05_cancel" ~path ~uplc_text
        ~map_text
        ~exact_sites:
          [
            {
              name = "fc05_cancel";
              source_lexeme = "fc05_cancel";
              line_1based = 7;
              column_start_1based = 1;
              column_end_1based = 11;
            };
          ]
        ~min_distinct_original_sites:2)

let test_two_rule_signer_count_map_coherent_with_uplc _ =
  compile_with_map ~prefix:"ox_h11_scmap_" two_rule_signer_count_source
    (fun ~path ~uplc_text ~map_text ->
      (* [present] 9:1-7 and [threshold_met] 10:1-13 in the temp source. *)
      assert_meaningful_semantic_sites ~label:"signer_count" ~path ~uplc_text
        ~map_text
        ~exact_sites:
          [
            {
              name = "present";
              source_lexeme = "present";
              line_1based = 9;
              column_start_1based = 1;
              column_end_1based = 7;
            };
            {
              name = "threshold_met";
              source_lexeme = "threshold_met";
              line_1based = 10;
              column_start_1based = 1;
              column_end_1based = 13;
            };
          ]
        ~min_distinct_original_sites:2)

(** Retained RED: exact custodian cancel(Key) specialization-miss fallback must
    publish a Source Map coherent with the emitted UPLC (not a map for a
    discarded residual document). Rule head [cancel] is 1-based 5:1-6. *)
let test_fallback_custodian_cancel_map_coherent_with_uplc _ =
  compile_with_map ~prefix:"ox_h11_fbmap_" valid_fallback_custodian_cancel_source
    (fun ~path ~uplc_text ~map_text ->
      assert_meaningful_semantic_sites ~label:"custodian_cancel" ~path ~uplc_text
        ~map_text
        ~exact_sites:
          [
            {
              name = "cancel";
              source_lexeme = "cancel";
              line_1based = 5;
              column_start_1based = 1;
              column_end_1based = 6;
            };
          ]
        ~min_distinct_original_sites:2)

(** {2 Residual-map route inventory}

    Bypass [ensure_residual_source_map] salvage (coherent original emit; no new
    brittle RED): [try_bounded], [Fc05_dispatch_family.try_compile],
    [Fc06_dispatch_family.try_compile], and fragment [try_fc05_cancel] /
    [try_signer_count] (retained RED cases already pin those).

    Salvage / single-head rewrite routes — table-driven RED below. Custodian
    cancel keeps its dedicated case above plus hostile-filename success. *)

let fc05_claim_positive_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred beneficiary(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred tx_output(payment_key_hash::out, integer::out) is nondet.\n\
   pred fc05_claim(integer::out, integer::out) is semidet.\n\
   beneficiary(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   fc05_claim(Paid, Lower) :- beneficiary(Ben), tx_signatory(Ben), \
sum(tx_output(Ben, Amount), Amount, Paid), Paid >= 40, \
tx_validity_lower(Lower), Lower >= 1000.\n"

let fc06_claim_positive_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred buyer(payment_key_hash::in) is semidet.\n\
   pred hashlock(string::in) is semidet.\n\
   pred fc06_claim(payment_key_hash::out) is semidet.\n\
   buyer(\"62757965725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   hashlock(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
   fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer).\n"

let fc06_refund_positive_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred seller(payment_key_hash::in) is semidet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred fc06_refund(payment_key_hash::out) is semidet.\n\
   seller(\"73656c6c65725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n\
   fc06_refund(Seller) :- seller(Seller), tx_signatory(Seller), \
tx_validity_lower(Lower), Lower >= 2000.\n"

let fc01_claim_positive_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred tx_validity_lower(integer::out) is semidet.\n\
   pred fc01_claim(integer::out) is semidet.\n\
   fc01_claim(Lower) :- tx_signatory(\"62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\"), tx_validity_lower(Lower), Lower >= \
1000.\n"

let fc01_refund_positive_source =
  "pred tx_signatory(payment_key_hash::out) is nondet.\n\
   pred fc01_refund(payment_key_hash::out) is semidet.\n\
   fc01_refund(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\") :- tx_signatory(\"637573745f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f\").\n"

let shared_valid_from_positive_source =
  "pred tx_validity_lower(integer::out) is semidet.\n\
   pred shared_valid_from() is semidet.\n\
   shared_valid_from() :- tx_validity_lower(L), L >= 1000.\n"

type salvage_residual_map_route = {
  label : string;
  prefix : string;
  source : string;
  exact_sites : exact_source_site list;
}

(** Predicate / aggregate / comparison spans are 1-based on OCaml [\\n\\]
    continuation bytes (indent after continuations is stripped). Stable names
    [sum], [paid_comparison], and [validity_comparison] correspond to source
    lexemes [sum] and [>=]. *)
let salvage_residual_map_routes : salvage_residual_map_route list =
  [
    {
      label = "fc05_claim";
      prefix = "ox_h11_s_fc05cl_";
      source = fc05_claim_positive_source;
      exact_sites =
        [
          {
            name = "fc05_claim";
            source_lexeme = "fc05_claim";
            line_1based = 7;
            column_start_1based = 1;
            column_end_1based = 10;
          };
          {
            name = "tx_signatory";
            source_lexeme = "tx_signatory";
            line_1based = 7;
            column_start_1based = 46;
            column_end_1based = 57;
          };
          {
            name = "sum";
            source_lexeme = "sum";
            line_1based = 7;
            column_start_1based = 65;
            column_end_1based = 67;
          };
          {
            name = "tx_output";
            source_lexeme = "tx_output";
            line_1based = 7;
            column_start_1based = 69;
            column_end_1based = 77;
          };
          {
            name = "paid_comparison";
            source_lexeme = ">=";
            line_1based = 7;
            column_start_1based = 113;
            column_end_1based = 114;
          };
          {
            name = "tx_validity_lower";
            source_lexeme = "tx_validity_lower";
            line_1based = 7;
            column_start_1based = 120;
            column_end_1based = 136;
          };
          {
            name = "validity_comparison";
            source_lexeme = ">=";
            line_1based = 7;
            column_start_1based = 152;
            column_end_1based = 153;
          };
        ];
    };
    {
      label = "fc06_claim";
      prefix = "ox_h11_s_fc06cl_";
      source = fc06_claim_positive_source;
      exact_sites =
        [
          {
            name = "fc06_claim";
            source_lexeme = "fc06_claim";
            line_1based = 7;
            column_start_1based = 1;
            column_end_1based = 10;
          };
          {
            name = "hashlock";
            source_lexeme = "hashlock";
            line_1based = 7;
            column_start_1based = 36;
            column_end_1based = 43;
          };
          {
            name = "tx_signatory";
            source_lexeme = "tx_signatory";
            line_1based = 7;
            column_start_1based = 54;
            column_end_1based = 65;
          };
        ];
    };
    {
      label = "fc06_refund";
      prefix = "ox_h11_s_fc06rf_";
      source = fc06_refund_positive_source;
      exact_sites =
        [
          {
            name = "fc06_refund";
            source_lexeme = "fc06_refund";
            line_1based = 6;
            column_start_1based = 1;
            column_end_1based = 11;
          };
          {
            name = "tx_signatory";
            source_lexeme = "tx_signatory";
            line_1based = 6;
            column_start_1based = 40;
            column_end_1based = 51;
          };
          {
            name = "tx_validity_lower";
            source_lexeme = "tx_validity_lower";
            line_1based = 6;
            column_start_1based = 62;
            column_end_1based = 78;
          };
          {
            name = "validity_comparison";
            source_lexeme = ">=";
            line_1based = 6;
            column_start_1based = 94;
            column_end_1based = 95;
          };
        ];
    };
    {
      label = "signer_validity";
      prefix = "ox_h11_s_fc01cl_";
      source = fc01_claim_positive_source;
      exact_sites =
        [
          {
            name = "fc01_claim";
            source_lexeme = "fc01_claim";
            line_1based = 4;
            column_start_1based = 1;
            column_end_1based = 10;
          };
          {
            name = "tx_signatory";
            source_lexeme = "tx_signatory";
            line_1based = 4;
            column_start_1based = 22;
            column_end_1based = 33;
          };
          (* Validated 56-hex key literal (+55 columns): the rule-body key
             atom is spelled as pkh hex under FAM-2. *)
          {
            name = "tx_validity_lower";
            source_lexeme = "tx_validity_lower";
            line_1based = 4;
            column_start_1based = 96;
            column_end_1based = 112;
          };
          {
            name = "validity_comparison";
            source_lexeme = ">=";
            line_1based = 4;
            column_start_1based = 128;
            column_end_1based = 129;
          };
        ];
    };
    {
      label = "signer_only";
      prefix = "ox_h11_s_fc01rf_";
      source = fc01_refund_positive_source;
      exact_sites =
        [
          {
            name = "fc01_refund";
            source_lexeme = "fc01_refund";
            line_1based = 3;
            column_start_1based = 1;
            column_end_1based = 11;
          };
          (* Validated 56-hex key literal (+54 columns): the rule-head key
             atom is spelled as pkh hex under FAM-2. *)
          {
            name = "tx_signatory";
            source_lexeme = "tx_signatory";
            line_1based = 3;
            column_start_1based = 76;
            column_end_1based = 87;
          };
        ];
    };
    {
      label = "paid_sum";
      prefix = "ox_h11_s_paid_";
      source = paid_ben_source;
      exact_sites =
        [
          {
            name = "shared_paid_to";
            source_lexeme = "shared_paid_to";
            line_1based = 3;
            column_start_1based = 1;
            column_end_1based = 14;
          };
          {
            name = "sum";
            source_lexeme = "sum";
            line_1based = 3;
            column_start_1based = 25;
            column_end_1based = 27;
          };
          {
            name = "tx_output";
            source_lexeme = "tx_output";
            line_1based = 3;
            column_start_1based = 29;
            column_end_1based = 37;
          };
          (* Validated 56-hex key literal (+55 columns): the rule-body key
             atom is spelled as pkh hex under FAM-2. *)
          {
            name = "paid_comparison";
            source_lexeme = ">=";
            line_1based = 3;
            column_start_1based = 128;
            column_end_1based = 129;
          };
        ];
    };
    {
      label = "validity_only";
      prefix = "ox_h11_s_valid_";
      source = shared_valid_from_positive_source;
      exact_sites =
        [
          {
            name = "shared_valid_from";
            source_lexeme = "shared_valid_from";
            line_1based = 3;
            column_start_1based = 1;
            column_end_1based = 17;
          };
          {
            name = "tx_validity_lower";
            source_lexeme = "tx_validity_lower";
            line_1based = 3;
            column_start_1based = 24;
            column_end_1based = 40;
          };
          {
            name = "validity_comparison";
            source_lexeme = ">=";
            line_1based = 3;
            column_start_1based = 48;
            column_end_1based = 49;
          };
        ];
    };
  ]

(** Compile twice against the same source path and UPLC/map outputs so
    provenance-bearing map bytes remain comparable after GREEN. *)
let assert_salvage_residual_map_route (route : salvage_residual_map_route) =
  with_temp_source ~prefix:route.prefix route.source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      let compile_once () =
        List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
        let result =
          run_cli [ "compile"; path; "-o"; uplc; "--source-map"; "-O"; "1" ]
        in
        assert_equal ~msg:(route.label ^ " compile exit") 0 result.status;
        assert_bool (route.label ^ " wrote UPLC") (Sys.file_exists uplc);
        assert_bool (route.label ^ " wrote map") (Sys.file_exists map);
        (read_file uplc, read_file map)
      in
      let uplc_a, map_a = compile_once () in
      assert_meaningful_semantic_sites ~label:route.label ~path ~uplc_text:uplc_a
        ~map_text:map_a ~exact_sites:route.exact_sites
        ~min_distinct_original_sites:
          (max 2 (List.length route.exact_sites));
      let uplc_b, map_b = compile_once () in
      assert_equal ~msg:(route.label ^ " deterministic UPLC bytes") uplc_a
        uplc_b;
      assert_equal ~msg:(route.label ^ " deterministic map bytes") map_a map_b;
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ])

let salvage_residual_map_route_cases =
  List.map
    (fun (route : salvage_residual_map_route) ->
      (route.label ^ " salvage map coherent with UPLC")
      >:: fun _ -> assert_salvage_residual_map_route route)
    salvage_residual_map_routes

(** Hostile basename must still publish a map coherent with emitted UPLC for
    the retained custodian fallback (exact path + head/body predicate sites). *)
let test_hostile_filename_custodian_map_coherent_with_uplc _ =
  with_named_temp_source ~basename:"Prolog meta-call.clog"
    valid_fallback_custodian_cancel_source (fun path ->
      let uplc = Filename.chop_extension path ^ ".uplc" in
      let map = uplc ^ ".map" in
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ];
      let result =
        run_cli [ "compile"; path; "-o"; uplc; "--source-map"; "-O"; "1" ]
      in
      assert_equal ~msg:"hostile custodian compile exit" 0 result.status;
      assert_bool "hostile custodian wrote UPLC" (Sys.file_exists uplc);
      assert_bool "hostile custodian wrote map" (Sys.file_exists map);
      let uplc_text = read_file uplc in
      let map_text = read_file map in
      assert_meaningful_semantic_sites ~label:"hostile_custodian_cancel" ~path
        ~uplc_text ~map_text
        ~exact_sites:
          [
            {
              name = "cancel";
              source_lexeme = "cancel";
              line_1based = 5;
              column_start_1based = 1;
              column_end_1based = 6;
            };
            {
              name = "tx_signatory";
              source_lexeme = "tx_signatory";
              line_1based = 5;
              column_start_1based = 16;
              column_end_1based = 27;
            };
          ]
        ~min_distinct_original_sites:2;
      List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map ])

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
         "asserta public check/compile" >:: test_asserta_public;
         "assertz public check/compile" >:: test_assertz_public;
         "retract public check/compile" >:: test_retract_public;
         "call checked CLOG-E2813" >:: test_call_checked;
         "call public check/compile" >:: test_call_public;
         "call/2 is undeclared not meta-call" >:: test_call2_not_meta_call;
         "assert/2 is undeclared not dynamic-db" >:: test_assert2_not_dynamic_db;
         "cyclic = residual generic lex refusal" >:: test_cyclic_parse_generic;
         "cyclic = public generic refuse (no E2814)"
         >:: test_cyclic_public_generic;
         "recursive path plans deferred" >:: test_recursive_path_plans_deferred;
         "recursive path public refuses unbounded"
         >:: test_recursive_path_public;
         "recursive path + tx_signatory still E2815"
         >:: test_recursive_path_with_signatory_still_refused;
         "recursive pkh + tx_signatory still E2815"
         >:: test_recursive_pkh_with_signatory_still_refused;
         "recursive path+custodian E2815 owns compile"
         >:: test_recursive_path_custodian_shape_refused_public;
         "planner negative self-cycle owns compile"
         >:: test_planner_negative_self_cycle_refused_public;
         "family-diagnostic emits machine fields"
         >:: test_family_diagnostic_emits_machine_fields;
         "legal assertion identifier" >:: test_legal_assertion;
         "legal declared assert relation" >:: test_legal_assert_name;
         "legal declared call relation" >:: test_legal_call_name;
         "legal retracted_value identifier" >:: test_legal_retracted_value;
         "legal callback_allowed identifier" >:: test_legal_callback_allowed;
         "legal acyclic typed-Horn rule" >:: test_legal_acyclic_rule;
         "declared assert has no magic semantics"
         >:: test_legal_assert_has_no_magic;
         "declared call has no magic semantics"
         >:: test_legal_call_has_no_magic;
         "hostile Prolog meta-call filename same compile route"
         >:: test_hostile_filename_same_compile_route;
         "hostile filename success preserves UPLC"
         >:: test_hostile_filename_success_same_uplc;
         "parse-phase residual SC is final"
         >:: test_parse_phase_residual_sc_is_final;
         "recognizer extra-goal/fact mutants refuse"
         >:: test_recognizer_mutants_refuse;
         "paid sum extracts payee identity"
         >:: test_paid_sum_extracts_payee_identity;
         "custodian plus query refuses compile"
         >:: test_custodian_plus_query_refuses;
         "FC05 dispatch extra decl refuses"
         >:: test_fc05_dispatch_extra_decl_refuses;
         "complete inventory mutants refuse"
         >:: test_complete_inventory_mutants_refuse;
         "paid-sum declaration signature mutants refuse"
         >:: test_paid_sum_declaration_signature_mutants_refuse;
         "auth eligible(Other) keeps E2815"
         >:: test_auth_eligible_other_keeps_e2815;
         "FC06 invalid hashlock family-diagnostic E2780"
         >:: test_fc06_invalid_hashlock_family_diagnostic_e2780;
         "FC06 hashlock body literal mismatch refuses"
         >:: test_fc06_claim_hashlock_body_literal_mismatch_refuses;
         "FC06 hashlock body literal match compiles"
         >:: test_fc06_claim_hashlock_body_literal_match_compiles;
         "shipped FC05 cancel compiles"
         >:: test_shipped_fc05_cancel_compiles;
         "comment CLOG code token does not change routing"
         >:: test_comment_code_token_does_not_change_routing;
         "oversized valid_from no Z.Overflow"
         >:: test_oversized_valid_from_no_z_overflow;
         "fallback map has no fabricated residual anchor"
         >:: test_fallback_map_no_fabricated_residual_anchor;
         "shipped FC05 cancel map coherent with UPLC"
         >:: test_shipped_fc05_cancel_map_coherent_with_uplc;
         "two-rule signer-count map coherent with UPLC"
         >:: test_two_rule_signer_count_map_coherent_with_uplc;
         "fallback custodian cancel map coherent with UPLC"
         >:: test_fallback_custodian_cancel_map_coherent_with_uplc;
         "hostile filename custodian map coherent with UPLC"
         >:: test_hostile_filename_custodian_map_coherent_with_uplc;
       ]
  @ salvage_residual_map_route_cases

let () = run_test_tt_main suite
