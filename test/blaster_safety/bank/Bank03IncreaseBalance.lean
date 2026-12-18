-- Bank 03 (increase balance): intended safety invariant is falsified.
-- Safe: every accepted balance increase is backed by an actual bank
-- input (deposit of funds) in the same transaction.
-- The compiled account validator only requires the balance to grow
-- and the owner to be preserved; no bank input is required.
open CardanoLedgerApi.V3.Contexts

private def datumBal (d : Data) : Integer :=
  match d with
  | .Constr _ (.I n :: _) => n
  | _ => 0

private def spendingDatumBal (ctx : ScriptContext) : Integer :=
  match ctx.scriptContextScriptInfo with
  | .SpendingScript _ (some d) => datumBal d
  | _ => 0

private def outDatumBal (o : TxOut) : Integer :=
  match o.txOutDatum with
  | .OutputDatum d => datumBal d
  | _ => 0

private def firstAcctOutBal (ctx : ScriptContext) : Integer :=
  match ctx.scriptContextTxInfo.txInfoOutputs.find? (cabolHasScriptAddress cabolScriptHash_account_script) with
  | some o => outDatumBal o
  | none => 0

def Safe (ctx : ScriptContext) : Prop :=
  firstAcctOutBal ctx ≤ spendingDatumBal ctx ∨
  ctx.scriptContextTxInfo.txInfoInputs.any (fun i =>
    cabolHasScriptAddress cabolScriptHash_bank_script i.txInInfoResolved)

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference03 (c : ScriptContext) : State :=
  match bank_03_increase_balance_without_deposit_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference03 (c : ScriptContext) : State :=
  match bank_03_increase_balance_without_deposit_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference03 ctx)).isSome = true

private def ctxStar03 : ScriptContext :=
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let acctDatum := Data.Constr 0 [.I 0, .B owner]
  let acctIn := out cabolScriptHash_account_script (lovelaceValue 3) acctDatum
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 70000000, .B owner])
  let r := Data.Constr 0 []
  spend [] [] [⟨ref 0, acctIn⟩] [acctOut] acctDatum r

theorem witness_violates_safety :
    Canonical ctxStar03 ∧ Accepts ctxStar03 ∧ ¬ Safe ctxStar03 := by
  have hr : (findRedeemer ctxStar03.scriptContextScriptInfo.toScriptPurpose
      ctxStar03.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar03.scriptContextRedeemer) = true := by
    change (some ctxStar03.scriptContextRedeemer ==
      some ctxStar03.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar03, spend, out, firstAcctOutBal, spendingDatumBal, datumBal, outDatumBal, cabolHasScriptAddress, cabolScriptCredentialMatches, cabolScriptHash_account_script, cabolScriptHash_bank_script, PlutusCore.Data.eqData, List.find?_cons]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar03 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference03 ctxStar03)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
