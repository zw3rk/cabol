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
Opaque / NC guard for bank-04 deep pin.

Proven counterexample: residual fails when conservation is broken
(forgedBal=1, bankAfter=bankBefore=0 → model false). Product path requires
prop_spec — opaque residual alone is not Valid.
-/

theorem bank04_deep_opaque_counterexample :
    ∀ (attackerPk : PubKeyHash)
      (bankInRef acctInRef : CardanoLedgerApi.V3.TxOutRef)
      (base : ScriptContext),
      ¬ bank04_deep_residual (0 : Integer) (0 : Integer) (1 : Integer) (0 : Integer)
          attackerPk bankInRef acctInRef base := by
  intro attackerPk bankInRef acctInRef base hRes
  have hModel :=
    bank04_deep_model_of_residual 0 0 1 0 attackerPk bankInRef acctInRef base hRes
  -- model requires 0 = 1 + (0 - 0) = 1
  have : ¬ ((0 == Int.add (1 : Integer) (Int.sub 0 0)) = true) := by native_decide
  exact this hModel

-- Explicit rebuild-log success marker (runs after the counterexample typechecks).
#eval IO.println "bank04_deep_opaque_counterexample: OK (constructive NC)"
