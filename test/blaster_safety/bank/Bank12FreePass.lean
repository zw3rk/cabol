-- Bank 12 (free pass): intended safety invariant is falsified.
-- Safe: every accepted cheque redemption carries a unique cheque-id
-- field (at least six redeemer fields) that can be consumed once.
-- The compiled account validator binds the key to the owner but the
-- signed payload is only the amount: with no cheque id, nonce, or
-- consumed-cheque state, the same cheque is a replayable free pass.
open CardanoLedgerApi.V3.Contexts

private def redeemerFieldCount (ctx : ScriptContext) : Nat :=
  match ctx.scriptContextRedeemer with
  | .Constr _ fs => fs.length
  | _ => 0

def Safe (ctx : ScriptContext) : Prop :=
  6 ≤ redeemerFieldCount ctx

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference12 (c : ScriptContext) : State :=
  match bank_12_free_pass_replay_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term. The real `runSteps` CEK cannot reduce here (the
-- Ed25519 builtin is opaque in the Lean model), so the `#guard`
-- checks the fast runtime CEK; verify_bank.py independently replays
-- the same counterexample on Haskell `pluc` and `Eval_reference`.
private def fastReference12 (c : ScriptContext) : State :=
  match bank_12_free_pass_replay_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference12 ctx)).isSome = true

private def ctxStar12 : ScriptContext :=
  let ownerPKH := bsOfBytes [0, 139, 71, 132, 77, 146, 129, 47, 195, 13, 31, 10, 201, 182, 251, 243, 135, 120, 204, 186, 157, 184, 49, 42, 217, 7, 144, 121]
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let key := bsOfBytes [129, 57, 119, 14, 168, 125, 23, 95, 86, 163, 84, 102, 195, 76, 126, 204, 203, 141, 138, 145, 180, 238, 55, 162, 93, 246, 15, 91, 143, 201, 179, 148]
  let sig := bsOfBytes [95, 9, 70, 84, 116, 215, 0, 18, 116, 181, 208, 2, 127, 49, 78, 106, 98, 81, 183, 16, 66, 151, 249, 25, 157, 70, 73, 8, 13, 229, 38, 90, 81, 80, 180, 50, 168, 75, 99, 98, 40, 39, 35, 221, 77, 74, 83, 51, 205, 216, 130, 29, 97, 223, 223, 243, 245, 13, 201, 162, 108, 237, 34, 13]
  let datum := Data.Constr 0 [.I 3, .B ownerPKH]
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) (Data.Constr 0 [])
  let acctIn := out cabolScriptHash_account_script (lovelaceValue 3) datum
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 2, .B ownerPKH])
  let attacker : Address := ⟨.PubKeyCredential owner, none⟩
  let attackerOut : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [.I 1, .B key, .B sig, .I 2, IsData.toData attacker]
  spend [] [] [⟨ref 0, bank⟩, ⟨ref 1, acctIn⟩] [acctOut, attackerOut] datum r

theorem witness_violates_safety :
    Canonical ctxStar12 ∧ Accepts ctxStar12 ∧ ¬ Safe ctxStar12 := by
  have hr : (findRedeemer ctxStar12.scriptContextScriptInfo.toScriptPurpose
      ctxStar12.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar12.scriptContextRedeemer) = true := by
    change (some ctxStar12.scriptContextRedeemer ==
      some ctxStar12.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe redeemerFieldCount
    simp [ctxStar12, spend]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar12 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (fastReference12 ctxStar12)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
