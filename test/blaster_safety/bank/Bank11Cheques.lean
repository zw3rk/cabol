-- Bank 11 (cheques): intended safety invariant is falsified.
-- Safe: the cheque key is bound to the account owner
-- (blake2b_224(chequeKey) equals the datum owner PKH).
-- The compiled account validator verifies only that some key signed
-- the amount; it never ties the key to the account owner, so an
-- attacker-signed cheque spends the victim account.
open CardanoLedgerApi.V3.Contexts

private def chequeKeyBytesOf (ctx : ScriptContext) : PlutusCore.ByteString.ByteString :=
  match ctx.scriptContextRedeemer with
  | .Constr _ (_ :: (.B k) :: _) => k
  | _ => ""

private def datumOwnerOf (ctx : ScriptContext) : Data :=
  match ctx.scriptContextScriptInfo with
  | .SpendingScript _ (some (.Constr _ (_ :: owner :: _))) => owner
  | _ => Data.B ""

def Safe (ctx : ScriptContext) : Prop :=
  fastEqData
    (Data.B (bsOfBytes (fastBlake2b224 (bytesOfBS (chequeKeyBytesOf ctx)))))
    (datumOwnerOf ctx) = true

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference11 (c : ScriptContext) : State :=
  match bank_11_cheques_unbound_key_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term. The real `runSteps` CEK cannot reduce here (the
-- Ed25519 builtin is opaque in the Lean model), so the `#guard`
-- checks the fast runtime CEK; verify_bank.py independently replays
-- the same counterexample on Haskell `pluc` and `Eval_reference`.
private def fastReference11 (c : ScriptContext) : State :=
  match bank_11_cheques_unbound_key_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (spendingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference11 ctx)).isSome = true

private def ctxStar11 : ScriptContext :=
  let victim : PlutusCore.ByteString.ByteString := "victimvictimvictimvictim1234"
  let owner : PlutusCore.ByteString.ByteString := "1234567890123456789012345678"
  let key := bsOfBytes [138, 136, 227, 221, 116, 9, 241, 149, 253, 82, 219, 45, 60, 186, 93, 114, 202, 103, 9, 191, 29, 148, 18, 27, 243, 116, 136, 1, 180, 15, 111, 92]
  let sig := bsOfBytes [181, 242, 236, 29, 38, 124, 142, 131, 17, 228, 132, 6, 50, 157, 132, 200, 216, 211, 80, 235, 186, 120, 174, 4, 128, 196, 87, 229, 184, 217, 124, 137, 1, 34, 140, 152, 44, 214, 0, 253, 70, 163, 84, 86, 98, 140, 218, 230, 112, 100, 97, 112, 99, 173, 123, 135, 248, 153, 21, 30, 171, 28, 177, 15]
  let datum := Data.Constr 0 [.I 3, .B victim]
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) (Data.Constr 0 [])
  let acctIn := out cabolScriptHash_account_script (lovelaceValue 3) datum
  let acctOut := out cabolScriptHash_account_script (lovelaceValue 3)
    (.Constr 0 [.I 2, .B victim])
  let attacker : Address := ⟨.PubKeyCredential owner, none⟩
  let attackerOut : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [.I 1, .B key, .B sig, .I 2, IsData.toData attacker]
  spend [] [] [⟨ref 0, bank⟩, ⟨ref 1, acctIn⟩] [acctOut, attackerOut] datum r

theorem witness_violates_safety :
    Canonical ctxStar11 ∧ Accepts ctxStar11 ∧ ¬ Safe ctxStar11 := by
  have hr : (findRedeemer ctxStar11.scriptContextScriptInfo.toScriptPurpose
      ctxStar11.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar11.scriptContextRedeemer) = true := by
    change (some ctxStar11.scriptContextRedeemer ==
      some ctxStar11.scriptContextRedeemer) = true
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
    (h ctxStar11 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (fastReference11 ctxStar11)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
