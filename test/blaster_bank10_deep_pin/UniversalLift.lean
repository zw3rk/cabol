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
# Bank-10 universal lift — GOAL I2

`bank10_shape_obs` is **literally** source_hypotheses with only the final model
conjunct dropped (`cabolBoolHolds (lessThanInteger negativeBal 0)`).
Derived from product Obligations (not hand-invented OCCURS peels;
three-input patterns; decoded 28-backtick policy in asset counts).
-/
set_option maxHeartbeats 80000000
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

attribute [local irreducible] applied_bank_10_transfer_negative_second_output_defect.prop

def bank10_pin_of (ctx : ScriptContext) : ScriptContext :=
  bank10DeepPinnedCtx (cabolInteger_negative_balance_of_bank_redeemer ctx) ctx

def bank10_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_transfer_can_create_negative_second_account_valid_context ctx ∧
    (cabolTxSignedByBounded 1 (cabolPubKeyHash_attacker_pkh_of_bank_redeemer ctx) ctx) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => True | inputData2 :: inputDataRest2 => (false = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved)))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData3 :: outputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData3) /\ (match outputDataRest3 with | [] => True | outputData2 :: outputDataRest2 => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1)))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData3) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[0]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData) /\ lovelaceOf outputData.txOutValue = (cabolInteger_bank_lovelace_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[0]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData.txInInfoResolved) /\ lovelaceOf inputData.txInInfoResolved.txOutValue = (cabolInteger_bank_lovelace_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextScriptInfo with
   | .SpendingScript ownTxOutRef _ =>
       (match ctx.scriptContextTxInfo.txInfoInputs[0]? with
        | some inputData => inputData.txInInfoOutRef = ownTxOutRef
        | none => False)
   | _ => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved)))))) ∧
    (cabolIntegerEquals (cabolInputsAtScriptHashAssetCount cabolScriptHash_account_script ("````````````````````````````") ("A") ctx.scriptContextTxInfo.txInfoInputs) (2)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData3 :: outputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData3) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData1))))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData3) /\ (match outputDataRest3 with | [] => False | outputData2 :: outputDataRest2 => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData1)))))) ∧
    (cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount cabolScriptHash_account_script ("````````````````````````````") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (2)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[1]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData) /\ (true = cabolOutputInlineDatumFieldEquals 0 (cabolData_negative_balance_of_bank_redeemer ctx) outputData)
   | none => False))

theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses ctx) :
    bank10_shape_obs ctx := by
  have hValid := cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses_valid_context ctx h
  have hSrc := cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses_source_hypotheses ctx h
  unfold bank10_shape_obs
  unfold cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses at hSrc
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

theorem bank10_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop (bank10_pin_of ctx))) :
    cabolInteger_negative_balance_of_bank_redeemer ctx < 0 := by
  have hPin' : isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop
      (bank10DeepPinnedCtx (cabolInteger_negative_balance_of_bank_redeemer ctx) ctx)) := by
    simpa [bank10_pin_of] using hPin
  exact bank10_pin_success_to_model (cabolInteger_negative_balance_of_bank_redeemer ctx) ctx hPin'

theorem bank10_model_to_source_tail
    (ctx : ScriptContext)
    (hModel : cabolInteger_negative_balance_of_bank_redeemer ctx < 0) :
    cabolBoolHolds (PlutusCore.Integer.lessThanInteger
      (cabolInteger_negative_balance_of_bank_redeemer ctx) (0)) := by
  unfold cabolBoolHolds
  simp [PlutusCore.Integer.lessThanInteger, hModel]

theorem bank10_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank10_shape_obs ctx)
    (hTail : cabolBoolHolds (PlutusCore.Integer.lessThanInteger
      (cabolInteger_negative_balance_of_bank_redeemer ctx) (0))) :
    cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses ctx := by
  unfold bank10_shape_obs at hShape
  unfold cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, hTail⟩

theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank10_shape_obs ctx)
    (hPin : isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop (bank10_pin_of ctx))) :
    isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop ctx) := by
  have hModel := bank10_pin_success_to_model_ctx ctx hPin
  have hTail := bank10_model_to_source_tail ctx hModel
  have hSrc := bank10_shape_model_to_source ctx hObs hTail
  have hValid := hObs.1
  have hHyps := And.intro hValid hSrc
  have hOb := transfer_can_create_negative_second_account ctx
  unfold cabolBlasterDiagnostic_transfer_can_create_negative_second_account_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_transfer_can_create_negative_second_account_goal] using hG

theorem bank10_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses ctx)
    (hPin : isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop (bank10_pin_of ctx))) :
    isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
