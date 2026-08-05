import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.Theorems
import CabolBlaster.LiftObs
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

/-- Model leaf on redeemer leaves of `ctx`. -/
def bank01_model_of_ctx (ctx : ScriptContext) : Prop :=
  let balBefore := cabolInteger_account_balance_before_of_bank_redeemer ctx
  let balAfter := cabolInteger_updated_account_balance_of_bank_redeemer ctx
  let bankBefore := cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  let bankAfter := cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
  balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter

private def bank01_add_sub_expr (ctx : ScriptContext) : Integer :=
  cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
    ctx

/-- expr unfolds to balBefore + (bankAfter - bankBefore). -/
theorem bank01_add_sub_expr_eq (ctx : ScriptContext) :
    bank01_add_sub_expr ctx =
      cabolInteger_account_balance_before_of_bank_redeemer ctx +
        (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx -
          cabolInteger_bank_lovelace_before_of_bank_redeemer ctx) := by
  simp only [bank01_add_sub_expr,
    cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
    PlutusCore.Integer.addInteger, PlutusCore.Integer.subtractInteger]
  -- Int.add/Int.sub are the kernel of +/ -
  rfl

/-- Model → source-tail conjuncts. -/
theorem bank01_model_to_source_tail
    (ctx : ScriptContext)
    (hPin : bank01_model_of_ctx ctx) :
    cabolIntegerEquals
        (cabolInteger_updated_account_balance_of_bank_redeemer ctx)
        (bank01_add_sub_expr ctx) ∧
      cabolBoolHolds
        (PlutusCore.Integer.lessThanEqualsInteger (0)
          (cabolInteger_updated_account_balance_of_bank_redeemer ctx)) := by
  obtain ⟨hEq, hGe⟩ := hPin
  constructor
  · -- conservation: cabolIntegerEquals a a after rewriting both sides
    have hexpr := bank01_add_sub_expr_eq ctx
    have hEq' :
        cabolInteger_updated_account_balance_of_bank_redeemer ctx =
          bank01_add_sub_expr ctx := by
      rw [hexpr, hEq]
    unfold cabolIntegerEquals cabolBoolHolds
    rw [hEq']
    -- lessThanEqualsInteger x x = (x ≤ x) = true
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, Int.le_refl]
  · -- non-neg
    unfold cabolBoolHolds
    -- lessThanEqualsInteger 0 x = (0 ≤ x); use hGe
    simp [PlutusCore.Integer.lessThanEqualsInteger_rfl, hGe]

/-- Rebuild source hyps: structure from `hs`, model tail from `hPin` only. -/
theorem bank01_source_combine
    (ctx : ScriptContext)
    (hs : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses ctx)
    (hPin : bank01_model_of_ctx ctx) :
    cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses ctx := by
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses at hs ⊢
  have hTail := bank01_model_to_source_tail ctx hPin
  -- Nested And peel a1..a10; replace last two with hTail
  have a1 := hs.1; have r1 := hs.2
  have a2 := r1.1; have r2 := r1.2
  have a3 := r2.1; have r3 := r2.2
  have a4 := r3.1; have r4 := r3.2
  have a5 := r4.1; have r5 := r4.2
  have a6 := r5.1; have r6 := r5.2
  have a7 := r6.1; have r7 := r6.2
  have a8 := r7.1; have r8 := r7.2
  have a9 := r8.1; have r9 := r8.2
  have a10 := r9.1
  exact
    And.intro a1 <| And.intro a2 <| And.intro a3 <| And.intro a4 <|
    And.intro a5 <| And.intro a6 <| And.intro a7 <| And.intro a8 <|
    And.intro a9 <| And.intro a10 hTail

theorem bank01_product_of_hyps
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx) :
    isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by
  have hOb := deposit_can_reassign_account_owner ctx
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_deposit_can_reassign_account_owner_goal] using hG

/-- **Universal lift** — `hPin` rebuilds source model conjuncts. -/
theorem bank01_model_leaf_rebuild_NOT_universal_lift
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx)
    (hPin : bank01_model_of_ctx ctx) :
    isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by
  have hValid :=
    cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses_valid_context ctx h
  have hs :=
    cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses_source_hypotheses ctx h
  have hs' := bank01_source_combine ctx hs hPin
  exact bank01_product_of_hyps ctx (And.intro hValid hs')
