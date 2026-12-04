import Blaster
import PlutusCore.UPLC.PreProcess
import PlutusCore.UPLC.CekMachine
import PlutusCore.UPLC.Utils
import PlutusCore.Data

set_option maxHeartbeats 2000000

open PlutusCore.UPLC.PreProcess
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.Utils
open PlutusCore.Data

def demo_residual (fuel : Nat) : State :=
  cabolRunDataListOpResidual fuel [] 2 [Data.I 0]

opaque demo_residual_opaque (fuel : Nat) : State := demo_residual fuel

/-- Opaque residual alone must not go Valid. -/
theorem demo_opaque_not_valid (fuel : Nat) :
    isSuccessful (demo_residual_opaque fuel) := by
  blaster (verbose: 1) (timeout: 10) (solve-result: 2)
