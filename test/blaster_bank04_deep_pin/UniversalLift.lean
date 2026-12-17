import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Theorems
import CabolBlaster.PinSpec
import CabolBlaster.Spec

/-!
# Bank-04 universal lift (OCCURS-2 hybrid residual) — GOAL I2
-/

set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

def bank04_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer × Integer :=
  ( cabolInteger_forged_account_balance_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
  , cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx )

def bank04_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank04_leaves_of ctx
  bank04DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx

/-- Shape: valid_context ∧ structure source hyps without final model conjunct. -/
def bank04_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_forged_account_can_drain_bank_valid_context ctx ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[1]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData.txInInfoResolved) /\ (true = cabolOutputInlineDatumFieldEquals 0 (cabolData_forged_account_balance_of_bank_redeemer ctx) inputData.txInInfoResolved)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[0]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData) /\ lovelaceOf outputData.txOutValue = (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[0]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData.txInInfoResolved) /\ lovelaceOf inputData.txInInfoResolved.txOutValue = (cabolInteger_bank_lovelace_before_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData1))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[1]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData) /\ (true = cabolOutputInlineDatumFieldEquals 0 (Data.I 0) outputData)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))) \/ ((false = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx))) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData1 && lovelaceOf outputData1.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))))))

attribute [local irreducible] applied_bank_04_lifecycle_forged_account_defect.prop

theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_forged_account_can_drain_bank_hypotheses ctx) :
    bank04_shape_obs ctx := by
  have hValid :=
    cabolBlasterDiagnostic_forged_account_can_drain_bank_hypotheses_valid_context ctx h
  have hSrc :=
    cabolBlasterDiagnostic_forged_account_can_drain_bank_hypotheses_source_hypotheses ctx h
  unfold bank04_shape_obs
  unfold cabolBlasterDiagnostic_forged_account_can_drain_bank_source_hypotheses at hSrc
  refine ⟨hValid, ?_⟩
  obtain ⟨a1, r1⟩ := hSrc
  obtain ⟨a2, r2⟩ := r1
  obtain ⟨a3, r3⟩ := r2
  obtain ⟨a4, r4⟩ := r3
  obtain ⟨a5, r5⟩ := r4
  obtain ⟨a6, r6⟩ := r5
  obtain ⟨a7, r7⟩ := r6
  obtain ⟨a8, r8⟩ := r7
  obtain ⟨a9, _model⟩ := r8
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9⟩

private def bank04_cons_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_forged_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
    ctx

theorem bank04_cons_expr_eq (ctx : ScriptContext) :
    bank04_cons_expr ctx =
      cabolInteger_forged_account_balance_of_bank_redeemer ctx +
        (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
          cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) := by
  simp only [bank04_cons_expr,
    cabolInteger_function_add_integer_forged_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
    PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger]
  rfl

theorem bank04_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop (bank04_pin_of ctx))) :
    let L := bank04_leaves_of ctx
    L.1 + (L.2.2.1 - L.2.1) = 0 := by
  let L := bank04_leaves_of ctx
  have hPin' :
      isSuccessful
        (applied_bank_04_lifecycle_forged_account_defect.prop
          (bank04DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx)) := by
    simpa [bank04_pin_of, bank04_leaves_of] using hPin
  exact bank04_pin_success_to_model L.1 L.2.1 L.2.2.1 L.2.2.2 ctx hPin'

theorem bank04_model_to_source_tail
    (ctx : ScriptContext)
    (hModel :
      cabolInteger_forged_account_balance_of_bank_redeemer ctx +
          (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
            cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) =
        0) :
    cabolIntegerEquals (0) (bank04_cons_expr ctx) := by
  have hexpr := bank04_cons_expr_eq ctx
  have hEq' : bank04_cons_expr ctx = 0 := by
    rw [hexpr, hModel]
  unfold cabolIntegerEquals cabolBoolHolds
  rw [hEq']
  simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]

theorem bank04_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank04_shape_obs ctx)
    (hTail : cabolIntegerEquals (0) (bank04_cons_expr ctx)) :
    cabolBlasterDiagnostic_forged_account_can_drain_bank_source_hypotheses ctx := by
  unfold bank04_shape_obs at hShape
  unfold cabolBlasterDiagnostic_forged_account_can_drain_bank_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, hTail⟩

theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank04_shape_obs ctx)
    (hPin : isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop (bank04_pin_of ctx))) :
    isSuccessful (applied_bank_04_lifecycle_forged_account_defect.prop ctx) := by
  have hModel := bank04_pin_success_to_model_ctx ctx hPin
  have hModel' :
      cabolInteger_forged_account_balance_of_bank_redeemer ctx +
          (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
            cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) =
        0 := by
    simpa [bank04_leaves_of] using hModel
  have hTail := bank04_model_to_source_tail ctx hModel'
  have hSrc := bank04_shape_model_to_source ctx hObs hTail
  have hValid : cabolBlasterDiagnostic_forged_account_can_drain_bank_valid_context ctx :=
    hObs.1
  have hHyps :
      cabolBlasterDiagnostic_forged_account_can_drain_bank_hypotheses ctx :=
    And.intro hValid hSrc
  have hOb := forged_account_can_drain_bank ctx
  unfold cabolBlasterDiagnostic_forged_account_can_drain_bank_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_forged_account_can_drain_bank_goal] using hG

theorem bank04_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_forged_account_can_drain_bank_hypotheses ctx)
    (hPin : isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop (bank04_pin_of ctx))) :
    isSuccessful (applied_bank_04_lifecycle_forged_account_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
