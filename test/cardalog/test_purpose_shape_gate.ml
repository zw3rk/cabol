(* Lane 48 cells: purpose-gate shape checks for the six Plutus V3 purposes.

   Every verdict here is the fixed `pluc` executing UPLC produced by the
   production CardaLog typed route ([Family_ports.try_compile_with]) with
   an explicit check policy ([Family_ports.with_policy], the same channel
   the CLI resolves). The contexts are the exact vectors probed against
   the frozen main exes in the lane-48 five-language comparison
   (probe5/cmp5a.py): one shared well-formed ScriptContext shape per
   purpose, varying only field 2 (the ScriptInfo).

   Checked profile (all classes on): every malformed ScriptInfo is
   rejected with the script error term (G1), including zero-field ones
   (G2: no evaluator fault). With [--unchecked=ledger-context] the shape
   checks drop exactly as in the other languages: the purpose tag still
   rejects, everything else accepts (CABOL/PasCard-locked/AdaBasic and
   Karda all accept wrong-arity under ledger off; faults and acceptances
   are both lawful there). With [--unchecked=purpose] the route refuses
   (CLOG-E2840): the purpose tag is never optional here.

   The G3 cell shells the production executable (like
   test_tooling_cli.ml): an entryless locked module compiles rc 0 to the
   always-reject stub with exactly one warning naming the entry rule,
   recorded under [fail_closed] in the uplc.map and the blueprint. *)

open OUnit2

module CP = Cabol_common.Check_policy
module FP = Cabol_cardalog.Family_ports

let contains hay needle =
  let n = String.length needle in
  let rec go i =
    i + n <= String.length hay
    && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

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
  assert_bool "pluc is required for purpose-gate value tests"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "psg-pluc" ".stdout" in
  let err_path = Filename.temp_file "psg-pluc" ".stderr" in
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
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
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

type verdict = Accept | Reject_check | Reject_evaluator

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  (* NOTE: pluc reports the script error term as
     "Evaluation error: Encountered error term", so the error-term text
     must be tested before the bare evaluator-fault text. *)
  if code = 0 && contains stdout "(con unit ())" then Accept
  else if contains blob "Encountered error term" && not (contains blob "Type mismatch:") then
    Reject_check
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:" then
    Reject_evaluator
  else assert_failure (Printf.sprintf "%s: pluc: %s" label blob)

let show = function
  | Accept -> "accept"
  | Reject_check -> "reject/check"
  | Reject_evaluator -> "reject/evaluator"

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error msg -> assert_failure msg
  | Ok cli -> CP.merge ~cli ~source:[]

let src_of_purpose purpose =
  Printf.sprintf "pred go() is semidet.\npurpose(%s).\ngo.\n" purpose

let compile_typed label src policy =
  let path = Filename.temp_file "psg-src" ".clog" in
  write_file path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      FP.with_policy policy (fun () ->
          match FP.try_compile_with ~filename:path src with
          | None -> assert_failure (label ^ ": no route claimed the program")
          | Some outcome -> outcome))

let uplc_of_outcome label outcome =
  let open Cabol_backend in
  (match outcome.Compile.artifacts with
  | None ->
      assert_failure
        (label ^ ": no artifacts: "
        ^ String.concat "\n" (List.map Diagnostic.to_string outcome.Compile.diagnostics))
  | Some _ when Diagnostic.has_error outcome.Compile.diagnostics ->
      assert_failure
        (label ^ ": errors: "
        ^ String.concat "\n" (List.map Diagnostic.to_string outcome.Compile.diagnostics))
  | Some arts -> arts.Backend_artifacts.uplc_text)

let check_case label src policy arg =
  let uplc = uplc_of_outcome label (compile_typed label src policy) in
  let uplc_path = Filename.temp_file "psg-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  assert_equal ~msg:label ~printer:show expected actual

let purposes = [ "spending"; "minting"; "rewarding"; "certifying"; "voting"; "proposing" ]

(* Generated by probe5/cmp5a.py — the exact vectors probed against

   the frozen main exes in the lane-48 comparison. *)

let arg_spending_own_ok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_spending_other_purpose =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 0 [B #50505050505050505050505050505050505050505050505050505050]]))"

let arg_spending_ill_typed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [I 5, Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_spending_zero_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 []]))"

let arg_spending_wrong_arity =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]], I 7]]))"

let arg_spending_unknown_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 2000], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #62626262626262626262626262626262626262626262626262626262], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], I 0, Constr 6 []]))"

let arg_minting_own_ok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 0 [B #50505050505050505050505050505050505050505050505050505050]]))"

let arg_minting_other_purpose =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_minting_ill_typed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 0 [I 5]]))"

let arg_minting_zero_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 0 []]))"

let arg_minting_wrong_arity =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 0 [B #50505050505050505050505050505050505050505050505050505050, I 7]]))"

let arg_minting_unknown_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 6 []]))"

let arg_rewarding_own_ok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #72727272727272727272727272727272727272727272727272727272], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]], Constr 2 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]]]))"

let arg_rewarding_other_purpose =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #72727272727272727272727272727272727272727272727272727272], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_rewarding_ill_typed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #72727272727272727272727272727272727272727272727272727272], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]], Constr 2 [I 5]]))"

let arg_rewarding_zero_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #72727272727272727272727272727272727272727272727272727272], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]], Constr 2 []]))"

let arg_rewarding_wrong_arity =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #72727272727272727272727272727272727272727272727272727272], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]], Constr 2 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272], I 7]]))"

let arg_rewarding_unknown_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [B #72727272727272727272727272727272727272727272727272727272], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #72727272727272727272727272727272727272727272727272727272]], Constr 6 []]))"

let arg_certifying_own_ok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 3 [I 0, Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343], Constr 1 []]]]))"

let arg_certifying_other_purpose =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_certifying_ill_typed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 3 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa, Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343], Constr 1 []]]]))"

let arg_certifying_zero_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 3 []]))"

let arg_certifying_wrong_arity =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 3 [I 0, Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343], Constr 1 []], I 7]]))"

let arg_certifying_unknown_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 6 []]))"

let arg_voting_own_ok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 4 [Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]]]]))"

let arg_voting_other_purpose =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_voting_ill_typed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 4 [I 5]]))"

let arg_voting_zero_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 4 []]))"

let arg_voting_wrong_arity =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 4 [Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], I 7]]))"

let arg_voting_unknown_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 6 []]))"

let arg_proposing_own_ok =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 5 [I 0, Constr 0 [I 0, Constr 0 [B #67676767676767676767676767676767676767676767676767676767], Constr 6 []]]]))"

let arg_proposing_other_purpose =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 1 [Constr 0 [B #6330317478, I 0], Constr 0 [Constr 0 [B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]))"

let arg_proposing_ill_typed =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 5 [B #aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa, Constr 0 [I 0, Constr 0 [B #67676767676767676767676767676767676767676767676767676767], Constr 6 []]]]))"

let arg_proposing_zero_fields =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 5 []]))"

let arg_proposing_wrong_arity =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 5 [I 0, Constr 0 [I 0, Constr 0 [B #67676767676767676767676767676767676767676767676767676767], Constr 6 []], I 7]]))"

let arg_proposing_unknown_tag =
  "(con data (Constr 0 [Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [I 0, Constr 0 [B #43434343434343434343434343434343434343434343434343434343]], Constr 6 []]))"

let arg_minting_txinfo_non_constr =
  "(con data (Constr 0 [I 0, Constr 0 [B #546f6b656e4f6e65, I 1], Constr 0 [B #50505050505050505050505050505050505050505050505050505050]]))"

let arg_minting_txinfo_wrong_tag =
  "(con data (Constr 0 [Constr 1 [List [], List [], List [], I 0, Map [(B #50505050505050505050505050505050505050505050505050505050, Map [(B #546f6b656e4f6e65, I 1)])], List [], Map [], Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 [], Constr 1 []]], List [], Map [], Map [], B #7474747474747474747474747474747474747474747474747474747474747474, Map [], List [], Constr 1 [], Constr 1 []], Constr 0 [B #546f6b656e4f6e65, I 1], Constr 0 [B #50505050505050505050505050505050505050505050505050505050]]))"

let arg_of purpose vector =
  match (purpose, vector) with
  | "spending", "own-ok" -> arg_spending_own_ok
  | "spending", "other-purpose" -> arg_spending_other_purpose
  | "spending", "ill-typed" -> arg_spending_ill_typed
  | "spending", "zero-fields" -> arg_spending_zero_fields
  | "spending", "wrong-arity" -> arg_spending_wrong_arity
  | "spending", "unknown-tag" -> arg_spending_unknown_tag
  | "minting", "own-ok" -> arg_minting_own_ok
  | "minting", "other-purpose" -> arg_minting_other_purpose
  | "minting", "ill-typed" -> arg_minting_ill_typed
  | "minting", "zero-fields" -> arg_minting_zero_fields
  | "minting", "wrong-arity" -> arg_minting_wrong_arity
  | "minting", "unknown-tag" -> arg_minting_unknown_tag
  | "rewarding", "own-ok" -> arg_rewarding_own_ok
  | "rewarding", "other-purpose" -> arg_rewarding_other_purpose
  | "rewarding", "ill-typed" -> arg_rewarding_ill_typed
  | "rewarding", "zero-fields" -> arg_rewarding_zero_fields
  | "rewarding", "wrong-arity" -> arg_rewarding_wrong_arity
  | "rewarding", "unknown-tag" -> arg_rewarding_unknown_tag
  | "certifying", "own-ok" -> arg_certifying_own_ok
  | "certifying", "other-purpose" -> arg_certifying_other_purpose
  | "certifying", "ill-typed" -> arg_certifying_ill_typed
  | "certifying", "zero-fields" -> arg_certifying_zero_fields
  | "certifying", "wrong-arity" -> arg_certifying_wrong_arity
  | "certifying", "unknown-tag" -> arg_certifying_unknown_tag
  | "voting", "own-ok" -> arg_voting_own_ok
  | "voting", "other-purpose" -> arg_voting_other_purpose
  | "voting", "ill-typed" -> arg_voting_ill_typed
  | "voting", "zero-fields" -> arg_voting_zero_fields
  | "voting", "wrong-arity" -> arg_voting_wrong_arity
  | "voting", "unknown-tag" -> arg_voting_unknown_tag
  | "proposing", "own-ok" -> arg_proposing_own_ok
  | "proposing", "other-purpose" -> arg_proposing_other_purpose
  | "proposing", "ill-typed" -> arg_proposing_ill_typed
  | "proposing", "zero-fields" -> arg_proposing_zero_fields
  | "proposing", "wrong-arity" -> arg_proposing_wrong_arity
  | "proposing", "unknown-tag" -> arg_proposing_unknown_tag
  | _ -> assert_failure ("unknown vector " ^ purpose ^ "/" ^ vector)

(* Lane 48 G1/G2: checked profile. Every malformed ScriptInfo is the
   script error term — never an evaluator fault, never an accept. *)
let test_checked _ =
  List.iter
    (fun purpose ->
      let src = src_of_purpose purpose in
      let check vector expected =
        assert_verdict
          ("checked/" ^ purpose ^ "/" ^ vector)
          expected
          (check_case ("checked/" ^ purpose ^ "/" ^ vector) src CP.all_on
             (arg_of purpose vector))
      in
      check "own-ok" Accept;
      check "other-purpose" Reject_check;
      check "ill-typed" Reject_check;
      check "zero-fields" Reject_check;
      check "wrong-arity" Reject_check;
      check "unknown-tag" Reject_check)
    purposes

(* Lane 48 G1: with ledger-context off the shape checks drop exactly as
   in the other languages — the purpose tag still rejects; kind and
   arity violations accept (faults would be lawful too, but this route
   projects nothing the body does not read, so they accept). *)
let test_ledger_off _ =
  let policy = policy_off "ledger-context" in
  List.iter
    (fun purpose ->
      let src = src_of_purpose purpose in
      let check vector expected =
        assert_verdict
          ("ledger-off/" ^ purpose ^ "/" ^ vector)
          expected
          (check_case ("ledger-off/" ^ purpose ^ "/" ^ vector) src policy
             (arg_of purpose vector))
      in
      check "own-ok" Accept;
      check "other-purpose" Reject_check;
      check "ill-typed" Accept;
      check "zero-fields" Accept;
      check "wrong-arity" Accept;
      check "unknown-tag" Reject_check)
    purposes

(* Lane 48 B1: the TxInfo envelope (tag 0, exactly 16 Conway fields)
   is checked under the default profile and dropped with
   [--unchecked=ledger-context], like the ScriptInfo shapes. *)
let test_txinfo_envelope _ =
  let src = src_of_purpose "minting" in
  let check policy vector arg expected =
    assert_verdict ("txinfo/" ^ vector) expected (check_case ("txinfo/" ^ vector) src policy arg)
  in
  check CP.all_on "non-constr" arg_minting_txinfo_non_constr Reject_check;
  check CP.all_on "wrong-tag" arg_minting_txinfo_wrong_tag Reject_check;
  let off = policy_off "ledger-context" in
  check off "non-constr" arg_minting_txinfo_non_constr Accept;
  check off "wrong-tag" arg_minting_txinfo_wrong_tag Accept

(* Lane 78r2 B2 (replaces lane-48 N1): fault-guards off drops the
   structural guards a faulting builtin follows — the [with_pair] kind
   test before [PUnConstrData] and the per-step null tests before
   [PHeadList]/[PTailList] — so a malformed shape faults instead of
   failing a named check. Verdicts are unchanged: valid contexts still
   accept, malformed ones still reject, never accept. Tag equalities,
   the end surplus test and the payload [expect_kind] probes stay
   (no faulting builtin follows them), so those rows still reject
   with the error term. Per-payload kinds below: where the first
   broken read is a guarded builtin the row faults ([Evaluator]);
   where it is a payload kind probe or a tag/surplus check the row
   stays [Check]. *)
let test_fault_off _ =
  let policy = policy_off "fault-guards" in
  let expected purpose vector =
    match vector with
    | "own-ok" -> Accept
    | "other-purpose" | "wrong-arity" | "unknown-tag" -> Reject_check
    | "zero-fields" -> Reject_evaluator
    | "ill-typed" -> (
        match purpose with
        | "spending" | "rewarding" | "voting" -> Reject_evaluator
        | "minting" | "certifying" | "proposing" -> Reject_check
        | _ -> assert_failure ("unknown purpose " ^ purpose))
    | _ -> assert_failure ("unknown vector " ^ vector)
  in
  List.iter
    (fun purpose ->
      let src = src_of_purpose purpose in
      let check vector =
        assert_verdict
          ("fault-off/" ^ purpose ^ "/" ^ vector)
          (expected purpose vector)
          (check_case ("fault-off/" ^ purpose ^ "/" ^ vector) src policy
             (arg_of purpose vector))
      in
      List.iter check
        [ "own-ok"; "other-purpose"; "ill-typed"; "zero-fields"; "wrong-arity"; "unknown-tag" ])
    purposes

(* Lane 48 N2: the in-source [:- unchecked(<class>).] form means what
   [--unchecked] means (ruling 20) — including on a direct call where
   no policy was offered, where the route merges the scan itself. *)
let compile_direct label src =
  let path = Filename.temp_file "psg-src" ".clog" in
  write_file path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      match FP.try_compile_with ~filename:path src with
      | None -> assert_failure (label ^ ": no route claimed the program")
      | Some outcome -> outcome)

let test_insource_ledger_off _ =
  let src =
    ":- unchecked(ledger_context).\n\
     pred go() is semidet.\npurpose(minting).\ngo.\n"
  in
  let uplc = uplc_of_outcome "insource-ledger-off" (compile_direct "insource-ledger-off" src) in
  let uplc_path = Filename.temp_file "psg-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      assert_verdict "insource-ledger-off/ill-typed" Accept
        (classify "insource-ledger-off/ill-typed" (run_pluc uplc_path arg_minting_ill_typed));
      assert_verdict "insource-ledger-off/other-purpose" Reject_check
        (classify "insource-ledger-off/other-purpose"
           (run_pluc uplc_path arg_minting_other_purpose)))

let test_insource_purpose_off_refused _ =
  let src =
    ":- unchecked(purpose).\n\
     pred go() is semidet.\npurpose(minting).\ngo.\n"
  in
  let outcome = compile_direct "insource-purpose-off" src in
  let open Cabol_backend in
  (match outcome.Compile.artifacts with
  | Some _ -> assert_failure "insource-purpose-off: unexpectedly compiled"
  | None -> ());
  assert_bool "insource-purpose-off: expected a compile error"
    (Diagnostic.has_error outcome.Compile.diagnostics);
  let codes =
    List.map (fun (d : Diagnostic.t) -> d.Diagnostic.code) outcome.Compile.diagnostics
  in
  assert_bool
    ("insource-purpose-off: expected CLOG-E2840, got " ^ String.concat "," codes)
    (List.mem "CLOG-E2840" codes)

(* The purpose tag is never optional on this route. *)
let test_purpose_off_refused _ =
  let policy = policy_off "purpose" in
  let outcome = compile_typed "purpose-off" (src_of_purpose "minting") policy in
  let open Cabol_backend in
  (match outcome.Compile.artifacts with
  | Some _ -> assert_failure "purpose-off: unexpectedly compiled"
  | None -> ());
  assert_bool "purpose-off: expected a compile error"
    (Diagnostic.has_error outcome.Compile.diagnostics);
  let codes =
    List.map (fun (d : Diagnostic.t) -> d.Diagnostic.code) outcome.Compile.diagnostics
  in
  assert_bool
    ("purpose-off: expected CLOG-E2840, got " ^ String.concat "," codes)
    (List.mem "CLOG-E2840" codes)

(* Lane 48 G3: an entryless locked module is the fail-closed stub. *)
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

let src_empty_module =
  ":- module(psg_empty_probe, [go/1]).\n\
   :- use_module(cardano_plutus_v3).\n\
   :- plutus(v3).\n\
   :- export_validator(go/1).\n"

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let test_fail_closed_stub _ =
  assert_bool "cardalog_main.exe not built" (Sys.file_exists cardalog_exe);
  let dir = Filename.temp_file "psg-stub" "" in
  Unix.unlink dir;
  Unix.mkdir dir 0o700;
  let src = Filename.concat dir "empty.clog" in
  let uplc = Filename.concat dir "empty.uplc" in
  let blueprint = Filename.concat dir "empty.blueprint" in
  write_file src src_empty_module;
  let argv =
    [| cardalog_exe; "compile"; src; "-o"; uplc; "--source-map"; "--blueprint"; blueprint |]
  in
  let stdout_c, stdin_c, stderr_c =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_c;
  let stdout = read_all stdout_c in
  let stderr = read_all stderr_c in
  let status =
    match Unix.close_process_full (stdout_c, stdin_c, stderr_c) with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
  in
  assert_equal ~msg:"stub compiles rc 0" 0 status;
  assert_bool
    ("stub warns naming the rule: " ^ stderr)
    (contains stderr "go/1" && contains stderr "rejects every transaction");
  let uplc_text = read_file uplc in
  assert_bool
    ("stub is the always-reject program: " ^ uplc_text)
    (contains uplc_text "(error)");
  let map_text = read_file (uplc ^ ".map") in
  assert_bool
    ("uplc.map records fail_closed: " ^ map_text)
    (contains map_text "\"fail_closed\"");
  let blueprint_text = read_file blueprint in
  assert_bool
    ("blueprint records fail_closed: " ^ blueprint_text)
    (contains blueprint_text "\"fail_closed\"");
  ignore stdout

let suite =
  "purpose-shape-gate"
  >::: [
         "checked" >::: [ "matrix" >:: test_checked ];
         "ledger-off" >::: [ "matrix" >:: test_ledger_off ];
         "txinfo-envelope" >::: [ "matrix" >:: test_txinfo_envelope ];
         "fault-off" >::: [ "matrix" >:: test_fault_off ];
         "insource-directive"
         >::: [
                "ledger-off" >:: test_insource_ledger_off;
                "purpose-off-refused" >:: test_insource_purpose_off_refused;
              ];
         "purpose-off-refused" >::: [ "refused" >:: test_purpose_off_refused ];
         "fail-closed-stub" >::: [ "warning-and-record" >:: test_fail_closed_stub ];
       ]

let () = run_test_tt_main suite
