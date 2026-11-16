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
CABOL theorem `APPENDED-BYTE-OPERANDS-ACCEPT`.

Source-level statement:
  OUTPUTS AT SCRIPT-HASH FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH) CONTAINING ASSET FUNCTION APPEND-BYTESTRING("bb", FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) FUNCTION APPEND-BYTESTRING("cc", BENEFICIARY-PKH) COUNT 1 AND OUTPUTS AT SCRIPT-HASH "abcd" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION APPEND-BYTESTRING(BENEFICIARY-PKH, "ee")) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION APPEND-BYTESTRING("ff", BENEFICIARY-PKH) THEN SCRIPT ACCEPTS

Expanded lowered obligation:
  forall (ctx : ScriptContext),
    (match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False) ->
    (match ctx.scriptContextRedeemer with | Data.Constr 0 _ => True | _ => False) ->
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
    cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__bb___function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) (cabolTokenName_function_append_bytestring__cc___beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->
    cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_append_bytestring_beneficiary_pkh___ee___ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->
    cabolTxSignedBy (cabolPubKeyHash_function_append_bytestring__ff___beneficiary_pkh_ ctx) ctx ->
    isSuccessful (applied_blaster_append_bytestring_function_theorem_test.prop ctx) := by
-/
theorem appended_byte_operands_accept :
  forall (ctx : ScriptContext),
    cabolBlasterDiagnostic_appended_byte_operands_accept_obligation (isSuccessful (applied_blaster_append_bytestring_function_theorem_test.prop ctx)) ctx := by
  intro ctx
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_obligation
  intro hHypotheses
  have hValidContext :
      cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses_valid_context ctx hHypotheses
  have hSourceHypotheses :
      cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses_source_hypotheses ctx hHypotheses
  have hValidContext1 :
      (match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False) :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_1 ctx hValidContext
  have hValidContext2 :
      (match ctx.scriptContextRedeemer with | Data.Constr 0 _ => True | _ => False) :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_2 ctx hValidContext
  have hValidContext3 :
      (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_3 ctx hValidContext
  have hValidContext4 :
      cabolCurrentRedeemerPresent ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_4 ctx hValidContext
  have hValidContext5 :
      cabolHasTxInputs ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_5 ctx hValidContext
  have hValidContext6 :
      cabolPositiveFee ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_6 ctx hValidContext
  have hValidContext7 :
      cabolSpendingInputDatumValid ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_7 ctx hValidContext
  have hValidContext8 :
      cabolSpendingOwnInputPresent ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_8 ctx hValidContext
  have hValidContext9 :
      cabolValidDatumMap ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_9 ctx hValidContext
  have hValidContext10 :
      cabolValidInputs ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_10 ctx hValidContext
  have hValidContext11 :
      cabolValidMintValue ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_11 ctx hValidContext
  have hValidContext12 :
      cabolValidOutputs ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_12 ctx hValidContext
  have hValidContext13 :
      cabolValidRedeemerMap ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_13 ctx hValidContext
  have hValidContext14 :
      cabolValidReferenceInputs ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_14 ctx hValidContext
  have hValidContext15 :
      cabolValidScriptInfo ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_15 ctx hValidContext
  have hValidContext16 :
      cabolValidSignatories ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_16 ctx hValidContext
  have hValidContext17 :
      cabolValidTreasuryAmount ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_17 ctx hValidContext
  have hValidContext18 :
      cabolValidTreasuryDonation ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_18 ctx hValidContext
  have hValidContext19 :
      cabolValidTxRange ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_19 ctx hValidContext
  have hValidContext20 :
      cabolValidVoterMap ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_20 ctx hValidContext
  have hValidContext21 :
      cabolValidWithdrawals ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_21 ctx hValidContext
  have hSource1 :
      cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__bb___function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) (cabolTokenName_function_append_bytestring__cc___beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypothesis_1 ctx hSourceHypotheses
  have hSource1Eq :=
    cabolIntegerEquals_eq _ _ hSource1
  have hSource2 :
      cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_append_bytestring_beneficiary_pkh___ee___ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypothesis_2 ctx hSourceHypotheses
  have hSource2Eq :=
    cabolIntegerEquals_eq _ _ hSource2
  have hSource3 :
      cabolTxSignedBy (cabolPubKeyHash_function_append_bytestring__ff___beneficiary_pkh_ ctx) ctx :=
    cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypothesis_3 ctx hSourceHypotheses
  clear hHypotheses hValidContext hSourceHypotheses
  -- Projection lemmas replace the older fully-expanded proof shape:
  -- unfold cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses
  -- unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context
  -- unfold cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses
  -- dsimp must tolerate already-simple goals and blaster must not run with no
  -- goals after dsimp closes one: split the closers so a closed goal succeeds
  -- vacuously while blaster failures still propagate.
  all_goals
    unfold cabolBlasterDiagnostic_appended_byte_operands_accept_goal
    try dsimp
  all_goals
    blaster (timeout: 30)

