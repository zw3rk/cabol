private def exampleCtx : ScriptContext :=
  let d := Data.Constr 0 [.I 5, .List []]
  let recipient := out ⟨"1234567890123456789012345678"⟩ (lovelaceValue 5) d
  let payee := IsData.toData recipient.txOutAddress
  let companion := out cabolScriptHash_multisig_script (lovelaceValue 1)
    (.Constr 0 [.I 5, payee, .I 0, .List []])
  spend [] [] [⟨ref 0,recipient⟩,⟨ref 1,companion⟩] [recipient] d (.Constr 0 [.I 5,payee])
theorem inhabitedProof : cabolBlasterDiagnostic_forged_multisig_input_can_unlock_treasury_hypotheses exampleCtx := by
  have hr : (findRedeemer exampleCtx.scriptContextScriptInfo.toScriptPurpose exampleCtx.scriptContextTxInfo.txInfoRedeemers == some exampleCtx.scriptContextRedeemer) = true := by
    change (some exampleCtx.scriptContextRedeemer == some exampleCtx.scriptContextRedeemer) = true
    simp
  have hd : (Data.Constr 0 [.I 5, .List []] == Data.Constr 0 [.I 5, .List []]) = true := by simp
  repeat' first | exact True.intro | rfl | apply And.intro | (solve | left; repeat' constructor) | right
  · unfold cabolCurrentRedeemerPresent; rw [hr]; trivial
  · change cabolBoolHolds (Data.Constr 0 [.I 5, .List []] == Data.Constr 0 [.I 5, .List []])
    rw [hd]; trivial
  · unfold cabolValidScriptInfo validScriptInfo
    dsimp only
    rw [hr]
    change cabolBoolHolds (Data.Constr 0 [.I 5, .List []] == Data.Constr 0 [.I 5, .List []])
    rw [hd]; trivial
  all_goals
    simp [exampleCtx, spend, out, cabolHasScriptAddress, cabolScriptCredentialMatches,
      cabolOutputInlineDatumFieldEquals, cabolData_beneficiary_address_of_treasury_redeemer,
      cabolData_owners_of_treasury_datum, cabolData_release_value_of_treasury_redeemer,
      cabolRedeemerPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField,
      cabolScriptHash_multisig_script]
  all_goals first | decide +kernel | rfl
#print axioms inhabitedProof
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
def reference (c : ScriptContext) : State :=
  match ctf_03_multisig_treasury_forged_multisig_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000
#guard (fromHaltState (reference exampleCtx)).isSome
