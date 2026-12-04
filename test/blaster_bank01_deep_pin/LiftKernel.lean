import Blaster
import PlutusCore.Data
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.Prepared
import CabolBlaster.PreparedComposed
import CabolBlaster.PinnedConversion
import CabolBlaster.Spec

/-!
# Bank-01 product residual at closed pin (kernel evidence)

O4-class: product residual Halt at closed model-ok pin leaves.
**Not** free-leaf Halt. **Not** `pinned_to_original` / product-close.

Real universal lift (Codex strategy-24 REVISE) still requires:
1. product residual success at pin with **symbolic** leaves (or leaves extracted from hyps)
2. observational congruence: hyps ⇒ Success(product pin) → Success(product ctx)
-/

set_option maxHeartbeats 200000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Integer (Integer)
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

def bank01PBaseInfo : TxInfo :=
  { txInfoInputs := [], txInfoReferenceInputs := [], txInfoOutputs := []
    txInfoFee := (1 : Integer), txInfoMint := [], txInfoTxCerts := [], txInfoWdrl := []
    txInfoValidRange := Data.Constr 0 [], txInfoSignatories := [], txInfoRedeemers := []
    txInfoData := [], txInfoId := { data := "" }, txInfoVotes := [], txInfoProposalProcedures := []
    txInfoCurrentTreasuryAmount := Data.Constr 0 [], txInfoTreasuryDonation := Data.Constr 0 [] }

def bank01PBaseCtx : ScriptContext :=
  { scriptContextTxInfo := bank01PBaseInfo
    scriptContextRedeemer := Data.Constr 0 []
    scriptContextScriptInfo := ScriptInfo.SpendingScript bank01BankInRef (some (Data.Constr 0 [])) }

/-- Closed model-ok leaves: balAfter = balBefore + (bankAfter − bankBefore), 0 ≤ balAfter. -/
def bank01ClosedPinCtx : ScriptContext :=
  bank01DeepPinnedCtx (0 : Integer) (1 : Integer) (100 : Integer) (101 : Integer) bank01PBaseCtx

/-- Product residual Halt at closed pin (Blaster Valid). -/
theorem bank01_product_kernel_at_closed_pin :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop bank01ClosedPinCtx) := by
  blaster (timeout: 180)

/-- Composed residual at closed leaves = product residual at closed pin. -/
theorem bank01_composed_eq_product_closed_pin :
    applied_bank_01_composed.prop (0 : Integer) (1 : Integer) (100 : Integer) (101 : Integer)
        bank01PBaseCtx =
      applied_bank_01_deposit_owner_takeover_defect.prop bank01ClosedPinCtx := by
  delta applied_bank_01_composed.prop
  rfl


/-- Free-leaf product residual Halt at pin under model (conservation + non-neg).

    Measured Valid (blasterProven) in bank-01 workdir ~2s. Symbolic leaves.
    Completes half of the real lift seam (Codex strategy-24). -/
theorem bank01_product_at_pin_of_model
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext)
    (hModel : balAfter = balBefore + (bankAfter - bankBefore) ∧ 0 ≤ balAfter) :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) := by
  blaster (timeout: 120)


/-- Unconditional free-leaf product residual Halt at pin structure.

    Measured Valid without model hyp (blasterProven ~1s). Shows G_pin is
    tautological at pin — pin Success cannot carry proof leverage for a
    non-theatrical universal lift under current residual shape. -/
theorem bank01_product_at_pin_unconditional
    (balBefore balAfter bankBefore bankAfter : Integer)
    (base : ScriptContext) :
    isSuccessful
      (applied_bank_01_deposit_owner_takeover_defect.prop
        (bank01DeepPinnedCtx balBefore balAfter bankBefore bankAfter base)) := by
  blaster (timeout: 120)
