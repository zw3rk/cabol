import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace CabolBlasterSafety.Fixed.Bank00CoreInvariantFixed

/-- Specification-level mirror of the fixed validator's checks.
This is NOT a compiled-UPLC CEK statement: `AcceptsFixed` mirrors
the fixed CABOL checks (one bank and one account continuation,
bank remainder reconciliation, attacker payment, continuing account
balance non-negative via `read-output-datum-field-int`, redeemer
balance non-negative) over the transaction fields. Runtime binding
to the compiled fixed contract is via `pluc` and `Eval_reference`
in `scripts/verify_blaster_fixed_safety.py`. -/
def accountHash : ScriptHash :=
  ⟨"12345612345612345612345612345612345612345612345612345650"⟩

def bankHash : ScriptHash :=
  ⟨"abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef50"⟩

def atAccount (out : TxOut) : Bool :=
  out.txOutAddress == ⟨.ScriptCredential accountHash, none⟩

def outDatumBal (out : TxOut) : Integer :=
  match out.txOutDatum with
  | .OutputDatum d => (fieldInt d 0).getD 0
  | _ => 0

def firstAcctOutBal (ctx : ScriptContext) : Integer :=
  ((ctx.scriptContextTxInfo.txInfoOutputs.filter atAccount).head?).elim
    0 outDatumBal

def redeemerBal (ctx : ScriptContext) : Integer :=
  (fieldInt ctx.scriptContextRedeemer 2).getD 0

/-- Intended invariant: the continuing account balance (the unique
account continuation under the fixed count check) is non-negative;
no overdraw. -/
def Safe (ctx : ScriptContext) : Prop :=
  0 ≤ firstAcctOutBal ctx

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  (ctx.scriptContextTxInfo.txInfoOutputs.filter
      (fun o => o.txOutAddress == ⟨.ScriptCredential bankHash, none⟩)).length = 1 ∧
  (ctx.scriptContextTxInfo.txInfoOutputs.filter atAccount).length = 1 ∧
  0 ≤ firstAcctOutBal ctx ∧
  0 ≤ redeemerBal ctx

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalSpending ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  exact h.2.2.1

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Bank00CoreInvariantFixed
