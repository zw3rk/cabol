import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-- Opaque NC: residual fails when conservation is broken (balAfter wrong). -/
theorem bank08_deep_opaque_counterexample :
    ∀ (base : ScriptContext),
      ¬ bank08_deep_residual (100 : Integer) (0 : Integer) (0 : Integer) (0 : Integer) base := by
  intro base hRes
  have hModel := bank08_deep_model_of_residual 100 0 0 0 base hRes
  -- model requires 0 = 100 + (0 - 0) = 100, contradiction
  have ⟨hEq, _⟩ := hModel
  have : (0 : Integer) ≠ 100 := by native_decide
  exact this (by
    have : (0 : Integer) = 100 + (0 - 0) := hEq
    simpa using this)
