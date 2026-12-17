import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Theorems
import CabolBlaster.PinSpec
import CabolBlaster.Spec

/-!
# Bank-01 universal lift (hybrid residual) — GOAL I2 seam

```
H(ctx) → Success(Product(pin(ctx))) → Success(Product(ctx))
```

Hybrid residual keeps redeemer-leaf conservation + non-neg in CEK residual.
Measured: Success(pin) ↔ model (PinSpec); pin_neg ¬Success (StrengthenMeasure);
product Theorems Valid.

`hyps_pin_obs_eq` projects **shape** (valid_context ∧ structure prefix without model).
`product_success_congr` recovers model from `hPin : isSuccessful (prop pin)`,
rebuilds source hyps, discharges product theorem.

Not Isolation-A model-leaf theater: pin binder is `isSuccessful` at pin residual.
-/

set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.Utils

/-- Redeemer leaves used by residual / pin. -/
def bank01_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer × Integer :=
  ( cabolInteger_account_balance_before_of_bank_redeemer ctx
  , cabolInteger_updated_account_balance_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_after_of_bank_redeemer ctx )

/-- Pin of `ctx` using redeemer leaves. -/
def bank01_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank01_leaves_of ctx
  bank01DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx

/-- Shape observation: valid ledger context + structure hyps **without** model tail. -/
def bank01_shape_obs (ctx : ScriptContext) : Prop :=
  cabolBlasterDiagnostic_deposit_can_reassign_account_owner_valid_context ctx ∧
    -- first 10 source conjuncts (structure); drop conservation ∧ non-neg
    (match ctx.scriptContextTxInfo.txInfoInputs with
     | [] => False
     | inputData2 :: inputDataRest2 =>
         ((true = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) ∧
           (match inputDataRest2 with
            | [] => True
            | inputData1 :: _ =>
                false = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved)) ∨
         ((false = cabolHasScriptAddress cabolScriptHash_bank_script inputData2.txInInfoResolved) ∧
           (match inputDataRest2 with
            | [] => False
            | inputData1 :: _ =>
                true = cabolHasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved))) ∧
    (match ctx.scriptContextTxInfo.txInfoOutputs with
     | [] => False
     | outputData2 :: outputDataRest2 =>
         ((true = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) ∧
           (match outputDataRest2 with
            | [] => True
            | outputData1 :: _ =>
                false = cabolHasScriptAddress cabolScriptHash_bank_script outputData1)) ∨
         ((false = cabolHasScriptAddress cabolScriptHash_bank_script outputData2) ∧
           (match outputDataRest2 with
            | [] => False
            | outputData1 :: _ =>
                true = cabolHasScriptAddress cabolScriptHash_bank_script outputData1))) ∧
    (match ctx.scriptContextTxInfo.txInfoInputs with
     | [] => False
     | inputData2 :: inputDataRest2 =>
         ((true = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) ∧
           (match inputDataRest2 with
            | [] => True
            | inputData1 :: _ =>
                false = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved)) ∨
         ((false = cabolHasScriptAddress cabolScriptHash_account_script inputData2.txInInfoResolved) ∧
           (match inputDataRest2 with
            | [] => False
            | inputData1 :: _ =>
                true = cabolHasScriptAddress cabolScriptHash_account_script inputData1.txInInfoResolved))) ∧
    (match ctx.scriptContextTxInfo.txInfoOutputs with
     | [] => False
     | outputData2 :: outputDataRest2 =>
         ((true = cabolHasScriptAddress cabolScriptHash_account_script outputData2) ∧
           (match outputDataRest2 with
            | [] => True
            | outputData1 :: _ =>
                false = cabolHasScriptAddress cabolScriptHash_account_script outputData1)) ∨
         ((false = cabolHasScriptAddress cabolScriptHash_account_script outputData2) ∧
           (match outputDataRest2 with
            | [] => False
            | outputData1 :: _ =>
                true = cabolHasScriptAddress cabolScriptHash_account_script outputData1))) ∧
    (match ctx.scriptContextTxInfo.txInfoInputs[1]? with
     | some inputData =>
         (true = cabolHasScriptAddress cabolScriptHash_account_script inputData.txInInfoResolved) ∧
           (true =
             cabolOutputInlineDatumFieldEquals 1
               (cabolData_victim_owner_data_of_bank_redeemer ctx) inputData.txInInfoResolved)
     | none => False) ∧
    (match ctx.scriptContextTxInfo.txInfoInputs[1]? with
     | some inputData =>
         (true = cabolHasScriptAddress cabolScriptHash_account_script inputData.txInInfoResolved) ∧
           (true =
             cabolOutputInlineDatumFieldEquals 0
               (cabolData_account_balance_before_of_bank_redeemer ctx) inputData.txInInfoResolved)
     | none => False) ∧
    (match ctx.scriptContextTxInfo.txInfoOutputs[1]? with
     | some outputData =>
         (true = cabolHasScriptAddress cabolScriptHash_account_script outputData) ∧
           (true =
             cabolOutputInlineDatumFieldEquals 0
               (cabolData_updated_account_balance_of_bank_redeemer ctx) outputData)
     | none => False) ∧
    (match ctx.scriptContextTxInfo.txInfoOutputs[1]? with
     | some outputData =>
         (true = cabolHasScriptAddress cabolScriptHash_account_script outputData) ∧
           (true =
             cabolOutputInlineDatumFieldEquals 1
               (cabolData_attacker_owner_data_of_bank_redeemer ctx) outputData)
     | none => False) ∧
    (match ctx.scriptContextTxInfo.txInfoOutputs[0]? with
     | some outputData =>
         (true = cabolHasScriptAddress cabolScriptHash_bank_script outputData) ∧
           lovelaceOf outputData.txOutValue =
             cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
     | none => False) ∧
    (match ctx.scriptContextTxInfo.txInfoInputs[0]? with
     | some inputData =>
         (true = cabolHasScriptAddress cabolScriptHash_bank_script inputData.txInInfoResolved) ∧
           lovelaceOf inputData.txInInfoResolved.txOutValue =
             cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
     | none => False)

/-- Project shape obs from full hyps (drops model tail). -/
theorem hyps_pin_obs_eq
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx) :
    bank01_shape_obs ctx := by
  have hValid :=
    cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses_valid_context ctx h
  have hSrc :=
    cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses_source_hypotheses ctx h
  unfold bank01_shape_obs
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses at hSrc
  -- Peel first 10 And conjuncts from hSrc; discard last two (model)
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
  obtain ⟨a10, _rModel⟩ := r9
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10⟩

private def bank01_add_sub_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
    ctx

theorem bank01_add_sub_expr_eq (ctx : ScriptContext) :
    bank01_add_sub_expr ctx =
      cabolInteger_account_balance_before_of_bank_redeemer ctx +
        (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
          cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) := by
  simp only [bank01_add_sub_expr,
    cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
    PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger]
  rfl

-- Transport uses only the proved equivalence. Keep the name linter from
-- normalizing the entire residual when inspecting a success hypothesis.
attribute [local irreducible] applied_bank_01_deposit_owner_takeover_defect.prop

/-- Success at pin of `ctx` ⇒ model on redeemer leaves (PinSpec free-leaf reverse). -/
theorem bank01_pin_success_to_model_ctx
    (ctx : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop (bank01_pin_of ctx))) :
    let L := bank01_leaves_of ctx
    L.2.1 = L.1 + (L.2.2.2 - L.2.2.1) ∧ 0 ≤ L.2.1 := by
  let L := bank01_leaves_of ctx
  have hPin' :
      isSuccessful
        (applied_bank_01_deposit_owner_takeover_defect.prop
          (bank01DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx)) := by
    simpa [bank01_pin_of, bank01_leaves_of] using hPin
  exact bank01_pin_success_to_model L.1 L.2.1 L.2.2.1 L.2.2.2 ctx hPin'

/-- Model leaf → source model tail conjuncts. -/
theorem bank01_model_to_source_tail
    (ctx : ScriptContext)
    (hModel :
      let balBefore := cabolInteger_account_balance_before_of_bank_redeemer ctx
      let balAfter := cabolInteger_updated_account_balance_of_bank_redeemer ctx
      let bankBefore := cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
      let bankAfter := cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
      balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter) :
    cabolIntegerEquals
        (cabolInteger_updated_account_balance_of_bank_redeemer ctx)
        (bank01_add_sub_expr ctx) ∧
      cabolBoolHolds
        (PlutusCore.Integer.lessThanEqualsInteger (0)
          (cabolInteger_updated_account_balance_of_bank_redeemer ctx)) := by
  obtain ⟨hEq, hGe⟩ := hModel
  constructor
  · have hexpr := bank01_add_sub_expr_eq ctx
    have hEq' :
        cabolInteger_updated_account_balance_of_bank_redeemer ctx =
          bank01_add_sub_expr ctx := by
      rw [hexpr, hEq]
    unfold cabolIntegerEquals cabolBoolHolds
    rw [hEq']
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]
  · unfold cabolBoolHolds
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, hGe]

/-- Combine shape obs + model tail → full source hyps. -/
theorem bank01_shape_model_to_source
    (ctx : ScriptContext)
    (hShape : bank01_shape_obs ctx)
    (hTail :
      cabolIntegerEquals
          (cabolInteger_updated_account_balance_of_bank_redeemer ctx)
          (bank01_add_sub_expr ctx) ∧
        cabolBoolHolds
          (PlutusCore.Integer.lessThanEqualsInteger (0)
            (cabolInteger_updated_account_balance_of_bank_redeemer ctx))) :
    cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses ctx := by
  unfold bank01_shape_obs at hShape
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses
  obtain ⟨_hValid, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10⟩ := hShape
  exact ⟨a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, hTail.1, hTail.2⟩

/-- Observational transport: shape obs + Success(pin) → Success(ctx). -/
theorem product_success_congr
    (ctx : ScriptContext)
    (hObs : bank01_shape_obs ctx)
    (hPin : isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop (bank01_pin_of ctx))) :
    isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by
  have hModel := bank01_pin_success_to_model_ctx ctx hPin
  -- hModel is on leaves; bank01_leaves_of projects redeemer integers
  have hModel' :
      let balBefore := cabolInteger_account_balance_before_of_bank_redeemer ctx
      let balAfter := cabolInteger_updated_account_balance_of_bank_redeemer ctx
      let bankBefore := cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
      let bankAfter := cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
      balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter := by
    simpa [bank01_leaves_of] using hModel
  have hTail := bank01_model_to_source_tail ctx hModel'
  have hSrc := bank01_shape_model_to_source ctx hObs hTail
  have hValid : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_valid_context ctx :=
    hObs.1
  have hHyps :
      cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx :=
    And.intro hValid hSrc
  have hOb := deposit_can_reassign_account_owner ctx
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_obligation at hOb
  have hG := hOb hHyps
  simpa [cabolBlasterDiagnostic_deposit_can_reassign_account_owner_goal] using hG

/-- Real universal lift (GOAL I2). -/
theorem bank01_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx)
    (hPin : isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop (bank01_pin_of ctx))) :
    isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by
  exact product_success_congr ctx (hyps_pin_obs_eq ctx h) hPin
