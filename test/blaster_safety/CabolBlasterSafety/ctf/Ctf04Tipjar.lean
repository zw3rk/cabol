import CabolBlasterSafety.Common
import PlutusCore.UPLC

open CabolBlasterSafety.Common
open CardanoLedgerApi.V3
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V1.Value
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.Term

set_option maxRecDepth 100000

#import_uplc ctf04Compiled PlutusV3 textual "artifacts/ctf_04_tipjar_unbounded_message_defect.uplc"

def compiledBody : Term :=
  match ctf04Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference04 (c : ScriptContext) : State :=
  match ctf04Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference04 (c : ScriptContext) : State :=
  match ctf04Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference04 ctx)).isSome = true

def tipjarHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x34"⟩

/-- Intended safety invariant: the updated message list in the
redeemer is bounded (at most 5 messages). -/
def Safe (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (.List msgs :: _) => msgs.length ≤ 5
  | _ => False

def ownerBytes : PlutusCore.ByteString.ByteString := ⟨"1111111111111111111111111111"⟩

def longMsg : Data :=
  .B ⟨"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"⟩

def updatedMessages : Data := .List (List.replicate 20 longMsg)

def datumIn : Data := .Constr 0 [.B ownerBytes, .List []]

def datumOut : Data := .Constr 0 [.B ownerBytes, updatedMessages]

/-- Canonical unbounded-message counterexample: minimum tip paid,
owner preserved, but 20 oversized messages are attached. -/
def exampleCtx : ScriptContext :=
  spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, outScript tipjarHash (lovelaceValue 5000000) datumIn⟩]
    [outScript tipjarHash (lovelaceValue 10000000) datumOut]
    datumIn (.Constr 0 [updatedMessages, .I 10000000])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference04 exampleCtx)).isSome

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
  · simp [Safe, exampleCtx, spendCtx, updatedMessages, longMsg]

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
