-- Bank 05 (misconfiguration): intended safety invariant is falsified.
-- Safe: every accepted action references the authentic bank
-- configuration UTXO (no reference input is the fake config UTXO).
-- The compiled bank validator trusts the referenced config without
-- proving it came from the real config UTXO (see Misconfiguration
-- witness in test/blaster_witness).
open CardanoLedgerApi.V3.Contexts

def Safe (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoReferenceInputs.all (fun ri =>
    !equalsData (IsData.toData ri.txInInfoOutRef)
      (IsData.toData cabolUtxoRef_fake_config_utxo)) = true

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference05 (c : ScriptContext) : State :=
  match bank_05_misconfiguration_fake_config_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference05 (c : ScriptContext) : State :=
  match bank_05_misconfiguration_fake_config_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference05 ctx)).isSome = true

private def ctxStar05 : ScriptContext :=
  let d := Data.Constr 0 []
  let a := Data.Constr 0 [.I 3]
  let token := [(Data.B cabolScriptHash_fake_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let account := out cabolScriptHash_fake_account_script v a
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 1) d
  let emptyAccount := out cabolScriptHash_fake_account_script (lovelaceValue 3) (.Constr 0 [.I 0])
  let r := Data.Constr 0 [IsData.toData emptyAccount.txOutAddress, .I 3, .I 1, .I 4, .I 3]
  spend [] [⟨cabolUtxoRef_fake_config_utxo, bank⟩] [⟨ref 0, bank⟩, ⟨ref 1, account⟩] [bankOut, emptyAccount] d r

theorem witness_violates_safety :
    Canonical ctxStar05 ∧ Accepts ctxStar05 ∧ ¬ Safe ctxStar05 := by
  have hr : (findRedeemer ctxStar05.scriptContextScriptInfo.toScriptPurpose
      ctxStar05.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar05.scriptContextRedeemer) = true := by
    change (some ctxStar05.scriptContextRedeemer ==
      some ctxStar05.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar05, spend, out, lovelaceValue, IsData.toData, equalsData]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar05 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference05 ctxStar05)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
