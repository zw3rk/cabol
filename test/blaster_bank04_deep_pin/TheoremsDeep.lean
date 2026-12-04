import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CardanoLedgerApi.V1.Scripts
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open CardanoLedgerApi.V1.Scripts
open PlutusCore.Integer (Integer)

/-!
Product Theorems for bank-04 deep-pin residual path (Opus B).

Residual: `applied_bank_04_deep.prop` (structure-concrete leaves).
Proof: `rw [bank04_deep_prop_spec]` then exact on model (no blasterProven).
Opaque residual alone is Falsified (see PropSpecDeepNC).
-/

/-- Product goal: under arith model, deep residual succeeds. -/
theorem forged_account_can_drain_bank :
    forall (bankBefore bankAfter forgedBal withdrawn : Integer)
      (attackerPk : PubKeyHash)
      (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
      (base : ScriptContext),
      bank04_deep_model bankBefore bankAfter forgedBal withdrawn attackerPk
          bankInRef acctInRef base →
      bank04_deep_residual bankBefore bankAfter forgedBal withdrawn attackerPk
          bankInRef acctInRef base := by
  intro bankBefore bankAfter forgedBal withdrawn attackerPk bankInRef acctInRef base h
  exact bank04_deep_goal bankBefore bankAfter forgedBal withdrawn attackerPk
    bankInRef acctInRef base h
