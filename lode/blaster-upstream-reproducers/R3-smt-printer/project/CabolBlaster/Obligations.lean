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

/-- Valid ledger and script-context assumptions for CABOL theorem `OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS`. -/
def cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context (ctx : ScriptContext) : Prop :=
  ((match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False))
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

/-- Source-level antecedents for CABOL theorem `OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS`. -/
def cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_source_hypotheses (ctx : ScriptContext) : Prop :=
  cabolIntegerEquals (cabolInputsAtAddressLovelaceAtLeastCount (cabolData_owner_address ctx) (3000000) ctx.scriptContextTxInfo.txInfoInputs) (1)

/-- Combined hypotheses for CABOL theorem `OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses (ctx : ScriptContext) : Prop :=
  (cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx)
  /\ (cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_source_hypotheses ctx)

/-- Goal for CABOL theorem `OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_goal (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  let _ := ctx; scriptAccepts

/-- Full CABOL theorem `OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS`, lowered without invoking Blaster. -/
def cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses ctx -> cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_goal scriptAccepts ctx

theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses_valid_context (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses ctx -> cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses at h
  exact h.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses_source_hypotheses (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses ctx -> cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_source_hypotheses ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses at h
  exact h.right


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_1 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> (match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_2 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolCurrentRedeemerPresent ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_3 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolHasTxInputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_4 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolPositiveFee ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_5 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolSpendingInputDatumValid ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_6 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolSpendingOwnInputPresent ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_7 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidDatumMap ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_8 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidInputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_9 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidMintValue ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_10 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidOutputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_11 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidRedeemerMap ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_12 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidReferenceInputs ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_13 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidScriptInfo ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_14 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidSignatories ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_15 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidTreasuryAmount ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_16 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidTreasuryDonation ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_17 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidTxRange ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_18 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidVoterMap ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.left


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context_hypothesis_19 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context ctx -> cabolValidWithdrawals ctx := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_valid_context at h
  exact h.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right.right


theorem cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_source_hypothesis_1 (ctx : ScriptContext) :
  cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_source_hypotheses ctx -> cabolIntegerEquals (cabolInputsAtAddressLovelaceAtLeastCount (cabolData_owner_address ctx) (3000000) ctx.scriptContextTxInfo.txInfoInputs) (1) := by
  intro h
  unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_source_hypotheses at h
  exact h


