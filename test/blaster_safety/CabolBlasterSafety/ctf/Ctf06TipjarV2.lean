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

#import_uplc ctf06Compiled PlutusV3 textual "artifacts/ctf_06_tipjar_v2_token_bloat_defect.uplc"

def compiledBody : Term :=
  match ctf06Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference06 (c : ScriptContext) : State :=
  match ctf06Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference06 (c : ScriptContext) : State :=
  match ctf06Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference06 ctx)).isSome = true

def tipjarHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x36"⟩

/-- Intended safety invariant: every tipjar-script continuation
output carries ADA only (no arbitrary native-token bloat). -/
def Safe (ctx : ScriptContext) : Prop :=
  ∀ out ∈ ctx.scriptContextTxInfo.txInfoOutputs, atScript out tipjarHash →
    ∀ kv ∈ out.txOutValue, kv.1 = Data.B ""

def ownerBytes : PlutusCore.ByteString.ByteString := ⟨"1111111111111111111111111111"⟩

def junkPolicy : PlutusCore.ByteString.ByteString := ⟨"aaaaaaaaaaaaaaaaaaaaaaaaaaaa"⟩

def junkName : PlutusCore.ByteString.ByteString := ⟨"junk"⟩

def junkEntry : Data × Data := (.B junkPolicy, .Map [(.B junkName, .I 1)])

def datumIn : Data := .Constr 0 [.B ownerBytes, .List []]

def datumOut : Data := .Constr 0 [.B ownerBytes, .List [.B "hi"]]

/-- Canonical token-bloat counterexample: minimum tip paid and the
pre-existing junk asset carried forward unchanged into the
continuation — bloat is preserved forever. -/
def exampleCtx : ScriptContext :=
  spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, outScript tipjarHash (lovelaceValue 5000000 ++ [junkEntry]) datumIn⟩]
    [outScript tipjarHash (lovelaceValue 10000000 ++ [junkEntry]) datumOut]
    datumIn (.Constr 0 [.List [.B "hi"], .I 10000000, .B junkPolicy, .B junkName, .I 1])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference06 exampleCtx)).isSome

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
    have h1 := h (outScript tipjarHash (lovelaceValue 10000000 ++ [junkEntry]) datumOut)
      (by simp [exampleCtx, spendCtx])
      (by simp [atScript, tipjarHash, outScript])
    have h2 := h1 junkEntry (by simp [junkEntry])
    simp [junkEntry, junkPolicy] at h2

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
