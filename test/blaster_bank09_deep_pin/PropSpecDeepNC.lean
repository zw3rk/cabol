import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
Opaque / NC guard for bank-09 deep pin.

1. Proven counterexample: residual fails when balAfter < 0 (via prop_spec).
2. Product path requires prop_spec — opaque residual alone is not the Valid path.
-/

theorem bank09_deep_opaque_counterexample :
    ∀ (base : ScriptContext),
      ¬ bank09_deep_residual (0 : Integer) (-1 : Integer) (100 : Integer) base := by
  intro base hRes
  have hModel := bank09_deep_model_of_residual 0 (-1) 100 base hRes
  -- model requires 0 ≤ -1, contradiction
  have : ¬ (0 ≤ (-1 : Integer)) := by native_decide
  exact this hModel

-- Model smoke with false model is not inhabited under residual (covered above).
