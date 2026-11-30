# CardaLog — Detailed Language and Implementation Plan

## 1. Executive definition

**CardaLog** is a typed, finite-relational language for Cardano smart contracts. It combines:

- a Prolog-like rule surface;
- Mercury-like modes and determinism declarations;
- Datalog-like finite relational evaluation and stratified negation;
- explicit Cardano transaction relations;
- proof-labelled derivations and optional compact witnesses;
- a shared on-chain verifier and off-chain query/planning model.

> **Contracts as relations, transactions as proofs.**

CardaLog is not an unrestricted Prolog runtime compiled to UPLC. The on-chain language is a bounded verifier whose search and data domains are statically controlled.

## 2. Motivation

### 2.1 The missing mental model

Many contracts are naturally stated as relations:

- a signer is authorised because they hold a role;
- a role is delegated through a bounded chain;
- a state transition is allowed when a set of facts and invariants hold;
- a payout is permitted because an entitlement relation can be derived;
- a recovery path is valid because deadline and signature facts establish a rule;
- a transaction is acceptable because every consumed state has a corresponding permitted successor.

In scalar languages, these become nested conditionals and collection loops. CardaLog lets the source preserve the policy’s rule structure and produce an explanation of which rule established acceptance.

### 2.2 Intended users

- protocol designers reasoning in rules and state machines;
- formal-methods engineers;
- authorization and governance designers;
- auditors asking “why is this transaction accepted?”;
- off-chain tooling that constructs a candidate witness or transaction from the same rules.

### 2.3 Why existing languages do not make it redundant

Aiken, Plinth, Pebble, and Scalus can implement relational logic, but they present it as functional or host-language code. CardaLog’s product promise is that relations, modes, finite search, proof labels, and explanation are language-level concepts checked by the compiler.

## 3. Design principles

1. Every predicate argument is statically typed.
2. Every callable predicate has declared modes and determinism.
3. On-chain evaluation ranges only over finite, bounded domains.
4. Negation is stratified and called only with ground inputs.
5. Set and bag semantics are explicit.
6. Aggregates have finite input relations and known or guarded bounds.
7. Rule evaluation order is an implementation plan, not source meaning.
8. Proof terms explain derivations but never bypass validation.
9. Off-chain planning may search more broadly, but on-chain code rechecks every witness.
10. Compilation lowers through a Relational Core into the shared CPS→UPLC backend.

## 4. Explicit non-goals

Version 1 excludes:

- cut (`!`);
- `assert`, `retract`, or a dynamic database;
- unrestricted meta-calls such as `call/1` over runtime terms;
- unification of arbitrary cyclic terms;
- unbounded depth-first search;
- unrestricted recursion or term-generating recursion;
- unsafe negation-as-failure over unbound variables;
- impure predicates;
- order-dependent rule semantics;
- hidden global facts;
- trusting a proof object merely because it is present in a redeemer;
- a general interactive Prolog implementation on-chain.

## 5. Semantic model

### 5.1 Extensional and intensional relations

- **Extensional relations** are finite facts supplied by the decoded datum, redeemer, parameters, and ScriptContext.
- **Intensional relations** are facts derived by rules.

Example extensional transaction relations:

```text
input(Context, InputIndex, OutputRef, Address, Value, Datum)
reference_input(Context, InputIndex, OutputRef, Address, Value, Datum)
output(Context, OutputIndex, Address, Value, Datum)
signatory(Context, PaymentKeyHash)
mint(Context, AssetId, Quantity)
withdrawal(Context, Credential, Lovelace)
certificate(Context, CertificateIndex, Certificate)
vote(Context, Voter, GovernanceActionId, Vote)
proposal(Context, ProposalIndex, Proposal)
validity_lower(Context, Bound)
validity_upper(Context, Bound)
```

The implementation may expose higher-level typed views rather than one flat relation, but their logical meaning must be finite and versioned.

### 5.2 Closed-world policy

Within a declared relation and evaluation stratum, facts not derivable are absent. This closed-world assumption is safe only because:

- the relation’s source and domain are explicit;
- negation is stratified;
- variables in negated goals are ground;
- malformed or undecoded context data causes validator rejection, not silent fact omission.

### 5.3 Rule meaning

A rule:

```prolog
authorized(recover, D, C, Proof) :-
    signed_by(C, D.recovery),
    starts_at_or_after(C.validity, D.deadline),
    Proof = recovery_after_deadline(D.recovery, D.deadline).
```

means `authorized(...)` holds when all body goals hold. Source goal order may guide diagnostics but must not change declarative meaning. The compiler chooses an evaluation order consistent with modes and cost.

Refinement for aggregates and negation (user decision 2026-11-23, ADDENDUM 11): an aggregate grouping variable or negation argument that is shared with the rest of the clause must already be bound at that goal. Goal order never silently changes meaning, so a variable bound only by a later goal is a located compile error (`CLOG-E3103`) at the variable occurrence in the aggregate/negation, naming the variable, the aggregate/negation, and the later binding goal — e.g. `` `K` is grouped by `count/2` here but bound only later by `tx_output/2`; move the binding goal before the aggregate ``. The author writes the binding goal first (`tx_output(K, _), count(q(K, _), N)` counts per key and compiles). A variable shared with later goals but never bound by any positive goal is the exception: it keeps main's behaviour and each aggregate reads it as local to its inner goal (the Prolog aggregate_all reading, controller ruling 2026-11-24). Variables that occur only inside the aggregate or negation are local and unaffected.

Refinement for wildcard actuals (user decision 2026-11-23, ADDENDUM 13(2)): a `_` actual at a call is a fresh anonymous variable inside the callee. `go :- p(_)` means `go :- p(W)` for a fresh `W`, and the callee body joins on that one variable; each `_` occurrence is its own variable, so `p(_, _)` means `p(W1, W2)`. A callee that joins an `Out` head variable two or more times (e.g. `p(M) :- tx_output(M, 5), tx_output(M, 6)`) therefore rejects any ledger where no single key satisfies every joined goal — exactly like the named-fresh caller.

A bodyless clause whose head arguments are all ground literals (integer, string, atom, or single-argument `pkh/1` over a literal) is a fact, not a rule with an empty body: it is accepted and evaluates to its literal value. A bodyless clause over anything else is a rule with an empty body, and its head patterns walk like a rule head.

## 6. Types and data declarations

### 6.1 Primitive and Cardano types

CardaLog shares the nominal catalogue in document 05. Type names use lower snake case in the working syntax:

```text
integer, natural, bool, bytes, data
posix_time, interval
payment_key_hash, script_hash, credential
output_ref, policy_id, asset_name, asset_id, value
spending_context<D, R>, minting_context<R>, ...
```

### 6.2 Algebraic data

```prolog
data vault_datum = vault_datum {
  owner    : payment_key_hash,
  recovery : payment_key_hash,
  deadline : posix_time
} deriving plutus_data.

data vault_action = normal | recover deriving plutus_data.

data auth_proof =
    owner_signature(payment_key_hash)
  | recovery_after_deadline(payment_key_hash, posix_time).
```

`deriving plutus_data` requires a schema lock and stable constructor tags.

### 6.3 Bounded collections

```prolog
type signer_set = set<payment_key_hash, max 16>.
type role_edges = bag<role_edge, max 64>.
```

`set` deduplicates/rejects duplicates according to schema policy. `bag` preserves multiplicity and row identity.

## 7. Predicate declarations, modes, and determinism

### 7.1 Working syntax

```prolog
pred authorized(
  vault_action::in,
  vault_datum::in,
  spending_context<vault_datum, vault_action>::in,
  auth_proof::out
) is semidet.
```

Modes:

```text
in       argument must be ground on call
out      argument is produced and ground on success
inout    ground input, possibly transformed output; excluded in v1 unless needed
```

Determinism categories:

```text
det      exactly one solution and cannot fail
semidet  zero or one solution
multi    one or more solutions
nondet   zero or more solutions
```

On-chain validator entry predicates must be `semidet` or `det`. `multi`/`nondet` are allowed inside a finite aggregate or off-chain query; raw enumeration into control flow requires a compiler-selected finite plan.

### 7.2 Mode checking

The compiler constructs a variable-binding graph. It rejects:

- reading an unbound variable in a builtin requiring `in`;
- negating a goal with unbound variables;
- a helper-clause head variable that no positive body literal binds
  (range restriction, user decisions 2026-11-17/18 ADDENDUM 6(5-6); located
  `CLOG-E3103` naming the variable and clause with a fix suggestion:
  bodyless `same(X, X).` refuses too, write `A = B` at the call site;
  otherwise bind the variable with a positive body literal;
  `In`-declared head positions are caller-supplied and exempt);
- ambiguous output modes;
- a declared `det` predicate that can fail or produce multiple results;
- a `semidet` predicate with duplicate derivations unless proof identity is intentionally a bag.

### 7.3 Determinism and duplicate proofs

Logical truth and proof multiplicity are different. A semidet predicate may have multiple derivations of the same proposition. The compiler must either:

- prove uniqueness;
- deduplicate by proposition identity;
- require `multi`/`nondet`;
- or reject the declaration.

This prevents accidental budget blowups from duplicate derivations.

## 8. Relations, sets, bags, and row identity

### 8.1 Default relation semantics

Working proposal: declared logical predicates have set semantics by default. Transaction-source relations with meaningful duplicate rows expose a stable row identifier such as input/output index.

Example:

```prolog
output(Ctx, Index, Address, Value, Datum)
```

Two identical outputs remain distinct because `Index` differs.

### 8.2 Explicit bags

Use bags when multiplicity is the subject of a rule:

```prolog
bag relation payment_obligation(recipient, asset, quantity) max 64.
```

Aggregates over bags count duplicates. Converting a bag to a set requires `distinct` and has explicit cost.

### 8.3 Ordering

Logical relation semantics are unordered. Operations that require transaction order use the explicit index field and compare it. Rule source order does not imply row order.

## 9. Negation

### 9.1 Stratified negation

```prolog
can_close(State, Ctx) :-
    terminal(State),
    not outstanding_obligation(State, Ctx).
```

Accepted only when:

- `State` and `Ctx` are ground at the negated call;
- `outstanding_obligation` is in a lower stratum;
- there is no cycle through negation;
- the relation is finite.

### 9.2 No general negation-as-failure

The compiler explains rejection:

```text
CLOG-E2201 negated goal `member(Role, Delegation)` has unbound variable Role.
Bind Role before negation or express the rule as a finite anti-join.
```

## 10. Aggregates

Working forms:

```prolog
Count = count { Signer |
  required_signer(Datum, Signer),
  signed_by(Ctx, Signer)
}.

Paid = value_sum { V |
  output(Ctx, _, Address, V, _),
  payment_credential(Address, Recipient)
}.

AllCovered = all { covers(Paid, Due) |
  obligation(Recipient, Due),
  paid_to(Ctx, Recipient, Paid)
}.
```

Supported version-1 aggregates:

- `count`;
- `sum` for integers/naturals/lovelace;
- `value_sum`;
- `min`/`max` over non-empty bounded relation, returning `option` otherwise;
- `all` and `any`;
- `collect_set` and `collect_bag` only with declared maximum.

Each aggregate records the source relation bound and selected plan.

## 11. Recursion and finite closure

### 11.1 Version-1 on-chain policy

No unrestricted user recursion. Support may include one explicit bounded closure form:

```prolog
reachable_role(User, Role) within 8 :-
    direct_role(User, Role).

reachable_role(User, Role) within 8 :-
    delegates(Parent, Role),
    reachable_role(User, Parent) within 7.
```

A cleaner language form may be:

```prolog
closure role_reachable max_depth 8 over delegates/2.
```

The compiler lowers this to bounded iteration over a finite domain and rejects cycles that exceed the bound.

### 11.2 Off-chain policy

The planner/interpreter may run Datalog fixed-point evaluation over explicitly bounded input databases. It still rejects term-generating functions and unbounded domains.

## 12. Proofs, explanations, and witnesses

### 12.1 Derivation proof

A proof term labels why a predicate held:

```prolog
data auth_proof =
    owner_signature(payment_key_hash)
  | recovery_after_deadline(payment_key_hash, posix_time).
```

It may be:

- constructed in the host interpreter for explanation;
- retained in debug compilation;
- erased from optimized on-chain code if not used;
- hashed or summarized in test artifacts.

### 12.2 On-chain witness

A witness is data supplied in parameters or redeemer to reduce search, for example output indices or a delegation path. It is never trusted. Rules check every edge and index against the transaction/context.

```prolog
data payout_witness = payout_witness {
  output_indices : list<natural, max 64>
} deriving plutus_data.
```

### 12.3 Proof-carrying redeemer policy

The source must distinguish:

- `proof` — compiler/interpreter derivation;
- `witness` — untrusted input checked by rules.

Calling an untrusted witness a proof would encourage unsafe reasoning.

## 13. Validator syntax

Working form:

```prolog
validator spend_vault(
  Datum : vault_datum,
  Action : vault_action,
  Ctx : spending_context<vault_datum, vault_action>
) succeeds_with Proof :-
    authorized(Action, Datum, Ctx, Proof).
```

A validator succeeds when the body has at least one valid derivation. If multiple proof derivations are possible, the entry declaration must state whether they are deduplicated or require deterministic proof selection.

Other purposes:

```prolog
validator mint_ticket(Action : mint_action,
                      Ctx : minting_context<mint_action>) :- ... .
validator certify(...) :- ... .
validator reward(...) :- ... .
validator vote(...) :- ... .
validator propose(...) :- ... .
```

## 14. Example 1 — recovery vault

```prolog
module examples.recovery_vault.

data vault_datum = vault_datum {
  owner    : payment_key_hash,
  recovery : payment_key_hash,
  deadline : posix_time
} deriving plutus_data.

data vault_action = normal | recover deriving plutus_data.

data auth_proof =
    owner_signature(payment_key_hash)
  | recovery_after_deadline(payment_key_hash, posix_time).

pred authorized(
  vault_action::in,
  vault_datum::in,
  spending_context<vault_datum, vault_action>::in,
  auth_proof::out
) is semidet.

authorized(normal, D, C, owner_signature(D.owner)) :-
    signed_by(C.tx, D.owner).

authorized(recover, D, C,
           recovery_after_deadline(D.recovery, D.deadline)) :-
    signed_by(C.tx, D.recovery),
    starts_at_or_after(C.validity, D.deadline).

validator spend_vault(
  D : vault_datum,
  A : vault_action,
  C : spending_context<vault_datum, vault_action>
) succeeds_with Proof :-
    authorized(A, D, C, Proof).
```

Example explanation:

```text
spend_vault succeeded through rule authorized/4 clause 2.
Facts used:
  transaction is signed by recovery key 8f…2a;
  validity lower bound 1_800_000_000 is at or after deadline 1_799_999_000.
Proof:
  recovery_after_deadline(8f…2a, 1_799_999_000)
```

## 15. Example 2 — threshold treasury using an aggregate

```prolog
module examples.threshold_treasury.

type signer_set = set<payment_key_hash, max 16>.

data treasury_datum = treasury_datum {
  signers   : signer_set,
  threshold : range<1, 16>
} deriving plutus_data.

data treasury_action = spend deriving plutus_data.

pred authorised_signature(
  treasury_datum::in,
  spending_context<treasury_datum, treasury_action>::in,
  payment_key_hash::out
) is nondet.

authorised_signature(D, C, Signer) :-
    set_member(D.signers, Signer),
    signed_by(C.tx, Signer).

pred threshold_met(
  treasury_datum::in,
  spending_context<treasury_datum, treasury_action>::in,
  natural::out
) is semidet.

threshold_met(D, C, Count) :-
    D.threshold =< set_size(D.signers),
    Count = count { Signer | authorised_signature(D, C, Signer) },
    Count >= D.threshold.

validator spend_treasury(
  D : treasury_datum,
  spend : treasury_action,
  C : spending_context<treasury_datum, treasury_action>
) succeeds_with threshold_proof(Count) :-
    threshold_met(D, C, Count).
```

The set type prevents duplicate configured signers. The aggregate relation returns each signer once.

## 16. Example 3 — escrow

```prolog
module examples.escrow.

data escrow_datum = escrow_datum {
  buyer        : payment_key_hash,
  seller       : payment_key_hash,
  arbiter      : payment_key_hash,
  deadline     : posix_time,
  locked_value : value
} deriving plutus_data.

data escrow_action =
    release
  | refund
  | resolve_to_seller
  | resolve_to_buyer
  deriving plutus_data.

data escrow_proof =
    buyer_released(value)
  | buyer_refunded_after_deadline(value)
  | arbiter_awarded_seller(value)
  | arbiter_awarded_buyer(value).

pred escrow_authorized(
  escrow_action::in,
  escrow_datum::in,
  spending_context<escrow_datum, escrow_action>::in,
  escrow_proof::out
) is semidet.

escrow_authorized(release, D, C, buyer_released(Paid)) :-
    signed_by(C.tx, D.buyer),
    paid_to(C.tx, payment_key(D.seller), Paid),
    covers(Paid, D.locked_value).

escrow_authorized(refund, D, C,
                  buyer_refunded_after_deadline(Paid)) :-
    starts_at_or_after(C.validity, D.deadline),
    signed_by(C.tx, D.buyer),
    paid_to(C.tx, payment_key(D.buyer), Paid),
    covers(Paid, D.locked_value).

escrow_authorized(resolve_to_seller, D, C,
                  arbiter_awarded_seller(Paid)) :-
    signed_by(C.tx, D.arbiter),
    paid_to(C.tx, payment_key(D.seller), Paid),
    covers(Paid, D.locked_value).

escrow_authorized(resolve_to_buyer, D, C,
                  arbiter_awarded_buyer(Paid)) :-
    signed_by(C.tx, D.arbiter),
    paid_to(C.tx, payment_key(D.buyer), Paid),
    covers(Paid, D.locked_value).

validator spend_escrow(D : escrow_datum,
                       A : escrow_action,
                       C : spending_context<escrow_datum, escrow_action>)
  succeeds_with Proof :-
    escrow_authorized(A, D, C, Proof).
```

A production version must add exact value-flow and fee rules. The example pins relational syntax and explanation.

## 17. Example 4 — bounded delegation witness

```prolog
data delegation_edge = edge {
  from : payment_key_hash,
  to   : payment_key_hash
} deriving plutus_data.

data delegation_witness = path {
  edges : list<delegation_edge, max 8>
} deriving plutus_data.

pred valid_path(
  payment_key_hash::in,
  payment_key_hash::in,
  delegation_witness::in,
  tx_info::in
) is semidet.

valid_path(From, To, path([]), _) :-
    From = To.

valid_path(From, To, path([edge(From, Next) | Rest]), Tx) :-
    delegation_authorized_by_transaction(Tx, From, Next),
    valid_path(Next, To, path(Rest), Tx).
```

The recursion is accepted only because the witness list has maximum length 8 and decreases structurally. The compiler may initially desugar this through a trusted bounded fold rather than support general recursive syntax.

## 18. Off-chain query and planner mode

### 18.1 Query

```text
cardalog query policy.clog \
  --facts transaction.json \
  'authorized(Action, Datum, Context, Proof)'
```

Produces all bounded solutions and derivations.

### 18.2 Planner

A planner may solve for selected `out` arguments such as:

- which signer set satisfies a threshold;
- which output indices witness a payout;
- which redeemer action is legal;
- which continuation datum satisfies a state transition.

Planner constraints:

- explicit finite domains;
- deterministic seed/order for reproducibility;
- cost objective stated separately from logical validity;
- generated transaction/witness always revalidated by compiled on-chain code;
- no claim that a planner-found transaction is globally optimal unless the optimization problem and proof are explicit.

## 19. Relational Core

Suggested nodes:

```ocaml
type relation_id
type variable_id
type term = Var of variable_id | Const of value | Construct of ctor * term list

type goal =
  | Call of predicate_id * term list
  | Kernel of Cardano_relation.t * term list
  | Unify of term * term
  | Compare of compare_op * term * term
  | Negate of stratum * goal
  | Aggregate of aggregate_spec
  | Let of variable_id * expression

type rule = {
  head : atom;
  body : goal list;
  modes : mode list;
  determinism : determinism;
  bound : Cardinality.t;
  proof_ctor : ctor option;
}

type planned_rule = {
  rule : rule;
  join_order : goal array;
  indices : index_plan list;
  cost : Symbolic_cost.t;
}
```

## 20. Static analyses

1. type checking;
2. mode checking and groundness;
3. determinism inference/verification;
4. dependency graph and stratification;
5. finite-domain/cardinality analysis;
6. recursion/termination checking;
7. duplicate-derivation analysis;
8. aggregate totality;
9. witness validation coverage;
10. cost and join-plan selection;
11. exhaustiveness of validator result;
12. dead rule and unreachable clause diagnostics.

## 21. Lowering to CPS

### 21.1 Non-recursive rules

- compile extensional relations to bounded list/table views;
- select a join order based on modes and cardinality;
- lower filters to shared kernel predicates;
- lower existential success to short-circuit folds where proof identity is irrelevant;
- lower proof construction to local values, erasing when unused;
- lower semidet success/failure to continuations;
- lower aggregates to bounded folds.

### 21.2 Indexes

On-chain indexes are not magical hash maps. The planner can use:

- transaction indices already present;
- keyed datum structures;
- sorted bounded lists;
- redeemer witness indices;
- compiler-generated scans.

Every index plan must correspond to actual Data/transaction evidence and have a cost model.

### 21.3 No generic Prolog engine

The compiler should specialise each rule set into direct CPS. Shipping a term interpreter, trail, choicepoint stack, or dynamic unifier on-chain is contrary to the design.

## 22. Audit and explanation artifacts

CardaLog emits:

- predicate signatures, modes, and determinism;
- relation schemas and set/bag identity;
- dependency and stratum graph;
- finite-domain evidence;
- selected join plan per clause;
- symbolic cost per validator path;
- proof/explanation templates;
- witness fields and the checks that validate each field;
- source map from specialised CPS/UPLC back to rule literals.

## 23. Diagnostics

```text
CLOG-E1003 variable Role is not ground before call to signed_by/2
CLOG-E1208 predicate authorised/4 declared semidet but two distinct proof solutions are possible
CLOG-E2104 recursion in delegated/3 has no checked decreasing bound
CLOG-E2201 negation depends on the same stratum through a cycle
CLOG-E2307 aggregate input cardinality is unbounded
CLOG-E2402 bag-to-set conversion requires explicit distinct
CLOG-E3103 head variable `X` of clause `pm/1` is not bound by a positive body literal
CLOG-E3105 witness field output_index is accepted but never checked against transaction outputs
CLOG-W4001 rule literal order is expensive; compiler selected a different join order
```

## 24. Testing strategy

### Parser/type/mode

- syntax and formatter goldens;
- type errors;
- unbound variables;
- determinism mismatches;
- set/bag duplicates;
- stratification;
- bounded recursion;
- aggregate emptiness and bounds.

### Reference semantics

- small finite relational interpreter;
- exhaustive enumeration for tiny domains;
- compare declarative results with planned execution;
- proof derivation snapshots;
- witness tampering negative tests.

### Compiled semantics

- RelCore interpreter vs CPS/UPLC;
- multiple join plans produce same solutions;
- O0–O3 differential;
- cost regressions by cardinality;
- malformed context/schema rejection;
- all six purposes.

## 25. Implementation work packages

### CLOG-0 — finite relation interpreter

- types, facts, non-recursive rules, semidet validators;
- host interpreter and explanation tree;
- recovery vault.

### CLOG-1 — modes and determinism

- groundness checker;
- `det`/`semidet`/`nondet`;
- duplicate derivation diagnostics.

### CLOG-2 — RelCore and CPS MVP

- extensional context relations;
- specialised lowering;
- recovery vault compiled to UPLC.

### CLOG-3 — aggregates and bags

- threshold treasury;
- `count`, `value_sum`, `all`, `any`;
- cardinality/cost report.

### CLOG-4 — stratified negation and witnesses

- anti-joins;
- witness schema/check coverage;
- escrow and payout examples.

### CLOG-5 — bounded recursion / closure

- one rigorously limited form;
- delegation fixture;
- termination evidence.

### CLOG-6 — planner and tooling

- query CLI;
- transaction/witness planning for bounded examples;
- LSP, rule graph, explanation UI.

### CLOG-7 — audit preview

- semantics specification;
- external Datalog/Mercury and Cardano review;
- fuzzing and proof/witness adversarial corpus.

## 26. Release acceptance criteria

- no dynamic database or generic on-chain Prolog interpreter;
- every on-chain rule set has finite-domain evidence;
- all negation is stratified and ground;
- modes/determinism checked;
- planner outputs are fully revalidated;
- proof and witness are distinct in language and artifacts;
- compiled results match finite reference interpreter;
- cost report includes join plans and cardinalities;
- professional formatter, LSP, explanation, and diagnostics;
- external review agrees the relational model adds value over scalar code.

## 27. Main risks

| Risk | Mitigation |
|---|---|
| “Prolog” expectation of unrestricted search | Branding/docs emphasise finite relational verifier; hard compiler errors. |
| Join explosion | Cardinality analysis, modes, indexes/witnesses, cost gates. |
| Duplicate derivations change cost or proof | Set/bag semantics and determinism analysis. |
| Planner mistaken for trusted proof | Mandatory on-chain revalidation and terminology distinction. |
| Relation abstraction hides transaction identity | Stable input/output indices and explicit bags. |
| CPS backend poorly suited to joins | Specialised RelCore plans and early benchmark spike. |

## 28. Open design questions

1. Exact syntax: Prolog punctuation versus a more keyword-led form.
2. Whether proof terms are first-class source values or explanation annotations.
3. Whether `nondet` is allowed in on-chain helper predicates outside aggregates.
4. Initial recursion policy: none, bounded witness recursion, or finite closure operator.
5. Whether rule source order has any diagnostic meaning.
6. How schemas expose transaction relations without creating excessive decoding.
7. Whether an off-chain planner belongs in the same executable or a separate package.
8. How much join-plan stability is part of reproducible artifact review.
