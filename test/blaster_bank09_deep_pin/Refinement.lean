import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
# Bank-09 kernel refinement (pattern path — not product-closed)

## Shape

1. **Deep-pin Iff** (`bank09_deep_prop_spec`):
   residual success under pin ↔ model `0 ≤ balAfter`.
2. **Product Obligations** (generated `CabolBlaster.Obligations`, not imported here
   to keep this module lake-portable against the deep-pin tree alone) include as
   source antecedent:
   `cabolBoolHolds (lessThanEqualsInteger 0 (account_balance_after …))`,
   i.e. the same non-negativity fact as `bank09_deep_model`.
3. **Refinement claim (this file):** residual success under pin implies the model
   (and conversely via the Iff). Pattern TheoremsDeep already use
   `rw prop_spec; exact h` with no `blaster`/`blasterProven`.

This is **not** a Make product-closed gate. Product-close requires generator/Make
wiring of Obligations → pin residual → model. See `lode/BLASTER_PIN_AUDIT.md`.
-/

/-- Residual success under the bank-09 structure pin implies the faithful model. -/
theorem bank09_residual_success_implies_model
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (hRes : bank09_deep_residual balBefore balAfter withdrawn base) :
    bank09_deep_model balBefore balAfter withdrawn base :=
  bank09_deep_model_of_residual balBefore balAfter withdrawn base hRes

/-- Model under pin implies residual success (other Iff direction). -/
theorem bank09_model_implies_residual_success
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (h : bank09_deep_model balBefore balAfter withdrawn base) :
    bank09_deep_residual balBefore balAfter withdrawn base :=
  bank09_deep_residual_of_model balBefore balAfter withdrawn base h

/-- Documented Iff shape: residual ↔ model under pin (re-export for audit). -/
theorem bank09_refinement_iff
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) :
    bank09_deep_residual balBefore balAfter withdrawn base ↔
      bank09_deep_model balBefore balAfter withdrawn base :=
  bank09_deep_prop_spec balBefore balAfter withdrawn base

/-- Product-Obligations antecedent shape (pure): non-neg balAfter is the model.

    Generated source hyps use `lessThanEqualsInteger 0 balAfter = true` via
    `cabolBoolHolds`. Interpreting that Bool as Prop yields the deep model.
    This theorem is the pure Integer bridge used when wiring Obligations later.
-/
theorem bank09_le_zero_is_model
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (hLe : 0 ≤ balAfter) :
    bank09_deep_model balBefore balAfter withdrawn base := by
  simpa [bank09_deep_model] using hLe
