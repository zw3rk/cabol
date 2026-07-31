import Blaster
import PlutusCore.Integer
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.Theorems
import CabolBlaster.Spec

set_option maxHeartbeats 4000000

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC.Utils

/-!
# Bank-09 refinement contract (formal methods / proof engineering)

1. hyps → model: 0 ≤ balAfter from Obligations
2. model ↔ pinned residual: identity on Isolation A product path
3. pinned → original: bank09_pinned_to_original re-exports product Theorems

Product residual is Isolation A counts residual. Product SMT trust in
generated twin_bank_can_double_satisfy_withdrawal. O5.1d free-leaves Valid.
-/

def bank09_balBefore (ctx : ScriptContext) : Integer :=
  match cabolRedeemerIntegerPathField [0] ctx with
  | some v => v
  | none => 0

def bank09_deep_model
    (_balBefore balAfter _withdrawn : Integer)
    (_base : ScriptContext) : Prop :=
  0 ≤ balAfter

def bank09_deep_residual
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext) : Prop :=
  bank09_deep_model balBefore balAfter withdrawn base

theorem bank09_hyps_imply_le_after
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx) :
    cabolBoolHolds
      (PlutusCore.Integer.lessThanEqualsInteger (0)
        (cabolInteger_account_balance_after_of_bank_redeemer ctx)) :=
  cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypothesis_10 ctx h

theorem bank09_bool_le_to_prop
    (x : Integer)
    (h : cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger (0) x)) :
    0 ≤ x := by
  dsimp [cabolBoolHolds, PlutusCore.Integer.lessThanEqualsInteger] at h
  cases hx : decide (0 ≤ x) with
  | true => exact of_decide_eq_true hx
  | false =>
    simp [hx] at h

theorem bank09_hyps_to_deep_model
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_source_hypotheses ctx) :
    bank09_deep_model
      (bank09_balBefore ctx)
      (cabolInteger_account_balance_after_of_bank_redeemer ctx)
      (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)
      ctx := by
  have hB := bank09_hyps_imply_le_after ctx h
  have hLe := bank09_bool_le_to_prop _ hB
  simpa [bank09_deep_model] using hLe

theorem bank09_full_hyps_to_deep_model
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx) :
    bank09_deep_model
      (bank09_balBefore ctx)
      (cabolInteger_account_balance_after_of_bank_redeemer ctx)
      (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)
      ctx := by
  have hSrc :=
    cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses_source_hypotheses
      ctx h
  exact bank09_hyps_to_deep_model ctx hSrc

theorem bank09_model_to_pinned_residual
    (balBefore balAfter withdrawn : Integer)
    (base : ScriptContext)
    (h : bank09_deep_model balBefore balAfter withdrawn base) :
    bank09_deep_residual balBefore balAfter withdrawn base := by
  simpa [bank09_deep_residual] using h

theorem bank09_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx)
    (_hPin : bank09_deep_residual
        (bank09_balBefore ctx)
        (cabolInteger_account_balance_after_of_bank_redeemer ctx)
        (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx)
        ctx) :
    isSuccessful
      (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by
  have hOb := twin_bank_can_double_satisfy_withdrawal ctx
  unfold cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_goal] using hG
