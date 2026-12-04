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
CABOL theorem `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS`.

Source-level statement:
  TRANSACTION SIGNED BY EXPECTED-SIGNER AND TRANSACTION FEE IS NOT LESS THAN MIN-FEE AND OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-DATUM COUNT 1 AND OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 AND OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET ASSET-POLICY ASSET-NAME COUNT 1 AND OUTPUTS AT ADDRESS BENEFICIARY-ADDRESS COUNT 1 AND CURRENT-REDEEMER IS BENEFICIARY-ADDRESS AND INPUTS CONTAIN EXPECTED-UTXO COUNT 1 THEN SCRIPT ACCEPTS

Expanded lowered obligation:
  forall (ctx : ScriptContext),
    (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->
    cabolSpendingInputDatumValid ctx ->
    cabolSpendingOwnInputPresent ctx ->
    cabolTxSignedBy (cabolPubKeyHash_expected_signer ctx) ctx ->
    cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee ctx) ctx ->
    cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount (cabolScriptHash_pool_script ctx) 0 (cabolData_expected_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->
    cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount (cabolScriptHash_pool_script ctx) (cabolDatumHash_expected_datum_hash ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->
    cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_pool_script ctx) (cabolBytes_asset_policy ctx) (cabolTokenName_asset_name ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->
    cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_beneficiary_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->
    cabolCurrentRedeemerIs (cabolData_beneficiary_address ctx) ctx ->
    cabolIntegerEquals (cabolConsumedUtxoCount (cabolUtxoRef_expected_utxo ctx) ctx) (1) ->
    isSuccessful (applied_blaster_external_parameters_theorem_test.prop ctx) := by
-/
theorem external_parameters_imply_accepts :
  forall (ctx : ScriptContext),
    cabolBlasterDiagnostic_external_parameters_imply_accepts_obligation (isSuccessful (applied_blaster_external_parameters_theorem_test.prop ctx)) ctx := by
  intro ctx
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_obligation
  intro hHypotheses
  have hValidContext :
      cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses_valid_context ctx hHypotheses
  have hSourceHypotheses :
      cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses_source_hypotheses ctx hHypotheses
  have hValidContext1 :
      (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context_hypothesis_1 ctx hValidContext
  have hValidContext2 :
      cabolSpendingInputDatumValid ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context_hypothesis_2 ctx hValidContext
  have hValidContext3 :
      cabolSpendingOwnInputPresent ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context_hypothesis_3 ctx hValidContext
  have hSource1 :
      cabolTxSignedBy (cabolPubKeyHash_expected_signer ctx) ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_1 ctx hSourceHypotheses
  have hSource2 :
      cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee ctx) ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_2 ctx hSourceHypotheses
  have hSource3 :
      cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount (cabolScriptHash_pool_script ctx) 0 (cabolData_expected_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_3 ctx hSourceHypotheses
  have hSource3Eq :=
    cabolIntegerEquals_eq _ _ hSource3
  have hSource4 :
      cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount (cabolScriptHash_pool_script ctx) (cabolDatumHash_expected_datum_hash ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_4 ctx hSourceHypotheses
  have hSource4Eq :=
    cabolIntegerEquals_eq _ _ hSource4
  have hSource5 :
      cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_pool_script ctx) (cabolBytes_asset_policy ctx) (cabolTokenName_asset_name ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_5 ctx hSourceHypotheses
  have hSource5Eq :=
    cabolIntegerEquals_eq _ _ hSource5
  have hSource6 :
      cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_beneficiary_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_6 ctx hSourceHypotheses
  have hSource6Eq :=
    cabolIntegerEquals_eq _ _ hSource6
  have hSource7 :
      cabolCurrentRedeemerIs (cabolData_beneficiary_address ctx) ctx :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_7 ctx hSourceHypotheses
  have hSource8 :
      cabolIntegerEquals (cabolConsumedUtxoCount (cabolUtxoRef_expected_utxo ctx) ctx) (1) :=
    cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_8 ctx hSourceHypotheses
  have hSource8Eq :=
    cabolIntegerEquals_eq _ _ hSource8
  clear hHypotheses hValidContext hSourceHypotheses
  -- Projection lemmas replace the older fully-expanded proof shape:
  -- unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses
  -- unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context
  -- unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses
  -- dsimp must tolerate already-simple goals and blaster must not run with no
  -- goals after dsimp closes one: split the closers so a closed goal succeeds
  -- vacuously while blaster failures still propagate.
  all_goals
    unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_goal
    try dsimp
  all_goals
    blaster (timeout: 3)

