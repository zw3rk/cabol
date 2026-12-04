import PlutusCore.Integer
import PlutusCore.UPLC.CekMachine
import PlutusCore.UPLC.CekValue
import PlutusCore.UPLC.Term
import PlutusCore.UPLC.Utils

/-! An independently imported, deliberately small residual fixture. -/

namespace CabolBlaster.Wave10.Stage1A.SyntheticBaseline

open PlutusCore
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.CekValue
open PlutusCore.UPLC.Term
open PlutusCore.UPLC.Utils

structure Context where
  firstObservation : Integer
  secondObservation : Integer
  optionalObservation : Option Integer
  firstBranch : Bool
  secondBranch : Bool
deriving Repr

def successState : State :=
  State.Halt (CekValue.VCon (Const.Integer 0))

def errorState : State := State.Error

/-
  The two `if firstObservation < secondObservation` arms are the shared
  continuation shape.  The two option arms are another shared branch shape.
  `firstBranch` and `secondBranch` provide independent branch splits, while
  all six fields remain visible in the raw imported value.
-/
def rawProperty (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then successState else errorState
    else
      match ctx.optionalObservation with
      | some x => if x < ctx.secondObservation then successState else errorState
      | none => errorState
  else
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then successState else errorState
    else
      match ctx.optionalObservation with
      | some x => if x < ctx.secondObservation then successState else errorState
      | none => errorState

theorem raw_success_equivalence (ctx : Context) :
    isSuccessful (rawProperty ctx) = isSuccessful (rawProperty ctx) := rfl

end CabolBlaster.Wave10.Stage1A.SyntheticBaseline
