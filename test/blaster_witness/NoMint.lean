private def exampleCtx : ScriptContext :=
  let d := Data.Constr 0 []
  let a := Data.Constr 0 [.I 3]
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let account := out cabolScriptHash_account_script v a
  let taggedBankOut := out cabolScriptHash_bank_script (lovelaceValue 4 ++ token) d
  let plainAccount := out cabolScriptHash_account_script (lovelaceValue 3) a
  let r := Data.Constr 0 [.I 3, .I 3, IsData.toData bank.txOutAddress, .I 4, .I 4]
  spend [] [] [⟨ref 0,bank⟩,⟨ref 1,account⟩] [taggedBankOut,plainAccount] d r

theorem inhabitedProof : cabolBlasterDiagnostic_account_token_can_leave_continuing_account_hypotheses exampleCtx := by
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
  · unfold cabolBlasterDiagnostic_account_token_can_leave_continuing_account_source_hypotheses
    simp [cabolData_account_balance_after_of_bank_redeemer,
          cabolData_account_balance_before_of_bank_redeemer,
          cabolData_attacker_address_of_bank_redeemer,
          cabolScriptHash_account_script,
          cabolScriptHash_bank_script,
          cabolInteger_account_balance_after_of_bank_redeemer,
          cabolInteger_account_balance_before_of_bank_redeemer,
          cabolInteger_bank_lovelace_after_of_bank_redeemer,
          cabolInteger_bank_lovelace_before_of_bank_redeemer,
          cabolInteger_function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer_,
          cabolInteger_function_add_integer_account_balance_before_of_bank_redeemer__function_subtract_integer_bank_lovelace_after_of_bank_redeemer__bank_lovelace_before_of_bank_redeemer__,
          exampleCtx,
          spend,
          out,
          cabolHasScriptAddress,
          cabolScriptCredentialMatches,
          cabolOutputInlineDatumFieldEquals,
          cabolRedeemerPathField,
          cabolRedeemerIntegerPathField,
          cabolDataPathField,
          cabolOutputsAtAddressAssetCount,
          cabolIntegerEquals,
          cabolIntegerAtLeast,
          cabolBoolHolds,
          lovelaceValue]
    all_goals repeat' first | exact True.intro | rfl | apply And.intro | decide +kernel
#print axioms inhabitedProof
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
def reference (c : ScriptContext) : State :=
  match bank_07_no_mint_no_problem_token_escape_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000
#guard (fromHaltState (reference exampleCtx)).isSome
