(** RB-01 enrolled route profile; see the interface for its fixed boundary. *)
module F = Residual_sc_fragment
module K = Cabol_kernel.Script_context

type bounds = {
  max_signatories : int;
  max_outputs : int;
  max_inputs : int;
  max_policies : int;
}

let bounds =
  { max_signatories = 8; max_outputs = 8; max_inputs = 64; max_policies = 64 }

let purpose_shapes =
  List.map
    (fun (v : Cabol_common.Ledger_v3.variant_def) ->
      match K.purpose_of_script_info_tag v.variant_tag with
      | Some purpose -> (purpose, K.script_info_tag purpose, List.length v.variant_fields)
      | None -> invalid_arg "enrolled route: unknown kernel ScriptInfo purpose")
    Cabol_common.Ledger_v3.script_info

(* Partial application fixes each required limit before the caller supplies
   source operands. No enrolled constructor can omit or override its bound. *)
let signer_present ~bounds =
  F.signer_present_with_max ~max_signatories:bounds.max_signatories

let signer_present_bound ~bounds =
  F.signer_present_bound_with_max ~max_signatories:bounds.max_signatories

let signer_present_in_context ~bounds =
  F.signer_present_in_context ~max_signatories:bounds.max_signatories

let signer_present_bound_in_context ~bounds =
  F.signer_present_bound_in_context ~max_signatories:bounds.max_signatories

let bounded_authorized_signer_count_at_least ~bounds =
  F.bounded_authorized_signer_count_at_least ~max_signatories:bounds.max_signatories

let bounded_authorized_signer_count_at_least_in_context ~bounds =
  F.bounded_authorized_signer_count_at_least_in_context ~max_signatories:bounds.max_signatories

let bounded_value_paid_to_at_least ~bounds =
  F.bounded_value_paid_to_at_least ~max_outputs:bounds.max_outputs

let bounded_value_paid_to_at_least_bound ~bounds =
  F.bounded_value_paid_to_at_least_bound ~max_outputs:bounds.max_outputs

let bounded_value_paid_to_at_least_in_context ~bounds =
  F.bounded_value_paid_to_at_least_in_context ~max_outputs:bounds.max_outputs

let bounded_value_paid_to_at_least_bound_in_context ~bounds =
  F.bounded_value_paid_to_at_least_bound_in_context ~max_outputs:bounds.max_outputs

let minting_authority_input_spent ~bounds =
  F.minting_authority_input_spent ~max_inputs:bounds.max_inputs

let minting_exactly_one_token ~bounds =
  F.minting_exactly_one_token ~max_policies:bounds.max_policies

