import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.Theorems
import CabolBlaster.Spec

/-!
# NOT a universal lift (anti-fake-close / skeptic 2026-08-05)

This module documents a **model-leaf source rebuild** only.
It does **not** implement Codex strategy-24 / GOAL I2:

  H(ctx) → Success(Product(pin(ctx))) → Success(Product(ctx))

`hPin` here is a model leaf (not `isSuccessful` at the deep pin). The goal is
discharged by `product_of_hyps` from full Obligations hyps — Isolation-A shape;
`bankNN_hyps_imply_model` shows the model leaf is non-essential.

`detect_universal_lift` must remain **false** for this file.
Real product-close needs pin-Success transport + observational congruence.
-/


set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.Utils

def bank09_model_of_ctx (ctx : ScriptContext) : Prop :=
  0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx

theorem bank09_model_to_source_tail
    (ctx : ScriptContext)
    (hPin : bank09_model_of_ctx ctx) :
    cabolBoolHolds
      (PlutusCore.Integer.lessThanEqualsInteger (0)
        (cabolInteger_account_balance_after_of_bank_redeemer ctx)) := by
  unfold cabolBoolHolds bank09_model_of_ctx at *
  simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, hPin]

/-- 10 top-level source conjuncts; last is model. -/
theorem bank09_source_combine
    (ctx : ScriptContext)
    (hs : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx)
    (hPin : bank09_model_of_ctx ctx) :
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx := by
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses at hs ⊢
  have hTail := bank09_model_to_source_tail ctx hPin
  have a1 := hs.1; have r1 := hs.2
  have a2 := r1.1; have r2 := r1.2
  have a3 := r2.1; have r3 := r2.2
  have a4 := r3.1; have r4 := r3.2
  have a5 := r4.1; have r5 := r4.2
  have a6 := r5.1; have r6 := r5.2
  have a7 := r6.1; have r7 := r6.2
  have a8 := r7.1; have r8 := r7.2
  have a9 := r8.1
  exact
    And.intro a1 <| And.intro a2 <| And.intro a3 <| And.intro a4 <|
    And.intro a5 <| And.intro a6 <| And.intro a7 <| And.intro a8 <|
    And.intro a9 hTail

theorem bank09_product_of_hyps
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by
  have hOb := twin_bank_can_double_satisfy_withdrawal ctx
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_goal] using hG

theorem bank09_model_leaf_rebuild_NOT_universal_lift
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx)
    (hPin : bank09_model_of_ctx ctx) :
    isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by
  have hValid :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context ctx h
  have hs :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses ctx h
  have hs' := bank09_source_combine ctx hs hPin
  exact bank09_product_of_hyps ctx (And.intro hValid hs')
