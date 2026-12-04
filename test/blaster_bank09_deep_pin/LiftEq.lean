import CardanoLedgerApi.V3
import PlutusCore.Integer
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-!
# Approach 3 O5.2 — pin Term list = spendingInputs (definitional)

Pure Lean (`rfl`). Shows deep-pin input construction is the same
`[toTerm pinnedCtx]` that product residual uses via `spendingInputs`.

This is **not** product residual Halt transfer (prep specializations differ:
deep leaves free Integers in residual; product residual keeps symbolic ctx).
O5.1 free-leaf product blaster hung; this lemma only pins the Term equality
half of a future prep-correctness bridge.

`bank09DeepPinnedCtx` lives in `PinnedConversion` (shared with single-prep
composition in `PreparedComposed`).
-/

set_option maxHeartbeats 400000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-- O5.2: deep pin Term list is definitionally `spendingInputs` of the pin ctx. -/
theorem bank09_deep_pin_eq_spendingInputs
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) :
    bank09DeepPinnedSpendingInputs balBefore balAfter withdrawn base =
      spendingInputs (bank09DeepPinnedCtx balBefore balAfter withdrawn base) := by
  rfl
