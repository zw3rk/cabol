import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep
set_option maxHeartbeats 0
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
theorem deposit_owner_can_be_taken_over :
    forall (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext),
      bank01_deep_model balBefore balAfter bankBefore bankAfter base →
      bank01_deep_residual balBefore balAfter bankBefore bankAfter base := by
  intro balBefore balAfter bankBefore bankAfter base h
  exact bank01_deep_goal balBefore balAfter bankBefore bankAfter base h
