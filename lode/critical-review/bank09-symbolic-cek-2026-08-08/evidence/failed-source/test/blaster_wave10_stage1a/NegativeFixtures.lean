import CabolBlaster.Wave10.Stage1A.SyntheticBaseline

namespace CabolBlaster.Wave10.Stage1A.SyntheticBaseline

open PlutusCore
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.CekValue
open PlutusCore.UPLC.Term

def reverseBranch (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then successState else errorState
    else errorState
  else
    if ctx.secondBranch then
      match ctx.optionalObservation with
      | some x => if x < ctx.secondObservation then successState else errorState
      | none => errorState
    else
      if ctx.firstObservation < ctx.secondObservation then successState else errorState

def swappedSelectors (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.secondObservation < ctx.firstObservation then successState else errorState
    else errorState
  else
    if ctx.secondBranch then
      if ctx.secondObservation < ctx.firstObservation then successState else errorState
    else errorState

def someToNone (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then successState else errorState
    else errorState
  else
    if ctx.secondBranch then errorState
    else errorState

def deletedDependency (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then successState else errorState
    else errorState
  else
    if ctx.secondBranch then successState
    else errorState

def mutatedReachableNode (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then errorState else successState
    else errorState
  else
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then errorState else successState
    else errorState

def swappedTerminals (ctx : Context) : State :=
  if ctx.firstBranch then
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then errorState else successState
    else successState
  else
    if ctx.secondBranch then
      if ctx.firstObservation < ctx.secondObservation then errorState else successState
    else successState

end CabolBlaster.Wave10.Stage1A.SyntheticBaseline
