/-!
# Pin-Success measurement (productized from residual campaign workdir)

Blaster-closed pin_success_to_model / model_to_pin for free leaves.
Imported by UniversalLift; not a product-final (TheoremsDeep) closer.
-/

import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

theorem bank10_model_to_pin_success
    (negativeBal : Integer)
    (base : ScriptContext)
    (hModel : negativeBal < 0) :
    isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx negativeBal base)) := by
  blaster (timeout: 120)

theorem bank10_pin_success_to_model
    (negativeBal : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx negativeBal base))) :
    negativeBal < 0 := by
  blaster (timeout: 120)
