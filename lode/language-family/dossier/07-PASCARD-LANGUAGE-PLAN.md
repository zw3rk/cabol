# PasCard — Detailed Language and Implementation Plan

## 1. Executive definition

**PasCard** is a Pascal-inspired, audit-first language for Cardano validators. It combines Pascal’s explicit structure, nominal typing, records, variants, and readable block syntax with Cardano-native concepts such as script purpose, datum, redeemer, validity intervals, transaction evidence, continuing outputs, and multi-asset values.

> **PasCard: contracts that look like specifications, behave like programs, and audit like financial controls.**

PasCard is not a port of ISO Pascal and not a general-purpose language. Its imperative appearance is a disciplined source model for a pure validator.

## 2. Motivation

### 2.1 The gap

Aiken provides a strong modern functional language. Plinth provides a Haskell-based reference path. Pebble and Scalus serve other ecosystems. PasCard targets a narrower need:

- code whose control structure is immediately visible to auditors;
- explicit nominal types and boundary schemas;
- purpose-specific validator interfaces;
- low tolerance for implicit conversion or inference surprises;
- source that can be read as an executable policy document;
- diagnostics that name Cardano concepts rather than compiler internals.

### 2.2 Why Pascal heritage helps

Useful inherited ideas:

- `unit`, `interface`, and `implementation` separation;
- named types and explicit signatures;
- records, variants, enumerations, subranges, and sets;
- `begin ... end` block structure;
- `case` and structured loops;
- clear assignment syntax;
- compile-time checking as part of the language identity.

Ideas deliberately rejected:

- pointers and manual memory;
- files and interactive I/O;
- unrestricted recursion;
- global mutable state;
- implementation-defined integer widths;
- variant records with unsafe unchecked tags;
- exceptions as non-local control flow;
- object/class runtimes;
- hidden conversion between nominal ledger types.

## 3. Design goals

1. A validator’s purpose and boundary types are visible in its declaration.
2. Data ABI is explicit and locked.
3. Every control path ends in `accept` or `reject`, directly or by a total function result.
4. Time policy uses intervals, never a fictitious current clock.
5. Loops are bounded and costed.
6. Pattern matching is exhaustive unless an explicit rejecting fallback is present.
7. Local mutation is compiled through SSA/CPS and cannot represent ledger mutation.
8. Error codes and source clauses survive into artifacts and maps.
9. Generated UPLC uses the shared backend and semantic kernel.
10. The language is readable without knowing Haskell or lambda calculus.

## 4. Non-goals

- complete Pascal compatibility;
- off-chain wallet and transaction application programming in version 1;
- implicit conversion from `ByteString` to hashes or credentials;
- arbitrary metaprogramming or macros;
- unbounded generic containers;
- user-defined operator precedence in version 1;
- proving every source program correct by construction;
- Midnight compilation in the initial release.

## 5. Source files and modules

Suggested extensions:

```text
.pascard       source unit
.pasci         generated interface summary, optional
.schema.lock   ABI lock
```

A source unit has:

```pascal
unit Qualified.Name;

target Cardano.PlutusV3;

interface

uses Cardano.Contexts, Cardano.Value;

{ public types, constants, and validator signatures }

implementation

{ private helpers and validator bodies }

end.
```

### 5.1 Module rules

- one unit per file in version 1;
- qualified names use `.`;
- imports are explicit and content-hash locked by the package layer;
- cyclic value imports are forbidden;
- type-only cycles may be considered later but are not required for version 1;
- no source inclusion or textual macro system;
- public ABI types are emitted to the schema lock.

## 6. Lexical design

### 6.1 Case

Working proposal: keywords are case-insensitive; identifiers preserve spelling but compare case-sensitively or case-insensitively only after a deliberate decision. For audit consistency, the formatter uses lowercase keywords and source-chosen identifier casing.

Open decision: classic Pascal is case-insensitive, but case-sensitive identifiers reduce cross-language and tool ambiguity. Prototype both diagnostics before freezing.

### 6.2 Comments

```pascal
{ block comment }
(* nested block comment if supported *)
// line comment
```

The formatter should choose one canonical block form while accepting the others.

### 6.3 Literals

```text
42
-7
0xdeadbeef
b"raw bytes"
"diagnostic text"
true
false
```

`Text` is compile-time/trace data unless a schema explicitly uses a byte encoding. No locale-dependent numeric format.

## 7. Working grammar sketch

This is an implementable design target, not yet a frozen standard.

```ebnf
unit          = "unit" qualified_name ";"
                target_clause
                "interface" interface_decl*
                "implementation" implementation_decl*
                "end" "." ;

target_clause = "target" "Cardano.PlutusV3" ";" ;

interface_decl = uses_clause
               | const_section
               | type_section
               | function_signature
               | validator_signature ;

type_decl      = identifier "=" type_expr ";" ;

type_expr      = primitive_type
               | named_type
               | data_record
               | data_variant
               | record_type
               | enum_type
               | subrange_type
               | bounded_list_type
               | bounded_set_type
               | option_type ;

validator_signature = "validator" identifier
                      "on" purpose "(" type_list ")" ";" ;

validator_body = "validator" identifier
                 "on" purpose "(" identifier_list ")"
                 block ";" ;

block          = "begin" statement* "end" ;

statement      = assignment
               | if_statement
               | case_statement
               | for_statement
               | require_statement
               | accept_statement
               | reject_statement
               | local_declaration
               | expression_statement ;
```

## 8. Type system

### 8.1 General properties

- static;
- nominal for named records, variants, ledger hashes, credentials, and boundary types;
- no implicit narrowing;
- no implicit bytes/hash interchange;
- local type inference allowed only where the declared type is unambiguous;
- exhaustive variant matching;
- definite assignment before use;
- immutable parameters;
- mutable locals permitted but lowered to SSA.

### 8.2 Primitive types

```pascal
Integer
Natural
Bool
ByteString
Text
Unit
Data
```

`Integer` maps to Plutus arbitrary-precision integer. `Natural` is checked to be non-negative on decode and construction.

### 8.3 Cardano nominal types

```pascal
PosixTime
TxId
OutputRef
PolicyId
AssetName
AssetId
Quantity
Lovelace
Value
PaymentKeyHash
ScriptHash
Credential
Address
DatumHash
TxInput
TxOutput
TxInfo
```

### 8.4 Records

Internal record:

```pascal
type
  Totals = record
    Paid   : Value;
    Count  : Natural;
  end;
```

Boundary record with Data encoding:

```pascal
type
  VestingDatum = data record
    Beneficiary : PaymentKeyHash;
    Refunder    : PaymentKeyHash;
    Deadline    : PosixTime;
  end;
```

`data record` requires an ABI constructor tag. The compiler may default to tag 0 only while generating an explicit lock; changing declaration order without lock migration is an ABI error.

### 8.5 Variants

```pascal
type
  VestingAction = data variant
    Claim;
    Refund;
  end;
```

Variant payloads:

```pascal
type
  EscrowAction = data variant
    Release;
    Refund;
    ResolveToSeller(Arbiter : PaymentKeyHash);
    ResolveToBuyer(Arbiter : PaymentKeyHash);
  end;
```

The payload field label participates in schema documentation, not only type checking.

### 8.6 Enumerations and subranges

```pascal
type
  Role = (Buyer, Seller, Arbiter);
  Threshold = 1..16;
```

A subrange decoder rejects values outside the range.

### 8.7 Bounded collections

```pascal
type
  SignerSet = set of PaymentKeyHash max 16;
  Payouts   = list of Payout max 64;
```

Semantics:

- the collection carries a runtime length;
- construction and decoding enforce the maximum;
- a set enforces uniqueness by semantic equality;
- iteration over a bounded collection is accepted by the cost checker;
- unbounded `list of T` is allowed only for opaque pass-through Data or operations whose protocol-derived bound is accepted by policy.

## 9. Expressions

### 9.1 Operators

```text
+ - * div mod
= <> < <= > >=
and or xor not
in
```

Operator availability is type-specific. `Value` supports `+`, `-`, `=`, `<>`, and named `covers`; it does not inherit integer ordering.

### 9.2 Field and method-like access

```pascal
Datum.Deadline
Context.Tx.Signatories
Context.Tx.SignedBy(Datum.Beneficiary)
Context.Validity.StartsAtOrAfter(Datum.Deadline)
```

Method-like syntax is resolved to pure shared-kernel functions; it has no object dispatch.

### 9.3 Partial operations

Lookup returns `Option<T>`:

```pascal
case FindOutput(Context.Tx, Ref) of
  Some(Output): ...
  None: reject(2101, 'required output not found');
end;
```

A `Get` function that silently fails or returns an arbitrary default is forbidden.

## 10. Statements and control flow

### 10.1 Assignment

```pascal
Paid := Paid + Output.Value;
```

Assignment is local rebinding. The compiler converts it to SSA/PasCore and then CPS. Assignment to datum, redeemer, context, imported values, or fields of immutable parameters is illegal.

### 10.2 `if`

```pascal
if Condition then
begin
  ...
end
else
begin
  ...
end;
```

### 10.3 `case`

```pascal
case Action of
  Claim: ...
  Refund: ...
end;
```

Data variants require exhaustive cases. An explicit `otherwise reject(...)` may handle forward-compatible raw enums where allowed.

### 10.4 `require`

```pascal
require Context.Tx.SignedBy(Datum.Beneficiary)
  otherwise reject(1002, 'beneficiary signature missing');
```

The condition is evaluated once. Reject code must be compile-time constant; message must be compile-time text.

### 10.5 Accept/reject

```pascal
accept;
reject(1001, 'claim interval begins before deadline');
```

Code following unconditional accept/reject is unreachable and diagnosed.

### 10.6 Bounded loops

```pascal
for Output in Context.Tx.Outputs bounded by 64 do
begin
  ...
end;
```

Semantics insert or prove `Count(Outputs) <= 64`. Alternative fixed-range loop:

```pascal
for I := 0 to Signers.Count - 1 do
begin
  ...
end;
```

The range checker must prove finite iteration and detect underflow hazards.

`while` is not in version 1 unless it requires a syntactic decreasing measure and bound. Prefer bounded `for` and collection folds.

## 11. Functions and procedures

### 11.1 Pure functions

```pascal
function PaidTo(const Tx : TxInfo;
                const Recipient : Credential) : Value;
var
  Result : Value;
  Output : TxOutput;
begin
  Result := Value.Zero;
  for Output in Tx.Outputs bounded by 64 do
  begin
    if Output.Address.PaymentCredential = Recipient then
      Result := Result + Output.Value;
  end;
  return Result;
end;
```

### 11.2 Procedures

Procedures may be supported only as syntactic sugar for local state transformation. They cannot perform I/O, mutate globals, or hide accept/reject unless their signature declares the terminating effect.

Safer version-1 choice: pure functions plus validator statements; no general procedures.

### 11.3 Recursion

- no unrestricted recursion in version 1;
- structurally recursive functions over a bounded ADT may be considered after a termination checker exists;
- standard library recursion is trusted only through tested compiler primitives and cost bounds.

## 12. Validator declarations

### 12.1 Spending

```pascal
validator SpendVesting
  on Spending(VestingDatum; VestingAction);
```

Implementation parameters are bound in the declared order:

```pascal
validator SpendVesting
  on Spending(Datum; Action; Context)
begin
  ...
end;
```

The compiler supplies `Context : SpendingContext<VestingDatum, VestingAction>` and decodes datum/redeemer using the schema lock.

### 12.2 Minting

```pascal
validator MintTicket
  on Minting(MintAction);
```

Context exposes `OwnPolicyId` and no fake datum.

### 12.3 Other purposes

```pascal
validator CheckCertificate on Certifying(CertAction);
validator CheckWithdrawal  on Rewarding(WithdrawAction);
validator CheckVote        on Voting(VoteAction);
validator CheckProposal    on Proposing(ProposalAction);
```

A unit may declare multiple validators. Each emits a separate artifact and blueprint entry.

## 13. Example 1 — vesting / early refund

This example incorporates the previously agreed interval correction.

```pascal
unit Examples.Vesting;

target Cardano.PlutusV3;

interface

uses Cardano.Contexts,
     Cardano.Credentials,
     Cardano.Time;

type
  VestingDatum = data record
    Beneficiary : PaymentKeyHash;
    Refunder    : PaymentKeyHash;
    Deadline    : PosixTime;
  end;

  VestingAction = data variant
    Claim;
    Refund;
  end;

validator SpendVesting
  on Spending(VestingDatum; VestingAction);

implementation

validator SpendVesting
  on Spending(Datum; Action; Context)
begin
  case Action of
    Claim:
      begin
        require Context.Validity.StartsAtOrAfter(Datum.Deadline)
          otherwise reject(1001,
            'claim validity interval begins before deadline');

        require Context.Tx.SignedBy(Datum.Beneficiary)
          otherwise reject(1002,
            'beneficiary signature missing');
      end;

    Refund:
      begin
        require Context.Validity.EndsBefore(Datum.Deadline)
          otherwise reject(1003,
            'refund validity interval reaches or passes deadline');

        require Context.Tx.SignedBy(Datum.Refunder)
          otherwise reject(1004,
            'refunder signature missing');
      end;
  end;

  accept;
end;

end.
```

Required negative tests:

- claim with unbounded lower interval;
- claim lower bound just before deadline;
- claim at deadline without signature;
- refund interval ending exactly at deadline if `EndsBefore` is strict;
- refund signed by beneficiary rather than refunder;
- malformed datum/redeemer constructors.

## 14. Example 2 — threshold treasury

```pascal
unit Examples.ThresholdTreasury;

target Cardano.PlutusV3;

interface

uses Cardano.Contexts,
     Cardano.Credentials,
     Cardano.Collections;

type
  SignerSet = set of PaymentKeyHash max 16;

  TreasuryDatum = data record
    Signers   : SignerSet;
    Threshold : 1..16;
  end;

  TreasuryAction = data variant
    Spend;
  end;

validator SpendTreasury
  on Spending(TreasuryDatum; TreasuryAction);

implementation

function CountAuthorisedSignatures(const Tx : TxInfo;
                                   const Signers : SignerSet) : Natural;
var
  Count  : Natural;
  Signer : PaymentKeyHash;
begin
  Count := 0;
  for Signer in Signers bounded by 16 do
  begin
    if Tx.SignedBy(Signer) then
      Count := Count + 1;
  end;
  return Count;
end;

validator SpendTreasury
  on Spending(Datum; Action; Context)
var
  Signed : Natural;
begin
  require Datum.Threshold <= Datum.Signers.Count
    otherwise reject(2001, 'threshold exceeds signer set size');

  Signed := CountAuthorisedSignatures(Context.Tx, Datum.Signers);

  require Signed >= Datum.Threshold
    otherwise reject(2002, 'not enough authorised signatures');

  accept;
end;

end.
```

The use of `set` prevents duplicate signer entries from inflating the threshold count. The ABI decoder must reject duplicate set elements.

## 15. Example 3 — one-shot minting policy

```pascal
unit Examples.OneShotMint;

target Cardano.PlutusV3;

interface

uses Cardano.Contexts,
     Cardano.Value,
     Cardano.Transactions;

type
  MintParameters = data record
    Issuer    : PaymentKeyHash;
    Seed      : OutputRef;
    TokenName : AssetName;
  end;

  MintAction = data variant
    Mint;
  end;

validator MintOneShot
  on Minting(MintAction)
  parameterized by MintParameters;

implementation

validator MintOneShot
  on Minting(Action; Context)
  with Parameters
var
  Expected : Value;
begin
  require Context.Tx.Consumes(Parameters.Seed)
    otherwise reject(3001, 'seed output is not consumed');

  require Context.Tx.SignedBy(Parameters.Issuer)
    otherwise reject(3002, 'issuer signature missing');

  Expected := Value.Singleton(
    AssetId(Context.OwnPolicyId, Parameters.TokenName),
    1);

  require Context.Tx.Mint = Expected
    otherwise reject(3003, 'mint must contain exactly one configured token');

  accept;
end;

end.
```

This checks the full mint value, not merely that the desired token appears somewhere.

## 16. Diagnostics

Examples:

```text
PASC-E0102 non-exhaustive case over VestingAction; missing Refund
PASC-E0214 loop bound is not statically known or guarded
PASC-E0307 PaymentKeyHash is not assignable to ScriptHash
PASC-E0410 datum type lacks a locked Data encoding
PASC-E0520 validity check uses an interval endpoint without handling infinity
PASC-W0601 local variable is assigned once; declare it as const binding
```

Diagnostics should include:

- source primary span;
- declaration span for conflicting type/schema;
- Cardano-specific explanation;
- suggested safe rewrite;
- machine-readable code and fields.

## 17. Formatter and audit view

The formatter is mandatory before compiler preview. Canonical style:

- one declaration per line;
- aligned record fields optional but deterministic;
- lowercase keywords;
- explicit `begin/end` for multi-statement branches;
- no formatter setting that changes semantics;
- stable comment attachment.

An audit report should list:

- validator purpose and boundary types;
- schema constructor tags;
- all `require` clauses in source order;
- every collection bound;
- every partial operation and handling branch;
- inferred cost formula;
- source-to-UPLC map summary.

## 18. Compiler pipeline

```text
.pascard source
  → lexer / Menhir parser
  → surface AST with spans
  → name resolution and module checking
  → ABI/schema collection
  → nominal type checking
  → exhaustiveness and definite-assignment analysis
  → bound/termination analysis
  → PasCore
  → local simplification and SSA conversion
  → shared Cardano kernel lowering
  → Cps_builder
  → compile_from_cps
  → UPLC, source map, blueprint, schema lock, manifest, cost report
```

## 19. PasCore sketch

```ocaml
type expr =
  | Local of local_id
  | Literal of literal
  | Record of type_id * (field_id * expr) list
  | Field of expr * field_id
  | Variant of type_id * ctor_id * expr list
  | Call of function_id * expr list
  | Kernel of Cardano_op.t * expr list
  | If_expr of expr * expr * expr
  | Match of expr * branch list

type stmt =
  | Let of local_id * type_id * expr
  | Set of local_id * expr
  | If of expr * block * block
  | Match_stmt of expr * branch_block list
  | For_bounded of bound * local_id * expr * block
  | Require of diagnostic_code * expr
  | Accept
  | Reject of diagnostic_code
```

The typed IR has no unresolved overloads, implicit conversions, or unbounded loops.

## 20. Lowering strategy

- decode boundary Data once at validator entry;
- bind purpose-specific context through shared V3 helper;
- lower local mutation to fresh SSA bindings;
- lower `require` to `TIf` with continuation success and `TError` failure;
- lower bounded loops to shared list folds or index recursion generated by trusted builders;
- avoid `TSelect`; field access becomes known tuple/Data extraction or local binding;
- attach source span to every generated check;
- emit `var_encodings` explicitly.

## 21. Testing plan

### Syntax and typing

- parser goldens;
- formatter idempotence;
- invalid declarations;
- nominal mismatch;
- duplicate identifiers;
- exhaustive `case`;
- definite assignment;
- unreachable code;
- bound analysis;
- ABI lock compatibility.

### Semantic

- host interpreter vs compiled UPLC;
- all six purposes;
- malformed Data;
- interval endpoints and infinity;
- Value normalization and burns;
- signer deduplication;
- continuing-output uniqueness;
- O0–O3 differential execution.

### Artifacts

- source maps;
- blueprint roundtrip;
- deterministic build fingerprints;
- script hash stability;
- cost baselines.

## 22. Implementation work packages

### PASC-0 — syntax spike

- Menhir grammar for units, types, one spending validator, `require`, and `case`;
- formatter prototype;
- parse/error corpus.

### PASC-1 — nominal types and schemas

- primitive/Cardano types;
- records, variants, enums, subranges;
- Data schema locks;
- decoder/encoder reference model.

### PASC-2 — scalar control

- functions, locals, `if`, `case`, assignment, definite assignment;
- PasCore and interpreter.

### PASC-3 — backend path

- shared context decode;
- CPS lowering;
- vesting and one-shot mint compiled and evaluated.

### PASC-4 — bounded collections

- list/set types;
- bounded loops;
- threshold treasury;
- cost formulas.

### PASC-5 — full purposes and artifacts

- six purposes;
- source maps, blueprints, manifest, LSP, cost report.

### PASC-6 — audit preview

- external grammar/semantics review;
- fuzzing and negative corpus;
- language version freeze candidate.

## 23. Release acceptance criteria

- no direct dependency on CABOL AST;
- no copied backend orchestration;
- exact schema locks and purpose types;
- vesting, treasury, minting, escrow, and state-continuation corpus;
- generated-context differential tests green at O0–O3;
- deterministic parallel compilation;
- professional formatter and diagnostics;
- cost reports for every example;
- external senior review resolved or documented.

## 24. Main risks and mitigations

| Risk | Mitigation |
|---|---|
| Pascal syntax implies mutable ledger state | Documentation, purpose-typed context, immutable parameters, SSA lowering. |
| Language becomes “Pascal with every feature” | Strict non-goals and feature admission based on on-chain need. |
| ABI changes follow innocent record reorder | Schema locks and explicit migration diagnostics. |
| Bounded loops reject valid large transactions | Guarded/protocol-derived bound policy and clear cost reports. |
| Shared scalar IR erases source diagnostics | Complete language-specific checking before lowering. |
| UPLC cost exceeds Aiken equivalents | Benchmark corpus, representation experiments, release cost thresholds. |

## 25. Open design questions

1. Case sensitivity of identifiers.
2. Whether version 1 includes procedures or only functions and validators.
3. Syntax for generic bounded collections.
4. Whether `return` is required or Pascal function-name assignment is accepted.
5. Whether internal record values use native/SoP representation or Data after decode.
6. Whether purpose context is implicit in validator signatures or explicitly typed.
7. Whether `Text` can cross the ABI or remains diagnostics-only.
8. Whether structurally recursive bounded ADTs are version 1 or later.
