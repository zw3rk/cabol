-- Bank 04 (lifecycle): intended safety invariant is falsified.
-- Safe: every accepted lifecycle transition operates only on
-- authentic bank account tokens (account inputs carry the account
-- token under the account script policy).
-- No account validator runs at account creation, so a forged account
-- output with an arbitrary balance is later accepted by the bank.
open CardanoLedgerApi.V3.Contexts

private def valueHasAccountToken (v : Value) : Bool :=
  match v.find? (fun p => equalsData p.1 (Data.B cabolScriptHash_account_script)) with
  | some (_, Data.Map pairs) =>
      pairs.any (fun p => equalsData p.1 (Data.B "A"))
  | _ => false

def Safe (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoInputs.all (fun i =>
    !(cabolHasScriptAddress cabolScriptHash_account_script i.txInInfoResolved) ||
    valueHasAccountToken i.txInInfoResolved.txOutValue) = true

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference04 (c : ScriptContext) : State :=
  match bank_04_lifecycle_forged_account_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference04 (c : ScriptContext) : State :=
  match bank_04_lifecycle_forged_account_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference04 ctx)).isSome = true

private def ctxStar04 : ScriptContext :=
  let d := Data.Constr 0 []
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let attacker : Address := ⟨.PubKeyCredential owner, none⟩
  let bankIn := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 1) d
  let forgedIn := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 3, .B owner])
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 0, .B owner])
  let r := Data.Constr 0 [IsData.toData attacker, .I 3, .I 1, .I 4, .I 3]
  spend [] [] [⟨ref 0, bankIn⟩, ⟨ref 1, forgedIn⟩] [bankOut, acctOut] d r

theorem witness_violates_safety :
    Canonical ctxStar04 ∧ Accepts ctxStar04 ∧ ¬ Safe ctxStar04 := by
  have hr : (findRedeemer ctxStar04.scriptContextScriptInfo.toScriptPurpose
      ctxStar04.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar04.scriptContextRedeemer) = true := by
    change (some ctxStar04.scriptContextRedeemer ==
      some ctxStar04.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar04, spend, out, valueHasAccountToken, cabolHasScriptAddress, cabolScriptCredentialMatches, cabolScriptHash_account_script, cabolScriptHash_bank_script, lovelaceValue, CardanoLedgerApi.V1.Value.singleton, CardanoLedgerApi.V1.Value.adaSymbol, CardanoLedgerApi.V1.Value.adaToken, PlutusCore.Data.eqData, List.find?_cons]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar04 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference04 ctxStar04)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
