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

def bank04EmptyBase2 : ScriptContext :=
  { scriptContextTxInfo :=
      { txInfoInputs := [], txInfoReferenceInputs := [], txInfoOutputs := []
        txInfoFee := (1 : Integer), txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := Data.Constr 0 [], txInfoSignatories := [], txInfoRedeemers := []
        txInfoData := [], txInfoId := { data := "" }, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 0 [], txInfoTreasuryDonation := Data.Constr 0 [] }
    scriptContextRedeemer := Data.Constr 0 []
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank04BankInRef (some (Data.Constr 0 [])) }

/-- Model: forged + (after - before) = 0. -/
theorem bank04_model_to_pin_success
    (forgedBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext)
    (hModel : forgedBal + (bankAfter - bankBefore) = 0) :
    isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop
        (bank04DeepPinnedCtx forgedBal bankBefore bankAfter withdrawn base)) := by
  blaster (timeout: 120)

/-- Success(pin) → model free leaves. -/
theorem bank04_pin_success_to_model
    (forgedBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop
        (bank04DeepPinnedCtx forgedBal bankBefore bankAfter withdrawn base))) :
    forgedBal + (bankAfter - bankBefore) = 0 := by
  blaster (timeout: 120)
