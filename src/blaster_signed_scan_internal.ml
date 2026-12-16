(* Kernel-checked Boolean continuations for bounded CEK scans. The tactic
   only exposes a definitional equality. Lean rechecks each rebuilt state,
   both continuations and the final success proof. *)
let helpers = {|
private def onReturn (k : Bool → PlutusCore.UPLC.CekMachine.State) (b : Bool) := isSuccessful (k b)

open Lean Meta Elab Tactic in
elab "cabolExposeReturn" : tactic => withMainContext do
  let g ← getMainGoal
  let e ← zetaReduce (← g.getType)
  unless e.consumeMData.isAppOf ``isSuccessful do throwError "expected CEK success"
  let some st := e.consumeMData.getAppArgs.back? | throwError "expected state"
  let w ← whnf st
  let f := w.getAppFn
  -- A fully specialized spine returns an ite directly. Reconstruct it
  -- only for Bool tests with proof-independent branches.
  if w.isAppOfArity ``Decidable.rec 5 then
    let #[test, _, no, yes, _] := w.getAppArgs | throwError "expected Decidable.rec"
    let some (ty, cond, rhs) := test.eq? | throwError "expected equality test"
    unless no.isLambda && yes.isLambda do throwError "expected decision branches"
    let noBody := no.bindingBody!.headBeta
    let yesBody := yes.bindingBody!.headBeta
    unless ty.isConstOf ``Bool && rhs.isConstOf ``Bool.true &&
        !noBody.hasLooseBVars && !yesBody.hasLooseBVars do
      throwError "expected nondependent Boolean decision"
    let k ← withLocalDeclD `b (mkConst ``Bool) fun b => do
      let p ← mkEq b rhs
      mkLambdaFVars #[b] (← mkAppM ``ite #[p, yesBody, noBody])
    replaceMainGoal [← g.replaceTargetDefEq (mkApp2 (mkConst ``onReturn) k cond)]
    return
  unless f.isConstOf ``PlutusCore.UPLC.CekMachine.runSteps do throwError "stop {f}"
  let args := w.getAppArgs
  -- Rebuild every suspended step around the selected Boolean. No fuel is added.
  let mut prior := #[]
  let mut c ← whnf args[1]!
  for _ in [:200] do
    if c.isAppOf (Lean.Name.str ``PlutusCore.UPLC.CekMachine.step "match_3") then
      prior := prior.push (Lean.mkApp (Lean.mkConst ``PlutusCore.UPLC.CekMachine.step) args[0]!)
      c ← whnf c.getAppArgs[1]!
    else break
  unless c.isAppOf ``PlutusCore.UPLC.CekMachine.State.Return do throwError "expected Return, got {c.getAppFn}"
  let value ← whnf c.appArg!
  unless value.isAppOf ``PlutusCore.UPLC.CekValue.CekValue.VCon do throwError "expected VCon"
  let con ← whnf value.appArg!
  unless con.isAppOf ``PlutusCore.UPLC.Term.Const.Bool do throwError "expected Bool, got {con.getAppFn}"
  let cond := con.appArg!
  let k ← withLocalDeclD `b (mkConst ``Bool) fun b => do
    let c' := mkApp c.appFn! (mkApp value.appFn! (mkApp con.appFn! b))
    mkLambdaFVars #[b] (mkAppN f (args.set! 1 (prior.foldr mkApp c')))
  let t := mkApp2 (mkConst ``onReturn) k cond
  replaceMainGoal [← g.replaceTargetDefEq t]

-- The CEK computes the inclusive upper bound as finish - 0 on a
-- closed interval. Int.sub on a symbolic left operand does not reduce.
private theorem cabolSubZero (x : PlutusCore.Integer.Integer) :
    PlutusCore.Integer.subtractInteger x 0 = x := Int.sub_zero x

private theorem chooseTrue {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {b : Bool} (h : cabolBoolHolds b) (yes : isSuccessful (k true)) : onReturn k b := by
  cases b
  · exact False.elim h
  · exact yes

private theorem sameStep {k : Bool → PlutusCore.UPLC.CekMachine.State} {b : Bool}
    (h : k false = k true) (yes : isSuccessful (k true)) : onReturn k b := by
  cases b
  · unfold onReturn; rw [h]; exact yes
  · exact yes

private theorem signedStep {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : Data} {tail : Bool} (h : cabolBoolHolds (if equalsData x y then true else tail))
    (yes : isSuccessful (k true)) (no : cabolBoolHolds tail → isSuccessful (k false)) :
    onReturn k (equalsData y x) := by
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
          | cabolExposeReturn
            apply signedStep %s
            · cabolExposeReturn
              repeat
                apply sameStep
                · rfl
                cabolExposeReturn
              apply chooseTrue
              · simpa only [cabolSubZero] using %s
              exact True.intro
            intro %s
|}
    goal datum datum datum datum integer bytes deadline upper signer membership
    upper redeemer input bound redeemer input (spine 1) bound membership
    membership upper membership
