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

#import_uplc ctf10Compiled PlutusV3 textual "artifacts/ctf_10_king_of_cardano_extra_continuation_defect.uplc"

def compiledBody : Term :=
  match ctf10Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference10 (c : ScriptContext) : State :=
  match ctf10Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference10 (c : ScriptContext) : State :=
  match ctf10Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference10 ctx)).isSome = true

def kingHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x40"⟩

/-- Intended safety invariant: an accepted overthrow produces at
most one king-script continuation output. -/
def Safe (ctx : ScriptContext) : Prop :=
  (ctx.scriptContextTxInfo.txInfoOutputs.filter (fun out => atScript out kingHash)).length ≤ 1

def prevKingPKH : PubKeyHash := ⟨"1111111111111111111111111111"⟩

def prevKingAddr : Address := ⟨.PubKeyCredential prevKingPKH, none⟩

def attackerPKH : PubKeyHash := ⟨"2222222222222222222222222222"⟩

def attackerAddr : Address := ⟨.PubKeyCredential attackerPKH, none⟩

def uniqPolicy : PlutusCore.ByteString.ByteString := ⟨"dddddddddddddddddddddddddddd"⟩

def uniqName : PlutusCore.ByteString.ByteString := ⟨"king"⟩

def tokenEntry : Data × Data := (.B uniqPolicy, .Map [(.B uniqName, .I 1)])

def kingDatum : Data := .Constr 0 [IsData.toData prevKingAddr, .I 0]

def attackerDatum : Data := .Constr 0 [IsData.toData attackerAddr, .I 0]

def kingAddr : Address := ⟨.ScriptCredential kingHash, none⟩

/-- Lovelace amount 5 in the CABOL `("", "")` lovelace convention
(the generated `lookupCoin` for the previous-bid check uses the
empty policy and token names). -/
def prevBidValue : Value := [(Data.B "", Data.Map [(Data.B "", Data.I 5)])]

/-- Canonical extra-continuation counterexample: two king outputs,
the unique token preserved exactly once. The generated linkage
decode bounds outputs to at most 2 and value policies to at most 1
per value, so the previous-bid payment rides on the second king
output at the king script address named in the redeemer (verified
accepting on `pluc`). -/
def exampleCtx : ScriptContext :=
  spendCtx (rangeData 0 1000000) [] []
    [⟨refN 0, outScript kingHash [tokenEntry] kingDatum⟩]
    [outScript kingHash [tokenEntry] attackerDatum,
     outScript kingHash prevBidValue attackerDatum]
    kingDatum
    (.Constr 0 [IsData.toData kingAddr, .I 5, IsData.toData attackerAddr,
                .B uniqPolicy, .B uniqName])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference10 exampleCtx)).isSome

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
  · simp [Safe, exampleCtx, spendCtx, atScript, kingHash, outScript]

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
