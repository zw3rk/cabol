private def exampleCtx : ScriptContext :=
  let d := Data.Constr 0 []
  let a := Data.Constr 0 [.I 3]
  let token := [(Data.B cabolScriptHash_fake_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let account := out cabolScriptHash_fake_account_script v a
  let bankOut := out cabolScriptHash_bank_script (lovelaceValue 1) d
  let emptyAccount := out cabolScriptHash_fake_account_script (lovelaceValue 3) (.Constr 0 [.I 0])
  let r := Data.Constr 0 [IsData.toData emptyAccount.txOutAddress, .I 3, .I 1, .I 4, .I 3]
  spend [] [⟨cabolUtxoRef_fake_config_utxo,bank⟩] [⟨ref 0,bank⟩,⟨ref 1,account⟩] [bankOut,emptyAccount] d r

theorem inhabitedProof : cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses exampleCtx := by
  have hr : (findRedeemer exampleCtx.scriptContextScriptInfo.toScriptPurpose exampleCtx.scriptContextTxInfo.txInfoRedeemers == some exampleCtx.scriptContextRedeemer) = true := by
    change (some exampleCtx.scriptContextRedeemer == some exampleCtx.scriptContextRedeemer) = true
    simp
  have hd : (Data.Constr 0 [] == Data.Constr 0 []) = true := by simp
  constructor
  case left =>
    repeat' first | exact True.intro | rfl | apply And.intro | (solve | left; repeat' constructor) | right
    · unfold cabolCurrentRedeemerPresent; rw [hr]; trivial
    · change cabolBoolHolds (Data.Constr 0 [] == Data.Constr 0 [])
      rw [hd]; trivial
    · unfold cabolValidScriptInfo validScriptInfo
      dsimp only
      rw [hr]
      change cabolBoolHolds (Data.Constr 0 [] == Data.Constr 0 [])
      rw [hd]; trivial
  · unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_source_hypotheses
    simp [cabolData_attacker_address_of_bank_redeemer,
          cabolData_fake_account_balance_of_bank_redeemer,
          cabolScriptHash_bank_script,
          cabolScriptHash_fake_account_script,
          cabolInteger_bank_lovelace_after_of_bank_redeemer,
          cabolInteger_bank_lovelace_before_of_bank_redeemer,
          cabolInteger_fake_account_balance_of_bank_redeemer,
          cabolInteger_withdrawn_lovelace_of_bank_redeemer,
          cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
          cabolInteger_function_add_integer_fake_account_balance_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
          exampleCtx,
          spend,
          out,
          cabolHasScriptAddress,
          cabolScriptCredentialMatches,
          cabolOutputInlineDatumFieldEquals,
          cabolRedeemerPathField,
          cabolRedeemerIntegerPathField,
          cabolDataPathField,
          cabolIntegerEquals,
          cabolBoolHolds,
          lovelaceValue]
    all_goals repeat' first | exact True.intro | rfl | apply And.intro | decide +kernel
#print axioms inhabitedProof
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
def reference (c : ScriptContext) : State :=
  match bank_05_misconfiguration_fake_config_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000
#guard (fromHaltState (reference exampleCtx)).isSome
