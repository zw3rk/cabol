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
# Single-prep pin composition (no second prep command)

Product residual is prepared once in `Prepared.lean` via product
`spendingInputs` prep.

This module defines a *composed* deep residual as the product residual
evaluated at `bank09DeepPinnedCtx`. Definitional equalities:

  applied_bank_09_composed.prop leaves base
    = product.prop (bank09DeepPinnedCtx leaves base)
  applied_bank_09_composed.exec leaves base
    = product.exec (bank09DeepPinnedCtx leaves base)

so the product↔pin residual bridge is `rfl` (O5.2: pin Term list =
`spendingInputs` pin ctx). Does **not** re-run specialized CEK prep under
`bank09DeepPinnedSpendingInputs` — that second prep co-hosts poorly with
productize PreProcess (measured exit 134 / hang on full residual).

Pattern residualization (structure collapse at prep time for PropSpecDeep)
still uses second-prep `PreparedDeep` in isolation workdirs. Composition is
the product-side lift/bridge path only.
-/

set_option maxHeartbeats 40000000

namespace applied_bank_09_composed

/-- Composed deep residual: product `.prop` at pin context. -/
noncomputable def prop
    (balBefore balAfter withdrawn : Integer) (base : ScriptContext) :=
  applied_bank_09_twin_bank_double_satisfaction_defect.prop
    (bank09DeepPinnedCtx balBefore balAfter withdrawn base)

/-- Composed deep exec: product `.exec` at pin context. -/
noncomputable def exec
    (balBefore balAfter withdrawn : Integer) (base : ScriptContext) :=
  applied_bank_09_twin_bank_double_satisfaction_defect.exec
    (bank09DeepPinnedCtx balBefore balAfter withdrawn base)

end applied_bank_09_composed

/-- Same fuel budget as product prep (composition does not re-prepare). -/
def cabolBlasterPrepFuelComposed : Nat := cabolBlasterPrepFuel

/-- Definitional bridge: composed prop = product prop at pin.

    Use `delta` (not bare `rfl`) so Lean does not reduce the huge product
    residual/exec body while proving the composition identity. -/
theorem applied_bank_09_composed_prop_eq_product_at_pin
    (balBefore balAfter withdrawn : Integer) (base : ScriptContext) :
    applied_bank_09_composed.prop balBefore balAfter withdrawn base =
      applied_bank_09_twin_bank_double_satisfaction_defect.prop
        (bank09DeepPinnedCtx balBefore balAfter withdrawn base) := by
  delta applied_bank_09_composed.prop
  exact Eq.refl _

/-- Definitional bridge: composed exec = product exec at pin. -/
theorem applied_bank_09_composed_exec_eq_product_at_pin
    (balBefore balAfter withdrawn : Integer) (base : ScriptContext) :
    applied_bank_09_composed.exec balBefore balAfter withdrawn base =
      applied_bank_09_twin_bank_double_satisfaction_defect.exec
        (bank09DeepPinnedCtx balBefore balAfter withdrawn base) := by
  delta applied_bank_09_composed.exec
  exact Eq.refl _

/-- List-Term half of the bridge: pin inputs = spendingInputs pin ctx (O5.2). -/
theorem bank09_deep_pin_inputs_eq_spendingInputs
    (balBefore balAfter withdrawn : Integer) (base : ScriptContext) :
    bank09DeepPinnedSpendingInputs balBefore balAfter withdrawn base =
      spendingInputs (bank09DeepPinnedCtx balBefore balAfter withdrawn base) := by
  delta bank09DeepPinnedSpendingInputs
  exact Eq.refl _
