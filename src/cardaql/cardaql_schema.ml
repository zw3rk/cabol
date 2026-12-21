(** Read-only Plutus V3 relations. Nullable values carry a presence predicate;
    their projections are evaluated only after that predicate succeeds. *)
module IR = Cabol_backend.Cardano_ir
module SC = Cabol_kernel.Script_context
open Cardaql_ast

type value = { value : IR.expr; ty : IR.ty; present : IR.expr option }
type row = { columns : (string * value) list; output : IR.expr option; unordered : bool; source : string option }
let scalar ty value = { value; ty; present = None }
let nullable ty present value = { value; ty; present = Some present }
let int sp n = IR.EInt (Z.of_int n, sp)
let bool sp b = IR.EBool (b, sp)
let str sp s = IR.EBytes (Bytes.of_string s, sp)
let bin sp op a b = IR.EBinop (op, a, b, sp)
let tag sp d = IR.EUnop (IR.UnConstrTag, d, sp)
let tagged sp d n = bin sp IR.Eq (tag sp d) (int sp n)
let decode sp ty d = IR.EUnop (IR.DecodeData ty, d, sp)
let project sp e i = IR.EProject (e, i, sp)
let fail ?help sp message = raise (Refuse ("CQL-E3002", sp, message, help))
let suggest = Cabol_backend.Diagnostic_suggest.format_unknown
let known_relations =
  ["tx_info"; "tx_valid_range"; "own_input"; "own_mint"; "own_reward";
   "own_cert"; "own_vote"; "own_proposal"; "tx_outputs"; "tx_inputs";
   "tx_reference_inputs"; "tx_signatories"; "tx_mint"; "tx_output_assets";
   "tx_input_assets"; "tx_withdrawals"; "tx_certs"; "tx_proposals";
   "tx_datums"; "tx_redeemers"; "tx_votes"]
let singleton_relations =
  ["tx_info"; "tx_valid_range"; "own_input"; "own_mint"; "own_reward";
   "own_cert"; "own_vote"; "own_proposal"]
let string_of_purpose = function
  | SC.Spending -> "spending" | SC.Minting -> "minting"
  | SC.Certifying -> "certifying" | SC.Rewarding -> "rewarding"
  | SC.Voting -> "voting" | SC.Proposing -> "proposing"
let unwrap sp ty opt =
  IR.EMatchVariant (opt,
    [{ IR.arm_tag = 0; binders = ["__cql_some", ty]; arm_body = IR.EVar ("__cql_some", sp) };
     { IR.arm_tag = 1; binders = []; arm_body = IR.EReject (ty, "missing ledger field", sp) }], sp)
let field sp d i =
  unwrap sp IR.TOpaqueData
    (IR.EListAt (IR.EUnop (IR.UnConstrFields, d, sp), int sp i, sp))
let dfield sp ty d i = decode sp ty (field sp d i)
let maybe sp ty d = nullable ty (tagged sp d 0) (dfield sp ty d 0)
let row ?output ?(unordered=false) ?source columns = { columns; output; unordered; source }
let map_backed = function
  | "tx_mint" | "tx_input_assets" | "tx_output_assets" | "tx_withdrawals"
  | "tx_votes" | "tx_datums" | "tx_redeemers" -> true
  | _ -> false
let singleton = function
  | "tx_info" | "tx_valid_range" | "own_input" | "own_mint" | "own_reward"
  | "own_cert" | "own_vote" | "own_proposal" -> true
  | _ -> false
let get sp r name =
  if name = "idx" && r.unordered then
    raise (Refuse ("CQL-E3024", sp, "unordered map-backed relations have no positional idx", None));
  match List.assoc_opt name r.columns with
  | Some x -> x
  | None ->
      let msg, help = suggest ~kind:"virtual column" ~name (List.map fst r.columns) in
      fail ?help sp msg

let credential sp d =
  ["credential_kind", scalar IR.TBytes (IR.EIf (tagged sp d 0, str sp "key", str sp "script", sp));
   "credential_hash", scalar IR.THash28 (dfield sp IR.THash28 d 0)]
let voter sp d =
  let cred = field sp d 0 in
  ["voter_kind", scalar IR.TBytes
      (IR.EIf (tagged sp d 2, str sp "stake_pool",
        IR.EIf (tagged sp d 0,
          IR.EIf (tagged sp cred 0, str sp "committee_key", str sp "committee_script", sp),
          IR.EIf (tagged sp cred 0, str sp "drep_key", str sp "drep_script", sp), sp), sp));
   "voter_hash", scalar IR.THash28
      (IR.EIf (tagged sp d 2, decode sp IR.THash28 cred, dfield sp IR.THash28 cred 0, sp))]

let output_row sp o idx =
  let addr = IR.ETxOutProj (IR.OutAddressData, o, sp) in
  let cred = field sp addr 0 in
  let datum = field sp o 2 in
  let stake = field sp addr 1 and reference = field sp o 3 in
  row ~output:o ~source:"tx_outputs"
    ["idx", scalar IR.TInt idx;
     "tx_id", scalar IR.THash32 (IR.ETxId sp);
     "output_idx", scalar IR.TInt idx;
     "address_pkh", nullable IR.TBytes (tagged sp cred 0) (IR.ETxOutProj (IR.OutPaymentPkh, o, sp));
     "script_hash", nullable IR.THash28 (tagged sp cred 1) (IR.ETxOutProj (IR.OutScriptHash, o, sp));
     "stake_credential", maybe sp IR.TOpaqueData stake;
     "lovelace", scalar IR.TInt (IR.ETxOutProj (IR.OutLovelace, o, sp));
     "datum_hash", nullable IR.THash32 (tagged sp datum 1) (IR.ETxOutProj (IR.OutDatumHash, o, sp));
     "inline_datum", nullable IR.TOpaqueData (tagged sp datum 2) (IR.ETxOutProj (IR.OutInlineDatum, o, sp));
     "reference_script", maybe sp IR.THash28 reference]
let input_row sp input idx =
  let o = IR.ETxInProj (IR.InOutput, input, sp) in
  let r = output_row sp o idx in
  { r with source=Some "tx_inputs"; columns =
      ["tx_id", scalar IR.THash32 (IR.ETxInProj (IR.InOutRefTxId, input, sp));
       "output_idx", scalar IR.TInt (IR.ETxInProj (IR.InOutRefIdx, input, sp));
       "output_ref", scalar IR.TOpaqueData (IR.ETxInProj (IR.InOutRef, input, sp))]
      @ List.remove_assoc "tx_id" (List.remove_assoc "output_idx" r.columns) }

let cert_row sp d idx =
  let t = tag sp d in
  let one_of ns = List.fold_right (fun n rest -> bin sp IR.Or (bin sp IR.Eq t (int sp n)) rest) ns (bool sp false) in
  let has_cred = one_of [0;1;2;3;4;5;6;9;10] in
  let cred = field sp d 0 in
  let delegatee = field sp d 1 in
  let delegating = one_of [2;3] in
  let delegatee_stake = bin sp IR.Or (tagged sp delegatee 0) (tagged sp delegatee 2) in
  let pool_present = bin sp IR.Or (one_of [7;8]) (bin sp IR.And delegating delegatee_stake) in
  let pool = IR.EIf (one_of [7;8], dfield sp IR.THash28 d 0, dfield sp IR.THash28 delegatee 0, sp) in
  let drep = IR.EIf (tagged sp delegatee 1, field sp delegatee 0, field sp delegatee 1, sp) in
  let drep_present = bin sp IR.And delegating
    (bin sp IR.And (bin sp IR.Or (tagged sp delegatee 1) (tagged sp delegatee 2)) (tagged sp drep 0)) in
  let deposit_present = bin sp IR.Or (one_of [3;4;6])
    (bin sp IR.And (one_of [0;1]) (tagged sp (field sp d 1) 0)) in
  let deposit = IR.EIf (one_of [0;1], dfield sp IR.TInt (field sp d 1) 0,
    IR.EIf (one_of [3], dfield sp IR.TInt d 2, dfield sp IR.TInt d 1, sp), sp) in
  row ["idx", scalar IR.TInt idx; "cert_idx", scalar IR.TInt idx;
       "cert_tag", scalar IR.TInt t;
       "credential_hash", nullable IR.THash28 has_cred (dfield sp IR.THash28 cred 0);
       "pool_id", nullable IR.THash28 pool_present pool;
       "drep_hash", nullable IR.THash28 drep_present (dfield sp IR.THash28 (field sp drep 0) 0);
       "deposit", nullable IR.TInt deposit_present deposit]

let proposal_row sp d idx =
  row ["idx", scalar IR.TInt idx; "proposal_idx", scalar IR.TInt idx;
       "deposit", scalar IR.TInt (dfield sp IR.TInt d 0);
       "return_credential", scalar IR.TOpaqueData (field sp d 1);
       "action_tag", scalar IR.TInt (tag sp (field sp d 2))]

let own_output sp =
  let input = IR.EVar ("__cql_own_input", sp) in
  IR.EFindUnique ({ find_coll = IR.TxInputs; find_elem = "__cql_own_input";
      find_index = "__cql_own_idx";
      find_pred = bin sp IR.Eq (IR.ETxInProj (IR.InOutRef, input, sp)) (IR.EOwnTxOutRef sp);
      find_ty = IR.TOpaqueData; find_body = IR.ETxInProj (IR.InOutput, input, sp) }, sp)
let singleton_row ~purpose sp name =
  let require p =
    if purpose <> p then
      fail ~help:("use a " ^ string_of_purpose p ^ " validator for '" ^ name ^ "', or query tx_* relations available in every purpose")
        sp (Printf.sprintf "relation '%s' requires script purpose %s, found %s"
              name (string_of_purpose p) (string_of_purpose purpose)) in
  match name with
  | "tx_info" ->
      let tx = field sp (IR.EScriptContext sp) 0 in
      row ["tx_id", scalar IR.THash32 (IR.ETxId sp); "fee", scalar IR.TInt (IR.ETxFee sp);
           "current_treasury_amount", maybe sp IR.TInt (field sp tx 14);
           "treasury_donation", maybe sp IR.TInt (field sp tx 15)]
  | "tx_valid_range" ->
      let interval = IR.EValidTime sp in
      let endpoint side =
        let bound = field sp interval (if side = `Lower then 0 else 1) in
        let extended = field sp bound 0 in
        nullable IR.TInt (tagged sp extended 1) (dfield sp IR.TInt extended 0) in
      row ["start_ms", endpoint `Lower; "end_ms", endpoint `Upper]
  | "own_input" ->
      require SC.Spending;
      let r = output_row sp (own_output sp) (dfield sp IR.TInt (IR.EOwnTxOutRef sp) 1) in
      { r with source=None; columns =
        ["tx_id", scalar IR.THash32 (dfield sp IR.THash32 (IR.EOwnTxOutRef sp) 0);
         "output_ref", scalar IR.TOpaqueData (IR.EOwnTxOutRef sp);
         "script_hash", scalar IR.THash28 (IR.EOwnScriptHash sp)] @ List.remove_assoc "tx_id" (List.remove_assoc "script_hash" r.columns) }
  | "own_mint" -> require SC.Minting;
      row ["policy_id", scalar IR.THash28 (decode sp IR.THash28 (IR.EScriptSubject sp))]
  | "own_reward" -> require SC.Rewarding; row (credential sp (IR.EScriptInfoArg (IR.SIRewardCred, sp)))
  | "own_cert" -> require SC.Certifying;
      cert_row sp (IR.EScriptInfoArg (IR.SICert, sp)) (IR.EScriptInfoArg (IR.SICertIndex, sp))
  | "own_vote" -> require SC.Voting; row (voter sp (IR.EScriptInfoArg (IR.SIVoter, sp)))
  | "own_proposal" -> require SC.Proposing;
      proposal_row sp (IR.EScriptInfoArg (IR.SIProposal, sp)) (IR.EScriptInfoArg (IR.SIProposalIndex, sp))
  | _ ->
      let msg, help = suggest ~kind:"singleton relation" ~name singleton_relations in
      fail ?help sp msg

let fold ~fresh sp coll acc_ty initial make_row body =
  let an = fresh "acc" and en = fresh "row" and ix = fresh "idx" in
  let a = IR.EVar (an, sp) and e = IR.EVar (en, sp) and i = IR.EVar (ix, sp) in
  IR.EFold ({ fold_coll = coll; fold_acc_ty = acc_ty; fold_acc_init = initial;
    fold_acc = an; fold_elem = en; fold_index = ix; fold_pred = None;
    fold_body = body (make_row e i) a }, sp)

(** An asset join visits only the assets belonging to the current UTXO.
    This retains bag multiplicity without a transaction-wide Cartesian scan. *)
let assets ~fresh sp ~input output index acc_ty initial body =
  let value = IR.ETxOutProj (IR.OutValueData, output, sp) in
  let policy_row p _ = row ["policy", scalar IR.TBytes (project sp p 0);
    "tokens", scalar (IR.TMap {key=IR.TBytes; value=IR.TInt}) (project sp p 1)] in
  fold ~fresh sp (IR.UserList value) acc_ty initial policy_row (fun p a ->
    let policy = (get sp p "policy").value and tokens = (get sp p "tokens").value in
    let token_row t _ = row ~unordered:true
      [ (if input then "input_idx" else "output_idx"), scalar IR.TInt index;
        "policy_id", scalar IR.TBytes policy;
        "asset_name", scalar IR.TBytes (project sp t 0);
        "qty", scalar IR.TInt (project sp t 1)] in
    IR.EIf (bin sp IR.Eq policy (IR.EBytes (Bytes.empty, sp)), a,
      fold ~fresh sp (IR.UserList tokens) acc_ty a token_row body, sp))

let rec scan ~fresh ~purpose sp name acc_ty initial body =
  if singleton name then body (singleton_row ~purpose sp name) initial else
  match name with
  | "tx_outputs" -> fold ~fresh sp IR.TxOutputs acc_ty initial (output_row sp) body
  | "tx_inputs" -> fold ~fresh sp IR.TxInputs acc_ty initial (input_row sp) body
  | "tx_reference_inputs" -> fold ~fresh sp IR.TxRefInputs acc_ty initial (fun e i -> {(input_row sp e i) with source=Some "tx_reference_inputs"}) body
  | "tx_signatories" -> fold ~fresh sp IR.TxSignatories acc_ty initial
      (fun e i -> row ["idx", scalar IR.TInt i; "pkh", scalar IR.TBytes e]) body
  | "tx_mint" ->
      let mint_ty = IR.TRecord { name="CardaQLMint"; constr_tag=0; arity=IR.Exact_arity;
        fields=["policy_id",IR.TBytes; "asset_name",IR.TBytes; "qty",IR.TInt] } in
      fold ~fresh sp IR.TxMintFlattened acc_ty initial (fun e _ ->
        let e = decode sp mint_ty e in
        row ~unordered:true ["policy_id", scalar IR.TBytes (project sp e 0);
          "asset_name", scalar IR.TBytes (project sp e 1); "qty", scalar IR.TInt (project sp e 2)]) body
  | "tx_output_assets" | "tx_input_assets" ->
      let input = name = "tx_input_assets" in
      scan ~fresh ~purpose sp (if input then "tx_inputs" else "tx_outputs") acc_ty initial
        (fun r a -> assets ~fresh sp ~input (Option.get r.output) (get sp r "idx").value acc_ty a body)
  | "tx_withdrawals" -> fold ~fresh sp IR.TxWithdrawals acc_ty initial
      (fun e _ -> row ~unordered:true (credential sp (project sp e 0) @
        ["amount", scalar IR.TInt (project sp e 1)])) body
  | "tx_certs" -> fold ~fresh sp IR.TxCerts acc_ty initial (cert_row sp) body
  | "tx_proposals" -> fold ~fresh sp IR.TxProposals acc_ty initial (proposal_row sp) body
  | "tx_datums" -> fold ~fresh sp IR.TxDatums acc_ty initial
      (fun e _ -> row ~unordered:true ["datum_hash", scalar IR.THash32 (project sp e 0);
        "datum_data", scalar IR.TOpaqueData (project sp e 1)]) body
  | "tx_redeemers" -> fold ~fresh sp IR.TxRedeemers acc_ty initial
      (fun e _ -> let p = project sp e 0 in
        row ~unordered:true ["purpose_tag", scalar IR.TInt (tag sp p);
          "purpose_ref", scalar IR.TOpaqueData (field sp p 0);
          "redeemer_data", scalar IR.TOpaqueData (project sp e 1)]) body
  | "tx_votes" -> fold ~fresh sp IR.TxVotes acc_ty initial
      (fun e _ -> row ~unordered:true ["voter", scalar IR.TOpaqueData (project sp e 0);
        "votes", scalar (IR.TMap {key=IR.TOpaqueData; value=IR.TOpaqueData}) (project sp e 1)])
      (fun r a -> let v = (get sp r "voter").value and votes = (get sp r "votes").value in
        fold ~fresh sp (IR.UserList votes) acc_ty a
          (fun e _ -> let action = project sp e 0 in
            row ~unordered:true (voter sp v @
              ["gov_action_tx_id", scalar IR.THash32 (dfield sp IR.THash32 action 0);
               "gov_action_idx", scalar IR.TInt (dfield sp IR.TInt action 1);
               "vote", scalar IR.TInt (tag sp (project sp e 1))])) body)
  | _ ->
      let msg, help = suggest ~kind:"virtual relation" ~name known_relations in
      fail ?help sp msg
