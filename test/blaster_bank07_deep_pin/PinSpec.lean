import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-!
# Pin-Success measurement (productized from residual campaign workdir)

Blaster-closed pin_success_to_model / model_to_pin for free leaves.
Imported by UniversalLift; not a product-final (TheoremsDeep) closer.
-/
set_option maxHeartbeats 80000000
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils
theorem bank07_model_to_pin_success
    (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext)
    (hModel : balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter) :
    isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop
      (bank07DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) := by blaster (timeout: 120)
theorem bank07_pin_success_to_model
    (balBefore balAfter bankBefore bankAfter : Integer) (base : ScriptContext)
    (hPin : isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop
      (bank07DeepPinnedCtx balBefore balAfter bankBefore bankAfter base))) :
    balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter := by blaster (timeout: 120)
