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

def bank01EmptyBase : ScriptContext :=
  { scriptContextTxInfo :=
      { txInfoInputs := [], txInfoReferenceInputs := [], txInfoOutputs := []
        txInfoFee := (1 : Integer), txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
        txInfoValidRange := Data.Constr 0 [], txInfoSignatories := [], txInfoRedeemers := []
        txInfoData := [], txInfoId := { data := "" }, txInfoVotes := [], txInfoProposalProcedures := []
        txInfoCurrentTreasuryAmount := Data.Constr 0 [], txInfoTreasuryDonation := Data.Constr 0 [] }
    scriptContextRedeemer := Data.Constr 0 []
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank01BankInRef (some (Data.Constr 0 [])) }

set_option maxRecDepth 12000

private theorem andGate {k : Bool → PlutusCore.UPLC.CekMachine.State} {b : Bool} {p q : Prop}
    (test : b = true ↔ p) (no : ¬isSuccessful (k false)) (yes : isSuccessful (k true) ↔ q) :
    cabolScanReturn k b ↔ p ∧ q := by
  unfold cabolScanReturn
  rw [← test, ← yes]
  cases b <;> simp [no]

private theorem lastGate {k : Bool → PlutusCore.UPLC.CekMachine.State} {b : Bool} {p : Prop}
    (test : b = false ↔ p) (no : ¬isSuccessful (k true)) (yes : isSuccessful (k false)) :
    cabolScanReturn k b ↔ p := by
  unfold cabolScanReturn
  rw [← test]
  cases b <;> simp [no, yes]

private theorem pinIff
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) ↔
    balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter := by
  cabolScanDecision
  apply andGate
  · change (balAfter == (balBefore + (bankAfter - bankBefore))) = true ↔ _
    exact beq_iff_eq
  · exact fun h => h
  cabolScanDecision
  apply lastGate
  · change decide (balAfter < 0) = false ↔ _
    simp
  · exact fun h => h
  · exact True.intro

-- Transport uses only the proved equivalence. Keep the name linter from
-- normalizing the entire residual when inspecting a success hypothesis.
attribute [local irreducible] applied_bank_01_deposit_owner_takeover_defect.prop

/-- model → Success(pin) free leaves. -/
theorem bank01_model_to_pin_success
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hModel : balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter) :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) := by
  exact Iff.mpr (pinIff balBefore balAfter bankBefore bankAfter base) hModel

/-- Success(pin) → model free leaves (non-vacuous reverse). -/
theorem bank01_pin_success_to_model
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hPin : isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base))) :
    balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter := by
  exact Iff.mp (pinIff balBefore balAfter bankBefore bankAfter base) hPin
