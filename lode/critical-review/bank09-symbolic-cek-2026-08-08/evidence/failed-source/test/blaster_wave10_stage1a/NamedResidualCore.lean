import Lean

/-!
# Wave-10 Stage 1A: proof-carrying named residual core

This is deliberately a small, syntax-directed residual emitter.  It reads a
safe imported definition's actual `DefinitionVal.value`, abstracts the
definition's lambda binders as typed parameters, and emits transparent child
definitions by exact structural payload.  The root is then checked by a
kernel theorem whose left side names the untouched imported definition.

The implementation does not compare the two sides with `isDefEq`; the only
semantic check is insertion of the generated declaration into Lean's kernel.
Hash values are used only to select a candidate bucket.  Entries in a bucket
are always compared with `Expr`'s structural equality.
-/

namespace CabolBlaster.Wave10.Stage1A

open Lean Elab Command Term Meta

inductive EmitterError where
  | missing (name : Name)
  | unsupported (name : Name) (reason : String)
  | collision
  deriving Repr

structure BucketEntry where
  payload : Expr
  count : Nat

structure Bucket where
  hash : UInt64
  entries : Array BucketEntry

structure ChildPlan where
  name : Name
  value : Expr
  type : Expr

structure EmitPlan where
  children : Array ChildPlan
  rootName : Name
  rootType : Expr
  rootValue : Expr
  equalityName : Name
  equalityType : Expr
  equalityValue : Expr

private def exactName (text : String) : Name :=
  text.splitOn "." |>.foldl (fun parent component =>
    if component.isEmpty then parent else .str parent component) .anonymous

private def insertExact (buckets : Array Bucket) (forcedHash : UInt64) (payload : Expr) : Array Bucket :=
  match buckets.findIdx? (fun bucket => bucket.hash == forcedHash) with
  | none => buckets.push { hash := forcedHash, entries := #[{ payload, count := 1 }] }
  | some index =>
      match buckets[index]? with
      | none => buckets
      | some bucket =>
          let entries := bucket.entries
          match entries.findIdx? (fun entry => entry.payload == payload) with
          | none => buckets.set! index { bucket with entries := entries.push { payload, count := 1 } }
          | some entryIndex =>
              match entries[entryIndex]? with
              | none => buckets
              | some entry =>
                  buckets.set! index { bucket with entries := entries.set! entryIndex { entry with count := entry.count + 1 } }

private def collisionSelfTest : Bool :=
  let first := Lean.mkRawNatLit 1
  let second := Lean.mkRawNatLit 2
  let buckets := insertExact (insertExact #[] 0x51 first) 0x51 second
  buckets.size == 1 && match buckets[0]? with
  | some bucket => bucket.entries.size == 2
  | none => false

private partial def expressionSize : Expr → Nat
  | .app f a => expressionSize f + expressionSize a + 1
  | .lam _ t b _ => expressionSize t + expressionSize b + 1
  | .forallE _ t b _ => expressionSize t + expressionSize b + 1
  | .letE _ t v b _ => expressionSize t + expressionSize v + expressionSize b + 1
  | .mdata _ e => expressionSize e
  | .proj _ _ e => expressionSize e + 1
  | _ => 1

private partial def collectExpressions (e : Expr) : Array Expr :=
  let self := if e.hasLooseBVars || e.hasMVar || !e.hasFVar then #[] else #[e]
  match e with
  | .app f a => self ++ collectExpressions f ++ collectExpressions a
  | .lam _ t b _ => self ++ collectExpressions t ++ collectExpressions b
  | .forallE _ t b _ => self ++ collectExpressions t ++ collectExpressions b
  | .letE _ t v b _ => self ++ collectExpressions t ++ collectExpressions v ++ collectExpressions b
  | .mdata _ e => self ++ collectExpressions e
  | .proj _ _ e => self ++ collectExpressions e
  | _ => self

private def countExpressions (expressions : Array Expr) : Array Bucket :=
  expressions.foldl (fun buckets payload => insertExact buckets payload.hash payload) #[]

private def candidateEntries (buckets : Array Bucket) : Array BucketEntry :=
  buckets.foldl (fun result bucket => result ++ bucket.entries.filter (fun entry => entry.count >= 2)) #[]

private partial def replaceExact (e old replacement : Expr) : Expr :=
  if e == old then replacement else
    match e with
    | .app f a => .app (replaceExact f old replacement) (replaceExact a old replacement)
    | .lam n t b bi => .lam n (replaceExact t old replacement) (replaceExact b old replacement) bi
    | .forallE n t b bi => .forallE n (replaceExact t old replacement) (replaceExact b old replacement) bi
    | .letE n t v b nondep => .letE n (replaceExact t old replacement) (replaceExact v old replacement) (replaceExact b old replacement) nondep
    | .mdata d e => .mdata d (replaceExact e old replacement)
    | .proj n i e => .proj n i (replaceExact e old replacement)
    | _ => e

private partial def canonicalize (params : Array Expr) (e : Expr) : Expr :=
  match e with
  | .fvar id =>
      match params.findIdx? (fun param => param.fvarId! == id) with
      | some index => .bvar index
      | none => e
  | .app f a => .app (canonicalize params f) (canonicalize params a)
  | .lam n t b bi => .lam n (canonicalize params t) (canonicalize params b) bi
  | .forallE n t b bi => .forallE n (canonicalize params t) (canonicalize params b) bi
  | .letE n t v b nondep => .letE n (canonicalize params t) (canonicalize params v) (canonicalize params b) nondep
  | .mdata d e => .mdata d (canonicalize params e)
  | .proj n i e => .proj n i (canonicalize params e)
  | _ => e

private def chooseCandidate (params : Array Expr) (entries : Array BucketEntry) : Option Expr :=
  entries.foldl (fun best entry =>
    match best with
    | none => some entry.payload
    | some current =>
        let currentCanonical := canonicalize params current
        let entryCanonical := canonicalize params entry.payload
        let currentKey := s!"{expressionSize currentCanonical}:{currentCanonical.hash}:{reprStr currentCanonical}"
        let entryKey := s!"{expressionSize entryCanonical}:{entryCanonical.hash}:{reprStr entryCanonical}"
        if entryKey < currentKey then some entry.payload else best) none

private def childLabel (index : Nat) : String :=
  match index with
  | 0 => "selector"
  | 1 => "branch"
  | 2 => "shared_continuation"
  | _ => "node"

private def validateSource (source : Name) : TermElabM (ConstantInfo × Expr × Expr) := do
  let env ← getEnv
  let some info := env.find? source
    | throwError "Stage1A: imported declaration does not exist: {source}"
  let ConstantInfo.defnInfo definition := info
    | throwError "Stage1A: declaration is not an ordinary definition: {source}"
  if definition.safety != .safe then
    throwError "Stage1A: declaration is unsafe: {source}"
  if definition.type.hasMVar || definition.value.hasMVar then
    throwError "Stage1A: declaration contains metavariables: {source}"
  if definition.type.hasLooseBVars || definition.value.hasLooseBVars then
    throwError "Stage1A: declaration contains loose bound variables: {source}"
  pure (info, definition.type, definition.value)

private def makePlan (source baseName : Name) : TermElabM EmitPlan := do
  let (_info, sourceType, sourceValue) ← validateSource source
  if !collisionSelfTest then
    throwError "Stage1A: hash collision bucket test did not separate payloads"
  Meta.lambdaTelescope sourceValue fun params body => do
    let mut current := body
    let mut children : Array ChildPlan := #[]
    let mut index := 0
    let mut keepGoing := true
    while keepGoing do
      let candidate := chooseCandidate params (candidateEntries (countExpressions (collectExpressions current)))
      match candidate with
      | none => keepGoing := false
      | some payload =>
          let payloadType ← inferType payload
          let childName := baseName.append (Name.mkSimple s!"{childLabel index}_{index}")
          let childType ← mkForallFVars params payloadType
          let childValue ← mkLambdaFVars params payload
          children := children.push { name := childName, value := childValue, type := childType }
          current := replaceExact current payload (mkAppN (mkConst childName) params)
          index := index + 1
          if index > 128 then
            throwError "Stage1A: residual factoring exceeded deterministic node limit"
    let rootName := baseName.append `root
    let equalityName := baseName.append `pointwise_eq
    let rootValue ← mkLambdaFVars params current
    let lhs := mkAppN (mkConst source) params
    let rhs := mkAppN (mkConst rootName) params
    let equalityBody := mkApp (mkConst ``Eq.refl [Level.zero]) lhs
    let equalityValue ← mkLambdaFVars params equalityBody
    let equalityType ← mkForallFVars params (mkApp2 (mkConst ``Eq [Level.zero]) lhs rhs)
    pure {
      children
      rootName
      rootType := sourceType
      rootValue
      equalityName
      equalityType
      equalityValue }

private def addPlan (plan : EmitPlan) : CommandElabM Unit := do
  for child in plan.children do
    let declaration : Declaration := .defnDecl {
      name := child.name
      levelParams := []
      type := child.type
      value := child.value
      hints := .abbrev
      safety := .safe }
    liftCoreM <| addDecl declaration
  liftCoreM <| addDecl (.defnDecl {
    name := plan.rootName
    levelParams := []
    type := plan.rootType
    value := plan.rootValue
    hints := .abbrev
    safety := .safe })
  liftCoreM <| addDecl (.thmDecl {
    name := plan.equalityName
    levelParams := []
    type := plan.equalityType
    value := plan.equalityValue })

syntax (name := stage1aEmit) "#stage1a_emit" ident ident : command

elab_rules : command
  | `(#stage1a_emit $source:ident $baseName:ident) => do
      let plan ← liftTermElabM <| makePlan source.getId baseName.getId
      addPlan plan

syntax (name := stage1aEmitExact) "#stage1a_emit_exact" str str : command

elab_rules : command
  | `(#stage1a_emit_exact $source:str $baseName:str) => do
      let plan ← liftTermElabM <| makePlan (exactName source.getString) (exactName baseName.getString)
      addPlan plan

syntax (name := stage1aCollisionCheck) "#stage1a_collision_check" : command

elab_rules : command
  | `( #stage1a_collision_check ) =>
      if !collisionSelfTest then
        throwError "Stage1A: forced same-hash/different-payload collision was merged"
      else
        logInfo "Stage1A: forced same-hash/different-payload collision separated"

private def expectKernelReject (source mutant : Name) : CommandElabM Unit := do
  let (sourceInfo, mutantInfo) ← liftTermElabM do
    let sourceInfo ← validateSource source
    let mutantInfo ← validateSource mutant
    pure (sourceInfo, mutantInfo)
  let sourceValue := sourceInfo.2.2
  let declarationName := Name.str `CabolBlaster.Wave10.Stage1A.ExpectedKernelReject
    (mutant.toString.replace "." "_")
  let rejected ← liftTermElabM <| Meta.lambdaTelescope sourceValue fun params _ => do
    let lhs := mkAppN (mkConst source) params
    let rhs := mkAppN (mkConst mutant) params
    let equalityType ← mkForallFVars params (mkApp2 (mkConst ``Eq [Level.zero]) lhs rhs)
    let equalityValue ← mkLambdaFVars params (mkApp (mkConst ``Eq.refl [Level.zero]) lhs)
    let declaration : Declaration := .thmDecl {
      name := declarationName
      levelParams := []
      type := equalityType
      value := equalityValue }
    pure declaration
  let accepted ← liftCoreM <| do
    try
      addDecl rejected
      pure true
    catch _ =>
      pure false
  if accepted then
    throwError "Stage1A: negative unexpectedly accepted by the kernel: {mutant}"
  else
    logInfo "Stage1A: kernel rejected fixed equality for {mutant}"

syntax (name := stage1aExpectReject) "#stage1a_expect_kernel_reject" ident ident : command

elab_rules : command
  | `(#stage1a_expect_kernel_reject $source:ident $mutant:ident) =>
      expectKernelReject source.getId mutant.getId

syntax (name := stage1aExpectRejectExact) "#stage1a_expect_kernel_reject_exact" str str : command

elab_rules : command
  | `(#stage1a_expect_kernel_reject_exact $source:str $mutant:str) =>
      expectKernelReject (exactName source.getString) (exactName mutant.getString)

end CabolBlaster.Wave10.Stage1A
