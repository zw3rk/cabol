import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
Product Theorems for bank-05 deep-pin residual path.

Residual: `applied_bank_05_deep.prop` (structure-concrete leaves).
Proof: `rw [bank05_deep_prop_spec]` then exact on model (no blasterProven).
-/

theorem fake_config_can_drain_bank :
    forall (bankBefore bankAfter fakeBal withdrawn : Integer)
      (base : ScriptContext),
      bank05_deep_model bankBefore bankAfter fakeBal withdrawn base →
      bank05_deep_residual bankBefore bankAfter fakeBal withdrawn base := by
  intro bankBefore bankAfter fakeBal withdrawn base h
  exact bank05_deep_goal bankBefore bankAfter fakeBal withdrawn base h
