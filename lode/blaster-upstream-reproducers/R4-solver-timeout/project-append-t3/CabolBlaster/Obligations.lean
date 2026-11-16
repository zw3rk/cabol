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

/-- Valid ledger and script-context assumptions for CABOL theorem `APPENDED-BYTE-OPERANDS-ACCEPT`. -/
def cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context (ctx : ScriptContext) : Prop :=
  ((match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False))
  /\ ((match ctx.scriptContextRedeemer with | Data.Constr 0 _ => True | _ => False))
  /\ ((match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False))
  /\ (cabolCurrentRedeemerPresent ctx)
  /\ (cabolHasTxInputs ctx)
  /\ (cabolPositiveFee ctx)
  /\ (cabolSpendingInputDatumValid ctx)
  /\ (cabolSpendingOwnInputPresent ctx)
  /\ (cabolValidDatumMap ctx)
  /\ (cabolValidInputs ctx)
  /\ (cabolValidMintValue ctx)
  /\ (cabolValidOutputs ctx)
  /\ (cabolValidRedeemerMap ctx)
  /\ (cabolValidReferenceInputs ctx)
  /\ (cabolValidScriptInfo ctx)
  /\ (cabolValidSignatories ctx)
  /\ (cabolValidTreasuryAmount ctx)
  /\ (cabolValidTreasuryDonation ctx)
  /\ (cabolValidTxRange ctx)
  /\ (cabolValidVoterMap ctx)
  /\ (cabolValidWithdrawals ctx)

/-- Source-level antecedents for CABOL theorem `APPENDED-BYTE-OPERANDS-ACCEPT`. -/
def cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses (ctx : ScriptContext) : Prop :=
  (cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__bb___function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) (cabolTokenName_function_append_bytestring__cc___beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1))
  /\ (cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_append_bytestring_beneficiary_pkh___ee___ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1))
  /\ (cabolTxSignedBy (cabolPubKeyHash_function_append_bytestring__ff___beneficiary_pkh_ ctx) ctx)

/-- Combined hypotheses for CABOL theorem `APPENDED-BYTE-OPERANDS-ACCEPT`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses (ctx : ScriptContext) : Prop :=
  (cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx)
  /\ (cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses ctx)

/-- Goal for CABOL theorem `APPENDED-BYTE-OPERANDS-ACCEPT`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_appended_byte_operands_accept_goal (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  let _ := ctx; scriptAccepts

/-- Full CABOL theorem `APPENDED-BYTE-OPERANDS-ACCEPT`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_appended_byte_operands_accept_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses ctx -> cabolBlasterDiagnostic_appended_byte_operands_accept_goal scriptAccepts ctx

theorem cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses_valid_context (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses ctx -> cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses at h
  exact h.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses_source_hypotheses (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses ctx -> cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_hypotheses at h
  exact h.right


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_1 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> (match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False) := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_2 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> (match ctx.scriptContextRedeemer with | Data.Constr 0 _ => True | _ => False) := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_3 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_4 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolCurrentRedeemerPresent ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_5 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolHasTxInputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_6 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolPositiveFee ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_7 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolSpendingInputDatumValid ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_8 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolSpendingOwnInputPresent ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_9 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidDatumMap ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_10 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidInputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_11 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidMintValue ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_12 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidOutputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_13 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidRedeemerMap ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_14 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidReferenceInputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_15 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidScriptInfo ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_16 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidSignatories ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_17 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidTreasuryAmount ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_18 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidTreasuryDonation ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_19 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidTxRange ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_20 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidVoterMap ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context_hypothesis_21 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context ctx -> cabolValidWithdrawals ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypothesis_1 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses ctx -> cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__bb___function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) (cabolTokenName_function_append_bytestring__cc___beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses at h
  exact h.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypothesis_2 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses ctx -> cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_append_bytestring_beneficiary_pkh___ee___ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses at h
  exact h.right.left


theorem cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypothesis_3 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses ctx -> cabolTxSignedBy (cabolPubKeyHash_function_append_bytestring__ff___beneficiary_pkh_ ctx) ctx := by
  intro h
  unfold cabolBlasterDiagnostic_appended_byte_operands_accept_source_hypotheses at h
  exact h.right.right


