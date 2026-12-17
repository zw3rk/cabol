private def recipient : TxOut := out ⟨"1234567890123456789012345678"⟩ (lovelaceValue 1) (.I 0)
private def datum : Data := .Constr 0 [IsData.toData recipient.txOutAddress]
private def exampleCtx (extra : List Data) : ScriptContext :=
  spend [] [] [⟨ref 0, {recipient with txOutDatum := .OutputDatum datum}⟩] [recipient] datum
    (.Constr 0 [.Constr 0 (.B "" :: .B "" :: extra)])

-- This documents the open domain mismatch. If the model starts enforcing
-- nested width, replace the general membership proof with the exact-width
-- positive and trailing-field negative. Keep both reference CEK checks.
theorem acceptedDomain (extra : List Data) :
    cabolBlasterDiagnostic_one_sale_output_can_witness_offer_hypotheses (exampleCtx extra) := by
  have hr : (findRedeemer (exampleCtx extra).scriptContextScriptInfo.toScriptPurpose
      (exampleCtx extra).scriptContextTxInfo.txInfoRedeemers ==
        some (exampleCtx extra).scriptContextRedeemer) = true := by
    change (some (exampleCtx extra).scriptContextRedeemer == some (exampleCtx extra).scriptContextRedeemer) = true
    simp
  have hd : (datum == datum) = true := by simp
  repeat' first | exact True.intro | rfl | apply And.intro
  · unfold cabolCurrentRedeemerPresent; rw [hr]; trivial
  · change cabolBoolHolds (datum == datum)
    rw [hd]; trivial
  · unfold cabolValidScriptInfo validScriptInfo
    dsimp only
    rw [hr]
    change cabolBoolHolds (datum == datum)
    rw [hd]; trivial
#print axioms acceptedDomain
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
def reference (c : ScriptContext) : State :=
  match ctf_05_purchase_offer_shared_sale_defectObligationValidator.script with
  | .Program _ body => runSteps default (initialState (applyParams body (spendingInputs c))) 10000
#guard (fromHaltState (reference (exampleCtx []))).isSome
#guard (match reference (exampleCtx [.I 3]) with | .Error => true | _ => false)
