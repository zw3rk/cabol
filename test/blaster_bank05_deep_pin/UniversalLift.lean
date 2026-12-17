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
# Bank-05 universal lift — GOAL I2

`bank05_shape_obs` is **literally** source_hypotheses with only the final model
conjunct dropped. Derived from product Obligations (input asset-count
conjunct: decoded 28-byte policy, two-entry value scan).
-/
set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

def bank05_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer × Integer :=
  ( cabolInteger_fake_account_balance_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
  , cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx )

def bank05_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank05_leaves_of ctx
  bank05DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx

def bank05_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_fake_config_can_drain_bank_valid_context ctx ∧
    (cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_fake_config_utxo ctx) (1)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_fake_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_fake_account_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_fake_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_fake_account_script inputData1.txInInfoResolved))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[1]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_fake_account_script inputData.txInInfoResolved) /\ ((match inputData.txInInfoResolved.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey2, Data.Map tokenMap2) :: policyRest2 => if ("\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12U") == policyKey2 then (match tokenMap2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (match policyRest2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12U") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) | _ :: policyRest2 => (match policyRest2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12\x12U") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer))) : PlutusCore.Integer.Integer) = (1)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[1]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_fake_account_script inputData.txInInfoResolved) /\ (true = cabolOutputInlineDatumFieldEquals 0 (cabolData_fake_account_balance_of_bank_redeemer ctx) inputData.txInInfoResolved)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[0]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData) /\ lovelaceOf outputData.txOutValue = (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[0]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData.txInInfoResolved) /\ lovelaceOf inputData.txInInfoResolved.txOutValue = (cabolInteger_bank_lovelace_before_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_fake_account_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_fake_account_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_fake_account_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_fake_account_script outputData1))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[1]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_fake_account_script outputData) /\ (true = cabolOutputInlineDatumFieldEquals 0 (Data.I 0) outputData)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))) \/ ((false = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx))) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData1 && lovelaceOf outputData1.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))))))

attribute [local irreducible] applied_bank_05_misconfiguration_fake_config_defect.prop

theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses ctx) :
    bank05_shape_obs ctx := by
  have hValid := cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses_valid_context ctx h
  have hSrc := cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses_source_hypotheses ctx h
  unfold bank05_shape_obs
  unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses at hSrc
  refine ⟨hValid, ?_⟩
  obtain ⟨a1, r1⟩ := hSrc
  obtain ⟨a2, r2⟩ := r1
  obtain ⟨a3, r3⟩ := r2
  obtain ⟨a4, r4⟩ := r3
  obtain ⟨a5, r5⟩ := r4
  obtain ⟨a6, r6⟩ := r5
  obtain ⟨a7, r7⟩ := r6
  obtain ⟨a8, r8⟩ := r7
  obtain ⟨a9, r9⟩ := r8
  obtain ⟨a10, r10⟩ := r9
  obtain ⟨a11, _model⟩ := r10
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11⟩

private def bank05_cons_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
    ctx

theorem bank05_cons_expr_eq (ctx : ScriptContext) :
    bank05_cons_expr ctx =
      cabolInteger_fake_account_balance_of_bank_redeemer ctx +
        (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
          cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) := by
  simp only [bank05_cons_expr,
    cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
    PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger]
  rfl

theorem bank05_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_05_misconfiguration_fake_config_defect.prop (bank05_pin_of ctx))) :
    let L := bank05_leaves_of ctx
    L.1 + (L.2.2.1 - L.2.1) = 0 := by
  let L := bank05_leaves_of ctx
  have hPin' :
      isSuccessful
        (applied_bank_05_misconfiguration_fake_config_defect.prop
          (bank05DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx)) := by
    simpa [bank05_pin_of, bank05_leaves_of] using hPin
  exact bank05_pin_success_to_model L.1 L.2.1 L.2.2.1 L.2.2.2 ctx hPin'

theorem bank05_model_to_source_tail
    (ctx : ScriptContext)
    (hModel :
      cabolInteger_fake_account_balance_of_bank_redeemer ctx +
          (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
            cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) =
        0) :
    (cabolIntegerEquals (0) (cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__ ctx)) := by
  have hexpr := bank05_cons_expr_eq ctx
  have hEq' : bank05_cons_expr ctx = 0 := by
    rw [hexpr, hModel]
  change cabolIntegerEquals (0) (bank05_cons_expr ctx)
  unfold cabolIntegerEquals cabolBoolHolds
  rw [hEq']
  simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]

theorem bank05_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank05_shape_obs ctx)
    (hTail : (cabolIntegerEquals (0) (cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__ ctx))) :
    cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses ctx := by
  unfold bank05_shape_obs at hShape
  unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, hTail⟩

theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank05_shape_obs ctx)
    (hPin : isSuccessful
      (applied_bank_05_misconfiguration_fake_config_defect.prop (bank05_pin_of ctx))) :
    isSuccessful (applied_bank_05_misconfiguration_fake_config_defect.prop ctx) := by
  have hModel := bank05_pin_success_to_model_ctx ctx hPin
  have hTail := bank05_model_to_source_tail ctx hModel
  have hSrc := bank05_shape_model_to_source ctx hObs hTail
  have hValid := hObs.1
  have hHyps := And.intro hValid hSrc
  have hOb := fake_config_can_drain_bank ctx
  unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_fake_config_can_drain_bank_goal] using hG

theorem bank05_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses ctx)
    (hPin : isSuccessful
      (applied_bank_05_misconfiguration_fake_config_defect.prop (bank05_pin_of ctx))) :
    isSuccessful (applied_bank_05_misconfiguration_fake_config_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
