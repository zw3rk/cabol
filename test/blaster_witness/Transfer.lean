private def transfer (first : Bool) : ScriptContext :=
  let d := Data.Constr 0 []
  let a := Data.Constr 0 [.I 3]
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let v := lovelaceValue 3 ++ token
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let account := out cabolScriptHash_account_script v a
  let negative := out cabolScriptHash_account_script v (.Constr 0 [.I (-1)])
  let r := Data.Constr 0 [.B "1234567890123456789012345678", .I (-1), .I 4]
  spend [⟨"1234567890123456789012345678"⟩] [] [⟨ref 0,bank⟩,⟨ref 1,account⟩,⟨ref 2,account⟩] (if first then [bank,negative,account] else [bank,account,negative]) d r

private def exampleCtx := transfer true

theorem inhabitedProof : cabolBlasterDiagnostic_transfer_can_create_negative_second_account_hypotheses exampleCtx := by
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
  · unfold cabolBlasterDiagnostic_transfer_can_create_negative_second_account_source_hypotheses
    simp [cabolData_negative_balance_of_bank_redeemer,
          cabolPubKeyHash_attacker_pkh_of_bank_redeemer,
          cabolScriptHash_account_script,
          cabolScriptHash_bank_script,
          cabolInteger_bank_lovelace_of_bank_redeemer,
          cabolInteger_negative_balance_of_bank_redeemer,
          exampleCtx, transfer,
          spend,
          out,
          cabolHasScriptAddress,
          cabolScriptCredentialMatches,
          cabolOutputInlineDatumFieldEquals,
          cabolRedeemerPathField,
          cabolRedeemerIntegerPathField,
          cabolDataPathField,
          cabolInputsAtScriptHashAssetCount,
          cabolOutputsAtScriptHashAssetCount,
          cabolIntegerEquals,
          cabolBoolHolds,
          cabolTxSignedByBounded,
          cabolRedeemerBytesPathField,
          cabolDataListContainsBounded,
          CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData,
          lovelaceValue]
    all_goals repeat' first | exact True.intro | rfl | apply And.intro | decide +kernel
#print axioms inhabitedProof
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
def reference (c : ScriptContext) : State :=
  match bank_10_transfer_negative_second_output_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000
#guard (fromHaltState (reference exampleCtx)).isSome

-- Both orders previously met the existential datum premise.
#guard (fromHaltState (reference (transfer false))).isNone
theorem laterDatumRejected :
    isErrorState (applied_bank_10_transfer_negative_second_output_defect.prop (transfer false)) := by
  exact True.intro
#print axioms laterDatumRejected
