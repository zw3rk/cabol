-- Bank 06 (free mint): intended safety invariant is falsified.
-- Safe: every accepted mint creates at most the authorized account
-- tokens (mint quantity of the current policy is at most 1).
-- The compiled minting policy only requires a bank input and a
-- positive quantity, so quantity 2 is accepted (see FreeMint witness).
open CardanoLedgerApi.V3.Contexts

private def currentPolicy06 : CurrencySymbol := ⟨"zzzzzzzzzzzzzzzzzzzzzzzzzzzz"⟩

private def mintQtyOf (ctx : ScriptContext) (policy token : PlutusCore.ByteString.ByteString) : Integer :=
  match ctx.scriptContextTxInfo.txInfoMint.find? (fun p => equalsData p.1 (Data.B policy)) with
  | some (_, Data.Map pairs) =>
      match pairs.find? (fun p => equalsData p.1 (Data.B token)) with
      | some (_, Data.I n) => n
      | _ => 0
  | _ => 0

def Safe (ctx : ScriptContext) : Prop :=
  mintQtyOf ctx currentPolicy06 "A" ≤ 1

def Canonical (ctx : ScriptContext) : Prop :=
  ctx.scriptContextTxInfo.txInfoFee = 1 ∧
  (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
    ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer) = true

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def reference06 (c : ScriptContext) : State :=
  match bank_06_free_mint_extra_account_token_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (mintingInputs c))) 10000

-- Kernel-reducible acceptance: fast CEK (Context.lean) over the same
-- compiled term; the `#guard` below also checks the real `runSteps` CEK.
private def fastReference06 (c : ScriptContext) : State :=
  match bank_06_free_mint_extra_account_token_defectObligationValidator.script with
  | .Program _ body => ftraceEnd 10000 (initialState (applyParams body (mintingInputs c)))

def Accepts (ctx : ScriptContext) : Prop :=
  (fromHaltState (fastReference06 ctx)).isSome = true

private def ctxStar06 : ScriptContext :=
  let d := Data.Constr 0 []
  let r := Data.Constr 0 []
  let bank := out cabolScriptHash_bank_script (lovelaceValue 3) d
  let base := spend [] [⟨cabolUtxoRef_config_utxo, bank⟩] [⟨ref 0, bank⟩] [bank] d r
  let script := ScriptInfo.MintingScript currentPolicy06
  { base with
    scriptContextTxInfo := { base.scriptContextTxInfo with
      txInfoMint := [(Data.B currentPolicy06, Data.Map [(Data.B "A", Data.I 2)])]
      txInfoRedeemers := [(script.toScriptPurpose, r)] }
    scriptContextScriptInfo := script }

theorem witness_violates_safety :
    Canonical ctxStar06 ∧ Accepts ctxStar06 ∧ ¬ Safe ctxStar06 := by
  have hr : (findRedeemer ctxStar06.scriptContextScriptInfo.toScriptPurpose
      ctxStar06.scriptContextTxInfo.txInfoRedeemers ==
      some ctxStar06.scriptContextRedeemer) = true := by
    change (some (Data.Constr 0 []) == some (Data.Constr 0 [])) = true
    simp
  refine ⟨⟨?_, hr⟩, ?_, ?_⟩
  · decide
  · unfold Accepts
    decide +kernel
  · unfold Safe
    simp [ctxStar06, spend, out, mintQtyOf, currentPolicy06]

theorem safety_falsified :
    ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx) := by
  intro h
  exact witness_violates_safety.2.2
    (h ctxStar06 witness_violates_safety.1 witness_violates_safety.2.1)

#guard (fromHaltState (reference06 ctxStar06)).isSome
#print axioms safety_falsified
#print axioms witness_violates_safety
