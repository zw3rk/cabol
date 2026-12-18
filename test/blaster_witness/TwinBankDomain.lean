-- Nonvacuity, rejection, and fuel controls for the approved two-policy view.
private def laterPolicies (count : Nat) : Value :=
  (List.range count).map fun i =>
    (Data.B ⟨"z" ++ String.singleton (Char.ofNat (i / 100 + 1)) ++
       String.singleton (Char.ofNat (i % 100 + 1)) ++ "0000000000000000000000000"⟩,
     Data.Map [(Data.B "A", Data.I 1)])
private def exampleCtx (count : Nat) (after : Integer) : ScriptContext :=
  let d := Data.Constr 0 []
  let token := [(Data.B cabolScriptHash_account_script, Data.Map [(Data.B "A", Data.I 1)])]
  let bank := out cabolScriptHash_bank_script (lovelaceValue 4) d
  let accountBefore := out cabolScriptHash_account_script (lovelaceValue 1 ++ token ++ laterPolicies count) (.Constr 0 [.I 3])
  let accountAfter := out cabolScriptHash_account_script (lovelaceValue 1 ++ token ++ laterPolicies count) (.Constr 0 [.I after])
  let attacker : Address := ⟨.PubKeyCredential ⟨"1234567890123456789012345678"⟩, none⟩
  let payout : TxOut := ⟨attacker, lovelaceValue 1, .NoOutputDatum, none⟩
  let r := Data.Constr 0 [.I 3, .I after, IsData.toData attacker, .I 1]
  spend [] [] [⟨ref 0,bank⟩,⟨ref 1,bank⟩,⟨ref 2,accountBefore⟩]
    [bank,accountAfter,payout] d r

theorem inhabitedProof (count : Nat) (size : count = 0 ∨ count = 512) : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses (exampleCtx count 2) := by
  have hr : (findRedeemer (exampleCtx count 2).scriptContextScriptInfo.toScriptPurpose
    (exampleCtx count 2).scriptContextTxInfo.txInfoRedeemers == some (exampleCtx count 2).scriptContextRedeemer) = true := by
    change (some (exampleCtx count 2).scriptContextRedeemer == some (exampleCtx count 2).scriptContextRedeemer) = true
    simp
  have hd : (Data.Constr 0 [] == Data.Constr 0 []) = true := by simp
  rcases size with rfl | rfl
  all_goals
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
    · unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses
      simp [exampleCtx, spend, out,
        cabolScriptHash_account_script, cabolScriptHash_bank_script,
        cabolData_account_balance_before_of_bank_redeemer,
        cabolData_account_balance_after_of_bank_redeemer,
        cabolData_attacker_address_of_bank_redeemer,
        cabolInteger_account_balance_after_of_bank_redeemer,
        cabolInteger_withdrawn_lovelace_of_bank_redeemer,
        cabolHasScriptAddress, cabolScriptCredentialMatches,
        cabolOutputInlineDatumFieldEquals, cabolOutputAddressMatches,
        cabolRedeemerPathField, cabolRedeemerIntegerPathField, cabolDataPathField,
        cabolIntegerEquals, cabolBoolHolds, lovelaceValue, IsData.toData,
        IsData.fromData, mkDataConstr]
      all_goals repeat' first | exact True.intro | rfl | apply And.intro | decide +kernel
#print axioms inhabitedProof

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def start (c : ScriptContext) : State :=
  match bank_09_twin_bank_double_satisfaction_defectObligationValidator.script with
  | .Program _ body => initialState (applyParams body (spendingInputs c))
private def reference (c : ScriptContext) : State := runSteps default (start c) 10000
private def traceEnd : Nat → State → State
  | 0, s => s
  | _ + 1, .Error => .Error
  | _ + 1, .Halt v => .Halt v
  | n + 1, s => traceEnd n (step default s)
#guard (fromHaltState (reference (exampleCtx 0 2))).isSome
#guard (match reference (exampleCtx 512 2) with | .Error => true | _ => false)
#guard (match traceEnd 10000 (start (exampleCtx 512 2)) with | .Eval .. | .Return .. => true | _ => false)

#guard (match traceEnd 10000 (start (exampleCtx 0 (-1))) with | .Error => true | _ => false)
