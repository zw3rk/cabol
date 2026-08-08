# Karda — Detailed Language and Implementation Plan

## 1. Executive definition

**Karda** is a statically typed, keyed-array and relational data language for Cardano validators.

The name expands to:

> **Keyed-Array Relational Data Algebra**

Its design draws from APL, K, and q, but its semantic centre is Cardano:

> **Transactions are tables. Values are keyed vectors. Validators are equations.**

Karda is intended for finite bulk transformations, reconciliation, aggregation, allocation, conservation, and invariant checking over transaction inputs, outputs, assets, signers, schedules, and table-shaped datum state.

## 2. Motivation

### 2.1 Arrays are the unit of thought

Cardano validators repeatedly operate over collections:

- inputs and reference inputs;
- outputs and continuing outputs;
- signatories;
- minted asset quantities;
- withdrawals, certificates, votes, and proposals;
- table-shaped datum entries;
- multi-asset `Value` maps;
- obligations, payouts, positions, reserves, and state rows.

Scalar code asks the author to write iteration and accumulation mechanics. Karda makes the bulk relationship primary.

Scalar formulation:

```text
for each obligation:
  find all outputs to the recipient;
  sum the matching values;
  check the sum covers the obligation.
```

Karda formulation:

```text
due  = obligations grouped and summed by recipient
paid = outputs grouped and summed by payment credential
require paid lookup-aligned to due covers due
```

### 2.2 The niche

Karda is strongest for:

- treasury batch payouts;
- token baskets and portfolio invariants;
- DEX reserve and conservation checks;
- auction bid tables;
- batched order settlement;
- reward allocation;
- governance vote/proposal tables;
- matrix- or schedule-shaped protocol state;
- audit queries over a transaction.

It is not intended to be the easiest language for a single signature check. AdaBasic or PasCard may be clearer there.

## 3. Design principles

1. Arrays, tables, and keyed vectors are first-class typed values.
2. Every axis has identity; positional coincidence is not semantic alignment.
3. `Value` is a sparse keyed vector over `AssetId` using shared semantics.
4. Table schemas and key uniqueness are static where possible.
5. Collection sizes are finite and bounded or guarded.
6. Lookup defaults and missing keys are explicit.
7. Null does not exist as an ambient value; use `Option<T>`.
8. Concise expressions have a deterministic audit-normal expansion.
9. Canonical source is readable ASCII; optional glyph rendering is a view.
10. The compiler preserves array/table semantics in Array Core long enough to fuse and cost operations before CPS lowering.

## 4. Symbols, ASCII, and auditability

APL and K traditions are symbol-dense. Aiken deliberately favours readable modern keywords. Karda should learn from both.

### 4.1 Canonical source policy

- canonical files use ASCII;
- a restrained set of K-like adverbs is accepted where it conveys standard array structure:
  - `'` each/map;
  - `/` reduce;
  - `\` scan;
- relational/table operations use words: `select`, `from`, `where`, `by`, `join`, `lookup`, `align`, `rekey`;
- domain operations use words: `covers`, `paid_to`, `credential`, `normalize`;
- single-character variable names are permitted locally but not encouraged in public schemas;
- tacit trains and deeply overloaded punctuation are excluded from version 1.

### 4.2 Optional glyph view

The formatter/editor may render a reversible Unicode view, for example conventional APL glyphs for reduce or membership. The stored source and compiler diagnostics remain ASCII-based. A reviewer never needs a special keyboard.

### 4.3 Audit-normal form

Every validator can be expanded:

```text
karda audit-normalize contract.karda
```

The expansion:

- names each map, filter, group, join, lookup, and reduction;
- states axis/key alignment;
- states bounds and materialisations;
- replaces overloaded verbs with typed operation names;
- makes defaults and missing-key behaviour explicit;
- preserves source links.

## 5. Type model

### 5.1 Scalars

```text
Int
Nat
Bool
Bytes
Text
Data
PosixTime
PolicyId
AssetName
AssetId
PaymentKeyHash
Credential
Address
OutputRef
Value
```

### 5.2 Dimensions and axes

```text
row
asset
signer
input
output
```

An axis is a named type-level identity with a cardinality constraint:

```text
row <= 64
asset <= 256
signer <= 16
```

Two arrays with equal runtime length but different axes do not zip implicitly.

### 5.3 Arrays

```text
Int[row]
Value[output]
Bool[signer]
Int[row, column]
```

Shape is part of the checked type. Dynamic dimensions carry symbolic bounds.

### 5.4 Keyed axes

```text
Amount[asset keyed AssetId]
Paid[recipient keyed Credential]
```

Working shorthand:

```text
Value[asset]
```

where the shared `Value` type fixes `AssetId` as key and sparse integer quantity as payload.

### 5.5 Tables

```k
 type Payout[row] = table {
   recipient : Credential[row]
   asset     : AssetId[row]
   amount    : Positive<Int>[row]
 }
```

A table is a finite columnar relation whose columns share the `row` axis.

### 5.6 Keyed tables

```k
keyed table by recipient {
  recipient : Credential[row]
  value     : Value[row]
}
```

Construction requires unique keys unless an explicit grouping aggregate resolves duplicates.

### 5.7 Option and missing values

```text
Option<Int>[row]
```

There is no implicit null. A lookup must:

- return `Option<T>`;
- supply `default:...`;
- or be statically proven total over the key domain.

## 6. Dense, sparse, and table representations

### 6.1 Dense arrays

Useful for:

- fixed small matrices;
- schedules with known shape;
- aligned columns and boolean masks;
- vector arithmetic with explicit axes.

Dense array size must be bounded.

### 6.2 Sparse arrays

Useful for:

- multi-asset `Value`;
- keyed obligations;
- maps where most key-domain entries are zero or absent.

Sparse semantics use keys, not index positions. Duplicate keys require explicit combine policy.

### 6.3 Tables

Tables retain row identity and schema. Relational operations may discard order only when declared. Transaction tables include source index columns so identical outputs remain distinct.

## 7. Working syntax

### 7.1 Module and declarations

```k
module Treasury.Payout

target Cardano.PlutusV3

import Cardano.Tx
import Cardano.Value

type Payout[row] = table {
  recipient : Credential[row]
  asset     : AssetId[row]
  amount    : Positive<Int>[row]
}
```

### 7.2 Bindings

```k
paid: value_sum tx.outputs.value
mask: payment_credential'[tx.outputs.address] = recipient
```

A label followed by `:` creates an immutable binding. Rebinding is an error in version 1.

### 7.3 Each/map

```k
f' x
f'[x; y]
```

The second form maps a binary function over explicitly aligned arrays. Axis checker determines whether arrays already share axes or require `align`.

Named equivalent in audit form:

```text
map(f, x)
zip_map(f, align(x, y))
```

### 7.4 Reduction

```k
+/ amounts
&/ checks
|/ checks
value:+/ values
```

The optional type/domain prefix resolves overloaded reduction explicitly. Empty reduction identity is defined per operator; reductions without a total identity return `Option`.

### 7.5 Scan

```k
+\ amounts
```

Produces prefix sums over the named axis. On-chain use requires a bounded output shape and often materialises; the cost report must say so.

### 7.6 Filter

```k
rows where mask
```

Output row axis has a runtime cardinality bounded by the input axis. Filtering preserves relative row order unless converted to a relation/set.

### 7.7 Select/group

```k
select value:+/value
by recipient:payment_credential'[address]
from tx.outputs
```

This is q-like grouping syntax. The result is a keyed table by `recipient`.

### 7.8 Lookup

```k
lookup[paid; due.recipient; default:0v]
```

`0v` is the zero `Value`. Without `default`, result is `Option<Value>[recipient]`.

### 7.9 Join

```k
due left join paid on recipient
```

Join kind is mandatory: `inner`, `left`, `semi`, `anti`. Key uniqueness and multiplicity determine result cardinality. A many-to-many join requires an explicit bound.

### 7.10 Alignment

```k
align[x; y; on:asset; missing:0]
```

No implicit positional alignment across keyed axes. Arithmetic on `Value` invokes shared sparse key alignment automatically because the type fixes its semantics; general sparse arrays require explicit policy.

## 8. Shape and axis checking

### 8.1 Example

```text
amount  : Int[row]
asset   : AssetId[row]
price   : Int[asset]
```

`amount * price` is illegal because `row` and `asset` differ. Valid alternatives:

```k
amount * lookup[price; asset]
```

or an explicit join/alignment.

### 8.2 Constraint language

Validator parameters may declare:

```k
validator payout[row <= 64; asset <= 256]
```

Constraints propagate through operations:

- filter: `out_row <= row`;
- group: `group <= row`;
- unique: `key <= row`;
- inner join: requires key uniqueness or a product bound;
- scan: output shape equals input;
- reduction: removes an axis.

### 8.3 Runtime guards

A bound not derivable from schema inserts a source-visible guard. The audit report states:

```text
Guard KARD-BOUND-001: count(tx.outputs) <= 64
Required by binding `paid` at payout.karda:18:1–21:20
```

## 9. Value algebra

### 9.1 Type

```text
Value = Sparse<Int>[asset keyed AssetId]
```

### 9.2 Operations

```k
0v
unit[asset; quantity]
a + b
a - b
normalize a
a = b
a covers b
policy[a; policy_id]
quantity[a; asset_id]
```

### 9.3 Alignment

Value addition/subtraction/equality/covers align by `AssetId`. Missing entries are zero. Zero entries are removed in normal form. Order is irrelevant.

### 9.4 No scalar ordering

`a < b` is not accepted for `Value` in version 1. Use `covers` and equality so partial-order meaning is explicit.

## 10. Tables derived from ScriptContext

Suggested typed views:

```text
tx.inputs : table[input] {
  index       : Nat[input]
  ref         : OutputRef[input]
  address     : Address[input]
  value       : Value[input]
  datum       : Data[input]
}

tx.reference_inputs : table[reference_input] { ... }

tx.outputs : table[output] {
  index       : Nat[output]
  address     : Address[output]
  value       : Value[output]
  datum       : Data[output]
}

tx.signatories : PaymentKeyHash[signer]
tx.mint : Value
```

Purpose-specific context supplies `own_input`, `own_policy_id`, and related values.

## 11. Validator form

```k
validator payout[row <= 64]
[p : Payout[row]; tx : Tx] -> Valid
{
  ...
  require["message"] condition
}
```

The actual backend entry remains one `ctx` argument. The source signature is a typed projection supplied by the compiler.

A validator body’s final expression must be `Valid` or terminate with `reject`. `require` conjoins a condition with a stable source diagnostic.

## 12. Canonical example — treasury payout

This preserves the prior design sketch.

```k
module Treasury.Payout

type Payout[row] = table {
  recipient : Credential[row]
  asset     : AssetId[row]
  amount    : Positive<Int>[row]
}

validator payout[row <= 64]
[p : Payout[row]; tx : Tx] -> Valid
{
  due:
  select value:+/unit'[asset; amount]
  by recipient
  from p

  paid:
  select value:+/value
  by recipient:payment_credential'[address]
  from tx.outputs

  got:
  lookup[paid; due.recipient; default:0v]

  require["every obligation is covered"]
  &/ (got.value covers due.value)
}
```

### 12.1 Semantic reading

1. Convert each `(asset, amount)` row to a singleton Value.
2. Group payout rows by recipient and sum Values to obtain `due`.
3. Group transaction outputs by payment credential and sum Values to obtain `paid`.
4. Lookup each due recipient in paid, defaulting missing recipients to zero Value.
5. Require every paid Value to cover the corresponding due Value.

### 12.2 Audit-normal expansion

```text
binding due_rows:
  for each row r in p, construct singleton_value(p.asset[r], p.amount[r])

binding due:
  group due_rows by p.recipient
  combine duplicate recipient groups with Value.plus
  result key axis: recipient
  maximum groups: row <= 64

binding paid_credentials:
  map payment_credential over tx.outputs.address
  reject any address without a payment credential if policy requires one,
  otherwise classify it as None and exclude explicitly

binding paid:
  group tx.outputs.value by paid_credentials
  combine duplicate credentials with Value.plus
  maximum groups: guarded count(tx.outputs)

binding got:
  left lookup due.recipient in paid
  missing key default: Value.zero

requirement:
  for every recipient key in due,
  Value.covers(got.value[key], due.value[key])
```

The address-without-payment-credential policy must be fixed in the library; it cannot be hidden by the compact expression.

## 13. Example 2 — exact one-shot mint

```k
module Mint.OneShot

validator mint_one
[param : { issuer:PaymentKeyHash; seed:OutputRef; name:AssetName };
 tx : MintingTx] -> Valid
{
  expected: unit[AssetId[tx.own_policy_id; param.name]; 1]

  require["seed output is consumed"]
    |/ (tx.inputs.ref = param.seed)

  require["issuer signed"]
    param.issuer in tx.signatories

  require["mint is exactly the configured token"]
    tx.mint = expected
}
```

`|/` reduces the boolean input mask with `any`. Membership is a named operation in audit form.

## 14. Example 3 — threshold treasury

```k
module Treasury.Threshold

type Treasury = {
  signers   : Set<PaymentKeyHash, max 16>
  threshold : Range<Int, 1, 16>
}

validator spend
[d : Treasury; tx : SpendingTx] -> Valid
{
  signed: d.signers in tx.signatories
  count: +/ int'[signed]

  require["threshold does not exceed signer set"]
    d.threshold <= count d.signers

  require["enough authorised signatures"]
    count >= d.threshold
}
```

The exact syntax for scalar `count` versus binding named `count` should be adjusted to avoid shadowing; the example’s semantic intent is fixed.

## 15. Example 4 — constant-product reserve invariant

Illustrative state-transition check:

```k
module Dex.ConstantProduct

type PoolState = {
  asset_x : AssetId
  asset_y : AssetId
  fee_num : Positive<Int>
  fee_den : Positive<Int>
}

validator swap
[state : PoolState; tx : SpendingTx] -> Valid
{
  old: tx.own_input.value
  next_rows: tx.continuing_outputs where
             script_hash'[address] = tx.own_script_hash

  require["exactly one continuing pool output"]
    count next_rows = 1

  next: first next_rows.value

  x0: quantity[old; state.asset_x]
  y0: quantity[old; state.asset_y]
  x1: quantity[next; state.asset_x]
  y1: quantity[next; state.asset_y]

  require["reserves remain positive"]
    (x1 > 0) & (y1 > 0)

  require["constant product does not decrease"]
    x1 * y1 >= x0 * y0
}
```

A real AMM requires fee-adjusted input/output equations, token-preservation rules, datum checks, overflow considerations in other runtimes, and exact continuing-output identity. Karda’s advantage is visibility of the invariant, not automatic economic correctness.

## 16. Relational operations and multiplicity

### 16.1 Grouping

Grouping preserves all rows through an aggregate. A group without an aggregate returns a nested table only if bounded nested materialisation is supported; version 1 should prefer explicit aggregates.

### 16.2 Joins

Cardinality rules:

- unique-key left join: output rows equal left rows;
- unique-key inner join: output rows ≤ left rows;
- many-to-many join: output bound requires product or declared cap;
- anti/semi join: output rows ≤ left rows.

### 16.3 Duplicate keys

Keyed-table construction from duplicate keys is an error unless source uses:

```k
group ... by key combine value:+/
```

No “last row wins” default.

## 17. Partial functions

Potentially partial operations:

- `first` on empty array;
- index access;
- lookup without default;
- division by zero;
- `min`/`max` of empty array;
- decode of Data;
- conversion of address to payment credential.

Policy:

- return `Option`;
- require a proven non-empty/refinement condition;
- or provide `require`/default syntax.

The compiler performs flow-sensitive refinement where straightforward:

```k
require["one output"] count xs = 1
x: first xs
```

After the requirement, `first xs` is safe on the success continuation.

## 18. Array Core

Suggested nodes:

```ocaml
type axis = {
  id : Axis_id.t;
  key_type : Type.t option;
  bound : Bound.t;
  ordered : bool;
}

type expr =
  | Scalar of scalar
  | Array of axis list * element_type * array_source
  | Table of axis * column list
  | Map of function_id * expr list
  | Reduce of reduction * axis * expr
  | Scan of scan_op * axis * expr
  | Filter of expr * mask
  | Group of group_spec * expr
  | Join of join_kind * key_spec * expr * expr
  | Lookup of lookup_spec * table * keys
  | Align of align_spec * expr list
  | Sparse of sparse_spec
  | Kernel of Cardano_op.t * expr list
  | Require of diagnostic_code * expr
```

Every node carries:

- source span;
- type and axes;
- cardinality formula;
- totality/refinement facts;
- estimated cost;
- materialisation/fusion status.

## 19. Array optimization

### 19.1 Safe optimizations

- map fusion;
- filter fusion;
- map-reduce fusion;
- projection pushdown;
- filter pushdown before grouping/join where semantics permit;
- eliminate unused table columns;
- combine Value singleton construction with grouping;
- short-circuit `all`/`any`;
- use keyed lookup witness instead of full scan when explicitly supplied and checked.

### 19.2 Semantic constraints

Optimization may not change:

- row multiplicity;
- stable order where observable;
- key/default behaviour;
- error timing where a source `require` or partial operation is observable;
- Value normalization;
- source-map attribution.

### 19.3 Auditability

The compiler emits both pre-optimization and selected-plan Array Core summaries. Cost improvements should not make source meaning harder to inspect.

## 20. Lowering to CPS

- transaction tables become bounded lists with projected fields;
- maps and filters become specialised folds;
- reductions become accumulators;
- `all`/`any` become short-circuit continuations;
- groups lower to bounded association structures, sorted folds, or repeated scans depending bounds and benchmark evidence;
- joins lower according to uniqueness/cardinality plan;
- sparse Value operations call shared kernel primitives;
- fused pipelines lower as one traversal;
- no `TSelect`; projected fields are decoded/bound explicitly;
- source map records each fused source operation.

A key prototype question is whether current CPS primops and list helpers support efficient grouping. If not, extend the shared backend deliberately rather than smuggling Karda-specific operations into CABOL transforms.

## 21. Cost model

Karda’s compiler must expose symbolic cost before UPLC measurement:

```text
payout:
  construct due singleton values: O(row)
  group due: O(row²) scan plan or O(row log row) sorted plan
  group outputs: O(output²) scan plan
  lookup paid for due: O(row * paid_groups)
  final covers: O(row * assets_per_value)
```

The initial backend may use simple scans for small bounds. The language should not imply that table syntax is automatically efficient. Cost reports and release thresholds determine viable operations.

## 22. Audit artifacts

Karda emits:

- inferred types and axis identities;
- shape constraints and guards;
- table schemas and key uniqueness;
- alignment/default report;
- pre/post Array Core;
- fusion and materialisation plan;
- symbolic cardinality and cost formulas;
- measured UPLC size/CPU/memory;
- audit-normal source;
- source map to fused UPLC.

## 23. Diagnostics

```text
KARD-E1004 cannot align axis row with axis asset by position
KARD-E1107 lookup has missing-key possibility; return Option or specify default
KARD-E1202 keyed table recipient contains duplicate keys without combine rule
KARD-E1305 many-to-many join has no finite output bound
KARD-E1401 reduction min/ requires a non-empty proof or Option result
KARD-E1508 scan materializes an array whose bound is not accepted on-chain
KARD-E2103 Value comparison `<` is undefined; use covers/equality
KARD-W3002 selected grouping plan is quadratic at declared bound 64
```

## 24. Is Karda the computational core for the family?

The array/table IR may become a useful shared optimisation library for operations such as:

- value paid to credential;
- grouping outputs;
- signer masks;
- conservation checks;
- bounded table joins.

However:

- PasCard and AdaBasic should not be forced to adopt Karda’s source semantics;
- CardaLog proof and mode semantics do not reduce naturally to array syntax at the source level;
- CABOL compatibility should not depend on a new array optimizer;
- the existing stable hinge is CPS, not Array Core.

Recommended decision: Karda remains a sibling frontend. Reusable Array Core kernels may be called by other lowerings only after independent semantic and cost tests prove value.

## 25. Testing strategy

### Type/shape

- axis mismatch;
- key-domain mismatch;
- bounds and constraint solving;
- table column shape consistency;
- duplicate keys;
- Option/default handling;
- refinement after `require`.

### Algebra

- map/reduce/scan laws for bounded arrays;
- group/join multiplicity;
- order preservation;
- sparse normalization;
- Value operations against shared reference model;
- fusion equivalence;
- empty and singleton cases.

### Compiled

- Array Core interpreter vs CPS/UPLC;
- unfused vs fused differential;
- O0–O3 backend differential;
- cardinality/cost scaling at declared bounds;
- malformed Data and context;
- source maps for fused pipelines.

### Cross-language

Implement vesting, threshold treasury, one-shot mint, batch payout, and reserve invariant in at least PasCard/AdaBasic/Karda where natural. Require semantic agreement, not identical source or UPLC bytes.

## 26. Implementation work packages

### KARD-0 — array/table interpreter

- scalar/vector/table types;
- named axes and bounds;
- map/filter/reduce;
- host interpreter and formatter.

### KARD-1 — sparse Value and keyed lookup

- shared Value semantics;
- key axes;
- Option/default;
- one-shot mint and simple payout.

### KARD-2 — Array Core and CPS MVP

- map/reduce/filter lowering;
- spending/minting context views;
- compiled examples.

### KARD-3 — group and keyed tables

- grouping semantics;
- duplicate policies;
- treasury payout;
- cost report.

### KARD-4 — joins and fusion

- bounded joins;
- map/filter/reduce fusion;
- audit-normal form;
- source maps for fused operations.

### KARD-5 — scans and higher-rank subset

- only after cost evidence;
- fixed/small dense matrices;
- reserve/schedule examples.

### KARD-6 — tooling and audit preview

- LSP shape hover;
- axis/key diagnostics;
- plan viewer;
- external K/q/APL and Cardano review.

## 27. Release acceptance criteria

- named axes prevent accidental positional alignment;
- Value uses shared sparse semantics;
- no ambient null or implicit lookup default;
- every group/join/scan has a finite cardinality plan;
- audit-normal expansion is deterministic and source-linked;
- fused/unfused/reference results agree;
- cost reports expose non-linear plans;
- professional formatter and LSP;
- payout and conservation examples are clearer enough to justify the paradigm;
- no claim that Karda is a universal family core without evidence.

## 28. Main risks

| Risk | Mitigation |
|---|---|
| Symbol density harms review | ASCII canonical source, restricted verbs, audit-normal form. |
| Array abstractions hide expensive nested scans | Symbolic cost, plan report, bounds, release thresholds. |
| Shape system becomes research-heavy | Start with named 1-D axes and tables; defer broad rank polymorphism. |
| Group/join backend is inefficient | Early CPS benchmark spike and simple bound-limited plans. |
| Value treated as positional vector | Shared keyed sparse type, explicit alignment tests. |
| Language becomes q clone rather than Cardano DSL | Cardano-specific types, context tables, bounded validator focus. |

## 29. Open design questions

1. Exact canonical use of `'`, `/`, and `\` versus named functions.
2. Whether optional glyph view belongs in version 1 tooling.
3. Shape syntax and constraint solver complexity.
4. Whether tables preserve order by default after grouping.
5. Initial group representation and algorithm in CPS.
6. Whether `scan` is worth on-chain inclusion in version 1.
7. Whether dense matrices are on-chain or analysis-only initially.
8. How to model addresses without payment credentials in grouped payout queries.
9. Whether audit-normal form is valid source that can roundtrip, or a read-only report.
10. Whether selected Array Core kernels should later be callable from PasCore/BasicCore/RelCore.
