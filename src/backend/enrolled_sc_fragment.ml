(** Enrolled contract walks. Constructors do not apply a list maximum. *)
module F = Residual_sc_fragment
module K = Cabol_kernel.Script_context

type bounds = {
  max_signatories : int;
  max_outputs : int;
  max_inputs : int;
  max_policies : int;
}

(* Retained so existing callers that read the record still typecheck.
   Constructors ignore these numbers: a walk reads the whole list. *)
let bounds =
  { max_signatories = 8; max_outputs = 8; max_inputs = 64; max_policies = 64 }

let purpose_shapes =
  List.map
    (fun (v : Cabol_common.Ledger_v3.variant_def) ->
      match K.purpose_of_script_info_tag v.variant_tag with
      | Some purpose -> (purpose, K.script_info_tag purpose, List.length v.variant_fields)
      | None -> invalid_arg "enrolled route: unknown kernel ScriptInfo purpose")
    Cabol_common.Ledger_v3.script_info

(* Pass each optional maximum as [None]. [None] is the unbounded
   walk: the list is read until it is null. The [_d2] entry points take an
   explicit mandatory [~d2_checks] (pass
   [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]);
   the base entry points fix [d2_checks] to [false]. *)
let signer_present_d2 ~bounds:_ ~overflow_site:_ ~overflow_reject:_ ~scope ~context_var ~pkh ~site ~reject ~d2_checks ~success =
  F.signer_present_d2 ~scope ~context_var ~pkh ~site ~reject ~d2_checks ~success

let signer_present ~bounds:_ ~overflow_site:_ ~overflow_reject:_ =
  F.signer_present

let signer_present_bound_d2 ~bounds:_ ~overflow_site:_ ~overflow_reject:_
    ~scope ~context_var ~pkh_var ~site ~reject ~d2_checks ~success =
  F.signer_present_bound_d2 ~scope ~context_var ~pkh_var ~site ~reject ~d2_checks
    ~success

let signer_present_bound ~bounds:_ ~overflow_site:_ ~overflow_reject:_ =
  F.signer_present_bound

let signer_present_in_context_d2 ~bounds:_ ?overflow_site ?overflow_reject ~context
    ~pkh ~site ~reject ~d2_checks ~success () =
  F.signer_present_in_context_d2 ?overflow_site ?overflow_reject ~context ~pkh
    ~site ~reject ~d2_checks ~success ()

let signer_present_in_context ~bounds:_ ?overflow_site ?overflow_reject ~context
    ~pkh ~site ~reject ~success () =
  F.signer_present_in_context ?overflow_site ?overflow_reject ~context ~pkh
    ~site ~reject ~success ()

let signer_present_bound_in_context_d2 ~bounds:_ ?overflow_site ?overflow_reject
    ~context ~pkh_var ~site ~reject ~d2_checks ~success () =
  F.signer_present_bound_in_context_d2 ?overflow_site ?overflow_reject ~context
    ~pkh_var ~site ~reject ~d2_checks ~success ()

let signer_present_bound_in_context ~bounds:_ ?overflow_site ?overflow_reject
    ~context ~pkh_var ~site ~reject ~success () =
  F.signer_present_bound_in_context ?overflow_site ?overflow_reject ~context
    ~pkh_var ~site ~reject ~success ()

let bounded_authorized_signer_count_at_least_d2 ~bounds:_ ~scope ~context_var
    ~authorized ~threshold ~loop_site ~membership_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~d2_checks ~success =
  F.bounded_authorized_signer_count_at_least_d2 ~scope ~context_var ~authorized
    ~threshold ?max_signatories:None ~loop_site ~membership_site ~sum_site
    ~threshold_site ~overflow_site ~reject ~overflow_reject ~d2_checks ~success

let bounded_authorized_signer_count_at_least ~bounds:_ ~scope ~context_var
    ~authorized ~threshold ~loop_site ~membership_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~success =
  F.bounded_authorized_signer_count_at_least ~scope ~context_var ~authorized
    ~threshold ?max_signatories:None ~loop_site ~membership_site ~sum_site
    ~threshold_site ~overflow_site ~reject ~overflow_reject ~success

let bounded_authorized_signer_count_at_least_in_context_d2 ~bounds:_ ~context
    ~authorized ~threshold ~loop_site ~membership_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~d2_checks ~success =
  F.bounded_authorized_signer_count_at_least_in_context_d2 ~context ~authorized
    ~threshold ?max_signatories:None ~loop_site ~membership_site ~sum_site
    ~threshold_site ~overflow_site ~reject ~overflow_reject ~d2_checks ~success

let bounded_authorized_signer_count_at_least_in_context ~bounds:_ ~context
    ~authorized ~threshold ~loop_site ~membership_site ~sum_site ~threshold_site
    ~overflow_site ~reject ~overflow_reject ~success =
  F.bounded_authorized_signer_count_at_least_in_context ~context ~authorized
    ~threshold ?max_signatories:None ~loop_site ~membership_site ~sum_site
    ~threshold_site ~overflow_site ~reject ~overflow_reject ~success

let bounded_value_paid_to_at_least_d2 ~bounds:_ ~scope ~context_var
    ~beneficiary_credential ~minimum ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject
    ~d2_checks ~success =
  F.bounded_value_paid_to_at_least_d2 ~scope ~context_var ~beneficiary_credential
    ~minimum ?max_outputs:None ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject
    ~d2_checks ~success

let bounded_value_paid_to_at_least ~bounds:_ ~scope ~context_var
    ~beneficiary_credential ~minimum ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success =
  F.bounded_value_paid_to_at_least ~scope ~context_var ~beneficiary_credential
    ~minimum ?max_outputs:None ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject
    ~success

let bounded_value_paid_to_at_least_bound_d2 ~bounds:_ ~scope ~context_var
    ~beneficiary_var ~minimum_var ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject
    ~d2_checks ~success =
  F.bounded_value_paid_to_at_least_bound_d2 ~scope ~context_var ~beneficiary_var
    ~minimum_var ?max_outputs:None ?ti_fields_var:None ~loop_site
    ~projection_site ~filter_site ~sum_site ~threshold_site ~overflow_site
    ~reject ~overflow_reject ?fail_term:None ~d2_checks ~success

let bounded_value_paid_to_at_least_bound ~bounds:_ ~scope ~context_var
    ~beneficiary_var ~minimum_var ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success =
  (* Envelope sharing stays off on the enrolled path: pin the optional so
     this wrapper keeps its interface and every existing caller is
     bit-identical. *)
  F.bounded_value_paid_to_at_least_bound ~scope ~context_var ~beneficiary_var
    ~minimum_var ?max_outputs:None ?ti_fields_var:None ~loop_site
    ~projection_site ~filter_site ~sum_site ~threshold_site ~overflow_site
    ~reject ~overflow_reject ?fail_term:None ~success

let bounded_value_paid_to_at_least_in_context ~bounds:_ ~context
    ~beneficiary_credential ~minimum ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success =
  F.bounded_value_paid_to_at_least_in_context ~context ~beneficiary_credential
    ~minimum ?max_outputs:None ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success

let bounded_value_paid_to_at_least_in_context_d2 ~bounds:_ ~context
    ~beneficiary_credential ~minimum ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject
    ~d2_checks ~success =
  F.bounded_value_paid_to_at_least_in_context_d2 ~context
    ~beneficiary_credential ~minimum ?max_outputs:None ~loop_site
    ~projection_site ~filter_site ~sum_site ~threshold_site ~overflow_site
    ~reject ~overflow_reject ~d2_checks ~success

let bounded_value_paid_to_at_least_bound_in_context ~bounds:_ ~context
    ~beneficiary_var ~minimum_var ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success =
  F.bounded_value_paid_to_at_least_bound_in_context ~context ~beneficiary_var
    ~minimum_var ?max_outputs:None ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject ~success

let bounded_value_paid_to_at_least_bound_in_context_d2 ~bounds:_ ~context
    ~beneficiary_var ~minimum_var ~loop_site ~projection_site ~filter_site
    ~sum_site ~threshold_site ~overflow_site ~reject ~overflow_reject
    ~d2_checks ~success =
  F.bounded_value_paid_to_at_least_bound_in_context_d2 ~context
    ~beneficiary_var ~minimum_var ?max_outputs:None ~loop_site
    ~projection_site ~filter_site ~sum_site ~threshold_site ~overflow_site
    ~reject ~overflow_reject ~d2_checks ~success

let minting_authority_input_spent_d2 ~bounds:_ ~scope ~context_var ~tx_id ~index
    ~site ~reject ~d2_checks ~success =
  F.minting_authority_input_spent_d2 ~scope ~context_var ~tx_id ~index
    ?max_inputs:None ?ti_fields_var:None ~site ~reject ?fail_term:None
    ~d2_checks ~success

let minting_authority_input_spent ~bounds:_ ~scope ~context_var ~tx_id ~index
    ~site ~reject ~success =
  F.minting_authority_input_spent ~scope ~context_var ~tx_id ~index
    ?max_inputs:None ?ti_fields_var:None ~site ~reject ?fail_term:None
    ~success

let minting_exactly_one_token_d2 ~bounds:_ ~scope ~context_var ~site ~reject
    ~d2_checks ~success =
  F.minting_exactly_one_token_d2 ~scope ~context_var ?max_policies:None
    ?ti_fields_var:None ~site ~reject ?fail_term:None ~d2_checks ~success

let minting_exactly_one_token ~bounds:_ ~scope ~context_var ~site ~reject
    ~success =
  F.minting_exactly_one_token ~scope ~context_var ?max_policies:None
    ?ti_fields_var:None ~site ~reject ?fail_term:None ~success
