(* Kernel-checked Boolean continuations for bounded CEK scans. The tactic
   only exposes a definitional equality. Lean rechecks each rebuilt state,
   both continuations and the final success proof. *)
let helpers = {|
-- The CEK computes the inclusive upper bound as finish - 0 on a
-- closed interval. Int.sub on a symbolic left operand does not reduce.
private theorem cabolSubZero (x : PlutusCore.Integer.Integer) :
    PlutusCore.Integer.subtractInteger x 0 = x := Int.sub_zero x

private theorem chooseTrue {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {b : Bool} (h : cabolBoolHolds b) (yes : isSuccessful (k true)) : cabolScanReturn k b := by
  cases b
  · exact False.elim h
  · exact yes

private theorem sameStep {k : Bool → PlutusCore.UPLC.CekMachine.State} {b : Bool}
    (h : k false = k true) (yes : isSuccessful (k true)) : cabolScanReturn k b := by
  cases b
  · unfold cabolScanReturn; rw [h]; exact yes
  · exact yes

private theorem signedStep {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : Data} {tail : Bool} (h : cabolBoolHolds (if equalsData x y then true else tail))
    (yes : isSuccessful (k true)) (no : cabolBoolHolds tail → isSuccessful (k false)) :
    cabolScanReturn k (equalsData y x) := by
  have hEq : equalsData y x = equalsData x y := by rw [Bool.eq_iff_iff, PlutusCore.Data.equalsData_true_iff, PlutusCore.Data.equalsData_true_iff, eq_comm]
  rw [hEq]
  generalize equalsData x y = b at *
  cases b
  · exact no h
  · exact yes

|}

let attempt ~goal ~limit ~signer ~deadline ~membership ~upper
    ~bytes ~integer ~datum ~redeemer ~input ~bound =
  let rec spine n =
    if n > limit then "_ | ⟨_, _⟩"
    else Printf.sprintf "_ | ⟨sig%d, %s⟩" n (spine (n + 1))
  in
  (* solve commits only if every interval, spine and comparison closes.
     Otherwise retain all hypotheses for the normal structural proof. *)
  Printf.sprintf
    {|  try
    solve
    | unfold %s
      cases ctx
      rename_i txInfo redeemer scriptInfo
      cases txInfo
      rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation
      cases scriptInfo <;> simp [cabolSpendingDatum] at %s
      rename_i ownTxOutRef ownDatum
      split at %s <;> try contradiction
      rename_i fields
      cases fields <;> simp at %s
      rename_i d0 tail
      cases tail <;> simp at %s
      rename_i d1 tail
      subst tail
      cases d0 <;> simp [cabolDatumIntegerPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      cases d1 <;> simp [cabolDatumBytesPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      simp [cabolValidityRangeEndAfter, %s, cabolDatumIntegerPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      simp [cabolTxSignedByBounded, %s, cabolDatumBytesPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      split at %s <;> try contradiction
      rename_i finish heq
      simp only [cabolFiniteUpperBoundEndFromData] at heq
      split at heq <;> try contradiction
      simp at %s %s %s
      split at %s <;> try contradiction
      split at %s <;> try contradiction
      split at heq <;> simp at heq <;> subst finish
      all_goals try dsimp
      all_goals
        rcases txInfoSignatories with %s
        all_goals try contradiction
        all_goals try simp at %s
      all_goals
        repeat
          first
          | exact False.elim %s
          | cabolScanDecision
            apply signedStep %s
            · cabolScanDecision
              repeat
                apply sameStep
                · rfl
                cabolScanDecision
              apply chooseTrue
              · simpa only [cabolSubZero] using %s
              exact True.intro
            intro %s
|}
    goal datum datum datum datum integer bytes deadline upper signer membership
    upper redeemer input bound redeemer input (spine 1) bound membership
    membership upper membership
