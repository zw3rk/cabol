-- Three output slots preserve both lending continuations and the separate
-- PubKey borrower payment. The current script spends the second input.
private def firstBorrower : Address := ⟨.PubKeyCredential ⟨"1111111111111111111111111111"⟩, none⟩
private def skippedBorrower : Address := ⟨.PubKeyCredential ⟨"2222222222222222222222222222"⟩, none⟩
private def loanDatum : Data := .Constr 0 [IsData.toData skippedBorrower,
  IsData.toData firstBorrower, .I 5, .I 0, .I 1, .I 1, .I 0, .I 0, .I 1]
private def firstLoanDatum : Data := .Constr 0 [IsData.toData firstBorrower,
  IsData.toData firstBorrower, .I 5, .I 0, .I 1, .I 1, .I 0, .I 0, .I 0]
private def loanRedeemer : Data := .Constr 0 [IsData.toData firstBorrower, .I 5,
  IsData.toData skippedBorrower, .I 5]
private def lendingOutputs (order : Nat) : List TxOut :=
  let a := out cabolScriptHash_lending_script (lovelaceValue 3) firstLoanDatum
  let b := out cabolScriptHash_lending_script (lovelaceValue 4) loanDatum
  let pay : TxOut := ⟨firstBorrower, lovelaceValue 5, .NoOutputDatum, none⟩
  match order with
  | 0 => [a,b,pay]
  | 1 => [a,pay,b]
  | 2 => [b,a,pay]
  | 3 => [b,pay,a]
  | 4 => [pay,a,b]
  | _ => [pay,b,a]
private def lendingContext (order : Nat) : ScriptContext :=
  let a := out cabolScriptHash_lending_script (lovelaceValue 3) firstLoanDatum
  let b := out cabolScriptHash_lending_script (lovelaceValue 4) loanDatum
  let base := spend [] [] [⟨ref 0,a⟩,⟨ref 1,b⟩] (lendingOutputs order) loanDatum loanRedeemer
  let script := ScriptInfo.SpendingScript (ref 1) (some loanDatum)
  { base with
    scriptContextScriptInfo := script
    scriptContextTxInfo := { base.scriptContextTxInfo with txInfoRedeemers := [(script.toScriptPurpose,loanRedeemer)] } }

theorem lendingOwnInputSecond (order : Nat) :
    (lendingContext order).scriptContextScriptInfo =
      .SpendingScript (ref 1) (some loanDatum) ∧
    (lendingContext order).scriptContextTxInfo.txInfoInputs[1]?.map TxInInfo.txInInfoOutRef = some (ref 1) := by
  exact ⟨rfl,rfl⟩

theorem lendingInhabited (order : Nat) (bound : order < 6) :
    cabolBlasterDiagnostic_non_first_lend_input_can_skip_borrower_payment_hypotheses (lendingContext order) := by
  have hr : (findRedeemer (lendingContext order).scriptContextScriptInfo.toScriptPurpose
    (lendingContext order).scriptContextTxInfo.txInfoRedeemers == some (lendingContext order).scriptContextRedeemer) = true := by
    change (some loanRedeemer == some loanRedeemer) = true
    simp
  have hd : (loanDatum == loanDatum) = true := by simp
  have cases : order = 0 ∨ order = 1 ∨ order = 2 ∨ order = 3 ∨ order = 4 ∨ order = 5 := by omega
  rcases cases with rfl | rfl | rfl | rfl | rfl | rfl
  all_goals
    repeat' first | exact True.intro | rfl | apply And.intro | (solve | left; repeat' constructor) | right | (solve | decide +kernel)
  all_goals first
    | (unfold cabolCurrentRedeemerPresent; rw [hr]; trivial)
    | (change cabolBoolHolds (loanDatum == loanDatum); rw [hd]; trivial)
    | (unfold cabolValidScriptInfo validScriptInfo; dsimp only; rw [hr]; change cabolBoolHolds (loanDatum == loanDatum); rw [hd]; trivial)
    | (simp [cabolIntegerEquals, cabolBoolHolds, lendingContext, lendingOutputs,
        cabolInputsAtScriptHashLovelaceAtLeastCount, cabolOutputsAtScriptHashLovelaceAtLeastCount,
        cabolHasScriptAddress, cabolScriptCredentialMatches, spend, out, lovelaceValue, firstBorrower])
#print axioms lendingInhabited

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def start (ctx : ScriptContext) : State :=
  match ctf_08_lending_missing_borrower_payment_defectObligationValidator.script with
  | .Program _ body => initialState (applyParams body (spendingInputs ctx))
private def reference (ctx : ScriptContext) : State := runSteps default (start ctx) 10000
#guard ((List.range 6).all fun order => (fromHaltState (reference (lendingContext order))).isSome)

-- Preserve the payment rejection and the new upper cardinality boundary.
-- Inspect the last state without turning exhaustion into an Error.
private def traceEnd : Nat → State → State
  | 0, s => s
  | _ + 1, .Error => .Error
  | _ + 1, .Halt v => .Halt v
  | n + 1, s => traceEnd n (step default s)
private def withoutPayment : ScriptContext :=
  let c := lendingContext 0
  { c with scriptContextTxInfo := { c.scriptContextTxInfo with txInfoOutputs := (lendingOutputs 0).take 2 } }
private def fourOutputs : ScriptContext :=
  let c := lendingContext 0
  let extra : TxOut := ⟨⟨.PubKeyCredential ⟨"3333333333333333333333333333"⟩, none⟩,
    lovelaceValue 1, .NoOutputDatum, none⟩
  { c with scriptContextTxInfo := { c.scriptContextTxInfo with txInfoOutputs := lendingOutputs 0 ++ [extra] } }
#guard (match reference withoutPayment with | .Error => true | _ => false)
#guard (match reference fourOutputs with | .Error => true | _ => false)
#guard (match traceEnd 10000 (start withoutPayment) with | .Error => true | _ => false)
#guard (match traceEnd 10000 (start fourOutputs) with | .Error => true | _ => false)
