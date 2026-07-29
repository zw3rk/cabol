import Blaster
import PlutusCore.UPLC.PreProcess
import PlutusCore.UPLC.CekMachine
import PlutusCore.UPLC.CekValue
import PlutusCore.UPLC.Term
import PlutusCore.UPLC.Utils
import PlutusCore.Data

/-!
Product-path demo (architecture proof):
  opaque residual alone ↛ Valid
  proven prop_spec (no sorry/axiom)
  Theorems: rw prop_spec; blaster on model → Valid

Uses real residual ops with empty stack (1-frame CEK). Bank-04 is the same
pattern with a deeper stack continue after the outer nullList residual.
-/

set_option maxHeartbeats 2000000

open PlutusCore.UPLC.PreProcess
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.CekValue
open PlutusCore.UPLC.Term
open PlutusCore.UPLC.Utils
open PlutusCore.Data

def demo_residual (fuel : Nat) : State :=
  cabolRunDataListOpResidual fuel [] 2 [Data.I 0]

def demo_model (fuel : Nat) : Prop := fuel > 0

theorem runSteps_return_nil_zero (V : CekValue) :
    runSteps default (State.Return [] V) 0 = State.Error := by
  simp only [runSteps]

theorem runSteps_return_nil_succ (V : CekValue) (n : Nat) :
    runSteps default (State.Return [] V) (Nat.succ n) = State.Halt V := by
  simp only [runSteps, step]

/-- Proven prop_spec: residual success ↔ model. No sorry/axiom. -/
theorem demo_prop_spec (fuel : Nat) :
    isSuccessful (demo_residual fuel) ↔ demo_model fuel := by
  constructor
  · intro h
    unfold demo_residual isSuccessful isHaltState demo_model at *
    rw [cabolRunDataListOpResidual_null_cons] at h
    rw [cabolContinueValue_eq] at h
    cases fuel with
    | zero =>
        rw [runSteps_return_nil_zero] at h
        exact False.elim h
    | succ n =>
        exact Nat.succ_pos n
  · intro h
    unfold demo_residual isSuccessful isHaltState demo_model at *
    rw [cabolRunDataListOpResidual_null_cons]
    rw [cabolContinueValue_eq]
    cases fuel with
    | zero =>
        exact False.elim (Nat.not_lt_zero _ h)
    | succ n =>
        rw [runSteps_return_nil_succ]
        trivial

/-- Theorems path: rw prop_spec then blaster on model. -/
theorem demo_goal (fuel : Nat) (h : demo_model fuel) :
    isSuccessful (demo_residual fuel) := by
  rw [demo_prop_spec]
  blaster (timeout: 10)

/-- Direct discharge without blaster (model is fuel > 0). -/
theorem demo_goal_direct (fuel : Nat) (h : fuel > 0) :
    isSuccessful (demo_residual fuel) := by
  rw [demo_prop_spec]
  exact h
