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


(* F2 (round 2): the continuation of a recoverable helper alternative.
   pick/3 tries B first; valid(X) must fail recoverably on a wrong-kind
   B so A is still tried. Before the fix, fault-guards off dropped the
   kind guard before the integer unwrap inside that continuation and the
   script died in the evaluator instead of falling through to A. Every
   verdict here is pluc on compiled UPLC bytes, at -O 0 to -O 3, with
   each check class off alone and all three off. Sources are the
   reviewer's nested probe, byte for byte. *)

module OL = Cabol_common.Optimization_level

let src_candidate_data =
  "\n"
  ^ ":- constructor(datum, 0, vesting_datum(payment_key_hash, integer)).\n"
  ^ ":- constructor(datum, 1, pair(datum, datum)).\n"
  ^ ""

let src_nested_probe =
  ":- module(nested_probe, [claim/1]).\n"
  ^ ":- use_module(cardano_plutus_v3).\n"
  ^ ":- use_module(candidate_data).\n"
  ^ ":- plutus(v3).\n"
  ^ ":- export_validator(claim/1).\n"
  ^ ":- predicate(pick/3).\n"
  ^ ":- argument(pick/3, 1, datum, in).\n"
  ^ ":- argument(pick/3, 2, datum, in).\n"
  ^ ":- argument(pick/3, 3, datum, out).\n"
  ^ ":- determinism(pick/3, nondet).\n"
  ^ ":- predicate(valid/1).\n"
  ^ ":- argument(valid/1, 1, datum, in).\n"
  ^ ":- determinism(valid/1, semidet).\n"
  ^ "pick(A, _B, A).\n"
  ^ "pick(_A, B, B).\n"
  ^ "valid(vesting_datum(_Beneficiary, Deadline)) :- Deadline >= 0.\n"
  ^ "claim(script_context(_TxInfo, _Redeemer, spending_script(_Ref, just(pair(A, B))))) :-\n"
  ^ "    pick(A, B, X), valid(X).\n"
  ^ ""

let arg_nested_bad_scalar =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 1 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000], Constr 0 [B #62626262626262626262626262626262626262626262626262626262, B #626164]]]]]))"

let arg_nested_bad_datum =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 1 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000], I 9]]]]))"

let arg_nested_both_valid =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 1 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000], Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]]))"

let arg_nested_both_bad =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 1 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, B #626164], Constr 0 [B #62626262626262626262626262626262626262626262626262626262, B #626164]]]]]))"

let levels_f2_nested =
  [ ("O0", OL.O0); ("O1", OL.O1); ("O2", OL.O2); ("O3", OL.O3) ]

let compile_uplc_opt label path src policy level =
  let compiled =
    Lower.with_policy policy (fun () ->
        Lower.compile_with ~requested_optimization:level ~filename:path src)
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

let check_case_opt label uplc_path arg = classify label (run_pluc uplc_path arg)

let assert_accept label actual =
  match actual with
  | Accept -> ()
  | Reject kind ->
      assert_failure (label ^ ": rejected/" ^ kind ^ ", expected accept")

let assert_reject label actual =
  match actual with
  | Accept -> assert_failure (label ^ ": accepted, expected reject")
  | Reject _ -> ()

let test_f2_nested_continuation _ =
  let marker = Filename.temp_file "guard-f2-nested" ".dir" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  let dir = marker in
  let probe_path = Filename.concat dir "probe.clog" in
  write_file probe_path src_nested_probe;
  write_file (Filename.concat dir "candidate_data.clog") src_candidate_data;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove probe_path with Sys_error _ -> ());
      (try Sys.remove (Filename.concat dir "candidate_data.clog") with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let policies =
        [ ("checked", CP.all_on);
          ("ledger", policy_off "ledger-context");
          ("fault", policy_off "fault-guards");
          ("purpose", policy_off "purpose"); ("all", policy_all) ]
      in
      List.iter
        (fun (level_name, level) ->
          List.iter
            (fun (profile, policy) ->
              let label = "f2-nested/" ^ level_name ^ "/" ^ profile in
              let uplc = compile_uplc_opt label probe_path src_nested_probe policy level in
              let uplc_path = Filename.temp_file "guard-f2n-uplc" ".uplc" in
              write_file uplc_path uplc;
              Fun.protect
                ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
                (fun () ->
                  assert_accept (label ^ "/bad-scalar")
                    (check_case_opt label uplc_path arg_nested_bad_scalar);
                  assert_accept (label ^ "/bad-datum-kind")
                    (check_case_opt label uplc_path arg_nested_bad_datum);
                  assert_accept (label ^ "/both-valid")
                    (check_case_opt label uplc_path arg_nested_both_valid);
                  assert_reject (label ^ "/both-bad")
                    (check_case_opt label uplc_path arg_nested_both_bad)))
            policies)
        levels_f2_nested)

(* M1: reviewer entry-data-first probe, byte for byte. *)
let src_data_first =
  ":- module(family_vesting_claim, [claim/1]).
"
  ^ ":- use_module(cardano_plutus_v3).
"
  ^ ":- use_module(vesting_datum_v1).
"
  ^ "
"
  ^ ":- plutus(v3).
"
  ^ ":- export_validator(claim/1).
"
  ^ ":- traversal_bound(tx_signer/2, signatories_of(1)).
"
  ^ "
"
  ^ "% The head exposes the complete outer V3 path used by this validator.
"
  ^ "
"
  ^ "claim(
"
  ^ "    script_context(
"
  ^ "        TxInfo,
"
  ^ "        _Redeemer,
"
  ^ "        spending_script(_TxOutRef,
"
  ^ "                        just(vesting_datum(Beneficiary, Deadline)))
"
  ^ "    )
"
  ^ ") :-
"
  ^ "    tx_signer(TxInfo, Beneficiary),
"
  ^ "    tx_validity_start(TxInfo, From),
"
  ^ "    From >= Deadline.
"
  ^ "claim(script_context(TxInfo, _Redeemer, _ScriptInfo)) :- tx_validity_start(TxInfo, From), From >= 1500.
"

let arg_all_miss =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], "
  ^ "List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], "
  ^ "Constr 0 [Constr 2 [], Constr 1 []]], List [B "
  ^ "#62626262626262626262626262626262626262626262626262626262], Map [], Map "
  ^ "[], B #7474747474747474747474747474747474747474747474747474747474747474, "
  ^ "Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B "
  ^ "#6330317478, I 0], Constr 0 [I 9]]]))"

let contexts_data_first =
  [ ("valid", arg_valid); ("deadline-bytes", arg_deadline_bytes);
    ("datum-integer", arg_datum_integer); ("maybe-integer", arg_maybe_integer) ]

let test_entry_data_first _ =
  let path = Filename.temp_file "guard-m1-src" ".clog" in
  write_file path src_data_first;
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
        (fun (level_name, level) ->
          List.iter
            (fun (profile, policy) ->
              let label = "m1-data-first/" ^ level_name ^ "/" ^ profile in
              let uplc =
                compile_uplc_opt label path src_data_first policy level
              in
              let uplc_path = Filename.temp_file "guard-m1-uplc" ".uplc" in
              write_file uplc_path uplc;
              Fun.protect
                ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
                (fun () ->
                  List.iter
                    (fun (name, arg) ->
                      assert_accept (label ^ "/" ^ name)
                        (check_case_opt label uplc_path arg))
                    contexts_data_first;
                  (match check_case_opt label uplc_path arg_all_miss with
                  | Accept ->
                      assert_failure (label ^ "/all-miss: accepted, expected reject/check")
                  | Reject "check" -> ()
                  | Reject kind ->
                      assert_failure
                        (label ^ "/all-miss: reject/" ^ kind ^ ", expected reject/check"))))
            policies)
        levels_f2_nested)

let suite =
  "guard flags evaluator"
  >::: [ "f2 two clause" >:: test_f2_two_clause;
         "f2 nested continuation" >:: test_f2_nested_continuation;
         "m1 entry data first" >:: test_entry_data_first ]

let () = run_test_tt_main suite
