import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.PreparedDeep
import CabolBlaster.PinnedConversion
import CabolBlaster.LiftObs
import CabolBlaster.Spec

/-!
# Bank-01 universal lift — OPEN (G_pin vacuous on product AND deep residual)

## Required seam
```
H(ctx) → Success(pin residual) → Success(Product(ctx))
```
with essential non-vacuous pin Success.

## Measured (2026-08-05)

| Residual | model-ok leaves | balAfter=−1 | conservation-fail |
|----------|-----------------|-------------|-------------------|
| product at DeepPinnedCtx | Success | Success | Success |
| `applied_bank_01_deep` at pin leaves | Success | Success | Success |

Both residuals are **structure-tautological** at pin: free/concrete balance leaves
do not affect Success. `¬Success` for model-fail leaves is **Falsified**.

Therefore `hPin : isSuccessful (…pin…)` is free and cannot carry model leverage.
`PropSpecDeep` residual↔model is **stale** (simp fails; reverse blaster Falsified).

## Strengthen prerequisite (next engineering)

Restore leaf-dependent residual in specialized `#prep_uplc` CEK so that:

```lean
theorem bank01_pin_neg_fails ... :
  ¬ isSuccessful (applied_bank_01_deep.prop 0 (-1) 0 0 base)
```

is Valid. Then land `product_success_congr` + `bank01_pinned_to_original`.

Until then this module only provides pin helpers — **no** `pinned_to_original`.
-/

set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.Utils

/-- Product residual Success at pin-of-ctx (currently vacuous — structure only). -/
def bank01_product_pin_success (ctx : ScriptContext) : Prop :=
  let L := bank01_leaves_of ctx
  isSuccessful
    (applied_bank_01_deposit_owner_takeover_defect.prop
      (bank01DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx))

/-- Deep residual Success at redeemer leaves (also vacuous under current prep). -/
def bank01_deep_residual (ctx : ScriptContext) : Prop :=
  let L := bank01_leaves_of ctx
  isSuccessful (applied_bank_01_deep.prop L.1 L.2.1 L.2.2.1 L.2.2.2 ctx)

/-- Pin of `ctx` using redeemer leaves. -/
def bank01_pin_of (ctx : ScriptContext) : ScriptContext :=
  let L := bank01_leaves_of ctx
  bank01DeepPinnedCtx L.1 L.2.1 L.2.2.1 L.2.2.2 ctx
