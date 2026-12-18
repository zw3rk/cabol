import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace CabolBlasterSafety.Fixed.Ctf01SellNftFixed

/-- Specification-level mirror of the fixed validator's two CABOL
checks (seller-payment count and sale-input count). This is NOT a
compiled-UPLC CEK statement: `AcceptsFixed` mirrors the fixed CABOL
`count-tx-outputs-at-address-with-lovelace-at-least` and
`count-tx-inputs-at-script` checks over the transaction fields.
Runtime binding to the compiled fixed contract is via `pluc` and
`Eval_reference` in `scripts/verify_blaster_fixed_safety.py`. -/
def sellerOf (d : Data) : Option Data :=
  match d with | .Constr _ (a :: _) => some a | _ => none

def priceOf (d : Data) : Option Integer := fieldInt d 1

def paysSeller (ctx : ScriptContext) (out : TxOut) : Bool :=
  match spendingDatum ctx with
  | some d => (IsData.toData out.txOutAddress == (sellerOf d).getD (.I 0)) &&
      (CabolBlasterSafety.Common.lovelaceOf out.txOutValue >= (priceOf d).getD 0)
  | none => false

/-- The fixed sell-script hash bound in the CABOL
`REFERENCE-SCRIPT-CONTROL` (`SELL-SCRIPT`). -/
def sellHash : ScriptHash :=
  ⟨"abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef01"⟩

def atSellScript (inp : TxInInfo) : Bool :=
  inp.txInInfoResolved.txOutAddress ==
    ⟨.ScriptCredential sellHash, none⟩

def saleInputCount (ctx : ScriptContext) : Nat :=
  (ctx.scriptContextTxInfo.txInfoInputs.filter atSellScript).length

def paymentCount (ctx : ScriptContext) : Nat :=
  (ctx.scriptContextTxInfo.txInfoOutputs.filter (paysSeller ctx)).length

/-- Intended invariant: every sale input spendable under this
validator is matched by a distinct seller-payment output. -/
def Safe (ctx : ScriptContext) : Prop :=
  saleInputCount ctx ≤ paymentCount ctx

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  1 ≤ paymentCount ctx ∧ saleInputCount ctx ≤ paymentCount ctx

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalSpending ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  exact h.2

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Ctf01SellNftFixed
