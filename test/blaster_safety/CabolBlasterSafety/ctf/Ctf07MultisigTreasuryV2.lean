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

#import_uplc ctf07Compiled PlutusV3 textual "artifacts/ctf_07_multisig_treasury_v2_token_escape_defect.uplc"

def compiledBody : Term :=
  match ctf07Compiled.script with | .Program _ body => body

-- Kernel-reducible acceptance: fast CEK (`ftraceEnd` in
-- `CabolBlasterSafety.Common`) over the same compiled term; the
-- `#guard` below also checks the real `runSteps` CEK.
private def reference07 (c : ScriptContext) : State :=
  match ctf07Compiled.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

private def fastReference07 (c : ScriptContext) : State :=
  match ctf07Compiled.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (PlutusCore.UPLC.Utils.fromHaltState (fastReference07 ctx)).isSome = true

def multisigHash : ScriptHash :=
  ⟨"\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\xAB\xCD\xEF\x37"⟩

def treasuryHash : ScriptHash :=
  ⟨"\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12\x34\x56\x12"⟩

/-- Intended safety invariant: the validation token consumed from
the multisig input is preserved at the multisig script, never
allowed to escape to an arbitrary address. -/
def Safe (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (.B pol :: .B name :: _) =>
      1 ≤ ctx.scriptContextTxInfo.txInfoOutputs.foldl
        (fun acc out => if atScript out multisigHash
                        then acc + assetQty out.txOutValue pol name else acc) 0
  | _ => False

def attackerPKH : PubKeyHash := ⟨"2222222222222222222222222222"⟩

def attackerAddr : Address := ⟨.PubKeyCredential attackerPKH, none⟩

def valPolicy : PlutusCore.ByteString.ByteString := ⟨"bbbbbbbbbbbbbbbbbbbbbbbbbbbb"⟩

def valName : PlutusCore.ByteString.ByteString := ⟨"token"⟩

def tokenEntry : Data × Data := (.B valPolicy, .Map [(.B valName, .I 1)])

def multisigDatum : Data :=
  .Constr 0 [.I 1, IsData.toData attackerAddr, .List [], .List []]

def treasuryDatum : Data := .Constr 0 [.I 5, .List []]

/-- Canonical token-escape counterexample: valid one-signer multisig
use paying the validation token out to the attacker. -/
def exampleCtx : ScriptContext :=
  spendCtx (rangeData 0 1000000) [attackerPKH] []
    [⟨refN 0, outScript multisigHash [tokenEntry] multisigDatum⟩,
     ⟨refN 1, outScript treasuryHash (lovelaceValue 1) treasuryDatum⟩]
    [⟨attackerAddr, [tokenEntry], .NoOutputDatum, none⟩]
    multisigDatum
    (.Constr 0 [.B valPolicy, .B valName, .B "2222222222222222222222222222",
                IsData.toData attackerAddr])

#guard (PlutusCore.UPLC.Utils.fromHaltState (reference07 exampleCtx)).isSome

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
  · simp [Safe, exampleCtx, spendCtx, atScript, multisigHash, valPolicy, valName,
      attackerAddr, attackerPKH]

theorem safety_falsified :
    ¬ (∀ ctx, CanonicalSpending ctx → Accepts ctx → Safe ctx) :=
  fun h => absurd (h exampleCtx witness_violates_safety.1 witness_violates_safety.2.1)
    witness_violates_safety.2.2

#print axioms safety_falsified
#print axioms witness_violates_safety
