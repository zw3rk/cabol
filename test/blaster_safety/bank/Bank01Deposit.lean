-- Bank 01 (deposit): intended safety invariant is falsified.
-- Safe: every accepted deposit preserves the original account owner
-- (account input owner equals account output owner).
-- The compiled bank validator checks the balance transition but never
-- the owner datum field, so the owner can be replaced by the attacker.
open CardanoLedgerApi.V3.Contexts

private def acctOwnerOf (o : TxOut) : Data :=
  match o.txOutDatum with
  | .OutputDatum (.Constr _ [_, owner]) => owner
  | _ => Data.B ""

private def firstAcctOwner (outs : List TxOut) : Data :=
  match outs.find? (cabolHasScriptAddress cabolScriptHash_account_script) with
  | some o => acctOwnerOf o
  | none => Data.B ""

def Safe (ctx : ScriptContext) : Prop :=
  equalsData
    (firstAcctOwner (ctx.scriptContextTxInfo.txInfoInputs.map TxInInfo.txInInfoResolved))
    (firstAcctOwner ctx.scriptContextTxInfo.txInfoOutputs)

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference01 (c : ScriptContext) : State :=
  match bank_01_deposit_owner_takeover_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference01 (c : ScriptContext) : State :=
  match bank_01_deposit_owner_takeover_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference01 ctx)).isSome = true

private def ctxStar01 : ScriptContext :=
  let d := Data.Constr 0 []
  let victim : PlutusCore.ByteString.ByteString := "victimvictimvictimvictim1234"
  let attacker : PlutusCore.ByteString.ByteString := "attackerattackerattacker1234"
  let bankIn := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let acctIn := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 3, .B victim])
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 3, .B attacker])
  let r := Data.Constr 0 [.B victim, .B attacker, .I 3, .I 4, .I 3, .I 4]
  spend [] [] [⟨ref 0, bankIn⟩, ⟨ref 1, acctIn⟩] [bankOut, acctOut] d r

theorem witness_violates_safety :
    Canonical ctxStar01 ∧ Accepts ctxStar01 ∧ ¬ Safe ctxStar01 := by
  have hr : (findRedeemer ctxStar01.scriptContextScriptInfo.toScriptPurpose
      ctxStar01.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar01.scriptContextRedeemer) = true := by
    change (some ctxStar01.scriptContextRedeemer ==
      some ctxStar01.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar01, spend, out, firstAcctOwner, acctOwnerOf, cabolHasScriptAddress, cabolScriptCredentialMatches, cabolScriptHash_account_script, cabolScriptHash_bank_script, PlutusCore.Data.eqData, List.find?_cons]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar01 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference01 ctxStar01)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
