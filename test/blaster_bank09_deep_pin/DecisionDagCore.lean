/-!
# Wave-11A typed Option Integer decision-DAG checker core

This is generic internal checker evidence only. It is not CABOL, CEK,
imported-product, or 3x2 implication evidence. The representation is
deliberately structural. Binding, terminal, and node identities are canonical
keys, not cryptographic digests; digest strings are metadata only and are
never trusted as proof. The checker recomputes every key and validates every
reference.
-/

namespace Bank09DecisionDag

def schemaVersion : Nat := 1

inductive Observation where
  | bankInputs
  | bankOutputs
  | accountInputs
  | accountOutputs
  | accountInputTokens
  | accountOutputTokens
  | accountInputBalance
  | accountOutputBalance
  | attackerPayments
  deriving DecidableEq, Repr, Ord

def observationBoundary : List Observation :=
  [ .bankInputs
  , .bankOutputs
  , .accountInputs
  , .accountOutputs
  , .accountInputTokens
  , .accountOutputTokens
  , .accountInputBalance
  , .accountOutputBalance
  , .attackerPayments
  ]

def syntheticScope : String := "bank09-synthetic-decision-dag-v1"

inductive Constant where
  | integer (value : Int)
  | boolean (value : Bool)
  | optionInteger (value : Option Int)
  deriving DecidableEq, Repr, Ord

inductive IntegerOp where
  | add
  | subtract
  deriving DecidableEq, Repr, Ord

inductive BooleanOp where
  | conjunction
  | disjunction
  deriving DecidableEq, Repr, Ord

inductive Comparison where
  | equal
  | lessThan
  deriving DecidableEq, Repr, Ord

/- Lane-B schema mapping:
   integer -> BindingType.integer, boolean -> BindingType.boolean,
   option-integer -> BindingType.optionInteger, and option-int-eq ->
   OptionIntegerOp.optionIntEq. -/
inductive OptionIntegerOp where
  | optionIntEq
  deriving DecidableEq, Repr, Ord

inductive BindingId where
  | observation (value : Observation)
  | constant (value : Constant)
  | integerOp (op : IntegerOp) (left right : BindingId)
  | booleanOp (op : BooleanOp) (left right : BindingId)
  | comparison (op : Comparison) (left right : BindingId)
  | optionIntEq (op : OptionIntegerOp) (left right : BindingId)
  deriving DecidableEq, Repr, Ord

inductive BindingExpr where
  | observation (value : Observation)
  | constant (value : Constant)
  | integerOp (op : IntegerOp) (left right : BindingId)
  | booleanOp (op : BooleanOp) (left right : BindingId)
  | comparison (op : Comparison) (left right : BindingId)
  | optionIntEq (op : OptionIntegerOp) (left right : BindingId)
  deriving DecidableEq, Repr, Ord

structure Binding where
  claimedId : BindingId
  expression : BindingExpr
  deriving DecidableEq, Repr, Ord

inductive BindingType where
  | integer
  | boolean
  | optionInteger
  deriving DecidableEq, Repr, Ord

def observationType : Observation → BindingType
  | .accountInputBalance => .optionInteger
  | .accountOutputBalance => .optionInteger
  | _ => .integer

def bindingTypeSchemaTag : BindingType → String
  | .integer => "integer"
  | .boolean => "boolean"
  | .optionInteger => "option-integer"

def optionIntegerOpSchemaTag : OptionIntegerOp → String
  | .optionIntEq => "option-int-eq"

def optionIntegerOpArity : OptionIntegerOp → Nat
  | .optionIntEq => 2

def BindingTypeEnvironment := List (BindingId × BindingType)

def lookupBindingType (id : BindingId) : BindingTypeEnvironment → Option BindingType
  | [] => none
  | (candidate, bindingType) :: rest =>
      if id = candidate then some bindingType else lookupBindingType id rest

def inferBindingType : BindingExpr → BindingTypeEnvironment → Option BindingType
  | .observation observation, _ => some (observationType observation)
  | .constant (.integer _), _ => some .integer
  | .constant (.boolean _), _ => some .boolean
  | .constant (.optionInteger _), _ => some .optionInteger
  | .integerOp _ left right, prior =>
      match lookupBindingType left prior, lookupBindingType right prior with
      | some .integer, some .integer => some .integer
      | _, _ => none
  | .booleanOp _ left right, prior =>
      match lookupBindingType left prior, lookupBindingType right prior with
      | some .boolean, some .boolean => some .boolean
      | _, _ => none
  | .comparison _ left right, prior =>
      match lookupBindingType left prior, lookupBindingType right prior with
      | some .integer, some .integer => some .boolean
      | _, _ => none
  | .optionIntEq _ left right, prior =>
      match lookupBindingType left prior, lookupBindingType right prior with
      | some .optionInteger, some .optionInteger => some .boolean
      | _, _ => none

def bindingIdentity : BindingExpr → BindingId
  | .observation value => .observation value
  | .constant value => .constant value
  | .integerOp op left right => .integerOp op left right
  | .booleanOp op left right => .booleanOp op left right
  | .comparison op left right => .comparison op left right
  | .optionIntEq op left right => .optionIntEq op left right

inductive Verdict where
  | success
  | failure
  deriving DecidableEq, Repr, Ord

def renderVerdict : Verdict → String
  | .success => "Success"
  | .failure => "Error/Reject"

inductive TerminalId where
  | key (verdict : Verdict) (meaning : String)
  deriving DecidableEq, Repr, Ord

structure Terminal where
  claimedId : TerminalId
  verdict : Verdict
  meaning : String
  deriving DecidableEq, Repr, Ord

def terminalIdentity (terminal : Terminal) : TerminalId :=
  .key terminal.verdict terminal.meaning

inductive NodeId where
  | terminal (id : TerminalId)
  | key (predicate : BindingId) (whenTrue whenFalse : NodeId)
  deriving DecidableEq, Repr, Ord

inductive ChildRef where
  | terminal (id : TerminalId)
  | node (index : Nat)
  deriving DecidableEq, Repr

structure Branch where
  predicate : BindingId
  whenTrue : ChildRef
  whenFalse : ChildRef
  deriving DecidableEq, Repr

structure Node where
  claimedId : NodeId
  branch : Branch
  deriving DecidableEq, Repr

structure Certificate where
  version : Nat
  scopeId : String
  observationBoundary : List Observation
  bindings : List Binding
  nodes : List Node
  terminals : List Terminal
  rootReference : Nat
  rootIdentity : NodeId
  deriving DecidableEq, Repr

inductive CheckError where
  | schemaVersion (actual : Nat)
  | scope
  | observationBoundary
  | missingObservation (observation : Observation)
  | duplicateObservation (observation : Observation)
  | bindingCeiling (actual : Nat)
  | nodeCeiling (actual : Nat)
  | duplicateBindingId (index : Nat)
  | bindingIdentity (index : Nat)
  | bindingReference (index : Nat)
  | bindingType (index : Nat)
  | observationDependency (observation : Observation)
  | bindingDependency (index : Nat)
  | terminalIdentity (index : Nat)
  | duplicateTerminalId (index : Nat)
  | nodeIdentity (index : Nat)
  | duplicateNodeId (index : Nat)
  | topology (index : Nat)
  | nodeOrder (index : Nat)
  | predicateType (index : Nat)
  | rootReference
  | rootIdentity
  | reachability (index : Nat)
  | childReference (index : Nat)
  deriving DecidableEq, Repr

def renderObservation : Observation → String
  | .bankInputs => "bankInputs"
  | .bankOutputs => "bankOutputs"
  | .accountInputs => "accountInputs"
  | .accountOutputs => "accountOutputs"
  | .accountInputTokens => "accountInputTokens"
  | .accountOutputTokens => "accountOutputTokens"
  | .accountInputBalance => "accountInputBalance"
  | .accountOutputBalance => "accountOutputBalance"
  | .attackerPayments => "attackerPayments"

def laneBSchemaRows : List (String × String) :=
  observationBoundary.map fun observation =>
    (renderObservation observation, bindingTypeSchemaTag (observationType observation))

def laneBExpectedSchemaRows : List (String × String) :=
  [ ("bankInputs", "integer")
  , ("bankOutputs", "integer")
  , ("accountInputs", "integer")
  , ("accountOutputs", "integer")
  , ("accountInputTokens", "integer")
  , ("accountOutputTokens", "integer")
  , ("accountInputBalance", "option-integer")
  , ("accountOutputBalance", "option-integer")
  , ("attackerPayments", "integer")
  ]

def laneBSchemaParityDiagnostic : String :=
  if laneBSchemaRows = laneBExpectedSchemaRows then
    "LANE-B-SCHEMA-9-EXACT"
  else
    "LANE-B-SCHEMA-MISMATCH"

def laneBVocabularyParityDiagnostic : String :=
  if bindingTypeSchemaTag .integer = "integer" ∧
      bindingTypeSchemaTag .boolean = "boolean" ∧
      bindingTypeSchemaTag .optionInteger = "option-integer" ∧
      optionIntegerOpSchemaTag .optionIntEq = "option-int-eq" ∧
      optionIntegerOpArity .optionIntEq = 2 then
    "LANE-B-VOCABULARY-EXACT-OPTION-INT-EQ-ARITY-2"
  else
    "LANE-B-VOCABULARY-MISMATCH"

theorem lane_b_schema_rows_exact :
    laneBSchemaRows = laneBExpectedSchemaRows := by
  decide

theorem lane_b_vocabulary_and_option_eq_arity_exact :
    bindingTypeSchemaTag .integer = "integer" ∧
    bindingTypeSchemaTag .boolean = "boolean" ∧
    bindingTypeSchemaTag .optionInteger = "option-integer" ∧
    optionIntegerOpSchemaTag .optionIntEq = "option-int-eq" ∧
    optionIntegerOpArity .optionIntEq = 2 := by
  decide

def renderCheckError : CheckError → String
  | .schemaVersion actual => s!"schema version (actual {actual})"
  | .scope => "scope"
  | .observationBoundary => "observation boundary"
  | .missingObservation observation =>
      s!"missing required observation: {renderObservation observation}"
  | .duplicateObservation observation =>
      s!"duplicate observation: {renderObservation observation}"
  | .bindingCeiling actual => s!"binding ceiling breach ({actual} > 128)"
  | .nodeCeiling actual => s!"node ceiling ({actual} > 512)"
  | .duplicateBindingId index => s!"duplicate binding ID at index {index}"
  | .bindingIdentity index => s!"stale claimed binding identity at index {index}"
  | .bindingReference index => s!"forward/dangling binding reference at index {index}"
  | .bindingType index => s!"wrong option constant/operation type at index {index}"
  | .observationDependency observation =>
      s!"observation present but unused by root: {renderObservation observation}"
  | .bindingDependency index => s!"decorative unused binding at index {index}"
  | .terminalIdentity index => s!"terminal identity at index {index}"
  | .duplicateTerminalId index => s!"terminal duplicate id at index {index}"
  | .nodeIdentity index => s!"stale claimed node identity at index {index}"
  | .duplicateNodeId index => s!"node duplicate id at index {index}"
  | .topology index => s!"cycle/topology violation at node index {index}"
  | .nodeOrder index => s!"canonical node order at index {index}"
  | .predicateType index =>
      s!"integer or option value used as branch predicate at node index {index}"
  | .rootReference => "root reference"
  | .rootIdentity => "stale claimed root identity"
  | .reachability index => s!"unreachable node at index {index}"
  | .childReference index => s!"child reference at node index {index}"

def hasObservation (value : Observation) : List Observation → Bool
  | [] => false
  | head :: tail => if value = head then true else hasObservation value tail

def hasBindingId (value : BindingId) : List BindingId → Bool
  | [] => false
  | head :: tail => if value = head then true else hasBindingId value tail

def hasTerminalId (value : TerminalId) : List TerminalId → Bool
  | [] => false
  | head :: tail => if value = head then true else hasTerminalId value tail

def hasNodeId (value : NodeId) : List NodeId → Bool
  | [] => false
  | head :: tail => if value = head then true else hasNodeId value tail

def hasNat (value : Nat) : List Nat → Bool
  | [] => false
  | head :: tail => if value = head then true else hasNat value tail

def observationOf : BindingExpr → Option Observation
  | .observation value => some value
  | _ => none

def referencesPriorBindings : BindingExpr → List BindingId → Bool
  | .observation _, _ => true
  | .constant _, _ => true
  | .integerOp _ left right, prior =>
      hasBindingId left prior && hasBindingId right prior
  | .booleanOp _ left right, prior =>
      hasBindingId left prior && hasBindingId right prior
  | .comparison _ left right, prior =>
      hasBindingId left prior && hasBindingId right prior
  | .optionIntEq _ left right, prior =>
      hasBindingId left prior && hasBindingId right prior

def bindingReferences : BindingExpr → List BindingId
  | .observation _ => []
  | .constant _ => []
  | .integerOp _ left right => [left, right]
  | .booleanOp _ left right => [left, right]
  | .comparison _ left right => [left, right]
  | .optionIntEq _ left right => [left, right]

def bindingById (id : BindingId) : List Binding → Option Binding
  | [] => none
  | binding :: rest =>
      if binding.claimedId = id then some binding else bindingById id rest

def bindingDependencyClosure :
    Nat → List Binding → List BindingId → List BindingId → List BindingId
  | 0, _, _, visited => visited
  | _ + 1, _, [], visited => visited
  | fuel + 1, bindings, id :: work, visited =>
      if hasBindingId id visited then
        bindingDependencyClosure fuel bindings work visited
      else
        match bindingById id bindings with
        | none => bindingDependencyClosure fuel bindings work (id :: visited)
        | some binding =>
            bindingDependencyClosure fuel bindings
              (bindingReferences binding.expression ++ work) (id :: visited)

def reachablePredicateIds : List Nat → List Node → List BindingId
  | [], _ => []
  | index :: rest, nodes =>
      match nodes[index]? with
      | none => reachablePredicateIds rest nodes
      | some node => node.branch.predicate :: reachablePredicateIds rest nodes

def firstMissingObservation :
    List Observation → List BindingId → Option Observation
  | [], _ => none
  | observation :: rest, closure =>
      if hasBindingId (.observation observation) closure then
        firstMissingObservation rest closure
      else
        some observation

def firstMissingBoundary :
    List Observation → List Observation → Option Observation
  | [], _ => none
  | observation :: rest, actual =>
      if hasObservation observation actual then
        firstMissingBoundary rest actual
      else
        some observation

def firstIrrelevantBinding :
    Nat → List Binding → List BindingId → Option Nat
  | _, [], _ => none
  | index, binding :: rest, closure =>
      if hasBindingId binding.claimedId closure then
        firstIrrelevantBinding (index + 1) rest closure
      else
        some index

def checkBindingList :
   Nat → List Binding → List BindingId → List Observation → BindingTypeEnvironment →
     Except CheckError (List BindingId × List Observation × BindingTypeEnvironment)
 | _, [], prior, observations, types =>
     .ok (prior, observations, types)
 | index, binding :: rest, prior, observations, types =>
      if binding.claimedId ≠ bindingIdentity binding.expression then
        .error (.bindingIdentity index)
      else if hasBindingId binding.claimedId prior then
        .error (.duplicateBindingId index)
      else if !referencesPriorBindings binding.expression prior then
        .error (.bindingReference index)
      else
       match inferBindingType binding.expression types with
       | none => .error (.bindingType index)
       | some bindingType =>
           match observationOf binding.expression with
           | none =>
               checkBindingList (index + 1) rest (binding.claimedId :: prior) observations
                 ((binding.claimedId, bindingType) :: types)
           | some observation =>
               if hasObservation observation observations then
                 .error (.duplicateObservation observation)
               else
                 checkBindingList (index + 1) rest (binding.claimedId :: prior)
                   (observations ++ [observation])
                   ((binding.claimedId, bindingType) :: types)

def resolveChildKey :
  ChildRef → List Node → List TerminalId → Nat →
    Except CheckError NodeId
 | .terminal id, _, terminals, index =>
     if hasTerminalId id terminals then .ok (.terminal id)
     else .error (.childReference index)
 | .node childIndex, prior, _, index =>
     if childIndex < prior.length then
       match prior[childIndex]? with
       | some node => .ok node.claimedId
       | none => .error (.topology index)
     else
       .error (.topology index)

def checkTerminalList :
    Nat → List Terminal → List TerminalId → Except CheckError (List TerminalId)
  | _, [], prior => .ok prior
  | index, terminal :: rest, prior =>
      if terminal.claimedId ≠ terminalIdentity terminal then
        .error (.terminalIdentity index)
      else if hasTerminalId terminal.claimedId prior then
        .error (.duplicateTerminalId index)
      else
        checkTerminalList (index + 1) rest (terminal.claimedId :: prior)

def structuralHeight : NodeId → Nat
  | .terminal _ => 0
  | .key _ whenTrue whenFalse =>
      1 + max (structuralHeight whenTrue) (structuralHeight whenFalse)

def compareStructuralKey : NodeId → NodeId → Ordering
  | .terminal left, .terminal right => compare left right
  | .terminal _, .key _ _ _ => .lt
  | .key _ _ _, .terminal _ => .gt
  | .key leftPredicate leftTrue leftFalse,
      .key rightPredicate rightTrue rightFalse =>
      match compare leftPredicate rightPredicate with
      | .lt => .lt
      | .gt => .gt
      | .eq =>
          match compareStructuralKey leftTrue rightTrue with
          | .lt => .lt
          | .gt => .gt
          | .eq => compareStructuralKey leftFalse rightFalse

def compareCanonicalNodeOrder (left right : NodeId) : Ordering :=
  match compare (structuralHeight left) (structuralHeight right) with
  | .lt => .lt
  | .gt => .gt
  | .eq => compareStructuralKey left right

def checkNodeList :
    Nat → List Node → List Node → List NodeId → List BindingId → BindingTypeEnvironment →
      List TerminalId → Option NodeId → Except CheckError (List Node)
  | _, [], prior, _, _, _, _, _ => .ok prior
  | index, node :: rest, prior, priorIds, bindings, bindingTypes, terminals, previousCode =>
      if !hasBindingId node.branch.predicate bindings then
        .error (.bindingReference index)
      else
        match lookupBindingType node.branch.predicate bindingTypes with
        | none => .error (.bindingReference index)
        | some .integer => .error (.predicateType index)
        | some .optionInteger => .error (.predicateType index)
        | some .boolean =>
            match resolveChildKey node.branch.whenTrue prior terminals index with
            | .error error => .error error
            | .ok whenTrue =>
                match resolveChildKey node.branch.whenFalse prior terminals index with
                | .error error => .error error
                | .ok whenFalse =>
                    let expected := NodeId.key node.branch.predicate whenTrue whenFalse
                    if node.claimedId ≠ expected then
                      .error (.nodeIdentity index)
                    else if hasNodeId node.claimedId priorIds then
                      .error (.duplicateNodeId index)
                    else
                      match previousCode with
                      | some previous =>
                          if compareCanonicalNodeOrder node.claimedId previous = .lt then
                            .error (.nodeOrder index)
                          else
                            checkNodeList (index + 1) rest (prior ++ [node])
                              (priorIds ++ [node.claimedId]) bindings bindingTypes terminals
                              (some node.claimedId)
                      | none =>
                          checkNodeList (index + 1) rest (prior ++ [node])
                            (priorIds ++ [node.claimedId]) bindings bindingTypes terminals
                            (some node.claimedId)

def childNodeReferences : ChildRef → List Nat
  | .terminal _ => []
  | .node index => [index]

def reachableNodes :
    Nat → List Nat → List Nat → List Node → List Nat
  | 0, _, visited, _ => visited
  | _ + 1, [], visited, _ => visited
  | fuel + 1, index :: work, visited, nodes =>
      if hasNat index visited then
        reachableNodes fuel work visited nodes
      else
        match nodes[index]? with
        | none => reachableNodes fuel work visited nodes
        | some node =>
            let children :=
              childNodeReferences node.branch.whenTrue ++
                childNodeReferences node.branch.whenFalse
            reachableNodes fuel (children ++ work) (index :: visited) nodes

def allIndicesReachable : Nat → List Nat → Bool
  | 0, _ => true
  | count + 1, visited => hasNat count visited && allIndicesReachable count visited

def validateObservationBoundary (cert : Certificate) : Except CheckError Unit :=
  if cert.observationBoundary ≠ observationBoundary then
    match firstMissingBoundary observationBoundary cert.observationBoundary with
    | some observation => .error (.missingObservation observation)
    | none => .error .observationBoundary
  else
    .ok ()

def validate (expectedScope : String) (cert : Certificate) : Except CheckError Unit :=
  if cert.version ≠ schemaVersion then
    .error (.schemaVersion cert.version)
  else if cert.scopeId ≠ expectedScope then
    .error .scope
  else
    match validateObservationBoundary cert with
    | .error error => .error error
    | .ok _ =>
        if cert.bindings.length > 128 then
          .error (.bindingCeiling cert.bindings.length)
        else if cert.nodes.length > 512 then
          .error (.nodeCeiling cert.nodes.length)
        else
          match checkBindingList 0 cert.bindings [] [] [] with
          | .error error => .error error
          | .ok (bindingIds, observations, bindingTypes) =>
              if observations ≠ observationBoundary then
                .error .observationBoundary
              else
                match checkTerminalList 0 cert.terminals [] with
                | .error error => .error error
                | .ok terminalIds =>
                    match checkNodeList 0 cert.nodes [] [] bindingIds bindingTypes terminalIds none with
                    | .error error => .error error
                    | .ok checkedNodes =>
                        if cert.nodes.isEmpty then
                          .error .rootReference
                        else if cert.rootReference ≠ cert.nodes.length - 1 then
                          .error .rootReference
                        else
                          match cert.nodes[cert.rootReference]? with
                          | none => .error .rootReference
                          | some root =>
                              if cert.rootIdentity ≠ root.claimedId then
                                .error .rootIdentity
                              else
                                let visited :=
                                  reachableNodes (2 * checkedNodes.length + 1)
                                    [cert.rootReference] [] checkedNodes
                                if allIndicesReachable checkedNodes.length visited then
                                  let predicateIds := reachablePredicateIds visited checkedNodes
                                  let closure :=
                                   bindingDependencyClosure
                                     -- Each binding expands once and enqueues at most two
                                     -- references; roots add one seed per reachable predicate.
                                     (2 * cert.bindings.length + predicateIds.length + 1)
                                     cert.bindings predicateIds []
                                  match firstMissingObservation observationBoundary closure with
                                  | some observation =>
                                     .error (.observationDependency observation)
                                  | none =>
                                     match firstIrrelevantBinding 0 cert.bindings closure with
                                     | some index => .error (.bindingDependency index)
                                     | none => .ok ()
                                else
                                  .error (.reachability 0)

structure CheckedCertificate where
  certificate : Certificate
  expectedScope : String
  valid : validate expectedScope certificate = .ok ()

def checkCertificate (expectedScope : String) (cert : Certificate) :
    Except CheckError CheckedCertificate :=
  match h : validate expectedScope cert with
  | .error error => .error error
  | .ok _ => .ok { certificate := cert, expectedScope := expectedScope, valid := h }

inductive Value where
  | integer (value : Int)
  | boolean (value : Bool)
  | optionInteger (value : Option Int)
  deriving DecidableEq, Repr

def BindingEnvironment := List (BindingId × Value)

def ObservationValue : Observation → Type
  | .accountInputBalance => Option Int
  | .accountOutputBalance => Option Int
  | _ => Int

def ObservationEnvironment := (observation : Observation) → ObservationValue observation

def lookupValue (id : BindingId) : BindingEnvironment → Option Value
  | [] => none
  | (candidate, value) :: rest =>
      if id = candidate then some value else lookupValue id rest

def evalConstant : Constant → Value
  | .integer value => .integer value
  | .boolean value => .boolean value
  | .optionInteger value => .optionInteger value

def evalBindingExpression :
    BindingExpr → ObservationEnvironment → BindingEnvironment → Option Value
  | .observation .accountInputBalance, observations, _ =>
      some (.optionInteger (observations .accountInputBalance))
  | .observation .accountOutputBalance, observations, _ =>
      some (.optionInteger (observations .accountOutputBalance))
  | .observation .bankInputs, observations, _ =>
      some (.integer (observations .bankInputs))
  | .observation .bankOutputs, observations, _ =>
      some (.integer (observations .bankOutputs))
  | .observation .accountInputs, observations, _ =>
      some (.integer (observations .accountInputs))
  | .observation .accountOutputs, observations, _ =>
      some (.integer (observations .accountOutputs))
  | .observation .accountInputTokens, observations, _ =>
      some (.integer (observations .accountInputTokens))
  | .observation .accountOutputTokens, observations, _ =>
      some (.integer (observations .accountOutputTokens))
  | .observation .attackerPayments, observations, _ =>
      some (.integer (observations .attackerPayments))
  | .constant constant, _, _ => some (evalConstant constant)
  | .integerOp operation left right, _, environment =>
      match lookupValue left environment, lookupValue right environment with
      | some (.integer leftValue), some (.integer rightValue) =>
          match operation with
          | .add => some (.integer (leftValue + rightValue))
          | .subtract => some (.integer (leftValue - rightValue))
      | _, _ => none
  | .booleanOp operation left right, _, environment =>
      match lookupValue left environment, lookupValue right environment with
      | some (.boolean leftValue), some (.boolean rightValue) =>
          match operation with
          | .conjunction => some (.boolean (leftValue && rightValue))
          | .disjunction => some (.boolean (leftValue || rightValue))
      | _, _ => none
  | .comparison operation left right, _, environment =>
      match lookupValue left environment, lookupValue right environment with
      | some (.integer leftValue), some (.integer rightValue) =>
          match operation with
          | .equal => some (.boolean (leftValue == rightValue))
          | .lessThan => some (.boolean (leftValue < rightValue))
      | _, _ => none
  | .optionIntEq operation left right, _, environment =>
      match lookupValue left environment, lookupValue right environment with
      | some (.optionInteger leftValue), some (.optionInteger rightValue) =>
         match operation with
         | .optionIntEq => some (.boolean (leftValue == rightValue))
      | _, _ => none

def evalBindings :
    List Binding → ObservationEnvironment → BindingEnvironment →
      Option BindingEnvironment
  | [], _, environment => some environment
  | binding :: rest, observations, environment =>
      match evalBindingExpression binding.expression observations environment with
      | none => none
      | some value =>
          evalBindings rest observations ((binding.claimedId, value) :: environment)

def terminalVerdict (terminals : List Terminal) (id : TerminalId) : Option Verdict :=
  match terminals.find? (fun terminal => terminal.claimedId = id) with
  | some terminal => some terminal.verdict
  | none => none

mutual
  def tableNode :
      Nat → List Terminal → List Node → BindingEnvironment →
        ObservationEnvironment → Nat → Option Verdict
    | 0, _, _, _, _, _ => none
    | fuel + 1, terminals, nodes, environment, observations, index =>
        match nodes[index]? with
        | none => none
        | some node =>
            match lookupValue node.branch.predicate environment with
            | some (.boolean decision) =>
                if decision then
                  tableChild fuel terminals nodes environment observations node.branch.whenTrue
                else
                  tableChild fuel terminals nodes environment observations node.branch.whenFalse
            | _ => none

  def tableChild :
      Nat → List Terminal → List Node → BindingEnvironment →
        ObservationEnvironment → ChildRef → Option Verdict
    | _, terminals, _, _, _, .terminal id =>
        terminalVerdict terminals id
    | fuel, terminals, nodes, environment, observations, .node index =>
        tableNode fuel terminals nodes environment observations index
end

mutual
  def referenceNode :
      Nat → List Terminal → List Node → BindingEnvironment →
        ObservationEnvironment → Nat → Option Verdict
    | 0, _, _, _, _, _ => none
    | fuel + 1, terminals, nodes, environment, observations, index =>
        match nodes[index]? with
        | none => none
        | some node =>
            match lookupValue node.branch.predicate environment with
            | some (.boolean decision) =>
                if decision then
                  referenceChild fuel terminals nodes environment observations
                    node.branch.whenTrue
                else
                  referenceChild fuel terminals nodes environment observations
                    node.branch.whenFalse
            | _ => none

  def referenceChild :
      Nat → List Terminal → List Node → BindingEnvironment →
        ObservationEnvironment → ChildRef → Option Verdict
    | _, terminals, _, _, _, .terminal id => terminalVerdict terminals id
    | fuel, terminals, nodes, environment, observations, .node index =>
        referenceNode fuel terminals nodes environment observations index
end

def referenceEvaluate (cert : Certificate) (observations : ObservationEnvironment) :
    Option Verdict :=
  match evalBindings cert.bindings observations [] with
  | none => none
  | some environment =>
      referenceNode (cert.nodes.length + 1) cert.terminals cert.nodes environment
        observations cert.rootReference

def evaluateChecked (checked : CheckedCertificate)
    (observations : ObservationEnvironment) : Option Verdict :=
  let cert := checked.certificate
  match evalBindings cert.bindings observations [] with
  | none => none
  | some environment =>
      tableNode (cert.nodes.length + 1) cert.terminals cert.nodes environment
        observations cert.rootReference

theorem tableNode_matches_referenceNode :
    ∀ fuel terminals nodes environment observations index,
      tableNode fuel terminals nodes environment observations index =
        referenceNode fuel terminals nodes environment observations index := by
  intro fuel
  induction fuel with
  | zero =>
      intro terminals nodes environment observations index
      simp [tableNode, referenceNode]
  | succ fuel inductionHypothesis =>
      intro terminals nodes environment observations index
      have childAgreement : ∀ child,
          tableChild fuel terminals nodes environment observations child =
            referenceChild fuel terminals nodes environment observations child := by
        intro child
        cases child with
        | terminal id => simp [tableChild, referenceChild]
        | node childIndex =>
            simpa [tableChild, referenceChild] using
              inductionHypothesis terminals nodes environment observations childIndex
      simp [tableNode, referenceNode, childAgreement]

/- The checked evaluator is table-based; this theorem connects it to a
   separately defined recursive reference semantics for every environment. -/
theorem checked_evaluator_agrees (checked : CheckedCertificate)
    (observations : ObservationEnvironment) :
    evaluateChecked checked observations =
      referenceEvaluate checked.certificate observations := by
  simp [evaluateChecked, referenceEvaluate, tableNode_matches_referenceNode]

def acceptTerminal : Terminal :=
  { claimedId := .key .success "accepted"
    verdict := .success
    meaning := "accepted" }

def rejectTerminal : Terminal :=
  { claimedId := .key .failure "rejected"
    verdict := .failure
    meaning := "rejected" }

def syntheticBinding (observation : Observation) : Binding :=
  { claimedId := .observation observation
    expression := .observation observation }

def syntheticZero : Binding :=
  { claimedId := .constant (.integer 0)
    expression := .constant (.integer 0) }

def syntheticAdd (left right : BindingId) : Binding :=
  { claimedId := .integerOp .add left right
    expression := .integerOp .add left right }

def syntheticBankSum : Binding :=
  syntheticAdd (.observation .bankInputs) (.observation .bankOutputs)

def syntheticAccountInputSum : Binding :=
  syntheticAdd syntheticBankSum.claimedId (.observation .accountInputs)

def syntheticAccountOutputSum : Binding :=
  syntheticAdd syntheticAccountInputSum.claimedId (.observation .accountOutputs)

def syntheticInputTokenSum : Binding :=
  syntheticAdd syntheticAccountOutputSum.claimedId (.observation .accountInputTokens)

def syntheticOutputTokenSum : Binding :=
  syntheticAdd syntheticInputTokenSum.claimedId (.observation .accountOutputTokens)

def syntheticSum : Binding :=
  syntheticAdd syntheticOutputTokenSum.claimedId (.observation .attackerPayments)

def syntheticIntegerSumPredicate : Binding :=
  { claimedId :=
      .comparison .equal syntheticSum.claimedId syntheticZero.claimedId
    expression :=
      .comparison .equal syntheticSum.claimedId syntheticZero.claimedId }

def syntheticOptionEquality : Binding :=
  { claimedId :=
      .optionIntEq .optionIntEq
        (.observation .accountInputBalance)
        (.observation .accountOutputBalance)
    expression :=
      .optionIntEq .optionIntEq
        (.observation .accountInputBalance)
        (.observation .accountOutputBalance) }

def syntheticTruth : Binding :=
  { claimedId := .constant (.boolean true)
    expression := .constant (.boolean true) }

def syntheticBoolean : Binding :=
  { claimedId :=
      .booleanOp .conjunction
        syntheticOptionEquality.claimedId
        syntheticTruth.claimedId
    expression :=
      .booleanOp .conjunction
        syntheticOptionEquality.claimedId
        syntheticTruth.claimedId }

def syntheticPredicate : Binding :=
  { claimedId :=
      .booleanOp .conjunction
        syntheticBoolean.claimedId
        syntheticIntegerSumPredicate.claimedId
    expression :=
      .booleanOp .conjunction
        syntheticBoolean.claimedId
        syntheticIntegerSumPredicate.claimedId }

def syntheticDuplicateBoolean (source : BindingId) : Binding :=
  { claimedId := .booleanOp .conjunction source source
    expression := .booleanOp .conjunction source source }

def syntheticDuplicatePredicate1 : Binding :=
  syntheticDuplicateBoolean syntheticPredicate.claimedId

def syntheticDuplicatePredicate2 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate1.claimedId

def syntheticDuplicatePredicate3 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate2.claimedId

def syntheticDuplicatePredicate4 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate3.claimedId

def syntheticDuplicatePredicate5 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate4.claimedId

def syntheticDuplicatePredicate6 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate5.claimedId

def syntheticDuplicatePredicate7 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate6.claimedId

def syntheticDuplicatePredicate8 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate7.claimedId

def syntheticDuplicatePredicate9 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate8.claimedId

def syntheticDuplicatePredicate10 : Binding :=
  syntheticDuplicateBoolean syntheticDuplicatePredicate9.claimedId

def syntheticSharedBindingDependencyLate : Binding :=
  { claimedId :=
      .booleanOp .conjunction syntheticTruth.claimedId syntheticTruth.claimedId
    expression :=
      .booleanOp .conjunction syntheticTruth.claimedId syntheticTruth.claimedId }

def syntheticSharedBindingDependencyRoot : Binding :=
  { claimedId :=
      .booleanOp .conjunction
        syntheticDuplicatePredicate10.claimedId
        syntheticSharedBindingDependencyLate.claimedId
    expression :=
      .booleanOp .conjunction
        syntheticDuplicatePredicate10.claimedId
        syntheticSharedBindingDependencyLate.claimedId }

def syntheticBranch : Branch :=
  { predicate := syntheticPredicate.claimedId
    whenTrue := .terminal acceptTerminal.claimedId
    whenFalse := .terminal rejectTerminal.claimedId }

def syntheticNode : Node :=
  { claimedId :=
      .key syntheticBranch.predicate
        (.terminal acceptTerminal.claimedId)
        (.terminal rejectTerminal.claimedId)
    branch := syntheticBranch }

def syntheticCertificate : Certificate :=
  { version := schemaVersion
    scopeId := syntheticScope
    observationBoundary := observationBoundary
    bindings :=
      [ syntheticBinding .bankInputs
      , syntheticBinding .bankOutputs
      , syntheticBinding .accountInputs
      , syntheticBinding .accountOutputs
      , syntheticBinding .accountInputTokens
      , syntheticBinding .accountOutputTokens
      , syntheticBinding .accountInputBalance
      , syntheticBinding .accountOutputBalance
      , syntheticBinding .attackerPayments
      , syntheticZero
      , syntheticBankSum
      , syntheticAccountInputSum
      , syntheticAccountOutputSum
      , syntheticInputTokenSum
      , syntheticOutputTokenSum
      , syntheticSum
      , syntheticIntegerSumPredicate
      , syntheticOptionEquality
      , syntheticTruth
      , syntheticBoolean
      , syntheticPredicate ]
    nodes := [syntheticNode]
    terminals := [acceptTerminal, rejectTerminal]
    rootReference := 0
    rootIdentity := syntheticNode.claimedId }

def syntheticSharedBindingDependencyBranch : Branch :=
  { predicate := syntheticSharedBindingDependencyRoot.claimedId
    whenTrue := .terminal acceptTerminal.claimedId
    whenFalse := .terminal rejectTerminal.claimedId }

def syntheticSharedBindingDependencyNode : Node :=
  { claimedId :=
      .key syntheticSharedBindingDependencyBranch.predicate
        (.terminal acceptTerminal.claimedId)
        (.terminal rejectTerminal.claimedId)
    branch := syntheticSharedBindingDependencyBranch }

def syntheticSharedBindingDependencyCertificate : Certificate :=
  { syntheticCertificate with
    bindings :=
      syntheticCertificate.bindings ++
        [ syntheticDuplicatePredicate1
        , syntheticDuplicatePredicate2
        , syntheticDuplicatePredicate3
        , syntheticDuplicatePredicate4
        , syntheticDuplicatePredicate5
        , syntheticDuplicatePredicate6
        , syntheticDuplicatePredicate7
        , syntheticDuplicatePredicate8
        , syntheticDuplicatePredicate9
        , syntheticDuplicatePredicate10
        , syntheticSharedBindingDependencyLate
        , syntheticSharedBindingDependencyRoot ]
    nodes := [syntheticSharedBindingDependencyNode]
    rootIdentity := syntheticSharedBindingDependencyNode.claimedId }

def syntheticSharedBindingDependencyClosure : List BindingId :=
  bindingDependencyClosure
    (2 * syntheticSharedBindingDependencyCertificate.bindings.length + 1 + 1)
    syntheticSharedBindingDependencyCertificate.bindings
    [syntheticSharedBindingDependencyRoot.claimedId] []

theorem synthetic_shared_binding_dependency_old_fuel_truncates :
    firstIrrelevantBinding 0 syntheticSharedBindingDependencyCertificate.bindings
        (bindingDependencyClosure
          (syntheticSharedBindingDependencyCertificate.bindings.length +
            syntheticSharedBindingDependencyCertificate.nodes.length + 1)
          syntheticSharedBindingDependencyCertificate.bindings
          [syntheticSharedBindingDependencyRoot.claimedId] []) =
      some 31 := by
  decide

def syntheticNoAttackerSum : Binding :=
  syntheticAdd syntheticOutputTokenSum.claimedId syntheticZero.claimedId

def syntheticNoAttackerIntegerPredicate : Binding :=
  { claimedId :=
     .comparison .equal syntheticNoAttackerSum.claimedId syntheticZero.claimedId
    expression :=
     .comparison .equal syntheticNoAttackerSum.claimedId syntheticZero.claimedId }

def syntheticNoAttackerBoolean : Binding :=
  { claimedId :=
     .booleanOp .conjunction
       syntheticOptionEquality.claimedId syntheticTruth.claimedId
    expression :=
     .booleanOp .conjunction
       syntheticOptionEquality.claimedId syntheticTruth.claimedId }

def syntheticNoAttackerPredicate : Binding :=
  { claimedId :=
     .booleanOp .conjunction
       syntheticNoAttackerBoolean.claimedId
       syntheticNoAttackerIntegerPredicate.claimedId
    expression :=
     .booleanOp .conjunction
       syntheticNoAttackerBoolean.claimedId
       syntheticNoAttackerIntegerPredicate.claimedId }

def syntheticNoAttackerNode : Node :=
  { claimedId :=
     .key syntheticNoAttackerPredicate.claimedId
       (.terminal acceptTerminal.claimedId)
       (.terminal rejectTerminal.claimedId)
    branch :=
     { predicate := syntheticNoAttackerPredicate.claimedId
       whenTrue := .terminal acceptTerminal.claimedId
       whenFalse := .terminal rejectTerminal.claimedId } }

def syntheticUnusedAttackerPayments : Certificate :=
  { syntheticCertificate with
    bindings :=
     [ syntheticBinding .bankInputs
     , syntheticBinding .bankOutputs
     , syntheticBinding .accountInputs
     , syntheticBinding .accountOutputs
     , syntheticBinding .accountInputTokens
     , syntheticBinding .accountOutputTokens
     , syntheticBinding .accountInputBalance
     , syntheticBinding .accountOutputBalance
     , syntheticBinding .attackerPayments
     , syntheticZero
     , syntheticBankSum
     , syntheticAccountInputSum
     , syntheticAccountOutputSum
     , syntheticInputTokenSum
     , syntheticOutputTokenSum
     , syntheticNoAttackerSum
     , syntheticNoAttackerIntegerPredicate
     , syntheticOptionEquality
     , syntheticTruth
     , syntheticNoAttackerBoolean
     , syntheticNoAttackerPredicate ]
    nodes := [syntheticNoAttackerNode]
    rootReference := 0
    rootIdentity := syntheticNoAttackerNode.claimedId }

def syntheticRemovedAttackerPayments : Certificate :=
  { syntheticCertificate with
    bindings :=
      syntheticCertificate.bindings.filter
        (fun binding => binding.claimedId ≠ .observation .attackerPayments) }

def syntheticSwappedOptionEquality : Binding :=
  { claimedId :=
     .optionIntEq .optionIntEq
       (.observation .accountInputBalance)
       (.observation .bankInputs)
    expression :=
     .optionIntEq .optionIntEq
       (.observation .accountInputBalance)
       (.observation .bankInputs) }

def syntheticSwappedBoolean : Binding :=
  { claimedId :=
     .booleanOp .conjunction
       syntheticSwappedOptionEquality.claimedId syntheticTruth.claimedId
    expression :=
     .booleanOp .conjunction
       syntheticSwappedOptionEquality.claimedId syntheticTruth.claimedId }

def syntheticSwappedPredicate : Binding :=
  { claimedId :=
     .booleanOp .conjunction
       syntheticSwappedBoolean.claimedId syntheticIntegerSumPredicate.claimedId
    expression :=
     .booleanOp .conjunction
       syntheticSwappedBoolean.claimedId syntheticIntegerSumPredicate.claimedId }

def syntheticSwappedNode : Node :=
  { claimedId :=
     .key syntheticSwappedPredicate.claimedId
       (.terminal acceptTerminal.claimedId)
       (.terminal rejectTerminal.claimedId)
    branch :=
     { predicate := syntheticSwappedPredicate.claimedId
       whenTrue := .terminal acceptTerminal.claimedId
       whenFalse := .terminal rejectTerminal.claimedId } }

def syntheticSwappedOptionIntegerObservation : Certificate :=
  { syntheticCertificate with
    bindings :=
     [ syntheticBinding .bankInputs
     , syntheticBinding .bankOutputs
     , syntheticBinding .accountInputs
     , syntheticBinding .accountOutputs
     , syntheticBinding .accountInputTokens
     , syntheticBinding .accountOutputTokens
     , syntheticBinding .accountInputBalance
     , syntheticBinding .accountOutputBalance
     , syntheticBinding .attackerPayments
     , syntheticZero
     , syntheticBankSum
     , syntheticAccountInputSum
     , syntheticAccountOutputSum
     , syntheticInputTokenSum
     , syntheticOutputTokenSum
     , syntheticSum
     , syntheticIntegerSumPredicate
     , syntheticSwappedOptionEquality
     , syntheticTruth
     , syntheticSwappedBoolean
     , syntheticSwappedPredicate ]
    nodes := [syntheticSwappedNode]
    rootReference := 0
    rootIdentity := syntheticSwappedNode.claimedId }

def syntheticDecorativeBinding : Binding :=
  { claimedId := .constant (.integer 1)
    expression := .constant (.integer 1) }

def syntheticDecorativeUnusedBinding : Certificate :=
  { syntheticCertificate with
    bindings := syntheticCertificate.bindings ++ [syntheticDecorativeBinding] }

def syntheticStaleBinding : Binding :=
  { syntheticZero with claimedId := .constant (.integer 1) }

def syntheticStaleBindingCertificate : Certificate :=
  { syntheticCertificate with
    bindings := syntheticCertificate.bindings ++ [syntheticStaleBinding] }

def syntheticOptionZero : Binding :=
  { claimedId := .constant (.optionInteger (some 0))
    expression := .constant (.optionInteger (some 0)) }

def syntheticWrongOptionOperation : Binding :=
  { claimedId :=
      .optionIntEq .optionIntEq syntheticOptionZero.claimedId syntheticZero.claimedId
    expression :=
      .optionIntEq .optionIntEq syntheticOptionZero.claimedId syntheticZero.claimedId }

def syntheticWrongOptionOperationCertificate : Certificate :=
  { syntheticCertificate with
    bindings :=
      syntheticCertificate.bindings ++ [syntheticOptionZero, syntheticWrongOptionOperation] }

def syntheticWrongOptionOperationReverse : Binding :=
  { claimedId :=
      .optionIntEq .optionIntEq syntheticZero.claimedId syntheticOptionZero.claimedId
    expression :=
      .optionIntEq .optionIntEq syntheticZero.claimedId syntheticOptionZero.claimedId }

def syntheticWrongOptionOperationReverseCertificate : Certificate :=
  { syntheticCertificate with
    bindings :=
      syntheticCertificate.bindings ++
        [syntheticOptionZero, syntheticWrongOptionOperationReverse] }

def syntheticIntegerOperatorOption : Binding :=
  { claimedId :=
      .integerOp .add syntheticOptionZero.claimedId syntheticZero.claimedId
    expression :=
      .integerOp .add syntheticOptionZero.claimedId syntheticZero.claimedId }

def syntheticIntegerOperatorOptionCertificate : Certificate :=
  { syntheticCertificate with
    bindings :=
      syntheticCertificate.bindings ++ [syntheticOptionZero, syntheticIntegerOperatorOption] }

def syntheticIntegerOperatorOptionReverse : Binding :=
  { claimedId :=
      .integerOp .add syntheticZero.claimedId syntheticOptionZero.claimedId
    expression :=
      .integerOp .add syntheticZero.claimedId syntheticOptionZero.claimedId }

def syntheticIntegerOperatorOptionReverseCertificate : Certificate :=
  { syntheticCertificate with
    bindings :=
      syntheticCertificate.bindings ++
        [syntheticOptionZero, syntheticIntegerOperatorOptionReverse] }

def syntheticOptionPredicateNode : Node :=
  { claimedId :=
      .key (.observation .accountInputBalance)
        (.terminal acceptTerminal.claimedId) (.terminal rejectTerminal.claimedId)
    branch :=
      { predicate := .observation .accountInputBalance
        whenTrue := .terminal acceptTerminal.claimedId
        whenFalse := .terminal rejectTerminal.claimedId } }

def syntheticOptionPredicateCertificate : Certificate :=
  { syntheticCertificate with
    nodes := [syntheticOptionPredicateNode]
    rootIdentity := syntheticOptionPredicateNode.claimedId }

def syntheticObservations (inputBalance outputBalance : Option Int) :
    ObservationEnvironment :=
  fun observation =>
    match observation with
    | .accountInputBalance => inputBalance
    | .accountOutputBalance => outputBalance
    | .bankInputs => (0 : Int)
    | .bankOutputs => (0 : Int)
    | .accountInputs => (0 : Int)
    | .accountOutputs => (0 : Int)
    | .accountInputTokens => (0 : Int)
    | .accountOutputTokens => (0 : Int)
    | .attackerPayments => (0 : Int)

def checkedSyntheticEvaluation (inputBalance outputBalance : Option Int) :
    Option Verdict :=
  match checkCertificate syntheticScope syntheticCertificate with
  | .error _ => none
  | .ok checked => evaluateChecked checked (syntheticObservations inputBalance outputBalance)

def syntheticChildBranch : Branch :=
  { predicate := syntheticTruth.claimedId
    whenTrue := .terminal acceptTerminal.claimedId
    whenFalse := .terminal rejectTerminal.claimedId }

def syntheticChildNode : Node :=
  { claimedId :=
      .key syntheticChildBranch.predicate
        (.terminal acceptTerminal.claimedId)
        (.terminal rejectTerminal.claimedId)
    branch := syntheticChildBranch }

def syntheticRootBranch : Branch :=
  { predicate := syntheticPredicate.claimedId
    whenTrue := .node 0
    whenFalse := .terminal rejectTerminal.claimedId }

def syntheticRootNode : Node :=
  { claimedId :=
      .key syntheticRootBranch.predicate
        syntheticChildNode.claimedId
        (.terminal rejectTerminal.claimedId)
    branch := syntheticRootBranch }

def syntheticTwoNodeCertificate : Certificate :=
  { syntheticCertificate with
    nodes := [syntheticChildNode, syntheticRootNode]
    rootReference := 1
    rootIdentity := syntheticRootNode.claimedId }

def syntheticRewrittenChildNode : Node :=
  { claimedId :=
      .key syntheticChildBranch.predicate
        (.terminal acceptTerminal.claimedId)
        (.terminal acceptTerminal.claimedId)
    branch := { syntheticChildBranch with
      whenFalse := .terminal acceptTerminal.claimedId } }

def syntheticRewrittenRootNode : Node :=
  { claimedId :=
      .key syntheticRootBranch.predicate
        syntheticRewrittenChildNode.claimedId
        (.terminal rejectTerminal.claimedId)
    branch := syntheticRootBranch }

def syntheticTwoNodeStaleRoot : Certificate :=
  { syntheticTwoNodeCertificate with
    nodes := [syntheticRewrittenChildNode, syntheticRewrittenRootNode] }

def syntheticSharedRootBranch : Branch :=
  { predicate := syntheticPredicate.claimedId
    whenTrue := .node 0
    whenFalse := .node 0 }

def syntheticSharedRootNode : Node :=
  { claimedId :=
      .key syntheticSharedRootBranch.predicate
        syntheticChildNode.claimedId
        syntheticChildNode.claimedId
    branch := syntheticSharedRootBranch }

def syntheticSharedChildCertificate : Certificate :=
  { syntheticTwoNodeCertificate with
    nodes := [syntheticChildNode, syntheticSharedRootNode]
    rootIdentity := syntheticSharedRootNode.claimedId }

def syntheticOtherBranch : Branch :=
  { predicate := syntheticBoolean.claimedId
    whenTrue := .terminal acceptTerminal.claimedId
    whenFalse := .terminal rejectTerminal.claimedId }

def syntheticOtherNode : Node :=
  { claimedId :=
      .key syntheticOtherBranch.predicate
        (.terminal acceptTerminal.claimedId)
        (.terminal rejectTerminal.claimedId)
    branch := syntheticOtherBranch }

def syntheticOrderingRootBranch : Branch :=
  { predicate := syntheticPredicate.claimedId
    whenTrue := .node 0
    whenFalse := .node 1 }

def syntheticOrderingRootNode : Node :=
  { claimedId :=
      .key syntheticOrderingRootBranch.predicate
        syntheticChildNode.claimedId
        syntheticOtherNode.claimedId
    branch := syntheticOrderingRootBranch }

def syntheticOrderingCertificate : Certificate :=
  { syntheticTwoNodeCertificate with
    nodes := [syntheticChildNode, syntheticOtherNode, syntheticOrderingRootNode]
    rootReference := 2
    rootIdentity := syntheticOrderingRootNode.claimedId }

def syntheticBadNodeOrder : Certificate :=
  { syntheticOrderingCertificate with
    nodes :=
      [ syntheticOtherNode
      , syntheticChildNode
      , { syntheticOrderingRootNode with
          claimedId :=
            .key syntheticOrderingRootBranch.predicate
              syntheticOtherNode.claimedId
              syntheticChildNode.claimedId } ]
    rootIdentity :=
      .key syntheticOrderingRootBranch.predicate
        syntheticOtherNode.claimedId
        syntheticChildNode.claimedId }

def syntheticIllTypedBinding : Binding :=
  { claimedId :=
      .integerOp .add syntheticTruth.claimedId syntheticZero.claimedId
    expression :=
      .integerOp .add syntheticTruth.claimedId syntheticZero.claimedId }

def syntheticIllTypedOperation : Certificate :=
  { syntheticCertificate with
    bindings := syntheticCertificate.bindings ++ [syntheticIllTypedBinding] }

def syntheticIntegerPredicateNode : Node :=
  { claimedId :=
      .key (.observation .bankInputs)
        (.terminal acceptTerminal.claimedId)
        (.terminal rejectTerminal.claimedId)
    branch := { syntheticBranch with
      predicate := .observation .bankInputs } }

def syntheticIntegerPredicate : Certificate :=
  { syntheticCertificate with
    nodes := [syntheticIntegerPredicateNode]
    rootIdentity := syntheticIntegerPredicateNode.claimedId }

def syntheticBadRoot : Certificate :=
  { syntheticCertificate with
    rootIdentity :=
      .key syntheticBranch.predicate
        (.terminal acceptTerminal.claimedId)
        (.terminal acceptTerminal.claimedId) }

def syntheticBadSchema : Certificate :=
  { syntheticCertificate with version := schemaVersion + 1 }

def syntheticBadScope : Certificate :=
  { syntheticCertificate with scopeId := "wrong-scope" }

def syntheticBadPayload : Certificate :=
  { syntheticCertificate with
    nodes :=
      [{ syntheticNode with
          branch := { syntheticBranch with whenFalse := .terminal acceptTerminal.claimedId } }] }

def syntheticStaleRootAfterLocalRewrite : Certificate :=
  { syntheticCertificate with
    terminals :=
      [{ acceptTerminal with
          claimedId := .key .success "rewritten"
          meaning := "rewritten" }
       , rejectTerminal]
    nodes :=
      [{ claimedId :=
           .key syntheticBranch.predicate
             (.terminal (.key .success "rewritten"))
             (.terminal rejectTerminal.claimedId)
         branch := { syntheticBranch with whenTrue := .terminal (.key .success "rewritten") } }] }

def syntheticMissingObservation : Certificate :=
  { syntheticCertificate with
    observationBoundary := observationBoundary.dropLast }

def syntheticTopologyFailure : Certificate :=
  { syntheticCertificate with
    nodes :=
      [{ syntheticNode with
          branch := { syntheticBranch with whenTrue := .node 0 } }] }

def syntheticDuplicateBinding : Certificate :=
  { syntheticCertificate with
    bindings := syntheticCertificate.bindings ++ [syntheticBinding .bankInputs] }

def syntheticCeilingFailure : Certificate :=
  { syntheticCertificate with
    bindings := List.replicate 129 (syntheticBinding .bankInputs) }

def syntheticNodeCeilingFailure : Certificate :=
  { syntheticCertificate with
    nodes := List.replicate 513 syntheticNode }

def syntheticUnreachableNodeCertificate : Certificate :=
  { syntheticTwoNodeCertificate with
    nodes := [syntheticChildNode, syntheticOtherNode, syntheticRootNode]
    rootReference := 2
    rootIdentity := syntheticRootNode.claimedId }

def validationError (expectedScope : String) (cert : Certificate) : Option CheckError :=
  match validate expectedScope cert with
  | .ok _ => none
  | .error error => some error

theorem synthetic_certificate_valid :
    validationError syntheticScope syntheticCertificate = none := by
  decide

theorem synthetic_shared_child_certificate_valid :
    validationError syntheticScope syntheticSharedChildCertificate = none := by
  decide

set_option maxRecDepth 10000 in
theorem synthetic_shared_binding_dependency_closure_complete :
    firstMissingObservation observationBoundary
        syntheticSharedBindingDependencyClosure = none := by
  decide

theorem synthetic_bad_root_rejected :
    validationError syntheticScope syntheticBadRoot = some .rootIdentity := by
  decide

theorem synthetic_bad_schema_rejected :
    validationError syntheticScope syntheticBadSchema =
      some (.schemaVersion (schemaVersion + 1)) := by
  decide

theorem synthetic_bad_scope_rejected :
    validationError syntheticScope syntheticBadScope = some .scope := by
  decide

theorem synthetic_bad_payload_rejected :
    validationError syntheticScope syntheticBadPayload = some (.nodeIdentity 0) := by
  decide

theorem synthetic_stale_root_rejected :
    validationError syntheticScope syntheticStaleRootAfterLocalRewrite =
      some .rootIdentity := by
  decide

theorem synthetic_missing_observation_rejected :
    validationError syntheticScope syntheticMissingObservation =
      some (.missingObservation .attackerPayments) := by
  decide

theorem synthetic_topology_rejected :
    validationError syntheticScope syntheticTopologyFailure = some (.topology 0) := by
  decide

theorem synthetic_duplicate_binding_rejected :
    validationError syntheticScope syntheticDuplicateBinding =
      some (.duplicateBindingId 21) := by
  decide

set_option maxRecDepth 10000 in
theorem synthetic_binding_ceiling_rejected :
    validationError syntheticScope syntheticCeilingFailure =
      some (.bindingCeiling 129) := by
  decide

set_option maxRecDepth 10000 in
theorem synthetic_node_ceiling_rejected :
    validationError syntheticScope syntheticNodeCeilingFailure =
      some (.nodeCeiling 513) := by
  decide

theorem synthetic_two_node_certificate_valid :
    validationError syntheticScope syntheticTwoNodeCertificate = none := by
  decide

theorem synthetic_two_node_stale_root_rejected :
    validationError syntheticScope syntheticTwoNodeStaleRoot = some .rootIdentity := by
  decide

set_option maxRecDepth 10000 in
theorem synthetic_shared_binding_dependency_certificate_valid :
    validationError syntheticScope syntheticSharedBindingDependencyCertificate = none := by
  decide

theorem synthetic_ill_typed_operation_rejected :
    validationError syntheticScope syntheticIllTypedOperation =
      some (.bindingType 21) := by
  decide

theorem synthetic_integer_predicate_rejected :
    validationError syntheticScope syntheticIntegerPredicate =
      some (.predicateType 0) := by
  decide

theorem synthetic_option_predicate_rejected :
    validationError syntheticScope syntheticOptionPredicateCertificate =
      some (.predicateType 0) := by
  decide

theorem synthetic_unused_attacker_payments_rejected :
    validationError syntheticScope syntheticUnusedAttackerPayments =
      some (.observationDependency .attackerPayments) := by
  decide

theorem synthetic_removed_attacker_payments_rejected :
    validationError syntheticScope syntheticRemovedAttackerPayments =
      some (.bindingReference 14) := by
  decide

theorem synthetic_swapped_option_integer_observation_rejected :
    validationError syntheticScope syntheticSwappedOptionIntegerObservation =
      some (.bindingType 17) := by
  decide

theorem synthetic_decorative_unused_binding_rejected :
    validationError syntheticScope syntheticDecorativeUnusedBinding =
      some (.bindingDependency 21) := by
  decide

theorem synthetic_stale_binding_rejected :
    validationError syntheticScope syntheticStaleBindingCertificate =
      some (.bindingIdentity 21) := by
  decide

theorem synthetic_wrong_option_operation_rejected :
    validationError syntheticScope syntheticWrongOptionOperationCertificate =
      some (.bindingType 22) := by
  decide

theorem synthetic_wrong_option_operation_reverse_rejected :
    validationError syntheticScope syntheticWrongOptionOperationReverseCertificate =
      some (.bindingType 22) := by
  decide

theorem synthetic_integer_operator_option_rejected :
    validationError syntheticScope syntheticIntegerOperatorOptionCertificate =
      some (.bindingType 22) := by
  decide

theorem synthetic_integer_operator_option_reverse_rejected :
    validationError syntheticScope syntheticIntegerOperatorOptionReverseCertificate =
      some (.bindingType 22) := by
  decide

#print axioms checked_evaluator_agrees
#print axioms tableNode_matches_referenceNode
#print axioms lane_b_schema_rows_exact
#print axioms lane_b_vocabulary_and_option_eq_arity_exact
#print axioms synthetic_certificate_valid
#print axioms synthetic_shared_child_certificate_valid
#print axioms synthetic_shared_binding_dependency_old_fuel_truncates
#print axioms synthetic_shared_binding_dependency_closure_complete
#print axioms synthetic_bad_root_rejected
#print axioms synthetic_bad_schema_rejected
#print axioms synthetic_bad_scope_rejected
#print axioms synthetic_bad_payload_rejected
#print axioms synthetic_stale_root_rejected
#print axioms synthetic_missing_observation_rejected
#print axioms synthetic_topology_rejected
#print axioms synthetic_duplicate_binding_rejected
#print axioms synthetic_binding_ceiling_rejected
#print axioms synthetic_node_ceiling_rejected
#print axioms synthetic_two_node_certificate_valid
#print axioms synthetic_two_node_stale_root_rejected
#print axioms synthetic_shared_binding_dependency_certificate_valid
#print axioms synthetic_ill_typed_operation_rejected
#print axioms synthetic_integer_predicate_rejected
#print axioms synthetic_option_predicate_rejected
#print axioms synthetic_unused_attacker_payments_rejected
#print axioms synthetic_removed_attacker_payments_rejected
#print axioms synthetic_swapped_option_integer_observation_rejected
#print axioms synthetic_decorative_unused_binding_rejected
#print axioms synthetic_stale_binding_rejected
#print axioms synthetic_wrong_option_operation_rejected
#print axioms synthetic_wrong_option_operation_reverse_rejected
#print axioms synthetic_integer_operator_option_rejected
#print axioms synthetic_integer_operator_option_reverse_rejected

end Bank09DecisionDag
