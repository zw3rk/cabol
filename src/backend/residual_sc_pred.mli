(** Wave-6 residual SC predicates (observational BE-009).

    - [eval_signer_member]: full list membership (Z-walk), not head-only
    - [eval_value_paid_to_ge]: address-filtered output lovelace sum (Z-fold)
    - Aliases [eval_signer_head_eq] / [eval_first_out_paid_ge] keep old names *)

(** The empty conjunction: constrain nothing and halt on unit.

    This is the residual behind an FC00 always-accept route. It imposes no
    condition of its own. It is not unconditional, though: like every other
    ScriptContext-consuming route here it goes through {!compile_program}, so
    it still enforces the S-02 purpose gate and refuses a ScriptContext whose
    ScriptInfo is not Spending. The on-chain program produces the outcome,
    rather than the host folding a boolean into a constant. *)
val compile_accept_all :
  ?residual_mode:Backend_artifacts.residual_mode ->
  unit ->
  Compile.compile_outcome

(** [compile_accept_all] with an explicit optimization request for this call. *)
val compile_accept_all_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  unit ->
  Compile.compile_outcome

(** Compile-only residual SC (no eval) for FE surface → residual routing. *)
val compile_signer_member :
  ?residual_mode:Backend_artifacts.residual_mode ->
  pkh:string ->
  unit ->
  Compile.compile_outcome

(** [compile_signer_member] with an explicit optimization request for this call. *)
val compile_signer_member_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  pkh:string ->
  unit ->
  Compile.compile_outcome

(** W11-B N-of-M: count authorized pkhs present in signatories ≥ threshold.

    [authorized] must be non-empty and contain only non-empty,
    non-whitespace-only, distinct signer strings. [threshold] must satisfy
    [1 <= threshold <= M], where [M] is the number of authorized signers.
    Both public APIs reject invalid arguments by raising [Invalid_argument]
    with an actionable message, before compilation or evaluation. *)
val compile_signer_count_ge :
  ?residual_mode:Backend_artifacts.residual_mode ->
  authorized:string list ->
  threshold:int ->
  unit ->
  Compile.compile_outcome

(** [compile_signer_count_ge] with an explicit optimization request for this call. *)
val compile_signer_count_ge_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  authorized:string list ->
  threshold:int ->
  unit ->
  Compile.compile_outcome

val eval_signer_count_ge :
  authorized:string list ->
  threshold:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

(** W11-B multipath vesting claim (ben signed ∧ validity ≥ deadline). *)
val compile_vesting_claim :
  ?residual_mode:Backend_artifacts.residual_mode ->
  beneficiary:string ->
  deadline:int ->
  unit ->
  Compile.compile_outcome

(** [compile_vesting_claim] with an explicit optimization request for this call. *)
val compile_vesting_claim_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  beneficiary:string ->
  deadline:int ->
  unit ->
  Compile.compile_outcome

val eval_vesting_claim :
  beneficiary:string ->
  deadline:int ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

(** W11-B multipath vesting refund/cancel (custodian signed). *)
val compile_vesting_refund :
  ?residual_mode:Backend_artifacts.residual_mode ->
  custodian:string ->
  unit ->
  Compile.compile_outcome

(** [compile_vesting_refund] with an explicit optimization request for this call. *)
val compile_vesting_refund_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  custodian:string ->
  unit ->
  Compile.compile_outcome

val eval_vesting_refund :
  custodian:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

val compile_validity_lower_ok :
  ?residual_mode:Backend_artifacts.residual_mode ->
  deadline:int ->
  unit ->
  Compile.compile_outcome

(** [compile_validity_lower_ok] with an explicit optimization request for this call. *)
val compile_validity_lower_ok_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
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

(** [compile_value_paid_to_ge] with an explicit optimization request for this call. *)
val compile_value_paid_to_ge_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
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

(** W8 vault S3 claim legs (three residual CEK programs — multi-blob observational). *)
type vault_s3_claim_legs = {
  signer : Compile.compile_outcome * Eval_reference.t;
  validity : Compile.compile_outcome * Eval_reference.t;
  paid : Compile.compile_outcome * Eval_reference.t;
}

(** Multi-blob observational compose (host ∧ of three residual evals).
    Prefer [eval_vault_s3_claim_composite] for single residual UPLC product. *)
val eval_vault_s3_claim :
  beneficiary:string ->
  deadline:int ->
  min_payout:int ->
  ?addr:string ->
  Cabol_uplc.Uplc_ast.data ->
  vault_s3_claim_legs

val vault_s3_claim_ok : vault_s3_claim_legs -> bool

(** W9-001: single residual UPLC claim (signer ∧ validity ∧ valuePaidTo).
    [addr] defaults to [beneficiary]. Stamps [residual_mode = Residual]. *)
val compile_vault_s3_claim :
  ?residual_mode:Backend_artifacts.residual_mode ->
  beneficiary:string ->
  deadline:int ->
  min_payout:int ->
  ?addr:string ->
  unit ->
  Compile.compile_outcome

(** [compile_vault_s3_claim] with an explicit optimization request for this call. *)
val compile_vault_s3_claim_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  beneficiary:string ->
  deadline:int ->
  min_payout:int ->
  ?addr:string ->
  unit ->
  Compile.compile_outcome

val eval_vault_s3_claim_composite :
  beneficiary:string ->
  deadline:int ->
  min_payout:int ->
  ?addr:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

(** Minting legs: one-shot mint (FC04), optionally with an authority input.

    Exposed so a frontend's structured route can reach a minting policy.
    Declares [Script_context.Minting]; at least one of [mint_one] and
    [authority] must be given. *)
val compile_minting_legs :
  ?residual_mode:Backend_artifacts.residual_mode ->
  ?scope_name:string ->
  ?accept_site:string ->
  ?mint_site:string ->
  ?authority_site:string ->
  ?max_policies:int ->
  ?mint_one:bool ->
  ?authority:string * int ->
  unit ->
  Compile.compile_outcome

(** [compile_minting_legs] with an explicit optimization request for this call. *)
val compile_minting_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  ?scope_name:string ->
  ?accept_site:string ->
  ?mint_site:string ->
  ?authority_site:string ->
  ?max_policies:int ->
  ?mint_one:bool ->
  ?authority:string * int ->
  unit ->
  Compile.compile_outcome

(** Redeemer legs: message equality (FC02) or sha256 preimage (FC06),
    optionally conjoined with signer membership.

    Exposed so a frontend's structured route can reach a redeemer policy. The
    only path before this was through a residual line scanner, which left every
    redeemer cell below L2 (L2-D001). Exactly one of [message] and [digest]
    must be given. *)
val compile_redeemer_legs :
  ?residual_mode:Backend_artifacts.residual_mode ->
  ?scope_name:string ->
  ?accept_site:string ->
  ?signer_site:string ->
  ?message_site:string ->
  ?digest_site:string ->
  ?message:string ->
  ?digest:bytes ->
  ?signers:string list ->
  unit ->
  Compile.compile_outcome

(** [compile_redeemer_legs] with an explicit optimization request for this call. *)
val compile_redeemer_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  ?scope_name:string ->
  ?accept_site:string ->
  ?signer_site:string ->
  ?message_site:string ->
  ?digest_site:string ->
  ?message:string ->
  ?digest:bytes ->
  ?signers:string list ->
  unit ->
  Compile.compile_outcome

(** FE multi-leg router: signers (∧) / validity / paid → one residual UPLC.
    [signers] is the multi-signer And (W11-D011). [?signer] is single-signer sugar. *)
val compile_residual_sc_legs :
  ?residual_mode:Backend_artifacts.residual_mode ->
  ?signer:string ->
  ?signers:string list ->
  ?deadline:int ->
  ?paid:string * int ->
  unit ->
  Compile.compile_outcome

(** [compile_residual_sc_legs] with an explicit optimization request for this call. *)
val compile_residual_sc_legs_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  ?signer:string ->
  ?signers:string list ->
  ?deadline:int ->
  ?paid:string * int ->
  unit ->
  Compile.compile_outcome

(** W9-003: residual cancel compile (custodian signer membership). *)
val compile_vault_s3_cancel :
  ?residual_mode:Backend_artifacts.residual_mode ->
  custodian:string ->
  unit ->
  Compile.compile_outcome

(** [compile_vault_s3_cancel] with an explicit optimization request for this call. *)
val compile_vault_s3_cancel_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?residual_mode:Backend_artifacts.residual_mode ->
  custodian:string ->
  unit ->
  Compile.compile_outcome

(** Residual custodian signature (cancel path). *)
val eval_vault_s3_cancel :
  custodian:string ->
  Cabol_uplc.Uplc_ast.data ->
  Compile.compile_outcome * Eval_reference.t

(** W8-004 stamp from a residual SC compile outcome. *)
val residual_sc_stamp : Compile.compile_outcome -> string
