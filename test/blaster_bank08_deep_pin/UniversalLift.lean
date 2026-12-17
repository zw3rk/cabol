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

/-! Bank-08 universal lift — GOAL I2

`bank08_shape_obs` is **literally** source_hypotheses with only the final
two model conjuncts dropped (account-balance equality and non-negativity).
Derived from product Obligations (three-input account pattern; decoded
28-byte policy "XXXX..." in the asset-count conjuncts). -/
set_option maxHeartbeats 80000000
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

attribute [local irreducible] applied_bank_08_self_collision_token_escape_defect.prop

def bank08_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer × Integer :=
  ( cabolInteger_account_balance_before_of_bank_redeemer ctx
  , cabolInteger_account_balance_after_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_after_of_bank_redeemer ctx )

def bank08_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank08_leaves_of ctx
  bank08DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx

def bank08_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_self_collision_can_escape_account_token_valid_context ctx ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => True | inputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved)))))) ∧
    (cabolIntegerEquals (cabolInputsAtScriptHashAssetCount cabolScriptHash_account_script ("XXXXXXXXXXXXXXXXXXXXXXXXXXXX") ("A") ctx.scriptContextTxInfo.txInfoInputs) (2)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData3 :: inputDataRest3 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData3.txInInfoResolved))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script inputData3.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData3.txInInfoResolved)) /\ (match inputDataRest3 with | [] => False | inputData2 :: inputDataRest2 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData2.txInInfoResolved))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData2.txInInfoResolved)) /\ (match inputDataRest2 with | [] => False | inputData1 :: _ => (true = (cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData1.txInInfoResolved)))))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))))) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[0]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData) /\ lovelaceOf outputData.txOutValue = (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[0]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData.txInInfoResolved) /\ lovelaceOf inputData.txInInfoResolved.txOutValue = (cabolInteger_bank_lovelace_before_of_bank_redeemer ctx)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => True | outputData1 :: _ => (false = cabolHasScriptAddress cabolScriptHash_account_script outputData1))) \/ ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData2) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData1))))) ∧
    (cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount cabolScriptHash_account_script ("XXXXXXXXXXXXXXXXXXXXXXXXXXXX") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (1)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => ((true = (cabolHasScriptAddress cabolScriptHash_account_script outputData2 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData2))) \/ ((false = (cabolHasScriptAddress cabolScriptHash_account_script outputData2 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData2)) /\ (match outputDataRest2 with | [] => False | outputData1 :: _ => (true = (cabolHasScriptAddress cabolScriptHash_account_script outputData1 && cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData1)))))) ∧
    (cabolIntegerAtLeast (cabolOutputsAtAddressAssetCount (cabolData_attacker_address_of_bank_redeemer ctx) ("XXXXXXXXXXXXXXXXXXXXXXXXXXXX") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (1))

theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_self_collision_can_escape_account_token_hypotheses ctx) :
    bank08_shape_obs ctx := by
  have hValid := cabolBlasterDiagnostic_self_collision_can_escape_account_token_hypotheses_valid_context ctx h
  have hSrc := cabolBlasterDiagnostic_self_collision_can_escape_account_token_hypotheses_source_hypotheses ctx h
  unfold bank08_shape_obs
  unfold cabolBlasterDiagnostic_self_collision_can_escape_account_token_source_hypotheses at hSrc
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
  obtain ⟨a10, _model⟩ := r9
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10⟩

private def bank08_add_sub_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__ ctx

theorem bank08_add_sub_expr_eq (ctx : ScriptContext) :
    bank08_add_sub_expr ctx =
      cabolInteger_account_balance_before_of_bank_redeemer ctx +
        (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
          cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) := by
  simp only [bank08_add_sub_expr,
    cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
    PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger]
  rfl

theorem bank08_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop (bank08_pin_of ctx))) :
    let L := bank08_leaves_of ctx
    L.2.1 = L.1 + (L.2.2.2 - L.2.2.1) ∧ 0 ≤ L.2.1 := by
  let L := bank08_leaves_of ctx
  have hPin' : isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop
      (bank08DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx)) := by
    simpa [bank08_pin_of, bank08_leaves_of] using hPin
  exact bank08_pin_success_to_model L.1 L.2.1 L.2.2.1 L.2.2.2 ctx hPin'

theorem bank08_model_to_source_tail
    (ctx : ScriptContext)
    (hModel :
      cabolInteger_account_balance_after_of_bank_redeemer ctx =
          cabolInteger_account_balance_before_of_bank_redeemer ctx +
            (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
              cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) ∧
        0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx) :
    cabolIntegerEquals
        (cabolInteger_account_balance_after_of_bank_redeemer ctx)
        (bank08_add_sub_expr ctx) ∧
      cabolBoolHolds
        (PlutusCore.Integer.lessThanEqualsInteger (0)
          (cabolInteger_account_balance_after_of_bank_redeemer ctx)) := by
  obtain ⟨hEq, hGe⟩ := hModel
  constructor
  · have hexpr := bank08_add_sub_expr_eq ctx
    have hEq' : cabolInteger_account_balance_after_of_bank_redeemer ctx = bank08_add_sub_expr ctx := by
      rw [hexpr, hEq]
    unfold cabolIntegerEquals cabolBoolHolds
    rw [hEq']
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]
  · unfold cabolBoolHolds
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, hGe]

theorem bank08_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank08_shape_obs ctx)
    (hTail :
      cabolIntegerEquals (cabolInteger_account_balance_after_of_bank_redeemer ctx) (bank08_add_sub_expr ctx) ∧
        cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0) (cabolInteger_account_balance_after_of_bank_redeemer ctx))) :
    cabolBlasterDiagnostic_self_collision_can_escape_account_token_source_hypotheses ctx := by
  unfold bank08_shape_obs at hShape
  unfold cabolBlasterDiagnostic_self_collision_can_escape_account_token_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, hTail.1, hTail.2⟩

theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank08_shape_obs ctx)
    (hPin : isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop (bank08_pin_of ctx))) :
    isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop ctx) := by
  have hModel := bank08_pin_success_to_model_ctx ctx hPin
  have hModel' :
      cabolInteger_account_balance_after_of_bank_redeemer ctx =
          cabolInteger_account_balance_before_of_bank_redeemer ctx +
            (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
              cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) ∧
        0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx := by
    simpa [bank08_leaves_of] using hModel
  have hTail := bank08_model_to_source_tail ctx hModel'
  have hSrc := bank08_shape_model_to_source ctx hObs hTail
  have hValid := hObs.1
  have hHyps := And.intro hValid hSrc
  have hOb := self_collision_can_escape_account_token ctx
  unfold cabolBlasterDiagnostic_self_collision_can_escape_account_token_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_self_collision_can_escape_account_token_goal] using hG

theorem bank08_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_self_collision_can_escape_account_token_hypotheses ctx)
    (hPin : isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop (bank08_pin_of ctx))) :
    isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
