(* Replay a residual list scan a step at a time. Normalizing the State
   argument before unfolding runSteps avoids a growing nest of step calls.
   The loop bound only limits tactic work. The original runSteps call owns
   all fuel decrements. replaceTargetDefEq and the kernel recheck the result. *)
let replay ~list_residual = {|
def cabolScanBuiltin (k : Option PlutusCore.UPLC.CekValue.CekValue → PlutusCore.UPLC.CekMachine.State)
    (r : Option PlutusCore.UPLC.CekValue.CekValue) := isSuccessful (k r)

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
    if let some t ← |} ^
  (* Only expose the list residual on the paired input proof path. Its
     irreducible boundary otherwise prevents head reduction. *)
  (if list_residual then
     {|(if st.isAppOf ``PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual ||
          st.isAppOf ``PlutusCore.UPLC.PreProcess.cabolContinueValue then
          Lean.Meta.withTransparency .all (Lean.Meta.unfoldDefinition? st)
        else Lean.Meta.unfoldDefinition? st)|}
   else "Lean.Meta.unfoldDefinition? st") ^ {| then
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
  -- evalBuiltin selects the return or error arm on the Option supplied
  -- by evaluateBuiltinFunction. Abstract only that scrutinee. The decoded
  -- value and the exact fuel left must still be justified by the proof.
  if c.isAppOfArity (Lean.Name.str ``PlutusCore.UPLC.CekMachine.evalBuiltin "match_1") 4 then
    let result := c.getAppArgs[1]!
    let k ← withLocalDeclD `value (← inferType result) fun v => do
      let c' := mkAppN c.getAppFn (c.getAppArgs.set! 1 v)
      mkLambdaFVars #[v] (mkAppN f (args.set! 1 (prior.foldr mkApp c')))
    let t := mkApp2 (mkConst ``cabolScanBuiltin) k result
    replaceMainGoal [← g.replaceTargetDefEq (wrap t)]
    return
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

private theorem scanNotLe {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.Integer.Integer} (lt : x < y) (no : isSuccessful (k false)) :
    cabolScanReturn k (PlutusCore.Integer.lessThanEqualsInteger y x) := by
  change cabolScanReturn k (decide (y ≤ x))
  have hle : ¬ (y ≤ x) := Int.not_le.mpr lt
  have h : decide (y ≤ x) = false := by simp [hle]
  rw [h]
  exact no

private theorem scanLt {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.Integer.Integer}
    (lt : cabolBoolHolds (PlutusCore.Integer.lessThanInteger x y))
    (no : isSuccessful (k false)) :
    cabolScanReturn k (PlutusCore.Integer.lessThanEqualsInteger y x) := by
  change cabolBoolHolds (decide (x < y)) at lt
  change cabolScanReturn k (decide (y ≤ x))
  have h : decide (y ≤ x) = false := by simpa [cabolBoolHolds] using lt
  rw [h]
  exact no

private theorem scanEqBytes {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.ByteString.ByteString} (eq : x = y) (yes : isSuccessful (k true)) :
    cabolScanReturn k (PlutusCore.ByteString.equalsByteString x y) := by
  change cabolScanReturn k (x == y)
  rw [beq_iff_eq.mpr eq]
  exact yes

private theorem credential (out : TxOut) (sh : ScriptHash)
    (h : cabolHasScriptAddress sh out = true) :
    ∃ stake v d r, out = ⟨⟨.ScriptCredential sh,stake⟩,v,d,r⟩ := by
  rcases out with ⟨⟨c,s⟩,v,d,r⟩
  cases c <;> simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at h
  subst_vars
  exact ⟨_,_,_,_,rfl⟩

|}

let attempt ~goal ~i0 ~o0 ~shape ~finish ~datum ~redeemer ~inputs ~outputs
    ~reference ~fields ~record =
  let names = List.mapi (fun i -> function
    | None -> "_"
    | Some _ -> Printf.sprintf "field%d" i) fields in
  let splits = List.map2 (fun name -> function
    | None -> ""
    | Some (kind,guard) -> Printf.sprintf
        "  cases %s <;> simp [cabolRedeemer%sPathField, cabolRedeemerPathField, cabolDataPathField] at %s\n"
        name kind guard) names fields |> String.concat "" in
  let reference_split = match reference with
    | None -> ""
    | Some guard -> Printf.sprintf
        "  rcases txInfoReferenceInputs with _ | ⟨_, _ | ⟨_,_⟩⟩ <;> simp at %s\n" guard in
  let nonnegative = function
    | [] -> ""
    | [n] -> "  cabolScanDecision\n  apply scanLe " ^ n ^ "\n"
    | ns ->
        let alternatives = List.rev_map (fun n -> "apply scanLe " ^ n) ns in
        "  cabolScanDecision\n  first | " ^ String.concat " | " alternatives ^ "\n" in
  (* An exact count filling every remaining slot determines both the
     spine and each credential once the first script is excluded. Lean
     checks that exclusion before reducing the CEK. *)
  let spine = match shape with
    | `Indexed (i1,o1) -> Printf.sprintf {|  rcases txInfoInputs with _ | ⟨i0, _ | ⟨i1,_ | ⟨_,_⟩⟩⟩ <;> simp at %s %s %s
  rcases txInfoOutputs with _ | ⟨o0, _ | ⟨o1,_ | ⟨_,_⟩⟩⟩ <;> simp at %s %s %s
  rcases i0 with ⟨ref0, res0⟩
  rcases i1 with ⟨ref1, res1⟩
  obtain ⟨s0,v0,d0,r0,rfl⟩ := credential res0 _ %s.1
  obtain ⟨s1,v1,d1,r1,rfl⟩ := credential res1 _ %s.1
  obtain ⟨s2,v2,d2,r2,rfl⟩ := credential o0 _ %s.1
  obtain ⟨s3,v3,d3,r3,rfl⟩ := credential o1 _ %s.1
|} i1 i0 inputs o1 o0 outputs i0 i1 o0 o1
    | `Counted (head,rest,ic,oc) ->
        let output_cases, credentials = match finish with
          | `Equality _ ->
              "⟨o0, _ | ⟨o1,_ | ⟨_,_⟩⟩⟩",
              Printf.sprintf "  obtain ⟨s4,v4,d4,r4,rfl⟩ := credential o1 _ %s" oc
          | `NegativeField _ ->
              "⟨o0, _ | ⟨o1,_ | ⟨o2,_ | ⟨_,_⟩⟩⟩⟩",
              Printf.sprintf "  obtain ⟨s4,v4,d4,r4,rfl⟩ := credential o1 _ %s.1\n  obtain ⟨s5,v5,d5,r5,rfl⟩ := credential o2 _ %s.2" oc oc in
        Printf.sprintf {|  rcases txInfoInputs with _ | ⟨i0, _ | ⟨i1,_ | ⟨i2,_ | ⟨_,_⟩⟩⟩⟩ <;> simp at %s %s %s
  all_goals
    rcases i0 with ⟨ref0, res0⟩
    obtain ⟨s0,v0,d0,r0,rfl⟩ := credential res0 _ %s.1
    have hn : cabolHasScriptAddress %s ⟨⟨.ScriptCredential %s,s0⟩,v0,d0,r0⟩ = false := by
      simp [cabolHasScriptAddress, cabolScriptCredentialMatches, %s, %s]
    simp [hn] at %s
  rcases i1 with ⟨ref1, res1⟩
  rcases i2 with ⟨ref2, res2⟩
  obtain ⟨s1,v1,d1,r1,rfl⟩ := credential res1 _ %s.1
  obtain ⟨s2,v2,d2,r2,rfl⟩ := credential res2 _ %s.2
  rcases txInfoOutputs with _ | %s <;> simp at %s %s %s
  all_goals
    obtain ⟨s3,v3,d3,r3,rfl⟩ := credential o0 _ %s.1
    have hn' : cabolHasScriptAddress %s ⟨⟨.ScriptCredential %s,s3⟩,v3,d3,r3⟩ = false := by
      simp [cabolHasScriptAddress, cabolScriptCredentialMatches, %s, %s]
    simp [hn'] at %s
%s
|}
        i0 ic inputs i0 rest head head rest ic ic ic output_cases o0 oc outputs o0 rest head head rest oc credentials in
  let tail = match finish with
    | `Equality (eq,le) -> Printf.sprintf
        "  unfold %s\n  cabolScanDecision\n  apply scanEq %s\n%s  exact True.intro\n"
        goal eq (nonnegative le)
    | `NegativeField (signed,field,number,fact,lt) -> Printf.sprintf
        {|  rcases txInfoSignatories with _ | ⟨sig, _ | ⟨_,_⟩⟩ <;> simp at %s
  all_goals
    cases d4 <;> simp [cabolOutputInlineDatumFieldEquals, %s, cabolRedeemerPathField, cabolDataPathField, cabolHasScriptAddress, cabolScriptCredentialMatches] at %s
    rename_i datum
    cases datum <;> simp at %s
    rename_i tag fs
    cases fs <;> simp at %s
    subst_vars
    unfold %s
    cabolScanDecision
    simp only [%s, cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s
    apply scanLt %s
    cabolScanDecision
    apply scanEq rfl
    cabolScanDecision
    apply scanLt %s
    exact True.intro
|} signed field fact fact fact goal number lt lt lt in
  let proof = record ^ Printf.sprintf
    {|  cases ctx
  rename_i txInfo redeemer scriptInfo
  cases txInfo
  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation
  cases scriptInfo <;> simp [cabolSpendingDatum] at %s
  rename_i ownTxOutRef ownDatum
  split at %s <;> try contradiction
%s  simp at %s
  obtain ⟨%s, rfl⟩ := hRecord redeemer %s
%s%s%s|} datum datum spine
      redeemer (String.concat ", " names) redeemer splits reference_split tail
  in
  "  try\n    solve\n    | " ^ String.trim (String.concat "\n"
    (List.map (fun s -> "    " ^ s) (String.split_on_char '\n' proof))) ^ "\n"

(* A singleton with two observed fields. The output may have an arbitrary
   constructor tag and suffix. Only the source datum has exact arity. *)
let field_update ~goal ~datum ~integer ~bytes ~ibound ~obound ~own ~inp ~out
    ~first ~second ~greater ~amount ~key =
  Printf.sprintf
    {|  try
    solve
    | cases ctx
      rename_i txInfo redeemer scriptInfo
      cases txInfo
      rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation
      cases scriptInfo <;> simp [cabolSpendingDatum] at %s
      rename_i ownTxOutRef ownDatum
      split at %s <;> try contradiction
      rename_i fs
      rcases fs with _ | ⟨balance, _ | ⟨owner, rest⟩⟩ <;> simp at %s
      subst rest
      cases balance <;> simp [cabolSpendingDatum, cabolDatumIntegerPathField, cabolDatumPathField, cabolDataPathField] at %s
      cases owner <;> simp [cabolSpendingDatum, cabolDatumBytesPathField, cabolDatumPathField, cabolDataPathField] at %s
      rcases txInfoInputs with _ | ⟨⟨_,i⟩,_ | ⟨_,_⟩⟩ <;> simp at %s %s
      rcases txInfoOutputs with _ | ⟨o,_ | ⟨_,_⟩⟩ <;> simp at %s %s
      obtain ⟨si,vi,di,ri,rfl⟩ := credential i _ %s
      obtain ⟨so,vo,do_,ro,rfl⟩ := credential o _ %s
      simp at %s
      subst di
      cases do_ <;> simp [cabolOutputInlineDatumFieldEquals] at %s
      rename_i od
      cases od <;> simp at %s
      rename_i tag fields
      rcases fields with _ | ⟨first, _ | ⟨second, more⟩⟩ <;>
        simp [cabolHasScriptAddress, cabolScriptCredentialMatches, cabolOutputInlineDatumFieldEquals, %s, cabolSpendingDatum, cabolDatumPathField, cabolDataPathField] at %s %s
      subst first
      subst second
      simp [cabolOutputsAtScriptHashDatumFieldIntegerCompareCount, cabolOutputInlineDatumFieldIntegerCompare, cabolCompareInteger, cabolHasScriptAddress, cabolScriptCredentialMatches, %s, cabolDatumIntegerPathField, cabolSpendingDatum, cabolDatumPathField, cabolDataPathField] at %s
      unfold %s
      cabolScanDecision
      apply scanNotLe %s
      cabolScanDecision
      apply scanEqBytes rfl
      exact True.intro
|}
    datum datum datum integer bytes inp ibound out
    obound inp out own first first key first
    second amount greater goal greater

(* A credential check can recur in the count and in both field scans.
   Split its Boolean result once and transport that same equality through
   the suspended CEK steps. Both branches must establish success. *)
let repeated_helpers = {|
private theorem eitherDecision {k : Bool → PlutusCore.UPLC.CekMachine.State} {b : Bool}
    (pos : b = true → isSuccessful (k true)) (neg : b = false → isSuccessful (k false)) :
    cabolScanReturn k b := by
  cases b
  · exact neg rfl
  · exact pos rfl

private theorem knownDecision {k : Bool → PlutusCore.UPLC.CekMachine.State} {b v : Bool}
    (eq : b = v) (ok : isSuccessful (k v)) : cabolScanReturn k b := by
  subst b
  exact ok

|}

let repeated_fields ~goal ~datum ~redeemer ~bytes ~integer ~tag ~out ~first
    ~second ~middle ~last ~inp ~ibound ~obound ~amount ~key ~width ~index =
  let pattern =
    List.fold_right (fun f tail -> Printf.sprintf "_ | ⟨%s, %s⟩" f tail)
      (List.init width (fun i -> if i = index then "changed" else "_")) "rest"
  in
  Printf.sprintf
    {|  try
    solve
    | cases ctx
      rename_i txInfo redeemer scriptInfo
      cases txInfo
      rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation
      cases scriptInfo <;> simp [cabolSpendingDatum] at %s
      rename_i ownTxOutRef ownDatum
      split at %s <;> try contradiction
      rename_i fs
      rcases fs with _ | ⟨balance, _ | ⟨owner, rest⟩⟩ <;> simp at %s
      subst rest
      cases owner <;> simp [cabolSpendingDatum, cabolDatumBytesPathField, cabolDatumPathField, cabolDataPathField] at %s
      cases redeemer <;> simp [cabolCurrentRedeemerConstrTagIs, cabolDataConstrTagIs] at %s
      rename_i rtag rfields
      subst %s
      rcases rfields with %s <;> simp at %s
      subst rest
      cases changed <;> simp [cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s
      rcases txInfoInputs with _ | ⟨_,_ | ⟨_,_⟩⟩ <;> simp at %s %s
      rcases txInfoOutputs with _ | ⟨o0,_ | ⟨o1,_ | ⟨⟨⟨c2,s2⟩,v2,d2,r2⟩,_ | ⟨_,_⟩⟩⟩⟩ <;> simp at %s %s %s %s
      have hb := %s.1
      rcases o0 with ⟨⟨c0,s0⟩,v0,d0,r0⟩
      cases c0 <;> simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at %s
      subst %s
      rcases o1 with ⟨⟨c1,s1⟩,v1,d1,r1⟩
      cases c1 <;> simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at hb
      subst hb
      cases d0 <;> simp [cabolOutputInlineDatumFieldEquals] at %s
      rename_i od0
      cases od0 <;> simp at %s
      rename_i otag ofields
      rcases ofields with _ | ⟨first, _ | ⟨second, more⟩⟩ <;>
        simp [cabolHasScriptAddress, cabolScriptCredentialMatches, cabolOutputInlineDatumFieldEquals, %s, %s, cabolSpendingDatum, cabolRedeemerPathField, cabolDatumPathField, cabolDataPathField] at %s %s
      subst first
      subst second
      cases c2 <;> unfold %s
      · cabolScanDecision
        apply scanEq rfl
        cabolScanDecision
        apply scanEqBytes rfl
        exact True.intro
      · cabolScanDecision
        apply eitherDecision
        all_goals
          intro branch
          cabolScanDecision
          apply knownDecision branch
          cabolScanDecision
          apply scanEq rfl
          cabolScanDecision
          apply knownDecision branch
          cabolScanDecision
          apply scanEqBytes rfl
          exact True.intro
|}
    datum datum datum bytes tag tag pattern redeemer integer inp ibound out
    middle last obound middle out out first first amount key first second goal
