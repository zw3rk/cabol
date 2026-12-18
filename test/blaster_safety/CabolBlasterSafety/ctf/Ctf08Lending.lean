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

#import_uplc ctf08Compiled PlutusV3 textual "artifacts/ctf_08_lending_missing_borrower_payment_defect.uplc"

def compiledBody : Term :=
  match ctf08Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference08 (c : ScriptContext) : State :=
  match ctf08Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference08 (c : ScriptContext) : State :=
  match ctf08Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference08 ctx)).isSome = true

def lendingHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x38"⟩

/-- Intended safety invariant: every lending input's borrower is
paid at least the borrowed amount in some output. -/
def borrowerOf (d : Data) : Option Data :=
  match d with | .Constr _ (b :: _) => some b | _ => none

def amountOf (d : Data) : Option Integer := fieldInt d 2

def Safe (ctx : ScriptContext) : Prop :=
  ∀ inp ∈ ctx.scriptContextTxInfo.txInfoInputs,
    atScript inp.txInInfoResolved lendingHash →
    match inp.txInInfoResolved.txOutDatum with
    | .OutputDatum d =>
        ∃ out ∈ ctx.scriptContextTxInfo.txInfoOutputs,
          IsData.toData out.txOutAddress = (borrowerOf d).getD (.I 0) ∧
          CabolBlasterSafety.Common.lovelaceOf out.txOutValue ≥ (amountOf d).getD 0
    | _ => False

def firstBorrower : Address := ⟨.PubKeyCredential ⟨"1111111111111111111111111111"⟩, none⟩

def skippedBorrower : Address := ⟨.PubKeyCredential ⟨"2222222222222222222222222222"⟩, none⟩

def firstLoanDatum : Data := .Constr 0 [IsData.toData firstBorrower,
  IsData.toData firstBorrower, .I 5, .I 0, .I 1, .I 1, .I 0, .I 0, .I 0]

def loanDatum : Data := .Constr 0 [IsData.toData skippedBorrower,
  IsData.toData firstBorrower, .I 5, .I 0, .I 1, .I 1, .I 0, .I 0, .I 1]

def loanRedeemer : Data := .Constr 0 [IsData.toData firstBorrower, .I 5,
  IsData.toData skippedBorrower, .I 5]

/-- Canonical missing-borrower-payment counterexample (following
`test/blaster_witness/LendingDomain.lean`, order 0): the current
(second) lending input's borrower receives nothing. -/
def exampleCtx : ScriptContext :=
  let a : TxOut := outScript lendingHash (lovelaceValue 3) firstLoanDatum
  let b : TxOut := outScript lendingHash (lovelaceValue 4) loanDatum
  let pay : TxOut := ⟨firstBorrower, lovelaceValue 5, .NoOutputDatum, none⟩
  let base := spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, a⟩, ⟨refN 1, b⟩] [a, b, pay] loanDatum loanRedeemer
  let script := ScriptInfo.SpendingScript (refN 1) (some loanDatum)
  { base with
    scriptContextScriptInfo := script
    scriptContextTxInfo := { base.scriptContextTxInfo with
      txInfoRedeemers := [(script.toScriptPurpose, loanRedeemer)] } }

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference08 exampleCtx)).isSome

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
    have h2 := h ⟨refN 1, outScript lendingHash (lovelaceValue 4) loanDatum⟩
      (by simp [exampleCtx, spendCtx]) (by simp [atScript, lendingHash, outScript])
    simp [exampleCtx, spendCtx, outScript, loanDatum, borrowerOf, amountOf, firstBorrower,
      skippedBorrower, firstLoanDatum, CabolBlasterSafety.Common.lovelaceOf,
      CabolBlasterSafety.Common.assetQty_lovelace, lovelaceValue,
      PlutusCore.Data.equalsData_rfl, PlutusCore.Data.Data.beq_iff_eq,
      IsData.toData, CardanoLedgerApi.IsData.Class.mkDataConstr] at h2

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
