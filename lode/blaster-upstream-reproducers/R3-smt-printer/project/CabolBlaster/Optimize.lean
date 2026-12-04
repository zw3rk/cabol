import Lean
import Blaster
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.UPLC.Utils

-- Build this module when `CabolBlaster.Theorems` fails and the optimized
-- Blaster proof shape is needed without requiring solver success.

-- Optimized Blaster shape for CABOL theorem `OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS`.
-- This command intentionally stops after Blaster's Lean optimization pass. It
-- is for inspecting the symbolic theorem shape when the full solver-backed
-- theorem does not close.
#blaster (only-optimize: 1)
  [ forall (ctx : ScriptContext),
      cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_address_lovelace_predicate_accepts_theorem_test.prop ctx)) ctx ]

