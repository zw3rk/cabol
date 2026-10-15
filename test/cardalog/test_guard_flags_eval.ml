(* Guard-flags evaluator regressions (review round 1, F2).

   Every verdict here is pluc executing compiled UPLC bytes. The
   contexts are scripts/cost/contexts.py vesting_context() and three
   user-data mutations, rendered for pluc --arg. The two-clause
   program tries its datum clause first: a wrong-kind datum, Maybe,
   or scalar must fall through to the validity clause and accept,
   exactly as the checked build does, under every unchecked profile. *)

open OUnit2

module CP = Cabol_common.Check_policy
module Lower = Cabol_cardalog.Locked_lower

let arg_valid =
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

let arg_datum_integer =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #62626262626262626262626262626262626262626262626262626262], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [I 9]]]))"

let arg_maybe_integer =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List \
   [B #62626262626262626262626262626262626262626262626262626262], Map [], \
   Map [], B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 \
   [B #6330317478, I 0], I 9]]))"

(* F2: the validity clause comes first in source (tried last); the datum
   clause comes second (tried first). *)
let src_two_clause =
  ":- module(family_vesting_claim, [claim/1]).\n"
  ^ ":- use_module(cardano_plutus_v3).\n"
  ^ ":- use_module(vesting_datum_v1).\n" ^ "\n" ^ ":- plutus(v3).\n"
  ^ ":- export_validator(claim/1).\n"
  ^ ":- traversal_bound(tx_signer/2, signatories_of(1)).\n" ^ "\n"
  ^ "claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :- \
     tx_validity_start(TxInfo, From), From >= 1500.\n" ^ "\n"
  ^ "claim(\n"
  ^ "    script_context(\n" ^ "        TxInfo,\n"
  ^ "        _Redeemer,\n"
  ^ "        spending_script(_TxOutRef,\n"
  ^ "                        just(vesting_datum(Beneficiary, Deadline)))\n"
  ^ "    )\n" ^ ") :-\n"
  ^ "    tx_signer(TxInfo, Beneficiary),\n"
  ^ "    tx_validity_start(TxInfo, From),\n"
  ^ "    From >= Deadline.\n"

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let compile_uplc label path src policy =
  let compiled =
    Lower.with_policy policy (fun () -> Lower.compile ~filename:path src)
  in
  match compiled with
  | Error error ->
      assert_failure
        (label ^ ": compile: " ^ error.code ^ ": " ^ error.message)
  | Ok compiled -> (
      match compiled.outcome.Cabol_backend.Compile.artifacts with
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "\n"
                (List.map Cabol_backend.Diagnostic.to_string
                   compiled.outcome.Cabol_backend.Compile.diagnostics))
      | Some _
        when Cabol_backend.Diagnostic.has_error
               compiled.outcome.Cabol_backend.Compile.diagnostics ->
          assert_failure
            (label ^ ": errors: "
            ^ String.concat "\n"
                (List.map Cabol_backend.Diagnostic.to_string
                   compiled.outcome.Cabol_backend.Compile.diagnostics))
      | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text)

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc uplc_path arg =
  assert_bool "pluc is required for guard-flags evaluator regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "guard-f2-pluc" ".stdout" in
  let err_path = Filename.temp_file "guard-f2-pluc" ".stderr" in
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

let policy_all =
  let add cli name =
    match CP.add_unchecked cli name with
    | Error msg -> assert_failure msg
    | Ok cli -> cli
  in
  CP.merge
    ~cli:
      (List.fold_left add CP.empty_cli
         [ "ledger-context"; "fault-guards"; "purpose" ])
    ~source:[]

let check_case label path src policy arg =
  let uplc = compile_uplc label path src policy in
  let uplc_path = Filename.temp_file "guard-f2-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

let contexts =
  [ ("valid", arg_valid); ("deadline-bytes", arg_deadline_bytes);
    ("datum-integer", arg_datum_integer); ("maybe-integer", arg_maybe_integer) ]

let test_f2_two_clause _ =
  let path = Filename.temp_file "guard-f2-src" ".clog" in
  write_file path src_two_clause;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      let policies =
        [ ("checked", CP.all_on);
          ("ledger", policy_off "ledger-context");
          ("fault", policy_off "fault-guards");
          ("purpose", policy_off "purpose"); ("all", policy_all) ]
      in
      List.iter
        (fun (profile, policy) ->
          List.iter
            (fun (name, arg) ->
              let label = "f2/" ^ profile ^ "/" ^ name in
              assert_verdict label Accept
                (check_case label path src_two_clause policy arg))
            contexts)
        policies)

let suite =
  "guard flags evaluator" >::: [ "f2 two clause" >:: test_f2_two_clause ]

let () = run_test_tt_main suite
