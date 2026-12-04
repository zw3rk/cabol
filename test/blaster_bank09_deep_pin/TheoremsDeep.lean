import Blaster
import PlutusCore.Integer
import CardanoLedgerApi.V3
import CabolBlaster.PropSpecDeep
import CabolBlaster.PreparedDeep

set_option maxHeartbeats 0

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)

/-!
Product Theorems for bank-09 deep-pin residual path.

Residual: `applied_bank_09_deep.prop` (twin-bank structure-concrete leaves).
Proof: `rw [bank09_deep_prop_spec]` then exact on model (no blasterProven).
-/

theorem twin_bank_can_double_satisfy_withdrawal :
    forall (balBefore balAfter withdrawn : Integer)
      (base : ScriptContext),
      bank09_deep_model balBefore balAfter withdrawn base →
      bank09_deep_residual balBefore balAfter withdrawn base := by
  intro balBefore balAfter withdrawn base h
  exact bank09_deep_goal balBefore balAfter withdrawn base h
