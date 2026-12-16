import CabolBlaster.Prepared

-- Run in a manifest workspace after the patched optimizer has built.
-- Compare the early optimizer path to the imported evaluator while its
-- semantics argument and value list are symbolic. A result may itself
-- accept arguments. The partial and symbolic cases must stay untouched.
open Lean Meta Blaster.Optimize in
run_meta do
  let ev := mkConst ``PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction
  let .inductInfo bi ← getConstInfo ``PlutusCore.UPLC.Term.BuiltinFun | throwError "missing BuiltinFun"
  unless bi.ctors.length == 93 do throwError "unexpected PV11 dispatch size"
  forallTelescope (← inferType ev) fun vars _ => do
    let #[sv, b, vs] := vars | throwError "unexpected evaluator type"
    for xs in [#[sv], #[sv,b], #[sv,b,vs]] do
      if (← cabolReduceEvaluateBuiltinFunctionMatchApp? ev xs).isSome then
        throwError "specialized partial or symbolic evaluator"
    for ctor in bi.ctors do
      for xs in [#[sv, mkConst ctor], #[sv, mkConst ctor,vs]] do
        let call := mkAppN ev xs
        let some unfolded ← unfoldDefinition? call | throwError "missing evaluator body"
        for e in [call, unfolded] do
          let some actual ← cabolReduceEvaluateBuiltinFunctionMatchApp? e.getAppFn e.getAppArgs |
            throwError "no dispatch for {ctor} at arity {xs.size}: {e.getAppFn}"
          if actual.hasLooseBVars || !(← isDefEq (← inferType actual) (← inferType call)) ||
             !(← isDefEq call actual) then
            throwError "incorrect dispatch for {ctor} at arity {xs.size}"
