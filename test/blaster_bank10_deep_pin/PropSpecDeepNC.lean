import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
Opaque / NC guard for bank-10 deep pin.

Bank-10 residual succeeds for all free leaves under the deep pin (model True).
NC: opaque residual without prop_spec is not the product Valid path; the
product Theorems use rw prop_spec only. Document that model-false is
unavailable when model is True — guard is that goal still requires prop_spec
bridge (cannot blaster residual alone for Valid product artifact).
-/

-- Residual holds at the exploit point (negative second balance).
theorem bank10_deep_negative_accepted :
    ∀ (base : ScriptContext),
      bank10_deep_residual (-100 : Integer) (1000 : Integer) base := by
  intro base
  exact bank10_deep_residual_of_model (-100) 1000 base trivial
