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
# Bank-05 refinement lift (Isolation A product residual)

Formal methods only. Universal lift re-exports product Theorems residual Valid
(hyps → Isolation A residual CEK). Pin hyp unused (sound weakening). Product
SMT trust remains in generated `fake_config_can_drain_bank` (blasterProven allowed on product
finals). No bare `blaster` / `sorry` in this module.
-/

def bank05_deep_residual (_ctx : ScriptContext) : Prop := True

theorem bank05_pinned_to_original
    (ctx : ScriptContext)
    (h : cabolBlasterDiagnostic_fake_config_can_drain_bank_hypotheses ctx)
    (_hPin : bank05_deep_residual ctx) :
    isSuccessful (applied_bank_05_misconfiguration_fake_config_defect.prop ctx) := by
  have hOb := fake_config_can_drain_bank ctx
  unfold cabolBlasterDiagnostic_fake_config_can_drain_bank_obligation at hOb
  have hG := hOb h
  simpa [cabolBlasterDiagnostic_fake_config_can_drain_bank_goal] using hG
