(* EP-PASCARD lane test helper — six-purpose script-context matrix.

   Per LANE-RULES, the six-purpose builders are copied from
   test/pascard/test_gen10_context_purpose.ml:99-171 ([known_purposes],
   [script_info_of_purpose], [context_of_purpose]) and extended with the
   EP lane's own rewriters: single-field surgery on a well-formed
   spending context (datum envelope, TxOutRef, signatories, validity
   interval, ScriptContext/TxInfo shapes) so each malformed probe varies
   exactly one shape. *)

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3

(* A 28-byte payment key hash: the design's VestingDatum field 0 and the
   signatory element shape. *)
let ben28 = String.make 28 'b'
let other28 = String.make 28 'o'
let deadline = 1_000

let spending_fixture ?(beneficiary = ben28) ?(deadline_ms = deadline) () =
  Fx.Spending
    {
      Fx.tx_id = "ep-locked-txid";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = deadline_ms;
      lovelace_have = 10;
      lovelace_need = 5;
      datum_beneficiary = beneficiary;
    }

let spending_data ?(signatories = [ ben28 ]) ?(validity_lower = deadline) () =
  Fx.to_script_context_data ~signatories ~validity_lower
    (spending_fixture ())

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

(* --- Copied from test_gen10_context_purpose.ml:99-171. --- *)

let known_purposes =
  [
    Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing;
  ]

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

let dummy_proposal_procedure =
  U.Constr (Z.zero, [ U.I Z.zero; pubkey_credential "proposal-cred" ])

let script_info_of_purpose purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending -> (
      match spending_data () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> failwith "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr (Z.of_int tag, [ U.B (Bytes.of_string policy) ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

(* NOTE: the test_gen10 original rebuilds from [spending_data ()],
   discarding the caller's TxInfo. This copy preserves an explicit base
   (defaulting to the same spending context) so single-field surgery
   keeps the other fields. *)
let with_script_info ?(base = spending_data ()) script_info =
  match base with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> failwith "base is not a ScriptContext Constr"

let context_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> spending_data ()
  | Purpose.Minting -> minting_data ()
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      with_script_info (script_info_of_purpose purpose)

(* --- End of copied helpers. --- *)

let purpose_name = function
  | Purpose.Spending -> "spending"
  | Purpose.Minting -> "minting"
  | Purpose.Rewarding -> "rewarding"
  | Purpose.Certifying -> "certifying"
  | Purpose.Voting -> "voting"
  | Purpose.Proposing -> "proposing"

(* --- Single-field surgery on a well-formed spending context. --- *)

let unwrap_sc = function
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      (tag, txinfo, redeemer, script_info)
  | _ -> failwith "not a ScriptContext Constr"

let unwrap_txinfo = function
  | U.Constr (tag, fields) -> (tag, fields)
  | _ -> failwith "not a TxInfo Constr"

let with_txinfo txinfo data =
  match data with
  | U.Constr (tag, [ _; redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> failwith "not a ScriptContext Constr"

let with_txinfo_field index value data =
  let tag, txinfo, redeemer, script_info = unwrap_sc data in
  let ti_tag, fields = unwrap_txinfo txinfo in
  let fields = List.mapi (fun i f -> if i = index then value else f) fields in
  U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])

let txinfo_field index data =
  let _, txinfo, _, _ = unwrap_sc data in
  let _, fields = unwrap_txinfo txinfo in
  List.nth fields index

let unwrap_script_info data =
  let _, _, _, script_info = unwrap_sc data in
  match script_info with
  | U.Constr (tag, fields) -> (tag, fields)
  | _ -> failwith "script info is not a Constr"

let with_spending_datum datum data =
  let tag, fields = unwrap_script_info data in
  match fields with
  | [ out_ref; _ ] ->
      with_script_info ~base:data (U.Constr (tag, [ out_ref; datum ]))
  | _ -> failwith "spending script info does not have 2 fields"

let with_spending_out_ref out_ref data =
  let tag, fields = unwrap_script_info data in
  match fields with
  | [ _; datum ] ->
      with_script_info ~base:data (U.Constr (tag, [ out_ref; datum ]))
  | _ -> failwith "spending script info does not have 2 fields"

let spending_out_ref data =
  let _, fields = unwrap_script_info data in
  match fields with
  | [ out_ref; _ ] -> out_ref
  | _ -> failwith "spending script info does not have 2 fields"

let spending_datum data =
  let _, fields = unwrap_script_info data in
  match fields with
  | [ _; datum ] -> datum
  | _ -> failwith "spending script info does not have 2 fields"

let bstr s = U.B (Bytes.of_string s)
let int n = U.I (Z.of_int n)

(* VestingDatum Constr 0 [B beneficiary; I deadline]. *)
let vesting_datum ?(beneficiary = ben28) ?(deadline_ms = deadline) () =
  U.Constr (Z.zero, [ bstr beneficiary; int deadline_ms ])

let just d =
  U.Constr (Z.of_int Pv3.Maybe.just_tag, [ d ])

let nothing =
  U.Constr (Z.of_int Pv3.Maybe.nothing_tag, [])

(* Validity interval surgery. Interval = Constr 0 [lower; upper];
   Bound = Constr 0 [extended; closure]; Extended Finite = Constr 1 [t];
   Closure True (closed) = Constr 1 [], False (open) = Constr 0 []. *)
let bound extended closed =
  let closure = U.Constr (Z.of_int (if closed then 1 else 0), []) in
  U.Constr (Z.of_int Pv3.Interval.Bound.constr_tag, [ extended; closure ])

let finite t =
  U.Constr (Z.of_int Pv3.Interval.Extended.finite_tag, [ int t ])

let with_validity_range range data =
  with_txinfo_field Pv3.TxInfo.valid_range range data

let with_lower_bound lower data =
  match txinfo_field Pv3.TxInfo.valid_range data with
  | U.Constr (tag, [ _; upper ]) ->
      with_validity_range (U.Constr (tag, [ lower; upper ])) data
  | _ -> failwith "validity range is not a 2-field Constr"

let with_signatories_data sigs data =
  with_txinfo_field Pv3.TxInfo.signatories sigs data

let signatories_list pkhs =
  U.DataList (List.map (fun pkh -> U.B (Bytes.of_string pkh)) pkhs)

(* --- Malformed script infos (each varies one shape). --- *)

let malformed_script_infos =
  [
    ("tag-7-empty", U.Constr (Z.of_int 7, []));
    ( "spending-arity-1",
      U.Constr
        (Z.of_int Pv3.ScriptInfo.spending_tag, [ spending_out_ref (spending_data ()) ]) );
    ( "spending-arity-3",
      U.Constr
        ( Z.of_int Pv3.ScriptInfo.spending_tag,
          [
            spending_out_ref (spending_data ());
            spending_datum (spending_data ());
            int 0;
          ] ) );
    ("non-constr", bstr "not-a-constr");
  ]

(* --- Evaluation assertions (raise on mismatch; the test file turns
   them into OUnit failures with labels). --- *)

exception Verdict_mismatch of string

let eval_outcome (artifact : Arts.t) (data : U.data) =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> `Accept
  | Eval.Success _ -> `Non_unit
  | Eval.Failure message -> `Reject message
  | Eval.Unsupported message -> `Unsupported message

let require_accept artifact label data =
  match eval_outcome artifact data with
  | `Accept -> ()
  | `Non_unit ->
      raise (Verdict_mismatch (label ^ " returned non-unit success"))
  | `Reject message ->
      raise (Verdict_mismatch (label ^ " rejected: " ^ message))
  | `Unsupported message ->
      raise (Verdict_mismatch (label ^ " unsupported: " ^ message))

let require_reject artifact label data =
  match eval_outcome artifact data with
  | `Reject _ -> ()
  | `Unsupported message ->
      raise (Verdict_mismatch (label ^ " unsupported: " ^ message))
  | (`Accept | `Non_unit) ->
      raise (Verdict_mismatch (label ^ " unexpectedly accepted"))

(* NOTE: matching on the Eval failure message is deliberately absent:
   the backend drops TError text at codegen ([codegen_textual.ml]
   [TError _msg -> Error]), so every script reject evaluates to the bare
   "error term" and only machine faults carry text. Run-time diagnostics
   are pinned structurally on the lowered CPS instead (see
   test_ep_locked_units), and verdicts here. *)