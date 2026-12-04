import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-! Pin-Success measurement (bank-05 OCCURS-2 hybrid). -/
set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

theorem bank05_model_to_pin_success
    (fakeBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext)
    (hModel : fakeBal + (bankAfter - bankBefore) = 0) :
    isSuccessful
      (applied_bank_05_misconfiguration_fake_config_defect.prop
        (bank05DeepPinnedCtx fakeBal bankBefore bankAfter withdrawn base)) := by
  blaster (timeout: 120)

theorem bank05_pin_success_to_model
    (fakeBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_05_misconfiguration_fake_config_defect.prop
        (bank05DeepPinnedCtx fakeBal bankBefore bankAfter withdrawn base))) :
    fakeBal + (bankAfter - bankBefore) = 0 := by
  blaster (timeout: 120)
