import PlutusCore.UPLC

namespace CabolBlaster.PrepCekDifferential

open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term

set_option maxHeartbeats 4000000

/-- Independent expansion of the pinned upstream CEK entry point. -/
def directRunSteps (p : PlutusScript) (params : List Term) (fuel : Nat) : State :=
  match p.script with
  | .Program _ body =>
      runSteps default (initialState (applyParams body params)) fuel

theorem directRunSteps_eq_cekExecuteProgram
    (p : PlutusScript) (params : List Term) (fuel : Nat) :
    directRunSteps p params fuel = cekExecuteProgram p.script params fuel := by
  rfl

#import_uplc prepCekSubtract PlutusV3 textual "artifacts/prep_cek/subtract.uplc"

def prepCekNoInputs (_ : Unit) : List Term := []

#prep_uplc appliedPrepCekSubtract prepCekSubtract prepCekNoInputs 32

theorem appliedPrepCekSubtract_exec_eq_oracle :
    appliedPrepCekSubtract.exec () = directRunSteps prepCekSubtract [] 32 := by
  rfl

theorem appliedPrepCekSubtract_prop_eq_oracle :
    appliedPrepCekSubtract.prop () = directRunSteps prepCekSubtract [] 32 := by
  rfl

end CabolBlaster.PrepCekDifferential
