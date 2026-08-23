(** Plutus V3 ScriptContext constructor tags and field indices. *)

module ScriptContext : sig
  val constr_tag : int
  val txinfo_idx : int
  val redeemer_idx : int
  val script_info_idx : int
end

module TxInfo : sig
  val constr_tag : int
  val inputs : int
  val reference_inputs : int
  val outputs : int
  val fee : int
  val mint : int
  val tx_certs : int
  val wdrl : int
  val valid_range : int
  val signatories : int
  val redeemers : int
  val datums : int
  val tx_id : int
  val votes : int
  val proposal_procedures : int
  val current_treasury_amount : int
  val treasury_donation : int
end

val txinfo_field_of_name : string -> int option

module ScriptInfo : sig
  val minting_tag : int
  val spending_tag : int
  val rewarding_tag : int
  val certifying_tag : int
  val voting_tag : int
  val proposing_tag : int

  module Spending : sig
    val tx_out_ref_idx : int
    val maybe_datum_idx : int
  end

  module Minting : sig
    val currency_symbol_idx : int
  end

  module Rewarding : sig
    val credential_idx : int
  end

  module Certifying : sig
    val index_idx : int
    val certificate_idx : int
  end

  module Voting : sig
    val voter_idx : int
  end

  module Proposing : sig
    val index_idx : int
    val procedure_idx : int
  end
end

module Interval : sig
  val constr_tag : int
  val lower_bound_idx : int
  val upper_bound_idx : int

  module Bound : sig
    val constr_tag : int
    val extended_idx : int
    val closure_idx : int
  end

  module Extended : sig
    val neg_inf_tag : int
    val finite_tag : int
    val pos_inf_tag : int
    val finite_value_idx : int
  end
end

module Maybe : sig
  val just_tag : int
  val nothing_tag : int
  val just_value_idx : int
end

module TxOut : sig
  val constr_tag : int
  val address : int
  val value : int
  val datum : int
  val reference_script : int
end

module OutputDatum : sig
  val no_datum_tag : int
  val datum_hash_tag : int
  val inline_datum_tag : int
  val datum_value_idx : int
end

val field_access_depth : 'a -> 'a
val txinfo_field_is_map : int -> bool
val txinfo_field_is_nested_map : int -> bool
