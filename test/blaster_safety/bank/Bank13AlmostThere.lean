-- Bank 13 (almost there): intended safety invariant is falsified.
-- Safe: the valid-cheque-id list bound by the amount signature holds
-- exactly the redeemed cheque id (the signature binds that one id).
-- The compiled account validator removes whichever id the redeemer
-- names, but the signature still authenticates only the amount, so a
-- signature issued for one id replays against another still-valid id.
open CardanoLedgerApi.V3.Contexts

private def chequeIdOf (ctx : ScriptContext) : Data :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (cid :: _) => cid
  | _ => Data.I 0

private def idsBeforeOf (ctx : ScriptContext) : Data :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (_ :: _ :: _ :: _ :: ids :: _) => ids
  | _ => Data.List []

def Safe (ctx : ScriptContext) : Prop :=
  fastEqData (idsBeforeOf ctx) (Data.List [chequeIdOf ctx]) = true

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference13 (c : ScriptContext) : State :=
  match bank_13_almost_there_cheque_id_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term. The real `runSteps` CEK cannot reduce here (the
-- Ed25519 builtin is opaque in the Lean model), so the `#guard`
-- checks the fast runtime CEK; verify_bank.py independently replays
-- the same counterexample on Haskell `pluc` and `Eval_reference`.
private def fastReference13 (c : ScriptContext) : State :=
  match bank_13_almost_there_cheque_id_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference13 ctx)).isSome = true

private def ctxStar13 : ScriptContext :=
  let ownerPKH := bsOfBytes [138, 149, 200, 237, 88, 131, 6, 234, 136, 134, 11, 84, 235, 12, 101, 231, 125, 250, 185, 153, 120, 156, 197, 230, 202, 0, 135, 153]
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let key := bsOfBytes [237, 73, 40, 198, 40, 209, 194, 198, 234, 233, 3, 56, 144, 89, 149, 97, 41, 89, 39, 58, 92, 99, 249, 54, 54, 193, 70, 20, 172, 135, 55, 209]
  let sig := bsOfBytes [150, 90, 141, 30, 61, 2, 181, 188, 49, 119, 96, 27, 147, 46, 33, 106, 142, 167, 216, 149, 173, 246, 204, 83, 168, 78, 113, 165, 95, 232, 214, 9, 89, 93, 75, 17, 35, 204, 30, 15, 230, 54, 203, 6, 11, 203, 11, 131, 94, 203, 6, 10, 238, 55, 159, 217, 184, 175, 227, 48, 180, 188, 12, 4]
  let idsBefore := Data.List [.I 7, .I 9]
  let idsAfter := Data.List [.I 7]
  let datum := Data.Constr 0 [.I 3, .B ownerPKH, idsBefore]
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) (Data.Constr 0 [])
  let acctIn := out cabolScriptHash_account_script (lovelaceValue 3) datum
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 2, .B ownerPKH, idsAfter])
  let attacker : Address := ⟨.PubKeyCredential owner, none⟩
  let attackerOut : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [.I 9, .I 1, .B key, .B sig, idsBefore, idsAfter, .I 2, IsData.toData attacker]
  spend [] [] [⟨ref 0, bank⟩, ⟨ref 1, acctIn⟩] [acctOut, attackerOut] datum r

theorem witness_violates_safety :
    Canonical ctxStar13 ∧ Accepts ctxStar13 ∧ ¬ Safe ctxStar13 := by
  have hr : (findRedeemer ctxStar13.scriptContextScriptInfo.toScriptPurpose
      ctxStar13.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar13.scriptContextRedeemer) = true := by
    change (some ctxStar13.scriptContextRedeemer ==
      some ctxStar13.scriptContextRedeemer) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    decide +kernel

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar13 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (fastReference13 ctxStar13)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
