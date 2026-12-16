(* Replay a residual list scan a step at a time. Normalizing the State
   argument before unfolding runSteps avoids a growing nest of step calls.
   The loop bound only limits tactic work. The original runSteps call owns
   all fuel decrements. replaceTargetDefEq and the kernel recheck the result. *)
let replay = {|
def cabolScanReturn (k : Bool → PlutusCore.UPLC.CekMachine.State) (b : Bool) := isSuccessful (k b)

open Lean Meta Elab Tactic in
elab "cabolScanDecision" : tactic => withMainContext do
  let g ← getMainGoal
  let e ← zetaReduce (← g.getType)
  let goal := e.consumeMData
  let isIff := goal.isAppOfArity ``Iff 2
  let wrap := fun t => if isIff then mkApp2 (mkConst ``Iff) t goal.appArg! else t
  let e := if isIff then goal.getAppArgs[0]! else goal
  unless e.consumeMData.isAppOf ``isSuccessful do throwError "expected CEK success"
  let mut st := e.consumeMData.appArg!
  for _ in [:10000] do
    st := st.consumeMData.headBeta
    if st.isAppOf ``Decidable.rec then
      let r ← whnfCore st
      if r == st then break
      st := r
      continue
    if st.isAppOf ``PlutusCore.UPLC.CekMachine.runSteps then
      let mut args := st.getAppArgs
      let sigma ← Lean.Meta.whnf args[1]!
      args := args.set! 1 sigma
      st := Lean.mkAppN st.getAppFn args
      if !sigma.isAppOf ``PlutusCore.UPLC.CekMachine.State.Return && !sigma.isAppOf ``PlutusCore.UPLC.CekMachine.State.Eval then
        break
    if let some t ← Lean.Meta.unfoldDefinition? st then
      st := t
    else
      let t ← Lean.Meta.whnfCore st
      if t == st then break
      st := t
  let w := st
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
    let t := mkApp2 (mkConst ``cabolScanReturn) k cond
    replaceMainGoal [← g.replaceTargetDefEq (wrap t)]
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
  let t := mkApp2 (mkConst ``cabolScanReturn) k cond
  replaceMainGoal [← g.replaceTargetDefEq (wrap t)]
|}

let helpers = {|
set_option maxRecDepth 12000

private theorem scanEq {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.Integer.Integer} (eq : x = y) (yes : isSuccessful (k true)) :
    cabolScanReturn k (PlutusCore.Integer.equalsInteger x y) := by
  change cabolScanReturn k (x == y)
  rw [beq_iff_eq.mpr eq]
  exact yes

private theorem scanLe {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.Integer.Integer}
    (le : cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger x y))
    (no : isSuccessful (k false)) :
    cabolScanReturn k (PlutusCore.Integer.lessThanInteger y x) := by
  change cabolBoolHolds (decide (x ≤ y)) at le
  change cabolScanReturn k (decide (y < x))
  have h : decide (y < x) = false := by simpa [cabolBoolHolds] using le
  rw [h]
  exact no

private theorem credential (out : TxOut) (sh : ScriptHash)
    (h : cabolHasScriptAddress sh out = true) :
    ∃ stake v d r, out = ⟨⟨.ScriptCredential sh,stake⟩,v,d,r⟩ := by
  rcases out with ⟨⟨c,s⟩,v,d,r⟩
  cases c <;> simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at h
  subst_vars
  exact ⟨_,_,_,_,rfl⟩

|}

let attempt ~goal ~i0 ~i1 ~o0 ~o1 ~eq ~le ~datum ~redeemer ~inputs ~outputs
    ~fields ~record =
  let names = List.mapi (fun i -> function
    | None -> "_"
    | Some _ -> Printf.sprintf "field%d" i) fields in
  let splits = List.map2 (fun name -> function
    | None -> ""
    | Some guard -> Printf.sprintf
        "  cases %s <;> simp [cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s\n"
        name guard) names fields |> String.concat "" in
  let proof = record ^ Printf.sprintf
    {|  cases ctx
  rename_i txInfo redeemer scriptInfo
  cases txInfo
  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation
  cases scriptInfo <;> simp [cabolSpendingDatum] at %s
  rename_i ownTxOutRef ownDatum
  split at %s <;> try contradiction
  rcases txInfoInputs with _ | ⟨i0, _ | ⟨i1,_ | ⟨_,_⟩⟩⟩ <;> simp at %s %s %s
  rcases txInfoOutputs with _ | ⟨o0, _ | ⟨o1,_ | ⟨_,_⟩⟩⟩ <;> simp at %s %s %s
  rcases i0 with ⟨ref0, res0⟩
  rcases i1 with ⟨ref1, res1⟩
  obtain ⟨s0,v0,d0,r0,rfl⟩ := credential res0 _ %s.1
  obtain ⟨s1,v1,d1,r1,rfl⟩ := credential res1 _ %s.1
  obtain ⟨s2,v2,d2,r2,rfl⟩ := credential o0 _ %s.1
  obtain ⟨s3,v3,d3,r3,rfl⟩ := credential o1 _ %s.1
  simp at %s
  obtain ⟨%s, rfl⟩ := hRecord redeemer %s
%s  unfold %s
  cabolScanDecision
  apply scanEq %s
  cabolScanDecision
  apply scanLe %s
  exact True.intro
|} datum datum i1 i0 inputs o1 o0 outputs i0 i1 o0 o1
      redeemer (String.concat ", " names) redeemer splits goal eq le
  in
  "  try\n    solve\n    | " ^ String.trim (String.concat "\n"
    (List.map (fun s -> "    " ^ s) (String.split_on_char '\n' proof))) ^ "\n"
