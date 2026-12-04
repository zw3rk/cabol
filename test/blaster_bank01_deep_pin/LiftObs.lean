import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Spec

/-!
# Bank-01 observation extraction from product Obligations hyps

Pure Lean. Extracts conservation + non-neg model leaf from source hyps.
Feeds free-leaf product-at-pin kernel (`bank01_product_at_pin_of_model`).
-/

set_option maxHeartbeats 4000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-- Redeemer leaves used by bank-01 residual / pin. -/
def bank01_leaves_of (ctx : ScriptContext) : Integer × Integer × Integer × Integer :=
  ( cabolInteger_account_balance_before_of_bank_redeemer ctx
  , cabolInteger_updated_account_balance_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
  , cabolInteger_bank_lovelace_after_of_bank_redeemer ctx )

/-- Source hyps imply the deep model (conservation + non-neg). -/
theorem bank01_source_hyps_imply_model
    (ctx : ScriptContext)
    (hs : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses ctx) :
    let balBefore := cabolInteger_account_balance_before_of_bank_redeemer ctx
    let balAfter := cabolInteger_updated_account_balance_of_bank_redeemer ctx
    let bankBefore := cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
    let bankAfter := cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
    balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter := by
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_source_hypotheses at hs
  -- Final two conjuncts: conservation ∧ non-neg
  have hTail :=
    And.right <| And.right <| And.right <| And.right <| And.right <|
    And.right <| And.right <| And.right <| And.right <| And.right hs
  have hCons := hTail.1
  have hLe := hTail.2
  -- conservation via Spec bridge
  have hEq :=
    cabolIntegerEquals_eq
      (cabolInteger_updated_account_balance_of_bank_redeemer ctx)
      (cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__
        ctx)
      hCons
  -- normalize subtract/add helper to (bankAfter - bankBefore)
  simp only [
    cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
    cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_
  ] at hEq
  -- non-neg: cabolBoolHolds (lessThanEqualsInteger 0 balAfter)
  have hGe : 0 ≤ cabolInteger_updated_account_balance_of_bank_redeemer ctx := by
    unfold cabolBoolHolds at hLe
    -- lessThanEqualsInteger 0 x = true → 0 ≤ x
    cases hdec : PlutusCore.Integer.lessThanEqualsInteger (0 : Integer)
        (cabolInteger_updated_account_balance_of_bank_redeemer ctx) with
    | false =>
        simp [hdec] at hLe
    | true =>
        -- lessThanEqualsInteger true means ≤
        simpa [hdec, PlutusCore.Integer.lessThanEqualsInteger] using hLe
  exact ⟨hEq, hGe⟩

theorem bank01_hyps_imply_model
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx) :
    let balBefore := cabolInteger_account_balance_before_of_bank_redeemer ctx
    let balAfter := cabolInteger_updated_account_balance_of_bank_redeemer ctx
    let bankBefore := cabolInteger_bank_lovelace_before_of_bank_redeemer ctx
    let bankAfter := cabolInteger_bank_lovelace_after_of_bank_redeemer ctx
    balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter :=
  bank01_source_hyps_imply_model ctx
    (cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses_source_hypotheses ctx h)
