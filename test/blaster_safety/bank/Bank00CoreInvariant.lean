-- Bank 00 (core invariant): intended safety invariant is falsified.
-- Safe: every accepted withdraw/update preserves non-negative account
-- balance (no account-script output carries a negative balance).
-- The compiled bank validator never bounds the withdrawal by the
-- starting balance nor checks the resulting balance sign.
open CardanoLedgerApi.V3.Contexts

private def outDatumBal (o : TxOut) : Integer :=
  match o.txOutDatum with
  | .OutputDatum (.Constr _ (.I n :: _)) => n
  | _ => 0

def Safe (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoOutputs.all
    (fun o => !(cabolHasScriptAddress cabolScriptHash_account_script o) ||
      (0 ≤ outDatumBal o)) = true

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference00 (c : ScriptContext) : State :=
  match bank_00_core_invariant_overdraw_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference00 (c : ScriptContext) : State :=
  match bank_00_core_invariant_overdraw_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference00 ctx)).isSome = true

private def ctxStar00 : ScriptContext :=
  let d := Data.Constr 0 []
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let attacker : Address := ⟨.PubKeyCredential owner, none⟩
  let bankIn := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 1) d
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3) (.Constr 0 [.I (-1)])
  let attackerOut : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [.B owner, IsData.toData attacker, .I (-1), .I 1, .I 1]
  spend [owner] [] [⟨ref 0, bankIn⟩] [bankOut, acctOut, attackerOut] d r

theorem witness_violates_safety :
    Canonical ctxStar00 ∧ Accepts ctxStar00 ∧ ¬ Safe ctxStar00 := by
  have hr : (findRedeemer ctxStar00.scriptContextScriptInfo.toScriptPurpose
      ctxStar00.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar00.scriptContextRedeemer) = true := by
    change (some ctxStar00.scriptContextRedeemer ==
      some ctxStar00.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar00, spend, out, outDatumBal, cabolHasScriptAddress, cabolScriptCredentialMatches]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar00 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference00 ctxStar00)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
