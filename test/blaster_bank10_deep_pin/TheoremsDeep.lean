import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
Product Theorems for bank-10 deep-pin residual path.

Residual: `applied_bank_10_deep.prop` (transfer structure-concrete leaves).
Proof: `rw [bank10_deep_prop_spec]` then exact on model (no blasterProven).
-/

theorem transfer_can_create_negative_second_account :
    forall (negativeBal bankLovelace : Integer)
      (base : ScriptContext),
      bank10_deep_model negativeBal bankLovelace base →
      bank10_deep_residual negativeBal bankLovelace base := by
  intro negativeBal bankLovelace base h
  exact bank10_deep_goal negativeBal bankLovelace base h
