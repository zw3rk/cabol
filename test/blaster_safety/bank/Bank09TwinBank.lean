-- Bank 09 (twin bank): intended safety invariant is falsified.
-- Safe: at most one bank-script input is spent (no twin bank can
-- double-satisfy the single bank continuation).
-- The compiled bank validator requires only at least one bank input,
-- so two bank inputs each validate against the same continuation.
open CardanoLedgerApi.V3.Contexts

def Safe (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoInputs.countP
    (fun i => cabolHasScriptAddress cabolScriptHash_bank_script i.txInInfoResolved) ≤ 1

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference09 (c : ScriptContext) : State :=
  match bank_09_twin_bank_double_satisfaction_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference09 (c : ScriptContext) : State :=
  match bank_09_twin_bank_double_satisfaction_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference09 ctx)).isSome = true

private def ctxStar09 : ScriptContext :=
  let d := Data.Constr 0 []
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let accountBefore := out cabolScriptHash_account_script
    (lovelaceValue 1 ++ token) (.Constr 0 [.I 3])
  let accountAfter := out cabolScriptHash_account_script
    (lovelaceValue 1 ++ token) (.Constr 0 [.I 2])
  let attacker : Address := ⟨.PubKeyCredential owner, none⟩
  let payout : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [.I 3, .I 2, IsData.toData attacker, .I 1]
  spend [] [] [⟨ref 0, bank⟩, ⟨ref 1, bank⟩, ⟨ref 2, accountBefore⟩]
    [bank, accountAfter, payout] d r

theorem witness_violates_safety :
    Canonical ctxStar09 ∧ Accepts ctxStar09 ∧ ¬ Safe ctxStar09 := by
  have hr : (findRedeemer ctxStar09.scriptContextScriptInfo.toScriptPurpose
      ctxStar09.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar09.scriptContextRedeemer) = true := by
    change (some ctxStar09.scriptContextRedeemer ==
      some ctxStar09.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar09, spend, out, cabolHasScriptAddress, cabolScriptCredentialMatches, cabolScriptHash_account_script, cabolScriptHash_bank_script, PlutusCore.Data.eqData]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar09 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference09 ctxStar09)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
