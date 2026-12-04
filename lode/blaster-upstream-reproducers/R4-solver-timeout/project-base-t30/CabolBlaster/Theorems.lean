import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

-- Large finite cap (not 0): bank-00-class residual elaborations can exceed
-- a fixed 2M heartbeats, but unlimited (0) hangs without a wall-clock watchdog.
set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)
open PlutusCore.UPLC.Utils

/--
CABOL theorem `THRESHOLD-SIGNATURES-PREDICATE-IMPLIES-ACCEPTS`.

Source-level statement:
  TRANSACTION SIGNED BY SIGNER-0, SIGNER-1, SIGNER-2 AT LEAST 2 THEN SCRIPT ACCEPTS

Expanded lowered obligation:
  forall (ctx : ScriptContext),
    (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->
    cabolCurrentRedeemerPresent ctx ->
    cabolHasTxInputs ctx ->
    cabolPositiveFee ctx ->
    cabolSpendingInputDatumValid ctx ->
    cabolSpendingOwnInputPresent ctx ->
    cabolValidDatumMap ctx ->
    cabolValidInputs ctx ->
    cabolValidMintValue ctx ->
    cabolValidOutputs ctx ->
    cabolValidRedeemerMap ctx ->
    cabolValidReferenceInputs ctx ->
    cabolValidScriptInfo ctx ->
    cabolValidSignatories ctx ->
    cabolValidTreasuryAmount ctx ->
    cabolValidTreasuryDonation ctx ->
    cabolValidTxRange ctx ->
    cabolValidVoterMap ctx ->
    cabolValidWithdrawals ctx ->
    cabolIntegerAtLeast (cabolTransactionSignedByCount [(cabolPubKeyHash_signer_0 ctx), (cabolPubKeyHash_signer_1 ctx), (cabolPubKeyHash_signer_2 ctx)] ctx.scriptContextTxInfo) (2) ->
    isSuccessful (applied_blaster_threshold_signatures_predicate_accepts_theorem_test.prop ctx) := by
-/
theorem threshold_signatures_predicate_implies_accepts :
  forall (ctx : ScriptContext),
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_threshold_signatures_predicate_accepts_theorem_test.prop ctx)) ctx := by
  intro ctx
  unfold cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_obligation
  intro hHypotheses
  have hValidContext :
      cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_hypotheses_valid_context ctx hHypotheses
  have hSourceHypotheses :
      cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_source_hypotheses ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_hypotheses_source_hypotheses ctx hHypotheses
  have hValidContext1 :
      (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_1 ctx hValidContext
  have hValidContext2 :
      cabolCurrentRedeemerPresent ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_2 ctx hValidContext
  have hValidContext3 :
      cabolHasTxInputs ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_3 ctx hValidContext
  have hValidContext4 :
      cabolPositiveFee ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_4 ctx hValidContext
  have hValidContext5 :
      cabolSpendingInputDatumValid ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_5 ctx hValidContext
  have hValidContext6 :
      cabolSpendingOwnInputPresent ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_6 ctx hValidContext
  have hValidContext7 :
      cabolValidDatumMap ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_7 ctx hValidContext
  have hValidContext8 :
      cabolValidInputs ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_8 ctx hValidContext
  have hValidContext9 :
      cabolValidMintValue ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_9 ctx hValidContext
  have hValidContext10 :
      cabolValidOutputs ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_10 ctx hValidContext
  have hValidContext11 :
      cabolValidRedeemerMap ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_11 ctx hValidContext
  have hValidContext12 :
      cabolValidReferenceInputs ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_12 ctx hValidContext
  have hValidContext13 :
      cabolValidScriptInfo ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_13 ctx hValidContext
  have hValidContext14 :
      cabolValidSignatories ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_14 ctx hValidContext
  have hValidContext15 :
      cabolValidTreasuryAmount ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_15 ctx hValidContext
  have hValidContext16 :
      cabolValidTreasuryDonation ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_16 ctx hValidContext
  have hValidContext17 :
      cabolValidTxRange ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_17 ctx hValidContext
  have hValidContext18 :
      cabolValidVoterMap ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_18 ctx hValidContext
  have hValidContext19 :
      cabolValidWithdrawals ctx :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context_hypothesis_19 ctx hValidContext
  have hSource1 :
      cabolIntegerAtLeast (cabolTransactionSignedByCount [(cabolPubKeyHash_signer_0 ctx), (cabolPubKeyHash_signer_1 ctx), (cabolPubKeyHash_signer_2 ctx)] ctx.scriptContextTxInfo) (2) :=
    cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_source_hypothesis_1 ctx hSourceHypotheses
  clear hHypotheses hValidContext hSourceHypotheses
  -- Projection lemmas replace the older fully-expanded proof shape:
  -- unfold cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_hypotheses
  -- unfold cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_valid_context
  -- unfold cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_source_hypotheses
  -- dsimp must tolerate already-simple goals and blaster must not run with no
  -- goals after dsimp closes one: split the closers so a closed goal succeeds
  -- vacuously while blaster failures still propagate.
  all_goals
    unfold cabolBlasterDiagnostic_threshold_signatures_predicate_implies_accepts_goal
    try dsimp
  all_goals
    blaster (timeout: 30)

