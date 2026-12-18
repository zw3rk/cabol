-- Bank 07 (no mint, no problem): intended safety invariant is falsified.
-- Safe: whenever an account input carries the account validity token,
-- some account-script output still carries it (the token cannot leave
-- the continuing account UTxO).
-- The compiled bank validator counts accounts and checks the balance
-- transition but never requires the token in the account output.
open CardanoLedgerApi.V3.Contexts

private def hasAcctToken (v : Value) : Bool :=
  match v.find? (fun p => equalsData p.1 (Data.B cabolScriptHash_account_script)) with
  | some (_, Data.Map pairs) =>
      pairs.any (fun p => equalsData p.1 (Data.B "A"))
  | _ => false

def Safe (ctx : ScriptContext) : Prop :=
  !(ctx.scriptContextTxInfo.txInfoInputs.any (fun i =>
      cabolHasScriptAddress cabolScriptHash_account_script i.txInInfoResolved &&
      hasAcctToken i.txInInfoResolved.txOutValue)) ||
  ctx.scriptContextTxInfo.txInfoOutputs.any (fun o =>
    cabolHasScriptAddress cabolScriptHash_account_script o && hasAcctToken o.txOutValue)

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference07 (c : ScriptContext) : State :=
  match bank_07_no_mint_no_problem_token_escape_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference07 (c : ScriptContext) : State :=
  match bank_07_no_mint_no_problem_token_escape_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference07 ctx)).isSome = true

private def ctxStar07 : ScriptContext :=
  let d := Data.Constr 0 []
  let a := Data.Constr 0 [.I 3]
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 4 ++ token) d
  let account := out cabolScriptHash_account_script v a
  let plainAccount := out cabolScriptHash_account_script (lovelaceValue 3) a
  let r := Data.Constr 0 [.I 3, .I 3, IsData.toData bank.txOutAddress, .I 4, .I 4]
  spend [] [] [⟨ref 0, bank⟩, ⟨ref 1, account⟩] [bankOut, plainAccount] d r

theorem witness_violates_safety :
    Canonical ctxStar07 ∧ Accepts ctxStar07 ∧ ¬ Safe ctxStar07 := by
  have hr : (findRedeemer ctxStar07.scriptContextScriptInfo.toScriptPurpose
      ctxStar07.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar07.scriptContextRedeemer) = true := by
    change (some ctxStar07.scriptContextRedeemer ==
      some ctxStar07.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar07, spend, out, hasAcctToken, cabolHasScriptAddress, cabolScriptCredentialMatches, lovelaceValue, cabolScriptHash_account_script, cabolScriptHash_bank_script, CardanoLedgerApi.V1.Value.singleton, CardanoLedgerApi.V1.Value.adaSymbol, CardanoLedgerApi.V1.Value.adaToken, PlutusCore.Data.eqData, List.find?_cons]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar07 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference07 ctxStar07)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
