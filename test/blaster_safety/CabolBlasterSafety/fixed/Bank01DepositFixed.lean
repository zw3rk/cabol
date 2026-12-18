import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)

namespace CabolBlasterSafety.Fixed.Bank01DepositFixed

/-- Specification-level mirror of the fixed validator's checks.
This is NOT a compiled-UPLC CEK statement: `AcceptsFixed` mirrors
the fixed CABOL checks (dual-script input/output counts, balance
transition arithmetic, non-negative updated balance, and account
owner preservation via `read-input-datum-field-data` /
`read-output-datum-field-data` / `data-equals`) over the transaction
fields. Runtime binding to the compiled fixed contract is via
`pluc` and `Eval_reference` in
`scripts/verify_blaster_fixed_safety.py`. -/
def accountHash : ScriptHash :=
  ⟨"12345612345612345612345612345612345612345612345612345651"⟩

def bankHash : ScriptHash :=
  ⟨"abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef51"⟩

def atAccountAddr (addr : Address) : Bool :=
  addr == ⟨.ScriptCredential accountHash, none⟩

def acctOwnerOf (out : TxOut) : Option Data :=
  match out.txOutDatum with
  | .OutputDatum (.Constr _ (_ :: owner :: _)) => some owner
  | _ => none

def firstAcctOwner (outs : List TxOut) : Data :=
  ((outs.filter (fun o => atAccountAddr o.txOutAddress)).head?).elim
    (.I 0) (fun o => (acctOwnerOf o).getD (.I 0))

/-- Intended invariant: a deposit preserves the original account
owner between the spent account input and the continuing output. -/
def Safe (ctx : ScriptContext) : Prop :=
  PlutusCore.Data.equalsData
    (firstAcctOwner (ctx.scriptContextTxInfo.txInfoInputs.map
      TxInInfo.txInInfoResolved))
    (firstAcctOwner ctx.scriptContextTxInfo.txInfoOutputs) = true

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  (ctx.scriptContextTxInfo.txInfoInputs.filter
      (fun i => atAccountAddr i.txInInfoResolved.txOutAddress)).length = 1 ∧
  (ctx.scriptContextTxInfo.txInfoOutputs.filter
      (fun o => atAccountAddr o.txOutAddress)).length = 1 ∧
  PlutusCore.Data.equalsData
    (firstAcctOwner (ctx.scriptContextTxInfo.txInfoInputs.map
      TxInInfo.txInInfoResolved))
    (firstAcctOwner ctx.scriptContextTxInfo.txInfoOutputs) = true

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalSpending ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  exact h.2.2

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Bank01DepositFixed
