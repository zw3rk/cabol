import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CabolBlaster.Prepared
import CabolBlaster.ObsCongruenceProbeBase

/-!
# bank-09 one-arrangement observation-congruence probe

This compares the product residual on a witnessed three-input/two-output
arrangement with the same residual at `bank09_pin_of`.  It imports no generated
`Theorems` and assumes neither generated full hypotheses nor source hypotheses.
The proof-clean observation definitions and non-vacuity witness live in
`ObsCongruenceProbeBase` so they can be required green independently.
-/

set_option maxHeartbeats 80000000

open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.Utils

namespace Bank09CongruenceProbe

/-- Genuine one-arrangement experiment.  Its only semantic premise is equality
    of the nine PROCEDURE observations.  Projecting the attacker-payment field
    keeps unrelated observation equalities out of the heavy proof context. -/
theorem bank09_product_success_congruence_3x2
    (balBefore balAfter withdrawn : Integer)
    (hObs : bank09ObsEq
      (bank09Representative3x2Ctx balBefore balAfter withdrawn)
      (bank09_pin_of (bank09Representative3x2Ctx balBefore balAfter withdrawn))) :
    (isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09Representative3x2Ctx balBefore balAfter withdrawn)) ↔
      isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09_pin_of
            (bank09Representative3x2Ctx balBefore balAfter withdrawn)))) := by
  have hPay := congrArg bank09ProgramObs.attackerPayments hObs
  clear hObs
  blaster (timeout: 120)

end Bank09CongruenceProbe
