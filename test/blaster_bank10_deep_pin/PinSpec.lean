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
# Pin-Success measurement (bank-10) — reverse-only (forward Falsified)

Measured lake verdicts (U4, 2026-08-07):
  - `bank10_pin_success_to_model` (reverse, Success(pin) → negativeBal < 0):
    ✅ Valid. This is the GOAL I2 transport lemma used by `product_success_congr`
    in UniversalLift.
  - forward `negativeBal < 0 → Success(pin)`: ❌ **Falsified**, counterexample
    `negativeBal = -1` (see `test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`).
    The deep pin fixes inputs/outputs/signatories/fee, but
    `base.scriptContextTxInfo`'s remaining fields stay free, so residual CEK
    Success is NOT determined by `negativeBal` alone.
  - `bank10_pin_nonneg_fails` (G_pin non-vacuity): ✅ Valid.

Forward inhabitance is therefore reverse-only-**by-proof**, not an untried gap:
the concrete counterexample is recorded in the machine registry
(`pinSpecDirection: reverse-only` in `lode/BLASTER_STATUS.json`). The reverse
lemma remains the sound transport used by the residual product close.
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

/- Forward model → Success(pin) is FALSE: counterexample `negativeBal = -1`.

Under the deep pin every explicitly-fixed structural conjunct holds (1 bank
in/out, 2 account in/out, first account output datum field 0 = negativeBal,
attacker signed), but `base.scriptContextTxInfo` still carries the free fields
of the original context, so the residual CEK is not determined by
`negativeBal` alone. The blaster tactic finds `negativeBal = -1` with a base
context that fails residual CEK, falsifying the forward implication.

This is recorded as `pinSpecDirection: reverse-only` (forward Falsified) in the
machine registry. The reverse lemma above remains the sound GOAL I2 transport.

The forward theorem declaration is intentionally omitted: a Falsified goal
cannot be stated as a `theorem` (it would be an inconsistent axiom). The
measured counterexample lives in the evidence receipt and the docstring.
-/

/-- G_pin non-vacuity at non-negative leaf: ¬Success. -/
theorem bank10_pin_nonneg_fails :
    ¬ isSuccessful
      (applied_bank_10_transfer_negative_second_output_defect.prop
        (bank10DeepPinnedCtx (0 : Integer) bank10EmptyBase)) := by
  blaster (timeout: 180)
