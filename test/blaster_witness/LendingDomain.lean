-- Diagnostic only. Two required script continuations occupy the complete
-- output domain, but the required borrower payment has a PubKey credential.
-- Preserve the full imported hypotheses; never use emptiness as closure.
open CardanoLedgerApi.V3
open CardanoLedgerApi.V1.Credential
open CardanoLedgerApi.V1.Address
open CardanoLedgerApi.IsData.Class
open PlutusCore.Data (Data)
set_option maxHeartbeats 80000000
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
private theorem countTwoScripts (s : ScriptHash) (xs : List TxOut)
    (bound : xs.length ≤ 2)
    (count : cabolOutputsAtScriptHashLovelaceAtLeastCount s 1 xs = 2) :
    ∀ o ∈ xs, cabolHasScriptAddress s o = true := by
  cases xs with
  | nil => simp [cabolOutputsAtScriptHashLovelaceAtLeastCount] at count
  | cons a rest =>
    cases rest with
    | nil =>
      simp only [cabolOutputsAtScriptHashLovelaceAtLeastCount] at count
      split at count <;> simp_all
    | cons b tail =>
      have ht : tail = [] := by cases tail <;> simp_all
      subst tail
      have ha : cabolHasScriptAddress s a = true := by
        by_cases h : cabolHasScriptAddress s a = true
        · exact h
        · simp [cabolOutputsAtScriptHashLovelaceAtLeastCount, h] at count
          split at count <;> simp_all
      have hb : cabolHasScriptAddress s b = true := by
        by_cases h : cabolHasScriptAddress s b = true
        · exact h
        · simp [cabolOutputsAtScriptHashLovelaceAtLeastCount, h] at count
          split at count <;> simp_all
      intro o ho
      simp at ho
      rcases ho with rfl | rfl <;> assumption

theorem lendingHypothesesEmpty (ctx : ScriptContext) :
    ¬ cabolBlasterDiagnostic_non_first_lend_input_can_skip_borrower_payment_hypotheses ctx := by
  intro h
  have hv := h.1
  have hs := h.2
  have hb := cabolBlasterDiagnostic_non_first_lend_input_can_skip_borrower_payment_valid_context_hypothesis_12 ctx hv
  have hc := cabolBlasterDiagnostic_non_first_lend_input_can_skip_borrower_payment_source_hypothesis_2 ctx hs
  have hp := cabolBlasterDiagnostic_non_first_lend_input_can_skip_borrower_payment_source_hypothesis_3 ctx hs
  have ht := cabolBlasterDiagnostic_non_first_lend_input_can_skip_borrower_payment_source_hypothesis_7 ctx hs
  have hlen : ctx.scriptContextTxInfo.txInfoOutputs.length ≤ 2 := by
    cases ho : ctx.scriptContextTxInfo.txInfoOutputs with
    | nil => simp
    | cons a rest =>
      cases rest with
      | nil => simp
      | cons b tail => cases tail <;> simp_all
  have hscript := countTwoScripts cabolScriptHash_lending_script _ hlen
    (cabolIntegerEquals_eq _ _ hc)
  obtain ⟨o, ho, hm⟩ : ∃ o ∈ ctx.scriptContextTxInfo.txInfoOutputs,
      cabolOutputAddressMatches (cabolData_first_borrower_address_of_lending_redeemer ctx) o = true := by
    cases he : ctx.scriptContextTxInfo.txInfoOutputs with
    | nil => simp [he] at hp
    | cons a rest =>
      simp only [he] at hp
      rcases hp with ha | ⟨_, hr⟩
      · have ha' := ha.symm
        simp only [Bool.and_eq_true] at ha'
        exact ⟨a, by simp, ha'.1⟩
      · cases hrst : rest with
        | nil => simp [hrst] at hr
        | cons b tail =>
          simp only [hrst] at hr
          have hr' := hr.symm
          simp only [Bool.and_eq_true] at hr'
          exact ⟨b, by simp, hr'.1⟩
  have heq := address_matches _ o hm
  have hcred := hscript o ho
  rcases o with ⟨⟨cred, stake⟩, value, datum, refscript⟩
  cases cred <;> simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at hcred
  simp [cabolInteger_function_data_constr_tag_function_data_constr_field_data_first_borrower_address_of_lending_redeemer__0__,
    cabolData_function_data_constr_field_data_first_borrower_address_of_lending_redeemer__0_,
    heq, cabolDataConstrFieldData, cabolDataConstrTag, IsData.toData,
    mkDataConstr, cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at ht
#print axioms lendingHypothesesEmpty
