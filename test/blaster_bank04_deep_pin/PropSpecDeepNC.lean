import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CardanoLedgerApi.V1.Scripts
import CabolBlaster.PropSpecDeep

set_option maxHeartbeats 0
open CardanoLedgerApi.V3
open CardanoLedgerApi.V1.Scripts
open PlutusCore.Integer (Integer)

/-- Negative control: residual alone (no model) must not close Valid. -/
theorem bank04_deep_opaque_nc
    (bankBefore bankAfter forgedBal withdrawn : Integer)
    (attackerPk : PubKeyHash)
    (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
    (base : ScriptContext) :
    bank04_deep_residual bankBefore bankAfter forgedBal withdrawn attackerPk
      bankInRef acctInRef base := by
  unfold bank04_deep_residual
  blaster (timeout: 5)
