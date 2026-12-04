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

Model is `negativeBal < 0` (defect leaf). CEK residual under the pin always
Halts; product residual conjoins the model so prop_spec is non-vacuous Iff.
NC: cannot treat CEK residual alone as the product Valid path without the
model conjunct (TheoremsDeep uses `rw prop_spec`).
-/

-- Residual holds at the defect point (negative second balance).
theorem bank10_deep_negative_accepted :
    ∀ (base : ScriptContext),
      bank10_deep_residual (-100 : Integer) (1000 : Integer) base := by
  intro base
  exact bank10_deep_residual_of_model (-100) 1000 base (by
    unfold bank10_deep_model
    native_decide)
