# Provenance

- Date: 2026-08-29
- Model: GPT-5.6-sol, xhigh
- Audited baseline: `316ba2e84c5d` (`master`)
- Mode: read-only review; this file preserves the delivered review verbatim.

---

# Fresh four-language completeness and ergonomics audit

## Baseline and method

I audited current `master` at `316ba2e84c5d`. I found no `CONTEXT.md` in the repository, so there was no additional path-local context to apply.

I treated the following as intent, not implementation evidence:

- the language-family dossier;
- `GOAL-FOUR-LANGUAGES-COMPLETE.md`;
- `FOUR-COMPLETE-STATUS.md`;
- `LANGUAGE-READINESS.md`;
- the post-L4 audit;
- `FRESH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md`.

I then traced each current CLI from parse through checking, language IR, CPS/UPLC lowering, maps, and evaluation. I inspected the public interfaces, route-owning implementations, examples, and phase-specific tests. I did not edit the tree.

I did not rerun the full suites. The existing fresh review ran all four test targets at `c9b22c4bb`. Current frontend code is materially the same, but those results are historical evidence, not a fresh verification at `316ba2e84c5d`.

## Executive verdict

The prior review’s main conclusion remains correct:

> None of the four languages has a general, honest, checked-source-to-UPLC implementation.

The useful parts are real, but they are separate islands:

1. AdaBasic has the best conventional parser, type checker, definite-assignment analysis, and function model.
2. CardaLog has the best declarative checker, scheduler, stratification analysis, and partial reference semantics.
3. Karda has the best array-oriented checked model.
4. PasCard active v2 has the smallest implemented language and is furthest from Pascal.

The most urgent failures are not missing syntax. They are source-authority failures:

- AdaBasic selects policy behavior from the contract name and can compile an unconditional `REJECT` as a paid-to validator.
- CardaLog can discard typed errors and compile a loosely recognized policy anyway.
- PasCard treats unbound names as payment-key-hash literals and continues through retired fallbacks.
- Karda can replace source-looking operands with external specialization values.
- Several routes claim purpose or bounds only in metadata while their emitted UPLC does not enforce them.

These are P0 correctness and honesty defects.

## Support notation

- `✓` coherent support at that phase.
- `△` narrow or shape-specific support.
- `!` phase exists but has an honesty or semantic defect.
- `H` host/reference/historical support only.
- `—` absent.
- `T` means tests cover the phase or island; it does not mean general source-to-UPLC coverage.

No lowering column below contains a general `✓`.

---

# PasCard

## Support matrix

| Capability | Parse | Static semantics | Lowering | Runtime | Test position |
|---|---:|---:|---:|---:|---|
| Program/validator structure | △ one v2 program/context | △ | △ exact families | △ | T on canonical islands |
| Modules/imports/composition | — | — | — | — | — |
| Constants, variables, scope | ! sets only; scalar constants fail | ! bare names become PKH literals | △ frozen values | △ | T pins some refusals |
| Assignment/mutability/definite assignment | — active | — | — | — | H richer retired route |
| Parameters/results | △ context parameter | △ | △ | △ | T |
| Functions/calls | — active | — | — | — | H installed APIs |
| Procedures/subroutines | — active | — | — | — | H installed APIs |
| Recursion | — source | rejected on richer route | — | `fix` exists in residuals | negative tests |
| Control flow | △ `require`, `case`, `accept` | △ exact shapes | △ | △ | T |
| Explicit rejection | — active v2 | — | requirement failure only | error term | gap |
| Pattern matching | △ action case | △ | △ FC05-style dispatch | △ | T |
| Integers | ✓ parser/check uses `Z.t` | △ policy operands | ! many lowerers require host `int` | UPLC Integer | boundary tests incomplete |
| Booleans | ! declared type token path conflicts with lexer | no general Boolean expressions | — | — | sparse |
| Bytes/text/string/character | ! string token is reused for messages, names and PKHs | nominal role inferred by shape | △ | ByteString/string split is unclear | island tests |
| Decimal/fixed point | — | — | — | — | — |
| Binary float | — | — | — | — | correct non-goal |
| Sets/lists/maps/arrays/tuples | △ bounded set only | △ | △ signer-set use | △ | T |
| Records/enums/options/variants | △ action enum only | △ | △ exact action cases | △ | T |
| Operators/conversions | △ named context requirements | △ exact signatures | △ direct residual dispatch | △ | T |
| Ledger/context/domain types | △ a few context operations | △ | △ mostly Spending families | △ real ABI on selected routes | T by family |
| Diagnostics/source maps | △ good located canonical errors | △ | △ maps on successful islands | — | T |
| Formatter/explain/tooling | — active public formatter/explain | CLI `check` compiles | — | fixed teaching eval | gap |
| Boundedness | △ bounded sets/signer threshold | △ | ! FC01/OX-E05 walks can be unbounded | ! | some tests, no global gate |
| General lowering/runtime | — | — | △ recognizers only | △ | no general proof |

The active AST is only sets, set constants, actions, requirements, case, and accept: `src/pascard/surface_ast.mli:163-279`. The richer AST above it is not the active v2 product. The active typed boundary is equally narrow: `src/pascard/pascore.mli:116-227`.

`Canonical_v2` describes itself accurately as a contract-specific exact-shape recognizer, not a general compiler: `src/pascard/canonical_v2.ml:1-7,180-215`.

### Material defects

1. A bare identifier becomes `Payment_key_hash_literal`, not a lexical reference:

   `src/pascard/surface_bridge.ml:163-194`.

2. Every active `const` initializer must be `set(...)`:

   `src/pascard/surface_bridge.ml:356-378`.

3. type parsing initially expects identifiers, while `Integer` and `Boolean` are lexer keywords:

   `src/pascard/surface_bridge.ml:98-139`; `src/pascard/lexer.mll:80-82`.

4. Parsed integers are arbitrary precision, but deadlines, amounts, indices, and bounds are converted to OCaml `int`:

   `src/pascard/surface_resolve.ml:941-1042`; `src/pascard/canonical_v2.ml:949-980`.

5. Current compilation still falls through canonical v2, Menhir, and residual/scanner routes:

   `src/pascard/smoke.ml:813-884`.

6. Active v2 has no explicit `reject` terminal. It has only accept, require, and case:

   `src/pascard/surface_ast.mli:260-268`.

7. The real nested `Value` decoder is a valuable improvement, but both nested-map walks use unbounded `fix`:

   `src/pascard/smoke.ml:2090-2275`, especially `:2163,2244-2261`.

### Pascal ergonomics

PasCard currently looks Pascal-shaped but does not behave like a small Pascal. Pascal users expect:

- lexical identifiers;
- scalar constants and locals;
- nominal record and enum declarations;
- expression-oriented conditions;
- functions with parameters and return values;
- structured `if`, `case`, and bounded `for`;
- clear module/unit composition.

The active product supplies none of those generally. It instead offers fixed policy phrases whose spelling resembles Pascal. That is more misleading than an openly small policy DSL.

The coherent endpoint is a strict, immutable Pascal subset:

- scalar constants and lexical local bindings;
- SSA-lowered local rebinding;
- pure non-recursive functions;
- exhaustive `case`;
- `if`;
- bounded `for`;
- records, variants, enums, option, and bounded collections;
- optional procedure syntax only as pure statement sugar.

### Minimal intended programs that currently fail or do not lower

The exact final spelling is a design matter; these demonstrate required semantics.

Scalar constant and lexical lookup:

```pascal
program Signed;
params Context
const Ben: PaymentKeyHash =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
begin
  require Context.Tx.SignedBy(Ben);
  accept
end.
```

Current result: scalar initializer is rejected as “expected set.” If `Ben` is used bare in accepted syntax, it can be reinterpreted as a literal.

Local Boolean and explicit rejection:

```pascal
program Timed;
params Context
var Mature: Boolean;
begin
  Mature := Context.Tx.Validity.StartsAtOrAfter(1000);
  if Mature then
    accept
  else
    reject "too early"
end.
```

Current result: no active variables, assignment, general Boolean expression, `if`, or explicit reject.

Pure function:

```pascal
function Enough(Paid: Lovelace; Need: Lovelace): Boolean;
begin
  return Paid >= Need
end;

begin
  require Enough(Context.Tx.PaidTo(Ben), 40);
  accept
end.
```

Current result: no active user-defined function declaration or call lowering.

Bounded output traversal:

```pascal
var Total: Lovelace := 0;
for Output in Context.Tx.Outputs max 64 do
  if Output.Credential = Ben then
    Total := Total + Output.Value.Lovelace;
require Total >= 40;
accept
```

Current result: no active loop/local rebinding; existing paid-to residual walk can be unbounded.

Record and exhaustive case:

```pascal
type Datum = record
  Beneficiary: PaymentKeyHash;
  Minimum: Lovelace
end;

case Context.Datum of
  Some(D): require Context.Tx.PaidTo(D.Beneficiary) >= D.Minimum;
  None: reject "datum required"
end;
accept
```

Current result: no active user record, option, datum decoding, or general pattern match.

Static unit reuse:

```pascal
unit Payments;
function PaidEnough(Context: ScriptContext; Ben: PaymentKeyHash;
                    Need: Lovelace): Boolean;
```

```pascal
program Main;
uses Payments;
...
```

Current result: no module/unit/import system.

---

# AdaBasic

## Support matrix

| Capability | Parse | Static semantics | Lowering | Runtime | Test position |
|---|---:|---:|---:|---:|---|
| Contract/validator structure | ✓ CONTRACT, functions, validators | ✓ | △ exact routes | △ | strong checker tests |
| Modules/imports | — | — | — | — | — |
| Declarations/types | ✓ const, DIM, enum, record, constr, bounded list | ✓ | △ small subsets | H reference | phase tests |
| Bindings/scope | ✓ lexical | ✓ undefined/use-before-assignment checks | △ | H | strong check tests |
| Assignment/definite assignment | ✓ | ! repeat assignment passes checker | no general SSA lowerer | H evaluator rejects repeat | inconsistency pinned |
| Parameters/returns | ✓ typed functions/validators | ✓ | — general | H reference | T checker/reference |
| Functions/calls | ✓ | ✓ pure call graph | — general | H reference evaluator | T |
| Recursion | ✓ syntax | ✓ cycles rejected | — | H direct Core depth tests | negative tests |
| Procedures/subroutines | — | — | — | — | — |
| `IF`/`SELECT` | ✓ | ✓ | △ recognizer shapes | H reference | T |
| `FOR EACH`/bounded traversal | ✓ | ✓ | △ residual islands | △ | T on islands |
| `WITH`/`MATCH` | ✓ | ✓ exact nested forms | △ one residual shape | △ | T |
| Integers/booleans | ✓ `Z.t`, Boolean ops | ✓ | △ host fold and residual islands | △ | T |
| ByteString/text/character | ByteString and source messages | ✓ limited | △ | △ | no coherent Text type |
| Decimal/fixed point | — | — | — | — | — |
| Binary float | — | — | — | — | correct non-goal |
| Lists/sets/maps/arrays/tuples | bounded List; older map forms | ✓ for List | △ unrelated residual islands | H/△ | fragmented |
| Records/enums/options | records/enums/Constr | ✓ | △ exact datum pattern | H/△ | checker-heavy |
| Operators/conversions | broad arithmetic, comparison, Boolean, intrinsics | ✓ | △ selected intrinsics | H/△ | checker/reference |
| Ledger/domain types | useful but incomplete catalogue | ✓ | △ signer/validity/paid/hash paths | △ | T |
| Six V3 purposes | ✓ declarations | ✓ | ! not generally gated | ! metadata-only paths | declaration tests overstate |
| Diagnostics/maps | best checker diagnostics | ✓ | △ maps on islands | — | T |
| Formatter/explain/tooling | parse/check/format/explain | ✓ | compile is not general | fixed teaching evaluator | T |
| Composition | functions within contract only | ✓ | — | — | T checker |
| Boundedness | checked bounded List/loops | ✓ | ! several residual walks omit maximum | ! | partial |
| General lowering/runtime | — | — | △ special recognizers | △ | no general coverage |

The syntax and checked Core are substantial:

- declarations and statements: `src/adabasic/syntax_ast.mli:53-129`;
- functions, validators, and purposes: `src/adabasic/syntax_ast.mli:140-193`;
- types and expressions: `src/adabasic/basic_core.mli:8-78,144-203`.

### Material defects

1. The checker catches undefined and use-before-assignment cases:

   `src/adabasic/basic_check.ml:97-109`.

   It does not reject repeated assignment:

   `src/adabasic/basic_check.ml:866-897`.

   The evaluator does reject it:

   `src/adabasic/basic_eval.ml:647-668`.

2. The repeated-assignment policy is not settled.

   The AdaBasic dossier says:

   - local assignment is converted to SSA;
   - functions are pure with local rebinding.

   Evidence: `lode/language-family/dossier/08-ADABASIC-LANGUAGE-PLAN.md:249-263,370-391`.

   Source-level rebinding and compiler SSA are compatible: each source assignment creates a new internal SSA version. The fresh review’s instruction to make `DIM` single-assignment conflicts with the dossier and is not in the approval record. The approved AdaBasic retirement decision covers CONTRACT, mandatory `END IF`, and removal of PROGRAM, not DIM semantics:

   `lode/language-family/SURFACE-RETIREMENT-POLICY.md:70-77`.

3. Inline `IF` still omits mandatory `END IF`:

   `src/adabasic/syntax_parser.ml:562-610`.

4. Contract-name dispatch ignores checked bodies and freezes policy values:

   `src/adabasic/adabasic_canonical_cli.ml:337-501`.

   The public compiler parses and checks, then still falls through multiple special routes:

   `src/adabasic/adabasic_canonical_cli.ml:515-549`.

5. The context residual accepts only an exact REQUIRE-before-ACCEPT nest:

   `src/adabasic/basic_context_residual.ml:71-101,183-195`.

6. `Basic_eval` is explicitly a reference interpreter, not compiler semantics:

   `src/adabasic/basic_eval.mli:1-5`.

   It also cannot retain individual REQUIRE messages because `BasicCore` drops them:

   `src/adabasic/basic_eval.mli:85-87`.

### Ada/BASIC ergonomics

AdaBasic is the closest to a credible language at the checking phase. Its contract/function syntax, explicit terminators, type declarations, definite-assignment analysis, pure functions, and bounded loops form a coherent Ada/BASIC blend.

The main ergonomic failure is the compiler boundary. A user can write and check a meaningful program, but compilation may:

- reject it as an unknown canonical shape;
- host-fold it;
- select an unrelated validator by contract name;
- or use a residual that covers only one exact statement nest.

This makes the checker an attractive façade over a different compiled language.

The end state should preserve:

- mandatory `END IF`;
- source-level local rebinding, lowered to SSA;
- immutable parameters/constants;
- pure functions;
- no by-reference parameters;
- bounded `FOR EACH`;
- no unrestricted `WHILE`, `DO`, recursion, I/O, or hidden effects.

### Minimal intended programs that currently fail or do not lower

General pure function:

```basic
CONTRACT Arithmetic
TARGET Cardano.PlutusV3

FUNCTION Twice(X AS Integer) AS Integer
  RETURN X + X
END FUNCTION

VALIDATOR Main SPENDING
  REQUIRE Twice(3) = 6
  ACCEPT
END VALIDATOR
END CONTRACT
```

Current result: parses and checks; no general function/call UPLC lowerer.

Branch semantics:

```basic
CONTRACT Branch
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
  DIM X AS Integer
  X = 1
  IF X = 1 THEN
    ACCEPT
  ELSE
    REJECT "bad branch"
  END IF
END VALIDATOR
END CONTRACT
```

Current result: checked structured control is not generally lowered.

Dossier-intended local rebinding:

```basic
DIM Count AS Integer
Count = 0
Count = Count + 1
REQUIRE Count = 1
ACCEPT
```

Current result: checker accepts; reference evaluator rejects the second assignment. Intended resolution requires approval, but the dossier supports rebinding lowered to SSA.

Enum and selection:

```basic
TYPE State ENUM (Open, Closed)

DIM Current AS State
Current = Open

SELECT CASE Current
  CASE Open
    ACCEPT
  CASE Closed
    REJECT "closed"
END SELECT
```

Current result: checked enum/control support does not have general lowering.

Bounded list traversal:

```basic
TYPE Keys LIST OF PaymentKeyHash MAX 16

FUNCTION CountSigned(
  Tx AS TxInfo,
  Keys AS Keys
) AS Integer
  DIM Count AS Integer
  Count = 0
  FOR EACH Key IN Keys UP TO 16
    IF Tx.SignedBy(Key) THEN
      Count = Count + 1
    END IF
  NEXT Key
  RETURN Count
END FUNCTION
```

Current result: checker-level language only; selected signer-count residuals are unrelated exact shapes and can omit a live bound.

General datum record and match:

```basic
TYPE Vesting RECORD
  Beneficiary AS PaymentKeyHash
  Deadline AS PosixTime
END RECORD

VALIDATOR Main SPENDING
  WITH Context.Datum AS Vesting
    REQUIRE Context.Tx.SignedBy(Beneficiary)
    REQUIRE Context.Tx.Validity.StartsAtOrAfter(Deadline)
    ACCEPT
  ELSE
    REJECT "bad datum"
  END WITH
END VALIDATOR
```

Current result: only a narrow exact context-residual nest lowers.

Static module:

```basic
IMPORT Payments

VALIDATOR Main SPENDING
  REQUIRE Payments.PaidEnough(Context.Tx, Beneficiary, 40)
  ACCEPT
END VALIDATOR
```

Current result: no module/import system.

---

# Karda

## Support matrix

| Capability | Parse | Static semantics | Lowering | Runtime | Test position |
|---|---:|---:|---:|---:|---|
| Program/module/validator structure | —; file is bindings plus requires | — | route inferred externally | △ | gap |
| Modules/imports/composition | — | — | — | — | — |
| Bindings/scope | ✓ immutable named dependencies | ✓ | △ fused bindings | △ | T |
| Constants/variables/assignment | immutable only | ✓ | △ | △ | T |
| Parameters/returns/functions | not language identity | — | — | — | — |
| User procedures/recursion | not appropriate | — | — | — | — |
| Array/declarative flow | ✓ | △ | △ exact fusions | △ | T |
| Pattern/rules/query | not applicable | — | — | — | — |
| Integers/booleans | ✓ | ✓ | △ arithmetic predicates | △ | T |
| Strings/bytes/characters | String literals; hash op | weak nominal split | △ source operands can be replaced | △ | partial |
| Decimal/fixed point | — | — | — | — | — |
| Binary float | — | — | — | — | correct non-goal |
| Dense/keyed arrays | ✓ | ✓ axes/bounds | △ small Array IR | △ | checker/reference-heavy |
| Lookup/Option | ✓ | ✓ `Option_array` | — | H reference | T check/reference |
| Boolean reductions | ✓ | ✓ | — | H reference | T |
| Scan/generic each/alignment | ✓ | rejected | — | H/— | negative tests |
| Group/join/sparse Value/audit form | — current | — | — | — | mostly dossier intent |
| Records/enums/sets/maps/tuples | no user ADTs; structural projections | limited schema | △ special | △ | sparse |
| Operators/conversions | broad array syntax | narrower checked set | much narrower IR | △ | phase-separated tests |
| Context/domain types | predefined projections | ✓ selected schemas | △ special projections/fusions | △ | T by island |
| Purpose/transaction effects | no source program header | inferred by route | △ fragment routes | △ | route tests |
| Diagnostics/maps | spans lack filename | good phase errors | installed exception API is weak | — | T |
| Formatter/tooling | syntax formatter API | CLI `check` compiles | no general explain | teaching eval | partial |
| Boundedness | no general source bound declaration | schema may carry bound | ! default schemas/walks unbounded | ! | T pins omission |
| General lowering/runtime | — | — | △ two or three idiom fusions | △ | no general coverage |

The current syntax contains many useful array operations:

`src/karda/syntax.mli:24-76`.

The checked language is already narrower:

`src/karda/typed.mli:3-47,104-149`.

Generic each, scan, alignment, and strict greater-than are rejected during checking:

`src/karda/typed.ml:343-370,408-414`.

The Array IR is narrower again. It rejects operations that already checked successfully:

- SHA: `src/karda/array_ir.ml:64-72`;
- Boolean reductions: `:85-90`;
- lookup: `:110-111`.

### Material defects

1. A Karda “program” has no module, validator, target, purpose, context parameter, schema declaration, or source-level bound. It is only bindings and requirements:

   `src/karda/syntax.mli:59-76`.

2. Default transaction schemas give outputs, signatories, mint, and inputs unbounded axes:

   `src/karda/typed_schema.ml:122-148`.

3. Array-live explicitly omits a maximum unless supplied externally, but the source cannot declare one:

   `src/karda/array_live.ml:342-385`.

4. Array-live recognizes only authority-once, mint-exactly-one, and their conjunction:

   `src/karda/array_live.ml:153-313`.

5. FC01/FC05 specialization can bake beneficiary, custodian, or minimum values even where the source reads datum fields:

   `src/karda/surface.ml:1527-1627`; `src/karda/fc05_live.ml:495-576`.

6. The public compiler still chains narrowing, script argument, older routes, and vector fallback:

   `src/karda/surface.ml:1628-1745`.

7. `compile_auto` reports errors by exceptions and later recovers spans from text:

   `src/karda/surface.ml:1747-1767`.

### K/array-language ergonomics

Karda should not copy Pascal or AdaBasic. Immutable named expressions, rank-aware operations, keyed axes, reductions, scans, masks, lookup, alignment, and audit-normal transformations are its proper identity.

The current surface begins that language but stops before its defining operations become executable. It currently behaves like a recognizer for a few transaction-array idioms.

A coherent Karda endpoint needs:

- explicit module/validator/target/purpose and schema headers;
- source-visible bounds on all ledger arrays;
- dense and keyed array types;
- axes in types and diagnostics;
- lookup returning Option;
- reductions, filter/mask, scan, explicit alignment;
- group and bounded joins;
- sparse `Value`;
- audit-normal output;
- no general mutable variables or procedures;
- a small, statically known combinator/lambda vocabulary rather than unrestricted functions.

### Minimal intended programs that currently fail or do not lower

Checked Boolean reduction:

```k
authorized: ["a1"; "a2"; "a3"]
signed: authorized in tx`signatories
ok: |/ signed
require["one authorized signer"] ok
```

Current result: Boolean reduction can check but Array IR rejects it.

Checked lookup:

```k
keys: ["alice"; "bob"]
amounts: [10; 20]
paid: amounts[keys ? "bob"]
ok: paid >= 20
require["lookup"] ok
```

Current result: lookup reaches `Option_array` in checked/reference semantics but has no Array IR/UPLC lowering.

Scan:

```k
amounts: [10; 20; 30]
running: +\ amounts
ok: 60 in running
require["running total"] ok
```

Current result: scan parses, then the checker rejects it.

Explicit alignment:

```k
expected: keyed["alice"; "bob"] [10; 20]
actual: keyed["bob"; "alice"] [20; 10]
same: &/ align[expected; actual]
require["aligned values"] same
```

Current result: alignment syntax is recognized, but checked support is rejected and no lowering exists.

Generic each:

```k
payloads: ["a"; "b"]
digests: sha256' payloads
ok: &/ (digests = expected)
require["digests"] ok
```

Current result: specialized syntax exists, but generic each is rejected; SHA also has no Array IR lowering.

Source-bound transaction traversal:

```k
module PaidTo
validator spending max_outputs 64
credentials: credential' tx`outputs`address
matches: credentials = beneficiary
paid: +/ lovelace' (tx`outputs`value where matches)
require["minimum paid"] paid >= minimum
```

Current result: no program/schema/bound header; recognized paid-to routes can source external specialization values.

Keyed group/join:

```k
paid_by_credential:
  group_sum[credential' tx`outputs`address;
            lovelace' tx`outputs`value]
required:
  join[beneficiaries; paid_by_credential]
require["all paid"] &/ (required`paid >= required`minimum)
```

Current result: group/join are part of the intended identity but absent from the current surface and lowering.

---

# CardaLog

## Support matrix

| Capability | Parse | Static semantics | Lowering | Runtime | Test position |
|---|---:|---:|---:|---:|---|
| Program/module structure | declarations/facts/rules/query | ✓ | △ exact program families | △ | checker/planner strong |
| Modules/imports/composition | — | — | — | — | — |
| Predicate declarations | ✓ modes/determinism/multiplicity | ✓ | △ bounded-auth and recognizers | △ | T |
| Variables/bindings/scope | ✓ per-rule variables | ✓ modes/groundness | △ exact routes | H/△ | T |
| Assignment/mutability | not applicable | — | — | — | correct |
| Parameters/results | predicate arguments and modes | ✓ | △ | H/△ | T |
| Functions/procedures | predicates are abstraction | ✓ | △ | H/△ | T |
| Recursion | parses | SCC/stratification analysis | deferred | — | negative/planner tests |
| Rules/query | ✓ | ✓ finite scheduling | △ one-rule shapes | H reference subset | T |
| NAF | ✓ | ✓ ground/stratified checks | △ bounded-auth exact form | H reference | T |
| Aggregates | Count/Sum | ✓ selected forms | △ recognizers only | H reference | T |
| Integers/booleans | Integer; relational truth | ✓ | △ comparisons | △ | T |
| String/bytes/characters | String and Atom/Named | ! weak distinction | △ exact PKH decoders | △ | T |
| Decimal/fixed point | — | — | — | — | — |
| Binary float | — | — | — | — | correct non-goal |
| Set/bag semantics | multiplicity declarations | ✓ planner model | △ | H | partial |
| Records/enums/options/compound terms | compound parses | rejected without declarations | — | — | negative tests |
| Maps/arrays/tuples | relation representation only | △ | — general | — | — |
| Operators/conversions | equality, comparisons, aggregates | ✓ | △ exact patterns | H/△ | T |
| Ledger/context/domain types | Named nominal types and relation registry | ✓ limited | △ special context relations | △ | T |
| Six purposes | no general source validator/purpose construct | — | △ residual narrowing islands | △ | route tests only |
| Diagnostics/maps | good typed errors internally | ✓ | ! wrappers can discard them | △ maps | missing hostile default-route tests |
| Formatter/plan/explain/tooling | broad commands advertised | mostly bounded-auth path | compile has fallback | teaching eval | partial |
| Boundedness | no general bound syntax | planner needs external bound | ! signatory bound omitted | ! | partial |
| General lowering/runtime | — | — | △ recognizers | △ | no general coverage |

The syntax has modes, determinism, bag multiplicity, facts, rules, query, Count/Sum, and comparisons:

`src/cardalog/syntax.mli:23-105`.

The checked IR is real and valuable:

`src/cardalog/checked.mli:9-152`.

### Material defects

1. Exact 56-hex strings can become payment-key hashes. Atoms are also accepted for any `Named` nominal type:

   `src/cardalog/checked.ml:238-270`.

   Bare atoms are normal Datalog syntax, so they should not be banned globally. The problem is that a nominal ledger type can accept an unchecked symbolic atom and later a recognizer can assign it frozen bytes.

2. Compound terms parse but are rejected because constructor declarations are not implemented:

   `src/cardalog/checked.ml:290-293`.

3. The planner does not lower or evaluate. It explicitly defers positive recursion and accepts bounds from outside the language:

   `src/cardalog/planner.mli:1-9,22-29,134-152`.

4. The reference executor explicitly defers source queries, recursion, compound terms, context integration, and UPLC:

   `src/cardalog/reference_executor.mli:1-4`; `src/cardalog/reference_executor.ml:443-471,703-716`.

5. `Cardano_relations` is a fixture registry, not a generic ScriptContext relation decoder:

   `src/cardalog/cardano_relations.mli:1-9`.

6. Bounded-auth accepts one exact rule/declaration family:

   `src/cardalog/bounded_auth_plan.ml:228-301`.

   Its source has no bound, so the lowerer passes no signatory maximum:

   `src/cardalog/bounded_auth_cps.ml:55-74`.

7. Default compile discards a bounded-auth error and falls through:

   `src/cardalog/cardalog_tooling.ml:1336-1350`.

8. Family ports ignore all checked errors except one selected code, then run shape recognizers:

   `src/cardalog/family_ports.ml:350-371`.

   Several recognizers are extremely weak:

   - signer count: `:182-203`;
   - FC05 claim: `:205-215`;
   - custodian: `:277-280`;
   - paid sum with hardcoded `"ben"`: `:303-311`.

9. Exact retained hostile probes show programs rejected for recursive negation can still compile to custodian UPLC:

   `lode/critical-review/ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md:17-71`.

10. Existing direct `Surface.compile` tests verify that arbitrary typed programs get “no general route,” but do not exercise the public bounded-auth-to-family fallback that causes the P0:

    `test/cardalog/test_cardalog.ml:3900-3963`.

### Prolog/Datalog ergonomics

CardaLog should be a finite typed Datalog, not a Prolog emulator. Predicates, relations, modes, determinism, ground stratified negation, finite aggregates, and bounded closure fit smart contracts well.

It should not add:

- cut;
- assert/retract;
- dynamic databases;
- unification over open terms;
- unbounded depth-first search;
- unrestricted meta-programming.

The current checker is the best foundation for that endpoint. The compiler is not a compiler for that checked language; it is a set of exact and loose recognizers beside it.

### Minimal intended programs that currently fail or do not lower

Generic acyclic rule:

```prolog
pred allowed(role::out) is nondet.
pred can_spend(role::out) is nondet.

allowed(admin).
can_spend(Role) :- allowed(Role).
```

Current result: checks, but there is no generic rule lowering.

Generic join:

```prolog
pred owns(payment_key_hash::out, token_name::out) is nondet.
pred signed(payment_key_hash::out) is nondet.
pred can_move(token_name::out) is nondet.

can_move(Token) :- owns(Key, Token), signed(Key).
```

Current result: scheduling/checking foundation exists; general joins do not lower.

Ground stratified negation outside the exact bounded-auth family:

```prolog
pred allow(payment_key_hash::out) is nondet.
pred blocked(payment_key_hash::in) is semidet.
pred valid(payment_key_hash::out) is nondet.

allow(alice).
blocked(bob).
valid(Key) :- allow(Key), not blocked(Key).
```

Current result: reference/check support is partial; renaming or changing the exact bounded-auth shape loses lowering.

Generic aggregate:

```prolog
pred tx_output(payment_key_hash::out, integer::out) is nondet.
pred total_paid(payment_key_hash::in, integer::out) is semidet.

total_paid(Key, Paid) :-
  sum(tx_output(Key, Amount), Amount, Paid).
```

Current result: Sum is parsed/checked, but only special paid-to recognizers lower it.

Count with threshold:

```prolog
pred authorized(payment_key_hash::out) is nondet.
pred tx_signatory(payment_key_hash::out) is nondet.
pred enough(integer::out) is semidet.

enough(Count) :-
  count((authorized(Key), tx_signatory(Key)), Count),
  Count >= 2.
```

Current result: no generic Count/join lowering; source has no explicit live signatory bound.

Bounded transitive closure:

```prolog
bound delegation_depth = 8.

pred delegates(payment_key_hash::out, payment_key_hash::out) is nondet.
pred controls(payment_key_hash::in, payment_key_hash::out) is nondet.

controls(A, B) :- delegates(A, B).
controls(A, C) :- delegates(A, B), controls(B, C).
```

Current result: positive recursion is detected and deferred; no source-bound closure construct exists.

Compound datum:

```prolog
type vesting = vesting(payment_key_hash, integer).
pred datum(vesting::out) is semidet.
pred mature(payment_key_hash::out) is semidet.

mature(Ben) :- datum(vesting(Ben, Deadline)), valid_after(Deadline).
```

Current result: compound terms parse but checker rejects them without constructor declarations; no Data lowering exists.

---

# Purpose-gating audit

This is a material omission from the existing fresh review.

`Backend_input.purpose` is metadata only. Its own interface says the backend does not read it:

`src/backend/backend_input.mli:41-49`.

`Compile.compile_from_cps` does not inspect it. The architecture and state documents therefore overstate the implementation when they call it load-bearing:

- `lode/ARCHITECTURE.md:146`;
- `lode/STATE.md:36,134`.

Actual enforcement occurs only when a frontend or shared residual builder inserts a `Purpose_gate` term. `Residual_sc_fragment.term` applies the recorded guard and fails closed if a decoded-context fragment reaches finalization without one:

`src/backend/residual_sc_fragment.ml:5653-5695`.

## Frontend inventory

- **PasCard:** current canonical-v2 FC01/FC03/FC05-style paths use `with_decoded_context ~purpose:Guard_spending`, for example `src/pascard/canonical_v2.ml:569-580,954-990`. The script-record/narrowing path maps and explicitly declares all six purpose variants: `src/pascard/script_record.ml:79-93,216-226`. Older Ast-to-CPS routes can merely stamp backend metadata; metadata is not proof of a gate.

- **AdaBasic:** `Basic_context_residual` maps all six enum values but immediately restricts the implemented route to Spending and inserts the fragment guard: `src/adabasic/basic_context_residual.ml:34-40,308-326`. Several canonical signer/context routes also use `with_decoded_context`. By contrast, `Basic_ir.compile_program` only puts `p.purpose` into `Backend_input`: `src/adabasic/basic_ir.ml:1384-1401`. Its advertised six-purpose `purpose_accept` programs are therefore ungated: `src/adabasic/basic_ir.ml:1896-1928`. Manual residuals such as the lovelace program decode `TxInfo` and only stamp metadata: `src/adabasic/residual.ml:382-455`. These artifacts can run under the wrong purpose unless their CPS body independently checks ScriptInfo.

- **Karda:** script-argument and narrowing paths use purpose-bearing redeemer binders or `declare_purpose`: `src/karda/script_argument.ml:961-989`; `src/karda/narrowing.ml:1830-1840`. Array-live uses minting residual fragments that record `Guard_minting`, so finalization inserts a gate: `src/karda/array_live.ml:400-473`; shared fragment evidence at `src/backend/residual_sc_fragment.ml:1516-1520,1740-1744`. This covers selected routes, not a source-level program-purpose system.

- **CardaLog:** bounded-auth and many FC paths use Spending fragments, for example `src/cardalog/bounded_auth_cps.ml:45-80`. Narrowing maps and declares all six variants: `src/cardalog/residual_sc_narrowing.ml:1476-1489,1663-1672`. Several older RelCore/fixture/smoke inputs only carry metadata. A `purpose = Some Spending` record is not evidence of enforcement.

Required gate: for every emitted artifact, mutate only ScriptInfo purpose in a real V3 context. The artifact must reject every purpose except the declared one. This must be a public source-to-eval test, not a record-field assertion.

---

# Shared substrate gaps versus frontend gaps

## Shared P0 gaps

1. **Purpose metadata is not enforcement.**

   Make backend admission either:

   - require a proof/capability that the CPS program contains the declared purpose gate; or
   - insert the gate centrally from a typed context parameter.

   A metadata-only `purpose` must not be described as load-bearing.

2. **No universal bound contract.**

   `Residual_sc_fragment` offers optional maximums. Omitting them produces unbounded walks:

   `src/backend/residual_sc_fragment.mli:84-97,127-155`.

   Every frontend currently has at least one route that omits a maximum.

3. **Provisional ABI/domain schema.**

   Kernel schema and value types remain host-oriented/provisional and do not define a complete Data codec:

   `src/kernel/schema.mli:1-27`; `src/kernel/value.mli:1-20`.

4. **The common fixture model is incomplete.**

   `Sc_fixture` models only Spending and Minting:

   `src/kernel/sc_fixture.mli:29-35`.

   This makes “all six purposes tested” impossible at the common runtime layer.

5. **CPS is untyped and source spans are mostly lost.**

   `Cps_builder` accepts spans, but CPS terms do not store them:

   `src/backend/cps_builder.mli:14-17`; `src/backend/cps_builder.ml:20-22`.

   Maps depend on frontend-maintained name-location side tables.

6. **Text and ByteString are not type-safe in common CPS.**

   `VString` becomes UPLC String, while concat/length primops map to ByteString builtins:

   `src/cps/cps_ast.mli:20-45`; `src/uplc/codegen_textual.ml:117-118,199`.

7. **Host integers leak into residual interfaces.**

   CPS supports `Z.t`, but frontend/residual builders often take OCaml `int`. This creates artificial lowering limits and inconsistent numeric claims.

## Shared P1 gaps

- a typed, target-aware checked-lowering interface before untyped CPS;
- a canonical nominal ledger-type and codec catalogue;
- `Option`-returning safe decoders rather than partial shape assumptions;
- static collection-bound evidence carried into lowering;
- a static module linker with content locks;
- structured `result` APIs for parse/check/lower/eval in all frontends;
- caller-supplied Data evaluation for every language;
- a generated capability ledger distinguishing parse/check/reference/lower/runtime/test.

## Frontend-specific gaps

- **PasCard:** lexical environment, scalar declarations, active expressions, functions, control, user data types.
- **AdaBasic:** general BasicCore lowering, coherent source rebinding semantics, removal of name dispatch.
- **Karda:** source program/schema/bounds, complete checked-to-Array-IR coverage, keyed/group/join operations.
- **CardaLog:** generic finite rule lowering, source bounds, constructor declarations, default-route typed-error dominance.

---

# Coherent end-state policy

## Numeric policy

- `Integer` must be arbitrary precision throughout source, checked IR, residual builders, CPS, and UPLC.
- `Natural`, `Lovelace`, `Quantity`, `PosixTime`, indices, and bounds should be nominal integer types with checked domains.
- Host `int` is acceptable only after an explicit checked conversion for a compiler-side data structure. It must not limit a source value that remains an on-chain integer.
- No binary `Float`. It is nondeterministic across conventional expectations, expensive, and unnecessary for ledger policy.
- Add `Fixed<scale>` or `Decimal<scale>` only after a real contract need. Implement it as a nominal scaled integer with explicit rounding, overflow/domain rules, and conversions. It is not a prerequisite for v1 completeness.

## Text and bytes

- Separate `Bytes` and restricted UTF-8 `Text`.
- `Character` should be a Unicode scalar value only if a real on-chain use case exists. Otherwise omit it.
- Hashes, keys, policy IDs, token names, signatures, and transaction IDs need exact-width nominal constructors.
- Do not treat a source string, identifier, symbolic Datalog atom, and payment-key hash as interchangeable.
- Keep broad Unicode processing and locale-sensitive operations as non-goals.

## Functions, procedures, and effects

- PasCard and AdaBasic should have pure typed functions with lexical parameters and values.
- Source-level local rebinding is compatible with pure semantics when lowered to SSA.
- Parameters and imported constants stay immutable.
- No by-reference parameters.
- Procedures are optional statement sugar. They must not hide I/O, state mutation, or validator termination.
- Karda should use immutable named expressions and a closed set of statically bounded array combinators, not imperative procedures.
- CardaLog should use predicates and relations, not imperative functions.
- Observable effects are limited to reading declared context/domain inputs and producing accept or reject. No I/O, mutable global state, nondeterminism, or dynamic code.

## Recursion and traversal

- Reject unrestricted function recursion.
- Permit only:

  - compiler-proven structural recursion over a statically bounded value;
  - explicit bounded folds/traversals with a fail-closed runtime maximum;
  - CardaLog bounded closure with a source-visible depth or finite-domain proof.

- Every live ledger list/map traversal needs a protocol maximum, a source maximum, or an encoded bounded collection type.
- Exceeding a declared runtime maximum must reject, never truncate or silently continue.

## Data types and collections

The shared minimum should be:

- records/products;
- variants/enums;
- `Option`;
- bounded List;
- bounded Set and Map;
- tuples where they reduce noise;
- explicit `Data` conversion at ABI edges only.

Karda additionally needs dense/keyed arrays, axes, alignment, sparse Value, group, and bounded join.

CardaLog needs algebraic constructor declarations so compound terms can be checked and encoded.

## Modules and composition

- static and acyclic;
- qualified imports;
- content-addressed or content-locked;
- compiled and linked before on-chain lowering;
- no dynamic loading;
- explicit exported types/functions/predicates;
- duplicate and cyclic definitions rejected with cross-file spans.

## Midnight

No language currently supports Midnight. Do not count a nominal source type as Midnight support.

The useful future seam is:

- source and checked types that are not hardwired to UPLC;
- a target capability catalogue;
- target-owned context/state/privacy/proof types;
- target-specific codecs and intrinsics;
- clear unsupported-target diagnostics.

Do not invent a “universal” low-level family IR merely to claim dual-backend coverage.

---

# Comparison with the existing fresh review

The existing review is strong and directionally accurate. Its ranking and main P0 source-authority findings should be retained.

## Corrections

1. **AdaBasic DIM single-assignment is not approved.**

   The review says “Decision: DIM remains single-assignment” and later treats a second assignment as an approved P0 rejection:

   `FRESH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md:79-100,511-516`.

   This conflicts with the authoritative AdaBasic dossier’s source-level rebinding and SSA-lowering design:

   `dossier/08-ADABASIC-LANGUAGE-PLAN.md:249-263,370-391`.

   The retirement approval settles mandatory `END IF`, not assignment semantics. This needs a user decision.

2. **`Backend_input.purpose` is not load-bearing.**

   The review repeats the all-purpose picture without finding that the backend field is unused. Purpose support must be scored per route based on inserted gates, not the metadata record.

3. **PasCard arbitrary Integer support is overstated.**

   Parsing/checking uses `Z.t`, but active lowering rejects many values outside host `int`. This is not end-to-end arbitrary Integer support.

4. **PasCard’s active language is even narrower than stated.**

   It has no explicit reject and no general Boolean expression. `Canonical_v2` openly says it is an exact flagship recognizer.

5. **Karda lacks source program identity.**

   The review calls its current program an immutable statement file, but it does not contain target, validator, purpose, context/schema, module, or bound declarations. Those are externally selected.

6. **All-six-purpose claims need route-specific qualification.**

   Enum declarations and metadata stamps do not prove runtime rejection under the other five purposes.

7. **P2 classification is too low for ancestor-defining features.**

   Records/variants/Option, core bounded collections, modules, full nominal ledger types, Karda keyed/group/join operations, and CardaLog finite closure are P1 language-completeness work. Editor polish remains P2.

8. **Test status should remain baseline-qualified.**

   The four full suites passed at `c9b22c4bb`; they were not newly run at current HEAD.

## Useful findings to retain

- AdaBasic contract-name semantic miscompile.
- CardaLog typed-error fallthrough.
- PasCard scalar binding and identifier failures.
- Karda specialization-value problem.
- unbounded residual walks.
- the definition of “full language support” at `FRESH...:574-590`.

---

# Priority register

## P0 — correctness and honesty

### Cross-language

- Make purpose enforcement real and test it with wrong-purpose contexts.
- Require checked/runtime bounds for every live traversal.
- Make parse/check errors authoritative. Never fall through to another semantic route after the current parser owns a source.
- Split static `check` from `compile`.
- Return structured, located lowerer errors with no artifact on unsupported constructs.
- Add source-sensitivity and hostile negative tests.
- Stop advertising parser/check/reference-only constructs as compiled support.

### PasCard

- Unknown identifiers must be located errors, never implicit PKH literals.
- Remove current default fallthrough into retired/scanner routes.
- Make scalar constant syntax truthful.
- Bound FC01 and nested Value walks.
- Stop calling active v2 a Pascal subset until lexical bindings and expressions exist.

### AdaBasic

- Remove contract-name/body-ignoring dispatch.
- Make unconditional reject compile to rejection or fail lowering.
- Implement mandatory `END IF`.
- Resolve DIM rebinding by explicit approval; then align checker, evaluator, and lowering.
- Gate purpose in emitted CPS, not metadata.
- Bound signer/output walks.

### Karda

- Remove external specialization that overrides source operands.
- Add a structured compile result and retire exception/string span recovery.
- Require source or schema bounds on Array-live.
- Ensure selected route/purpose/schema is part of checked source ownership.
- Stop fallthrough once canonical array parsing succeeds.

### CardaLog

- Typed parse/check/planner errors must dominate all fallbacks.
- Delete or isolate loose recognizers from the default typed route.
- Bound signatory traversal.
- Prevent atoms from becoming frozen ledger bytes without a declared conversion.
- Add hostile public-CLI tests for recursive negation and source mutation.

## P1 — language completeness and ergonomics

- AdaBasic general BasicCore-to-CPS lowering, including pure calls, branches, selection, local SSA, bounded iteration, and datum patterns.
- PasCard lexical scalar language, pure functions, `if`, exhaustive `case`, bounded `for`, records/variants/option.
- Karda complete checked-to-Array-IR coverage for lookup/Option, Boolean reductions, SHA, scan, alignment; then keyed group/join/sparse Value.
- CardaLog generic finite acyclic rules, joins, ground stratified NAF, Count/Sum, comparisons, constructor declarations, and explicit bounded closure.
- static modules/imports for all four;
- common nominal ledger types and codecs;
- purpose-specific context views;
- honest all-six-purpose lowering where advertised.

## P2 — tooling and polish

- consistent parse/check/compile/eval APIs;
- public format/explain for PasCard and Karda;
- filenames in Karda spans;
- retain REQUIRE messages through AdaBasic Core;
- source maps tied to real typed nodes rather than generated names;
- capability manifest generation;
- LSP/editor work after diagnostics stabilize;
- cost and blueprint conformance tests for every general route.

## Sensible non-goals

- full ISO Pascal or Ada;
- unrestricted BASIC `GOTO`, `DO`, `WHILE`, or global mutation;
- unrestricted recursion;
- Prolog cut, assert/retract, dynamic DB, open-ended search, or meta-call;
- binary float;
- locale-sensitive/full Unicode libraries;
- dynamic modules/loading;
- unbounded collection operations;
- general K/q interoperability;
- claiming Midnight before a real backend and codec exists.

---

# Dependency graph and order of work

```text
P0 route ownership and typed-error dominance
        |
        +--> honest parse/check/compile APIs
        |
        +--> hostile source-sensitivity tests
        |
        v
Real purpose gates + canonical V3 ABI/schema
        |
        v
Bound-carrying typed residual substrate
        |
        +--> arbitrary Integer / Bytes / Text cleanup
        |
        +--> nominal ledger codecs
        |
        v
Frontend general lowerers
        |
        +--> AdaBasic BasicCore
        +--> PasCard lexical typed core
        +--> Karda Array IR
        +--> CardaLog finite relational IR
        |
        v
Modules + records/variants/options + composition
        |
        v
Capability ledger, full maps/eval/cost/blueprint gates
        |
        v
Target-capability seam for future Midnight
```

Recommended delivery order:

1. P0 route authority and error dominance across all four.
2. Purpose-gate and bound substrate.
3. Canonical schema/codec and arbitrary-Integer cleanup.
4. AdaBasic general lowering, because its checked language is most ready.
5. PasCard lexical typed core, so it becomes a real Pascal subset.
6. Karda complete existing checked Array IR before adding more operators.
7. CardaLog generic finite acyclic/stratified lowering.
8. Modules and broader data types.
9. tooling, capability generation, cost/blueprint gates.
10. Midnight seam only after the Cardano path is coherent.

---

# Actionable vertical slices

## Slice 0: route authority

**RED**

- AdaBasic `CONTRACT SharedPaidTo` with body `REJECT` emits paid-to UPLC.
- CardaLog program with negative recursion fails `check` but emits an artifact.
- PasCard unknown identifier is accepted as a PKH literal.
- Karda source datum operand can be replaced by a CLI specialization.

**GREEN**

- The current parser owns the source exactly once.
- A parse/check/planner error produces no artifact.
- Mutating a source operand changes behavior/artifact or produces a located error.
- No contract/file name affects policy semantics unless it is a referenced declaration.

## Slice 1: purpose enforcement

**RED**

- Compile an artifact declared Minting and evaluate it under Spending.
- `purpose_accept` artifacts accept every ScriptInfo because only metadata changes.

**GREEN**

- Wrong-purpose evaluation rejects for all six pairwise cases.
- Backend evidence records the inserted gate, not only metadata.
- Every frontend has public source-to-eval purpose tests.

## Slice 2: bounds

**RED**

- Source with an omitted signatory/output/input/policy maximum compiles.
- More than the declared maximum is silently processed or truncated.

**GREEN**

- Every live walk carries a checked maximum.
- Missing maximum is a static error unless a protocol maximum is attached to the type.
- Exceeding the maximum rejects at runtime.
- Tests cover `0`, exact maximum, and `maximum + 1`.

## Slice 3: arbitrary Integer

**RED**

- A valid source Integer greater than `max_int` parses/checks but fails because a residual API expects OCaml `int`.

**GREEN**

- It compiles and evaluates as UPLC Integer.
- Only collection sizes/field indices use bounded host conversions.
- Those conversions have explicit source-domain diagnostics.

## Slice 4: AdaBasic core lowering

**RED**

- A pure function call, branch, enum SELECT, or bounded loop checks but reports no general route.

**GREEN**

- Syntax → BasicCore → typed CPS → UPLC is the sole route.
- Function parameters/results and source rebinding are observable at runtime.
- Recursive call cycles fail checking.
- Name mutations cannot select different semantics.

## Slice 5: PasCard lexical core

**RED**

- scalar constant reports “expected set”;
- unknown name becomes a literal;
- local `if`/function cannot parse or lower.

**GREEN**

- lexical lookup distinguishes declaration references from literals;
- scalar constants and locals lower;
- unknown names are located errors;
- pure functions, `if`, explicit reject, exhaustive case, and one bounded `for` compile and evaluate.

## Slice 6: Karda existing checked operations

**RED**

- lookup/Option, Boolean All/Any, or SHA checks and then fails in Array IR.
- source has no way to declare a transaction-array maximum.

**GREEN**

- every accepted checked operator either lowers or is rejected during checking with a stable capability error;
- lookup, Boolean reduction, and SHA have runtime source-to-UPLC tests;
- source/schema bounds are visible in checked types and runtime overflow behavior.

## Slice 7: CardaLog finite Datalog

**RED**

- a renamed but equivalent finite rule has no route;
- typed error is discarded;
- Sum/Count only work through recognizer names/shapes.

**GREEN**

- generic acyclic rules and joins lower from checked schedules;
- ground stratified NAF lowers;
- Count/Sum operate over declared finite relations;
- negative recursion and unsafe modes produce no artifact;
- relation and fact mutations change runtime results.

## Slice 8: data and modules

**RED**

- two files cannot share a nominal type/function/predicate;
- compound CardaLog terms parse but cannot be declared;
- PasCard/AdaBasic records have no general ABI codec.

**GREEN**

- static acyclic qualified imports;
- locked schema fingerprints;
- records/variants/options round-trip through Data;
- duplicate/cyclic imports have cross-file diagnostics and maps.

## Slice 9: tooling gate

**RED**

- `check` invokes compilation;
- eval uses only a hidden teaching fixture;
- maps have no entry for a source predicate/branch.

**GREEN**

- independent parse/check/compile/eval commands;
- caller supplies real Data;
- every advertised construct has parse/check/lower/runtime/map tests;
- capability ledger is generated from tests and route registration.

---

# Decisions requiring user approval

1. **AdaBasic DIM semantics.**

   Recommend the dossier design: source-level local rebinding, compiled to SSA, with definite assignment and immutable parameters/constants. This is not general mutation. Alternative: make DIM single-assignment, but that is a language-design change and conflicts with the documented function example.

2. **PasCard procedures.**

   Recommend pure functions first. Add procedures later only as pure statement sugar with no by-reference parameters or hidden termination.

3. **Fixed-point decimal.**

   Recommend deferring it until a concrete contract needs it. If approved, use scaled Integer and explicit rounding. Keep Float a non-goal.

4. **Text/character scope.**

   Recommend `Bytes` plus restricted UTF-8 `Text`; omit general `Character` libraries until needed.

5. **Recursion policy.**

   Recommend no unrestricted user recursion. Approve only bounded structural recursion and CardaLog bounded closure with runtime guards.

6. **Karda source header and bound syntax.**

   Decide the canonical spelling for module, validator, target, purpose, context schema, and axis maximum. These cannot remain CLI-only if source is authoritative.

7. **Karda operation breadth.**

   Decide whether v1 includes group/join/sparse Value or stops after lookup, alignment, scan, filter, and reduction. Keyed axes and explicit alignment are not optional if Karda is to retain its intended identity.

8. **CardaLog bound and validator selection syntax.**

   Decide how a finite domain, recursion depth, context relation maximum, and validator goal are declared in source.

9. **CardaLog atoms versus exact ledger values.**

   Recommend allowing atoms as ordinary symbolic Datalog values, but requiring explicit constructors/conversions for hashes, credentials, and IDs.

10. **Module identity and content locking.**

    Decide package naming, import roots, lockfile/schema fingerprint format, and artifact identity effects.

11. **Legacy installed API removal.**

    Approved default-surface retirement does not by itself define the compatibility plan for installed OCaml APIs. Choose immediate breaking removal or a short deprecation window.

12. **All-six-purpose advertisement.**

    Decide whether the first complete release supports all six in every language or advertises only purposes with general source-owned lowering. Do not count metadata-only artifacts.

---

# How close is each language to full support?

These are qualitative engineering estimates, not test percentages.

- **AdaBasic: about one-third complete.** The parser/checker and reference semantics cover much of a coherent language, but the general compiler is largely missing and current special dispatch is unsafe.

- **CardaLog: about one-quarter complete.** Its typed finite-Datalog analysis is strong, but generic relational lowering, source bounds, context integration, and safe default routing are absent.

- **Karda: about one-quarter complete.** It has a useful array syntax/type foundation and a few real fused runtime paths, but defining array operations, source program identity, bounds, and checked-to-IR completeness are missing.

- **PasCard: about one-sixth complete.** Several real validators and ABI fragments work, but active v2 is a narrow exact-policy DSL. Lexical scalar programming, functions, ordinary control, user data types, composition, and general lowering remain to be built.

The shortest honest summary is:

> The repository has four promising frontend/checker prototypes and many valuable UPLC residual components. It does not yet have four complete languages. Full support begins when each language has one source-authoritative route, every checked construct either lowers or fails at a named phase, every live traversal and purpose is enforced in emitted UPLC, and tests observe source semantics rather than recognizer selection.
