(** Strict ledger walks for the enrolled four-language contract routes.

    The private immutable profile is fixed by RB-01. Callers cannot construct
    an alternative profile, and strict constructors have no optional maximum.
    Legacy optional/unbounded constructors in [Residual_sc_fragment] remain
    available for compatibility and teaching; they do not qualify a route. *)

open Residual_sc_fragment

type bounds = private {
  max_signatories : int;
  max_outputs : int;
  max_inputs : int;
  max_policies : int;
}

val bounds : bounds
(** The approved S=8, O=8, I=64, P=64 profile. *)

val purpose_shapes : (Cabol_kernel.Script_context.purpose * int * int) list
(** All six kernel purposes, canonical constructor tags and exact arities,
    derived from the shared ledger descriptors. *)

val signer_present :
  bounds:bounds ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

val signer_present_bound :
  bounds:bounds ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

val signer_present_in_context :
  bounds:bounds ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  success:fragment ->
  unit ->
  (fragment, error) result

val signer_present_bound_in_context :
  bounds:bounds ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  unit ->
  (fragment, error) result

val bounded_authorized_signer_count_at_least :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  authorized:bytes list ->
  threshold:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val bounded_authorized_signer_count_at_least_in_context :
  bounds:bounds ->
  context:decoded_context ->
  authorized:bytes list ->
  threshold:int ->
  loop_site:site ->
  membership_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val bounded_value_paid_to_at_least :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  beneficiary_credential:bytes ->
  minimum:int ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val bounded_value_paid_to_at_least_bound :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  beneficiary_var:string ->
  minimum_var:string ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val bounded_value_paid_to_at_least_in_context :
  bounds:bounds ->
  context:decoded_context ->
  beneficiary_credential:bytes ->
  minimum:int ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val bounded_value_paid_to_at_least_bound_in_context :
  bounds:bounds ->
  context:decoded_context ->
  beneficiary_var:string ->
  minimum_var:string ->
  loop_site:site ->
  projection_site:site ->
  filter_site:site ->
  sum_site:site ->
  threshold_site:site ->
  overflow_site:site ->
  reject:string ->
  overflow_reject:string ->
  success:fragment ->
  (fragment, error) result

val minting_authority_input_spent :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  tx_id:bytes ->
  index:int ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

val minting_exactly_one_token :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  success:fragment ->
  (fragment, error) result

