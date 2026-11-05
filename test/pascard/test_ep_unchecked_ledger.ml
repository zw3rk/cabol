(* PasCard unchecked ledger-context regressions (cost review round 1, F1).

   With [--unchecked=ledger-context] no TxInfo walk may run before the
   policy: the checked lowering reuses length-proven tails, but the
   unchecked path has no length proof, so every projection must stay in
   its selected leg. Every verdict here is pluc executing compiled UPLC
   bytes. Sources mirror the reviewer's probes: early-reject inserts a
   datum-only [require] before the frozen policy; branch-accept puts
   ACCEPT in the selected arm of a runtime IF with SignedBy only in the
   other arm. Arguments are scripts/cost/contexts.py vesting_claim with
   an empty TxInfo (Constr 0 []) for the short cases and vesting_context
   with empty signatories for the frozen source. *)

open OUnit2

module CP = Cabol_common.Check_policy

let fixture =
  let root =
    match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
    | Some root -> root
    | None -> Sys.getcwd ()
  in
  Filename.concat root "test/family/locked_fc01/family_vesting_claim.pascard"

let read path = In_channel.with_open_text path In_channel.input_all

(* Short context: empty TxInfo, vesting datum, spending script-info. *)
let short_arg =
  "(con data (Constr 0 [Constr 0 [], I 0, Constr 1 [Constr 0 [B #6330317478, \
   I 0], Constr 0 [Constr 0 \
   [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

(* Vesting context with empty signatories (reviewer's
   unchecked-empty-signatories.arg). *)
let empty_signatories_arg =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], \
   List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], \
   Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], \
   B #7474747474747474747474747474747474747474747474747474747474747474, \
   Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 \
   [B #6330317478, I 0], Constr 0 [Constr 0 \
   [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let find_from hay needle =
  let n = String.length needle in
  let rec go i =
    if i + n > String.length hay then None
    else if String.sub hay i n = needle then Some i
    else go (i + 1)
  in
  if n = 0 then Some 0 else go 0

let replace_first ~hay ~needle ~replacement =
  match find_from hay needle with
  | None -> assert_failure ("pattern not found: " ^ needle)
  | Some i ->
      String.sub hay 0 i ^ replacement
      ^ String.sub hay (i + String.length needle)
          (String.length hay - i - String.length needle)

let early_reject_src frozen =
  replace_first ~hay:frozen ~needle:"  require(SignedBy"
    ~replacement:"  require(ClaimDatum.deadline < 0);\n  require(SignedBy"

let branch_accept_src frozen =
  match find_from frozen "  require(SignedBy" with
  | None -> assert_failure "pattern not found:   require(SignedBy"
  | Some start ->
      String.sub frozen 0 start
      ^ "  if ClaimDatum.deadline >= 0 then\n    accept\n  else\n    require(SignedBy(ctx.TxInfo, \
         ClaimDatum.beneficiary));\n  accept\nend.\n"

let contains hay needle =
  match find_from hay needle with None -> false | Some _ -> true

let count_occurrences hay needle =
  let n = String.length needle in
  let rec go i acc =
    if i + n > String.length hay then acc
    else if String.sub hay i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let diag_text diags =
  String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string diags)

let compile_uplc label src policy =
  let outcome = Cabol_pascard.Pascard.compile_source ~check_policy:policy src in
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

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let run_pluc uplc_path arg =
  assert_bool "pluc is required for unchecked ledger-context regressions"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-unchecked-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-unchecked-pluc" ".stderr" in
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

let policy_ledger_off =
  match CP.add_unchecked CP.empty_cli "ledger-context" with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let check_case_raw label src arg =
  let uplc = compile_uplc label src policy_ledger_off in
  let uplc_path = Filename.temp_file "ep-unchecked-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> (uplc, run_pluc uplc_path arg))

let check_case label src arg =
  let _, result = check_case_raw label src arg in
  classify label result

let parse_costs label stdout =
  let skip_spaces s i =
    let j = ref i in
    while !j < String.length s && (s.[!j] = ' ' || s.[!j] = '\t') do
      incr j
    done;
    !j
  in
  let read_digits s i =
    let i = skip_spaces s i in
    let j = ref i in
    while !j < String.length s && s.[!j] >= '0' && s.[!j] <= '9' do
      incr j
    done;
    if !j = i then assert_failure (label ^ ": no digits in costs line")
    else int_of_string (String.sub s i (!j - i))
  in
  let find_field field =
    match find_from stdout field with
    | None -> assert_failure (label ^ ": costs line missing " ^ field)
    | Some i -> read_digits stdout (i + String.length field)
  in
  (find_field "cpu:", find_field "mem:")

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject k -> "reject/" ^ k in
  assert_equal ~msg:label ~printer:show expected actual

let test_early_reject_stays_check _ =
  let src = early_reject_src (read fixture) in
  assert_verdict "early-reject/short-txinfo" (Reject "check")
    (check_case "early-reject/short-txinfo" src short_arg)

let test_branch_accept_stays_accept _ =
  (* Accepting unchecked path: pluc prints costs, so the verdict plus
     exact costs prove no eager pre-policy walk ran. Baseline costs for
     this probe are cpu 8882541 / mem 31375; the fixed lowering costs
     less (8768878 / 31143) because the retained exact-length-proof
     datum reuse also removes re-walks here. PV11 case+dropList,
     2026-10-19: 8768878 / 31143 -> 7024290 / 25931 (O3
     ifThenElse->case plus tailList-chain->dropList; verdict Accept
     unchanged).
     PV11b pair-case, 2026-10-19: 7024290 / 25931 -> 6078637 / 26007 (O3
     fstPair/sndPair on known pairs become one-branch cases; verdict
     Accept unchanged).
     PV11b-r2 destructuring, 2026-10-20: 6078637 / 26007 -> 5170041 /
     23183 (binder cases plus unblocked list cases; verdict Accept
     unchanged).
     O3 bool-case delay elision, 2026-10-25: 5170041 / 23183 ->
     4786041 / 21183 (force over Bool case with all-delay branches
     elided: -12 force+delay steps; verdict Accept unchanged).
     O3 choosedata kind-test, 2026-10-25: 4786041 / 21183 ->
     4293042 / 18680 (kind tests become real 6-argument chooseData;
     verdict Accept unchanged).
     O3 beta2 single-shot cleanup, 2026-10-26: 4293042 / 18680 ->
     3861042 / 15980 (beta2 inlines post-pv11 redexes; verdict Accept
     unchanged; CABOL_DEBUG_UPLC_DISABLE=beta2 reproduces the old
     costs).
     O3 factor alpha-equivalence, 2026-10-26/27: 3861042 / 15980 ->
     4005042 / 16880 (the branch walk shares one recursive helper
     across legs; witness bytes 309 -> 304 so the fee falls ~1.1%
     while cpu/mem rise; verdict Accept unchanged;
     CABOL_DEBUG_UPLC_DISABLE=factorfree reproduces the old
     costs).
     D2 reject-kind rule, 2026-11-05: 4005042 / 16880 -> 2809917 /
     11084 (at O3 the eligible kind probes drop even on the
     --unchecked=ledger-context path, so the branch walk is shorter;
     verdict Accept unchanged; replication: pascard CLI compile with
     --unchecked=ledger-context plus fixed pluc gives the same pair). *)
  let src = branch_accept_src (read fixture) in
  let _, (code, stdout, stderr) =
    check_case_raw "branch-accept/short-txinfo" src short_arg
  in
  assert_verdict "branch-accept/short-txinfo" Accept
    (classify "branch-accept/short-txinfo" (code, stdout, stderr));
  let cpu, mem = parse_costs "branch-accept/short-txinfo" stdout in
  assert_equal ~msg:"branch-accept/short-txinfo cpu" ~printer:string_of_int
    2809917 cpu;
  assert_equal ~msg:"branch-accept/short-txinfo mem" ~printer:string_of_int
    11084 mem

let test_empty_signers_reject_check _ =
  let src = read fixture in
  assert_verdict "empty-signers" (Reject "check")
    (check_case "empty-signers" src empty_signatories_arg)

let test_empty_signers_no_extra_tails _ =
  (* The frozen source under --unchecked=ledger-context holds 25 static
     tailList occurrences. The pre-fix baseline compiler held 27; the
     delta is exactly two datum re-walks now served by
     exact-length-proof-backed holders (binder-normalized diff keeps
     only those two hunks), which is the reuse the review keeps. The
     TxInfo per-leg walks are fully restored: the executed trace holds
     14 tailList calls, equal to the baseline trace (the eager-walk
     experiment executed 21). PV11 dropList, 2026-10-19: 25 -> 12
     static occurrences (tailList chains of 3+ collapse into one
     dropList plus the failure-preserving final tailList; the verdict
     and failure behavior are unchanged per measure+guard equality).
     PV11b-r2 list cases, 2026-10-20: 12 -> 9 static occurrences
     (three tailList reads in nonempty branches become cons-binder
     variables; verdicts unchanged per campaign equality). *)
  let uplc =
    compile_uplc "empty-signers/tails" (read fixture) policy_ledger_off
  in
  assert_equal ~msg:"unchecked empty-signer tailList occurrences"
    ~printer:string_of_int 9 (count_occurrences uplc "tailList")

let suite =
  "ep unchecked ledger context"
  >::: [ "early reject stays check" >:: test_early_reject_stays_check;
         "branch accept stays accept" >:: test_branch_accept_stays_accept;
         "empty signers reject check" >:: test_empty_signers_reject_check;
         "empty signers no extra tails" >:: test_empty_signers_no_extra_tails;
       ]

let () = run_test_tt_main suite
