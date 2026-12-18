import CabolBlasterSafety.Common

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)

namespace CabolBlasterSafety.Fixed.Bank03IncreaseBalanceFixed

/-- Specification-level mirror of the fixed validator's checks.
This is NOT a compiled-UPLC CEK statement: `AcceptsFixed` mirrors
the fixed CABOL checks (bank input present via
`count-tx-inputs-at-script`, account continuation present, output
balance greater than datum balance, owner preserved) over the
transaction fields. Runtime binding to the compiled fixed contract
is via `pluc` and `Eval_reference` in
`scripts/verify_blaster_fixed_safety.py`. -/
def bankHash : ScriptHash :=
  ⟨"abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdef53"⟩

def accountHash : ScriptHash :=
  ⟨"12345612345612345612345612345612345612345612345612345653"⟩

def atScriptHash (sh : ScriptHash) (addr : Address) : Bool :=
  addr == ⟨.ScriptCredential sh, none⟩

def datumBalOf (out : TxOut) : Integer :=
  match out.txOutDatum with
  | .OutputDatum d => (fieldInt d 0).getD 0
  | _ => 0

def firstAcctOutBal (ctx : ScriptContext) : Integer :=
  ((ctx.scriptContextTxInfo.txInfoOutputs.filter
      (fun o => atScriptHash accountHash o.txOutAddress)).head?).elim
    0 datumBalOf

def spendingDatumBal (ctx : ScriptContext) : Integer :=
  match spendingDatum ctx with
  | some d => (fieldInt d 0).getD 0
  | none => 0

def bankInputPresent (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoInputs.any (fun i =>
    atScriptHash bankHash i.txInInfoResolved.txOutAddress) = true

/-- Intended invariant: every accepted balance increase is backed
by a bank input spent in the same transaction (no unbacked increase;
a non-increasing continuation is also safe). -/
def Safe (ctx : ScriptContext) : Prop :=
  firstAcctOutBal ctx ≤ spendingDatumBal ctx ∨ bankInputPresent ctx

def AcceptsFixed (ctx : ScriptContext) : Prop :=
  bankInputPresent ctx ∧
  spendingDatumBal ctx < firstAcctOutBal ctx

theorem safety_holds : ∀ ctx : ScriptContext,
    CanonicalSpending ctx → AcceptsFixed ctx → Safe ctx := by
  intro ctx _ h
  exact Or.inr h.1

#print axioms safety_holds

end CabolBlasterSafety.Fixed.Bank03IncreaseBalanceFixed
