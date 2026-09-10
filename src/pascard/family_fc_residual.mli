(** Family FC05/FC06 Constr+datum residual fragment builders (parsed-plan only). *)

module F = Cabol_backend.Residual_sc_fragment
module S = Surface_ast

type family_spans = {
  case_span : S.span;
  claim_label : S.span;
  cancel_or_refund_label : S.span;
  claim_signer : S.span;
  claim_second : S.span;
  claim_third : S.span option;
  claim_terminal : S.span;
  other_signer : S.span;
  other_validity : S.span option;
  other_terminal : S.span;
  projection : S.span;
}

type fc05_family_plan = {
  context_name : string;
  claim_tag : int;
  cancel_tag : int;
  (** Frozen FC05 ABI Constr 0 [beneficiary, custodian, deadline, minimum].
      Indices come from Datum field names, not from predicate roles. *)
  claim_signer_index : int;
  claim_deadline_index : int;
  claim_paid_index : int;
  claim_minimum_index : int;
  cancel_signer_index : int;
  spans : family_spans;
}

type fc06_family_plan = {
  context_name : string;
  claim_tag : int;
  refund_tag : int;
  (** Frozen FC06 ABI Constr 0 [seller, buyer, hashlock, deadline]. *)
  claim_buyer_index : int;
  claim_hashlock_index : int;
  refund_seller_index : int;
  refund_deadline_index : int;
  spans : family_spans;
}

val build_fc05_fragment :
  scope:F.scope -> fc05_family_plan -> (F.fragment, F.error) result

val build_fc06_fragment :
  scope:F.scope -> fc06_family_plan -> (F.fragment, F.error) result
