-- Diagnostic only: an empty antecedent must never count as product closure.
open CardanoLedgerApi.V3.Contexts
open CardanoLedgerApi.V1.Contexts (validTxOutValue)
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
set_option maxHeartbeats 80000000

-- This is the exact singleton policy/token lookup in the generated premise.
-- A canonical TxOut always puts ADA here, before every native policy.
private def firstQty (v : Value) : Integer :=
  match v with
  | [] => 0
  | (Data.B policy, Data.Map tokens) :: _ =>
      if ("YYYYYYYYYYYYYYYYYYYYYYYYYYYY" : PlutusCore.ByteString.ByteString) == policy then
        match tokens with
        | [] => 0
        | (Data.B name, Data.I n) :: _ => if ("A" : PlutusCore.ByteString.ByteString) == name then n else 0
        | _ :: _ => 0
      else 0
  | _ :: _ => 0

private theorem headCannotBeNative (v : Value) (h : validTxOutValue v = true) :
    firstQty v = 0 := by
  unfold validTxOutValue at h
  split at h
  · rfl
  · contradiction

theorem twinHypothesesEmpty (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) : False := by
  have hv := cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_valid_context_hypothesis_19 ctx h.1
  have hs := cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_7 ctx h.2
  change cabolIntegerEquals (match ctx.scriptContextTxInfo.txInfoOutputs with
    | [] => 0
    | o :: os => (if cabolHasScriptAddress cabolScriptHash_account_script o then firstQty o.txOutValue else 0) +
      match os with
      | [] => 0
      | o :: os => (if cabolHasScriptAddress cabolScriptHash_account_script o then firstQty o.txOutValue else 0) +
        match os with
        | [] => 0
        | o :: _ => (if cabolHasScriptAddress cabolScriptHash_account_script o then firstQty o.txOutValue else 0) + 0) 1 at hs
  unfold cabolValidOutputs cabolBoolHolds at hv
  have hv : validOutputs ctx.scriptContextTxInfo.txInfoOutputs = true := by
    cases hb : validOutputs ctx.scriptContextTxInfo.txInfoOutputs <;> simp_all
  generalize ctx.scriptContextTxInfo.txInfoOutputs = os at hv hs
  rcases os with _ | ⟨a, _ | ⟨b, _ | ⟨c, rest⟩⟩⟩
  · simp [cabolIntegerEquals, cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at hs
  · change (validTxOutValue a.txOutValue && true) = true at hv
    simp only [Bool.and_eq_true] at hv
    have ha := headCannotBeNative _ hv.1
    simp [ha, cabolIntegerEquals, cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at hs
  · change (validTxOutValue a.txOutValue && (validTxOutValue b.txOutValue && true)) = true at hv
    simp only [Bool.and_eq_true] at hv
    have ha := headCannotBeNative _ hv.1
    have hb := headCannotBeNative _ hv.2.1
    simp [ha, hb, cabolIntegerEquals, cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at hs
  · change (validTxOutValue a.txOutValue && (validTxOutValue b.txOutValue && (validTxOutValue c.txOutValue && validOutputs rest))) = true at hv
    simp only [Bool.and_eq_true] at hv
    have ha := headCannotBeNative _ hv.1
    have hb := headCannotBeNative _ hv.2.1
    have hc := headCannotBeNative _ hv.2.2.1
    simp [ha, hb, hc, cabolIntegerEquals, cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at hs
#print axioms twinHypothesesEmpty
