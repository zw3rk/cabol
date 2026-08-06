import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Theorems
import CabolBlaster.PinSpecModel
import CabolBlaster.Spec
/-! Bank-09 universal lift — GOAL I2 -/
set_option maxHeartbeats 80000000
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

def bank09_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer :=
  ( cabolInteger_account_balance_before_of_bank_redeemer ctx
  , cabolInteger_account_balance_after_of_bank_redeemer ctx
  , cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx )

def bank09_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank09_leaves_of ctx
  bank09DeepPinnedCtx L.1 L.2.1 L.2.2 ctx

def bank09_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_valid_context ctx ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved)))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData3 :: outputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData3) /\ (match outputDataRest3 with | [] => True | outputData2 :: outputDataRest2 => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1)))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData3) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => True | inputData2 :: inputDataRest2 => (false = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved)))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))))))) ∧
    (cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => 0 | inputData3 :: inputDataRest3 => ((if cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved then ((match inputData3.txInInfoResolved.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("59595959595959595959595959595959595959595959595959595959") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) : PlutusCore.Integer.Integer) else 0)) + (match inputDataRest3 with | [] => 0 | inputData2 :: inputDataRest2 => ((if cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved then ((match inputData2.txInInfoResolved.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("59595959595959595959595959595959595959595959595959595959") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) : PlutusCore.Integer.Integer) else 0)) + (match inputDataRest2 with | [] => 0 | inputData1 :: _ => ((if cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved then ((match inputData1.txInInfoResolved.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("59595959595959595959595959595959595959595959595959595959") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) : PlutusCore.Integer.Integer) else 0)) + 0)))) (1)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData3.txInInfoResolved))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData3.txInInfoResolved)) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData2.txInInfoResolved))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData2.txInInfoResolved)) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = (cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData1.txInInfoResolved)))))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData3 :: outputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData3) /\ (match outputDataRest3 with | [] => True | outputData2 :: outputDataRest2 => (false = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script outputData1)))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData3) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData1))))))) ∧
    (cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => 0 | outputData3 :: outputDataRest3 => ((if cabolHasScriptAddress cabolScriptHash_account_script outputData3 then ((match outputData3.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("59595959595959595959595959595959595959595959595959595959") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) : PlutusCore.Integer.Integer) else 0)) + (match outputDataRest3 with | [] => 0 | outputData2 :: outputDataRest2 => ((if cabolHasScriptAddress cabolScriptHash_account_script outputData2 then ((match outputData2.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("59595959595959595959595959595959595959595959595959595959") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) : PlutusCore.Integer.Integer) else 0)) + (match outputDataRest2 with | [] => 0 | outputData1 :: _ => ((if cabolHasScriptAddress cabolScriptHash_account_script outputData1 then ((match outputData1.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("59595959595959595959595959595959595959595959595959595959") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) : PlutusCore.Integer.Integer) else 0)) + 0)))) (1)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData3 :: outputDataRest3 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script outputData3 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData3))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script outputData3 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData3)) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script outputData2 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData2))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script outputData2 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData2)) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = (cabolHasScriptAddress cabolScriptHash_account_script outputData1 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData1)))))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData3 :: outputDataRest3 => ((true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData3 && lovelaceOf outputData3.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))) \/ ((false = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData3 && lovelaceOf outputData3.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx))) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => ((true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))) \/ ((false = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx))) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = (cabolOutputAddressMatches (cabolData_attacker_address_of_bank_redeemer ctx) outputData1 && lovelaceOf outputData1.txOutValue >= (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)))))))))

theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    bank09_shape_obs ctx := by
  have hValid := cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context ctx h
  have hSrc := cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses ctx h
  unfold bank09_shape_obs
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses at hSrc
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

theorem bank09_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop (bank09_pin_of ctx))) :
    0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx := by
  let L := bank09_leaves_of ctx
  have hPin' : isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop
      (bank09DeepPinnedCtx L.1 L.2.1 L.2.2 ctx)) := by
    simpa [bank09_pin_of, bank09_leaves_of] using hPin
  exact bank09_pin_success_to_model L.1 L.2.1 L.2.2 ctx hPin'

theorem bank09_model_to_source_tail
    (ctx : ScriptContext)
    (hModel : 0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx) :
    cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0)
      (cabolInteger_account_balance_after_of_bank_redeemer ctx)) := by
  unfold cabolBoolHolds
  simp [PlutusCore.Integer.lessThanEqualsInteger, hModel]

theorem bank09_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank09_shape_obs ctx)
    (hTail : cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0)
      (cabolInteger_account_balance_after_of_bank_redeemer ctx))) :
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx := by
  unfold bank09_shape_obs at hShape
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, hTail⟩

theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank09_shape_obs ctx)
    (hPin : isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop (bank09_pin_of ctx))) :
    isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by
  have hModel := bank09_pin_success_to_model_ctx ctx hPin
  have hTail := bank09_model_to_source_tail ctx hModel
  have hSrc := bank09_shape_model_to_source ctx hObs hTail
  have hValid := hObs.1
  have hHyps := And.intro hValid hSrc
  have hOb := twin_bank_can_double_satisfy_withdrawal ctx
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_goal] using hG

theorem bank09_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx)
    (hPin : isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop (bank09_pin_of ctx))) :
    isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
