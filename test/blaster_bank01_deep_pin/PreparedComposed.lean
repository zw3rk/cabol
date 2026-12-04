import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils
open PlutusCore.Integer (Integer)

/-!
# Single-prep pin composition for bank-01 (no second prep)

Product residual prepared once in `Prepared.lean`. Composed residual is the
product residual evaluated at `bank01DeepPinnedCtx` — definitional bridge for
product-side lift (mirrors bank-09 PreparedComposed).
-/

set_option maxHeartbeats 40000000

namespace applied_bank_01_composed

/-- Composed deep residual: product `.prop` at pin context. -/
noncomputable def prop
    (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext) :=
  applied_bank_01_deposit_owner_takeover_defect.prop
    (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)

/-- Composed deep exec: product `.exec` at pin context. -/
noncomputable def exec
    (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext) :=
  applied_bank_01_deposit_owner_takeover_defect.exec
    (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)

end applied_bank_01_composed

/-- Definitional bridge: composed prop = product prop at pin. -/
theorem applied_bank_01_composed_prop_eq_product_at_pin
    (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext) :
    applied_bank_01_composed.prop balBefore balAfter bankBefore bankAfter base =
      applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base) := by
  delta applied_bank_01_composed.prop
  exact Eq.refl _

/-- Definitional bridge: composed exec = product exec at pin. -/
theorem applied_bank_01_composed_exec_eq_product_at_pin
    (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext) :
    applied_bank_01_composed.exec balBefore balAfter bankBefore bankAfter base =
      applied_bank_01_deposit_owner_takeover_defect.exec
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base) := by
  delta applied_bank_01_composed.exec
  exact Eq.refl _
