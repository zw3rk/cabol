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
## OPEN (blocks product-close / universalLift marker) — measured 2026-07-30

Generated product theorem type (from `CabolBlaster.Theorems` after prep-CEK):

```
theorem twin_bank_can_double_satisfy_withdrawal :
  ∀ (ctx : ScriptContext),
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_obligation
      (isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx))
      ctx
```

i.e. `hypotheses ctx → isSuccessful (applied_…_defect.prop ctx)` where residual is
`#prep_uplc … spendingInputs` (symbolic). Deep residual is
`#prep_uplc applied_bank_09_deep … bank09DeepPinnedSpendingInputs` (structure-
concrete pin; free leaves only).

Required third link (not yet a real theorem — doc only; detectors strip comments):

```
-- NOT DECLARED (would fake universalLift if left as theorem … := sorry)
-- theorem bank09_pinned_to_original
--   (ctx : ScriptContext)
--   (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx)
--   (hPin : bank09_deep_residual (bank09_balBefore ctx)
--             (cabolInteger_account_balance_after_of_bank_redeemer ctx)
--             (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx) ctx) :
--     isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx)
```

**Blocker (measured):** need residual congruence under hyps between symbolic
`spendingInputs` residual and pin residual (or CEK independence of non-leaf
fields forced by source hyps). Pattern prop_spec collapses only the pin tree;
it does not transfer Halt to arbitrary `ctx` satisfying hyps. No
`bank09_pinned_to_original` declaration exists — anti-fake-close remains red
until a real proved body lands. **Do not Make-wire.**

**Phase D decision (2026-07-31):** after 2 measured lift attempts, leave
bank-09 **pattern-closed only**. Do not product-wire TheoremsDeep into
generated Theorems.

**Approach 3 (observation morphism, 2026-07-31):** transport Halt via script
observation quotient.

- **O4 GREEN (measured):** `bank09_product_kernel_at_canon` in `LiftKernel.lean`
  — product residual Halt at closed pin-shaped `bank09CanonCtx` via
  `blaster (timeout: 120)` (blasterProven; product SMT role). Proves product
  residual is solvable at the pin's own shape. **Not** a universal lift.
- **O1 GREEN (measured):** `LiftObs.lean` pure Lean — under full product hyps:
  bankIns=2, bankOuts=1, acctIns/Outs=1, inputLen=3, 2≤outputLen≤3,
  `0 ≤ balAfter`. Bank≠account dual-tag exclusion via `native_decide` hash
  inequality. Output length exact=3 deferred (attacker≠script).
- **O5.1 FAIL (measured):** free-leaf product pin-kernel via blaster hung
  >20m (see LiftKernel O5.1 note). Closed O4 works; free leaves do not
  collapse under product `spendingInputs` specialization.
- **O5.1b FAIL (measured 2026-07-31):** restricted free-leaf (only `balAfter`
  free, balBefore=0, withdrawn=1 fixed, model `0 ≤ balAfter`) still hung
  **600s timeout**, 0 Valid (`SCRATCH/bank09-o5-retry/o5-1b-build.log` on
  full residual product Prepared). Confirms free-leaf product kernel blocked
  even with one free Integer.
- **O5.2 GREEN (measured):** `LiftEq.lean` `bank09_deep_pin_eq_spendingInputs`
  — deep pin Term list `=` `spendingInputs` of pin ctx by `rfl`. Half of a
  prep-correctness bridge; **not** Halt transfer (prep specializations differ).
- **O5.8 FAIL (measured):** constructive structure-collapse of
  `product.prop (bank09MkPinCtx leaves)` under model — `simp` made no
  progress (product `spendingInputs` residual is not deep-pin-shaped).
  PreparedDeep under product PreProcess aborts (exit 134) during specialized
  CEK prep — cannot co-host deep+product residuals in productize Lake.
- **Phase D leave (2026-07-31):** bank-09 remains **pattern-closed only**.
  Measured O5 Halt-transfer approaches (free-leaf blaster hang, constructive
  collapse no-progress, prep co-host crash) do not yield
  `bank09_pinned_to_original`. Do not product-wire; anti-fake-close red.
  Future O5 needs prep-correctness TCB lemma or generator residual that
  collapses under product path without fake-close.

**Isolation A re-smoke (2026-07-31):** product residual counts-only Valid under
`BLASTER_LAKE_TIMEOUT_SECONDS=1200` (~925s; @600s lake timeout previously timed
out). That Valid is **not** `bank09_pinned_to_original` and does **not** flip
productClosed under anti-fake-close. Phase D leave stands.
-/
