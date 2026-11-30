(* Lane 94 r26 item C — ADDENDUM 12(4) per-purpose evidence on AUTHENTIC
   Plutus V3 encodings.

   For every purpose CardaLog claims, one tracked program under
   [examples/cardalog/] tests a REAL condition of that purpose (not only
   the tag). Each row compiles through the RELEASE CLI ([cardalog
   compile], no debug env vars in the child environment) at default and
   -O1, and evaluates with the approved pinned pluc on REAL V3
   contexts (real TxCert, ScriptCredential, Voter + GovernanceActionId,
   ProposalProcedure — hand-built Data below, never a
   tag-only patched spending/minting fixture):

   - spending  [spending_paid_to]    outputs paying ben total >= 40
   - minting   [minting_one_shot]    own policy mints exactly one token
   - rewarding [rewarding_credential] ScriptInfo credential is enrolled
   - certifying[certifying_kind]     TxCert tag is 2 (delegation)
   - voting    [voting_role]         Voter tag is 1 (DRep)
   - proposing [proposing_deposit]   ProposalProcedure deposit >= 5
   - R1        [r1_always_accept]    accepts everything + CLOG-W3105

   Every conditional row: accept-ctx accepts, wrong-ctx rejects with
   pluc exit 6, at default and -O1. The always-accept and always-reject
   mutants of each row must FAIL the test (asserted below: the
   accept-mutant accepts the row's reject-ctx; the reject-mutant
   rejects the row's accept-ctx). The R1 row asserts the CLOG-W3105
   warning on stderr at both levels and accept on spending AND minting
   contexts; its accept-mutant (spending-gated) fails the minting cell
   and its reject-mutant fails the accept cells. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process

(* The only evaluator (common rules): pinned store path, not PATH. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let cardalog_exe = Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"
let repo_path relative = Filename.concat project_root relative

(* Release CLI: no debug env vars reach the compiler child
   (ADDENDUM 13(5): release builds ignore every compiler debug env var;
   the child environment is scrubbed so a test-profile binary cannot
   see them either). *)
let is_debug_env name =
  let prefix = "CABOL_DEBUG" in
  String.length name >= String.length prefix
  && String.sub name 0 (String.length prefix) = prefix

let clean_environment () =
  Array.of_list
    (List.filter
       (fun entry ->
         match String.index_opt entry '=' with
         | None -> true
         | Some pos -> not (is_debug_env (String.sub entry 0 pos)))
       (Array.to_list (Unix.environment ())))

type command_result = { stdout : string; stderr : string; status : int }

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try while true do Buffer.add_channel buffer channel 4096 done with End_of_file -> ());
  Buffer.contents buffer

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (clean_environment ())
  in
  close_out stdin_channel;
  let stdout = read_all stdout_channel in
  let stderr = read_all stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  { stdout; stderr; status }

let contains haystack needle =
  let n = String.length needle in
  n = 0
  ||
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  loop 0

let compile_example ~label source_rel extra_args =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let source = repo_path source_rel in
  let output = Filename.temp_file "clog_purpose_" ".uplc" in
  let result = run_cli ([ "compile"; source ] @ extra_args @ [ "-o"; output ]) in
  if result.status <> 0 then
    (try Sys.remove output with _ -> ());
  (match result.status with
  | 0 -> ()
  | code ->
      assert_failure
        (Printf.sprintf "%s compiled with exit %d: %s" label code result.stderr));
  let channel = open_in_bin output in
  let text =
    Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
        really_input_string channel (in_channel_length channel))
  in
  (result, text, output)

(* ---------- authentic V3 context builders ---------- *)

let z i = U.I (Z.of_int i)
let constr tag fields = U.Constr (Z.of_int tag, fields)
let nothing = constr 1 []
let bytes s = U.B (Bytes.of_string s)
let bytes28 c = Bytes.make 28 c

let cred_pubkey h = constr 0 [ U.B h ]
let cred_script h = constr 1 [ U.B h ]

(* Real V3 Address: Constr 0 [Credential, Maybe StakingCredential]. *)
let address_pubkey_no_stake h = constr 0 [ cred_pubkey h; nothing ]

(* Real V3 TxOut: Constr 0 [Address, Value-map, Datum, RefScript];
   lovelace is the ("", "") entry of the nested Value map. *)
let txout_lovelace addr lovelace =
  constr 0
    [ addr;
      U.Map [ (U.B Bytes.empty, U.Map [ (U.B Bytes.empty, z lovelace) ]) ];
      constr 0 [];
      nothing ]

(* Real V3 validity interval: lower finite 1000 closed, upper +inf. *)
let range_1000_inf =
  let bound ext clo = constr 0 [ ext; clo ] in
  constr 0 [ bound (constr 1 [ z 1000 ]) (constr 1 []); bound (constr 2 []) (constr 0 []) ]

let outref txid idx = constr 0 [ bytes txid; z idx ]

(* TxInfo = Constr 0 [16 V3 fields in ledger order]. *)
let txinfo ~outputs ~mint ~certs ~withdrawals ~votes ~proposals =
  constr 0
    [ U.DataList [];
      U.DataList [];
      U.DataList outputs;
      z 0;
      mint;
      U.DataList certs;
      withdrawals;
      range_1000_inf;
      U.DataList [];
      U.Map [];
      U.Map [];
      bytes "test-txid";
      votes;
      U.DataList proposals;
      nothing;
      nothing ]

let script_context script_info txinfo_data =
  constr 0 [ txinfo_data; U.B Bytes.empty; script_info ]

(* ScriptInfo payloads (Plutus V3 tags and shapes). *)
let si_spending = constr 1 [ outref "test-txid" 0; nothing ]
let si_minting policy = constr 0 [ U.B policy ]
let si_rewarding h = constr 2 [ cred_script h ]
let si_certifying idx cert = constr 3 [ z idx; cert ]
let si_voting voter = constr 4 [ voter ]
let si_proposing idx proc = constr 5 [ z idx; proc ]

(* Real TxCerts (Conway tags; fields in ledger order). *)
let txcert_reg_staking c = constr 0 [ cred_pubkey c; nothing ]
let txcert_deleg_staking c d = constr 2 [ cred_pubkey c; constr 0 [ cred_pubkey d ] ]

(* Real Voter / GovernanceActionId / Vote / GovernanceAction. *)
let voter_drep v = constr 1 [ cred_pubkey v ]
let voter_committee v = constr 0 [ cred_pubkey v ]
let gov_action_id = constr 0 [ bytes "gov-txid"; z 0 ]
let vote_yes = constr 1 []
let gov_action_info = constr 6 []

(* Real ProposalProcedure: Constr 0 [deposit, returnAddr, govAction]. *)
let proposal ~deposit ~ret ~action = constr 0 [ z deposit; ret; action ]

(* ---------- pluc evaluation ---------- *)

let pluc_flat_of_text ~label uplc_text =
  if not (Sys.file_exists pluc_bin) then
    assert_failure (label ^ ": pinned pluc is missing");
  match
    Pluc.with_temp_files ~prefix:"clog_purpose_" (fun input _output ->
        match Pluc.try_write_text input uplc_text with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:pluc_bin
                ~argv:[| pluc_bin; "--echo"; "--output-format"; "flat"; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:120.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result ->
      if result.Pluc.status = Pluc.Exited 0 && Bytes.length result.Pluc.stdout > 0 then
        Bytes.to_string result.Pluc.stdout
      else
        assert_failure (label ^ ": pluc refused the artifact text")

(* Verdict of flat bytes applied to one context: [`Accept] on pluc
   exit 0 printing unit, otherwise [`Reject] with pluc's exit code
   (script failure is exit 6). *)
let pluc_verdict ~label flat ctx_data =
  match
    Pluc.with_temp_files ~prefix:"clog_purposeeval_" (fun input _output ->
        match Pluc.try_write_text input flat with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:pluc_bin
                ~argv:
                  [| pluc_bin; "--input-format"; "flat"; "--arg";
                     Pluc.data_constant ctx_data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:120.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> (
      match result.Pluc.status with
      | Pluc.Exited 0 when contains (Bytes.to_string result.Pluc.stdout) "(con unit ())" -> `Accept
      | Pluc.Exited code -> `Reject code
      | _ -> `Reject (-1))

let assert_accept ~label flat ctx =
  match pluc_verdict ~label flat ctx with
  | `Accept -> ()
  | `Reject code -> assert_failure (Printf.sprintf "%s accepts, pluc exit %d" label code)

let assert_reject6 ~label flat ctx =
  match pluc_verdict ~label flat ctx with
  | `Reject 6 -> ()
  | `Accept -> assert_failure (label ^ " rejects, but pluc accepted")
  | `Reject code ->
      assert_failure (Printf.sprintf "%s rejects with pluc exit %d, want 6" label code)

(* One conditional row: compile at default and -O1, accept-ctx accepts
   and wrong-ctx rejects (exit 6) on both artifacts. *)
let check_row ~label source_rel accept_ctx reject_ctx =
  List.iter
    (fun (level_name, extra) ->
      let _result, text, output =
        compile_example ~label:(label ^ "/" ^ level_name) source_rel extra
      in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove output with _ -> ()))
        (fun () ->
          let flat = pluc_flat_of_text ~label:(label ^ "/" ^ level_name) text in
          assert_accept ~label:(label ^ "/" ^ level_name ^ "/accept") flat accept_ctx;
          assert_reject6 ~label:(label ^ "/" ^ level_name ^ "/reject") flat reject_ctx))
    [ ("default", []); ("-O1", [ "-O1" ]) ]

(* Key material: 28-byte printable names shared with the examples. *)
let ben = Bytes.of_string ("ben" ^ String.make 25 '_')
let pol = bytes28 'p'
let cred_w = bytes28 'w'
let cred_c = bytes28 'c'
let cred_d = bytes28 'd'
let cred_v = bytes28 'v'
let cred_r = bytes28 'r'

let ben_hex =
  let buf = Buffer.create 56 in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) ben;
  Buffer.contents buf

(* ---------- proposing: deposit is Procedure field 0 ---------- *)

(* Item B value proof: a real proposal at index 0 with deposit 10^11
   and bound 5 accepts; deposit 0 at index 7 rejects. An
   index-as-deposit read would flip both cells. *)
let proposing_accept_ctx =
  let proc = proposal ~deposit:100_000_000_000 ~ret:(cred_pubkey cred_r) ~action:gov_action_info in
  script_context (si_proposing 0 proc)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[] ~withdrawals:(U.Map [])
       ~votes:(U.Map []) ~proposals:[ proc ])

let proposing_reject_ctx =
  let proc = proposal ~deposit:0 ~ret:(cred_pubkey cred_r) ~action:gov_action_info in
  script_context (si_proposing 7 proc)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[] ~withdrawals:(U.Map [])
       ~votes:(U.Map []) ~proposals:[ proc ])

let test_proposing_deposit _ =
  check_row ~label:"proposing" "examples/cardalog/proposing_deposit.clog"
    proposing_accept_ctx proposing_reject_ctx

(* ---------- certifying: TxCert tag is the kind ---------- *)

let certifying_accept_ctx =
  let cert = txcert_deleg_staking cred_c cred_d in
  script_context (si_certifying 0 cert)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[ cert ] ~withdrawals:(U.Map [])
       ~votes:(U.Map []) ~proposals:[])

let certifying_reject_ctx =
  let cert = txcert_reg_staking cred_c in
  script_context (si_certifying 7 cert)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[ cert ] ~withdrawals:(U.Map [])
       ~votes:(U.Map []) ~proposals:[])

let test_certifying_kind _ =
  check_row ~label:"certifying" "examples/cardalog/certifying_kind.clog"
    certifying_accept_ctx certifying_reject_ctx

(* ---------- voting: Voter tag is the role ---------- *)

let voting_accept_ctx =
  let voter = voter_drep cred_v in
  script_context (si_voting voter)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[] ~withdrawals:(U.Map [])
       ~votes:(U.Map [ (voter, U.Map [ (gov_action_id, vote_yes) ]) ])
       ~proposals:[])

let voting_reject_ctx =
  let voter = voter_committee cred_v in
  script_context (si_voting voter)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[] ~withdrawals:(U.Map [])
       ~votes:(U.Map [ (voter, U.Map [ (gov_action_id, vote_yes) ]) ])
       ~proposals:[])

let test_voting_role _ =
  check_row ~label:"voting" "examples/cardalog/voting_role.clog"
    voting_accept_ctx voting_reject_ctx

(* ---------- spending: outputs to ben total >= 40 ---------- *)

(* The example's enrolled key is "ben" padded to 28 bytes; the test
   builds the same bytes so a drift in either file fails loudly. *)
let test_ben_bytes_match_example _ =
  assert_equal ~msg:"ben is the shared_paid_to enrolled key"
    "62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f" ben_hex

let spending_ctx paid =
  script_context si_spending
    (txinfo ~outputs:[ txout_lovelace (address_pubkey_no_stake ben) paid ]
       ~mint:(U.Map []) ~certs:[] ~withdrawals:(U.Map []) ~votes:(U.Map [])
       ~proposals:[])

let test_spending_paid_to _ =
  test_ben_bytes_match_example ();
  check_row ~label:"spending" "examples/cardalog/spending_paid_to.clog"
    (spending_ctx 50) (spending_ctx 10)

(* ---------- minting: own policy mints exactly one ---------- *)

let mint_value policy token qty =
  U.Map [ (U.B policy, U.Map [ (U.B (Bytes.of_string token), z qty) ]) ]

let minting_ctx token qty =
  script_context (si_minting pol)
    (txinfo ~outputs:[] ~mint:(mint_value pol token qty) ~certs:[]
       ~withdrawals:(U.Map []) ~votes:(U.Map []) ~proposals:[])

let test_minting_one_shot _ =
  check_row ~label:"minting" "examples/cardalog/minting_one_shot.clog"
    (minting_ctx "t" 1) (minting_ctx "t" 2)

(* ---------- rewarding: the enrolled script credential ---------- *)

let rewarding_ctx hash =
  script_context (si_rewarding hash)
    (txinfo ~outputs:[] ~mint:(U.Map []) ~certs:[] ~withdrawals:(U.Map [])
       ~votes:(U.Map []) ~proposals:[])

let test_rewarding_credential _ =
  check_row ~label:"rewarding" "examples/cardalog/rewarding_credential.clog"
    (rewarding_ctx cred_w) (rewarding_ctx (bytes28 'x'))

(* ---------- R1: always-accept warns CLOG-W3105 ---------- *)

let test_r1_always_accept _ =
  List.iter
    (fun (level_name, extra) ->
      let result, text, output =
        compile_example ~label:("r1/" ^ level_name)
          "examples/cardalog/r1_always_accept.clog" extra
      in
      Fun.protect
        ~finally:(fun () -> (try Sys.remove output with _ -> ()))
        (fun () ->
          assert_bool
            ("r1/" ^ level_name ^ " warns CLOG-W3105")
            (contains result.stderr "CLOG-W3105");
          assert_bool
            ("r1/" ^ level_name ^ " names no-purpose accept")
            (contains result.stderr "accepts every transaction");
          let flat = pluc_flat_of_text ~label:("r1/" ^ level_name) text in
          assert_accept ~label:("r1/" ^ level_name ^ "/spending") flat (spending_ctx 0);
          assert_accept ~label:("r1/" ^ level_name ^ "/minting") flat (minting_ctx "t" 9)))
    [ ("default", []); ("-O1", [ "-O1" ]) ]

(* ---------- mutants: they must FAIL the row ---------- *)

(* A mutant is a temp-file program sharing the row's entry and
   purpose-gated head. The always-accept mutant body is
   [int_add(0, 0, 0)] (ground, true); the always-reject mutant body is
   [int_add(0, 0, 1)] (ground, false). *)
let mutant_source ~modname ~entry ~head ~body =
  Printf.sprintf
    ":- module(%s, [%s/1]).\n:- use_module(cardano_plutus_v3).\n:- plutus(v3).\n:- export_validator(%s/1).\n\n%s(%s) :-\n    %s.\n"
    modname entry entry entry head body

let compile_text ~label text extra =
  let source = Filename.temp_file "clog_mutant_" ".clog" in
  let output = source ^ ".uplc" in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove source with _ -> ());
      (try Sys.remove output with _ -> ()))
    (fun () ->
      let channel = open_out_bin source in
      Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
          output_string channel text);
      let result = run_cli ([ "compile"; source ] @ extra @ [ "-o"; output ]) in
      (match result.status with
      | 0 -> ()
      | code ->
          assert_failure
            (Printf.sprintf "%s mutant compiled with exit %d: %s" label code
               result.stderr));
      let channel = open_in_bin output in
      Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
          really_input_string channel (in_channel_length channel)))

(* Conditional row mutants: the accept-mutant accepts the row's
   reject-ctx (it cannot discriminate), the reject-mutant rejects the
   row's accept-ctx. Either verdict would satisfy the row, so the
   mutant fails the test. Checked at default and -O1. *)
let check_mutants ~label ~entry ~head accept_ctx reject_ctx =
  List.iter
    (fun (level_name, extra) ->
      let tag = label ^ "/" ^ level_name in
      let accept_text =
        mutant_source ~modname:("mutant_accept_" ^ label) ~entry ~head
          ~body:"int_add(0, 0, 0)"
      in
      let reject_text =
        mutant_source ~modname:("mutant_reject_" ^ label) ~entry ~head
          ~body:"int_add(0, 0, 1)"
      in
      let accept_flat =
        pluc_flat_of_text ~label:(tag ^ "/accept-mutant")
          (compile_text ~label:(tag ^ "/accept-mutant") accept_text extra)
      in
      let reject_flat =
        pluc_flat_of_text ~label:(tag ^ "/reject-mutant")
          (compile_text ~label:(tag ^ "/reject-mutant") reject_text extra)
      in
      assert_accept ~label:(tag ^ "/accept-mutant/accept-ctx") accept_flat accept_ctx;
      assert_accept ~label:(tag ^ "/accept-mutant/reject-ctx") accept_flat reject_ctx;
      assert_reject6 ~label:(tag ^ "/reject-mutant/accept-ctx") reject_flat accept_ctx;
      assert_reject6 ~label:(tag ^ "/reject-mutant/reject-ctx") reject_flat reject_ctx)
    [ ("default", []); ("-O1", [ "-O1" ]) ]

let test_spending_mutants _ =
  check_mutants ~label:"spending" ~entry:"spending_paid_to"
    ~head:"script_context(_, _, spending_script(_, _))"
    (spending_ctx 50) (spending_ctx 10)

let test_minting_mutants _ =
  check_mutants ~label:"minting" ~entry:"mint"
    ~head:"script_context(_, _, minting_script(_))"
    (minting_ctx "t" 1) (minting_ctx "t" 2)

let test_rewarding_mutants _ =
  check_mutants ~label:"rewarding" ~entry:"withdraw"
    ~head:"script_context(_, _, rewarding_script(_))"
    (rewarding_ctx cred_w) (rewarding_ctx (bytes28 'x'))

let test_certifying_mutants _ =
  check_mutants ~label:"certifying" ~entry:"certified"
    ~head:"script_context(_, _, certifying_script(_, _))"
    certifying_accept_ctx certifying_reject_ctx

let test_voting_mutants _ =
  check_mutants ~label:"voting" ~entry:"counted"
    ~head:"script_context(_, _, voting_script(_))"
    voting_accept_ctx voting_reject_ctx

let test_proposing_mutants _ =
  check_mutants ~label:"proposing" ~entry:"funded"
    ~head:"script_context(_, _, proposing_script(_, _))"
    proposing_accept_ctx proposing_reject_ctx

(* R1 mutants: the spending-gated accept-mutant fails the minting
   cell; the reject-mutant fails both accept cells. *)
let test_r1_mutants _ =
  List.iter
    (fun (level_name, extra) ->
      let tag = "r1/" ^ level_name in
      let accept_flat =
        pluc_flat_of_text ~label:(tag ^ "/accept-mutant")
          (compile_text ~label:(tag ^ "/accept-mutant")
             (mutant_source ~modname:"mutant_accept_r1" ~entry:"go"
                ~head:"script_context(_, _, spending_script(_, _))"
                ~body:"int_add(0, 0, 0)")
             extra)
      in
      let reject_flat =
        pluc_flat_of_text ~label:(tag ^ "/reject-mutant")
          (compile_text ~label:(tag ^ "/reject-mutant")
             (mutant_source ~modname:"mutant_reject_r1" ~entry:"go"
                ~head:"script_context(_, _, spending_script(_, _))"
                ~body:"int_add(0, 0, 1)")
             extra)
      in
      assert_accept ~label:(tag ^ "/accept-mutant/spending") accept_flat (spending_ctx 0);
      assert_reject6 ~label:(tag ^ "/accept-mutant/minting") accept_flat (minting_ctx "t" 9);
      assert_reject6 ~label:(tag ^ "/reject-mutant/spending") reject_flat (spending_ctx 0);
      assert_reject6 ~label:(tag ^ "/reject-mutant/minting") reject_flat (minting_ctx "t" 9))
    [ ("default", []); ("-O1", [ "-O1" ]) ]

let suite =
  "cardalog purpose evidence (authentic V3)" >::: [
    "spending paid-to" >:: test_spending_paid_to;
    "spending mutants fail" >:: test_spending_mutants;
    "minting one-shot" >:: test_minting_one_shot;
    "minting mutants fail" >:: test_minting_mutants;
    "rewarding credential" >:: test_rewarding_credential;
    "rewarding mutants fail" >:: test_rewarding_mutants;
    "certifying kind" >:: test_certifying_kind;
    "certifying mutants fail" >:: test_certifying_mutants;
    "voting role" >:: test_voting_role;
    "voting mutants fail" >:: test_voting_mutants;
    "proposing deposit" >:: test_proposing_deposit;
    "proposing mutants fail" >:: test_proposing_mutants;
    "r1 always-accept warns" >:: test_r1_always_accept;
    "r1 mutants fail" >:: test_r1_mutants;
  ]

let () = run_test_tt_main suite
