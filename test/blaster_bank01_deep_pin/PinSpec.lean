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

def bank01EmptyBase : ScriptContext :=
  { scriptContextTxInfo :=
      { txInfoInputs := [], txInfoReferenceInputs := [], txInfoOutputs := []
        txInfoFee := (1 : Integer), txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := Data.Constr 0 [], txInfoSignatories := [], txInfoRedeemers := []
        txInfoData := [], txInfoId := { data := "" }, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 0 [], txInfoTreasuryDonation := Data.Constr 0 [] }
    scriptContextRedeemer := Data.Constr 0 []
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank01BankInRef (some (Data.Constr 0 [])) }

/-- model → Success(pin) free leaves. -/
theorem bank01_model_to_pin_success
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hModel : balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter) :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) := by
  blaster (timeout: 120)

/-- Success(pin) → model free leaves (non-vacuous reverse). -/
theorem bank01_pin_success_to_model
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base))) :
    balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter := by
  blaster (timeout: 120)
