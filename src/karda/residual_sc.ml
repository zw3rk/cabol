(** W8-001/003: Karda residual SC + vector-identity wrappers → [Residual_sc_pred].

    Vector spirit: membership [IN SIGNERS], paid fold [+/PAID], validity
    [VALID-LOWER]. SCHEMA/TABLE dual-parse remains for tabular residual.
    JOIN/GROUP BY are not residual product. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference

let language_id = "karda"

let eval_signer_member = R.eval_signer_member

(* Vector: pkh in signers residual membership. *)
let eval_in_signers = R.eval_signer_member

let eval_validity_lower_ok = R.eval_validity_lower_ok
let eval_valid_lower = R.eval_validity_lower_ok

let eval_value_paid_to_ge = R.eval_value_paid_to_ge

(* Vector: +/ (outputs'val) * (addr = target) residual sum. *)
let eval_paid_fold = R.eval_value_paid_to_ge
let eval_vault_s3_claim = R.eval_vault_s3_claim
let vault_s3_claim_ok = R.vault_s3_claim_ok
let compile_vault_s3_claim = R.compile_vault_s3_claim
let eval_vault_s3_claim_composite = R.eval_vault_s3_claim_composite
let compile_vault_s3_cancel = R.compile_vault_s3_cancel
let eval_vault_s3_cancel = R.eval_vault_s3_cancel
let residual_sc_stamp = R.residual_sc_stamp

let cli_stamp_of_outcome (out : Cabol_backend.Compile.compile_outcome) : string =
  match out.artifacts with
  | None -> Arts.cli_stamp_of_option None
  | Some a -> Arts.cli_stamp_of_option a.residual_mode

let is_unit_success = Eval.is_unit_success
let is_failure = Eval.is_failure
