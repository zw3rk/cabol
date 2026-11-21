(** Strict ledger walks for the enrolled four-language contract routes.

    Constructors do not apply a list maximum. A walk reads the whole list, so
    a transaction is never rejected because a signatory, output, input, or
    minting-policy list is long. An author-chosen cap is an explicit argument
    of the matching constructor in [Residual_sc_fragment].

    [bounds] is retained so existing callers keep typechecking. Constructors
    ignore it. *)

open Residual_sc_fragment

type bounds = private {
  max_signatories : int;
  max_outputs : int;
  max_inputs : int;
  max_policies : int;
}

val bounds : bounds
(** Historical profile constants. Constructors do not apply them. *)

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

(** [signer_present_d2] is [signer_present] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_d2 :
  bounds:bounds ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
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

(** [signer_present_bound_d2] is [signer_present_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_bound_d2 :
  bounds:bounds ->
  overflow_site:site ->
  overflow_reject:string ->
  scope:scope ->
  context_var:string ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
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

(** [signer_present_in_context_d2] is [signer_present_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_in_context_d2 :
  bounds:bounds ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh:bytes ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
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

(** [signer_present_bound_in_context_d2] is [signer_present_bound_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val signer_present_bound_in_context_d2 :
  bounds:bounds ->
  ?overflow_site:site ->
  ?overflow_reject:string ->
  context:decoded_context ->
  pkh_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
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

(** [bounded_authorized_signer_count_at_least_d2] is [bounded_authorized_signer_count_at_least] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_authorized_signer_count_at_least_d2 :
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
  d2_checks:bool ->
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

(** [bounded_authorized_signer_count_at_least_in_context_d2] is [bounded_authorized_signer_count_at_least_in_context] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_authorized_signer_count_at_least_in_context_d2 :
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
  d2_checks:bool ->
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

(** [bounded_value_paid_to_at_least_d2] is [bounded_value_paid_to_at_least] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_value_paid_to_at_least_d2 :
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
  d2_checks:bool ->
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

(** [bounded_value_paid_to_at_least_bound_d2] is [bounded_value_paid_to_at_least_bound] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val bounded_value_paid_to_at_least_bound_d2 :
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
  d2_checks:bool ->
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

val bounded_value_paid_to_at_least_in_context_d2 :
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
  d2_checks:bool ->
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

val bounded_value_paid_to_at_least_bound_in_context_d2 :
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
  d2_checks:bool ->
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

(** [minting_authority_input_spent_d2] is [minting_authority_input_spent] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val minting_authority_input_spent_d2 :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  tx_id:bytes ->
  index:int ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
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

(** [minting_exactly_one_token_d2] is [minting_exactly_one_token] with an explicit mandatory [~d2_checks] argument: pass [Cabol_common.Check_policy.d2_checks_wanted requested_optimization]. The base entry point fixes [d2_checks] to [false]. *)
val minting_exactly_one_token_d2 :
  bounds:bounds ->
  scope:scope ->
  context_var:string ->
  site:site ->
  reject:string ->
  d2_checks:bool ->
  success:fragment ->
  (fragment, error) result
