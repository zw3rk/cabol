# Shared Cardano Semantics and ABI

## 1. Purpose

This document defines the semantic contract that all frontends must share. Syntax may differ; these meanings may not.

The first target is Plutus V3 with the single-argument entry convention reported by CABOL:

```text
validator = λ ctx → body
ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
```

The exact ledger layout must continue to come from one versioned source such as the existing `src/common/plutus_v3.ml`, after extraction into a language-neutral package.

## 2. Nominal type catalogue

Frontends may choose different spelling, but their typed ASTs should distinguish at least:

```text
Integer
Bool
ByteString
Text                    compile-time or trace-only unless encoding is specified
Data
Unit
Option<T>
List<T, Bound>
Map<K, V, Bound>
Set<T, Bound>

PosixTime
Interval<PosixTime>
TxId
OutputIndex
OutputRef
PolicyId
AssetName
AssetId
Quantity
Lovelace
Value
DatumHash
ScriptHash
PaymentKeyHash
StakeKeyHash
Credential
Address
TxInput
TxOutput
TxInfo
ScriptPurpose
SpendingContext<D, R>
MintingContext<R>
CertifyingContext<R>
RewardingContext<R>
VotingContext<R>
ProposingContext<R>
```

Nominality matters. A `PaymentKeyHash` is not freely interchangeable with a `ScriptHash` merely because both are bytes.

## 3. Script purpose model

### 3.1 Spending

Typed view:

```text
SpendingContext<Datum, Redeemer> {
  tx: TxInfo,
  datum: Datum,
  redeemer: Redeemer,
  own_input: TxInput,
  own_output_ref: OutputRef,
  own_script_hash: ScriptHash
}
```

The actual Plutus V3 `ScriptInfo` representation determines which fields are available. The shared decoder must reject purpose mismatch or malformed context.

### 3.2 Minting

```text
MintingContext<Redeemer> {
  tx: TxInfo,
  redeemer: Redeemer,
  own_policy_id: PolicyId
}
```

### 3.3 Certifying, rewarding, voting, proposing

Each receives a purpose-specific view that makes the current certificate, reward credential, voter/proposal information, or governance action explicit. A generic context escape hatch may exist for expert code, but normal code should be purpose-typed.

## 4. Accept and reject semantics

All languages compile to one of two outcomes:

- **accept/succeed** — evaluation reaches the backend success convention;
- **reject/fail** — evaluation reaches a UPLC error, optionally preceded by a development trace.

A source `require(condition, code, message)` means:

```text
if condition then continue else reject(code, message)
```

Diagnostic messages are not consensus data and may be stripped in production optimisation. Numeric or symbolic codes should be stable in source artifacts even when runtime traces are removed.

## 5. Time and validity intervals

### 5.1 No `CurrentTime`

A Cardano validator observes a transaction validity interval, not a trusted clock reading. All frontends must avoid APIs that encourage this false model.

### 5.2 Required primitives

```text
starts_at_or_after(interval, t)
starts_after(interval, t)
ends_at_or_before(interval, t)
ends_before(interval, t)
contains_time(interval, t)
contained_in(interval_a, interval_b)
overlaps(interval_a, interval_b)
is_finite_lower(interval)
is_finite_upper(interval)
```

### 5.3 Bound semantics

The reference model must represent:

- negative infinity and positive infinity;
- finite lower/upper bounds;
- inclusive and exclusive endpoints.

Every convenience function must specify its behaviour for infinities and endpoint inclusivity.

Example family-wide vesting policy:

- claim branch: validity interval starts at or after the deadline;
- early-refund branch: validity interval ends strictly before the deadline;
- each branch requires the appropriate signature.

There is no ambiguous midpoint “current time” evaluation.

## 6. Multi-asset `Value`

### 6.1 Normative model

A `Value` is a finite sparse mapping:

```text
PolicyId × AssetName → Integer
```

ADA/lovelace uses the ledger-defined representation but participates in the same semantic operations.

### 6.2 Normal form

- missing key means zero;
- zero-quantity entries are removed in semantic normal form;
- equality is independent of map ordering and redundant zeros;
- quantities may be negative in mint/burn contexts where the ledger permits;
- conversion to/from Data must preserve the ledger encoding.

### 6.3 Operations

```text
zero
singleton(asset, quantity)
quantity_of(value, asset)
plus(a, b)
minus(a, b)
negate(a)
normalize(a)
equals(a, b)
covers(available, required)
only_asset(value, asset)
policy_slice(value, policy)
assets(value)
sum(values)
```

`covers(a, b)` is the pointwise partial order `∀ asset. a[asset] ≥ b[asset]`. It is not ordinary scalar comparison and must not be implemented as negated equality or map containment.

### 6.4 Karda alignment

Karda may expose `Value[asset]` as a sparse named-axis vector, but its `+`, `-`, equality, and `covers` operations must call this normative semantic implementation. Key alignment is by `AssetId`, never by position.

## 7. Credentials and signatures

### 7.1 Credential model

```text
Credential = PaymentKey(PaymentKeyHash) | Script(ScriptHash)
```

Stake credentials require their own nominal distinction where appropriate.

### 7.2 Signature check

`signed_by(tx, key_hash)` succeeds when the key hash is present in the transaction’s required signatory evidence as defined by the Plutus V3 API.

The API should not accept a general `Credential` and silently return false for scripts. The caller should select a key credential explicitly or pattern-match.

### 7.3 Threshold checks

A shared helper should:

- deduplicate expected signers;
- reject malformed threshold greater than signer count;
- count unique matching transaction signatories;
- expose cost proportional to signer and signatory bounds.

## 8. Inputs, outputs, and continuing outputs

Required operations include:

```text
find_input(tx, output_ref)
own_input(context)
outputs_at_script_hash(tx, hash)
continuing_outputs(context)
value_paid_to(tx, credential)
datum_of(output, schema)
reference_inputs(tx)
consumes(tx, output_ref)
```

Partial lookup must return `Option`, a result with diagnostics, or require an explicit uniqueness condition. There should be no hidden “first output wins” helper.

## 9. Collection identity and order

The reference model distinguishes:

- ledger list order where the API defines an ordered list;
- semantic sets such as deduplicated signer sets;
- bags/multisets where duplicate rows matter;
- keyed maps requiring unique keys;
- tables whose row identity may be the original transaction index.

CardaLog and Karda must declare when an operation discards order or multiplicity. Scalar languages should use named helpers rather than ad hoc list code for common ledger queries.

## 10. Data schemas and ABI locks

### 10.1 Schema declaration

User-defined boundary types must identify:

- constructor names and integer tags;
- field order and field names;
- field schemas;
- optional/default policy;
- language version;
- schema version;
- compatibility intent.

### 10.2 Lock file

Every compiled contract should emit or consume a deterministic schema lock, for example:

```json
{
  "schemaVersion": 1,
  "language": "pascard",
  "languageVersion": "0.1.0",
  "types": {
    "VestingDatum": {
      "encoding": "plutus-data",
      "constructors": [
        {
          "name": "VestingDatum",
          "tag": 0,
          "fields": [
            {"name": "beneficiary", "type": "PaymentKeyHash"},
            {"name": "refunder", "type": "PaymentKeyHash"},
            {"name": "deadline", "type": "PosixTime"}
          ]
        }
      ]
    }
  }
}
```

The exact JSON format is proposed, not fixed. The requirement is stable, reviewable ABI metadata.

### 10.3 Cross-language schemas

Two languages may intentionally consume the same datum/redeemer schema. Compatibility should be checked structurally against the lock, not inferred from similar source declarations.

### 10.4 Compatibility classes

- **identical ABI:** same constructor tags, field order, and primitive encodings;
- **decoding compatible:** new decoder accepts old data but encoding may differ;
- **source compatible:** source still compiles but on-chain data or script hash changes;
- **semantic only:** behaviour is equivalent but ABI is unrelated.

Release notes must name the class.

## 11. Blueprint and source-verification artifacts

The shared artifact layer should generate:

- CIP-57 blueprint from the locked schema and validator metadata;
- source map from language source to UPLC;
- source-verification manifest compatible with CABOL’s CIP-171 path;
- compiler and dependency versions;
- target ledger and UPLC versions;
- optimization level;
- source hashes and schema-lock hash;
- final script hash where binary output is available.

## 12. Bounds and resource semantics

### 12.1 Bound categories

```text
Static(N)            compile-time fixed
Guarded(N)           runtime length checked against N before iteration
ProtocolDerived(P)   bound derived from target protocol/transaction-size rules
Unbounded            forbidden on-chain
```

### 12.2 Guarded operations

For a source loop declared `up to 64`, semantics are:

```text
require(length(xs) <= 64, COLLECTION_BOUND_EXCEEDED)
then iterate over xs
```

The bound is not merely an optimizer hint.

### 12.3 Cost reports

The compiler should report:

- static operation counts where exact;
- symbolic formulas such as `base + n*per_output`;
- declared bounds and inserted guards;
- measured pluc budgets for fixtures;
- materialization/fusion decisions for Karda;
- join-plan cardinalities for CardaLog.

## 13. Malformed Data policy

Every validator boundary decoder must have explicit behaviour for:

- wrong constructor tag;
- wrong field count;
- wrong primitive kind;
- integer outside source subtype;
- duplicate map keys where uniqueness is required;
- recursive or oversized data beyond declared bound.

Default policy: reject with a stable schema diagnostic. No frontend may crash the compiler or generate an accidental always-accept branch for malformed data.

## 14. Reference semantics package

A pure OCaml reference model should be executable independently of CPS and UPLC. It powers:

- language interpreters;
- property-based generators;
- semantic differential tests;
- documentation examples;
- CardaLog off-chain evaluation;
- Karda array/table tests;
- comparison of O0–O3 output.

The model is not consensus code, but discrepancies between it and compiled UPLC are release blockers.

## 15. Semantic review checklist

A new shared primitive is accepted only when it has:

1. a precise type;
2. prose semantics;
3. malformed-input behaviour;
4. endpoint/order/multiplicity rules;
5. host reference implementation;
6. CPS implementation;
7. positive, negative, and boundary tests;
8. cost characterisation;
9. source-map behaviour;
10. at least one cross-language fixture where applicable.
