(* The ledger model is more structured than the input to the CEK.
   Derive the two conversion properties used by a singleton output
   projection before simplifying the prepared program. *)
(** Fail closed: uplcrane FFI terms have no on-chain proof. *)
let check_no_uplcrane_ffi (term : Cabol_uplc.Uplc_ast.term) : unit =
  if Cabol_uplc.Uplc_ast.term_contains_ffi term then
    failwith
      "FFI-E4001: Blaster proof generation refuses uplcrane FFI terms \
       (tags 101..126 have no Cardano semantics)"

let helpers = {|
section
open PlutusCore.Data (Data)
open PlutusCore.ByteString (ByteString)
open PlutusCore.Value.Internal
section
open CardanoLedgerApi.V1.Contexts
-- Name resolution only. Use the six private constants of the pinned PV11
-- decoder in induction proofs, without reimplementing the codec or adding
-- any reduction rules. The public statement mentions only the ledger
-- predicate, unValueData, lookupCoin and lovelaceOf.
open Lean in
run_cmd do
  for n in [`unValueDataInner, `unValueDataOuter, `parseKey, `parseQty, `checkAscending, `parseInner] do
    let f := mkPrivateNameCore `PlutusCore.UPLC.Term.Basic (`PlutusCore.Value.Internal ++ n)
    unless (← getEnv).contains f do throwError "missing decoder definition {f}"
    modifyEnv fun env => addAlias env n f


private theorem parse_positive (n : Int) (h : 0 < n) (bound : validQuantity n = true) :
    parseQty (.I n) = .ok n ∧ (n == 0) = false := by
  simp [parseQty, bound]
  omega

private theorem ascending (p t : ByteString) (h : p < t) :
    checkAscending (some p) t = .ok () := by
  have x : p.data < t.data := h
  simp [checkAscending, keyCmp, x]

private theorem okBind {α β : Type} (a : α) (f : α → Except String β) :
    (Except.ok a >>= f) = f a := rfl

private theorem tokens_ok (xs : List (Data × Data)) (prev : ByteString)
    (h : validTxOutValue.validTokens xs prev = true) :
    ∃ ts, unValueDataInner (some prev) xs = .ok ts := by
  induction xs generalizing prev with
  | nil => exact ⟨[],rfl⟩
  | cons a rest ih =>
    obtain ⟨t, n⟩ := a
    cases t <;> cases n <;> simp only [validTxOutValue.validTokens, Bool.false_eq_true] at h
    rename_i token qty
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    obtain ⟨⟨⟨⟨lt, key⟩, pos⟩, qtyBound⟩, tail⟩ := h
    obtain ⟨ts, hts⟩ := ih token tail
    obtain ⟨parsed, nz⟩ := parse_positive qty pos qtyBound
    refine ⟨(token,qty)::ts, ?_⟩
    simp only [unValueDataInner,parseKey,key,parsed,nz,ascending prev token lt,hts,
      if_true,Bool.false_eq_true,if_false,okBind,pure_bind]

private theorem currencies_ok (xs : List (Data × Data)) (prev : ByteString)
    (h : validTxOutValue.validCurrencySymbol xs prev = true) :
    ∃ vs, unValueDataOuter (some prev) xs = .ok vs := by
  induction xs generalizing prev with
  | nil => exact ⟨[],rfl⟩
  | cons a rest ih =>
    obtain ⟨k, v⟩ := a
    cases k <;> try simp only [validTxOutValue.validCurrencySymbol,Bool.false_eq_true] at h
    rename_i cur
    cases v <;> try simp only [validTxOutValue.validCurrencySymbol,Bool.false_eq_true] at h
    rename_i tokens
    cases tokens <;> try simp only [validTxOutValue.validCurrencySymbol,Bool.false_eq_true] at h
    rename_i first more
    obtain ⟨t,n⟩ := first
    cases t <;> cases n <;> simp only [validTxOutValue.validCurrencySymbol,Bool.false_eq_true] at h
    rename_i token qty
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    obtain ⟨⟨⟨⟨⟨⟨lt, curKey⟩, tokenKey⟩, pos⟩, qtyBound⟩, valid⟩, tail⟩ := h
    obtain ⟨ts, hts⟩ := tokens_ok more token valid
    obtain ⟨vs, hvs⟩ := ih cur tail
    obtain ⟨parsed, nz⟩ := parse_positive qty pos qtyBound
    refine ⟨(cur,(token,qty)::ts)::vs, ?_⟩
    simp only [unValueDataOuter,parseInner,unValueDataInner,parseKey,curKey,tokenKey,parsed,nz,
      ascending prev cur lt,hts,hvs,if_true,Bool.false_eq_true,if_false,okBind,pure_bind]
    rfl

private theorem coin_ok (xs : List (Data × Data)) (h : validTxOutValue xs = true) :
    ∃ v, unValueData (.Map xs) = .ok v ∧
      lookupCoin "" "" v = CardanoLedgerApi.V1.Value.lovelaceOf xs := by
  unfold validTxOutValue at h
  split at h
  · rename_i n rest
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    obtain ⟨⟨pos,bound⟩,tail⟩ := h
    obtain ⟨vs,hvs⟩ := currencies_ok rest ⟨""⟩ tail
    obtain ⟨parsed,nz⟩ := parse_positive n pos bound
    refine ⟨("",[("",n)])::vs,?_,rfl⟩
    have key : validKey ⟨""⟩ = true := rfl
    have ascendingEmpty : checkAscending none ⟨""⟩ = .ok () := rfl
    simp only [unValueData,unValueDataOuter,parseInner,unValueDataInner,parseKey,key,parsed,nz,
      ascendingEmpty,hvs,if_true,Bool.false_eq_true,if_false,okBind,pure_bind]
    rfl
  · contradiction
end
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)

private theorem cred_exact (d : Data) (c : Credential) (h : IsData.fromData d = some c) :
    d = IsData.toData c := by
  simp only [IsData.fromData] at h
  split at h <;> cases h <;> rfl

private theorem stake_exact (d : Data) (s : StakingCredential) (h : IsData.fromData d = some s) :
    d = IsData.toData s := by
  simp only [IsData.fromData] at h
  split at h
  · split at h
    · contradiction
    · rename_i c hc
      cases h
      rw [cred_exact _ _ hc]
      rfl
  · cases h
    rfl
  · contradiction

private theorem stake_option_exact (d : Data) (s : Option StakingCredential) (h : IsData.fromData d = some s) :
    d = IsData.toData s := by
  simp only [IsData.fromData] at h
  split at h
  · cases h
    rfl
  · split at h
    · contradiction
    · rename_i c hc
      cases h
      rw [stake_exact _ _ hc]
      rfl
  · contradiction

private theorem addr_exact (d : Data) (a : Address) (h : IsData.fromData d = some a) :
    d = IsData.toData a := by
  simp only [IsData.fromData] at h
  split at h
  · split at h
    · rename_i c s hc hs
      cases h
      rw [cred_exact _ _ hc, stake_option_exact _ _ hs]
      rfl
    · contradiction
  · contradiction

private theorem address_matches (d : Data) (o : CardanoLedgerApi.V3.TxOut)
    (h : cabolOutputAddressMatches d o = true) : d = IsData.toData o.txOutAddress := by
  unfold cabolOutputAddressMatches at h
  split at h
  · rename_i a ha
    rw [eq_of_beq h]
    exact addr_exact d a ha
  · contradiction
open Lean Meta Elab Tactic in
elab "cabolNextState" : tactic => withMainContext do
  let g ← getMainGoal
  let e ← zetaReduce (← g.getType)
  unless e.consumeMData.isAppOf ``isSuccessful do throwError "expected CEK success"
  let w ← whnf e.consumeMData.appArg!
  let state ← if w.isAppOfArity ``Decidable.rec 5 then do
      let #[p, _, no, yes, _] := w.getAppArgs | throwError "expected decision"
      let t := yes.bindingBody!.headBeta
      let f := no.bindingBody!.headBeta
      unless !t.hasLooseBVars && !f.hasLooseBVars do throwError "dependent decision"
      mkAppM ``ite #[p, t, f]
    else pure w
  replaceMainGoal [← g.replaceTargetDefEq (mkApp (mkConst ``isSuccessful) state)]
end
|}

let attempt ~goal ~address ~minimum ~integer ~datum ~redeemer ~bound ~valid ~source =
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
      rename_i seller tail
      cases tail <;> simp at %s
      rename_i price tail
      subst tail
      cases price <;> simp [cabolDatumIntegerPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      rename_i amount
      simp at %s
      split at %s <;> try contradiction
      cases txInfoOutputs <;> simp [%s, %s, cabolDatumIntegerPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      rename_i out os
      cases os <;> simp at %s
      simp [cabolBoolHolds] at %s
      obtain ⟨v, hDecode, hCoin⟩ := coin_ok out.txOutValue %s
      have hx := address_matches seller out %s.1
      subst seller
      have hPrice := %s.2
      try dsimp
      cabolNextState
      rw [if_pos ((PlutusCore.Data.equalsData_true_iff _ _).2 rfl)]
      cabolNextState
      change PlutusCore.Value.unValueData (CardanoLedgerApi.IsData.Class.IsData.toData out.txOutValue) = .ok v at hDecode
      rw [hDecode]
      cabolNextState
      change PlutusCore.Value.lookupCoin ⟨""⟩ ⟨""⟩ v = lovelaceOf out.txOutValue at hCoin
      rw [hCoin, if_pos]
      · exact True.intro
      · exact decide_eq_true hPrice
|}
    goal datum datum datum datum integer redeemer redeemer address
    minimum source bound valid valid source source


(* Singleton continuing output. The ledger hyp supplies an arbitrary
   canonical Value on each side. Neither map is truncated to its head. *)
let continuation_helpers = {|
private theorem scanDataEq {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : Data} (eq : x = y) (yes : isSuccessful (k true)) :
    cabolScanReturn k (equalsData x y) := by
  rw [(PlutusCore.Data.equalsData_true_iff _ _).2 eq]
  exact yes

open PlutusCore.UPLC.CekValue PlutusCore.UPLC.BuiltinFunctions.Evaluate in
private theorem scanValue {k : Option CekValue → PlutusCore.UPLC.CekMachine.State}
    {d : Data} {v : PlutusCore.Value.Value} {sv : PlutusCore.Default.BuiltinSemanticsVariant}
    (ok : PlutusCore.Value.unValueData d = .ok v)
    (yes : isSuccessful (k (some (.VCon (.Value v))))) :
    cabolScanBuiltin k (evaluateBuiltinFunction sv .UnValueData [.VCon (.Data d)]) := by
  simp only [evaluateBuiltinFunction, ok]
  exact yes
|}

let continuation ~goal ~datum ~redeemer ~bytes ~integer ~bound ~valid_i ~valid_o
    ~in_addr ~out_addr ~in_coin ~out_coin ~inline ~difference ~total ~next_data ~delta =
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
      rcases fields with _ | ⟨owner, _ | ⟨msgs, tail⟩⟩ <;> simp at %s
      subst tail
      cases owner <;> simp [cabolDatumBytesPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s
      rename_i owner
      simp at %s
      split at %s <;> try contradiction
      rename_i fields
      rcases fields with _ | ⟨updated, _ | ⟨required, tail⟩⟩ <;> simp at %s
      subst tail
      cases required <;> simp [cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s
      rename_i amount
      rcases txInfoInputs with _ | ⟨⟨ref,res⟩, _ | ⟨_,_⟩⟩ <;> simp [cabolBoolHolds] at %s
      simp at %s
      obtain ⟨s,v,d,r,rfl⟩ := credential res _ %s
      obtain ⟨val,hdec,hcoin⟩ := coin_ok v %s
      simp [cabolHasScriptAddress, cabolScriptCredentialMatches, %s, %s, cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s
      rcases txInfoOutputs with _ | ⟨out, _ | ⟨_,_⟩⟩ <;> simp at %s %s
      obtain ⟨so,vo,do_,ro,rfl⟩ := credential out _ %s
      simp [cabolBoolHolds] at %s
      obtain ⟨valO,hdecO,hcoinO⟩ := coin_ok vo %s
      simp [cabolHasScriptAddress, cabolScriptCredentialMatches, %s, cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s
      cases do_ <;> simp [cabolHasScriptAddress, cabolScriptCredentialMatches, cabolOutputInlineDatumEquals, %s, cabolDatumBytesPathField, cabolDatumPathField, cabolSpendingDatum, cabolRedeemerPathField, cabolDataPathField] at %s
      rename_i actual
      subst actual
      try dsimp
      cabolNextState
      change PlutusCore.Value.unValueData (CardanoLedgerApi.IsData.Class.IsData.toData v) = .ok val at hdec
      rw [hdec]
      cabolNextState
      change PlutusCore.Value.lookupCoin ⟨""⟩ ⟨""⟩ val = lovelaceOf v at hcoin
      rw [hcoin, %s, if_neg]
      · cabolScanDecision
        apply scanDataEq rfl
        cabolScanDecision
        change PlutusCore.Value.unValueData (CardanoLedgerApi.IsData.Class.IsData.toData vo) = .ok valO at hdecO
        apply scanValue hdecO
        cabolScanDecision
        change PlutusCore.Value.lookupCoin ⟨""⟩ ⟨""⟩ valO = lovelaceOf vo at hcoinO
        apply scanEq (hcoinO.trans %s)
        exact True.intro
      · change ¬ decide (amount < 0 + (amount - %d) + %d) = true
        simp
|}
    goal datum datum datum bytes redeemer redeemer redeemer
    integer valid_i in_addr in_addr valid_i difference total in_coin
    out_addr bound out_addr valid_o valid_o total out_coin next_data
    inline in_coin out_coin delta delta

let companion_helpers = {|
private theorem scanLeTrue {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.Integer.Integer} (le : x ≤ y)
    (yes : isSuccessful (k true)) :
    cabolScanReturn k (PlutusCore.Integer.lessThanEqualsInteger x y) := by
  change cabolScanReturn k (decide (x ≤ y))
  rw [show decide (x ≤ y) = true by simp [le]]
  exact yes

private theorem scanBytesEqFalse {k : Bool → PlutusCore.UPLC.CekMachine.State}
    {x y : PlutusCore.ByteString.ByteString} (ne : x ≠ y)
    (no : isSuccessful (k false)) :
    cabolScanReturn k (PlutusCore.ByteString.equalsByteString x y) := by
  change cabolScanReturn k (x == y)
  rw [show (x == y) = false by simp [ne]]
  exact no

|}

(* Split only the unique script-credential match. Rewriting the three
   dependent counts first avoids a Cartesian product of input positions.
   The companion payload can have any tag and any suffix after field 3. *)
let companion ~goal ~count ~first ~second ~fourth ~payment ~hash ~datum
    ~redeemer ~integer ~inputs ~outputs ~valid_o ~paid ~amount ~address ~payload =
  Printf.sprintf
    {|  try
    solve
    | have hRecord2 : ∀ d : Data, (match d with | Data.Constr 0 fs => fs.length = 2 | _ => False) →
          ∃ a b : Data, d = Data.Constr 0 [a, b] := by
        intro d h
        split at h <;> try contradiction
        rename_i fields
        rcases fields with _ | ⟨a, _ | ⟨b, tail⟩⟩ <;> simp at h
        subst tail
        exact ⟨a, b, rfl⟩
      cases ctx
      rename_i txInfo redeemer scriptInfo
      cases txInfo
      rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation
      cases scriptInfo <;> simp [cabolSpendingDatum] at %s
      rename_i ownTxOutRef ownDatum
      split at %s <;> try contradiction
      rename_i datumFields
      rcases datumFields with _ | ⟨datumField0, _ | ⟨owners, datumTail⟩⟩ <;> simp at %s
      subst datumTail
      obtain ⟨redeemerField0, beneficiary, redeemerEq⟩ := hRecord2 redeemer %s
      subst redeemerEq
      cases redeemerField0 <;> simp [cabolRedeemerIntegerPathField, cabolRedeemerPathField, cabolDataPathField] at %s
      rename_i amount
      simp [%s, %s, %s, %s, cabolRedeemerPathField, cabolRedeemerIntegerPathField, cabolDatumPathField, cabolSpendingDatum, cabolDataPathField] at %s %s %s %s
      rcases txInfoOutputs with _ | ⟨out, _ | ⟨_, _⟩⟩ <;> simp at %s %s
      try simp only [Bool.and_eq_true, decide_eq_true_eq] at %s
      obtain ⟨hOutAddr, hOutLove⟩ := %s
      simp [cabolBoolHolds] at %s
      obtain ⟨valO, hdecO, hcoinO⟩ := coin_ok out.txOutValue %s
      have hBeneficiaryEq : beneficiary = CardanoLedgerApi.IsData.Class.IsData.toData out.txOutAddress :=
        address_matches beneficiary out hOutAddr
      have hOutLove' : amount ≤ PlutusCore.Value.lookupCoin ⟨""⟩ ⟨""⟩ valO :=
        hcoinO.symm ▸ hOutLove
      rcases txInfoInputs with _ | ⟨in0, _ | ⟨in1, _ | ⟨_, _⟩⟩⟩ <;>
        simp at %s %s %s %s %s
      rcases in0 with ⟨ref0, res0⟩
      rcases in1 with ⟨ref1, res1⟩
      simp at %s %s %s %s
      rcases %s with ⟨hMatch, hNon⟩ | ⟨hNon, hMatch⟩
      all_goals
        simp [hMatch,hNon] at %s %s %s
        obtain ⟨stakeM, vM, dM, rM, rfl⟩ := credential _ _ hMatch
        cases dM <;> simp [cabolOutputInlineDatumFieldEquals] at %s
        rename_i payload
        cases payload <;> simp at %s
        rename_i tagM fieldsM
        rcases fieldsM with _ | ⟨f0, _ | ⟨f1, _ | ⟨f2, _ | ⟨f3, more⟩⟩⟩⟩ <;>
          simp [cabolOutputInlineDatumFieldEquals] at %s %s %s
        subst f0
        subst f1
        subst f3
        first
          | (rcases res0 with ⟨⟨credN, stakeN⟩, vN, dN, rN⟩)
          | (rcases res1 with ⟨⟨credN, stakeN⟩, vN, dN, rN⟩)
        cases credN
      all_goals
        try
          rename_i other
          have hDifferent : other ≠ %s := by
            intro eq
            subst other
            simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at hNon
        unfold %s
        repeat' (cabolScanDecision; first
          | apply scanBytesEqFalse hDifferent
          | apply scanEq rfl
          | apply scanDataEq rfl
          | apply scanDataEq hBeneficiaryEq
          | apply scanDataEq hBeneficiaryEq.symm
          | apply scanValue hdecO
          | apply scanLeTrue hOutLove')
        exact True.intro
|}
    datum datum datum redeemer integer paid address payload amount first
    second fourth payment payment outputs payment payment valid_o valid_o inputs
    count first second fourth count first second fourth count first
    second fourth first first first second fourth hash goal
