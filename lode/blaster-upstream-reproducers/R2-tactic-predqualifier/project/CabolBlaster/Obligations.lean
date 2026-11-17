import PlutusCore.Data
import CardanoLedgerApi.V3
import CabolBlaster.Spec

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)

-- This module owns the named source-level theorem obligations shared by
-- `Theorems.lean` and `Diagnostics.lean`. It deliberately does not run
-- `#prep_uplc`; expensive UPLC preparation lives in `Prepared.lean`.

/-- Valid ledger and script-context assumptions for CABOL theorem `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS`. -/
def cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context (ctx : ScriptContext) : Prop :=
  ((match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False))
  /\ (cabolSpendingInputDatumValid ctx)
  /\ (cabolSpendingOwnInputPresent ctx)

/-- Source-level antecedents for CABOL theorem `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS`. -/
def cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses (ctx : ScriptContext) : Prop :=
  (cabolTxSignedBy (cabolPubKeyHash_expected_signer ctx) ctx)
  /\ (cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee ctx) ctx)
  /\ (cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount (cabolScriptHash_pool_script ctx) 0 (cabolData_expected_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1))
  /\ (cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount (cabolScriptHash_pool_script ctx) (cabolDatumHash_expected_datum_hash ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1))
  /\ (cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_pool_script ctx) (cabolBytes_asset_policy ctx) (cabolTokenName_asset_name ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1))
  /\ (cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_beneficiary_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1))
  /\ (cabolCurrentRedeemerIs (cabolData_beneficiary_address ctx) ctx)
  /\ (cabolIntegerEquals (cabolConsumedUtxoCount (cabolUtxoRef_expected_utxo ctx) ctx) (1))

/-- Combined hypotheses for CABOL theorem `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses (ctx : ScriptContext) : Prop :=
  (cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context ctx)
  /\ (cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx)

/-- Goal for CABOL theorem `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_external_parameters_imply_accepts_goal (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  let _ := ctx; scriptAccepts

/-- Full CABOL theorem `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_external_parameters_imply_accepts_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses ctx -> cabolBlasterDiagnostic_external_parameters_imply_accepts_goal scriptAccepts ctx

theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses_valid_context (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses ctx -> cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses at h
  exact h.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses_source_hypotheses (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses ctx -> cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_hypotheses at h
  exact h.right


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context_hypothesis_1 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context ctx -> (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context at h
  exact h.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context_hypothesis_2 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context ctx -> cabolSpendingInputDatumValid ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context at h
  exact h.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context_hypothesis_3 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context ctx -> cabolSpendingOwnInputPresent ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_valid_context at h
  exact h.right.right


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_1 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolTxSignedBy (cabolPubKeyHash_expected_signer ctx) ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_2 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee ctx) ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_3 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount (cabolScriptHash_pool_script ctx) 0 (cabolData_expected_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_4 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount (cabolScriptHash_pool_script ctx) (cabolDatumHash_expected_datum_hash ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.right.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_5 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_pool_script ctx) (cabolBytes_asset_policy ctx) (cabolTokenName_asset_name ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.right.right.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_6 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_beneficiary_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_7 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolCurrentRedeemerIs (cabolData_beneficiary_address ctx) ctx := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypothesis_8 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses ctx -> cabolIntegerEquals (cabolConsumedUtxoCount (cabolUtxoRef_expected_utxo ctx) ctx) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_external_parameters_imply_accepts_source_hypotheses at h
  exact h.right.right.right.right.right.right.right


