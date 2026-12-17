import Blaster
import PlutusCore.Integer
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

-- Reverse-only transport. No forward implication is assumed.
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

set_option maxRecDepth 12000

private theorem failsIfNonnegative {k : Bool → PlutusCore.UPLC.CekMachine.State} {x : Integer}
    (h : ¬ x < 0) (reject : ¬ isSuccessful (k true)) :
    cabolScanReturn k (PlutusCore.Integer.lessThanEqualsInteger 0 x) ↔ False := by
  change cabolScanReturn k (decide (0 ≤ x)) ↔ False
  rw [decide_eq_true (Int.le_of_not_gt h)]
  exact iff_false_intro reject

private theorem nonnegativeRejected (negativeBal : Integer) (base : ScriptContext)
    (h : ¬ negativeBal < 0) :
    isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx negativeBal base)) ↔ False := by
  cabolScanDecision
  apply failsIfNonnegative h
  exact fun f => f

attribute [local irreducible] applied_bank_10_transfer_negative_second_output_defect.prop

theorem bank10_pin_success_to_model
    (negativeBal : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx negativeBal base))) :
    negativeBal < 0 := by
  exact Classical.byContradiction (fun h => (nonnegativeRejected _ base h).mp hPin)
theorem bank10_pin_nonneg_fails :
    ¬ isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx (0 : Integer) bank10EmptyBase)) := by
  exact (nonnegativeRejected 0 bank10EmptyBase (by decide)).mp
