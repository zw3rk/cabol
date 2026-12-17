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

/-! Bank-07 universal lift — GOAL I2

`bank07_shape_obs` is **literally** source_hypotheses with only the final
two model conjuncts dropped. Derived from product Obligations (decoded
28-byte policy, two-entry value scan in the asset-count conjuncts). -/
set_option maxHeartbeats 80000000
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

def bank07_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer × Integer :=
  ( cabolInteger_account_balance_before_of_bank_redeemer ctx
  , cabolInteger_account_balance_after_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_after_of_bank_redeemer ctx )

def bank07_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank07_leaves_of ctx
  bank07DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx

def bank07_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_account_token_can_leave_continuing_account_valid_context ctx ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[1]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData.txInInfoResolved) /\ ((match inputData.txInInfoResolved.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey2, Data.Map tokenMap2) :: policyRest2 => if ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") == policyKey2 then (match tokenMap2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (match policyRest2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) | _ :: policyRest2 => (match policyRest2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer))) : PlutusCore.Integer.Integer) = (1)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoInputs[1]? with
   | some inputData => (true = cabolHasScriptAddress cabolScriptHash_account_script inputData.txInInfoResolved) /\ (true = cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_before_of_bank_redeemer ctx) inputData.txInInfoResolved)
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
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData) /\ ((match outputData.txOutValue with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey2, Data.Map tokenMap2) :: policyRest2 => if ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") == policyKey2 then (match tokenMap2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (match policyRest2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) | _ :: policyRest2 => (match policyRest2 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B policyKey1, Data.Map tokenMap1) :: _ => if ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") == policyKey1 then (match tokenMap1 with | [] => (0 : PlutusCore.Integer.Integer) | (Data.B tokenKey1, Data.I tokenAmount1) :: _ => if ("A") == tokenKey1 then tokenAmount1 else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer)) else (0 : PlutusCore.Integer.Integer) | _ :: _ => (0 : PlutusCore.Integer.Integer))) : PlutusCore.Integer.Integer) = (0)
   | none => False)) ∧
    ((match ctx.scriptContextTxInfo.txInfoOutputs[1]? with
   | some outputData => (true = cabolHasScriptAddress cabolScriptHash_account_script outputData) /\ (true = cabolOutputInlineDatumFieldEquals 0 (cabolData_account_balance_after_of_bank_redeemer ctx) outputData)
   | none => False)) ∧
    (cabolIntegerAtLeast (cabolOutputsAtAddressAssetCount (cabolData_attacker_address_of_bank_redeemer ctx) ("WWWWWWWWWWWWWWWWWWWWWWWWWWWW") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (1)) ∧
    (cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0) (cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_ ctx)))

attribute [local irreducible] applied_bank_07_no_mint_no_problem_token_escape_defect.prop

theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_account_token_can_leave_continuing_account_hypotheses ctx) :
    bank07_shape_obs ctx := by
  have hValid := cabolBlasterDiagnostic_account_token_can_leave_continuing_account_hypotheses_valid_context ctx h
  have hSrc := cabolBlasterDiagnostic_account_token_can_leave_continuing_account_hypotheses_source_hypotheses ctx h
  unfold bank07_shape_obs
  unfold cabolBlasterDiagnostic_account_token_can_leave_continuing_account_source_hypotheses at hSrc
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

private def bank07_add_sub_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__ ctx

theorem bank07_add_sub_expr_eq (ctx : ScriptContext) :
    bank07_add_sub_expr ctx =
      cabolInteger_account_balance_before_of_bank_redeemer ctx +
        (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
          cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) := by
  simp only [bank07_add_sub_expr,
    cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
    PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger]
  rfl

theorem bank07_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop (bank07_pin_of ctx))) :
    let L := bank07_leaves_of ctx
    L.2.1 = L.1 + (L.2.2.2 - L.2.2.1) ∧ 0 ≤ L.2.1 := by
  let L := bank07_leaves_of ctx
  have hPin' : isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop
      (bank07DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx)) := by
    simpa [bank07_pin_of, bank07_leaves_of] using hPin
  exact bank07_pin_success_to_model L.1 L.2.1 L.2.2.1 L.2.2.2 ctx hPin'

theorem bank07_model_to_source_tail
    (ctx : ScriptContext)
    (hModel :
      cabolInteger_account_balance_after_of_bank_redeemer ctx =
          cabolInteger_account_balance_before_of_bank_redeemer ctx +
            (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
              cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) ∧
        0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx) :
    cabolIntegerEquals
        (cabolInteger_account_balance_after_of_bank_redeemer ctx)
        (bank07_add_sub_expr ctx) ∧
      cabolBoolHolds
        (PlutusCore.Integer.lessThanEqualsInteger (0)
          (cabolInteger_account_balance_after_of_bank_redeemer ctx)) := by
  obtain ⟨hEq, hGe⟩ := hModel
  constructor
  · have hexpr := bank07_add_sub_expr_eq ctx
    have hEq' : cabolInteger_account_balance_after_of_bank_redeemer ctx = bank07_add_sub_expr ctx := by
      rw [hexpr, hEq]
    unfold cabolIntegerEquals cabolBoolHolds
    rw [hEq']
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]
  · unfold cabolBoolHolds
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, hGe]

theorem bank07_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank07_shape_obs ctx)
    (hTail :
      cabolIntegerEquals (cabolInteger_account_balance_after_of_bank_redeemer ctx) (bank07_add_sub_expr ctx) ∧
        cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0) (cabolInteger_account_balance_after_of_bank_redeemer ctx))) :
    cabolBlasterDiagnostic_account_token_can_leave_continuing_account_source_hypotheses ctx := by
  unfold bank07_shape_obs at hShape
  unfold cabolBlasterDiagnostic_account_token_can_leave_continuing_account_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, hTail.1, hTail.2⟩

theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank07_shape_obs ctx)
    (hPin : isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop (bank07_pin_of ctx))) :
    isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop ctx) := by
  have hModel := bank07_pin_success_to_model_ctx ctx hPin
  have hModel' :
      cabolInteger_account_balance_after_of_bank_redeemer ctx =
          cabolInteger_account_balance_before_of_bank_redeemer ctx +
            (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
              cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) ∧
        0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx := by
    simpa [bank07_leaves_of] using hModel
  have hTail := bank07_model_to_source_tail ctx hModel'
  have hSrc := bank07_shape_model_to_source ctx hObs hTail
  have hValid := hObs.1
  have hHyps := And.intro hValid hSrc
  have hOb := account_token_can_leave_continuing_account ctx
  unfold cabolBlasterDiagnostic_account_token_can_leave_continuing_account_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_account_token_can_leave_continuing_account_goal] using hG

theorem bank07_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_account_token_can_leave_continuing_account_hypotheses ctx)
    (hPin : isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop (bank07_pin_of ctx))) :
    isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
