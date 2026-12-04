import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep

set_option maxHeartbeats 0
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
Negative control: opaque residual alone is not a universal theorem.

Counterexample via prop_spec + false model (fakeBal=1, zero bank delta).
Blaster-on-residual-without-model does not report Valid
(`propspec-nc-blaster.log`: translateApp, not Valid).
-/

theorem bank05_model_false_at_1 :
    ∀ (base : ScriptContext),
      ¬ bank05_deep_model (0 : Integer) (0 : Integer) (1 : Integer) (0 : Integer) base := by
  intro base h
  unfold bank05_deep_model at h
  -- h : (0 == Int.add 1 (Int.sub 0 0)) = true
  have hne : (0 == Int.add (1 : Integer) (Int.sub 0 0)) = false := by
    native_decide
  rw [hne] at h
  -- h : false = true
  cases h

/-- Opaque residual is not always true. -/
theorem bank05_deep_opaque_counterexample
    (base : ScriptContext) :
    ¬ bank05_deep_residual (0 : Integer) (0 : Integer) (1 : Integer) (0 : Integer) base := by
  intro hRes
  exact (bank05_model_false_at_1 base)
    ((bank05_deep_prop_spec (0 : Integer) (0 : Integer) (1 : Integer) (0 : Integer) base).mp hRes)
