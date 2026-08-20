(** KERN-003 — Plutus V3 ScriptContext surface (implementation).

    Layout numbers are re-exported from [Cabol_common.Plutus_v3] (wrap,
    not rewrite). Purpose-typed Data decoding is intentionally stubbed. *)

module P = Cabol_common.Plutus_v3

type purpose =
  | Spending
  | Minting
  | Rewarding
  | Certifying
  | Voting
  | Proposing

let purpose_of_variant_name name =
  match Cabol_common.Ledger_v3.variant_ci name with
  | None -> None
  | Some v -> (
      match v.Cabol_common.Ledger_v3.variant_name with
      | "Minting" -> Some Minting
      | "Spending" -> Some Spending
      | "Rewarding" -> Some Rewarding
      | "Certifying" -> Some Certifying
      | "Voting" -> Some Voting
      | "Proposing" -> Some Proposing
      | _ -> None)

let script_info_tag = function
  | Minting -> P.ScriptInfo.minting_tag
  | Spending -> P.ScriptInfo.spending_tag
  | Rewarding -> P.ScriptInfo.rewarding_tag
  | Certifying -> P.ScriptInfo.certifying_tag
  | Voting -> P.ScriptInfo.voting_tag
  | Proposing -> P.ScriptInfo.proposing_tag

let purpose_of_script_info_tag tag =
  if tag = P.ScriptInfo.minting_tag then Some Minting
  else if tag = P.ScriptInfo.spending_tag then Some Spending
  else if tag = P.ScriptInfo.rewarding_tag then Some Rewarding
  else if tag = P.ScriptInfo.certifying_tag then Some Certifying
  else if tag = P.ScriptInfo.voting_tag then Some Voting
  else if tag = P.ScriptInfo.proposing_tag then Some Proposing
  else None

let purpose_to_string = function
  | Spending -> "Spending"
  | Minting -> "Minting"
  | Rewarding -> "Rewarding"
  | Certifying -> "Certifying"
  | Voting -> "Voting"
  | Proposing -> "Proposing"

(* Case-insensitive inverse of [purpose_to_string]. Compare on the
   lowercased string so ["spending"], ["SPENDING"], ["Spending"] all
   resolve to [Spending]; no aliases. *)
let purpose_of_string s =
  match String.lowercase_ascii s with
  | "spending" -> Some Spending
  | "minting" -> Some Minting
  | "rewarding" -> Some Rewarding
  | "certifying" -> Some Certifying
  | "voting" -> Some Voting
  | "proposing" -> Some Proposing
  | _ -> None

let purpose_equal a b =
  match (a, b) with
  | Spending, Spending
  | Minting, Minting
  | Rewarding, Rewarding
  | Certifying, Certifying
  | Voting, Voting
  | Proposing, Proposing ->
      true
  | ( Spending
    | Minting
    | Rewarding
    | Certifying
    | Voting
    | Proposing ),
    _ ->
      false

module Layout = struct
  module ScriptContext = struct
    let constr_tag = P.ScriptContext.constr_tag
    let txinfo_idx = P.ScriptContext.txinfo_idx
    let redeemer_idx = P.ScriptContext.redeemer_idx
    let script_info_idx = P.ScriptContext.script_info_idx
  end

  module TxInfo = struct
    let constr_tag = P.TxInfo.constr_tag
    let inputs = P.TxInfo.inputs
    let reference_inputs = P.TxInfo.reference_inputs
    let outputs = P.TxInfo.outputs
    let fee = P.TxInfo.fee
    let mint = P.TxInfo.mint
    let tx_certs = P.TxInfo.tx_certs
    let wdrl = P.TxInfo.wdrl
    let valid_range = P.TxInfo.valid_range
    let signatories = P.TxInfo.signatories
    let redeemers = P.TxInfo.redeemers
    let datums = P.TxInfo.datums
    let tx_id = P.TxInfo.tx_id
    let votes = P.TxInfo.votes
    let proposal_procedures = P.TxInfo.proposal_procedures
    let current_treasury_amount = P.TxInfo.current_treasury_amount
    let treasury_donation = P.TxInfo.treasury_donation
  end

  module ScriptInfo = struct
    let minting_tag = P.ScriptInfo.minting_tag
    let spending_tag = P.ScriptInfo.spending_tag
    let rewarding_tag = P.ScriptInfo.rewarding_tag
    let certifying_tag = P.ScriptInfo.certifying_tag
    let voting_tag = P.ScriptInfo.voting_tag
    let proposing_tag = P.ScriptInfo.proposing_tag

    module Spending = struct
      let tx_out_ref_idx = P.ScriptInfo.Spending.tx_out_ref_idx
      let maybe_datum_idx = P.ScriptInfo.Spending.maybe_datum_idx
    end

    module Minting = struct
      let currency_symbol_idx = P.ScriptInfo.Minting.currency_symbol_idx
    end
  end

  module Maybe = struct
    let just_tag = P.Maybe.just_tag
    let nothing_tag = P.Maybe.nothing_tag
    let just_value_idx = P.Maybe.just_value_idx
  end

  module TxOut = struct
    let constr_tag = P.TxOut.constr_tag
    let address = P.TxOut.address
    let value = P.TxOut.value
    let datum = P.TxOut.datum
    let reference_script = P.TxOut.reference_script
  end

  module OutputDatum = struct
    let no_datum_tag = P.OutputDatum.no_datum_tag
    let datum_hash_tag = P.OutputDatum.datum_hash_tag
    let inline_datum_tag = P.OutputDatum.inline_datum_tag
    let datum_value_idx = P.OutputDatum.datum_value_idx
  end

  module Interval = struct
    let constr_tag = P.Interval.constr_tag
    let lower_bound_idx = P.Interval.lower_bound_idx
    let upper_bound_idx = P.Interval.upper_bound_idx

    module Bound = struct
      let constr_tag = P.Interval.Bound.constr_tag
      let extended_idx = P.Interval.Bound.extended_idx
      let closure_idx = P.Interval.Bound.closure_idx
    end

    module Extended = struct
      let neg_inf_tag = P.Interval.Extended.neg_inf_tag
      let finite_tag = P.Interval.Extended.finite_tag
      let pos_inf_tag = P.Interval.Extended.pos_inf_tag
      let finite_value_idx = P.Interval.Extended.finite_value_idx
    end
  end

  let txinfo_field_is_map = P.txinfo_field_is_map
  let txinfo_field_is_nested_map = P.txinfo_field_is_nested_map
  let txinfo_field_of_name = P.txinfo_field_of_name
end

type t = { purpose : purpose }

let make_stub purpose = { purpose }
let purpose t = t.purpose

let spending_tx_out_ref_idx = Layout.ScriptInfo.Spending.tx_out_ref_idx
let spending_maybe_datum_idx = Layout.ScriptInfo.Spending.maybe_datum_idx

let spending_out_ref_field t =
  match t.purpose with
  | Spending -> Ok spending_tx_out_ref_idx
  | other ->
      Error
        ("spending_out_ref_field: expected Spending, got "
        ^ purpose_to_string other)

let spending_maybe_datum_field t =
  match t.purpose with
  | Spending -> Ok spending_maybe_datum_idx
  | other ->
      Error
        ("spending_maybe_datum_field: expected Spending, got "
        ^ purpose_to_string other)
