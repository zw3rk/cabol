(* Guard-flags evaluator regressions (review round 1, F1).

   Every verdict here is pluc executing compiled UPLC bytes. The
   contexts are scripts/cost/contexts.py vesting_context() and its
   deadline-bytes mutation, rendered for pluc --arg. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Surface = Cabol_karda.Surface

let arg_accept =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #62626262626262626262626262626262626262626262626262626262], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 0 \
   [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_deadline_bytes =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #62626262626262626262626262626262626262626262626262626262], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 0 \
   [B #62626262626262626262626262626262626262626262626262626262, \
   B #646561646c696e65]]]]))"

(* F1: the locked vesting shape with the deadline never read. *)
let src_unused =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

(* F1: the deadline is read only when the short-circuited guard fails. *)
let src_some_paths =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "claimLogic:{[tx;datum]\n"
  ^ "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n"
  ^ "  require[\"window\";tx[`validity;`from]>=0|tx[`validity;`from]>=datum`deadline];\n"
  ^ "  1b\n"
  ^ " };\n"
  ^ "compiledValidator:PlutusV3.spendingValidator[\n"
  ^ "  VestingDatumV1.VestingDatum;\n"
  ^ "  claimLogic\n"
  ^ " ];\n"
  ^ "PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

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
  let path = Filename.temp_file "guard-f1-src" ".karda" in
  write_file path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let outcome =
        Surface.with_check_policy policy (fun () ->
            try Ok (Surface.compile_auto ~path src)
            with Invalid_argument message -> Error message)
      in
      match outcome with
      | Error message -> assert_failure (label ^ ": compile: " ^ message)
      | Ok outcome -> (
          match outcome.Cabol_backend.Compile.artifacts with
          | None ->
              assert_failure (label ^ ": no artifacts: " ^ diag_text
                                outcome.Cabol_backend.Compile.diagnostics)
          | Some _
            when Cabol_backend.Diagnostic.has_error
                   outcome.Cabol_backend.Compile.diagnostics ->
              assert_failure (label ^ ": errors: " ^ diag_text
                                outcome.Cabol_backend.Compile.diagnostics)
          | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc uplc_path arg =
  assert_bool "pluc is required for guard-flags evaluator regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "guard-f1-pluc" ".stdout" in
  let err_path = Filename.temp_file "guard-f1-pluc" ".stderr" in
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
      let pid =
        Unix.create_process "pluc" argv Unix.stdin out_fd err_fd
      in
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
  let uplc_path = Filename.temp_file "guard-f1-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

let test_f1_unused _ =
  let checked = CP.all_on and off = policy_off "fault-guards" in
  assert_verdict "unused/checked/accept" Accept
    (check_case "unused/checked/accept" src_unused checked arg_accept);
  assert_verdict "unused/checked/deadline-bytes" (Reject "check")
    (check_case "unused/checked/deadline-bytes" src_unused checked
       arg_deadline_bytes);
  assert_verdict "unused/off/accept" Accept
    (check_case "unused/off/accept" src_unused off arg_accept);
  assert_verdict "unused/off/deadline-bytes" (Reject "evaluator")
    (check_case "unused/off/deadline-bytes" src_unused off arg_deadline_bytes)

let test_f1_some_paths _ =
  let checked = CP.all_on and off = policy_off "fault-guards" in
  assert_verdict "paths/checked/accept" Accept
    (check_case "paths/checked/accept" src_some_paths checked arg_accept);
  assert_verdict "paths/checked/deadline-bytes" (Reject "check")
    (check_case "paths/checked/deadline-bytes" src_some_paths checked
       arg_deadline_bytes);
  assert_verdict "paths/off/accept" Accept
    (check_case "paths/off/accept" src_some_paths off arg_accept);
  assert_verdict "paths/off/deadline-bytes" (Reject "evaluator")
    (check_case "paths/off/deadline-bytes" src_some_paths off
       arg_deadline_bytes)

let suite =
  "guard flags evaluator" >::: [ "f1 unused field" >:: test_f1_unused;
                                 "f1 some paths" >:: test_f1_some_paths ]

let () = run_test_tt_main suite
