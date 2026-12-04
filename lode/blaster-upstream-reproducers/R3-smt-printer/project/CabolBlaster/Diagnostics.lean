import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

open CardanoLedgerApi.V3
open PlutusCore.UPLC.Utils

-- This module intentionally declares no theorems. Build it with
-- `lake build CabolBlaster.Diagnostics`, then import it from a scratch
-- Lean file and evaluate `reprStr (cabolBlasterDiagnosticExecState ctx)`
-- for a concrete context when theorem proof search reports a
-- counterexample or appears fuel-bound.
--
-- `#prep_uplc` fuel bounds the generated CEK evaluator. If this module
-- returns `State.Error` for a context accepted by `pluc`, increase
-- `cabol compile --blaster-prep-fuel`. Compare the executable `.exec`
-- helpers below with `cabolBlasterDiagnosticPropSuccessful`, which uses
-- the same symbolic `.prop` evaluator that generated theorems target.

abbrev cabolBlasterDiagnosticPrepFuel : Nat := cabolBlasterPrepFuel

def cabolBlasterDiagnosticExecState (ctx : ScriptContext) :=
  applied_blaster_input_address_lovelace_predicate_accepts_theorem_test.exec ctx

def cabolBlasterDiagnosticExecSuccessful (ctx : ScriptContext) : Prop :=
  isSuccessful (applied_blaster_input_address_lovelace_predicate_accepts_theorem_test.exec ctx)

def cabolBlasterDiagnosticPropSuccessful (ctx : ScriptContext) : Prop :=
  isSuccessful (applied_blaster_input_address_lovelace_predicate_accepts_theorem_test.prop ctx)
