import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep
import CabolBlaster.Spec

set_option maxHeartbeats 4000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
# Bank-09 refinement contract (formal methods / proof engineering)

Typed chain for residual **product-close** (anti-fake-close):

1. **hyps → model** (this file, proved): Obligations source hyps imply
   `bank09_deep_model` on redeemer-extracted leaves (`0 ≤ balAfter`).
2. **model ↔ pinned residual**: `bank09_deep_prop_spec` (PropSpecDeep).
3. **pinned residual → original residual(ctx)** under hyps: **OPEN** —
   no `bank09_pinned_to_original` / `universal_lift` theorem yet.
   Status registry keeps `universalLift=false` until that lands.

Do not product-wire Make until step 3 is proved.
-/

/-- Redeemer leaf: account balance before (path [0]); defaults 0 if missing. -/
def bank09_balBefore (ctx : ScriptContext) : Integer :=
  match cabolRedeemerIntegerPathField [0] ctx with
  | some v => v
  | none => 0

/-- Generated source hyp #10: non-neg account balance after. -/
theorem bank09_hyps_imply_le_after
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx) :
    cabolBoolHolds
      (PlutusCore.Integer.lessThanEqualsInteger (0)
        (cabolInteger_account_balance_after_of_bank_redeemer ctx)) :=
  cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_10 ctx h

/-- `cabolBoolHolds (lessThanEqualsInteger 0 x)` ⇒ `0 ≤ x`. -/
theorem bank09_bool_le_to_prop
    (x : Integer)
    (h : cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0) x)) :
    0 ≤ x := by
  dsimp [cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at h
  -- lessThanEqualsInteger 0 x = (0 ≤ x : Bool) via decide
  cases hx : decide (0 ≤ x) with
  | true => exact of_decide_eq_true hx
  | false =>
    simp [hx] at h

/-- Obligations source hyps ⇒ deep model on redeemer-extracted leaves. -/
theorem bank09_hyps_to_deep_model
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx) :
    bank09_deep_model
      (bank09_balBefore ctx)
      (cabolInteger_account_balance_after_of_bank_redeemer ctx)
      (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)
      ctx := by
  have hB := bank09_hyps_imply_le_after ctx h
  have hLe := bank09_bool_le_to_prop _ hB
  simpa [bank09_deep_model] using hLe

/-- Full hypotheses (valid_context ∧ source) also imply the deep model. -/
theorem bank09_full_hyps_to_deep_model
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    bank09_deep_model
      (bank09_balBefore ctx)
      (cabolInteger_account_balance_after_of_bank_redeemer ctx)
      (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)
      ctx := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  exact bank09_hyps_to_deep_model ctx hSrc

/-- Model under pin ⇒ pinned residual success. -/
theorem bank09_model_to_pinned_residual
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (h : bank09_deep_model balBefore balAfter withdrawn base) :
    bank09_deep_residual balBefore balAfter withdrawn base :=
  bank09_deep_residual_of_model balBefore balAfter withdrawn base h

/-!
## OPEN (blocks product-close / universalLift marker)

```
theorem bank09_pinned_to_original / universal_lift
  (ctx) (h : …_hypotheses ctx) :
  isSuccessful (applied_bank_09_….prop ctx)
```

Must match generated `CabolBlaster.Theorems` statement type. Prove via pin
instance + residual lift over field delta; then wire Make.
-/
