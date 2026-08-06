/-!
# Pin-Success measurement (bank-09 productized)

PinSpecModel: Success(pin)→model; PinSpecNeg: G_pin non-vacuity.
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

def bank09EmptyBase : ScriptContext :=
  { scriptContextTxInfo :=
      { txInfoInputs := [], txInfoReferenceInputs := [], txInfoOutputs := []
        txInfoFee := (1 : Integer), txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := Data.Constr 0 [], txInfoSignatories := [], txInfoRedeemers := []
        txInfoData := [], txInfoId := { data := "" }, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 0 [], txInfoTreasuryDonation := Data.Constr 0 [] }
    scriptContextRedeemer := Data.Constr 0 []
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank09BankInRef0 (some (Data.Constr 0 [])) }

-- model-ok: balAfter >= 0
theorem bank09_pin_model_ok :
    isSuccessful
      (applied_bank_09_twin_bank_double_satisfaction_defect.prop
        (bank09DeepPinnedCtx (0 : Integer) (1 : Integer) (0 : Integer) bank09EmptyBase)) := by
  blaster (timeout: 180)

-- non-neg fail: balAfter = -1
theorem bank09_pin_neg_fails :
    ¬ isSuccessful
      (applied_bank_09_twin_bank_double_satisfaction_defect.prop
        (bank09DeepPinnedCtx (0 : Integer) (-1 : Integer) (0 : Integer) bank09EmptyBase)) := by
  blaster (timeout: 180)
