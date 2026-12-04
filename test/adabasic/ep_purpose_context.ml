(* EP-ADABASIC lane helper: the six-purpose ScriptContext matrix.

   Copied from test/pascard/test_gen10_context_purpose.ml:99-171 per
   LANE-RULES.md (known_purposes, script_info_of_purpose,
   context_of_purpose), plus a malformed script info and accept/reject
   verdict helpers over [Eval_reference.evaluate_validator_with_data].
   Compile goes through [Adabasic_canonical_cli.compile_source], the same
   steps as the public [adabasic compile] command. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Diag = Cabol_backend.Diagnostic

let pkh_ben = "ben"

let spending_data ?(signatories = []) ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:outputs
    (Fx.Spending
       {
         tx_id = "ep-purpose-matrix";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = pkh_ben;
       })

let policy = String.make 28 'p'

let minting_data ?(entries = []) ?(redeemer_bytes = None) () =
  let base =
    Fx.to_script_context_data
      ~mint:(Fx.data_mint_value entries)
      (Fx.Minting
         {
           currency_symbol = policy;
           redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0;
         })
  in
  match redeemer_bytes with
  | None -> base
  | Some bytes -> (
      match base with
      | U.Constr (tag, [ txinfo; _; script_info ]) ->
          U.Constr (tag, [ txinfo; U.B (Bytes.of_string bytes); script_info ])
      | data -> data)

let known_purposes =
  [
    Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing;
  ]

let purpose_name = function
  | Purpose.Spending -> "SPENDING"
  | Purpose.Minting -> "MINTING"
  | Purpose.Rewarding -> "REWARDING"
  | Purpose.Certifying -> "CERTIFYING"
  | Purpose.Voting -> "VOTING"
  | Purpose.Proposing -> "PROPOSING"

let script_info_shape = function
  | Purpose.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])

let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

(* Lane 48r3 B2/B3: the shared payload gate proves ledger ProposalProcedure
   shapes (Constr 0 [deposit:int, Credential, GovernanceAction]). The old
   2-field dummy is not ledger-buildable and must reject. *)
let dummy_gov_action = U.Constr (Z.of_int 6, [])

let dummy_proposal_procedure =
  U.Constr
    (Z.zero, [ U.I Z.zero; pubkey_credential "proposal-cred"; dummy_gov_action ])

let script_info_of_purpose purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending -> (
      match spending_data () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr (Z.of_int tag, [ U.B (Bytes.of_string policy) ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

let with_script_info script_info =
  match spending_data () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let context_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> spending_data ()
  | Purpose.Minting -> minting_data ()
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      with_script_info (script_info_of_purpose purpose)

(* A ScriptContext whose ScriptInfo carries no known purpose tag. Named
   purposes must reject it; R1/R2 accept-scripts must still accept it. *)
let malformed_context () = with_script_info (U.Constr (Z.of_int 9, []))

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let compile_ok label ~filename source =
  let out = Canonical.compile_source ~filename source in
  match out.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ diagnostics_text out.Compile.diagnostics)

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let accept_all_six_plus_malformed artifact label =
  List.iter
    (fun purpose ->
      accept artifact
        (Printf.sprintf "%s accepts under %s" label (purpose_name purpose))
        (context_of_purpose purpose))
    known_purposes;
  accept artifact (label ^ " accepts under malformed script info")
    (malformed_context ())

let reject_all_six_plus_malformed artifact label =
  List.iter
    (fun purpose ->
      reject artifact
        (Printf.sprintf "%s rejects under %s" label (purpose_name purpose))
        (context_of_purpose purpose))
    known_purposes;
  reject artifact (label ^ " rejects under malformed script info")
    (malformed_context ())

let accept_only artifact label purpose =
  List.iter
    (fun other ->
      let data = context_of_purpose other in
      if other = purpose then
        accept artifact
          (Printf.sprintf "%s accepts under %s" label (purpose_name other))
          data
      else
        reject artifact
          (Printf.sprintf "%s rejects under %s" label (purpose_name other))
          data)
    known_purposes;
  reject artifact (label ^ " rejects under malformed script info")
    (malformed_context ())
