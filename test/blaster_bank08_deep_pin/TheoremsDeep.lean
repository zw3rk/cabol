import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

theorem self_collision_can_escape_account_token :
    forall (balBefore balAfter bankBefore bankAfter : Integer)
      (base : ScriptContext),
      bank08_deep_model balBefore balAfter bankBefore bankAfter base →
      bank08_deep_residual balBefore balAfter bankBefore bankAfter base := by
  intro balBefore balAfter bankBefore bankAfter base h
  exact bank08_deep_goal balBefore balAfter bankBefore bankAfter base h
