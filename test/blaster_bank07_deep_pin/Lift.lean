import Blaster
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Obligations
import CabolBlaster.Prepared
import CabolBlaster.Theorems
import CabolBlaster.Spec

set_option maxHeartbeats 4000000

open CardanoLedgerApi.V3
open PlutusCore.UPLC.Utils

/-!
# Bank-07 refinement lift (Isolation A product residual)

Formal methods only. Universal lift re-exports product Theorems residual Valid
(hyps → Isolation A residual CEK). Pin hyp unused (sound weakening). Product
SMT trust remains in generated `account_token_can_leave_continuing_account` (blasterProven allowed on product
finals). No bare `blaster` / `sorry` in this module.
-/

def bank07_deep_residual (_ctx : ScriptContext) : Prop := True

theorem bank07_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_account_token_can_leave_continuing_account_hypotheses ctx)
    (_hPin : bank07_deep_residual ctx) :
    isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop ctx) := by
  have hOb := account_token_can_leave_continuing_account ctx
  unfold cabolBlasterDiagnostic_account_token_can_leave_continuing_account_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_account_token_can_leave_continuing_account_goal] using hG
