(* PasCard release evidence — Plutus V3 purpose accept/reject battery
   (lane 88 r25, ADDENDUM 12(4); lane 88 r29, fixture authenticity).

   For every Plutus V3 purpose PasCard claims (Spending, Minting,
   Rewarding, Certifying, Voting, Proposing) one TRACKED program under
   examples/pascard/ compiles with the public CLI (no debug env vars set)
   at default and -O1, and the pinned pluc evaluator accepts a real
   ScriptContext fixture for that purpose ([(con unit ())]) while stated
   must-reject twins fail closed. Each tracked purpose program tests a
   REAL condition of the transaction for its purpose, not only the
   purpose tag (the 2026-11-24 fixture-authenticity rule: the Karda r30
   review found programs rejecting every real encoding — false
   evidence). The R1 always-accept program (with its PASC-W001 warning)
   is a separate row: it accepts on any argument.
   Fixtures are REAL Plutus V3 encodings (ScriptInfo and TxInfo per the
   Plutus V3 ledger types — real TxCert constructors, a ScriptCredential
   staking subject, a real Voter + GovernanceActionId, a real
   ProposalProcedure), rendered to pluc's [(con data ...)] argument
   syntax — never synthetic dicts, never only the ScriptInfo tag patched
   onto a spending/minting fixture. Mutation proof: an always-accept and
   an always-reject mutant of every row fail the row's assertions. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module P3 = Cabol_common.Plutus_v3

(* The only evaluator (common rules 2026-11-10). The work order spells
   this path without the "qs" fragment; that spelling does not exist —
   this is the pinned binary that does. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let example name = repo_path ("examples/pascard/" ^ name)

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let count_occurrences hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i acc =
    if i + n > m then acc
    else if String.sub hay i n = needle then go (i + 1) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let hex_to_bytes hex =
  let n = String.length hex / 2 in
  let buf = Bytes.create n in
  for i = 0 to n - 1 do
    Bytes.set buf i
      (Char.chr
         (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
  done;
  Bytes.to_string buf

(* Release builds ignore every compiler debug env var (ADDENDUM 13(5));
   the test build honours them, so none may be set while this runs. *)
let test_no_compiler_debug_env _ =
  Array.iter
    (fun entry ->
      assert_bool
        ("compiler debug env var must be unset: " ^ entry)
        (not
           (String.length entry > 6
           && String.sub entry 0 6 = "CABOL_")))
    (Unix.environment ());
  assert_bool "pinned pluc must exist"
    (Sys.file_exists pluc_bin)

(* Compile the TRACKED [name] with the public CLI at [opt] ("" = default).
   Returns the artifact text and the combined compiler log. *)
let compile_cli ~label ~opt name =
  let uplc_path = Filename.temp_file "purpose_ev_uplc" ".uplc" in
  (try Sys.remove uplc_path with Sys_error _ -> ());
  let cmd =
    Printf.sprintf "%s compile %s %s -o %s 2>&1" (Filename.quote cli_path)
      (if opt = "" then "" else "-O " ^ opt)
      (Filename.quote (example name))
      (Filename.quote uplc_path)
  in
  let ic = Unix.open_process_in cmd in
  let log =
    Fun.protect
      ~finally:(fun () -> try ignore (Unix.close_process_in ic) with _ -> ())
      (fun () ->
        let buf = Buffer.create 256 in
        (try
           while true do
             Buffer.add_channel buf ic 4096
           done
         with End_of_file -> ());
        Buffer.contents buf)
  in
  if Sys.file_exists uplc_path then (
    let uplc = read_file uplc_path in
    (try Sys.remove uplc_path with Sys_error _ -> ());
    (uplc, log))
  else
    assert_failure (label ^ " did not compile: " ^ log)

let run_pluc uplc_path arg =
  let out_path = Filename.temp_file "purpose-ev-pluc" ".stdout" in
  let err_path = Filename.temp_file "purpose-ev-pluc" ".stderr" in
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
        [| pluc_bin; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process pluc_bin argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED c -> c
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:" then
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let run_on_uplc _label uplc arg =
  let uplc_path = Filename.temp_file "purpose-ev-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> run_pluc uplc_path arg)

let evaluate label uplc arg = classify label (run_on_uplc label uplc arg)

let find_from needle haystack from =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    if i + n > m then None
    else if String.sub haystack i n = needle then Some (i + n)
    else go (i + 1)
  in
  go from

let digits_from s from =
  let n = String.length s in
  let i = ref from in
  while !i < n && (s.[!i] < '0' || s.[!i] > '9') do
    incr i
  done;
  let j = ref !i in
  while !j < n && s.[!j] >= '0' && s.[!j] <= '9' do
    incr j
  done;
  if !i >= n then "?" else String.sub s !i (!j - !i)

let costs_of_stdout stdout =
  match find_from "({cpu:" stdout 0 with
  | None -> ("?", "?")
  | Some after_cpu -> (
      let cpu = digits_from stdout after_cpu in
      match find_from "mem:" stdout after_cpu with
      | None -> (cpu, "?")
      | Some after_mem -> (cpu, digits_from stdout after_mem))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject -> "reject" in
  assert_equal ~msg:label ~printer:show expected actual

(* Render Data the way pluc parses an applied constant (same rendering
   the locked-route tests use; see scripts/cost/contexts.py render_arg). *)
let rec render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) -> Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* ------------------------------------------------------------------ *)
(* Fixtures: REAL Plutus V3 encodings per purpose (lane 88 r29).       *)
(* ------------------------------------------------------------------ *)
(* ADDENDUM 12(4) + the 2026-11-24 fixture-authenticity rule: every
   purpose row builds its accept AND reject contexts as real Plutus V3
   ScriptContext encodings — never only the ScriptInfo tag patched onto
   a spending/minting fixture. The neutral base is the repo's Conway
   16-field TxInfo stub (real input/output/validity/signatory shapes);
   each purpose fills its OWN ledger fields with real entries and
   carries the same value in its ScriptInfo subject:

   - Certifying: ScriptInfo = Constr 3 [I index, TxCert] with a real
     TxCert constructor (RegStaking 0 / UnRegStaking 1 = Constr tag
     [Credential, Maybe Lovelace]; Credential = Constr 0 [B] pubkey |
     Constr 1 [B] script, the script the certificate's subject), and
     TxInfo.tx_certs (field 5) = [that cert].
   - Rewarding: ScriptInfo = Constr 2 [ScriptCredential] (the script is
     the staking subject), and TxInfo.wdrl (field 6) = Map
     [(ScriptCredential, I lovelace)] — the real V3 withdrawals map the
     WithdrawsAtLeast leg reads.
   - Voting: ScriptInfo = Constr 4 [Voter] with a real Voter
     (CommitteeVoter 0 / DRepVoter 1 = Constr tag [Credential], a
     ScriptCredential where the script votes), and TxInfo.votes
     (field 12) = Map [(Voter, Map [(GovernanceActionId, Vote)])] with
     GovernanceActionId = Constr 0 [B 32-byte TxId, I index] and
     Vote Yes = Constr 1 [].
   - Proposing: ScriptInfo = Constr 5 [I index, ProposalProcedure] with
     ProposalProcedure = Constr 0 [I deposit, Credential returnAddr,
     GovernanceAction] (InfoAction = Constr 6 []), and
     TxInfo.proposal_procedures (field 13) = [that procedure].
   Maybe: Just = Constr 0 [x], Nothing = Constr 1 []. Field numbers are
   Cabol_common.Plutus_v3.TxInfo; the constructor tables match
   src/pascard/gov_boundary.ml (cert/voter/action kinds),
   test/adabasic/test_xa_governance.ml (TxCert/Voter/ProposalProcedure
   shapes) and scripts/cost/contexts.py. *)

let ben = hex_to_bytes "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let other = String.make 28 'x'
let txid32 = String.make 32 't'
let policy = String.make 28 'p'

let spending_ctx signatories =
  Fx.to_script_context_data
    ~signatories ~validity_lower:0 ~output_addrs:[ (ben, 40) ]
    (Fx.Spending
       {
         Fx.tx_id = txid32;
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = ben;
       })

let minting_ctx entries =
  Fx.to_script_context_data ~mint:(Fx.data_mint_value entries)
    (Fx.Minting
       {
         Fx.currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])
let script_credential sh = U.Constr (Z.one, [ U.B (Bytes.of_string sh) ])

let set_scriptinfo si = function
  | U.Constr (sc_tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

(* Patch one TxInfo field of a ScriptContext (Conway layout:
   [TxInfo; Redeemer; ScriptInfo]). *)
let set_txinfo_field idx value = function
  | U.Constr (sc_tag, (U.Constr (tx_tag, fields) :: rest)) ->
      let fields' =
        List.mapi (fun i f -> if i = idx then value else f) fields
      in
      U.Constr (sc_tag, U.Constr (tx_tag, fields') :: rest)
  | _ -> assert_failure "context is not Constr [TxInfo; Redeemer; ScriptInfo]"

(* The neutral base: the repo's Conway TxInfo stub with no signatories.
   The stub's TxInfo.tx_id is synthetic 19-byte filler, so every purpose
   context below stamps the 32-byte ledger TxId (field 11) alongside its
   own real entries. *)
let neutral_base =
  Fx.to_script_context_data ~signatories:[]
    (Fx.Spending
       {
         Fx.tx_id = txid32;
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = ben;
       })

let txid32b = U.B (Bytes.of_string txid32)

(* A purpose context: the stub TxInfo with the purpose's real ledger
   entries (plus the 32-byte tx id), the I-0 redeemer, and the purpose's
   real ScriptInfo carrying the same subject value. *)
let purpose_ctx field_patches script_info =
  set_scriptinfo script_info
    (List.fold_left
       (fun ctx (idx, value) -> set_txinfo_field idx value ctx)
       (set_txinfo_field P3.TxInfo.tx_id txid32b neutral_base)
       field_patches)

(* Plutus Data Maybe: Nothing is Constr 1 [], Just x is Constr 0 [x]. *)
let nothing = U.Constr (Z.one, [])
let just n = U.Constr (Z.zero, [ U.I (Z.of_int n) ])

(* The script hashes the tracked programs pin (the PaymentKeyHash const
   in each program spells the same 28 bytes). *)
let cert_script = String.make 28 'c'
let vote_script = String.make 28 'v'
let reward_script = Bytes.to_string (Bytes.make 28 'r')
let wrong_script = String.make 28 'x'

(* TxCertRegStaking = Constr 0 [Credential, Maybe Lovelace] with a
   ScriptCredential subject (the script is the certificate's subject);
   UnRegStaking = Constr 1 [Credential, Maybe Lovelace]. *)
let cert_reg_staking =
  U.Constr (Z.zero, [ script_credential cert_script; nothing ])

let cert_reg_staking_just =
  U.Constr (Z.zero, [ script_credential cert_script; just 2000000 ])

(* RegStaking with ANOTHER credential (kind matches, credential does
   not): CertKindIs alone would accept this, so the row below is the
   load-bearing reject for the CertCredIs leg (r30 N1). *)
let cert_reg_staking_wrong_cred =
  U.Constr (Z.zero, [ script_credential wrong_script; nothing ])

let cert_unreg_staking =
  U.Constr (Z.of_int 1, [ script_credential cert_script; nothing ])

let certifying_ctx cert =
  purpose_ctx
    [ (P3.TxInfo.tx_certs, U.DataList [ cert ]) ]
    (U.Constr (Z.of_int 3, [ U.I Z.zero; cert ]))

(* Rewarding: ScriptInfo = Constr 2 [ScriptCredential]; TxInfo.wdrl =
   Map [(ScriptCredential, I lovelace)]. The split form carries a
   DIFFERENT credential in ScriptInfo than in wdrl: WithdrawsAtLeast
   alone would accept the target's withdrawal below, so that row is the
   load-bearing reject for the RewardCredIs leg (r30 N1). *)
let rewarding_ctx_split si_cred wdrl_cred amount =
  purpose_ctx
    [
      ( P3.TxInfo.wdrl,
        U.Map [ (script_credential wdrl_cred, U.I (Z.of_int amount)) ] );
    ]
    (U.Constr (Z.of_int 2, [ script_credential si_cred ]))

let rewarding_ctx cred amount = rewarding_ctx_split cred cred amount

(* Voter: CommitteeVoter = Constr 0 [Credential], DRepVoter = Constr 1
   [Credential]; GovernanceActionId = Constr 0 [TxId, Integer];
   Vote Yes = Constr 1 []. *)
let committee_voter cred = U.Constr (Z.zero, [ script_credential cred ])
let drep_voter cred = U.Constr (Z.of_int 1, [ script_credential cred ])

let gov_action_id = U.Constr (Z.zero, [ txid32b; U.I Z.zero ])
let vote_yes = U.Constr (Z.of_int 1, [])

let voting_ctx voter =
  purpose_ctx
    [ (P3.TxInfo.votes, U.Map [ (voter, U.Map [ (gov_action_id, vote_yes) ]) ]) ]
    (U.Constr (Z.of_int 4, [ voter ]))

(* ProposalProcedure = Constr 0 [deposit, Credential returnAddr,
   GovernanceAction]; InfoAction = Constr 6 []. *)
let return_addr = pubkey_credential (String.make 28 'g')
let info_action = U.Constr (Z.of_int 6, [])

(* ParameterChange = Constr 0 [prevAction|null, updateMap, policy|null]
   (Conway parameter_change_action wire shape; gov_boundary.ml
   action_kinds tag 0; lane precedent: the TreasuryWithdrawals fixture
   Constr 2 [Map []; Constr 1 []] in test_xp_gov_boundaries.ml:276).
   A real non-Info governance action with a qualifying deposit —
   ProposalDepositAtLeast alone would accept it, so the row below is the
   load-bearing reject for the ProposalActionIs leg (r30 N1, r32 N2:
   the degenerate Constr 0 [] was not wire-shaped). The leg reads only
   the tag, so verdicts are unchanged. *)
let param_change_action =
  U.Constr (Z.zero, [ U.Constr (Z.one, []); U.Map []; U.Constr (Z.one, []) ])

let proposal_proc_action deposit action =
  U.Constr (Z.zero, [ U.I (Z.of_int deposit); return_addr; action ])

let proposing_ctx_action deposit action =
  let proc = proposal_proc_action deposit action in
  purpose_ctx
    [ (P3.TxInfo.proposal_procedures, U.DataList [ proc ]) ]
    (U.Constr (Z.of_int 5, [ U.I Z.zero; proc ]))

let proposing_ctx deposit = proposing_ctx_action deposit info_action

(* ------------------------------------------------------------------ *)
(* Rows: one cell per (purpose, level).                                *)
(* ------------------------------------------------------------------ *)

let levels = [ ("default", ""); ("-O1", "1") ]

let compile_check ~label ~opt ~name ~want_warning =
  let uplc, log = compile_cli ~label ~opt name in
  assert_bool (label ^ ": artifact must be non-empty")
    (String.length (String.trim uplc) > 0);
  let warns = count_occurrences log "PASC-W001" in
  if want_warning then
    assert_equal ~msg:(label ^ ": exactly one PASC-W001") ~printer:string_of_int
      1 warns
  else
    assert_equal ~msg:(label ^ ": no PASC-W001, got: " ^ log)
      ~printer:string_of_int 0 warns;
  uplc

let cell_spending _ =
  List.iter
    (fun (level, opt) ->
      let label = "spending/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"shared_signer.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": ben signs accepts") Accept
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ])));
      assert_verdict (label ^ ": stranger rejects") Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ other ]))))
    levels

let cell_minting _ =
  List.iter
    (fun (level, opt) ->
      let label = "minting/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_minting.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": one-shot mint accepts") Accept
        (evaluate label uplc
           (arg_of_data (minting_ctx [ (policy, [ ("tok", 1) ]) ])));
      assert_verdict (label ^ ": empty mint rejects (missing mint)") Reject
        (evaluate label uplc (arg_of_data (minting_ctx [])));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

let cell_rewarding _ =
  List.iter
    (fun (level, opt) ->
      let label = "rewarding/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_rewarding.pascard"
          ~want_warning:false
      in
      assert_verdict (label ^ ": script credential + 2000000 withdrawal accepts")
        Accept
        (evaluate label uplc
           (arg_of_data (rewarding_ctx reward_script 2000000)));
      assert_verdict
        (label ^ ": other script credential rejects (wrong credential)")
        Reject
        (evaluate label uplc (arg_of_data (rewarding_ctx wrong_script 2000000)));
      assert_verdict
        (label ^ ": 1999999 withdrawal rejects (below the 2000000 minimum)")
        Reject
        (evaluate label uplc (arg_of_data (rewarding_ctx reward_script 1999999)));
      assert_verdict
        (label
           ^ ": wrong ScriptInfo credential rejects even with the target in wdrl")
        Reject
        (evaluate label uplc
           (arg_of_data
              (rewarding_ctx_split wrong_script reward_script 2000000)));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

(* Lane 88 r28 N4, re-homed on a real encoding: the RegStaking cert with
   a Just 2000000 deposit is the second ledger-shaped TxCert the shipped
   artifact must accept. *)
let cell_certifying _ =
  List.iter
    (fun (level, opt) ->
      let label = "certifying/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_certifying.pascard"
          ~want_warning:false
      in
      assert_verdict
        (label ^ ": RegStaking script-credential cert accepts (kind + credential)")
        Accept
        (evaluate label uplc (arg_of_data (certifying_ctx cert_reg_staking)));
      assert_verdict (label ^ ": RegStaking with Just 2000000 deposit accepts")
        Accept
        (evaluate label uplc
           (arg_of_data (certifying_ctx cert_reg_staking_just)));
      assert_verdict
        (label ^ ": RegStaking with another credential rejects (kind matches)")
        Reject
        (evaluate label uplc
           (arg_of_data (certifying_ctx cert_reg_staking_wrong_cred)));
      assert_verdict
        (label ^ ": UnRegStaking cert rejects (wrong kind, credential matches)")
        Reject
        (evaluate label uplc (arg_of_data (certifying_ctx cert_unreg_staking)));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

let cell_voting _ =
  List.iter
    (fun (level, opt) ->
      let label = "voting/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_voting.pascard"
          ~want_warning:false
      in
      assert_verdict
        (label ^ ": CommitteeVoter script-credential voter accepts (kind + credential)")
        Accept
        (evaluate label uplc
           (arg_of_data (voting_ctx (committee_voter vote_script))));
      assert_verdict
        (label ^ ": other script credential rejects (wrong credential)")
        Reject
        (evaluate label uplc
           (arg_of_data (voting_ctx (committee_voter wrong_script))));
      assert_verdict
        (label ^ ": DRepVoter rejects (wrong kind, credential matches)")
        Reject
        (evaluate label uplc
           (arg_of_data (voting_ctx (drep_voter vote_script))));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

let cell_proposing _ =
  List.iter
    (fun (level, opt) ->
      let label = "proposing/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"purpose_proposing.pascard"
          ~want_warning:false
      in
      assert_verdict
        (label ^ ": InfoAction procedure with 1000 deposit accepts \
                 (action + deposit)")
        Accept
        (evaluate label uplc (arg_of_data (proposing_ctx 1000)));
      assert_verdict (label ^ ": 999 deposit rejects (below the 1000 minimum)")
        Reject
        (evaluate label uplc (arg_of_data (proposing_ctx 999)));
      assert_verdict
        (label ^ ": ParameterChange with 1000 deposit rejects (wrong action)")
        Reject
        (evaluate label uplc
           (arg_of_data (proposing_ctx_action 1000 param_change_action)));
      assert_verdict (label ^ ": spending context rejects (wrong purpose)")
        Reject
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ]))))
    levels

(* ------------------------------------------------------------------ *)
(* Mutation proof: an always-accept and an always-reject mutant of     *)
(* every row must fail the row's assertions (the test is sensitive in  *)
(* both directions).                                                   *)
(* ------------------------------------------------------------------ *)

(* The always-accept mutant is one source for every row: params with an
   unconditional accept (an R2 script; it compiles with PASC-W001, which
   the mutant compile does not pin). It must ACCEPT a must-reject
   fixture of the row — the row's reject assertion is load-bearing. *)
let accept_mutant_src =
  "program MutAccept;\nuses PlutusV3;\nplutus v3;\nparams ctx: \
   PlutusV3.ScriptContext;\nbegin\n  accept\nend.\n"

(* The always-reject mutant keeps the row's purpose cast (so it is a
   purposeful script, no warning) and requires a signer that never
   signs: every evidence fixture carries no signatories, so it rejects
   the row's must-accept fixture — the row's accept assertion is
   load-bearing. *)
let reject_mutant_src cast =
  Printf.sprintf
    "program MutReject;\nuses PlutusV3;\nplutus v3;\nparams ctx: \
     PlutusV3.ScriptContext;\n\
     const\n\
    \  nobody: PaymentKeyHash = \
     PaymentKeyHash('ffffffffffffffffffffffffffffffffffffffffffffffffffffffff');\n\
     var\n\
    \  Si: PlutusV3.%s;\n\
     begin\n\
    \  Si :=\n\
     \    ctx.ScriptInfo as PlutusV3.%s;\n\
     \  require(SignedBy(ctx.TxInfo, nobody));\n\
     \  accept\n\
     end.\n"
    cast cast

(* Compile mutant source text (default level only — the claim is test
   sensitivity, not optimisation). Warnings are not pinned. *)
let compile_mutant ~label src =
  let src_path = Filename.temp_file "purpose-ev-mutant" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let uplc_path = Filename.temp_file "purpose-ev-mutant-uplc" ".uplc" in
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let cmd =
        Printf.sprintf "%s compile %s -o %s 2>&1" (Filename.quote cli_path)
          (Filename.quote src_path) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      Fun.protect
        ~finally:(fun () ->
          try ignore (Unix.close_process_in ic) with _ -> ())
        (fun () ->
          (try
             while true do
               ignore (input_char ic)
             done
           with End_of_file -> ()));
      if Sys.file_exists uplc_path then (
        let uplc = read_file uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        uplc)
      else
        assert_failure (label ^ " mutant did not compile"))

let cell_mutants name ~cast ~must_accept ~must_reject _ =
  let label = "mutants-" ^ name in
  let acc_uplc = compile_mutant ~label:(label ^ "-accept") accept_mutant_src in
  List.iteri
    (fun i ctx ->
      assert_verdict
        (Printf.sprintf "%s: accept-mutant accepts must-reject #%d" label i)
        Accept
        (evaluate (label ^ "-accept-mutant") acc_uplc (arg_of_data ctx)))
    must_reject;
  let rej_uplc =
    compile_mutant ~label:(label ^ "-reject") (reject_mutant_src cast)
  in
  assert_verdict (label ^ ": reject-mutant rejects must-accept") Reject
    (evaluate (label ^ "-reject-mutant") rej_uplc (arg_of_data must_accept))

let cell_r1 _ =
  List.iter
    (fun (level, opt) ->
      let label = "r1-always-accept/" ^ level in
      let uplc =
        compile_check ~label ~opt ~name:"always_accept.pascard"
          ~want_warning:true
      in
      assert_verdict (label ^ ": spending argument accepts") Accept
        (evaluate label uplc (arg_of_data (spending_ctx [ ben ])));
      assert_verdict (label ^ ": minting argument accepts") Accept
        (evaluate label uplc
           (arg_of_data (minting_ctx [ (policy, [ ("tok", 1) ]) ]))))
    levels

(* The README cost table (cpu/mem per --costs-stdout) is produced by the
   costs cell below, gated on PASCARD_PURPOSE_COSTS=<outpath>: for every
   row's must-accept fixture it re-asserts accept and appends one
   "COSTS <row>/<level> cpu=<N> mem=<M>" line. File output (not stdout)
   so the OUnit log capture cannot swallow it. *)
let cost_rows =
  [
    ("spending", "shared_signer.pascard", lazy (spending_ctx [ ben ]));
    ( "minting",
      "purpose_minting.pascard",
      lazy (minting_ctx [ (policy, [ ("tok", 1) ]) ]) );
    ( "rewarding",
      "purpose_rewarding.pascard",
      lazy (rewarding_ctx reward_script 2000000) );
    ( "certifying",
      "purpose_certifying.pascard",
      lazy (certifying_ctx cert_reg_staking) );
    ( "certifying-just",
      "purpose_certifying.pascard",
      lazy (certifying_ctx cert_reg_staking_just) );
    ( "voting",
      "purpose_voting.pascard",
      lazy (voting_ctx (committee_voter vote_script)) );
    ("proposing", "purpose_proposing.pascard", lazy (proposing_ctx 1000));
    ("r1", "always_accept.pascard", lazy (spending_ctx [ ben ]));
  ]

let cell_costs _ =
  match Sys.getenv_opt "PASCARD_PURPOSE_COSTS" with
  | None | Some "" ->
      skip_if true
        "set PASCARD_PURPOSE_COSTS=<outpath> for the README cost table"
  | Some path ->
      let oc = open_out_gen [ Open_append; Open_creat ] 0o644 path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr oc)
        (fun () ->
          List.iter
            (fun (name, file, ctx) ->
              List.iter
                (fun (level, opt) ->
                  let uplc, _ =
                    compile_cli ~label:(name ^ "/" ^ level) ~opt file
                  in
                  let label = name ^ "/" ^ level in
                  assert_verdict (label ^ ": costs probe accepts") Accept
                    (evaluate label uplc (arg_of_data (Lazy.force ctx)));
                  let _, stdout, _ =
                    run_on_uplc label uplc (arg_of_data (Lazy.force ctx))
                  in
                  let cpu, mem = costs_of_stdout stdout in
                  Printf.fprintf oc "COSTS %s cpu=%s mem=%s\n" label cpu mem)
                levels)
            cost_rows)

let suite =
  "purpose-evidence"
  >::: [
         "no compiler debug env vars set" >:: test_no_compiler_debug_env;
         "spending: SharedSigner accept + wrong-signer reject" >:: cell_spending;
         "minting: MintGate accept + missing-mint/wrong-purpose reject"
         >:: cell_minting;
         "rewarding: RewardGate accept + wrong-credential/below-minimum/wrong-purpose \
          reject"
         >:: cell_rewarding;
         "certifying: GovCert accept (RegStaking, Just deposit) + \
          wrong-credential/wrong-kind/wrong-purpose reject"
         >:: cell_certifying;
         "voting: GovVote accept + wrong-credential/wrong-kind/wrong-purpose \
          reject"
         >:: cell_voting;
         "proposing: GovPropose accept + wrong-action/below-minimum/wrong-purpose \
          reject"
         >:: cell_proposing;
         "r1: AlwaysAccept warns once and accepts any argument" >:: cell_r1;
         "costs: accept-probe costs table (PASCARD_PURPOSE_COSTS-gated)"
         >:: cell_costs;
         "mutants-spending" >:: cell_mutants "spending" ~cast:"SpendingScript"
           ~must_accept:(spending_ctx [ ben ])
           ~must_reject:[ spending_ctx [ other ] ];
         "mutants-minting" >:: cell_mutants "minting" ~cast:"MintingScript"
           ~must_accept:(minting_ctx [ (policy, [ ("tok", 1) ]) ])
           ~must_reject:
             [ minting_ctx []; spending_ctx [ ben ] ];
         "mutants-rewarding" >:: cell_mutants "rewarding" ~cast:"RewardingScript"
           ~must_accept:(rewarding_ctx reward_script 2000000)
           ~must_reject:
             [
               rewarding_ctx wrong_script 2000000;
               rewarding_ctx reward_script 1999999;
               rewarding_ctx_split wrong_script reward_script 2000000;
               spending_ctx [ ben ];
             ];
         "mutants-certifying"
         >:: cell_mutants "certifying" ~cast:"CertifyingScript"
               ~must_accept:(certifying_ctx cert_reg_staking)
               ~must_reject:
                 [
                   certifying_ctx cert_reg_staking_wrong_cred;
                   certifying_ctx cert_unreg_staking;
                   spending_ctx [ ben ];
                 ];
         "mutants-voting" >:: cell_mutants "voting" ~cast:"VotingScript"
           ~must_accept:(voting_ctx (committee_voter vote_script))
           ~must_reject:
             [
               voting_ctx (committee_voter wrong_script);
               voting_ctx (drep_voter vote_script);
               spending_ctx [ ben ];
             ];
         "mutants-proposing" >:: cell_mutants "proposing" ~cast:"ProposingScript"
           ~must_accept:(proposing_ctx 1000)
           ~must_reject:
             [
               proposing_ctx 999;
               proposing_ctx_action 1000 param_change_action;
               spending_ctx [ ben ];
             ];
         (* The R1 program IS the always-accept: there is no must-reject
            fixture, so the accept-mutant is equivalent by construction
            and only the reject direction is mutant-proven. *)
         "mutants-r1" >:: cell_mutants "r1" ~cast:"SpendingScript"
           ~must_accept:(spending_ctx [ ben ]) ~must_reject:[];
       ]

let () = run_test_tt_main suite
