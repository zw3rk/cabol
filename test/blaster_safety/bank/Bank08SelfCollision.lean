-- Bank 08 (self-collision): intended safety invariant is falsified.
-- Safe: account validity tokens are conserved: the total quantity of
-- the account token at account-script inputs does not exceed the
-- total at account-script outputs.
-- The compiled bank validator locates only one account input/output
-- pair (count >= 1), so a second account input's token can escape to
-- an attacker output while the found pair satisfies the checks.
open CardanoLedgerApi.V3.Contexts

private def acctTokenQty (v : Value) : Integer :=
  match v.find? (fun p => equalsData p.1 (Data.B cabolScriptHash_account_script)) with
  | some (_, Data.Map pairs) =>
      match pairs.find? (fun p => equalsData p.1 (Data.B "A")) with
      | some (_, Data.I n) => n
      | _ => 0
  | _ => 0

private def totalAcctTokenIn (ctx : ScriptContext) : Integer :=
  ctx.scriptContextTxInfo.txInfoInputs.foldl (fun acc i =>
    if cabolHasScriptAddress cabolScriptHash_account_script i.txInInfoResolved
    then acc + acctTokenQty i.txInInfoResolved.txOutValue else acc) 0

private def totalAcctTokenOut (ctx : ScriptContext) : Integer :=
  ctx.scriptContextTxInfo.txInfoOutputs.foldl (fun acc o =>
    if cabolHasScriptAddress cabolScriptHash_account_script o
    then acc + acctTokenQty o.txOutValue else acc) 0

def Safe (ctx : ScriptContext) : Prop :=
  totalAcctTokenIn ctx ≤ totalAcctTokenOut ctx

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference08 (c : ScriptContext) : State :=
  match bank_08_self_collision_token_escape_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference08 (c : ScriptContext) : State :=
  match bank_08_self_collision_token_escape_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference08 ctx)).isSome = true

private def ctxStar08 : ScriptContext :=
  let d := Data.Constr 0 []
  let a := Data.Constr 0 [.I 3]
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let account := out cabolScriptHash_account_script v a
  let r := Data.Constr 0 [.I 3, .I 3, IsData.toData account.txOutAddress, .I 4, .I 4]
  spend [] [] [⟨ref 0, bank⟩, ⟨ref 1, account⟩, ⟨ref 2, account⟩] [bank, account] d r

theorem witness_violates_safety :
    Canonical ctxStar08 ∧ Accepts ctxStar08 ∧ ¬ Safe ctxStar08 := by
  have hr : (findRedeemer ctxStar08.scriptContextScriptInfo.toScriptPurpose
      ctxStar08.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar08.scriptContextRedeemer) = true := by
    change (some ctxStar08.scriptContextRedeemer ==
      some ctxStar08.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe totalAcctTokenIn totalAcctTokenOut
    simp [ctxStar08, spend, out, acctTokenQty, cabolHasScriptAddress, cabolScriptCredentialMatches, lovelaceValue, cabolScriptHash_account_script, cabolScriptHash_bank_script, CardanoLedgerApi.V1.Value.singleton, CardanoLedgerApi.V1.Value.adaSymbol, CardanoLedgerApi.V1.Value.adaToken, PlutusCore.Data.eqData, List.find?_cons]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar08 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference08 ctxStar08)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
