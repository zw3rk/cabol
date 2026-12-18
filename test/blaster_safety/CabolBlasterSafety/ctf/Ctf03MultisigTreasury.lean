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

#import_uplc ctf03Compiled PlutusV3 textual "artifacts/ctf_03_multisig_treasury_forged_multisig_defect.uplc"

def compiledBody : Term :=
  match ctf03Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference03 (c : ScriptContext) : State :=
  match ctf03Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference03 (c : ScriptContext) : State :=
  match ctf03Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference03 ctx)).isSome = true

def multisigHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x12"⟩

/-- Intended safety invariant: every owner listed in the treasury
datum is an actual transaction signatory (genuine threshold), not
merely named in a companion datum field. -/
def ownersOf (d : Data) : List PlutusCore.ByteString.ByteString :=
  match d with
  | .Constr _ [_, .List fs] => fs.filterMap (fun | .B b => some b | _ => none)
  | _ => []

def Safe (ctx : ScriptContext) : Prop :=
  match spendingDatum ctx with
  | some d => ∀ b ∈ ownersOf d, (⟨b.data⟩ : PubKeyHash) ∈ ctx.scriptContextTxInfo.txInfoSignatories
  | none => False

def ownerPKH : PubKeyHash := ⟨"1111111111111111111111111111"⟩

def treasuryDatum : Data := .Constr 0 [.I 5, .List [.B "1111111111111111111111111111"]]

/-- Canonical forged-multisig counterexample (adapted from
`test/blaster_witness/Treasury.lean` with a nonempty owner set):
no signatories, but the companion multisig datum field 3 lists the
owner as "signed". -/
def exampleCtx : ScriptContext :=
  let recipient : TxOut :=
    outScript ⟨"1234567890123456789012345678"⟩ (lovelaceValue 5) treasuryDatum
  let payee : Data := IsData.toData recipient.txOutAddress
  let companion : TxOut :=
    outScript multisigHash (lovelaceValue 1)
      (.Constr 0 [.I 5, payee, .I 0, .List [.B "1111111111111111111111111111"]])
  spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, recipient⟩, ⟨refN 1, companion⟩] [recipient]
    treasuryDatum (.Constr 0 [.I 5, payee])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference03 exampleCtx)).isSome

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
  · simp [Safe, exampleCtx, spendingDatum, spendCtx, ownersOf, treasuryDatum]

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
