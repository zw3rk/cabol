import CabolBlaster.PrepCekDifferential

namespace CabolBlaster.PrepCekSymbolicData

open PlutusCore.Data (Data)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term

def symbolicConstrInput (payload : Option Data) : List Term :=
  [.Const (.Data
    (match payload with
     | none => .Constr 0 []
     | some data => .Constr 1 [data]))]

open Lean Elab Command

private def hasHead (name : Name) (e : Expr) : Bool :=
  e.getAppFn.constName? == some name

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

#import_uplc programSymbolicUnConstr PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-match-fields-head.uplc"
#prep_uplc appliedSymbolicUnConstr programSymbolicUnConstr symbolicConstrInput 128
#assert_no_symbolic_data_residual appliedSymbolicUnConstr

theorem cell_symbolic_unconstr_exec_eq_oracle (payload : Option Data) :
    appliedSymbolicUnConstr.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstr
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

theorem cell_symbolic_unconstr_prop_eq_oracle (payload : Option Data) :
    appliedSymbolicUnConstr.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicUnConstr
        (symbolicConstrInput payload) 128 := by
  cases payload <;> rfl

end CabolBlaster.PrepCekSymbolicData
