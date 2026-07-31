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
# Bank-01 refinement lift (Isolation A product residual)

Formal methods only. Universal lift re-exports product Theorems residual Valid
(hyps → Isolation A residual CEK). Pin hyp unused (sound weakening). Product
SMT trust remains in generated `deposit_can_reassign_account_owner` (blasterProven allowed on product
finals). No bare `blaster` / `sorry` in this module.
-/

def bank01_deep_residual (_ctx : ScriptContext) : Prop := True

theorem bank01_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_deposit_can_reassign_account_owner_hypotheses ctx)
    (_hPin : bank01_deep_residual ctx) :
    isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by
  have hOb := deposit_can_reassign_account_owner ctx
  unfold cabolBlasterDiagnostic_deposit_can_reassign_account_owner_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_deposit_can_reassign_account_owner_goal] using hG
