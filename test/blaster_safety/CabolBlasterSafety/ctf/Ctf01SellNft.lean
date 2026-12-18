import CabolBlasterSafety.Common
import PlutusCore.UPLC

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.Term

set_option maxRecDepth 100000

#import_uplc ctf01Compiled PlutusV3 textual "artifacts/ctf_01_sell_nft_shared_payment_defect.uplc"

def compiledBody : Term :=
  match ctf01Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference01 (c : ScriptContext) : State :=
  match ctf01Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference01 (c : ScriptContext) : State :=
  match ctf01Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference01 ctx)).isSome = true

/-- Intended safety invariant: every sale input is matched by a
distinct seller-payment output (payments at least the price), so one
payment cannot satisfy two sale validators. -/
def sellerOf (d : Data) : Option Data :=
  match d with | .Constr _ (a :: _) => some a | _ => none

def priceOf (d : Data) : Option Integer := fieldInt d 1

def isSaleInput (ctx : ScriptContext) (inp : TxInInfo) : Bool :=
  match inp.txInInfoResolved.txOutDatum with
  | .OutputDatum d =>
      (sellerOf d == sellerOf ((spendingDatum ctx).getD (.I 0))) &&
      (priceOf d == priceOf ((spendingDatum ctx).getD (.I 0)))
  | _ => false

def paysSeller (ctx : ScriptContext) (out : TxOut) : Bool :=
  match spendingDatum ctx with
  | some d => (IsData.toData out.txOutAddress == (sellerOf d).getD (.I 0)) &&
      (CabolBlasterSafety.Common.lovelaceOf out.txOutValue >= (priceOf d).getD 0)
  | none => false

def Safe (ctx : ScriptContext) : Prop :=
  (ctx.scriptContextTxInfo.txInfoInputs.filter (isSaleInput ctx)).length ≤
  (ctx.scriptContextTxInfo.txInfoOutputs.filter (paysSeller ctx)).length

def sellerPKH : PubKeyHash := ⟨"1111111111111111111111111111"⟩

def sellerAddr : Address := ⟨.PubKeyCredential sellerPKH, none⟩

def saleDatum : Data := .Constr 0 [IsData.toData sellerAddr, .I 5]

/-- Canonical shared-payment counterexample: two sale inputs with the
same seller/price, one seller payment output. -/
def exampleCtx : ScriptContext :=
  spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, outScript ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x01"⟩
        (lovelaceValue 7) saleDatum⟩,
     ⟨refN 1, outScript ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x01"⟩
        (lovelaceValue 7) saleDatum⟩]
    [⟨sellerAddr, lovelaceValue 5, .NoOutputDatum, none⟩]
    saleDatum (.Constr 0 [.B ""])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference01 exampleCtx)).isSome

theorem witness_violates_safety :
    CanonicalSpending exampleCtx ∧ Accepts exampleCtx ∧ ¬ Safe exampleCtx := by
  refine ⟨?_, ?_, ?_⟩
  · refine ⟨?_, ?_, ?_, ?_⟩
    · simp [exampleCtx, spendCtx]
    · simp [exampleCtx, spendCtx, refN]
    · decide
    · rfl
  · unfold Accepts
    decide +kernel
  · intro h
    have hin : (exampleCtx.scriptContextTxInfo.txInfoInputs.filter
        (isSaleInput exampleCtx)).length = 2 := by
      simp [isSaleInput, exampleCtx, spendCtx, outScript, saleDatum, sellerAddr,
        sellerOf, priceOf, spendingDatum, fieldInt,
        PlutusCore.Data.Data.beq_iff_eq]
    have hout : (exampleCtx.scriptContextTxInfo.txInfoOutputs.filter
        (paysSeller exampleCtx)).length = 1 := by
      have hpay : paysSeller exampleCtx
          ⟨sellerAddr, lovelaceValue 5, .NoOutputDatum, none⟩ = true := by
        simp [paysSeller, exampleCtx, spendCtx, spendingDatum, sellerOf, priceOf,
          saleDatum, sellerAddr, fieldInt, CabolBlasterSafety.Common.lovelaceOf,
          CabolBlasterSafety.Common.assetQty_lovelace]
      show (List.filter (paysSeller exampleCtx)
        [⟨sellerAddr, lovelaceValue 5, .NoOutputDatum, none⟩]).length = 1
      simp [hpay]
    simp [Safe, hin, hout] at h

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
