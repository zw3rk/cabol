-- The full domain admits a late current policy. Keep the reference CEK at
-- exactly the product's 10,000-step budget; expose its last state separately
-- so exhaustion cannot be confused with an explicit validator rejection.
private theorem holdsTrue (b : Bool) (h : b = true) : cabolBoolHolds b := by
  rw [h]; trivial
private theorem policyInAppend (v : Value) (cs : CurrencySymbol) (d : Data) :
    hasCurrencySymbol cs (v ++ [(Data.B cs,d)]) = true := by
  induction v with
  | nil => simp [hasCurrencySymbol]
  | cons x xs ih => simp [hasCurrencySymbol, ih]
private def currentPolicy : CurrencySymbol := ⟨"zzzzzzzzzzzzzzzzzzzzzzzzzzzz"⟩
-- Fixed-width sorted keys; every key in the 512-entry control precedes z.
private def earlierPolicies (count : Nat) : Value :=
  (List.range count).map fun i =>
    (Data.B ⟨String.singleton (Char.ofNat (i / 100 + 1)) ++
       String.singleton (Char.ofNat (i % 100 + 1)) ++ "00000000000000000000000000"⟩,
     Data.Map [(Data.B "A", Data.I 1)])
private def exampleCtx (count : Nat) : ScriptContext :=
  let d := Data.Constr 0 []
  let r := Data.Constr 0 []
  let bank := out cabolScriptHash_bank_script (lovelaceValue 3) d
  let base := spend [] [⟨cabolUtxoRef_config_utxo, bank⟩] [⟨ref 0, bank⟩] [bank] d r
  let script := ScriptInfo.MintingScript currentPolicy
  { base with
    scriptContextTxInfo := { base.scriptContextTxInfo with
      txInfoMint := earlierPolicies count ++ [(Data.B currentPolicy, Data.Map [(Data.B "A", Data.I 2)])]
      txInfoRedeemers := [(script.toScriptPurpose, r)] }
    scriptContextScriptInfo := script }

theorem inhabitedProof (count : Nat) (size : count = 0 ∨ count = 512) :
    cabolBlasterDiagnostic_bank_input_can_mint_extra_account_token_hypotheses (exampleCtx count) := by
  have hr : (findRedeemer (exampleCtx count).scriptContextScriptInfo.toScriptPurpose
    (exampleCtx count).scriptContextTxInfo.txInfoRedeemers == some (exampleCtx count).scriptContextRedeemer) = true := by
    change (some (Data.Constr 0 []) == some (Data.Constr 0 [])) = true
    simp
  rcases size with rfl | rfl
  all_goals
    repeat' first
      | exact True.intro
      | rfl
      | apply And.intro
      | (solve | unfold cabolCurrentRedeemerPresent; rw [hr]; trivial)
      | (solve | decide +kernel)
  all_goals first
    | (unfold cabolValidScriptInfo validScriptInfo; simp only [hr, Bool.true_and]; apply holdsTrue; exact policyInAppend _ _ _)
    | (simp [exampleCtx, spend, out, cabolHasScriptAddress, cabolScriptCredentialMatches])
#print axioms inhabitedProof

open PlutusCore.UPLC.CekMachine PlutusCore.UPLC.PlutusScript PlutusCore.UPLC.Term
private def start (c : ScriptContext) : State :=
  match bank_06_free_mint_extra_account_token_defectObligationValidator.script with
  | .Program _ body => initialState (applyParams body (mintingInputs c))
private def reference (c : ScriptContext) : State := runSteps default (start c) 10000
private def traceEnd : Nat → State → State
  | 0, s => s
  | _ + 1, .Error => .Error
  | _ + 1, .Halt v => .Halt v
  | n + 1, s => traceEnd n (step default s)
#guard (fromHaltState (reference (exampleCtx 0))).isSome
#guard (match reference (exampleCtx 512) with | .Error => true | _ => false)
#guard (match traceEnd 10000 (start (exampleCtx 512)) with | .Eval .. | .Return .. => true | _ => false)
