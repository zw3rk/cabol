import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep
set_option maxHeartbeats 0
open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
theorem token_escape_deposit_can_succeed :
    forall (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext),
      bank07_deep_model balBefore balAfter bankBefore bankAfter base →
      bank07_deep_residual balBefore balAfter bankBefore bankAfter base := by
  intro balBefore balAfter bankBefore bankAfter base h
  exact bank07_deep_goal balBefore balAfter bankBefore bankAfter base h
