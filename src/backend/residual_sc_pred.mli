(** Wave-6 residual SC predicates (observational BE-009).

    - [eval_signer_member]: full list membership (Z-walk), not head-only
    - [eval_value_paid_to_ge]: address-filtered output lovelace sum (Z-fold)
    - Aliases [eval_signer_head_eq] / [eval_first_out_paid_ge] keep old names *)

(** Compile-only residual SC (no eval) for FE surface → residual routing. *)
val compile_signer_member :
  ?residual_mode:Backend_artifacts.residual_mode ->
  pkh:string ->
  unit ->
  Compile.compile_outcome

val compile_validity_lower_ok :
  ?residual_mode:Backend_artifacts.residual_mode ->
  deadline:int ->
  unit ->
  Compile.compile_outcome

val compile_value_paid_to_ge :
  ?residual_mode:Backend_artifacts.residual_mode ->
  addr:string ->
  need:int ->
  unit ->
  Compile.compile_outcome

val eval_validity_lower_ok :
  deadline:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val eval_vault_deadline_eq :
  deadline:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

(** Accept iff [pkh] appears anywhere in TxInfo.signatories. *)
val eval_signer_member :
  pkh:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val eval_signer_head_eq :
  pkh:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t
(** Alias of [eval_signer_member]. *)

(** Accept iff sum of lovelace on outputs paid to [addr] ≥ [need]. *)
val eval_value_paid_to_ge :
  addr:string ->
  need:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val eval_first_out_paid_ge :
  addr:string ->
  need:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t
(** Alias of [eval_value_paid_to_ge]. *)

(** W8 vault S3 claim legs (three residual CEK programs). *)
type vault_s3_claim_legs = {
  signer : Compile.compile_outcome * Eval_reference.t;
  validity : Compile.compile_outcome * Eval_reference.t;
  paid : Compile.compile_outcome * Eval_reference.t;
}

(** Compose residual SC claim: signer membership ∧ validity lower ∧
    valuePaidTo ≥ min_payout. [addr] defaults to [beneficiary]. *)
val eval_vault_s3_claim :
  beneficiary:string ->
  deadline:int ->
  min_payout:int ->
  ?addr:string ->
  Cabol_uplc.Uplc_ast.data ->
  vault_s3_claim_legs

val vault_s3_claim_ok : vault_s3_claim_legs -> bool

(** Residual custodian signature (cancel path). *)
val eval_vault_s3_cancel :
  custodian:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

(** W8-004 stamp from a residual SC compile outcome. *)
val residual_sc_stamp : Compile.compile_outcome -> string
