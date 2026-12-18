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

#import_uplc ctf09Compiled PlutusV3 textual "artifacts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.uplc"

def compiledBody : Term :=
  match ctf09Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference09 (c : ScriptContext) : State :=
  match ctf09Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (mintingInputs c))) 10000

private def fastReference09 (c : ScriptContext) : State :=
  match ctf09Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (mintingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference09 ctx)).isSome = true

def multisigHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x39"⟩

def policyId : PlutusCore.ByteString.ByteString := ⟨"cccccccccccccccccccccccccccc"⟩

def tokenName : PlutusCore.ByteString.ByteString := ⟨"validation"⟩

def attackerPKH : PubKeyHash := ⟨"2222222222222222222222222222"⟩

def attackerAddr : Address := ⟨.PubKeyCredential attackerPKH, none⟩

def updatedSignedUsers : Data := .List [.B "1111111111111111111111111111"]

/-- Intended safety invariant: no output at the attacker address
(redeemer field 2) carries any of the currently minted policy's
token named in the redeemer. -/
def Safe (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextRedeemer, ownCurrencySymbol ctx with
  | .Constr _ [_, _, atk], some pol =>
      ∀ out ∈ ctx.scriptContextTxInfo.txInfoOutputs,
        IsData.toData out.txOutAddress ≠ atk ∨
        (match ctx.scriptContextRedeemer with
         | .Constr _ (.B name :: _) => assetQty out.txOutValue pol name = 0
         | _ => False)
  | _, _ => False

def tokenEntry : Data × Data := (.B policyId, .Map [(.B tokenName, .I 1)])

def multisigDatum : Data :=
  .Constr 0 [.I 1, IsData.toData attackerAddr, .I 0, updatedSignedUsers]

/-- Canonical mint-theft counterexample: one validation token is
minted, the continuing multisig output preserves a token, and the
newly minted token goes to the attacker. -/
def exampleCtx : ScriptContext :=
  mintCtx policyId [(Data.B policyId, Data.Map [(Data.B tokenName, Data.I 1)])]
    [attackerPKH]
    [⟨refN 0, outPub attackerPKH (lovelaceValue 2)⟩]
    [outScript multisigHash [tokenEntry] multisigDatum,
     ⟨attackerAddr, [tokenEntry], .NoOutputDatum, none⟩]
    (.Constr 0 [.B tokenName, updatedSignedUsers, IsData.toData attackerAddr])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference09 exampleCtx)).isSome

theorem witness_violates_safety :
    CanonicalMinting exampleCtx ∧ Accepts exampleCtx ∧ ¬ Safe exampleCtx := by
  refine ⟨?_, ?_, ?_⟩
  · refine ⟨?_, ?_, ?_⟩
    · simp [exampleCtx, mintCtx]
    · simp [exampleCtx, mintCtx, ownCurrencySymbol]
    · rfl
  · unfold Accepts
    decide +kernel
  · intro h
    have h1 := h ⟨attackerAddr, [tokenEntry], .NoOutputDatum, none⟩
      (by simp [exampleCtx, mintCtx])
    simp [exampleCtx, mintCtx, ownCurrencySymbol, tokenName, policyId, tokenEntry,
      assetQty, valueOf] at h1

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalMinting ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
