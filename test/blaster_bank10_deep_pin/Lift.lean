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

/-- Model leaf: second-account / redeemer negative balance is negative. -/
def bank10_model_of_ctx (ctx : ScriptContext) : Prop :=
  cabolInteger_negative_balance_of_bank_redeemer ctx < 0

/-- Model → last source conjunct. -/
theorem bank10_model_to_source_tail
    (ctx : ScriptContext)
    (hPin : bank10_model_of_ctx ctx) :
    cabolBoolHolds
      (PlutusCore.Integer.lessThanInteger
        (cabolInteger_negative_balance_of_bank_redeemer ctx) (0)) := by
  unfold cabolBoolHolds bank10_model_of_ctx at *
  simp [PlutusCore.Integer.lessThanInteger_rfl, hPin]

/-- 16 top-level source conjuncts; last is model. Rebuild last from hPin. -/
theorem bank10_source_combine
    (ctx : ScriptContext)
    (hs : cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses ctx)
    (hPin : bank10_model_of_ctx ctx) :
    cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses ctx := by
  unfold cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses at hs ⊢
  have hTail := bank10_model_to_source_tail ctx hPin
  -- Peel a1..a15; a16 := hTail
  have a1 := hs.1; have r1 := hs.2
  have a2 := r1.1; have r2 := r1.2
  have a3 := r2.1; have r3 := r2.2
  have a4 := r3.1; have r4 := r3.2
  have a5 := r4.1; have r5 := r4.2
  have a6 := r5.1; have r6 := r5.2
  have a7 := r6.1; have r7 := r6.2
  have a8 := r7.1; have r8 := r7.2
  have a9 := r8.1; have r9 := r8.2
  have a10 := r9.1; have r10 := r9.2
  have a11 := r10.1; have r11 := r10.2
  have a12 := r11.1; have r12 := r11.2
  have a13 := r12.1; have r13 := r12.2
  have a14 := r13.1; have r14 := r13.2
  have a15 := r14.1
  exact
    And.intro a1 <| And.intro a2 <| And.intro a3 <| And.intro a4 <|
    And.intro a5 <| And.intro a6 <| And.intro a7 <| And.intro a8 <|
    And.intro a9 <| And.intro a10 <| And.intro a11 <| And.intro a12 <|
    And.intro a13 <| And.intro a14 <| And.intro a15 hTail

theorem bank10_product_of_hyps
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses ctx) :
    isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop ctx) := by
  have hOb := transfer_can_create_negative_second_account ctx
  unfold cabolBlasterDiagnostic_transfer_can_create_negative_second_account_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_transfer_can_create_negative_second_account_goal] using hG

theorem bank10_model_leaf_rebuild_NOT_universal_lift
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses ctx)
    (hPin : bank10_model_of_ctx ctx) :
    isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop ctx) := by
  have hValid :=
    cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses_valid_context ctx h
  have hs :=
    cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses_source_hypotheses ctx h
  have hs' := bank10_source_combine ctx hs hPin
  exact bank10_product_of_hyps ctx (And.intro hValid hs')
