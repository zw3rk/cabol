import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.LiftObs
import CabolBlaster.LiftKernel
import CabolBlaster.Spec

/-!
# Bank-01 real universal lift (OPEN — not product-close)

Required seam (GOAL I2 / Codex strategy-24):

```
H(ctx) → Success(Product(pin(ctx))) → Success(Product(ctx))
```

with **essential** pin Success. This module only lands supporting definitions
and the pin-context identity special case. General transport needs
`product_success_congr` under observational equality — **OPEN**.

Measured blocker: `bank01_product_at_pin_unconditional` (LiftKernel) — G_pin
is structure-tautological; free-leaf pin Success does not carry model leverage.
-/

set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.Utils

/-- Pin of `ctx` using redeemer leaves; base fee/id stripped to empty-ish pin base. -/
def bank01_pin_of (ctx : ScriptContext) : ScriptContext :=
  let leaves := bank01_leaves_of ctx
  bank01DeepPinnedCtx leaves.1 leaves.2.1 leaves.2.2.1 leaves.2.2.2 ctx

/-- Pin-Success hypothesis type for the real lift seam. -/
def bank01_pin_success (ctx : ScriptContext) : Prop :=
  isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop (bank01_pin_of ctx))

/-- Special case: when the goal context **is** the pin, hPin is the goal.
    Not general `H(ctx)→Success(ctx)` transport — does **not** product-close. -/
theorem bank01_pin_ctx_identity
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hPin :
      isSuccessful
        (applied_bank_01_deposit_owner_takeover_defect.prop
          (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base))) :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) :=
  hPin

/-!
## OPEN lemmas (do not declare `pinned_to_original` until these land)

1. `bank01_hyps_pin_observation_eq` — full hyps ⇒ residual-observable fields of
   `ctx` match those of `bank01_pin_of ctx` (not mere counts).
2. `bank01_product_success_congr` — observational equality + Success(pin) ⇒
   Success(ctx), **without** re-exporting `product_of_hyps` / product Theorems.
3. Residual strengthen so G_pin is non-vacuous (or accept vacuous G_pin only if
   congruence still makes hPin proof-essential via rewrite).

When 1–2 exist:

```lean
theorem bank01_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx)
    (hPin : bank01_pin_success ctx) :
    isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by
  exact bank01_product_success_congr (bank01_hyps_pin_observation_eq ctx h) hPin
```
-/
