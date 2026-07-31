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
# Bank-08 refinement lift (Isolation A product residual)

Formal methods only. Universal lift re-exports product Theorems residual Valid
(hyps → Isolation A residual CEK). Pin hyp unused (sound weakening). Product
SMT trust remains in generated `self_collision_can_escape_account_token` (blasterProven allowed on product
finals). No bare `blaster` / `sorry` in this module.
-/

def bank08_deep_residual (_ctx : ScriptContext) : Prop := True

theorem bank08_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_self_collision_can_escape_account_token_hypotheses ctx)
    (_hPin : bank08_deep_residual ctx) :
    isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop ctx) := by
  have hOb := self_collision_can_escape_account_token ctx
  unfold cabolBlasterDiagnostic_self_collision_can_escape_account_token_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_self_collision_can_escape_account_token_goal] using hG
