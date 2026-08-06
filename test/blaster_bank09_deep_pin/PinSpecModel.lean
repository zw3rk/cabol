/-!
# Pin-Success measurement (bank-09 productized)

PinSpecModel: Success(pin)→model; PinSpecNeg: G_pin non-vacuity.
-/

import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec
set_option maxHeartbeats 80000000
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

/-- Success(pin) → 0 ≤ balAfter (free leaves). -/
theorem bank09_pin_success_to_model
    (balBefore balAfter withdrawn : Integer) (base : ScriptContext)
    (hPin : isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop
      (bank09DeepPinnedCtx balBefore balAfter withdrawn base))) :
    0 ≤ balAfter := by blaster (timeout: 60)
