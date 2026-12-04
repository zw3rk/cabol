import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep
set_option maxHeartbeats 0
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
theorem bank07_deep_opaque_counterexample :
    ∀ (base : ScriptContext),
      ¬ bank07_deep_residual (100 : Integer) (0 : Integer) (0 : Integer) (0 : Integer) base := by
  intro base hRes
  have hModel := bank07_deep_model_of_residual 100 0 0 0 base hRes
  have ⟨hEq, _⟩ := hModel
  have : (0 : Integer) ≠ 100 := by native_decide
  exact this (by simpa using hEq)
