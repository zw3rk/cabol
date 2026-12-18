-- Bank 02 (mutual exclusion): intended safety invariant is falsified.
-- Safe: no accepted transaction simultaneously (a) spends the account
-- with the no-signature IncreaseBalance branch, (b) remains unsigned
-- by the account owner, and (c) pays the attacker.
-- The bank interprets the withdrawal while the account accepts the
-- increase branch without the owner signature.
open CardanoLedgerApi.V3.Contexts

private def owner00 : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"

private def increaseBranch (ctx : ScriptContext) : Bool :=
  match ctx.scriptContextRedeemer with
  | .Constr 0 _ => true
  | _ => false

private def ownerSigned (ctx : ScriptContext) : Bool :=
  ctx.scriptContextTxInfo.txInfoSignatories.any (fun s => equalsByteString s owner00)

private def attackerPaid (ctx : ScriptContext) : Bool :=
  let attacker : Address := ⟨.PubKeyCredential owner00, none⟩
  ctx.scriptContextTxInfo.txInfoOutputs.any (fun o =>
    equalsData (IsData.toData o.txOutAddress) (IsData.toData attacker) &&
    (0 < lovelaceOf o.txOutValue))

def Safe (ctx : ScriptContext) : Prop :=
  !(increaseBranch ctx && !ownerSigned ctx && attackerPaid ctx)

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference02 (c : ScriptContext) : State :=
  match bank_02_mutual_exclusion_increase_branch_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference02 (c : ScriptContext) : State :=
  match bank_02_mutual_exclusion_increase_branch_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference02 ctx)).isSome = true

private def ctxStar02 : ScriptContext :=
  let acctDatum := Data.Constr 0 [.I 3, .B owner00]
  let attacker : Address := ⟨.PubKeyCredential owner00, none⟩
  let acctIn := out cabolScriptHash_account_script (lovelaceValue 3) acctDatum
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 2, .B owner00])
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 1) (Data.Constr 0 [])
  let attackerOut : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [IsData.toData attacker, .I 1, .I 1, .I 2]
  spend [] [] [⟨ref 0, acctIn⟩] [acctOut, bankOut, attackerOut] acctDatum r

theorem witness_violates_safety :
    Canonical ctxStar02 ∧ Accepts ctxStar02 ∧ ¬ Safe ctxStar02 := by
  have hr : (findRedeemer ctxStar02.scriptContextScriptInfo.toScriptPurpose
      ctxStar02.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar02.scriptContextRedeemer) = true := by
    change (some ctxStar02.scriptContextRedeemer ==
      some ctxStar02.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar02, spend, out, increaseBranch, ownerSigned, attackerPaid, lovelaceValue, IsData.toData, mkDataConstr]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar02 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference02 ctxStar02)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
