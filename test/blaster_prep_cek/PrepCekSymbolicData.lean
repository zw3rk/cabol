import CabolBlaster.PrepCekDifferential

namespace CabolBlaster.PrepCekSymbolicData

open PlutusCore.Data (Data)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term

inductive SymbolicFields where
  | empty
  | singletonA (field : Data)
  | singletonB (field : Data)
  | multipleTwo (first second : Data)
  | multipleThree (first second third : Data)

def symbolicConstrInput (payload : SymbolicFields) : List Term :=
  [.Const (.Data
     (match payload with
     | .empty => .Constr 0 []
     | .singletonA field => .Constr 1 [field]
     | .singletonB field => .Constr 2 [field]
     | .multipleTwo first second => .Constr 3 [first, second]
     | .multipleThree first second third => .Constr 4 [first, second, third]))]

def symbolicMixedInput (payload : Option Data) : List Term :=
  [.Const (.Data
    (match payload with
     | none => .I 0
     | some field => .Constr 9 [field]))]

open Lean Elab Command

private def hasHead (name : Name) (e : Expr) : Bool :=
  e.getAppFn.constName? == some name

private partial def countLetBinder (wanted : Name) : Expr → Nat
  | .forallE _ domain body _ | .lam _ domain body _ =>
      countLetBinder wanted domain + countLetBinder wanted body
  | .letE name type value body _ =>
      (if name == wanted then 1 else 0) +
        countLetBinder wanted type + countLetBinder wanted value +
        countLetBinder wanted body
  | .app fn arg => countLetBinder wanted fn + countLetBinder wanted arg
  | .mdata _ body | .proj _ _ body => countLetBinder wanted body
  | _ => 0

private def appliedProp (env : Environment) (name : Name) : CommandElabM Expr := do
  let some info := env.find? name
    | throwError "unknown declaration {name}"
  let some value := info.value?
    | throwError "declaration has no value"
  let args := value.getAppArgs
  if args.size != 3 then
    throwError "expected applied structure constructor, got {args.size} arguments"
  return args[1]!

elab "#assert_no_symbolic_data_residual" n:ident : command => do
  let prop ← appliedProp (← getEnv) n.getId
  for (name, label) in
      #[(``PlutusCore.UPLC.PreProcess.cabolDataCaseState, "data case"),
        (``PlutusCore.Integer.equalsInteger, "tag comparison"),
        (``PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual,
          "data-list residual")] do
    match prop.find? (hasHead name) with
    | some _ => throwError "prepared prop retains symbolic {label}"
    | none => pure ()

elab "#assert_shared_shape_continuations" n:ident : command => do
  let prop ← appliedProp (← getEnv) n.getId
  for name in [`continueNil, `continueSingleton, `continueDoubleton,
      `continueMultiple] do
    let count := countLetBinder name prop
    if count != 1 then
      throwError "expected one shared {name} binding, got {count}"

elab "#assert_symbolic_data_fallback" n:ident : command => do
  let prop ← appliedProp (← getEnv) n.getId
  match prop.find? (hasHead ``PlutusCore.UPLC.PreProcess.cabolDataCaseState) with
  | some _ => pure ()
  | none => throwError "mixed symbolic Data alternatives bypassed the fallback"

#import_uplc programSymbolicUnConstrTail PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-match-fields-head.uplc"
#prep_uplc appliedSymbolicUnConstrTail programSymbolicUnConstrTail symbolicConstrInput 128
#assert_no_symbolic_data_residual appliedSymbolicUnConstrTail
#assert_shared_shape_continuations appliedSymbolicUnConstrTail

theorem cell_symbolic_unconstr_tail_exec_eq_oracle (payload : SymbolicFields) :
    appliedSymbolicUnConstrTail.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrTail
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

theorem cell_symbolic_unconstr_tail_prop_eq_oracle (payload : SymbolicFields) :
    appliedSymbolicUnConstrTail.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrTail
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

#import_uplc programSymbolicUnConstrPair PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-match-pair.uplc"
#prep_uplc appliedSymbolicUnConstrPair programSymbolicUnConstrPair symbolicConstrInput 128
#assert_no_symbolic_data_residual appliedSymbolicUnConstrPair
#assert_shared_shape_continuations appliedSymbolicUnConstrPair

theorem cell_symbolic_unconstr_pair_exec_eq_oracle (payload : SymbolicFields) :
    appliedSymbolicUnConstrPair.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrPair
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

theorem cell_symbolic_unconstr_pair_prop_eq_oracle (payload : SymbolicFields) :
    appliedSymbolicUnConstrPair.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrPair
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

#import_uplc programSymbolicUnConstrNullAfterTwo PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-match-fields-null-after-two.uplc"
#prep_uplc appliedSymbolicUnConstrNullAfterTwo programSymbolicUnConstrNullAfterTwo
  symbolicConstrInput 128
#assert_no_symbolic_data_residual appliedSymbolicUnConstrNullAfterTwo
#assert_shared_shape_continuations appliedSymbolicUnConstrNullAfterTwo

theorem cell_symbolic_unconstr_null_after_two_exec_eq_oracle
    (payload : SymbolicFields) :
    appliedSymbolicUnConstrNullAfterTwo.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrNullAfterTwo
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

theorem cell_symbolic_unconstr_null_after_two_prop_eq_oracle
    (payload : SymbolicFields) :
    appliedSymbolicUnConstrNullAfterTwo.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrNullAfterTwo
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

#import_uplc programSymbolicUnConstrFallback PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-fallback-head.uplc"
#prep_uplc appliedSymbolicUnConstrFallback programSymbolicUnConstrFallback symbolicMixedInput 128
#assert_symbolic_data_fallback appliedSymbolicUnConstrFallback

theorem cell_symbolic_unconstr_fallback_exec_eq_oracle (payload : Option Data) :
    appliedSymbolicUnConstrFallback.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrFallback
        (symbolicMixedInput payload) 128 := by
  cases payload <;> rfl

theorem cell_symbolic_unconstr_fallback_prop_eq_oracle (payload : Option Data) :
    appliedSymbolicUnConstrFallback.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrFallback
        (symbolicMixedInput payload) 128 := by
  cases payload with
  | none => rfl
  | some value =>
      cases value <;>
        unfold appliedSymbolicUnConstrFallback.prop <;>
        unfold PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual <;>
        unfold PlutusCore.UPLC.PreProcess.cabolContinueValue <;>
        rfl

#prep_uplc appliedSymbolicBoundary programSymbolicUnConstrTail symbolicConstrInput 31

theorem cell_symbolic_boundary_exec_eq_oracle :
    appliedSymbolicBoundary.exec (.multipleTwo (.I 1) (.I 2)) =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrTail
        (symbolicConstrInput (.multipleTwo (.I 1) (.I 2))) 31 := by
  rfl

theorem cell_symbolic_boundary_prop_eq_oracle :
    appliedSymbolicBoundary.prop (.multipleTwo (.I 1) (.I 2)) =
      PrepCekDifferential.directRunSteps programSymbolicUnConstrTail
        (symbolicConstrInput (.multipleTwo (.I 1) (.I 2))) 31 := by
  rfl

theorem cell_symbolic_boundary_is_exact :
    reprStr (PrepCekDifferential.directRunSteps programSymbolicUnConstrTail
      (symbolicConstrInput (.multipleTwo (.I 1) (.I 2))) 30) !=
    reprStr (PrepCekDifferential.directRunSteps programSymbolicUnConstrTail
      (symbolicConstrInput (.multipleTwo (.I 1) (.I 2))) 31) := by
  native_decide

end CabolBlaster.PrepCekSymbolicData
