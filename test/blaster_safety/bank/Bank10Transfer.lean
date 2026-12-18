-- Bank 10 (transfer): intended safety invariant is falsified.
-- Safe: every accepted transfer preserves non-negative account
-- balances (no account-script output carries a negative balance).
-- The compiled bank validator ties the first account output to the
-- negative redeemer balance and never bounds the second output.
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
private def reference10 (c : ScriptContext) : State :=
  match bank_10_transfer_negative_second_output_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference10 (c : ScriptContext) : State :=
  match bank_10_transfer_negative_second_output_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference10 ctx)).isSome = true

private def ctxStar10 : ScriptContext :=
  let d := Data.Constr 0 []
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let account := out cabolScriptHash_account_script v (.Constr 0 [.I 3])
  let negative := out cabolScriptHash_account_script v (.Constr 0 [.I (-1)])
  let r := Data.Constr 0 [.B owner, .I (-1), .I 4]
  spend [owner] [] [⟨ref 0, bank⟩, ⟨ref 1, account⟩, ⟨ref 2, account⟩]
    [bank, negative, account] d r

theorem witness_violates_safety :
    Canonical ctxStar10 ∧ Accepts ctxStar10 ∧ ¬ Safe ctxStar10 := by
  have hr : (findRedeemer ctxStar10.scriptContextScriptInfo.toScriptPurpose
      ctxStar10.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar10.scriptContextRedeemer) = true := by
    change (some ctxStar10.scriptContextRedeemer ==
      some ctxStar10.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar10, spend, out, outDatumBal, cabolHasScriptAddress, cabolScriptCredentialMatches, cabolScriptHash_account_script, cabolScriptHash_bank_script, PlutusCore.Data.eqData]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar10 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference10 ctxStar10)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
