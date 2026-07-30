import CardanoLedgerApi.V3
import CardanoLedgerApi.V1.Credential
import PlutusCore.Integer
import CabolBlaster.Obligations
import CabolBlaster.Spec

/-!
# Approach 3 O1 — observation extraction from Obligations hyps

Pure Lean (no blaster / no blasterProven). Extracts script-relevant
observations that source hyps + OCCURS-3 valid_context force:

* input/output list length = 3
* bank inputs = 2, bank outputs = 1
* account inputs = 1, account outputs = 1
* `0 ≤ balAfter` (redeemer leaf; already the deep model)

These feed O5 (observation-preserving CEK congruence). Do **not**
product-wire; no `bank09_pinned_to_original` here.
-/

set_option maxHeartbeats 4000000

open CardanoLedgerApi.V3
open CardanoLedgerApi.V1.Credential
open PlutusCore.Integer (Integer)

/-- Redeemer leaves used by the deep pin / product residual. -/
structure Bank09Leaves where
  balBefore : Integer
  balAfter : Integer
  withdrawn : Integer

/-- Structural counts the bank-09 PROCEDURE observes (via count/sum builtins). -/
structure Bank09StructureObs where
  inputLen : Nat
  outputLen : Nat
  bankIns : Integer
  bankOuts : Integer
  acctIns : Integer
  acctOuts : Integer

/-- Combined observation for Approach 3 morphism. -/
structure Bank09Obs where
  leaves : Bank09Leaves
  shape : Bank09StructureObs
  balAfterNonNeg : Prop

/-- Extract redeemer leaves (defaults 0 if path missing — hyps force presence). -/
def bank09_leaves_of (ctx : ScriptContext) : Bank09Leaves :=
  { balBefore :=
      match cabolRedeemerIntegerPathField [0] ctx with
      | some v => v
      | none => 0
    balAfter := cabolInteger_account_balance_after_of_bank_redeemer ctx
    withdrawn := cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx }

/-- Extract structural counts with OCCURS-3 bound (matches generator). -/
def bank09_structure_of (ctx : ScriptContext) : Bank09StructureObs :=
  let ins := ctx.scriptContextTxInfo.txInfoInputs
  let outs := ctx.scriptContextTxInfo.txInfoOutputs
  { inputLen := ins.length
    outputLen := outs.length
    bankIns :=
      cabolInputsAtScriptHashCountBounded 3 cabolScriptHash_bank_script ins
    bankOuts :=
      cabolOutputsAtScriptHashCountBounded 3 cabolScriptHash_bank_script outs
    acctIns :=
      cabolInputsAtScriptHashCountBounded 3 cabolScriptHash_account_script ins
    acctOuts :=
      cabolOutputsAtScriptHashCountBounded 3 cabolScriptHash_account_script outs }

/-- Full observation package. -/
def bank09_obs_of (ctx : ScriptContext) : Bank09Obs :=
  let leaves := bank09_leaves_of ctx
  { leaves := leaves
    shape := bank09_structure_of ctx
    balAfterNonNeg := 0 ≤ leaves.balAfter }

/-- Expected structure under twin-bank theorem hyps (OCCURS 3 + COUNT predicates). -/
def bank09ExpectedStructure : Bank09StructureObs :=
  { inputLen := 3
    outputLen := 3
    bankIns := 2
    bankOuts := 1
    acctIns := 1
    acctOuts := 1 }

/-! ## O1.−1 — bank vs account script hashes are distinct -/

theorem bank09_bank_ne_account_hash :
    cabolScriptHash_bank_script ≠ cabolScriptHash_account_script := by
  native_decide

/-- A single output cannot match both bank and account script credentials. -/
theorem bank09_not_both_bank_and_acct (o : TxOut)
    (hB : cabolHasScriptAddress cabolScriptHash_bank_script o = true)
    (hA : cabolHasScriptAddress cabolScriptHash_account_script o = true) : False := by
  unfold cabolHasScriptAddress cabolScriptCredentialMatches at hB hA
  match hc : o.txOutAddress.addressCredential with
  | Credential.PubKeyCredential _ =>
    simp [hc] at hB
  | Credential.ScriptCredential sh =>
    -- simp reduces equalsData (B sh) (B hash) = true to sh = hash
    simp [hc] at hB hA
    have hEq : cabolScriptHash_bank_script = cabolScriptHash_account_script :=
      hB.symm.trans hA
    exact bank09_bank_ne_account_hash hEq

theorem bank09_not_both_bank_and_acct_in (i : TxInInfo)
    (hB : cabolHasScriptAddress cabolScriptHash_bank_script i.txInInfoResolved = true)
    (hA : cabolHasScriptAddress cabolScriptHash_account_script i.txInInfoResolved = true) :
    False :=
  bank09_not_both_bank_and_acct i.txInInfoResolved hB hA

/-! ## O1.0 — model leaf (already in Lift; re-export shape without PropSpecDeep) -/

theorem bank09_obs_hyps_imply_balAfter_nonneg
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx) :
    0 ≤ (bank09_leaves_of ctx).balAfter := by
  have hB :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_10 ctx h
  -- leaves.balAfter definitionally = redeemer extractor used in hyp 10
  change 0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx
  dsimp [cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at hB
  cases hx : decide (0 ≤ cabolInteger_account_balance_after_of_bank_redeemer ctx) with
  | true => exact of_decide_eq_true hx
  | false => simp [hx] at hB

/-! ## O1.1 — OCCURS-3 length bounds from valid_context -/

/-- Inputs length ≤ 3 from OCCURS bound in valid_context. -/
theorem bank09_valid_inputs_len_le_3
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_valid_context ctx) :
    ctx.scriptContextTxInfo.txInfoInputs.length ≤ 3 := by
  -- valid_context is a long ∧-chain; OCCURS bound is the 9th conjunct (0-index: after
  -- 4 redeemer/path, spending datum, redeemer constr, scriptInfo, own-input, then bounds).
  -- Unfold and project by repeated `.left`/`.right`.
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_valid_context at h
  -- 28 conjuncts: take the inputs-bound clause by peeling.
  -- Structure: a1 ∧ a2 ∧ … ∧ a9_inputs_bound ∧ a10_outputs_bound ∧ …
  have hBound : (match ctx.scriptContextTxInfo.txInfoInputs with
    | [] => True
    | _ :: inputBoundRest3 =>
      match inputBoundRest3 with
      | [] => True
      | _ :: inputBoundRest2 =>
        match inputBoundRest2 with
        | [] => True
        | _ :: inputBoundRest1 =>
          match inputBoundRest1 with
          | [] => True
          | _ :: _ => False) := by
    -- Peel 8 lefts to reach the 9th conjunct (index 8).
    exact h.2.2.2.2.2.2.2.2.1
  -- Convert match-bound into length ≤ 3 by cases on the list.
  match hins : ctx.scriptContextTxInfo.txInfoInputs with
  | [] => simp [hins]
  | a :: rest1 =>
    match rest1 with
    | [] => simp [hins]
    | b :: rest2 =>
      match rest2 with
      | [] => simp [hins]
      | c :: rest3 =>
        match rest3 with
        | [] => simp [hins]
        | d :: rest4 =>
          -- hBound is False under this shape
          simp [hins] at hBound

/-- Outputs length ≤ 3 from OCCURS bound in valid_context. -/
theorem bank09_valid_outputs_len_le_3
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_valid_context ctx) :
    ctx.scriptContextTxInfo.txInfoOutputs.length ≤ 3 := by
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_valid_context at h
  have hBound : (match ctx.scriptContextTxInfo.txInfoOutputs with
    | [] => True
    | _ :: outputBoundRest3 =>
      match outputBoundRest3 with
      | [] => True
      | _ :: outputBoundRest2 =>
        match outputBoundRest2 with
        | [] => True
        | _ :: outputBoundRest1 =>
          match outputBoundRest1 with
          | [] => True
          | _ :: _ => False) := by
    exact h.2.2.2.2.2.2.2.2.2.1
  match houts : ctx.scriptContextTxInfo.txInfoOutputs with
  | [] => simp [houts]
  | a :: rest1 =>
    match rest1 with
    | [] => simp [houts]
    | b :: rest2 =>
      match rest2 with
      | [] => simp [houts]
      | c :: rest3 =>
        match rest3 with
        | [] => simp [houts]
        | d :: rest4 =>
          simp [houts] at hBound

/-! ## O1.2 — bank input count = 2 from source hyp 1 + length ≤ 3 -/

/-- Under hyp-1 shape on a length-≤3 list, bounded bank-input count is 2. -/
theorem bank09_bank_in_count_of_hyp1
    (ctx : ScriptContext)
    (hSrc : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx)
    (hLen : ctx.scriptContextTxInfo.txInfoInputs.length ≤ 3) :
    cabolInputsAtScriptHashCountBounded 3 cabolScriptHash_bank_script
      ctx.scriptContextTxInfo.txInfoInputs = (2 : Integer) := by
  have h1 :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_1
      ctx hSrc
  -- Case-split on list structure forced by hyp1 + length ≤ 3.
  match hins : ctx.scriptContextTxInfo.txInfoInputs with
  | [] =>
    simp [hins] at h1
  | i0 :: rest0 =>
    match rest0 with
    | [] =>
      -- length 1: hyp1 requires a second bank → False
      simp [hins] at h1
    | i1 :: rest1 =>
      match rest1 with
      | [] =>
        -- length 2: both must be bank
        simp [hins, cabolInputsAtScriptHashCountBounded] at h1 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_bank_script i0.txInInfoResolved <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_bank_script i1.txInInfoResolved <;>
            simp [h0, h1b] at h1 ⊢
      | i2 :: rest2 =>
        -- length ≥ 3; length ≤ 3 ⇒ rest2 = []
        have hRest : rest2 = [] := by
          have : (i0 :: i1 :: i2 :: rest2).length ≤ 3 := by
            simpa [hins] using hLen
          cases rest2 with
          | nil => rfl
          | cons _ _ =>
            simp at this
        subst hRest
        simp [hins, cabolInputsAtScriptHashCountBounded] at h1 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_bank_script i0.txInInfoResolved <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_bank_script i1.txInInfoResolved <;>
            cases h2 : cabolHasScriptAddress cabolScriptHash_bank_script i2.txInInfoResolved <;>
              simp [h0, h1b, h2] at h1 ⊢

/-- Full hyps ⇒ bank input observation = 2. -/
theorem bank09_hyps_bank_ins_eq_two
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).bankIns = (2 : Integer) := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  have hLen := bank09_valid_inputs_len_le_3 ctx hVal
  simpa [bank09_structure_of] using bank09_bank_in_count_of_hyp1 ctx hSrc hLen

/-! ## O1.3 — bank output count = 1 from source hyp 2 + length ≤ 3 -/

theorem bank09_bank_out_count_of_hyp2
    (ctx : ScriptContext)
    (hSrc : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx)
    (hLen : ctx.scriptContextTxInfo.txInfoOutputs.length ≤ 3) :
    cabolOutputsAtScriptHashCountBounded 3 cabolScriptHash_bank_script
      ctx.scriptContextTxInfo.txInfoOutputs = (1 : Integer) := by
  have h2 :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_2
      ctx hSrc
  match houts : ctx.scriptContextTxInfo.txInfoOutputs with
  | [] => simp [houts] at h2
  | o0 :: rest0 =>
    match rest0 with
    | [] =>
      simp [houts, cabolOutputsAtScriptHashCountBounded] at h2 ⊢
      cases h0 : cabolHasScriptAddress cabolScriptHash_bank_script o0 <;>
        simp [h0] at h2 ⊢
    | o1 :: rest1 =>
      match rest1 with
      | [] =>
        simp [houts, cabolOutputsAtScriptHashCountBounded] at h2 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_bank_script o0 <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_bank_script o1 <;>
            simp [h0, h1b] at h2 ⊢
      | o2 :: rest2 =>
        have hRest : rest2 = [] := by
          have : (o0 :: o1 :: o2 :: rest2).length ≤ 3 := by
            simpa [houts] using hLen
          cases rest2 with
          | nil => rfl
          | cons _ _ => simp at this
        subst hRest
        simp [houts, cabolOutputsAtScriptHashCountBounded] at h2 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_bank_script o0 <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_bank_script o1 <;>
            cases h2b : cabolHasScriptAddress cabolScriptHash_bank_script o2 <;>
              simp [h0, h1b, h2b] at h2 ⊢

theorem bank09_hyps_bank_outs_eq_one
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).bankOuts = (1 : Integer) := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  have hLen := bank09_valid_outputs_len_le_3 ctx hVal
  simpa [bank09_structure_of] using bank09_bank_out_count_of_hyp2 ctx hSrc hLen

/-! ## O1.4 — account input/output counts = 1 -/

theorem bank09_acct_in_count_of_hyp3
    (ctx : ScriptContext)
    (hSrc : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx)
    (hLen : ctx.scriptContextTxInfo.txInfoInputs.length ≤ 3) :
    cabolInputsAtScriptHashCountBounded 3 cabolScriptHash_account_script
      ctx.scriptContextTxInfo.txInfoInputs = (1 : Integer) := by
  have h3 :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_3
      ctx hSrc
  match hins : ctx.scriptContextTxInfo.txInfoInputs with
  | [] => simp [hins] at h3
  | i0 :: rest0 =>
    match rest0 with
    | [] =>
      simp [hins, cabolInputsAtScriptHashCountBounded] at h3 ⊢
      cases h0 : cabolHasScriptAddress cabolScriptHash_account_script i0.txInInfoResolved <;>
        simp [h0] at h3 ⊢
    | i1 :: rest1 =>
      match rest1 with
      | [] =>
        simp [hins, cabolInputsAtScriptHashCountBounded] at h3 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_account_script i0.txInInfoResolved <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_account_script i1.txInInfoResolved <;>
            simp [h0, h1b] at h3 ⊢
      | i2 :: rest2 =>
        have hRest : rest2 = [] := by
          have : (i0 :: i1 :: i2 :: rest2).length ≤ 3 := by
            simpa [hins] using hLen
          cases rest2 with
          | nil => rfl
          | cons _ _ => simp at this
        subst hRest
        simp [hins, cabolInputsAtScriptHashCountBounded] at h3 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_account_script i0.txInInfoResolved <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_account_script i1.txInInfoResolved <;>
            cases h2 : cabolHasScriptAddress cabolScriptHash_account_script i2.txInInfoResolved <;>
              simp [h0, h1b, h2] at h3 ⊢

theorem bank09_hyps_acct_ins_eq_one
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).acctIns = (1 : Integer) := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  have hLen := bank09_valid_inputs_len_le_3 ctx hVal
  simpa [bank09_structure_of] using bank09_acct_in_count_of_hyp3 ctx hSrc hLen

theorem bank09_acct_out_count_of_hyp6
    (ctx : ScriptContext)
    (hSrc : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx)
    (hLen : ctx.scriptContextTxInfo.txInfoOutputs.length ≤ 3) :
    cabolOutputsAtScriptHashCountBounded 3 cabolScriptHash_account_script
      ctx.scriptContextTxInfo.txInfoOutputs = (1 : Integer) := by
  have h6 :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_6
      ctx hSrc
  match houts : ctx.scriptContextTxInfo.txInfoOutputs with
  | [] => simp [houts] at h6
  | o0 :: rest0 =>
    match rest0 with
    | [] =>
      simp [houts, cabolOutputsAtScriptHashCountBounded] at h6 ⊢
      cases h0 : cabolHasScriptAddress cabolScriptHash_account_script o0 <;>
        simp [h0] at h6 ⊢
    | o1 :: rest1 =>
      match rest1 with
      | [] =>
        simp [houts, cabolOutputsAtScriptHashCountBounded] at h6 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_account_script o0 <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_account_script o1 <;>
            simp [h0, h1b] at h6 ⊢
      | o2 :: rest2 =>
        have hRest : rest2 = [] := by
          have : (o0 :: o1 :: o2 :: rest2).length ≤ 3 := by
            simpa [houts] using hLen
          cases rest2 with
          | nil => rfl
          | cons _ _ => simp at this
        subst hRest
        simp [houts, cabolOutputsAtScriptHashCountBounded] at h6 ⊢
        cases h0 : cabolHasScriptAddress cabolScriptHash_account_script o0 <;>
          cases h1b : cabolHasScriptAddress cabolScriptHash_account_script o1 <;>
            cases h2b : cabolHasScriptAddress cabolScriptHash_account_script o2 <;>
              simp [h0, h1b, h2b] at h6 ⊢

theorem bank09_hyps_acct_outs_eq_one
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).acctOuts = (1 : Integer) := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  have hLen := bank09_valid_outputs_len_le_3 ctx hVal
  simpa [bank09_structure_of] using bank09_acct_out_count_of_hyp6 ctx hSrc hLen

/-! ## O1.5 — exact length 3 from counts (2 bank + 1 account ⇒ ≥3, OCCURS ⇒ ≤3) -/

theorem bank09_hyps_input_len_eq_3
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).inputLen = 3 := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  have hLen := bank09_valid_inputs_len_le_3 ctx hVal
  have hBank := bank09_bank_in_count_of_hyp1 ctx hSrc hLen
  have hAcct := bank09_acct_in_count_of_hyp3 ctx hSrc hLen
  -- 2 bank + 1 account on a list of length ≤ 3 ⇒ length = 3 (and disjoint tags).
  match hins : ctx.scriptContextTxInfo.txInfoInputs with
  | [] =>
    simp [hins, cabolInputsAtScriptHashCountBounded] at hBank
  | i0 :: rest0 =>
    match rest0 with
    | [] =>
      simp [hins, cabolInputsAtScriptHashCountBounded] at hBank hAcct
      -- single element cannot be both bank count 2 and account count 1
      cases hB : cabolHasScriptAddress cabolScriptHash_bank_script i0.txInInfoResolved <;>
        cases hA : cabolHasScriptAddress cabolScriptHash_account_script i0.txInInfoResolved <;>
          simp [hB, hA] at hBank hAcct
    | i1 :: rest1 =>
      match rest1 with
      | [] =>
        -- length 2: bank count 2 ⇒ both bank; account on either ⇒ dual script tag
        simp [hins, cabolInputsAtScriptHashCountBounded] at hBank hAcct
        cases hB0 : cabolHasScriptAddress cabolScriptHash_bank_script i0.txInInfoResolved <;>
          cases hB1 : cabolHasScriptAddress cabolScriptHash_bank_script i1.txInInfoResolved <;>
            cases hA0 : cabolHasScriptAddress cabolScriptHash_account_script i0.txInInfoResolved <;>
              cases hA1 : cabolHasScriptAddress cabolScriptHash_account_script i1.txInInfoResolved <;>
                first
                | (exfalso; exact bank09_not_both_bank_and_acct_in i0 hB0 hA0)
                | (exfalso; exact bank09_not_both_bank_and_acct_in i1 hB1 hA1)
                | simp [hB0, hB1, hA0, hA1] at hBank hAcct
      | i2 :: rest2 =>
        have hRest : rest2 = [] := by
          have : (i0 :: i1 :: i2 :: rest2).length ≤ 3 := by
            simpa [hins] using hLen
          cases rest2 with
          | nil => rfl
          | cons _ _ => simp at this
        subst hRest
        simp [bank09_structure_of, hins]

/-- Outputs length ≤ 3 under full hyps (OCCURS). Exact =3 needs attacker≠script
    address disjointness (redeemer attacker Data vs ScriptCredential); deferred. -/
theorem bank09_hyps_output_len_le_3
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).outputLen ≤ 3 := by
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  simpa [bank09_structure_of] using bank09_valid_outputs_len_le_3 ctx hVal

/-- Outputs length ≥ 2 under full hyps (bank out = 1 and account out = 1). -/
theorem bank09_hyps_output_len_ge_2
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    2 ≤ (bank09_structure_of ctx).outputLen := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  have hVal :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_valid_context
      ctx h
  have hLen := bank09_valid_outputs_len_le_3 ctx hVal
  have hBank := bank09_bank_out_count_of_hyp2 ctx hSrc hLen
  have hAcct := bank09_acct_out_count_of_hyp6 ctx hSrc hLen
  match houts : ctx.scriptContextTxInfo.txInfoOutputs with
  | [] => simp [houts, cabolOutputsAtScriptHashCountBounded] at hBank
  | o0 :: rest0 =>
    match rest0 with
    | [] =>
      simp [houts, cabolOutputsAtScriptHashCountBounded] at hBank hAcct
      cases hB : cabolHasScriptAddress cabolScriptHash_bank_script o0 <;>
        cases hA : cabolHasScriptAddress cabolScriptHash_account_script o0
      · simp [hB, hA] at hBank
      · simp [hB, hA] at hBank
      · simp [hB, hA] at hAcct
      · exfalso; exact bank09_not_both_bank_and_acct o0 hB hA
    | _o1 :: _rest1 =>
      -- length ≥ 2
      simp [bank09_structure_of, houts]

/-! ## O1 summary: structure counts under full hyps -/

/-- O1 package: under full product hyps, structure observations match twin-bank
    COUNT shape (bankIns=2, bankOuts=1, acctIns/Outs=1, inputLen=3, model leaf).
    Output length is only bounded 2 ≤ len ≤ 3 until attacker≠script lift lands. -/
theorem bank09_hyps_structure_counts
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    (bank09_structure_of ctx).bankIns = 2 ∧
    (bank09_structure_of ctx).bankOuts = 1 ∧
    (bank09_structure_of ctx).acctIns = 1 ∧
    (bank09_structure_of ctx).acctOuts = 1 ∧
    (bank09_structure_of ctx).inputLen = 3 ∧
    2 ≤ (bank09_structure_of ctx).outputLen ∧
    (bank09_structure_of ctx).outputLen ≤ 3 ∧
    0 ≤ (bank09_leaves_of ctx).balAfter := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact bank09_hyps_bank_ins_eq_two ctx h
  · exact bank09_hyps_bank_outs_eq_one ctx h
  · exact bank09_hyps_acct_ins_eq_one ctx h
  · exact bank09_hyps_acct_outs_eq_one ctx h
  · exact bank09_hyps_input_len_eq_3 ctx h
  · exact bank09_hyps_output_len_ge_2 ctx h
  · exact bank09_hyps_output_len_le_3 ctx h
  · have hSrc :=
      cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
        ctx h
    exact bank09_obs_hyps_imply_balAfter_nonneg ctx hSrc
