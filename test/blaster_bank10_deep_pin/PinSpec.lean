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
# Pin-Success measurement (bank-10)

UniversalLift needs `bank10_pin_success_to_model` (Success(pin) → negativeBal < 0).
Measured lake-Valid reverse + G_pin pin_nonneg_fails under residual pin.
Forward model→Success free-leaf is NOT claimed (structure-dependent; CE when
negativeBal=-1 alone). Concrete pin Success is deferred; reverse is still the
GOAL I2 transport lemma used by product_success_congr.
-/
set_option maxHeartbeats 80000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

def bank10EmptyBase : ScriptContext :=
  { scriptContextTxInfo :=
      { txInfoInputs := [], txInfoReferenceInputs := [], txInfoOutputs := []
        txInfoFee := (1 : Integer), txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := Data.Constr 0 [], txInfoSignatories := [], txInfoRedeemers := []
        txInfoData := [], txInfoId := { data := "" }, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 0 [], txInfoTreasuryDonation := Data.Constr 0 [] }
    scriptContextRedeemer := Data.Constr 0 []
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank10BankInRef (some (Data.Constr 0 [])) }

/-- Success(pin) → model free leaves (UL transport). -/
theorem bank10_pin_success_to_model
    (negativeBal : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx negativeBal base))) :
    negativeBal < 0 := by
  blaster (timeout: 120)

/-- G_pin non-vacuity at non-negative leaf: ¬Success. -/
theorem bank10_pin_nonneg_fails :
    ¬ isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx (0 : Integer) bank10EmptyBase)) := by
  blaster (timeout: 180)
