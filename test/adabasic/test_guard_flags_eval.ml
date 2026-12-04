(* Guard-flags evaluator regressions (review round 1, F3).

   Every verdict here is pluc executing compiled UPLC bytes. The
   contexts are scripts/cost/contexts.py vesting_context() and its
   ScriptInfo retagging 1 -> 2, rendered for pluc --arg. Ledger-context
   alone off must still reject the foreign purpose: the purpose tag
   test belongs to the purpose class alone. *)

open OUnit2

module CP = Cabol_common.Check_policy

let fixture =
  let root =
    match Sys.getenv_opt "ADABASIC_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.abas"

let read path = In_channel.with_open_text path In_channel.input_all

let arg_accept =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #62626262626262626262626262626262626262626262626262626262], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 0 \
   [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_retag2 =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #62626262626262626262626262626262626262626262626262626262], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 2 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 0 \
   [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let diag_text diags =
  String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string diags)

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let compile_uplc label src policy =
  let outcome = Cabol_adabasic.Adabasic_canonical_cli.compile_source_with ~check_policy:policy ~filename:"f3.abas" src in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (label ^ ": compile failed: " ^ diag_text
           outcome.Cabol_backend.Compile.diagnostics)

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc uplc_path arg =
  assert_bool "pluc is required for guard-flags evaluator regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "guard-f3-pluc" ".stdout" in
  let err_path = Filename.temp_file "guard-f3-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg";
           arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED code -> code
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject of string

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "Encountered error term" then Reject "check"
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:"
  then Reject "evaluator"
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let check_case label src policy arg =
  let uplc = compile_uplc label src policy in
  let uplc_path = Filename.temp_file "guard-f3-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

let test_f3_purpose_tag _ =
  let src = read fixture in
  let cases =
    [ ("checked", CP.all_on, Accept, Reject "check");
      ("ledger", policy_off "ledger-context", Accept, Reject "check");
      ("purpose", policy_off "purpose", Accept, Accept) ]
  in
  List.iter
    (fun (profile, policy, want_accept, want_retag) ->
      assert_verdict
        ("f3/" ^ profile ^ "/accept")
        want_accept
        (check_case ("f3/" ^ profile ^ "/accept") src policy arg_accept);
      assert_verdict
        ("f3/" ^ profile ^ "/retag2")
        want_retag
        (check_case ("f3/" ^ profile ^ "/retag2") src policy arg_retag2))
    cases

let suite =
  "guard flags evaluator" >::: [ "f3 purpose tag" >:: test_f3_purpose_tag ]

let () = run_test_tt_main suite
