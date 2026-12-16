import CabolBlaster.PrepCekDifferential

namespace CabolBlaster.PrepCekSymbolicData

open PlutusCore.Data (Data)
open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.PlutusScript
open PlutusCore.UPLC.Term

-- List.drop can leave OfNat.ofNat patterns in the residual matcher.
-- A user-defined or mismatched instance must not become a numeral.
open Lean Blaster.Optimize in
run_meta do
  let numeral := fun n inst => mkApp3 (mkConst ``OfNat.ofNat [.zero]) (mkConst ``Nat) n inst
  for i in [0,1,10] do
    let raw := mkRawNatLit i
    let inst := mkApp (mkConst ``instOfNatNat) raw
    let e := numeral raw inst
    unless cabolNatPattern e == raw && isCstLiteral e do
      throwError "standard Nat pattern did not normalize"
    for other in [numeral raw (mkBVar 0), numeral raw (mkApp (mkConst ``instOfNatNat) (mkRawNatLit (i+1)))] do
      unless cabolNatPattern other == other && !isCstLiteral other do
        throwError "nonstandard Nat pattern changed"

-- A nullary builtin alternative may return a function (e.g. UnValueData).
-- Reducing its Unit thunk must preserve both the argument and outer binders.
open Lean Blaster.Optimize in
run_meta do
  let nat := mkConst ``Nat
  let unit := mkConst ``Unit
  let idFn := mkLambda `xs .default nat (mkBVar 0)
  let alt := mkLambda `_ .default unit idFn
  let f := betaReduceRhs alt #[]
  unless f == idFn && !f.hasLooseBVars do
    throwError "nullary alternative lost a result lambda: {f}"
  -- A nullary recursor branch is already the result. Even a function
  -- taking Unit as its first argument must not be forced here.
  unless betaReduceRhs alt #[] true == alt &&
      betaReduceRhs (mkConst ``False) #[] true == mkConst ``False &&
      betaReduceRhs idFn #[mkNatLit 7] true == mkNatLit 7 do
    throwError "casesOn changed the arity of a branch"
  let capture := mkLambda `_ .default unit (mkLambda `xs .default nat (mkBVar 2))
  unless betaReduceRhs capture #[] == mkLambda `xs .default nat (mkBVar 1) do
    throwError "nullary alternative captured an outer variable"
  unless betaReduceRhs idFn #[mkNatLit 7] == mkNatLit 7 do
    throwError "non-nullary alternative failed to substitute its argument"

inductive SymbolicFields where
  | empty
  | singletonA (field : Data)
  | singletonB (field : Data)
  | multipleTwo (first second : Data)
  | multipleThree (first second third : Data)
  | multiple (first second third : Data) (rest : List Data)

def symbolicConstrInput (payload : SymbolicFields) : List Term :=
  [.Const (.Data
     (match payload with
     | .empty => .Constr 0 []
     | .singletonA field => .Constr 1 [field]
     | .singletonB field => .Constr 2 [field]
     | .multipleTwo first second => .Constr 3 [first, second]
     | .multipleThree first second third => .Constr 4 [first, second, third]
     | .multiple first second third rest =>
         .Constr 5 (first :: second :: third :: rest)))]

def symbolicMixedInput (payload : Option Data) : List Term :=
  [.Const (.Data
    (match payload with
     | none => .I 0
     | some field => .Constr 9 [field]))]

def symbolicUnknownFieldsInput (payload : Option (List Data)) : List Term :=
  [.Const (.Data
    (match payload with
    | none => .Constr 8 []
    | some fields => .Constr 9 fields))]

inductive NestedDatum where
  | empty
  | singleton (field : Data)
  | wrongTag (field : Data)

inductive GuardedOuter where
  | rejectSingleton
  | spending (datum : NestedDatum)
  | rejectDoubleton (field : Data)

def symbolicGuardedNestedInput (payload : GuardedOuter) : List Term :=
  [.Const (.Data
    (match payload with
    | .rejectSingleton => .Constr 0 [.I 17]
    | .spending datum =>
        .Constr 1 [.I 23,
          match datum with
          | .empty => .Constr 0 []
          | .singleton field => .Constr 0 [field]
          | .wrongTag field => .Constr 2 [field]]
    | .rejectDoubleton field => .Constr 3 [.I 29, field]))]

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

private partial def countBoundUses (target : Nat) : Expr → Nat
  | .bvar index => if index == target then 1 else 0
  | .forallE _ domain body _ | .lam _ domain body _ =>
      countBoundUses target domain + countBoundUses (target + 1) body
  | .letE _ type value body _ =>
      countBoundUses target type + countBoundUses target value +
        countBoundUses (target + 1) body
  | .app fn arg => countBoundUses target fn + countBoundUses target arg
  | .mdata _ body | .proj _ _ body => countBoundUses target body
  | _ => 0

private partial def letBinderUseCounts (wanted : Name) : Expr → List Nat
  | .forallE _ domain body _ | .lam _ domain body _ =>
      letBinderUseCounts wanted domain ++ letBinderUseCounts wanted body
  | .letE name type value body _ =>
      let here := if name == wanted then [countBoundUses 0 body] else []
      here ++ letBinderUseCounts wanted type ++
        letBinderUseCounts wanted value ++ letBinderUseCounts wanted body
  | .app fn arg => letBinderUseCounts wanted fn ++ letBinderUseCounts wanted arg
  | .mdata _ body | .proj _ _ body => letBinderUseCounts wanted body
  | _ => []

private partial def letBinderRawCopies (wanted : Name) : Expr → List Bool
  | .forallE _ domain body _ | .lam _ domain body _ =>
      letBinderRawCopies wanted domain ++ letBinderRawCopies wanted body
  | .letE name type value body _ =>
      let here :=
        if name == wanted then
          [(body.find? fun candidate => candidate == value).isSome]
        else []
      here ++ letBinderRawCopies wanted type ++
        letBinderRawCopies wanted value ++ letBinderRawCopies wanted body
  | .app fn arg => letBinderRawCopies wanted fn ++ letBinderRawCopies wanted arg
  | .mdata _ body | .proj _ _ body => letBinderRawCopies wanted body
  | _ => []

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
    | some residual =>
        throwError "prepared prop retains symbolic {label}: {residual}"
    | none => pure ()

elab "#assert_shared_shape_continuations" n:ident : command => do
  let prop ← appliedProp (← getEnv) n.getId
  for (name, expectedUses) in
      #[(`continueNil, 1), (`continueSingleton, 2),
        (`continueDoubleton, 1), (`continueMultiple, 2)] do
    let count := countLetBinder name prop
    if count != 1 then
      throwError "expected one shared {name} binding, got {count}"
    let uses := letBinderUseCounts name prop
    if uses != [expectedUses] then
      throwError "expected {expectedUses} shared {name} uses, got {uses}"
    let rawCopies := letBinderRawCopies name prop
    if rawCopies != [false] then
      throwError "shared {name} continuation was also copied inline: {rawCopies}"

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

#import_uplc programSymbolicUnknownFields PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-match-fields-head.uplc"
#prep_uplc appliedSymbolicUnknownFields programSymbolicUnknownFields
  symbolicUnknownFieldsInput 128
#assert_symbolic_data_fallback appliedSymbolicUnknownFields

theorem cell_symbolic_unknown_fields_exec_eq_oracle
    (payload : Option (List Data)) :
    appliedSymbolicUnknownFields.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicUnknownFields
        (symbolicUnknownFieldsInput payload) 128 := by
  cases payload with
  | none => rfl
  | some fields => cases fields <;> rfl

theorem cell_symbolic_unknown_fields_prop_eq_oracle
    (payload : Option (List Data)) :
    appliedSymbolicUnknownFields.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicUnknownFields
        (symbolicUnknownFieldsInput payload) 128 := by
  cases payload with
  | none =>
      unfold appliedSymbolicUnknownFields.prop
      unfold PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual
      unfold PlutusCore.UPLC.PreProcess.cabolContinueValue
      rfl
  | some fields =>
      cases fields <;>
        unfold appliedSymbolicUnknownFields.prop <;>
        unfold PlutusCore.UPLC.PreProcess.cabolRunDataListOpResidual <;>
        unfold PlutusCore.UPLC.PreProcess.cabolContinueValue <;>
        rfl

#import_uplc programSymbolicTaggedNested PlutusV3 textual
  "artifacts/prep_cek_symbolic/unconstr-match-tagged-nested.uplc"
#prep_uplc appliedSymbolicTaggedNested programSymbolicTaggedNested
  symbolicGuardedNestedInput 128
#assert_no_symbolic_data_residual appliedSymbolicTaggedNested

theorem cell_symbolic_tagged_nested_exec_eq_oracle (payload : GuardedOuter) :
    appliedSymbolicTaggedNested.exec payload =
      PrepCekDifferential.directRunSteps programSymbolicTaggedNested
        (symbolicGuardedNestedInput payload) 128 := by
  cases payload with
  | rejectSingleton => rfl
  | spending datum => cases datum <;> rfl
  | rejectDoubleton field => cases field <;> rfl

set_option maxRecDepth 10000 in
theorem cell_symbolic_tagged_nested_prop_eq_oracle (payload : GuardedOuter) :
    appliedSymbolicTaggedNested.prop payload =
      PrepCekDifferential.directRunSteps programSymbolicTaggedNested
        (symbolicGuardedNestedInput payload) 128 := by
  cases payload with
  | rejectSingleton => rfl
  | spending datum => cases datum <;> rfl
  | rejectDoubleton field => cases field <;> rfl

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

-- A symbolic integer selects either a two-branch or a cons-only list
-- eliminator. Checking both the head and tail catches swapped spine frames.
#import_uplc programCaseSpine PlutusV3 textual "artifacts/prep_cek_symbolic/case-spine.uplc"

def dataSpine (i : Int) (xs : List Data) : List PlutusCore.UPLC.Term.Term :=
  [.Const (.Integer i), .Const (.ConstDataList xs)]

def pairSpine (i : Int) (xs : List (Data × Data)) : List PlutusCore.UPLC.Term.Term :=
  [.Const (.Integer i), .Const (.ConstPairDataList xs)]

def constSpine (i : Int) (xs : List Const) : List PlutusCore.UPLC.Term.Term :=
  [.Const (.Integer i), .Const (.ConstList xs)]

#prep_uplc appliedDataSpine programCaseSpine dataSpine 64
#prep_uplc appliedPairSpine programCaseSpine pairSpine 64
#prep_uplc appliedConstSpine programCaseSpine constSpine 64

-- Check the residual too. A full fallback to runSteps can agree on every
-- concrete input but make the symbolic problem intractable.
run_meta do
  for n in [``appliedDataSpine.prop, ``appliedPairSpine.prop, ``appliedConstSpine.prop] do
    let some value := (← getConstInfo n).value? | throwError "missing {n}"
    for k in [``PlutusCore.UPLC.PreProcess.cabolRunStepsDefault,
              ``PlutusCore.UPLC.PreProcess.cabolCaseStep, ``runSteps,
              ``Frame.CaseScrutinee] do
      if value.getUsedConstants.contains k then throwError "{n} retained {k}"

theorem data_spine_eq (xs : List Data) :
    appliedDataSpine.prop 0 xs = PrepCekDifferential.directRunSteps programCaseSpine (dataSpine 0 xs) 64 ∧
    appliedDataSpine.prop 1 xs = PrepCekDifferential.directRunSteps programCaseSpine (dataSpine 1 xs) 64 ∧
    appliedDataSpine.prop (-1) xs = PrepCekDifferential.directRunSteps programCaseSpine (dataSpine (-1) xs) 64 ∧
    appliedDataSpine.prop 2 xs = PrepCekDifferential.directRunSteps programCaseSpine (dataSpine 2 xs) 64 := by
  cases xs <;> exact ⟨rfl, rfl, rfl, rfl⟩

theorem pair_spine_eq (xs : List (Data × Data)) :
    appliedPairSpine.prop 0 xs = PrepCekDifferential.directRunSteps programCaseSpine (pairSpine 0 xs) 64 ∧
    appliedPairSpine.prop 1 xs = PrepCekDifferential.directRunSteps programCaseSpine (pairSpine 1 xs) 64 := by
  cases xs <;> exact ⟨rfl, rfl⟩

theorem const_spine_eq (xs : List Const) :
    appliedConstSpine.prop 0 xs = PrepCekDifferential.directRunSteps programCaseSpine (constSpine 0 xs) 64 ∧
    appliedConstSpine.prop 1 xs = PrepCekDifferential.directRunSteps programCaseSpine (constSpine 1 xs) 64 := by
  cases xs <;> exact ⟨rfl, rfl⟩

-- The same list is tested twice under distinct handlers. An independent
-- list with the same type must remain symbolic on the nil path.
#import_uplc repeatedCase PlutusV3 textual "artifacts/prep_cek_symbolic/repeated-spine.uplc"

def repeatedInput (xs ys : List Data) : List PlutusCore.UPLC.Term.Term :=
  [.Const (.ConstDataList xs), .Const (.ConstDataList ys)]

#prep_uplc repeatedSpine repeatedCase repeatedInput 64
#prep_uplc repeatedShort repeatedCase repeatedInput 16

run_meta do
  let some body := (← getConstInfo ``repeatedSpine.prop).value? | throwError "missing repeated case"
  let count ← IO.mkRef 0
  body.forEach fun e => do
    if e.isAppOfArity ``PlutusCore.UPLC.PreProcess.cabolDataListCaseState 3 then
      count.modify (· + 1)
  unless (← count.get) == 2 do throwError "expected exactly one decision per list"

theorem repeated_spine_eq (xs ys : List Data) :
    repeatedSpine.prop xs ys = PrepCekDifferential.directRunSteps repeatedCase (repeatedInput xs ys) 64 ∧
    repeatedShort.prop xs ys = PrepCekDifferential.directRunSteps repeatedCase (repeatedInput xs ys) 16 := by
  cases xs <;> cases ys <;> exact ⟨rfl,rfl⟩

-- A self-applied loop enters the same list Case on a symbolic tail.
-- The third visit must retain the reference loop and exact remaining fuel.
#import_uplc recursiveCase PlutusV3 textual "artifacts/prep_cek_symbolic/recursive-case.uplc"

def recursiveInput (xs : List Data) : List PlutusCore.UPLC.Term.Term := [.Const (.ConstDataList xs)]
#prep_uplc recursiveSpine recursiveCase recursiveInput 80
#prep_uplc recursiveShort recursiveCase recursiveInput 39

run_meta do
  let some body := (← getConstInfo ``recursiveSpine.prop).value? | throwError "missing loop body"
  let names := body.getUsedConstants
  unless names.contains ``PlutusCore.UPLC.PreProcess.cabolListHandlerState do
    throwError "repeated site did not share its handler"
  unless names.contains ``PlutusCore.UPLC.PreProcess.cabolRunStepsDefault do
    throwError "missing unbounded-tail continuation"
  if names.contains ``PlutusCore.UPLC.PreProcess.cabolCaseStep ||
      names.contains ``Frame.CaseScrutinee then
    throwError "recursive Case did not select a handler"

set_option maxHeartbeats 4000000 in
theorem recursive_spine_eq (xs : List Data) :
    recursiveSpine.prop xs = PrepCekDifferential.directRunSteps recursiveCase (recursiveInput xs) 80 ∧
    recursiveShort.prop xs = PrepCekDifferential.directRunSteps recursiveCase (recursiveInput xs) 39 := by
  cases xs with
  | nil => exact ⟨rfl, rfl⟩
  | cons _ tl =>
    cases tl with
    | nil => exact ⟨rfl, rfl⟩
    | cons _ rest => cases rest <;> exact ⟨rfl, rfl⟩

-- Check the shared dispatch independently of the loop body. These equations
-- include invalid branch counts, partial fuel and arbitrary surrounding frames.
open PlutusCore.UPLC.PreProcess

private def sameEntry (s : Stack) (env : PlutusCore.UPLC.CekValue.Environment)
    (bs : List PlutusCore.UPLC.Term.Term) (c : Const) : Prop :=
  cabolListHandlerState s env bs c =
    step default (.Return (.CaseScrutinee bs env :: s) (.VCon c))

theorem list_entry_eq (s : Stack) (env : PlutusCore.UPLC.CekValue.Environment)
    (bs : List PlutusCore.UPLC.Term.Term)
    (ds : List Data) (ps : List (Data × Data)) (cs : List Const) :
    sameEntry s env bs (.ConstDataList ds) ∧
    sameEntry s env bs (.ConstPairDataList ps) ∧
    sameEntry s env bs (.ConstList cs) := by
  rcases bs with _ | ⟨a, _ | ⟨b, _ | ⟨c, rest⟩⟩⟩ <;>
    exact ⟨by cases ds <;> rfl, by cases ps <;> rfl, by cases cs <;> rfl⟩

-- Only .ok supplies a binder. In particular no Value validity or bounds
-- hypothesis is assumed, including for the malformed cases.
theorem value_case_eq (s : Stack) (d : Data) (fuel : Nat) :
    cabolValueCaseState d (fun v => runSteps default (.Return s (.VCon (.Value v))) fuel) =
    runSteps default (evalBuiltin default s .UnValueData [.VCon (.Data d)]) fuel := by
  simp only [cabolValueCaseState, evalBuiltin,
    PlutusCore.UPLC.BuiltinFunctions.Evaluate.evaluateBuiltinFunction]
  cases h : PlutusCore.Value.unValueData d <;> cases fuel <;> rfl

#import_uplc valueLookup PlutusV3 textual "artifacts/prep_cek_symbolic/value-lookup.uplc"

def valueInput (d : Data) : List PlutusCore.UPLC.Term.Term := [.Const (.Data d)]
#prep_uplc valueLookupApplied valueLookup valueInput 64

run_meta do
  let some e := (← getConstInfo ``valueLookupApplied.prop).value? | throwError "missing lookup"
  let names := e.getUsedConstants
  unless names.contains ``cabolValueCaseState do
    throwError "symbolic Value decoder was lost"
  if names.contains ``cabolBuiltinStep || names.contains ``cabolRunStepsDefault then
    throwError "lookup left an unevaluated machine continuation"

private def lookupAgrees (d : Data) : Prop :=
  valueLookupApplied.prop d = PrepCekDifferential.directRunSteps valueLookup (valueInput d) 64

set_option maxHeartbeats 4000000 in
example : lookupAgrees (.Map []) ∧ lookupAgrees (.I 0) ∧
    lookupAgrees (.Map [(.B "a", .Map [(.B "b", .I 7)])]) ∧
    lookupAgrees (.Map [(.B "a", .Map [(.B "b", .I 0)])]) ∧
    lookupAgrees (.Map [(.B "a", .Map [(.B "b", .I 7), (.B "b", .I 8)])]) := by
  exact ⟨rfl, rfl, rfl, rfl, rfl⟩

-- Distinct keys detect argument reversal. Neither a duplicate key nor
-- a zero quantity may reach the successful lookup continuation.
private noncomputable def lookupResult (tokens : List (Data × Data)) : Option Int :=
  match valueLookupApplied.prop (.Map [(.B "a", .Map tokens)]) with
  | .Halt (.VCon (.Integer n)) => some n
  | _ => none

example : lookupResult [(.B "b", .I 7)] = some 7 := by rfl
example : lookupResult [(.B "c", .I 7)] = some 0 := by rfl
example : lookupResult [(.B "b", .I 0)] = none := by rfl
example : lookupResult [(.B "b", .I 7), (.B "b", .I 8)] = none := by rfl

end CabolBlaster.PrepCekSymbolicData
