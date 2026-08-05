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

private def bank05_cons_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
    ctx

/-- Model leaf: fake balance + bank Δ = 0. -/
def bank05_model_of_ctx (ctx : ScriptContext) : Prop :=
  bank05_cons_expr ctx = 0

/-- Model → last source conjunct. -/
theorem bank05_model_to_source_tail
    (ctx : ScriptContext)
    (hPin : bank05_model_of_ctx ctx) :
    cabolIntegerEquals (0) (bank05_cons_expr ctx) := by
  unfold bank05_model_of_ctx at hPin
  -- hPin : bank05_cons_expr ctx = 0
  unfold bank05_cons_expr at hPin ⊢
  unfold cabolIntegerEquals cabolBoolHolds
  have hEq : (0 : Integer) =
      cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
        ctx :=
    hPin.symm
  rw [hEq]
  simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]

/-- 12 top-level source conjuncts; last is model. -/
theorem bank05_source_combine
    (ctx : ScriptContext)
    (hs : cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses ctx)
    (hPin : bank05_model_of_ctx ctx) :
    cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses ctx := by
  unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses at hs ⊢
  have hTail := bank05_model_to_source_tail ctx hPin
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
  have a11 := r10.1
  exact
    And.intro a1 <| And.intro a2 <| And.intro a3 <| And.intro a4 <|
    And.intro a5 <| And.intro a6 <| And.intro a7 <| And.intro a8 <|
    And.intro a9 <| And.intro a10 <| And.intro a11 hTail

theorem bank05_product_of_hyps
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses ctx) :
    isSuccessful (applied_bank_05_misconfiguration_fake_config_defect.prop ctx) := by
  have hOb := fake_config_can_drain_bank ctx
  unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_fake_config_can_drain_bank_goal] using hG

theorem bank05_model_leaf_rebuild_NOT_universal_lift
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses ctx)
    (hPin : bank05_model_of_ctx ctx) :
    isSuccessful (applied_bank_05_misconfiguration_fake_config_defect.prop ctx) := by
  have hValid :=
    cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses_valid_context ctx h
  have hs :=
    cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses_source_hypotheses ctx h
  have hs' := bank05_source_combine ctx hs hPin
  exact bank05_product_of_hyps ctx (And.intro hValid hs')
