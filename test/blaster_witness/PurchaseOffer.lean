private def recipient : TxOut := out ⟨"1234567890123456789012345678"⟩ (lovelaceValue 1) (.I 0)
private def datum : Data := .Constr 0 [IsData.toData recipient.txOutAddress]
-- Sorted, distinct, nonempty policy keys follow the ADA entry.
private def policies (count : Nat) : Value :=
  (List.range count).map fun i =>
    (Data.B ⟨String.singleton (Char.ofNat (i + 1))⟩, Data.Map [(Data.B "", Data.I 1)])

private def exampleCtx (extra : List Data) (count : Nat := 0) : ScriptContext :=
  spend [] [] [⟨ref 0, {recipient with txOutDatum := .OutputDatum datum}⟩]
    [{recipient with txOutValue := lovelaceValue 1 ++ policies count}] datum
    (.Constr 0 [.Constr 0 (.B "" :: .B "" :: extra)])

-- The compiled decoder consumes exactly the two asset fields. Show both
-- non-vacuity and exclusion of every nonempty suffix in the Lean domain.
theorem exactDomain (extra : List Data) (count : Nat) (size : count = 0 ∨ count = 100) :
    cabolBlasterDiagnostic_one_sale_output_can_witness_offer_hypotheses (exampleCtx extra count) ↔
      extra = [] := by
  constructor
  · intro h
    have valid := cabolBlasterDiagnostic_one_sale_output_can_witness_offer_hypotheses_valid_context _ h
    have width := cabolBlasterDiagnostic_one_sale_output_can_witness_offer_valid_context_hypothesis_4 _ valid
    change (Data.B "" :: Data.B "" :: extra).length = 2 at width
    simpa using width
  · rintro rfl
    have hr : (findRedeemer (exampleCtx [] count).scriptContextScriptInfo.toScriptPurpose
        (exampleCtx [] count).scriptContextTxInfo.txInfoRedeemers ==
          some (exampleCtx [] count).scriptContextRedeemer) = true := by
      change (some (exampleCtx [] count).scriptContextRedeemer == some (exampleCtx [] count).scriptContextRedeemer) = true
      simp
    have hd : (datum == datum) = true := by simp
    repeat' first | exact True.intro | rfl | apply And.intro
    · rcases size with rfl | rfl <;> exact True.intro
    · unfold cabolCurrentRedeemerPresent; rw [hr]; trivial
    · change cabolBoolHolds (datum == datum)
      rw [hd]; trivial
    · rcases size with rfl | rfl <;> exact True.intro
    · unfold cabolValidScriptInfo validScriptInfo
      dsimp only
      rw [hr]
      change cabolBoolHolds (datum == datum)
      rw [hd]; trivial
#print axioms exactDomain
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term
private def start (c : ScriptContext) : State :=
  match ctf_05_purchase_offer_shared_sale_defectObligationValidator.script with
  | .Program _ body => initialState (applyParams body (spendingInputs c))

private def reference (c : ScriptContext) : State := runSteps default (start c) 10000
#guard (fromHaltState (reference (exampleCtx []))).isSome
#guard (match reference (exampleCtx [.I 3]) with | .Error => true | _ => false)

-- runSteps reports .Error for both rejection and exhaustion. Retain the
-- terminal state or the pending continuation at exactly the same cutoff.
private def traceEnd : Nat → State → State
  | 0, s => s
  | _ + 1, .Error => .Error
  | _ + 1, .Halt v => .Halt v
  | n + 1, s => traceEnd n (step default s)

#guard (match traceEnd 10000 (start (exampleCtx [.I 3])) with | .Error => true | _ => false)
#guard (match reference (exampleCtx [] 100) with | .Error => true | _ => false)
#guard (match traceEnd 10000 (start (exampleCtx [] 100)) with | .Eval .. | .Return .. => true | _ => false)
