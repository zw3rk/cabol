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
  proven prop_spec Iff (no sorry / no product axiom for the Iff)
  Theorems: rw prop_spec; exact h on model (no blaster/blasterProven on tautology)

Uses real residual ops with empty stack (1-frame CEK). Bank residual deep-pins
follow the same closer discipline.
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

/-- Proven prop_spec: residual success ↔ model. No sorry; Iff is constructive. -/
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

/-- Theorems path: rw prop_spec then exact on model (no blasterProven). -/
theorem demo_goal (fuel : Nat) (h : demo_model fuel) :
    isSuccessful (demo_residual fuel) := by
  rw [demo_prop_spec]
  exact h

/-- Same discharge with model expanded (fuel > 0). -/
theorem demo_goal_direct (fuel : Nat) (h : fuel > 0) :
    isSuccessful (demo_residual fuel) := by
  rw [demo_prop_spec]
  exact h
