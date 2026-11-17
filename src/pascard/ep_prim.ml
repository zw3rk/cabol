(* EP-PASCARD — the M4 primitive table.

   The PlutusV3 unit routines ([SignedBy], [StartsAtOrAfter],
   [ValuePaidToAtLeast], [Sha256], [RewardCredIs], [Sha256Of]) bottom out
   here: each routine's
   [primitive name(args)] linkage names one entry, and the checker
   resolves the linkage arguments against the unit's types
   ([Ep_schema]). The legs themselves ([Ep_lower]) are the prim
   implementations, fed schema numbers from the unit. *)

type prim =
  | Signatories_member
  | Interval_lower
  | Interval_lower_strict
  | Value_paid_to_at_least
  | Mints_exactly_one
  | Authority_spent
  | Sha256_preimage
  | Reward_cred_is
  | Sha256_of
  | Threshold_count
  | Mints_asset_at_least
  | Mints_asset_exactly
  | Spends_asset_at_least
  | Output_pays_asset_at_least
  | Asset_paid_to_at_least
  | Own_hash_is
  | Withdraws_from
  | Withdraws_at_least
  | Ends_before
  | Ends_at_or_before
  | Output_pays_lovelace_at_least
  | Cert_kind_is
  | Cert_cred_is
  | Voter_kind_is
  | Voter_cred_is
  | Proposal_action_is
  | Proposal_deposit_at_least

let of_name name =
  match String.lowercase_ascii name with
  | "signatories_member" -> Some Signatories_member
  | "interval_lower" -> Some Interval_lower
  | "interval_lower_strict" -> Some Interval_lower_strict
  | "value_paid_to_at_least" -> Some Value_paid_to_at_least
  | "mints_exactly_one" -> Some Mints_exactly_one
  | "authority_spent" -> Some Authority_spent
  | "sha256" -> Some Sha256_preimage
  | "reward_cred_is" -> Some Reward_cred_is
  | "sha256_of" -> Some Sha256_of
  | "threshold_count" -> Some Threshold_count
  | "mints_asset_at_least" -> Some Mints_asset_at_least
  | "mints_asset_exactly" -> Some Mints_asset_exactly
  | "spends_asset_at_least" -> Some Spends_asset_at_least
  | "output_pays_asset_at_least" -> Some Output_pays_asset_at_least
  | "asset_paid_to_at_least" -> Some Asset_paid_to_at_least
  | "own_hash_is" -> Some Own_hash_is
  | "withdraws_from" -> Some Withdraws_from
  | "withdraws_at_least" -> Some Withdraws_at_least
  | "ends_before" -> Some Ends_before
  | "ends_at_or_before" -> Some Ends_at_or_before
  | "output_pays_lovelace_at_least" -> Some Output_pays_lovelace_at_least
  | "cert_kind_is" -> Some Cert_kind_is
  | "cert_cred_is" -> Some Cert_cred_is
  | "voter_kind_is" -> Some Voter_kind_is
  | "voter_cred_is" -> Some Voter_cred_is
  | "proposal_action_is" -> Some Proposal_action_is
  | "proposal_deposit_at_least" -> Some Proposal_deposit_at_least
  | _ -> None

let name = function
  | Signatories_member -> "signatories_member"
  | Interval_lower -> "interval_lower"
  | Interval_lower_strict -> "interval_lower_strict"
  | Value_paid_to_at_least -> "value_paid_to_at_least"
  | Mints_exactly_one -> "mints_exactly_one"
  | Authority_spent -> "authority_spent"
  | Sha256_preimage -> "sha256"
  | Reward_cred_is -> "reward_cred_is"
  | Sha256_of -> "sha256_of"
  | Threshold_count -> "threshold_count"
  | Mints_asset_at_least -> "mints_asset_at_least"
  | Mints_asset_exactly -> "mints_asset_exactly"
  | Spends_asset_at_least -> "spends_asset_at_least"
  | Output_pays_asset_at_least -> "output_pays_asset_at_least"
  | Asset_paid_to_at_least -> "asset_paid_to_at_least"
  | Own_hash_is -> "own_hash_is"
  | Withdraws_from -> "withdraws_from"
  | Withdraws_at_least -> "withdraws_at_least"
  | Ends_before -> "ends_before"
  | Ends_at_or_before -> "ends_at_or_before"
  | Output_pays_lovelace_at_least -> "output_pays_lovelace_at_least"
  | Cert_kind_is -> "cert_kind_is"
  | Cert_cred_is -> "cert_cred_is"
  | Voter_kind_is -> "voter_kind_is"
  | Voter_cred_is -> "voter_cred_is"
  | Proposal_action_is -> "proposal_action_is"
  | Proposal_deposit_at_least -> "proposal_deposit_at_least"

let known_names =
  [
    "signatories_member";
    "interval_lower";
    "interval_lower_strict";
    "value_paid_to_at_least";
    "mints_exactly_one";
    "authority_spent";
    "sha256";
    "reward_cred_is";
    "sha256_of";
    "threshold_count";
    "mints_asset_at_least";
    "mints_asset_exactly";
    "spends_asset_at_least";
    "output_pays_asset_at_least";
    "asset_paid_to_at_least";
    "own_hash_is";
    "withdraws_from";
    "withdraws_at_least";
    "ends_before";
    "ends_at_or_before";
    "output_pays_lovelace_at_least";
    "cert_kind_is";
    "cert_cred_is";
    "voter_kind_is";
    "voter_cred_is";
    "proposal_action_is";
    "proposal_deposit_at_least";
  ]

(* Linkage arguments: [signatories_member(field)] names the TxInfo
   field holding the signatory list; [interval_lower(field, closed)]
   names the TxInfo field holding the validity range and the closure
   case that is the closed bound; [value_paid_to_at_least(field)]
   names the TxInfo field holding the outputs list;
   [mints_exactly_one(field)] names the TxInfo field holding the mint
   Value; [authority_spent(field)] names the TxInfo field holding the
   inputs list; [sha256()] names no field — the walk projects only
   the redeemer out of the context (the slot is fixed by schema
   resolution, not by linkage), so there is no TxInfo slot to
   validate; [reward_cred_is()] likewise names no field — the walk
   projects only the ScriptInfo credential out of the context.
   Both interval linkages name the range field and the
   closure case that is the closed bound; the strict one compares
   strictly; [threshold_count(field)] names the TxInfo field the
   gate reads (the bounded authorized-signer walk projects the
   signatories itself from the context, like the mint walks);
   [mints_asset_at_least(field)] names the TxInfo field holding the
   mint Value (the asset walk projects that slot);
   [mints_asset_exactly(field)] names the same slot for the exact
   read; [spends_asset_at_least(field)] names the TxInfo field
   holding the inputs list (the input-side walk scans that slot);
   [output_pays_asset_at_least(field)] names the TxInfo field
   holding the outputs list (the per-output existence walk scans
   that slot); [asset_paid_to_at_least(field)] names the same slot
   (the every-output sum walk scans it); [own_hash_is(field)] names
   the TxInfo field holding the inputs list (the own-credential walk
   resolves the ScriptInfo reference against that slot);
   [withdraws_from(field)] and [withdraws_at_least(field)] name the
   TxInfo field holding the withdrawals map (the withdrawals walks
   scan that slot); [ends_before(field)] and [ends_at_or_before(field)]
   name the TxInfo field holding the validity range (the upper-bound
   fence walks project that slot);
   [output_pays_lovelace_at_least(field)] names the TxInfo field
   holding the outputs list (the lovelace existence walk scans that
   slot); the six governance legs name no field — each walk projects
   only the ScriptInfo subject (certificate, voter, proposal
   procedure) out of the context (the slot is fixed by schema
   resolution), so the empty linkage validates by arity alone, like
   [reward_cred_is()]. *)
let linkage_arity = function
  | Signatories_member -> 1
  | Interval_lower -> 2
  | Interval_lower_strict -> 2
  | Value_paid_to_at_least -> 1
  | Mints_exactly_one -> 1
  | Authority_spent -> 1
  | Sha256_preimage -> 0
  | Reward_cred_is -> 0
  | Sha256_of -> 0
  | Threshold_count -> 1
  | Mints_asset_at_least -> 1
  | Mints_asset_exactly -> 1
  | Spends_asset_at_least -> 1
  | Output_pays_asset_at_least -> 1
  | Asset_paid_to_at_least -> 1
  | Own_hash_is -> 1
  | Withdraws_from -> 1
  | Withdraws_at_least -> 1
  | Ends_before -> 1
  | Ends_at_or_before -> 1
  | Output_pays_lovelace_at_least -> 1
  | Cert_kind_is -> 0
  | Cert_cred_is -> 0
  | Voter_kind_is -> 0
  | Voter_cred_is -> 0
  | Proposal_action_is -> 0
  | Proposal_deposit_at_least -> 0

(* Call operands: the context-side value first, the key or bound
   second; the strict interval leg takes the same operands as the
   closed one; the value leg takes the beneficiary and the minimum; the
   mint legs take just the transaction (exactly-one) or the
   transaction plus the authority TxId and index; the sha256 leg takes
   the transaction and the expected digest; the reward-credential leg
   takes the script info and the expected credential; the sha256_of
   leg takes the transaction, the explicit preimage, and the expected
   digest; the threshold-count leg takes the transaction, the
   signatory-scan bound, the threshold, and the three authorized
   keys; the asset-mint leg takes the transaction, the currency
   symbol, the token name, and the bound; the exact leg takes the
   same operands with a quantity; the input-side spends leg takes
   the transaction, the currency symbol, the token name, and the
   bound; the output-side pays leg takes the transaction, the paid
   party, the currency symbol, the token name, and the bound; the
   every-output sum leg takes the same operands; the own-hash leg
   takes the transaction and the expected credential; the
   withdrawals-from leg takes the transaction and the stake
   credential; the withdrawals-at-least leg takes the transaction,
   the stake credential, and the minimum; the upper-bound fence legs
   take the transaction and the bound; the lovelace-pays leg takes
   the transaction, the paid party, and the minimum; the governance
   kind legs take the transaction and the constructor tag; the
   credential legs take the transaction and the expected governing
   key; the deposit leg takes the transaction and the minimum. *)
let call_arity = function
  | Signatories_member -> 2
  | Interval_lower -> 2
  | Interval_lower_strict -> 2
  | Value_paid_to_at_least -> 3
  | Mints_exactly_one -> 1
  | Authority_spent -> 3
  | Mints_asset_at_least -> 4
  | Mints_asset_exactly -> 4
  | Spends_asset_at_least -> 4
  | Output_pays_asset_at_least -> 5
  | Asset_paid_to_at_least -> 5
  | Own_hash_is -> 2
  | Withdraws_from -> 2
  | Withdraws_at_least -> 3
  | Ends_before -> 2
  | Ends_at_or_before -> 2
  | Output_pays_lovelace_at_least -> 3
  | Cert_kind_is -> 2
  | Cert_cred_is -> 2
  | Voter_kind_is -> 2
  | Voter_cred_is -> 2
  | Proposal_action_is -> 2
  | Proposal_deposit_at_least -> 2
  | Sha256_preimage -> 2
  | Reward_cred_is -> 2
  | Sha256_of -> 3
  | Threshold_count -> 6
