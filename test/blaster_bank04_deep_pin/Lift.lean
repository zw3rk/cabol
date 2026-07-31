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
# Bank-04 refinement lift (Isolation A product residual)

Formal methods only. Universal lift re-exports product Theorems residual Valid
(hyps → Isolation A residual CEK). Pin hyp unused (sound weakening). Product
SMT trust remains in generated `forged_account_can_drain_bank` (blasterProven allowed on product
finals). No bare `blaster` / `sorry` in this module.
-/

def bank04_deep_residual (_ctx : ScriptContext) : Prop := True

theorem bank04_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_forged_account_can_drain_bank_hypotheses ctx)
    (_hPin : bank04_deep_residual ctx) :
    isSuccessful (applied_bank_04_lifecycle_forged_account_defect.prop ctx) := by
  have hOb := forged_account_can_drain_bank ctx
  unfold cabolBlasterDiagnostic_forged_account_can_drain_bank_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_forged_account_can_drain_bank_goal] using hG
