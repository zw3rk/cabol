# AdaBasic — Detailed Language and Implementation Plan

## 1. Executive definition

**AdaBasic** is a small, strongly typed, BASIC-shaped language for expressing, testing, explaining, and verifying bounded Cardano authorization policies.

Its goal is not to recreate 1980s BASIC on-chain. It retains BASIC’s low ceremony and readable, keyword-led statements while rejecting weak typing, unstructured jumps, dynamic runtime behaviour, and hidden conversions.

> **AdaBasic teaches.**

It should be the easiest language in the family to read linearly, while remaining precise enough for professional review.

## 2. Motivation

### 2.1 Reduce semantic distance

A typical policy may be stated in ordinary language:

> After the deadline, the beneficiary may claim with their signature. Before the deadline, the refunder may recover with their signature.

AdaBasic aims to make source, tests, explanation, and audit evidence resemble that rule closely without misrepresenting Cardano’s interval and transaction semantics.

### 2.2 Target users

- developers new to Cardano;
- domain experts paired with engineers;
- educators and workshops;
- teams generating simple policy from higher-level forms;
- auditors who prefer linear statements over nested functional expressions;
- prototypes that may later graduate to PasCard or remain small AdaBasic contracts.

### 2.3 Why it is not redundant with PasCard

PasCard optimises for structured engineering and explicit module/type design. AdaBasic optimises for minimal ceremony, simple statement flow, and explanatory diagnostics. They may share scalar implementation machinery, but their user contracts differ.

## 3. BASIC heritage: retain and reject

### 3.1 Retain

- `CONTRACT` and linear file structure;
- `DIM` local declarations;
- `CONST` declarations;
- `TYPE ... END TYPE` records;
- `ENUM ... END ENUM` variants without payload, plus a clear payload form where needed;
- `IF ... THEN ... ELSE ... END IF`;
- `SELECT CASE ... END SELECT`;
- `FOR EACH ... NEXT` bounded iteration;
- simple pure `FUNCTION ... END FUNCTION`;
- apostrophe comments;
- readable all-keyword validator declarations;
- statement-by-statement explanation.

### 3.2 Reject

- line numbers;
- `GOTO`, `GOSUB`, and computed jumps;
- dynamic `Variant` values;
- implicit string/numeric conversion;
- floating point;
- global variables;
- mutable arrays with unbounded size;
- `ON ERROR RESUME NEXT`;
- runtime `EVAL` or dynamic loading;
- unrestricted `DO ... LOOP`;
- default zero/uninitialised variables;
- truthy/falsy coercions.

## 4. Design principles

1. Every variable has a declared or safely inferred static type.
2. Every local is definitely assigned before use.
3. Datum, redeemer, parameters, and context are declared in the validator header.
4. Cardano-specific operations use readable names.
5. Every loop has a bound.
6. Partial lookup must be handled.
7. A successful validator reaches `ACCEPT`; failures use `REJECT` or failed `REQUIRE`.
8. Messages and codes are stable development artifacts.
9. The compiler can emit a prose explanation from the checked program.
10. The implementation shares semantics and backend with CABOL/PasCard, not their source ASTs.

## 5. File and module model

Suggested extension:

```text
.adabasic
```

Version 1 uses one contract module per file:

```basic
CONTRACT Examples.Vesting
TARGET Cardano.PlutusV3

IMPORT Cardano.Contexts
IMPORT Cardano.Time

' declarations
' validators

END CONTRACT
```

No textual include in version 1. Imports are semantic modules with lockfile hashes.

## 6. Lexical and formatting policy

- keywords case-insensitive;
- formatter emits uppercase keywords to preserve BASIC visual identity;
- identifiers preserve source casing but should compare case-insensitively in version 1, matching familiar BASIC expectations;
- duplicate identifiers differing only in case are errors;
- one statement per line except controlled continuation with `_`;
- apostrophe starts a line comment;
- string literals are UTF-8 diagnostic text unless a byte conversion is explicit;
- integer literals are arbitrary precision.

## 7. Working grammar sketch

```ebnf
contract      = "CONTRACT" qualified_name newline
                "TARGET" "Cardano.PlutusV3" newline
                import_decl*
                declaration*
                validator_decl+
                "END" "CONTRACT" ;

record_decl   = "TYPE" identifier newline
                field_decl+
                "END" "TYPE" ;

field_decl    = identifier "AS" type_expr newline ;

enum_decl     = "ENUM" identifier newline
                enum_case+
                "END" "ENUM" ;

validator_decl = "VALIDATOR" identifier purpose newline
                 validator_binding+
                 statement*
                 "END" "VALIDATOR" ;

statement     = dim_statement
              | assignment
              | if_statement
              | select_statement
              | for_each_statement
              | require_statement
              | accept_statement
              | reject_statement ;
```

## 8. Types

### 8.1 Primitive

```basic
Integer
Natural
Boolean
ByteString
Text
Data
```

No `Single`, `Double`, or currency floating point.

### 8.2 Cardano types

```basic
PosixTime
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
TxInput
TxOutput
TxInfo
```

### 8.3 Records

```basic
TYPE VestingDatum DATA
  Beneficiary AS PaymentKeyHash
  Refunder AS PaymentKeyHash
  Deadline AS PosixTime
END TYPE
```

`DATA` marks a Plutus Data ABI type. Internal records omit it.

### 8.4 Enums and tagged choices

Simple:

```basic
ENUM VestingAction DATA
  Claim
  Refund
END ENUM
```

Payload variant proposal:

```basic
CHOICE EscrowAction DATA
  CASE Release
  CASE Refund
  CASE ResolveToSeller WITH Arbiter AS PaymentKeyHash
  CASE ResolveToBuyer WITH Arbiter AS PaymentKeyHash
END CHOICE
```

Use `CHOICE` rather than overloading `ENUM` with payloads.

### 8.5 Bounded collections

```basic
TYPE SignerSet AS SET OF PaymentKeyHash MAX 16
TYPE PayoutList AS LIST OF Payout MAX 64
```

The exact syntax may be adjusted, but the maximum is semantic.

### 8.6 Option

```basic
DIM Found AS OPTION OF TxOutput
```

Pattern handling:

```basic
SELECT OPTION Found
  CASE SOME(Output)
    ...
  CASE NONE
    REJECT 4101, "Required output was not found"
END SELECT
```

## 9. Variable declarations and assignment

```basic
DIM Paid AS Value
Paid = Value.Zero
```

Rules:

- `DIM` does not initialise implicitly;
- use before assignment is a compile error;
- parameters and imported constants are immutable;
- local assignment is converted to SSA;
- record field mutation may be omitted in version 1; construct a new record instead;
- `LET` may be added as immutable binding, but `CONST` is only compile-time/global.

## 10. Validator declarations

### 10.1 Spending

```basic
VALIDATOR SpendVesting SPENDING
  DATUM AS VestingDatum
  REDEEMER AS VestingAction
  CONTEXT AS SpendingContext

  ...
END VALIDATOR
```

The generic source name `SpendingContext` is specialised by the compiler to the declared datum and redeemer types.

### 10.2 Minting and other purposes

```basic
VALIDATOR MintOneShot MINTING
  PARAMETERS AS MintParameters
  REDEEMER AS MintAction
  CONTEXT AS MintingContext
END VALIDATOR
```

```basic
VALIDATOR CheckCertificate CERTIFYING ...
VALIDATOR CheckWithdrawal REWARDING ...
VALIDATOR CheckVote VOTING ...
VALIDATOR CheckProposal PROPOSING ...
```

A validator may omit `DATUM` only when the purpose has no datum.

## 11. Conditions and control flow

### 11.1 `IF`

```basic
IF CONTEXT.Tx.SignedBy(DATUM.Beneficiary) THEN
  ACCEPT
ELSE
  REJECT 1002, "Beneficiary signature missing"
END IF
```

### 11.2 `SELECT CASE`

```basic
SELECT CASE REDEEMER
  CASE Claim
    ...
  CASE Refund
    ...
END SELECT
```

Checked enums/choices require exhaustiveness. `CASE ELSE` is permitted for raw integers or bytes, not to hide a missing typed variant.

### 11.3 `REQUIRE`

Canonical one-line form:

```basic
REQUIRE condition ELSE REJECT code, "message"
```

Line continuation:

```basic
REQUIRE CONTEXT.Validity.StartsAtOrAfter(DATUM.Deadline) _
  ELSE REJECT 1001, "Claim interval begins before deadline"
```

The formatter keeps the relationship visible.

### 11.4 `ACCEPT` and `REJECT`

Both terminate the validator path. Falling off the end is a compile error in version 1, even if the compiler could infer success.

## 12. Bounded loops

### 12.1 Collection loop

```basic
FOR EACH Output AS TxOutput IN CONTEXT.Tx.Outputs UP TO 64
  ...
NEXT Output
```

The compiler inserts a length guard or proves an accepted protocol-derived bound.

### 12.2 Numeric loop

```basic
FOR I AS Natural = 0 TO DATUM.Signers.Count - 1 MAX 16
  ...
NEXT I
```

### 12.3 Forbidden loops

`DO`, `WHILE`, and `UNTIL` are excluded from version 1 unless accompanied by a compiler-checked maximum and decreasing measure. The language should not teach an apparently ordinary loop that later fails unpredictably on-chain.

## 13. Functions

```basic
FUNCTION CountAuthorisedSignatures(
  Tx AS TxInfo,
  Signers AS SET OF PaymentKeyHash MAX 16
) AS Natural

  DIM Count AS Natural
  Count = 0

  FOR EACH Signer AS PaymentKeyHash IN Signers UP TO 16
    IF Tx.SignedBy(Signer) THEN
      Count = Count + 1
    END IF
  NEXT Signer

  RETURN Count
END FUNCTION
```

Functions are pure with local rebinding. No by-reference arguments, I/O, or hidden validator termination in version 1.

## 14. Example 1 — vesting / early refund

```basic
CONTRACT Examples.Vesting
TARGET Cardano.PlutusV3

IMPORT Cardano.Contexts
IMPORT Cardano.Credentials
IMPORT Cardano.Time

TYPE VestingDatum DATA
  Beneficiary AS PaymentKeyHash
  Refunder AS PaymentKeyHash
  Deadline AS PosixTime
END TYPE

ENUM VestingAction DATA
  Claim
  Refund
END ENUM

VALIDATOR SpendVesting SPENDING
  DATUM AS VestingDatum
  REDEEMER AS VestingAction
  CONTEXT AS SpendingContext

  SELECT CASE REDEEMER
    CASE Claim
      REQUIRE CONTEXT.Validity.StartsAtOrAfter(DATUM.Deadline) _
        ELSE REJECT 1001, "Claim interval begins before deadline"

      REQUIRE CONTEXT.Tx.SignedBy(DATUM.Beneficiary) _
        ELSE REJECT 1002, "Beneficiary signature missing"

    CASE Refund
      REQUIRE CONTEXT.Validity.EndsBefore(DATUM.Deadline) _
        ELSE REJECT 1003, "Refund interval reaches or passes deadline"

      REQUIRE CONTEXT.Tx.SignedBy(DATUM.Refunder) _
        ELSE REJECT 1004, "Refunder signature missing"
  END SELECT

  ACCEPT
END VALIDATOR

END CONTRACT
```

Generated explanation should read approximately:

```text
SpendVesting accepts when exactly one action branch succeeds.
For Claim:
  1. the transaction validity interval must start at or after Datum.Deadline;
  2. the transaction must be signed by Datum.Beneficiary.
For Refund:
  1. the transaction validity interval must end before Datum.Deadline;
  2. the transaction must be signed by Datum.Refunder.
Any malformed datum or redeemer is rejected before these rules.
```

## 15. Example 2 — threshold treasury

```basic
CONTRACT Examples.ThresholdTreasury
TARGET Cardano.PlutusV3

IMPORT Cardano.Contexts
IMPORT Cardano.Collections

TYPE SignerSet AS SET OF PaymentKeyHash MAX 16

TYPE TreasuryDatum DATA
  Signers AS SignerSet
  Threshold AS Integer RANGE 1 TO 16
END TYPE

ENUM TreasuryAction DATA
  Spend
END ENUM

FUNCTION CountAuthorisedSignatures(
  Tx AS TxInfo,
  Signers AS SignerSet
) AS Natural

  DIM Count AS Natural
  Count = 0

  FOR EACH Signer AS PaymentKeyHash IN Signers UP TO 16
    IF Tx.SignedBy(Signer) THEN
      Count = Count + 1
    END IF
  NEXT Signer

  RETURN Count
END FUNCTION

VALIDATOR SpendTreasury SPENDING
  DATUM AS TreasuryDatum
  REDEEMER AS TreasuryAction
  CONTEXT AS SpendingContext

  DIM Signed AS Natural

  REQUIRE DATUM.Threshold <= DATUM.Signers.Count _
    ELSE REJECT 2001, "Threshold exceeds signer set size"

  Signed = CountAuthorisedSignatures(CONTEXT.Tx, DATUM.Signers)

  REQUIRE Signed >= DATUM.Threshold _
    ELSE REJECT 2002, "Not enough authorised signatures"

  ACCEPT
END VALIDATOR

END CONTRACT
```

## 16. Example 3 — escrow

Policy sketch:

- buyer may release to seller before deadline when seller is paid the locked value;
- buyer may refund after deadline when buyer receives the locked value;
- arbiter may resolve either direction with their signature;
- continuing-value and exact-output rules must be explicit.

```basic
CONTRACT Examples.Escrow
TARGET Cardano.PlutusV3

TYPE EscrowDatum DATA
  Buyer AS PaymentKeyHash
  Seller AS PaymentKeyHash
  Arbiter AS PaymentKeyHash
  Deadline AS PosixTime
  LockedValue AS Value
END TYPE

CHOICE EscrowAction DATA
  CASE Release
  CASE Refund
  CASE ResolveToSeller
  CASE ResolveToBuyer
END CHOICE

VALIDATOR SpendEscrow SPENDING
  DATUM AS EscrowDatum
  REDEEMER AS EscrowAction
  CONTEXT AS SpendingContext

  SELECT CASE REDEEMER
    CASE Release
      REQUIRE CONTEXT.Tx.SignedBy(DATUM.Buyer) _
        ELSE REJECT 3101, "Buyer signature missing"
      REQUIRE CONTEXT.Tx.ValuePaidTo(DATUM.Seller).Covers(DATUM.LockedValue) _
        ELSE REJECT 3102, "Seller is not paid the locked value"

    CASE Refund
      REQUIRE CONTEXT.Validity.StartsAtOrAfter(DATUM.Deadline) _
        ELSE REJECT 3103, "Refund is before deadline"
      REQUIRE CONTEXT.Tx.SignedBy(DATUM.Buyer) _
        ELSE REJECT 3104, "Buyer signature missing"
      REQUIRE CONTEXT.Tx.ValuePaidTo(DATUM.Buyer).Covers(DATUM.LockedValue) _
        ELSE REJECT 3105, "Buyer is not refunded the locked value"

    CASE ResolveToSeller
      REQUIRE CONTEXT.Tx.SignedBy(DATUM.Arbiter) _
        ELSE REJECT 3106, "Arbiter signature missing"
      REQUIRE CONTEXT.Tx.ValuePaidTo(DATUM.Seller).Covers(DATUM.LockedValue) _
        ELSE REJECT 3107, "Seller is not paid the locked value"

    CASE ResolveToBuyer
      REQUIRE CONTEXT.Tx.SignedBy(DATUM.Arbiter) _
        ELSE REJECT 3108, "Arbiter signature missing"
      REQUIRE CONTEXT.Tx.ValuePaidTo(DATUM.Buyer).Covers(DATUM.LockedValue) _
        ELSE REJECT 3109, "Buyer is not paid the locked value"
  END SELECT

  ACCEPT
END VALIDATOR

END CONTRACT
```

This remains illustrative. A production escrow must specify fees, extra assets, datum preservation, output identity, and denial of value diversion.

## 17. Standard library shape

Keep version 1 small and domain-led:

```text
Cardano.Contexts
Cardano.Transactions
Cardano.Value
Cardano.Time
Cardano.Credentials
Cardano.Data
Cardano.Collections
Cardano.Crypto
AdaBasic.Test
```

Avoid a large general-purpose standard library. Every on-chain function needs cost and totality documentation.

## 18. Explanatory execution

AdaBasic should have an `explain` command that operates on checked BasicCore:

```text
adabasic explain examples/vesting.adabasic
```

Outputs:

- validator purpose and boundary types;
- branch tree;
- requirements in order;
- source error codes;
- bounds and loops;
- partial operations;
- schema summary;
- approximate cost formula;
- optional scenario trace using a test context.

This is a central product feature, not documentation polish.

## 19. Compiler pipeline

```text
.adabasic source
  → lexer / parser
  → surface AST preserving statement lines
  → name resolution
  → nominal type and schema checking
  → definite assignment and exhaustiveness
  → bound analysis
  → BasicCore
  → explanation model
  → local assignment to SSA
  → shared Cardano semantic operations
  → Cps_builder
  → compile_from_cps
  → UPLC + maps + blueprint + lock + manifest + costs
```

## 20. Relationship to PasCard implementation

Safe sharing:

- nominal Cardano type environment;
- schema and ABI checker;
- scalar expression typing;
- SSA conversion utilities;
- shared scalar core, if source diagnostics remain attached;
- kernel operation lowering;
- bounded collection implementation.

Do not share:

- parser or formatter;
- error wording and teaching hints;
- module semantics by accident;
- surface AST;
- language-feature admission policy.

## 21. BasicCore sketch

```ocaml
type statement = {
  id : statement_id;
  span : Loc.t;
  explanation : Explanation_hint.t;
  node : statement_node;
}

and statement_node =
  | Dim of local_id * type_id
  | Assign of local_id * expr
  | If of expr * statement list * statement list
  | Select of expr * case list
  | For_each of bound * local_id * expr * statement list
  | Require of diagnostic_code * expr
  | Accept
  | Reject of diagnostic_code
  | Return of expr
```

Statement identity is retained through lowering so the LSP and explanation engine can refer to the source line even after SSA conversion.

## 22. Diagnostics

Examples:

```text
ABAS-E0101 Variable PAID is used before it is assigned.
ABAS-E0120 PaymentKeyHash cannot be compared with ScriptHash.
ABAS-E0204 FOR EACH requires UP TO N or an approved protocol-derived bound.
ABAS-E0311 SELECT CASE is missing Refund.
ABAS-E0402 A DATA type changed field order compared with the schema lock.
ABAS-E0508 Falling off the end of a validator is not allowed; use ACCEPT or REJECT.
ABAS-H0205 Consider SET OF ... rather than LIST OF ... because duplicates must not count.
```

A beginner mode can include longer explanations; machine codes stay identical.

## 23. Tooling

Required before audit preview:

- formatter;
- syntax highlighting;
- LSP diagnostics, hover, definition, rename, semantic tokens;
- `check`, `compile`, `test`, `run`, `explain`, `cost`, `blueprint`, `schema`;
- REPL only for pure expressions/reference data, not as a fake blockchain runtime;
- generated HTML explanation for teaching/review;
- VS Code UPLC/source-map side view inherited through shared tooling.

## 24. Testing

### Language tests

- case-insensitive identifiers and collisions;
- formatter idempotence;
- declaration ordering;
- uninitialised locals;
- illegal coercions;
- exhaustive choices;
- bounded loops;
- function purity;
- unreachable statements;
- explicit validator termination.

### Semantic tests

Same shared fixtures as PasCard, plus explanation snapshots. A generated context should produce the same accept/reject result in AdaBasic reference execution, PasCard reference execution, and compiled UPLC for equivalent contracts.

### Human tests

Run structured comprehension reviews with:

- Cardano developers;
- general programmers;
- domain reviewers with limited functional-programming experience.

Measure whether reviewers identify branch conditions, signatures, interval boundaries, and payment requirements correctly.

## 25. Implementation work packages

### ABAS-0 — syntax and formatter

- contract/type/enum/validator grammar;
- `DIM`, assignment, `REQUIRE`, `ACCEPT`, `REJECT`;
- canonical formatter and parser diagnostics.

### ABAS-1 — typing and explanation

- nominal types;
- schema locks;
- definite assignment;
- BasicCore and prose explanation.

### ABAS-2 — backend MVP

- spending context;
- vesting contract;
- compiled UPLC and source map.

### ABAS-3 — choices, functions, bounded loops

- threshold treasury;
- Value operations;
- cost formula report.

### ABAS-4 — purposes and tooling

- minting and remaining purposes;
- LSP, tests, blueprint, manifests.

### ABAS-5 — audit preview

- user comprehension study;
- negative/fuzz corpus;
- language version proposal.

## 26. Release acceptance criteria

- every accepted program is statically typed and definitely assigned;
- no unbounded loop or recursion;
- no implicit conversion between ledger nominal types;
- equivalent example semantics with PasCard and shared reference model;
- explanations generated from checked IR, not source text heuristics;
- deterministic artifacts and schema locks;
- professional diagnostics and formatter;
- measured UPLC cost within approved thresholds;
- external review confirms AdaBasic is not merely a less precise PasCard.

## 27. Risks and mitigations

| Risk | Mitigation |
|---|---|
| BASIC branding implies toy quality | Strong type system, audit artifacts, serious examples, professional tooling. |
| Simplicity hides eUTxO semantics | Explicit context, output/value operations, interval terminology, no mutable-state fiction. |
| Local assignment encourages stateful reasoning | Documentation, immutable parameters, SSA explanation view. |
| Beginner syntax grows into a general language | Strict feature budget and policy-focused standard library. |
| Duplicate compiler logic with PasCard | Share scalar internals after language-specific checking. |
| Explanation diverges from compiled code | Generate from checked BasicCore and test against CPS source maps. |

## 28. Open design questions

1. `CHOICE` versus payload-capable `ENUM`.
2. Whether identifiers should be case-insensitive.
3. Whether immutable `LET` should supplement `DIM`.
4. Exact syntax for bounded collection aliases.
5. Whether version 1 includes record construction/update syntax.
6. Whether a visual block editor is valuable or a distraction.
7. Whether `ACCEPT` is mandatory at every successful leaf or permitted once after exhaustive branches.
8. How much compiler inference is compatible with the teaching promise.
