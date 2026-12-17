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

Kernel-checked pin_success_to_model / model_to_pin for free leaves.
Imported by UniversalLift; not a product-final (TheoremsDeep) closer.
-/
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

set_option maxRecDepth 12000

private theorem eqGate {k : Bool → PlutusCore.UPLC.CekMachine.State} {a b : Integer}
    (no : ¬ isSuccessful (k false)) (yes : isSuccessful (k true)) :
    cabolScanReturn k (PlutusCore.Integer.equalsInteger a b) ↔ a = b := by
  change isSuccessful (k (a == b)) ↔ a = b
  rw [← beq_iff_eq]
  cases a == b <;> simp [yes, no]

private theorem pinIff (forgedBal bankBefore bankAfter withdrawn : Integer) (base : ScriptContext) :
    isSuccessful (applied_bank_04_lifecycle_forged_account_defect.prop
      (bank04DeepPinnedCtx forgedBal bankBefore bankAfter withdrawn base)) ↔
    forgedBal + (bankAfter - bankBefore) = 0 := by
  cabolScanDecision
  apply eqGate
  · exact fun h => h
  · exact True.intro

attribute [local irreducible] applied_bank_04_lifecycle_forged_account_defect.prop

/-- Model: forged + (after - before) = 0. -/
theorem bank04_model_to_pin_success
    (forgedBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext)
    (hModel : forgedBal + (bankAfter - bankBefore) = 0) :
    isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop
        (bank04DeepPinnedCtx forgedBal bankBefore bankAfter withdrawn base)) := by
  exact (pinIff forgedBal bankBefore bankAfter withdrawn base).mpr hModel

/-- Success(pin) → model free leaves. -/
theorem bank04_pin_success_to_model
    (forgedBal bankBefore bankAfter withdrawn : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_04_lifecycle_forged_account_defect.prop
        (bank04DeepPinnedCtx forgedBal bankBefore bankAfter withdrawn base))) :
    forgedBal + (bankAfter - bankBefore) = 0 := by
  exact (pinIff forgedBal bankBefore bankAfter withdrawn base).mp hPin
