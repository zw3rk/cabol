# CABOL Property-Based Testing Design

> Last updated: 2026-07-19

This document specifies the intended property-based testing framework
for CABOL. It extends the existing QCheck corpus properties into a
target-aware system that can test generated CABOL source, generated
ledger/witness scenarios, shrinking, replay, and future backend parity.

The property syntax in this document is a design target. Target
directives and much of the Midnight source syntax already exist; see
`STATE.md` for the exact implemented subset.

## Current State

CABOL already has a small property suite in
`test/property/test_compiler_properties.ml`. It samples existing
`test/contracts/*.cabol` files and checks:

- compile determinism;
- optimized compilation determinism at O1, O2, and O3;
- corpus totality through the compile pipeline.

That suite is useful and should stay. It is not a complete property
testing framework because it does not generate new programs, shrink
failures, replay minimized sources, or test source-level semantic
properties against independent oracles.

`test/property/test_generated_properties.ml` now also owns an explicit
typed source-syntax seed layer. The
`generated-source-syntax-models` property renders typed cases for
`ASSERT OUTPUT ... FROM ... REPLACING ... BY ...`, selected
reference-input `CONTAINING ASSET` filters, Blaster theorem native
arithmetic/grouping, `MAP-OF` lookup plus iteration, and
`EVALUATE MATCHING WHEN CONSTR ... WHEN OTHER`; each rendered case is
parsed, validated, and checked against the expected AST constructor.
As of 2026-07-19, each of those five source families has a positive
case, a valid regression seed, and a parser-negative seed checked by
machine diagnostic code. This is still a first typed seed layer, not the
full shrink/replay oracle.

## Goals

The framework should catch bugs that fixed examples and golden tests
miss:

- parser and validation edge cases across generated source shapes;
- mutable-state leaks in fresh-name counters and source-map state;
- true optimizer fixpoint regressions once the property suite gains an
  optimized-term reoptimization check;
- arithmetic, branch, and loop semantic mismatches;
- Cardano UPLC accept/reject regressions under `pluc`;
- Midnight privacy-flow regressions around witnesses and disclosure;
- target-boundary size failures, especially cases where classic COBOL
  would silently truncate but CABOL must raise a local ZK circuit
  generation diagnostic, classified as `input-adapter` for public entry
  arguments and ledger snapshots, or `proof-setup` for witness returns;
- cross-target drift for the pure source subset shared by Cardano and
  Midnight.

Property tests are off-chain verification metadata. They must never
change generated UPLC, Compact, ZKIR, keys, or on-chain semantics.

## Review Decisions for Generators

Property generation, shrinking, and replay must follow the same
CABOL/Midnight rules as hand-written source:

- emit deterministic hashes as `FUNCTION PERSISTENT-HASH(...)`, never as
  a host `CALL`, except in an explicit invalid-profile diagnostic test;
- model `OCTET-VECTOR LENGTH N` as byte-vector storage
  (`PIC X(N) USAGE IS OCTET-VECTOR`) and `ZK-FIELD-ELEMENT` as scalar
  storage (`PIC 9(78) USAGE IS COMPUTATIONAL-X`);
- choose byte-vector versus field-scalar declarations from the generated
  value's semantic role, not from its apparent width. A 32-byte hash
  preimage, digest, public key, nonce, signature, or message fragment is
  still a byte-vector case; `PIC 9(78) USAGE IS COMPUTATIONAL-X` and
  `ZK-FIELD-ELEMENT` are scalar-field cases, not generic "private ZK"
  spellings;
- preserve disclosure direction as `source TO target`, using either
  `MOVE source TO target WITH DISCLOSURE` or
  `DISCLOSE source TO target`;
- classify overwide entry arguments and ledger snapshots as local
  `input-adapter` failures, and overwide witness returns as local
  `proof-setup` failures. Shrinking may reduce a 100-byte `PIC X(64)`
  counterexample to 65 bytes, but never to a truncated 64-byte success
  and never to `EXPECT REJECTS`.

## Source-Language Contract for Properties

The property framework must use the same source language as the normal
compiler. It does not get alternate spellings for deterministic hashes,
disclosure, or ZK-oriented storage types.
This is a conformance requirement, not a pretty-printer preference:
`MIDNIGHT_ZKIR_TARGET_DESIGN.md` is the source of truth for Midnight
syntax, and property generation consumes that contract instead of
inventing a property-only dialect.
The property model should therefore keep the same canonical source
record the compiler keeps: original spelling, canonical `PIC` shape,
canonical `USAGE`, semantic domain, and boundary phase. Syntactic sugar
may change the printed form, but it must not change that record.
In particular, the generator must not turn `FUNCTION
PERSISTENT-HASH(...)` into `CALL "PERSISTENT-HASH"`, must not shrink or
pretty-print `OCTET-VECTOR LENGTH N` as `PIC 9(78)`, must not repair
`DISCLOSE target FROM source` by swapping operands, and must not model
overwide boundary inputs by applying classic COBOL truncation before the
adapter sees the value.

The property model therefore stores typed intent before it stores text.
A generator may choose explicit PIC/USAGE or accepted sugar, but the
minimized counterexample must keep the same syntactic category, storage
domain, and failure phase that the real compiler sees from hand-written
CABOL.

The replay artifact should therefore record both the printed source and
the normalized compiler intent for each generated value or statement.
For the Midnight review cases, that means at least:

- intrinsic-expression intent for `FUNCTION PERSISTENT-HASH(...)`;
- canonical byte-vector or scalar-field storage metadata after sugar
  expansion;
- disclosure source and target identifiers in source-to-target order;
- the original overwide payload length and its local failure phase when
  testing adapter or proof-setup errors.

Shrinking may simplify around those records, but it must not rewrite
them into a different language construct. A failing case that changes
`FUNCTION PERSISTENT-HASH(...)` into `CALL "PERSISTENT-HASH"`, turns
`OCTET-VECTOR LENGTH 32` into `PIC 9(78)`, swaps disclosure operands, or
truncates a 100-byte adapter input to 64 bytes is not smaller; it is a
different test.

The generator therefore has no "helpful" compatibility mode for the old
bulletin-board sketch. It must not convert an invalid hash `CALL` into a
valid intrinsic `FUNCTION`, swap a reversed disclosure, reinterpret an
octet vector as a scalar field, or shorten an overwide adapter payload.
Those transformations would produce a smaller string, but they would also
test a different program and erase the diagnostic under review.

| Generated concept | Positive generated form | Invalid-profile form | Replay and shrinking invariant |
| --- | --- | --- | --- |
| compiler target | `COMPILER-TARGET. CARDANO-UPLC-V3.` or `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` | missing target, unknown target, or aliases such as `PLUTUS-UPLC-V3` | target choice is part of the source, not a test-runner override |
| deterministic hash | `FUNCTION PERSISTENT-HASH(...)` | `CALL "PERSISTENT-HASH" ... RETURNING ...` | pure hashes remain intrinsic expressions in procedure code, `IF` conditions, and property `EXPECT` clauses |
| witness fetch | `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` | implicit-output `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` until by-reference host-call outputs are specified | witness reads remain host/witness effects with explicit output direction |
| byte-vector hash preimage, digest, public key, nonce, signature, or message fragment | `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR` | replaying the same value as `PIC 9(78) USAGE IS COMPUTATIONAL-X` | byte vectors shrink as exact bytes and canonicalize to `PIC X(N) USAGE IS OCTET-VECTOR` |
| field scalar | `ZK-FIELD-ELEMENT`, `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | combining scalar usage with `OCTET-VECTOR LENGTH N` | field elements shrink as scalars and remain range-checked against the backend field |
| disclosure write | `MOVE source TO ledger-target WITH DISCLOSURE`, with alias coverage for `DISCLOSE source TO ledger-target` | `DISCLOSE ledger-target FROM source` | valid disclosure moves preserve source-before-target order; invalid reversed forms are not repaired by swapping operands |
| overwide boundary value | positive profiles generate values that satisfy the lowered ABI width | phase-qualified `EXPECT INPUT-ERROR`, never `EXPECT REJECTS` | preserve the original overwide entry argument, ledger snapshot, or witness return; shrink only to the shortest still-overwide value |

The concrete bulletin-board rule is: when `PASSING-MESSAGE` is declared
as `PIC X(64)`, a generated 100-byte ASCII message supplied to
`POST-MESSAGE` is not a source-level COBOL move and not a contract
rejection. It is the original scenario argument passed to the entry-point
adapter, so the expected result is a local `input-adapter` error before
proof construction. The smallest valid shrink for that class is still
overwide, such as 65 bytes, because a 64-byte replay is a different
property.
Test output may present this class as a local ZK circuit generation
error for humans, but replay metadata and `EXPECT` clauses must keep the
phase-qualified `input-adapter` or `proof-setup` classification.
That terminology is precise: a local ZK circuit generation error stops
scenario adaptation or proof setup before a witness, proof, or
transaction exists. It is not an executable CABOL `REJECT-TRANSACTION`
path and not a verifier rejection submitted to chain.

The `FUNCTION PERSISTENT-HASH(...)` form in an `EXPECT` clause is not an
alternate property syntax. It is the same COBOL-85 intrinsic-function
expression that procedure code uses on the right side of `MOVE`, inside
conditions, or anywhere else an expression is valid. Conversely,
property scenario clauses such as `INITIAL ... FROM expression` and
`WITNESS ... FROM expression` are scenario setup syntax; they do not
make executable `DISCLOSE target FROM source` valid.

At minimum, each generated value records:

- source spelling, so replay can preserve `OCTET-VECTOR LENGTH N` or an
  intentionally invalid `CALL "PERSISTENT-HASH"` fixture;
- canonical post-desugaring `PIC` shape;
- canonical post-desugaring `USAGE` interpretation;
- semantic domain such as ordinary byte/text field, cryptographic byte
  vector, scalar field element, integer, boolean, or Data;
- boundary phase, distinguishing source/local values from entry-point
  inputs, witness returns, and ledger snapshots;
- expected failure class for negative profiles.

This prevents superficially smaller shrinks from changing the case being
tested. A byte-vector counterexample may shrink its payload but must
stay a byte-vector declaration. An invalid hash-call counterexample may
delete unrelated code but must remain a `CALL "PERSISTENT-HASH"` fixture.
An oversized message supplied to `POST-MESSAGE` may shrink from 100 bytes
to 65 bytes when the entry field is `PIC X(64)`, but it must never shrink
to the first accepted 64 bytes or become a source-level assignment that
would rely on classic COBOL truncation semantics. The failing value is
an adapter input, not a value that entered executable CABOL procedure
code.

Initial regression properties should name these decisions directly:

| Property | Required behavior |
| --- | --- |
| `prop_midnight_hash_is_intrinsic_expression` | positive generated sources print `FUNCTION PERSISTENT-HASH(...)`; invalid-profile `CALL "PERSISTENT-HASH" ... RETURNING ...` sources keep that spelling through shrinking and expect the intrinsic diagnostic |
| `prop_midnight_octet_vector_stays_byte_domain` | `OCTET-VECTOR LENGTH N` replays as byte-vector storage, desugars to `PIC X(N) USAGE IS OCTET-VECTOR`, and never shrinks or pretty-prints as `PIC 9(78) USAGE IS COMPUTATIONAL-X` |
| `prop_midnight_disclosure_direction_is_not_repaired` | `MOVE source TO target WITH DISCLOSURE` and `DISCLOSE source TO target` normalize to the same disclosure move, while `DISCLOSE target FROM source` stays an invalid-profile fixture instead of being operand-swapped |
| `prop_midnight_overwide_boundary_values_are_local_errors` | an entry argument or ledger snapshot wider than its declared boundary field expects `EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"`; an overwide witness return expects the same code with `PHASE "proof-setup"`; both shrink only to the shortest still-overwide value and never to `EXPECT REJECTS` |

These properties are regression locks for the source-language decisions,
not merely examples for a pretty-printer. A minimized positive-profile
case must still be valid v1 CABOL. A minimized invalid-profile case must
still contain the construct whose diagnostic is under test: the old hash
`CALL`, the reversed disclosure form, the byte/scalar mixed
declaration, or the overwide boundary payload. Shrinking that "fixes" the
source or truncates the payload has found a bug in the property
framework, not a smaller counterexample.

Property harness implementation checkpoints:

- positive generators emit only the v1 forms for these decisions:
  `FUNCTION PERSISTENT-HASH(...)`, `CALL "GET-LOCAL-WITNESS" RETURNING
  target`, `OCTET-VECTOR LENGTH N` or explicit
  `PIC X(N) USAGE IS OCTET-VECTOR`, scalar-field declarations using
  `ZK-FIELD-ELEMENT` or `PIC 9(78) USAGE IS COMPUTATIONAL-X`, and
  source-to-target disclosure;
- invalid-profile generators may emit the older sketches only when the
  expected result is the matching parser, target, type, or local adapter
  diagnostic. The renderer should label those cases as invalid fixtures,
  not alternate CABOL styles;
- shrinkers preserve the semantic case under test. They may delete
  unrelated declarations or shorten an overwide payload to the smallest
  still-overwide value, but they must not change hash `CALL` into
  intrinsic `FUNCTION`, change bytes into field scalars, swap disclosure
  operands, or truncate a failing boundary value into an accepted value;
- replay files store the original scenario value, canonical PIC/USAGE
  record, semantic domain, and failure phase. A replayed
  `MIDNIGHT-SIZE-001` case must still reach the `input-adapter` or
  `proof-setup` path before any proof, transaction, or
  `REJECT-TRANSACTION` branch exists.

Generated cases have two explicit rendering modes. The positive renderer
emits v1 CABOL source, normalizing the discussion sketch to
`FUNCTION PERSISTENT-HASH(...)`, `PIC X(N) USAGE IS OCTET-VECTOR` or
`OCTET-VECTOR LENGTH N` for byte-vector values,
`ZK-FIELD-ELEMENT` / `PIC 9(78) USAGE IS COMPUTATIONAL-X` for scalar
fields, and `MOVE source TO target WITH DISCLOSURE` or
`DISCLOSE source TO target` for disclosure. The invalid-profile renderer
may emit old spellings such as `CALL "PERSISTENT-HASH"`,
`OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT`, or
`DISCLOSE target FROM source`, but only when the expected result is the
corresponding diagnostic. Shrinking and replay must not migrate a case
from one mode to the other.

Direct-ZKIR artifact replay has one additional preservation rule:
unsupported generic Compact-style calls must remain structured
`function-call` rows carrying `functionName`, argument expression IDs,
argument input wires, and the `unsupported-function-call` readiness
reason. A shrinker or artifact normalizer that collapses
`sha_256(source_value)` or a similar future handoff candidate back into
an opaque `unsupported-compact-expression-shape` row has destroyed the
information a later raw emitter promotion pass needs, even though the
circuit remains blocked and `rawZkirEmitted` remains `false`. This is
now enforced by generated-property direct-emitter fixtures: an
unsupported `poseidon_hash(source_value)` assignment must preserve the
structured plan node, encoder `wire.expr.function-call` opcode, argument
expression/input-wire IDs, contextual `Bytes<32>` output type, stable
`unsupported-function-call` / `MIDNIGHT-DIRECT-UNSUPPORTED-FUNCTION-CALL`
diagnostic, and `rawZkirEmitted: false`; a deliberately opaque
`source_value::opaque` assignment must instead preserve
`compact-expression`, `unsupported-compact-expression-shape`,
`MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE`, and no legacy
fallback marker.

### Property Artifact Obligations

The property runner should persist enough metadata with every failing
case to replay the same language decision that was generated:

- source spelling, so a replay can preserve `FUNCTION
  PERSISTENT-HASH(...)`, `OCTET-VECTOR LENGTH N`, or an intentionally
  invalid `CALL "PERSISTENT-HASH"` fixture exactly where that spelling
  matters;
- canonical `PIC` shape and canonical `USAGE`, so the shrinker can
  reduce payloads without changing a byte-vector value into a field
  scalar or vice versa;
- semantic domain, so the oracle knows whether to apply exact byte
  length checks, scalar-field range checks, ordinary fixed-width byte
  checks, or deterministic intrinsic evaluation;
- failure phase, so local `input-adapter` / `proof-setup` errors remain
  phase-qualified `EXPECT INPUT-ERROR` cases and contract decisions remain
  `EXPECT REJECTS` cases;
- original scenario values, especially overwide entry-point arguments
  and witness returns. Replays should pass the value that reached the
  adapter, not a COBOL-truncated prefix.
- boundary diagnostics metadata: declared field name, canonical `PIC` /
  `USAGE`, expected width or range, supplied width or kind, stable
  diagnostic code, and failure phase. Replays may persist a digest or
  length for private payloads, but should not print raw witness values
  or undisclosed secrets in minimized failure reports.

These obligations are deliberately stricter than a string-only
generator. A minimized counterexample that changes
`OCTET-VECTOR LENGTH 32` into `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or
changes a 65-byte failing argument into its first 64 bytes, has stopped
testing the same bug.

## Architecture

The framework has four layers.

1. **Corpus properties**

   Keep the existing QCheck corpus sampler as the smoke layer. It is
   cheap, exercises real contracts, and guards deterministic codegen.

2. **Generated typed model**

   Generate an internal, typed CABOL model rather than raw strings.
   The model is pretty-printed to CABOL source and then passed through
   the real parser. This prevents the generator from spending most of
   its time producing syntax that cannot possibly validate.

3. **Semantic oracles**

   For a pure deterministic subset, evaluate the generated model with a
   small interpreter and compare that result against compiled execution.
   For `CARDANO-UPLC-V3`, execution uses `pluc` when available. For
   `MIDNIGHT-ZKIR-V1`, execution uses generated Compact/managed
   contract artifacts when the Midnight toolchain is available.

4. **Source-level properties**

   Contracts may carry property declarations in a
   `VERIFICATION DIVISION` / `PROPERTY-TESTING SECTION`. The compiler
   ignores this section for normal artifact generation. Property
   commands consume it to generate tests.

## Remaining Implementation Checklist

This section is the authoritative execution checklist for turning the
design above into the real CABOL property-based testing framework. The
current in-tree property suite is a useful smoke layer, not the complete
framework. The complete framework must generate typed source models,
shrink them without changing the source intent, persist replayable
counterexamples, and compare compiled behavior against independent
oracles or backend artifacts where available.

The checklist is ordered. Work may be prototyped out of order, but a
phase should not be marked done until its exit criteria are met.

### Current Critical Path TODO (2026-07-05)

This is the concrete implementation order for the remaining property
framework work. The phase sections below remain the full specification.

1. Preserve the existing corpus properties as the PBT-A guard:
   keep `test/property/test_compiler_properties.ml` green and keep it
   separate from generated-source failures. This is the always-on smoke
   layer, not the new generator.
2. PBT-B is now implemented:
   `test/property/test_generated_properties.ml` is the second
   generated-property executable. It accepts deterministic seed/count,
   shrink-limit, target, backend-mode, property-name, and replay-output
   flags, and its failure header includes property name, seed, target,
   backend mode, phase, diagnostic code, and replay path when one is
   written. Its first real property is
   `midnight-proof-runner-replay-schema`, which checks the stable
   Midnight proof-runner replay artifact schema across static readiness,
   untrusted successful replay, verified pure-hash success with promoted
   official-direct success, verified fixed-byte, Boolean value, and
   scalar Field constant return successes with no runtime inputs,
   verified scalar and exact `Bytes<32>`
   disclosed ledger-write success through redacted `entryArguments`
   replay rows and structured `ledgerWrites` proof-output validation
   rows, verified witness-backed hash-disclosure success through a
   redacted `witnessReturns` proof-setup row and structured
   `ledgerWrites.author_public_key` proof-output validation row,
   verified source-level constant-only `Uint<64>` arithmetic success for
   `COMPUTE RESULT-VALUE = 1 + 2` with zero replay inputs and a
   structured integer return proof-output row, verified guard-pinned public
   `Uint<64> + 1` success for `IDX=2` / return `3` with a redacted
   `idx : Uint<64>` entry-argument replay row and `IDX-RANGE` guard
   intent,
   verified scalar
   read-only ledger success through a `ledgerSnapshots` replay row,
   verified byte-vector
   read-only ledger success through an exact `Bytes<32>`
   `ledgerSnapshots` replay row, qualified group-leaf read-only ledger
   success with replay under compact leaf name `account_nonce` and
   proof-runner input-contract preservation of
   `sourceName: ACCOUNT-NONCE` / `groupPath: [ACCOUNT-STATE]`, verified
   read-only ledger static `Vector<Bytes<32>>` success with a
   `ledgerSnapshots.ledger_keys` `vectorElements` row and matching
   return proof-output, read-only ledger vector count-mismatch rejection,
   scalar
   ledger snapshot overflow
   rejection, byte-vector ledger snapshot exact-width rejection,
   overwide public-input rejection, invalid replay JSON, non-object
   top-level replay JSON, a missing required `entryArguments` replay
   section, proof-output circuit mismatch, verifier-output circuit
   mismatch, proof-output non-object artifact rejection,
   verification-output non-object artifact rejection, verifier rejection,
   verifier success alias conflict, non-Boolean verifier success alias
   rejection, verified incomplete proof-circuit replay coverage, and
   verified bulletin-board bundle replay success from generated source.
   Pure-hash `successful-replay`, `verified-success`, and
   `overwide-public-input` now source `passing_secret` from typed
   `Generated_model.scenario.inputs`; malformed proof/verifier/contract
   runner mutation cases reuse the generated `verified-success` payload
   while their mutated runner behavior remains harness-owned.
   The bundle case expands both `post_message` and `clear_message`
   replay inputs, asserts complete proof-circuit coverage, digest-binds
   proof/verifier output arrays, and keeps the direct comparison release
   gate blocked as release-ineligible official-direct self-reference
   evidence. It
   also checks the replay artifact's top-level selected external contract
   decision for stable ledger-v8 / ZKIR 2.1 proof-tool and proof-runner
   contracts. The default generated count is now 119 so the
   default run covers all 119 deterministic replay-schema
   scenarios, including scalar Field disclosed-write replay, selected
   same-target Field, Boolean, and exact `Bytes<32>` branch
   ledger-write replay, exact
   `Bytes<32>` identity replay from generated `PURE-IDENTITY-OFFICIAL`
   source plus exact-width short-input rejection, exact `Bytes<5>`
   identity replay from generated `PURE-IDENTITY-BYTES5-OFFICIAL`
   source, `Uint<64>` identity replay from generated
   `PURE-IDENTITY-UINT-OFFICIAL` source plus
   negative/overflow range rejection, scalar Field identity replay from
   generated `FIELD-IDENTITY-OFFICIAL` source plus over-modulus and
   wrong-domain replay-validation failures, verified disclosed
   `MAP-OF BYTESTRING TO INTEGER` assignment insert replay from
   `MAP-LEDGER-WRITE` with its `account_key` entry argument now owned by
   `Generated_model.generated_map_insert_replay_scenario`, witness-hash
   replay plus
   witness-return exact-width proof-setup rejection, Boolean
   identity/domain replay from generated `BOOLEAN-IDENTITY-OFFICIAL`
   source, Boolean-binary branch-return replay from generated
   `PURE-BOOLEAN-BINARY-OFFICIAL` source with six ABI-derived public
   integer entry arguments and `Uint<64>` return `7`, Field-equality
   branch-return replay from generated `PURE-FIELD-EQUALITY-OFFICIAL`
   source with two ABI-derived public scalar Field entry arguments and a
   Field return, source-level scalar Field constant-return
   replay, source-level folded `Uint<64>` constant arithmetic replay,
   zero-input local constant fixed-byte `STRING ... DELIMITED BY SIZE`
   replay from `PURE-CONSTANT-CONCAT-OFFICIAL.join_values`,
   source-level guard-pinned public `Uint<64> + 1` replay from
   `PURE-GUARDED-UINT-INCREMENT-OFFICIAL` and `Uint<64> - 1` replay from
   `PURE-GUARDED-UINT-DECREMENT-OFFICIAL`, plus guarded `Uint<64>` delta
   replays for `IDX + 2`, `2 + IDX`, and `IDX - 2` from
   `PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL`,
   `PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL`, and
   `PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL`,
   `PURE-BOOLEAN-BINARY-OFFICIAL`,
   source-level fixed-byte `STRING ... DELIMITED BY SIZE` / `bytes-concat`
   replay, source-level exact `OCTET-VECTOR LENGTH 32` `LENGTH OF` /
   `length-property` replay, source-level static
   `Vector<Bytes<32>>` / `OCCURS 3 TIMES` `LENGTH OF` replay from
   `PURE-VECTOR-LENGTH-OFFICIAL`, source-level static
   `Vector<Bytes<32>>` / `OCCURS 3 TIMES` direct return replay from
   `PURE-VECTOR-RETURN-OFFICIAL`, source-level static
   `Vector<Uint<64>>` / `OCCURS 3 TIMES` direct return replay from
   `PURE-UINT-VECTOR-RETURN-GENERATED` with `numbers = [7, 8, 9]` and a
   returned `vectorElements` proof output, source-level static
   `Vector<Uint<64>>` / `OCCURS 3 TIMES` membership replay from
   `PURE-UINT-VECTOR-INCLUDES-GENERATED` with `numbers = [7, 8, 9]`,
   `needle = 8`, and Boolean return `true`, source-level static
   `Vector<Bytes<32>>` / `OCCURS 3 TIMES` indexed-read replay from
   `PURE-VECTOR-INDEX-OFFICIAL`, source-level static
   `Vector<Uint<64>>` / `OCCURS 3 TIMES` indexed-read replay from
   `PURE-UINT-VECTOR-INDEX-GENERATED` with `numbers = [7, 8, 9]`,
   `input_idx = 2`, and `Uint<64>` return `8`, source-level fixed-byte
   `FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE)` / `slice-output` replay,
   source-level fixed-byte indexed-read / `index-access-output` replay,
   source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING
   replay,
   generated pure `EXIT-CIRCUIT` and bare `GOBACK` unit-completion replay,
   the generated bulletin-board bundle, and the generated qualified
   group-leaf ledger replay.
   Map-shaped ledger snapshot replay validation now exists in focused
   Midnight backend coverage and generated-property coverage through ABI
   `mapBoundary` metadata and `value.mapEntries`. Generated properties
   also pin the clean blocked `LEDGER-MAP-LOOKUP` shape: the direct plan
   keeps `BALANCES(ACCOUNT-KEY)` as a structured `wire.expr.map-lookup`,
   the replay adapter reports complete read-only evidence for matched
   data, and official/raw ZKIR emission remains false. This is
   deliberately not a generated official-success proof artifact yet:
   official map lookup artifacts cannot be generated honestly until the
   ZKIR target has real map membership/root semantics.
   The generated-property executable also exposes the opt-in
   `midnight-proof-runner-replay-determinism` guard. It runs the same
   positive proof-runner replay-schema matrix twice with identical
   configuration, writes two replay directories, and compares normalized
   wrapper plus raw replay JSON after redacting generated temp paths,
   command/path strings, and path-derived digest fields. This is a
   determinism guard for stable generated replay intent, not a claim that
   current proof-tool temp paths or path-derived digests are byte-stable.
   It stays outside the default `all` property because it intentionally
   reruns the expensive replay-schema matrix.
3. PBT-C is now implemented:
   `test/property/generated_model.ml` defines model types for target,
   backend mode, divisions, sections, declarations, statements,
   expressions, entry points, scenarios, and expected outcomes. The
   model stores stable IDs, source spelling, canonical compiler intent,
   semantic domain, privacy role, boundary phase, and expected failures
   as data. The `generated-model-skeleton` property constructs one
   Cardano scalar program, one Midnight pure-hash program, one Midnight
   scalar disclosed ledger-write program, one Midnight exact
   byte-vector disclosed ledger-write program, one Midnight scalar Field
   disclosed ledger-write program, one Midnight exact byte-vector
   `FUNCTION IDENTITY` assignment-return program, one Midnight
   `Uint<64>` `FUNCTION IDENTITY` assignment-return program, one
   Midnight scalar Field `FUNCTION IDENTITY` assignment-return program,
   one Midnight scalar Boolean `FUNCTION IDENTITY` assignment-return
   program, one Midnight scalar read-only ledger program, one Midnight
   byte-vector read-only ledger program, one Midnight qualified
   group-leaf read-only ledger program, one Midnight fixed-byte constant
   return program, one Midnight source-level fixed-byte
   `STRING ... DELIMITED BY SIZE` concat program with public arguments,
   one Midnight zero-input local constant fixed-byte
   `STRING ... DELIMITED BY SIZE` concat program, one Midnight
   source-level exact-byte `LENGTH OF` program, one Midnight source-level
   static vector `LENGTH OF` program, one Midnight source-level fixed-byte
   `SLICE-BYTES` program, one Midnight source-level fixed-byte
   indexed-read program, three Midnight source-level fixed-byte
   `INSPECT ... REPLACING` mode programs, one Midnight source-level
   fixed-byte `INSPECT ... TALLYING` program, one Midnight source-level
   constant-only `Uint<64>` arithmetic program, one Midnight source-level
   guard-pinned public `Uint<64> + 1` program, one Midnight source-level
   guard-pinned public `Uint<64> - 1` program, one Midnight Boolean value
   constant return program, one Midnight scalar Field constant return
   program, one Midnight pure `EXIT-CIRCUIT` unit-completion program, one
   Midnight pure bare `GOBACK` unit-completion program, one Midnight
   witness-backed hash-disclosure program, one Midnight two-entry privacy
   bulletin-board program, one invalid
   `PLUTUS-UPLC-V3` target case, and one overwide-boundary scenario
   without rendering source. The Midnight pure-hash model carries
   replay scenarios for `successful-replay`, `verified-success`, and
   `overwide-public-input`.
4. PBT-D is now implemented:
   `Generated_model.validate_program` and `validate_scenario` enforce
   canonical declaration invariants before rendering. The model, not the
   renderer, decides whether a value is ordinary bytes, cryptographic
   byte-vector data, scalar field data, private witness data, public
   entry input, ledger snapshot data, or an invalid-profile diagnostic
   fixture. The `generated-model-invariants` property checks valid
   Cardano/Midnight/invalid-target/overwide fixtures and rejects
   octet-vector-to-field reinterpretation, field-to-byte reinterpretation,
   mixed byte/scalar usage, accepted `PLUTUS-UPLC-V3`, missing
   invalid-profile diagnostics, and overwide boundary success.
5. PBT-E is now implemented for the first positive renderer slices:
   `test/property/generated_renderer.ml` emits complete CABOL source
   for the Cardano scalar model, Midnight pure-hash model, Midnight
   scalar disclosed ledger-write model, Midnight exact byte-vector
   disclosed ledger-write model, Midnight scalar Field disclosed
   ledger-write model, Midnight exact byte-vector `FUNCTION IDENTITY`
   assignment-return model, Midnight `Uint<64>` `FUNCTION IDENTITY`
   assignment-return model, Midnight scalar Field `FUNCTION IDENTITY`
   assignment-return model, Midnight scalar Boolean `FUNCTION IDENTITY`
   assignment-return model, Midnight scalar read-only ledger model,
   Midnight byte-vector read-only ledger model, Midnight qualified
   group-leaf read-only ledger model, Midnight fixed-byte constant
   return model, Midnight source-level fixed-byte
   `STRING ... DELIMITED BY SIZE` concat return models for both public
   arguments and zero-input local constants, Midnight source-level
   exact-byte `LENGTH OF` return model, Midnight source-level static
   vector `LENGTH OF` return model, Midnight source-level fixed-byte
   `SLICE-BYTES` return model, Midnight source-level fixed-byte
   indexed-read return model, Midnight source-level fixed-byte
   `INSPECT ... REPLACING` return models, Midnight source-level
   fixed-byte `INSPECT ... TALLYING` return model, Midnight Boolean value
   constant return model, Midnight scalar Field constant return model,
   Midnight source-level constant-only `Uint<64>` arithmetic model,
   Midnight source-level guard-pinned public `Uint<64> + 1` and
   `Uint<64> - 1` models, Midnight pure `EXIT-CIRCUIT` and bare `GOBACK`
   unit-completion models, Midnight witness-backed hash-disclosure
   model, and the two-entry Midnight
   privacy bulletin-board model. It validates the model first,
   uses the v1 Midnight forms
   `FUNCTION PERSISTENT-HASH(...)`, `FUNCTION IDENTITY(...)`,
   `OCTET-VECTOR LENGTH N`, `LEDGER-STORAGE`, `WITNESS-STORAGE`,
   initialized `WORKING-STORAGE`, `CALL "GET-LOCAL-WITNESS" RETURNING
   target`, `GOBACK RETURNING`, and
   `MOVE source TO ledger-target WITH DISCLOSURE`, condition-name
   guards, authored `REJECT-TRANSACTION CODE ...` branches, and parses
   the rendered source through the real parser in
   `generated-model-positive-renderers`.
6. PBT-F is now implemented through the first replay-file guard for the
   deterministic invalid-profile renderer, scenario, direct-emitter
   artifact, seeded invalid-family, seeded invalid-shrinker-lock, and
   minimized invalid replay-file slices:
   `generated-model-invalid-renderers` renders missing target,
   unknown target, rejected `PLUTUS-UPLC-V3`, old hash `CALL`,
   implicit-output witness `USING`, reversed disclosure, and byte/scalar
   mixed declaration fixtures only from models that carry an expected
   diagnostic. The same property also validates 65-byte public entry
   arguments, 33-byte ledger snapshots, and 33-byte witness returns
   through the real ABI input-adapter APIs as `input-adapter` or
   `proof-setup` failures. Parser-only target/disclosure failures now
   assert machine-readable parser codes as well as human diagnostic
   fragments. Malformed direct-emitter artifact fixtures now cover
   duplicate wire/instruction/output rows, unresolved and unbound wire
   references, bad public/ledger/witness/return boundary references,
   unknown source kind/role/opcode, missing payloads, missing source
   refs, and private return wires through
   `Direct_zkir_emit.to_yojson_from_encoder_input`.
   `generated-model-invalid-families` now uses `--seed` and `--count`
   to select typed invalid-profile cases across target errors, old
   Midnight syntax, byte/scalar declarations, overwide public/ledger/
   witness payloads, duplicate frontend `ENTRY-POINT` declarations,
   duplicate frontend `ENTRY-POINT ... USING` arguments,
   duplicate boundary inputs, duplicate map keys, and malformed
   direct-emitter rows. Each generated case carries target,
   backend mode, stable model IDs, expected phase/code, and redaction
   policy before any renderer or adapter check consumes it.
   `generated-model-invalid-shrinkers` now minimizes the seeded invalid
   cases through `Generated_model.shrink_invalid_profile_case` and
   validates the resulting shrink trace with
   `Generated_model.validate_invalid_profile_shrink_result`. The first
   lock layer preserves unsupported target spelling, old Midnight hash
   `CALL`, reversed disclosure operands, source constructs, byte/scalar
   spelling classes, overwide public/ledger/witness payloads, duplicate
   boundary inputs, and duplicate map keys. It also injects deliberately
   repaired shrink
   candidates and proves the model validator rejects accepted targets,
   hash `CALL` rewrites, disclosure rewrites, byte/scalar
   reinterpretation in both directions, overwide truncation to success,
   duplicate boundary removal, and duplicate map-key removal.
   `generated-model-invalid-replays` now persists minimized invalid
   failures as versioned JSON replay files and immediately reloads them
   without the random generator. The persisted shape includes source,
   model IDs, seed, shrink path, target, backend mode, expected
   phase/code, source spans where source exists, canonical declaration
   PIC/USAGE/domain records, typed ABI-boundary descriptors, boundary
   payload lengths, SHA-256 artifact digests, and redaction status. Its
   scenario replay path now consumes explicit model metadata for
   `entryArguments`, `ledgerSnapshots`, and `witnessReturns`, then
   asserts that the named circuit, boundary row, or witness callback
   exists in the trusted `inputAdapterContract` using the production
   `Input_adapter` row projection helpers before replaying the
   diagnostic. Invalid scenario replay inputs are now constructed from
   the selected ABI rows: source/Compact names, boundary kind,
   Compact type, exact/max byte width, witness callback identity, and
   `mapBoundary` key/value metadata come from `inputAdapterContract`;
   the hand-authored model values only provide deterministic fill bytes,
   scalar amounts, and duplicate-name/key profiles. The generator uses
   the same unique-row matching semantics as replay validation: missing
   row names do not fall back to model declaration names, and ambiguous
   ABI rows fail replay generation. The replay assertion still rechecks
   supplied scenario values against the resolved ABI rows:
   byte domains, exact/max byte lengths, witness-return redaction,
   unsigned integer minima, `mapBoundary` key/value domains, duplicate
   boundary names, and duplicate map keys. Its manual coverage cases
   guarantee parser,
   lowerer/type, input-adapter, proof-setup, and malformed
   direct-emitter replay paths even for small `--count` values. This is
   still the exact generated-property harness replay path. The
   user-facing `cabol replay` command now gives a production artifact
   validator for supported invalid-profile, proof-runner, and
   direct-comparison replay JSON. It reruns exact parser, frontend
   validation, and lowerer diagnostics, including duplicate
   `ENTRY-POINT` `TARGET015`, for generated invalid source replay files,
   binds generated invalid replay payloads to their persisted
   `replayPayload` SHA-256 digests, exact-checks generated map-evidence
   invalid payloads, and exact-checks generated proof-runner wrappers
   against the embedded raw artifact plus manifest/proof-index machine
   projections. The map-evidence exact replays rebuild the canonical
   `LEDGER-MAP-LOOKUP` ABI and replay input, then rerun the replay
   adapter for `map-abi-contract` ABI contract mutations,
   `map-proof-spoof` forbidden proof-semantic replay fields/sections,
   and `map-lookup-fail-closed` membership-miss, omitted selected-key-row,
   missing selected-key boundary, missing map boundary, missing-snapshot,
   duplicate-normalized-key, selected-key unfingerprintable evidence,
   missing selected-value boundary, selected-value boundary mismatch,
   selected-value wrong-domain, selected-entry material mismatch, missing
   map value, and malformed membership proof contract cases. The
   replay-schema property also
   runs the clean blocked map lookup evidence guard, proving that the
   adapter-complete row is present only for matched evidence while
   official map proof semantics remain blocked.
   The generated proof-output exact replay rebuilds the canonical
   `LEDGER-MAP-PROOF-OUTPUT` ABI and proof-runner output contract,
   regenerates the proof-output artifact, and reruns
   `proof_output_validation_json` for all eight canonical
   `map-proof-output` cases: missing `mapLedgerWrites`, missing map write
   row, missing/duplicate `writeEventId`, missing key, missing value,
   numeric value payload, and duplicate-normalized `mapLedgerWrites` key.
   The positive map proof-output preflight is now driven by six
   `Generated_model.map_write_proof_output_case` fixtures for assignment,
   `ADD`, `SUBTRACT`, and key/value boundary variants; the model owns the
   case IDs, target/backend mode, source declaration/rendering text,
   operation/read-modify metadata, promoted-vs-blocked output policy,
   key/value domains, boundary kinds, payload shapes, and redaction
   policy. The preflight also asserts read-modify old-value/evidence
   status, the required lookup/membership evidence list, and
   promotion/IrSource blockers on both generated output-contract rows and
   redacted validation rows. The promoted assignment-insert proof-runner
   replay input row now also uses the typed model scenario and shared
   ABI/model row adapter instead of a map-insert-specific harness
   builder.
   Production invalid replay now also exact-reruns all current generated
   invalid `payloadKind: "scenario"` fixtures. It reconstructs the
   production `privacy-bulletin-board`, `ledger-map-lookup`, and
   generated `generated-map-boundary-replay:*` ABIs, parses persisted
   replay values, including redacted witness byte payloads, back into
   `Input_adapter.boundary_value`, reruns the entry-argument,
   ledger-snapshot, or witness-return adapter phase, and compares the
   regenerated ABI-boundary machine diagnostic. The retained 144-file
   invalid replay corpus now reports 144 exact replays and zero generic
   entries.
   Generated raw `contract.midnight-proof-runner-replay.json`
   artifacts now persist `propertyReplay.scenario` alongside the raw
   replay self-consistency contract, so duplicate Boolean identity and
   `Uint<64>` range-failure shapes can be disambiguated without the
   wrapper.
   The production raw proof-runner expectation list includes
   `INSPECT-TALLYING-DIRECT-HANDOFF`, `RUNTIME-STRING-DIRECT-HANDOFF`,
   `UNSTRING-DIRECT-HANDOFF`, `STRING-POINTER-DIRECT-HANDOFF`, and
   `UNSTRING-POINTER-DIRECT-HANDOFF` and
   `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`,
   `PURE-GUARDED-UINT-DECREMENT-OFFICIAL`,
   `PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL`,
   `PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL`,
   `PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL`,
   `BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`,
   `BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`,
   `BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`,
   `MAP-LEDGER-WRITE`, plus `PURE-CONSTANT-CONCAT-OFFICIAL` and
   `PURE-IDENTITY-BYTES5-OFFICIAL` and
   `PURE-FIELD-EQUALITY-OFFICIAL`,
   `PURE-VECTOR-LENGTH-OFFICIAL`, `PURE-VECTOR-RETURN-OFFICIAL`,
   `PURE-UINT-VECTOR-RETURN-GENERATED`,
   `PURE-FIELD-VECTOR-RETURN-GENERATED`,
   `PURE-BOOLEAN-VECTOR-RETURN-GENERATED`,
   `PURE-VECTOR-INCLUDES-OFFICIAL` with one success plus five
   malformed input-adapter variants,
   `PURE-UINT-VECTOR-INCLUDES-GENERATED`,
   `PURE-FIELD-VECTOR-INCLUDES-GENERATED`,
   `PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED`, and
   `PURE-VECTOR-INDEX-OFFICIAL`,
   `PURE-UINT-VECTOR-INDEX-GENERATED` with one success plus six
   malformed input-adapter variants,
   `PURE-FIELD-VECTOR-INDEX-GENERATED`,
   `PURE-BOOLEAN-VECTOR-INDEX-GENERATED` with one success plus four
   malformed input-adapter variants, and
   `PURE-VECTOR-INDEX-OFFICIAL` with one success plus five malformed
   input-adapter variants, and
   `READ-ONLY-LEDGER-VECTOR-GENERATED`; the full 119-scenario
   proof-runner replay-file property reports 238 supported files, 238
   exact replays, and zero generic raw shapes. Legacy raw proof-runner
   artifacts without `propertyReplay.scenario` still fall back to
   shape-only matching and may remain generic when redaction leaves the
   scenario ambiguous.
   Generated wrapper and raw scenario markers are now enforced rather
   than advisory: production replay rejects a wrapper whose top-level
   scenario disagrees with the embedded raw artifact marker, and rejects
   a raw marker that does not match the artifact contract.
   Raw proof-runner validation rejects contradictory top-level versus
   `machineStatus` success, gate, and promotion fields and inconsistent
   `digestBinding.complete` values.
   It also exact-checks generated direct-comparison wrappers against the
   wrapper scenario name, the embedded raw comparison artifact, the
   manifest `directZkirComparisonStatus` projection, and the top-level
   `officialDirectComparisonGate`; unambiguous raw
   `contract.direct-zkir-comparison.json` artifacts from the generated
   scenario matrix also report `exactReplay: true`. Broader generated
   scenario/model/ABI/artifact reruns remain PBT-J work.
   The direct-comparison matrix now spans scalar, exact `Bytes<32>`, and
   scalar Field disclosed-write fixtures across missing managed proof
   reference, Compact-managed byte mismatch, and copied byte match
   outcomes. A full `--count 9` generated run writes nine wrappers and
   nine raw comparison artifacts; replay-file validation exact-checks all
   18 by wrapper scenario or raw circuit compact name. This remains fake
   Compact-managed comparison evidence, not audited real Compact parity.
7. Continue PBT-F:
   keep the seeded family, shrinker, and replay-file properties as
   guards, and add broader duplicate declaration/ABI-name variants only
   where they have stable phase/code expectations and are not already
   covered by boundary-input diagnostics.
8. Execute PBT-G:
   every rendered positive source must parse through the real parser and
   compare back to the model. Every invalid-profile source must fail at
   the expected parser, target, type, privacy, adapter, proof-setup, or
   emitter phase.
9. Execute PBT-H:
   generate entry arguments, ledger snapshots, maps, witness returns,
   expected ledger outputs, expected returns, and expected local failure
   phases. Public entry and ledger width errors are `input-adapter`;
   witness width errors are `proof-setup`.
10. Execute PBT-I:
   shrink source shape, declarations, statements, expressions, scenario
   values, and expected outcomes without changing target, spelling
   class, type/domain intent, disclosure direction, privacy role, or
   failure phase. A shrink that repairs an invalid-profile case is a
   property-framework bug.
11. Execute PBT-J before adding expensive execution:
   write a versioned replay file containing source, model IDs, seed,
   shrink path, target, backend mode, scenario data, expected result,
   normalized type/domain metadata, diagnostic phase/code, source spans,
   and relevant artifact digests. Private witness values must be
   redacted or digested.
12. Execute PBT-K:
   model the deterministic subset independently of the compiler,
   including integer/boolean/byte expressions, field values, vectors,
   simple maps, conditionals, bounded loops, deterministic intrinsics,
   rejection codes, and boundary width checks.
13. Execute PBT-L:
    first parser/validation/lowering properties, then Cardano `pluc`
    execution where available, then Midnight privacy/artifact
    determinism, then Compact-managed comparisons, then official-direct
    comparisons only after the ZKIR target phases produce real official
    artifacts.
14. Preserve the PBT-M Makefile surface:
    keep `make test-property` for fast deterministic runs,
    `make test-property-pluc` for the tool-required Cardano structural
    profile,
    `make test-property-midnight` for Midnight artifact/privacy checks,
    and `make test-property-long` for high-count or nightly runs. Every
    generated failure should print property name, seed, source span,
    target, backend mode, phase, diagnostic code, and replay path.
15. Execute PBT-N last:
    parse and typecheck `VERIFICATION DIVISION` /
    `PROPERTY-TESTING SECTION` only after replay and command surfaces
    are stable. Normal `cabol compile` must ignore these declarations
    for production artifacts.

Current status:

- Implemented: corpus-level QCheck properties for determinism, O1/O2/O3
  optimized compilation determinism, and corpus totality. The O1/O2/O3
  checks compile the same source twice at the same optimization level;
  they are not a true optimizer fixpoint check over an already optimized
  term. Add that as a separate corpus property if the optimizer exposes a
  clean re-entry path for optimized terms.
- Implemented: generated-property harness executable with seed/count,
  shrink-limit, target/backend filter, property filter, optional
  replay-output, generated failure headers, and the first concrete
  Midnight replay-artifact schema property.
- Implemented: initial typed generated model skeleton and construction
  property for Cardano, Midnight, invalid target, and overwide-boundary
  cases.
- Implemented: canonical generated-model invariant validation with the
  `generated-model-invariants` property.
- Implemented: first positive generated renderer property for one
  Cardano scalar source plus Midnight pure-hash, scalar disclosed
  ledger-write, exact byte-vector disclosed ledger-write, scalar Field
  disclosed ledger-write, exact byte-vector, `Uint<64>`, scalar Field,
  and Boolean `FUNCTION IDENTITY` assignment-return, scalar read-only
  ledger, byte-vector read-only ledger, fixed-byte constant return,
  Boolean value constant return, scalar Field constant return,
  source-level fixed-byte `STRING ... DELIMITED BY SIZE` concat return,
  source-level exact-byte `LENGTH OF` return, source-level static vector
  `LENGTH OF` return, source-level fixed-byte `SLICE-BYTES` return,
  source-level constant-only `Uint<64>`
  arithmetic return, source-level guard-pinned public `Uint<64> + 1` /
  `Uint<64> - 1` arithmetic returns, and
  witness-backed hash-disclosure sources, including real parser roundtrip
  and parsed-target checks.
- Implemented: first positive parser/lowerer intent guard for those
  generated positive sources. The property now compares rendered source
  back to parsed contract names, targets, storage declarations,
  canonical PIC/USAGE intent, Cardano paragraph shape, Midnight
  `ENTRY-POINT` boundaries, `FUNCTION PERSISTENT-HASH(...)` operand
  operand shape, `FUNCTION IDENTITY(...)` exact byte-vector, `Uint<64>`,
  Field, and Boolean assignment shape,
  disclosure direction, public boundary names, scalar and exact
  byte-vector plus scalar Field disclosed ledger-write lowering, scalar
  exact byte-vector, exact `Bytes<5>`, `Uint<64>`, Field, and Boolean identity
  assignment-return lowering, scalar and byte-vector `LEDGER-STORAGE`
  read-only return shapes, local fixed-byte, Boolean, and scalar Field
  constant return shapes, local handler-free `COMPUTE` folding for
  constant-only `Uint<64>` arithmetic, guard-pinned public `Uint<64> + 1`
  bounded-increment and `Uint<64> - 1` bounded-decrement lowering,
  witness-backed hash-disclosure
  lowering, and no-diagnostic Midnight lowering for the generated
  Midnight models.
- Implemented: first deterministic invalid-profile renderer, ABI-boundary
  scenario, parser-code, malformed direct-emitter artifact-shape, and
  seeded invalid-family slice through `generated-model-invalid-renderers`
  and `generated-model-invalid-families`.
- Implemented: minimized invalid replay files through
  `generated-model-invalid-replays`. The property writes versioned
  replay JSON, reloads it without the random generator, validates
  parser/lowerer/input-adapter/proof-setup/direct-emitter reproduction,
  checks source spans or boundary payloads where applicable, and redacts
  private witness bytes while retaining length and digest metadata. For
  invalid scenario replay, the payload rows and persisted
  `boundaryPayloads` are now built from the selected ABI contract rows;
  model fixtures provide the deterministic payload profile, not the
  boundary contract. Replay input rows record this split with
  `boundaryContractSource: "inputAdapterContract"` and
  `payloadProfileSource: "generatedModel"`.
- Implemented: current PBT-G.2 machine diagnostic roundtrip. Parser and
  Midnight lowerer invalid-profile source replays now persist
  `machineDiagnostics` rows with stable phase, layer, code, source span,
  source construct, and source-construct-presence fields. Current
  non-source invalid replays also persist exact machine rows for
  ABI-boundary adapter/proof-setup failures, map proof ABI contract
  failures, and malformed direct-emitter artifact failures using
  `locationKind` values `abi-boundary`, `map-abi-contract`, and
  `artifact-json`; their `layer` stays on the compiler/proof surface
  such as `input-adapter`, `proof-setup`, or `direct-emitter`, while
  adapter-kind detail remains inside the location payload. Replay
  regenerates those rows from the rendered source, ABI payload, or
  artifact payload and compares them exactly.
  Replay JSON also records
  `diagnosticRoundtrip.schema = "stable-machine-diagnostic-v1"` and
  `humanMessageAsserted: false`, so target, parser, type, privacy, and
  old-Midnight-syntax source failures, generated adapter/proof-setup
  failures, map proof ABI failures, and direct-emitter artifact failures
  no longer depend on human message fragments.
- Implemented in the generated Midnight replay-schema property: scalar
  `ZK-FIELD-ELEMENT` identity success plus over-modulus and wrong-domain
  replay failures. Success and over-modulus use
  `Scenario_field_integer_text`; the wrong-domain case uses a byte-vector
  scenario value and expects an input-adapter
  `official-proof-runner-replay-missing-integer` failure. The property
  checks stable replay artifact phase/code/status fields, redacted
  `source_field` payload rows, scalar Field ABI metadata, and raw
  over-modulus value redaction.
- Implemented in the generated Midnight replay-schema property: scalar
  Boolean identity true/false success plus wrong-domain replay failure.
  Success cases use `Scenario_boolean`; the wrong-domain case uses an
  integer scenario value and expects an input-adapter
  `official-proof-runner-replay-missing-boolean` failure.
- Implemented in the generated Midnight replay-schema property: verified
  scalar and exact `Bytes<32>` disclosed ledger-write success from
  generated source. The property validates redacted
  `entryArguments/passing_value` and `entryArguments/passing_key`
  replay rows, structured redacted `ledgerWrites/current_value` and
  `ledgerWrites/ledger_key` proof-output validation rows, zero return
  outputs, verified promotion, and official success gate fields.
- Implemented in the generated Midnight replay-schema property: a complete
  two-circuit bulletin-board replay bundle from rendered generated
  `PRIVACY-BULLETIN-BOARD` source. The property validates bundle
  expansion, two proof-runner invocations, complete proof-circuit
  coverage, redacted member replay rows, proof/verifier output arrays,
  trusted digest binding, official-direct promotion, and the manifest
  comparison gate's release-ineligible self-reference status.
- Implemented in focused Midnight backend coverage, not yet in generated
  replay: map-shaped ledger snapshot input validation using ABI
  `mapBoundary` metadata, recursive key/value payload checks, duplicate
  normalized key rejection, and redacted `value.mapEntries` reports.
- Not implemented yet: broader positive renderer coverage, invalid-family
  breadth beyond the current seeded target/old-syntax/type/boundary/map/
  artifact cases, full intent-preserving shrinkers, exact generated
  scenario/model/ABI/artifact replay beyond `cabol replay` source
  diagnostics, scenario/ABI generators, pure oracles, backend property
  commands, and source-level property declarations.

### Open-Only Step-by-Step TODO

This is the filtered implementation plan for the remaining property
framework work. It omits the already-shipped corpus smoke suite except
where later work must keep it green. Each step should be independently
reviewable and should either add executable tests or a replayable
failure format. Do not jump to source-level `PROPERTY` declarations
before replay, command, and oracle surfaces are mature; the source syntax
should consume the runner, not define it.
Status-shipped entries in this section are retained as guardrails. At
HEAD, PBT-F replay-file emission, the first PBT-G positive
parser/lowerer intent guard, and the current PBT-G.2 generated invalid
machine diagnostic roundtrip are shipped as generated-property guards,
now broadened through the first witness-backed hash-disclosure source
and replay shape. The first PBT-H-adjacent guards are also shipped:
invalid scenario replays carry typed ABI-boundary metadata and prove
that metadata against `inputAdapterContract` instead of inferring adapter
kind from strings such as `post_message` or `get_local_witness`, and the
current generated Midnight proof-runner replay-schema matrix now derives
normal replay input row names and sections from the lowered
`contract.midnight-abi.json` / `inputAdapterContract` before invoking the
backend. Invalid scenario replay inputs and their persisted boundary
summaries are constructed from selected ABI rows, then asserted back
against those row contracts for width/domain/redaction/range/map-duplicate
shape. Positive replay-schema inputs now use ABI-selected entry argument,
ledger snapshot, and witness callback rows for the pure, ledger-read,
ledger-write, group-leaf, witness, exact byte-vector, exact `Bytes<5>`,
`Uint<64>`, Field, and Boolean identity, and bulletin-board bundle
cases. The same
ABI-derived entry-argument path now also owns generated exact `Bytes<32>`
short-input failure and generated `Uint<64>` negative/overflow range
failures before proof-runner invocation. The exact `Bytes<32>` identity
success/short-input pair, exact `Bytes<5>` identity success,
`Uint<64>` identity success/negative/overflow
trio, scalar Field identity success/over-modulus/wrong-domain trio, and
Boolean identity true/false/wrong-domain trio now source their replay
payloads from typed `Generated_model.scenario.inputs`, with ABI metadata
still selecting the entry-argument row contract. The four straight-line runtime
`STRING`/`UNSTRING` delimiter and pointer successes now do the same for
their public delimiter, source, and pointer payloads. The selected
same-target branch ledger-write successes now source typed conditional
scenario inputs for scalar Field (`selector=1`, `then_field=42`, and
`else_field=77`), Boolean (`then_flag=true`, `else_flag=false`), and
exact `Bytes<32>` (`then_key` / `else_key`) cases. The source-level
fixed-byte public-entry successes also now source payloads from typed
scenario inputs: fixed-byte concat, exact length, exact slice, indexed
read, `INSPECT ... REPLACING` ALL/FIRST/LEADING, and
`INSPECT ... TALLYING` retain ABI-owned row metadata while moving the
actual replay values out of scenario-name payload tables. The static
vector `LENGTH OF` success now sources a typed
`Scenario_vector_elements` payload from the generated model. The ABI row
must say `boundaryKind: vector`, `compactType: Vector<Bytes<32>>`,
`occursCount: 3`, `vectorElementType: Bytes<32>`, and
`vectorElementKind: bytes`; the replay value uses
`payloadShape: vectorElements` with three redacted exact-width elements,
and the expected return row is derived from `proofPlan.localProofOutputs`
as `Uint<64>` value `3`. This is replay ownership for the existing
static source-level vector length lowering, not broad vector generation.
Pure-hash
`successful-replay`, `verified-success`, and `overwide-public-input`
likewise source `passing_secret` from typed scenario inputs; malformed
proof-output, verifier-output, verifier-reject, and contract-reject cases
reuse the generated `verified-success` payload while their runner
mutations remain harness-owned. Malformed top-level/section replay
fixtures remain intentionally hand-authored. The bulletin-board
incomplete and bundle replay rows now source their `post_message` entry
argument, ledger snapshot, witness return, and `clear_message` bundle
snapshot/witness values from typed section-level generated scenarios. The
zero-input constant/unit scenarios, including local constant byte concat,
now carry `inputs = []` in typed generated scenarios. Positive proof-runner outputs for
the same current matrix now derive required ledger-write and return
output rows from `proofPlan.circuits[*].localProofOutputs`, and replay
assertions compare `proofRunnerOutputValidation` back to
`proofRunnerOutputContract` instead of scenario-name tables. The existing
model values still provide deterministic byte, scalar, Boolean, Field
decimal-text, wrong-domain adapter, and duplicate payload profiles, which
keeps this a PBT-H bridge rather than full
ABI-driven scenario generation. New implementation work should either
broaden positive renderer families, extend PBT-G.2 machine diagnostics to
proof-runner/comparison failures and future generated invalid families,
add narrow invalid-family breadth with stable phase/code expectations,
or continue PBT-H by constructing richer scenario values directly from
ABI/proof-plan sidecars. The bounded MZK/PBT-H replay-ownership slice now
includes malformed replay-input validation for the already-lowered
`Vector<Uint<64>>[Uint<64>]` indexed-read shape:
`uint-vector-index-count-mismatch`, `uint-vector-index-negative`,
`uint-vector-index-overflow`, `uint-vector-index-wrong-domain`,
`uint-vector-index-index-negative`, and
`uint-vector-index-index-wrong-domain`. It also includes generated
replay cases for the already-lowered guard-pinned
`Uint<64>` delta shapes `IDX + 2`, `2 + IDX`, and `IDX - 2`, plus the
already-lowered source-level Boolean-binary branch-return shape in
`PURE-BOOLEAN-BINARY-OFFICIAL`, plus the already-lowered source-level
scalar Field equality branch-return shape in
`PURE-FIELD-EQUALITY-OFFICIAL`, plus the already-lowered static
`Vector<Uint<64>>[Uint<64>]` indexed-read success shape in
`PURE-UINT-VECTOR-INDEX-GENERATED` /
`verified-uint-vector-index-success`, without treating those as generic
runtime arithmetic, branch generation, asymmetric branch-direction
coverage, or dynamic vector generation. Broader
map-boundary/output scenarios beyond the structured
assignment/add/subtract key/value boundary preflight remain open. Full
PBT-H through PBT-N remain open in dependency order.

#### Authoritative Open TODO At HEAD

This is the concise remaining-work list as of 2026-07-07. It is ordered
so that generated failures become reproducible before the framework adds
expensive backend execution or source-level property declarations.

Use the table as the dependency graph, not merely as a backlog. Work
must move from reproducible model intent to replay, then to shrinking,
then to expensive backend execution. A later item may add a small
regression guard while an earlier item is in progress, but it must not
make generated cases depend on external tools or unreplayable temporary
state. The default development loop for every slice is:

1. Add or extend a typed model case with target, backend mode, model ID,
   expected validity, expected phase/code, privacy role, canonical
   PIC/USAGE/domain metadata, and redaction policy before rendering.
2. Render source or replay payload from that model without deciding
   validity in the renderer.
3. Parse, lower, or validate with the real compiler path and compare
   machine fields, not human diagnostic text.
4. Persist enough replay data for the failure or success to be rerun
   without the random generator.
5. Run the focused generated-property executable plus the corpus guard
   for any slice that touches shared model, parser, lowering, replay, or
   backend code.

| Order | Open item | Depends on | Immediate next action | Done when |
| --- | --- | --- | --- | --- |
| 0 | Preserve corpus guard (`PBT-A`) | Current HEAD | Keep `test/property/test_compiler_properties.ml` independent from generated replay and external tools. The existing O1/O2/O3 checks are optimized-compilation determinism checks, not true optimizer fixpoint checks; do not call them idempotence unless a real optimized-term reoptimization property is added. | Determinism, O1/O2/O3 optimized-compilation determinism, and corpus-totality properties pass before and after each generated-property slice. |
| 1 | Invalid-family breadth follow-up (`PBT-F-01 follow-up`) | Seeded invalid-family layer | Keep `generated-model-invalid-families` as the seeded target/old-syntax/type/overwide/duplicate-entry-point/duplicate-entry-argument/duplicate-boundary/duplicate-map/map-ABI-contract/map-proof-spoof/map-lookup-fail-closed/map-proof-output/direct-emitter family property. The duplicate-entry source family covers both duplicate `ENTRY-POINT` declarations (`TARGET015`) and duplicate `ENTRY-POINT ... USING` arguments (`TARGET017`); add remaining duplicate declaration/ABI-name variants only when they have stable phase/code expectations. | Every generated invalid model continues to carry target, backend mode, stable model IDs, expected phase/code, redaction policy, and enough typed intent before any source, scenario, ABI mutation, or artifact fixture is rendered. |
| 2 | Preserve invalid shrinker locks (`PBT-F-02` shipped guard) | Seeded PBT-F-01 layer | Keep `generated-model-invalid-shrinkers` as the seeded shrinker-lock property. It minimizes invalid-profile payloads, records shrink paths, and validates `Generated_model.validate_invalid_profile_shrink_result`, including source-construct preservation and deliberately repaired bad candidates. | Tests prove shrinking cannot accept `PLUTUS-UPLC-V3`, rewrite hash `CALL` to `FUNCTION`, swap disclosure operands, reinterpret `OCTET-VECTOR` as a scalar, reinterpret `ZK-FIELD-ELEMENT` as bytes, remove the duplicate boundary causing failure, remove the duplicate map key, change a map proof ABI contract field or missing-vs-malformed shape, or shrink a 65-byte `PIC X(64)` input to success. |
| 3 | Preserve invalid replay files (`PBT-F-03` shipped guard) | PBT-F-02 | Keep `generated-model-invalid-replays` writing and reloading minimized invalid replay JSON. Extend the schema only compatibly until the standalone PBT-J runner is ready. | The harness replay path continues to reproduce parser, frontend validation, target/lowerer/type, adapter, proof-setup, proof-output, malformed-artifact, map ABI proof-contract, and duplicate map proof-output failures without `pluc`, Compact, official Midnight tools, or the random generator, while persisting source, model IDs, seed, shrink path, target, backend mode, expected phase/code, source spans, canonical PIC/USAGE/domain records, typed ABI-boundary descriptors, boundary payload lengths, ABI mutation recipes, SHA-256 digests, and redaction status. Invalid scenario replays prove their adapter kind and entry/callback identifier against `inputAdapterContract`, not source-name heuristics; they construct replay input rows from the selected ABI rows and re-verify payload domains/widths/redaction/ranges/map keys against those rows. |
| 4 | Preserve positive parser-intent roundtrip (`PBT-G-01` initial guard shipped) | PBT-F replay protection | Keep `generated-model-positive-renderers` comparing current positive rendered sources to parsed and lowered intent. The current positive layer now includes the full two-entry privacy bulletin-board source shape and the source-level fixed-byte `STRING ... DELIMITED BY SIZE` concat shape; broaden next to map-boundary and scenario-backed generated families, gated by matching MZK support state. | Current guard checks target directive, contract names, storage declarations, canonical PIC/USAGE metadata, Midnight `ENTRY-POINT`, `FUNCTION PERSISTENT-HASH`, `FUNCTION IDENTITY`, disclosure direction, public boundary names, scalar, exact byte-vector, and scalar Field disclosed ledger-write assignment lowering, exact byte-vector, `Uint<64>`, scalar Field, and Boolean identity assignment-return lowering, scalar and byte-vector read-only ledger `GOBACK RETURNING` over `LEDGER-STORAGE`, local fixed-byte/Boolean/scalar Field constant `GOBACK RETURNING` over initialized `WORKING-STORAGE`, local handler-free constant-only `COMPUTE` folding for `Uint<64>`, source-level fixed-byte `STRING ... DELIMITED BY SIZE` lowering to `bytes-concat`, host `CALL "GET-LOCAL-WITNESS" RETURNING target`, private `WITNESS-STORAGE`, witness-hash local assignment, disclosed `author_public_key` ledger-write lowering, two-entry bulletin-board guard/reject/disclosure shape, and no-diagnostic Midnight lowering. Done when broadened families also preserve divisions, storage sections, entry boundaries, canonical type/domain metadata, richer host-call rows, disclosure direction, privacy roles, model IDs, and source spans. |
| 5 | Invalid diagnostic roundtrip (`PBT-G-02`) | PBT-F replay protection and representative diagnostics | Preserve the current source-span, ABI-boundary, map-ABI-contract, map-proof-output, and artifact-JSON machine rows, then extend invalid checks to proof-runner/comparison failures and future generated invalid families by stable phase/code/location fields instead of human message text. | Parser, target, type, privacy, adapter, proof-setup, proof-output, direct-emitter, artifact-lifecycle, proof-runner, and comparison failures are checked by machine fields. |
| 6 | ABI-driven scenario generators (`PBT-H-01`) | PBT-G and stable ABI sidecars | Continue from the shipped invalid-replay ABI-row construction guard, generated replay-schema ABI-row writer, proof-plan/output-contract proof-output bridge, model-owned generated validator preflights for structured map assignment/add/subtract `mapLedgerWrites` proof-output rows across declared key/value boundary families, model-owned promoted map-insert entry-argument replay through `Generated_model.generated_map_insert_replay_scenario`, and ABI-derived two-entry map snapshot replay preflights for `BYTESTRING`, `INTEGER`, and `DATA` map key/value boundary families. The positive map write preflight rows now live in `Generated_model.map_write_proof_output_case`; the map-boundary preflights include typed generated scenario ownership for wrong-domain, short-byte, bad-range, and duplicate-key failures before conversion to replay `value.mapEntries`, and the canonical positive map snapshots now also pass through the shared ABI/model replay-row adapter as official `value.mapEntries` rows. Next broaden generated entry arguments, ledger snapshots, witness returns, expected returns, expected ledger writes, richer generated map scenarios, and expected failure phases from `contract.midnight-abi.json`, `inputAdapterContract`, and proof-plan/output-contract rows. The latest bounded replay-ownership slice is malformed static public `Vector<Uint<64>>` indexed-read input validation: `uint-vector-index-count-mismatch`, `uint-vector-index-negative`, `uint-vector-index-overflow`, `uint-vector-index-wrong-domain`, `uint-vector-index-index-negative`, and `uint-vector-index-index-wrong-domain` for `PURE-UINT-VECTOR-INDEX-GENERATED`; the earlier malformed Boolean-vector return, malformed Uint-vector return, malformed Field-vector return, malformed byte-vector return, guard-pinned delta, vector return, vector membership, vector indexed-read, Field-vector trio, Boolean-vector return, Boolean-vector membership/indexed-read, byte-vector indexed-read, and byte-vector membership slices remain shipped. The remaining gap is full standalone scenario generation, broader/read-modify output semantics beyond promoted assignment inserts, malformed vector replay negatives beyond the current Bytes/Uint/Field/Boolean vector return and selected membership/indexed-read component failures, standalone replay, and shrink integration, not basic row-name/section/output projection for the current positive matrix or ABI-derived map-boundary replay/output row contracts. | Pure, scalar ledger, byte ledger, group-leaf ledger, map-boundary-negative, witness, and bulletin-board scenario models replay from ABI metadata alone; expected returns/writes are generated from proof contracts; map lookup success remains blocked until MZK-K has proof semantics. |
| 7 | Full intent-preserving shrinkers (`PBT-I-01`) | PBT-H | Shrink program shape, declarations, expressions, statements, scenarios, and expected outcomes while holding target, spelling class, canonical type record, semantic domain, privacy role, disclosure order, boundary phase, and diagnostic code fixed. | Shrink traces are stored in replay files, and every minimized case still passes `Generated_model.validate_program` and `validate_scenario`. |
| 8 | Versioned replay runner (`PBT-J-01`) | PBT-H and PBT-I | Continue from `generated-model-invalid-replay-file`, `midnight-proof-runner-replay-file`, `midnight-direct-comparison-replay-file`, the first production `cabol replay` artifact validator, exact parser/validation/lowerer replay for generated invalid source payloads, exact adapter replay for the current generated map-evidence invalid payloads, exact direct-emitter replay for malformed generated encoder-input artifacts, exact proof-output replay for map-output schema/event/key/value failures, and exact production replay for all current generated invalid `scenario` payloads. The property replay modes reload wrapper files written by their schema properties with `--replay-output DIR`, rerun exact scenario/projection assertions without recompiling, and also accept raw `contract.midnight-proof-runner-replay.json` or `contract.direct-zkir-comparison.json` artifacts with stable-field checks plus exact checks when the scenario is unambiguous. The public `cabol replay [--replay-input PATH] [--json|--replay-json]` command currently validates supported wrapper/raw replay JSON from a file or directory, checks stable schema/redaction/machine-diagnostic fields, reruns generated invalid `payloadKind: "source"` parser, frontend-validation, and lowerer diagnostics exactly from persisted source, reruns generated map ABI contract, map proof-spoof, and map lookup fail-closed adapter failures from persisted metadata, reruns scenario entry-argument, ledger-snapshot, and witness-return adapter failures from persisted boundary values and reconstructed ABIs, reruns generated direct-emitter artifact validation from persisted encoder input, reruns generated map-proof-output proof-output validation from persisted artifacts and digests, and exits nonzero for unsupported-only, invalid supported inputs, or changed source/adapter/scenario/direct-emitter/proof-output diagnostics without invoking the generator, serializer, proof tool, proof runner, or Compact fake toolchain. Broaden this into an exact replay runner that reloads normalized model intent, every generated scenario value family, expected result, artifact digests, tool versions, and redaction metadata, then reruns only the relevant phase. | Parser, validation, lowering, ABI adapter, proof-setup, proof-output, direct-emitter, proof-runner, and comparison failures reproduce from disk without random generation. |
| 9 | Independent pure oracle (`PBT-K-01`) | PBT-J and positive parser-intent roundtrip | Add an evaluator for integers, booleans, fixed bytes, byte vectors, scalar fields, simple maps/vectors, conditionals, bounded loops, deterministic intrinsics, rejection codes, and local boundary checks. | Generated pure Cardano and Midnight cases can be checked before invoking `pluc`, Compact, or Midnight tools, and oracle disagreements name model IDs/source spans. |
| 10 | Backend property layers (`PBT-L-01`) | PBT-J and PBT-K | Add parser/validation/lowering checks first, then Cardano `pluc`, Midnight privacy/artifact determinism, Compact-managed comparison, and official-direct comparison only for MZK-supported subsets. | Optional tools skip in default runs; strict tool-required runs fail with actionable missing-tool diagnostics; every backend mismatch preserves replay and artifact context. |
| 11 | Command and CI surface (`PBT-M-01`) | Stable replay files and at least one useful generated-property layer | Keep the shipped `make test-property`, `make test-property-pluc`, `make test-property-midnight`, and `make test-property-long` targets. Wire CI profiles as a follow-up once the desired fast/strict/nightly grouping is chosen. | Fast deterministic runs are local/CI-safe, long runs retain artifacts, logs point to replay paths, private payloads are never dumped, and stale replay files cannot change replay counts. |
| 12 | Source-level property declarations (`PBT-N-01`) | Replay, oracle, backend layers, and command surface | Parse and typecheck `VERIFICATION DIVISION` / `PROPERTY-TESTING SECTION` and connect them to the mature property runner. | Normal compilation ignores property declarations for production artifacts, while property commands execute them through replay; artifacts match the same contract with the property section removed. |

#### Critical Review Of The Remaining Plan

- PBT-F's seeded family, shrinker-lock, and replay-file guards are now
  in place, and the first PBT-G/PBT-H bridges are live. Broad backend
  execution and source-level property declarations should still wait.
  The next useful work is breadth, not architecture churn: broaden
  parser-intent roundtrips, generated scenario values, map-boundary
  preflights, proof-output rows, and machine diagnostics only where
  phase/code expectations are stable.
- The typed model must own expected phase/code before rendering. A
  renderer that decides whether a case is valid or invalid is already too
  late and will make shrinking unsound.
- Shrinkers must minimize within the same semantic case. They may shorten
  an overwide `PIC X(64)` payload to 65 bytes, but 64 bytes is not a
  smaller failure; it is a different successful scenario.
- Replay comes before backend cost. A generated failure that cannot be
  rerun from disk should not enter default CI, long CI, `pluc`, Compact,
  or official Midnight comparison.
- Scenario generators must consume ABI/proof-plan metadata, not source
  spelling heuristics. That is especially important for maps, witness
  privacy, grouped ledger fields, and boundary phases.
- Source-level property declarations are intentionally last. The
  illustrative `.cabol` property examples describe the target user
  syntax; they must not become executable production syntax until the
  generated replay/oracle/backend runner exists.

#### Concrete Remaining Work Queue

This is the working checklist for new commits. Prefer the first item
whose prerequisites are true and whose acceptance evidence can be added
in the same commit. Do not skip from generated replay directly to CLI
commands or source-level `PROPERTY` syntax.

1. **PBT-00: keep the corpus/property baseline green.**
   Touchpoints: `test/property/test_compiler_properties.ml`,
   `test/property/test_generated_properties.ml`, shared generated-model
   helpers, and any parser/lowerer code touched by a slice.
   Acceptance: corpus totality and optimized-compilation determinism
   still run independently from generated replay; generated-property
   failures do not require `pluc`, Compact, Midnight tools, or network.
2. **PBT-01: add only stable invalid-family breadth.**
   Touchpoints: generated invalid-profile model constructors,
   invalid renderers, invalid replay writer/reloader, and diagnostic
   assertions.
   Work: add duplicate declaration, duplicate ABI-name, malformed ABI,
   or malformed artifact variants only after assigning stable phase/code,
   target/backend, redaction, source-span or artifact-location fields,
   and shrink-preservation rules.
   Acceptance: every new invalid family survives shrink-lock tests and
   replays from disk with the same phase/code.
3. **PBT-02: broaden positive parser/lowerer intent.**
   Touchpoints: positive model constructors, source renderers, parser
   intent assertions, and Midnight lowerer intent assertions.
   Work: add accepted source families that the compiler already supports:
   richer map-boundary declarations, additional host-call/witness shapes,
   grouped ledger leaves, and new pure official-direct source shapes as
   MZK support lands.
   Acceptance: rendered source parses and lowers with no diagnostics;
   comparison checks target directive, divisions, storage sections,
   canonical type/domain metadata, entry boundaries, disclosure
   direction, privacy roles, model IDs, and source spans.
4. **PBT-03: extend generated machine diagnostic roundtrips.**
   Touchpoints: invalid-profile expectations, compiler diagnostics,
   `diagnostics.json`, replay artifacts, and direct-comparison wrappers.
   Work: cover proof-runner, comparison, external-tool, stale-artifact,
   and future map/proof-output failures by phase/code/location rows.
   Acceptance: tests assert stable `phase`, `code`, `target`,
   `backendMode`, location/redaction fields, and artifact identity
   without matching prose.
5. **PBT-04: finish ABI-driven scenario construction.**
   Touchpoints: `contract.midnight-abi.json`,
   `inputAdapterContract`, proof-plan/output-contract readers,
   generated scenario values, replay input row writers, and proof-output
   expected-value builders.
   Work: derive entry arguments, ledger snapshots, witness returns,
   expected returns, expected ledger writes, and local failure phase from
   ABI/proof-plan rows instead of scenario-name tables. Expand map
   boundary scenarios beyond current assignment/add/subtract and
   two-entry snapshot preflights, while keeping map lookup success
   blocked until MZK-K has honest membership semantics.
   Acceptance: pure, scalar ledger, byte ledger, group-leaf ledger,
   witness, bulletin-board, and map-boundary negative scenarios replay
   from ABI metadata alone; proof-output expectations are derived from
   `proofPlan.localProofOutputs` / `proofRunnerOutputContract`.
6. **PBT-05: define full model/scenario shrinkers.**
   Touchpoints: generated-model shrinkers, scenario shrinkers, replay
   shrink-path fields, and validators.
   Work: shrink declarations, expressions, statements, boundary values,
   map entries, witness values, expected outcomes, and artifact mutation
   recipes while preserving target, source spelling, canonical type,
   privacy role, disclosure order, phase/code, and redaction policy.
   Acceptance: every minimized case validates through
   `Generated_model.validate_program` and `validate_scenario`; replay
   files include the shrink path and still reproduce the same failure or
   success contract.
7. **PBT-06: broaden `cabol replay` into exact generated replay.**
   Touchpoints: replay-file schema, CLI replay command, wrapper/raw
   proof-runner replay readers, direct-comparison replay readers, and
   generated invalid source replay.
   Work: reload normalized model intent, scenario values, expected
   result, ABI/proof-plan digests, direct artifact digests, tool/pin
   metadata, and redaction fields, then rerun only the relevant phase.
   Acceptance: parser, validation, lowering, ABI adapter, proof-setup,
   direct-emitter, proof-runner, comparison, and artifact-lifecycle
   outcomes reproduce from disk without random generation.
8. **PBT-07: add a pure semantic oracle before backend execution.**
   Touchpoints: a new evaluator module, generated model values, and
   mismatch reporting.
   Work: evaluate deterministic integers, booleans, fixed bytes, byte
   vectors, scalar fields, simple maps/vectors, conditionals, bounded
   loops, deterministic intrinsics, rejection codes, and boundary width
   checks independently from the compiler backend.
   Acceptance: oracle disagreements report model ID and source span;
   default runs still skip external tools.
9. **PBT-08: layer backend properties in increasing cost order.**
   Touchpoints: property commands, optional tool discovery, artifact
   retention, and backend-specific assertions.
   Work: run parser/validation/lowering checks first, then Cardano
   `pluc` when available, Midnight privacy/artifact determinism,
   Compact-managed comparison, and official-direct comparison only for
   MZK-supported subsets with replay evidence.
   Acceptance: default runs skip missing optional tools; strict
   tool-required runs fail with actionable diagnostics and replay paths.
10. **PBT-09: expose command and CI profiles.**
    Touchpoints: Makefile or equivalent command wrappers, dune aliases,
    CI documentation, and artifact retention directories.
    Work: keep the shipped `make test-property`,
    `make test-property-pluc`, `make test-property-midnight`, and
    `make test-property-long` targets; add CI documentation/grouping once
    the desired fast/strict/nightly profiles are chosen.
    Acceptance: fast runs are deterministic and CI-safe; long runs retain
    replay/artifact paths without dumping private payloads.
11. **PBT-10: implement source-level property declarations last.**
    Touchpoints: parser, AST, validator, compiler artifact filtering,
    and property runner.
    Work: parse and typecheck `VERIFICATION DIVISION` /
    `PROPERTY-TESTING SECTION`, then execute those declarations through
    the mature replay/oracle/backend runner. Production compilation must
    ignore the property section for emitted UPLC/Midnight artifacts.
    Acceptance: a contract with property declarations emits the same
    production artifacts as the same contract with that section removed,
    while property commands run the declarations and produce replayable
    failures.

#### Open Work Packets From HEAD

Use this as the precise remaining TODO list for the property framework.
The packets are dependency ordered. The rule for every packet is that a
generated case must preserve the language decision under test: target
choice, source spelling class, canonical PIC/USAGE/domain, disclosure
direction, privacy role, boundary phase, and expected diagnostic code.

1. **PBT-F-01 follow-up: seeded invalid-profile family breadth.**
   Keep the shipped `generated-model-invalid-families` layer as the
   source of seeded target, old-syntax, byte/scalar, overwide,
   duplicate-entry-point, duplicate-entry-argument, duplicate-boundary,
   duplicate-map, and malformed direct-emitter invalid cases. Add remaining
   broader duplicate declaration/ABI-name variants only when they have stable
   phase/code expectations. Every model must
   carry expected phase/code before rendering or adapter validation.
2. **PBT-F-02: invalid shrinker locks, shipped seeded guard.**
   Keep the seeded invalid-family shrinker property as a regression
   guard. It may delete unrelated payload shape, reduce map entries, and
   shrink overwide payloads to the smallest still-failing value, but it
   must preserve the invalid class, target, backend mode, expected
   phase/code, source construct, and redaction policy. The current guard
   proves it does not turn a hash `CALL` into intrinsic `FUNCTION`,
   accept `PLUTUS-UPLC-V3`, reinterpret an `OCTET-VECTOR` as a field
   scalar, reinterpret `ZK-FIELD-ELEMENT` as bytes, swap disclosure
   operands, remove the duplicated boundary that causes the failure,
   remove the duplicate map key, or shrink a 65-byte `PIC X(64)` failure
   to 64 bytes. Broader source-shape and randomized shrinkers remain
   part of PBT-I, after replay and scenario generation are stable.
3. **PBT-F-03: minimized invalid replay files, shipped seeded guard.**
   Keep `generated-model-invalid-replays` as the first replay-file
   guard. It persists minimized invalid cases with source, model IDs,
   seed, shrink path, target, backend mode, expected phase/code, source
   spans, canonical PIC/USAGE/domain records, boundary payload lengths,
   typed ABI-boundary descriptors, artifact digests, and redaction
   status, then reloads the JSON and reproduces parser, frontend
   validation, target/lowerer/type, adapter, proof-setup, and malformed-artifact
   failures without `pluc`, Compact, official Midnight tools, or the
   random generator. Invalid scenario replay now checks the declared
   entry argument, ledger snapshot, or witness callback against the
   trusted `inputAdapterContract` before validating the supplied value,
   and verifies byte widths/domains, witness redaction, integer minima,
   map key/value boundaries, and duplicate-name/key failure shape
   against that row. This remains a harness-level replay path; the
   standalone command belongs to PBT-J.
4. **PBT-G-01: positive parser-intent roundtrip, initial guard shipped.**
   Keep the current guard parsing rendered positive sources through the
   real parser and comparing parsed/lowered intent back to the model for
   target directive, contract names, storage declarations, canonical
   PIC/USAGE metadata, Midnight `ENTRY-POINT`, intrinsic
   `FUNCTION PERSISTENT-HASH` nodes, intrinsic `FUNCTION IDENTITY`
   Field assignment-return nodes, disclosure source-to-target direction,
   public boundary names, and no-diagnostic Midnight lowering.
   Then broaden positive renderer families beyond the current Cardano
   scalar and Midnight pure-hash shapes, starting with ABI-backed
   ledger-read and bulletin-board models and keeping map lookup success
   gated on MZK-K. The next broadening step should add model-ID and
   source-span detail to parser-intent failures before backend
   compilation.
5. **PBT-G-02: invalid diagnostic roundtrip.**
   Extend invalid checks so parser, target, type, privacy, adapter,
   proof-setup, direct-emitter, artifact-lifecycle, proof-runner, and
   comparison failures assert machine phase/code plus
   `locationKind`/`location` rows. Source failures use source spans;
   adapter/proof/artifact failures use ABI or artifact locations where
   no source span exists. Human messages may be printed, but they must
   not be the generated-property assertion surface.
6. **PBT-H-01: ABI-driven scenario generators.**
   Generate entry arguments, ledger snapshots, map snapshots, witness
   returns, expected returns, expected ledger writes, and expected local
   failure phases from `contract.midnight-abi.json` and
   `inputAdapterContract`. Map scenarios must consume `mapBoundary` and
   emit `value.mapEntries`. Generated map lookup success remains blocked
   until MZK-K has honest map proof semantics; map-boundary negative
   cases are still valid generated adapter tests. The invalid replay
   path already constructs boundary input rows from
   `inputAdapterContract` for overwide entry/ledger/witness cases,
   duplicate entry inputs, duplicate map keys, map proof-contract
   failures, replay-supplied map proof-semantic spoofing, and the
   map-lookup fail-closed cases for missing selected-key membership,
   omitted selected-key rows, missing map snapshots, duplicate normalized
   keys, selected-key unfingerprintable evidence, missing selected-value
   boundaries, and selected-value boundary mismatches. The generated
   proof-runner replay-schema
   preflight also models map-boundary wrong-domain, short-byte, and
   bad-range key/value failures as typed `Generated_model.scenario`
   failures before serializing them to `value.mapEntries` and replaying
   the ABI adapter diagnostics. The remaining work is broader value
   generation plus positive/negative scenario family breadth from those
   ABI rows.
7. **PBT-I-01: full intent-preserving shrinkers.**
   Shrink program shape, declarations, expressions, statements,
   scenarios, and expected outcomes while holding the semantic contract
   fixed. Store shrink traces in replay files and validate every
   minimized case with `Generated_model.validate_program` and
   `validate_scenario` before rerunning compiler phases.
8. **PBT-J-01: versioned replay runner.**
   Continue extending `cabol replay` from generic artifact validation
   and exact generated invalid source diagnostics into an exact replay
   command that reloads normalized model intent, scenario values,
   expected result, relevant artifact digests, tool versions, and
   private-value redaction metadata, then reruns only the relevant phase.
   It must reproduce parser, validation, lowering, ABI adapter,
   proof-setup, direct-emitter, proof-runner, and comparison failures
   without the random generator.
9. **PBT-K-01: independent pure oracle.**
   Add an evaluator for the deterministic subset: integers, booleans,
   fixed bytes, byte vectors, scalar fields, simple maps and vectors,
   conditionals, bounded loops, deterministic intrinsics, explicit
   rejection codes, and local boundary width/range checks. It must treat
   `FUNCTION PERSISTENT-HASH(...)` as pure source syntax and overwide
   adapter or witness values as local phase errors, never as COBOL
   truncation or `EXPECT REJECTS`.
10. **PBT-L-01: backend property layers.**
    Add backend checks only after replay exists, in this order:
    parser/validation/lowering, Cardano `pluc` execution when available,
    Midnight privacy and artifact determinism, Compact-managed
    comparison, and official-direct comparison only for subsets whose
    MZK milestones have real official artifacts. Optional tools skip in
    default runs; tool-required runs fail with actionable missing-tool
    diagnostics.
11. **PBT-M-01: command and CI surface.**
    The initial local Makefile targets are shipped:
    `make test-property`, `make test-property-pluc`,
    `make test-property-midnight`, and `make test-property-long`.
    Remaining work is CI grouping and any future strict external-tool
    profile once the corresponding backend property layer is replayable.
12. **PBT-N-01: source-level property declarations.**
    Parse and typecheck `VERIFICATION DIVISION` /
    `PROPERTY-TESTING SECTION` after generated replay, oracle, backend,
    and command surfaces exist. Normal compilation must ignore these
    declarations for production artifacts, and a contract with property
    declarations must compile to the same UPLC/Midnight artifacts as the
    same contract without them.

#### Recommended Next Slices From HEAD

Use this as the concrete commit sequence for the property framework.
Each slice should add executable evidence or a replayable failure format.
The generated framework must continue to preserve the Midnight v1 source
rules: no `PLUTUS-UPLC-V3` alias, no hash `CALL`, no implicit-output
witness `USING`, no reversed disclosure, no byte/scalar conflation, and
no truncating an overwide boundary value into success.

1. **PBT-F.1 follow-up: seeded invalid-profile model families.**
   Keep `generated-model-invalid-families` running multiple seeds/counts
   across the shipped invalid families, and extend it only with new
   invalid classes that have stable phase/code and redaction policy.
   Acceptance: every generated invalid case carries target, backend,
   model IDs, expected phase/code, and redaction intent before rendering
   or validation.
2. **PBT-F.2: invalid shrinker locks, shipped seeded guard.**
   Keep `generated-model-invalid-shrinkers` running against the seeded
   invalid-profile families. Acceptance: shrinker tests continue to
   prove a failing case cannot turn `CALL "PERSISTENT-HASH"` into
   `FUNCTION PERSISTENT-HASH`, cannot reinterpret `OCTET-VECTOR` as a
   scalar field, cannot reinterpret `ZK-FIELD-ELEMENT` as bytes, cannot
   swap disclosure operands, cannot change the modeled source construct,
   cannot accept `PLUTUS-UPLC-V3`, cannot remove duplicate boundary or
   map-key failures, and cannot shrink a 65-byte `PIC X(64)` boundary
   failure to a 64-byte success.
3. **PBT-F.3: replay files for minimized invalid cases, shipped guard.**
   Keep `generated-model-invalid-replays` in the default generated
   property run. Acceptance: the harness-level replay path keeps
   persisting source, model IDs, seed, shrink path, target, backend
   mode, expected phase/code, source spans, canonical PIC/USAGE/domain
   records, boundary payload lengths, artifact digests, and redaction
   status, and reproduces parser, frontend validation, target/lowerer/type,
   adapter, proof-setup, and artifact-lifecycle failures without rerunning the
   generator. Invalid scenario replays must keep typed ABI-boundary
   descriptors and prove the selected entry, ledger, or witness callback
   row exists in `inputAdapterContract` before validating supplied
   values. They must also check those values against the ABI row contract
   for exact/max byte lengths, byte/scalar domains, witness redaction,
   integer minima, and `mapBoundary` key/value shapes.
4. **PBT-G.1: parser and intent roundtrip for positive renderers.**
   Compare real parser output and lowered intent back to the model:
   target directive, divisions, storage section, entry boundary, storage
   domain, intrinsic-expression nodes, disclosure direction, privacy
   role, and expected public boundary names. Acceptance: renderer bugs
   fail with model ID and source span before backend compilation.
5. **PBT-G.2: invalid diagnostic roundtrip.**
   Extend invalid-profile checks so parser/lowerer/adapter/proof-setup
   failures compare machine phase/code/location rows, not human
   diagnostic strings. Source failures use `source-span` locations;
   current non-source failures use ABI-boundary, map-ABI-contract, or
   artifact-JSON locations. Acceptance: expected diagnostic changes
   require a model update rather than brittle text edits.
6. **PBT-H.1: ABI-driven scenario generators.**
   Generate entry arguments, ledger snapshots, witness returns, expected
   returns, expected ledger writes, and local failure phases from
   `contract.midnight-abi.json` / `inputAdapterContract`, not from source
   names. For maps, consume `mapBoundary` and emit `value.mapEntries`,
   but keep map lookup official-direct success blocked until MZK-K has
   real map proof semantics. The initial invalid-replay guard already
   binds scenario boundary metadata to `inputAdapterContract` instead of
   strings such as `post_message` or `get_local_witness`, constructs the
   current invalid scenario payload rows from selected ABI rows, and
   checks those payloads back against the same rows. The current
   map-boundary preflight now also owns wrong-domain, short-byte, and
   bad-range key/value component failures as typed generated scenarios
   before replay-value conversion. This slice finishes broader value
   construction and positive/negative family breadth from ABI rows.
   Acceptance: pure, scalar ledger, byte ledger, group-leaf ledger,
   map-boundary-negative, witness, and bulletin-board scenario models
   can replay from ABI metadata alone.
7. **PBT-I.1: full intent-preserving shrinkers.**
   Shrink model nodes, declarations, expressions, statements, scenarios,
   and outcomes while holding target, spelling class, canonical type
   record, semantic domain, privacy role, disclosure order, boundary
   phase, and diagnostic code fixed. Acceptance: shrink traces are
   stored in replay files and every minimized case still validates
   against `Generated_model.validate_program` / `validate_scenario`.
8. **PBT-J.1: versioned replay runner.**
   Implement a replay runner for persisted generated failures. It should
   reload the source/model/scenario metadata, rerun only the relevant
   compiler or backend phase, and compare machine phase/code, artifact
   digests, and redaction policy. Acceptance: parser, validation,
   lowering, ABI adapter, proof-setup, direct-emitter, proof-runner, and
   comparison failures can all be reproduced from disk.
9. **PBT-K.1: pure semantic oracle.**
   Add an independent evaluator for the first deterministic subset:
   integers, booleans, fixed bytes, byte vectors, scalar fields, simple
   maps/vectors, conditionals, bounded loops, deterministic intrinsics,
   rejection codes, and boundary width checks. Acceptance: generated
   pure Cardano and Midnight cases can be checked before invoking
   `pluc`, Compact, or official Midnight tools.
10. **PBT-L.1: backend property layers in strict order.**
    Add backend checks only after replay exists: parser/validation/
    lowering first, Cardano `pluc` when available, Midnight privacy and
    artifact determinism, Compact-managed comparison, and official-direct
    comparison only after the ZKIR target has real official artifacts for
    that subset. Acceptance: optional tools skip cleanly in default runs
    and tool-required runs fail with actionable missing-tool diagnostics.
11. **PBT-M.1: command and CI surface.**
    Keep the shipped `make test-property`, `make test-property-pluc`,
    `make test-property-midnight`, and `make test-property-long`
    targets. Acceptance: fast deterministic runs are CI-safe, long runs
    retain artifacts, stale replay JSON is cleaned before retained
    replay generation, and logs point to replay paths rather than
    dumping large generated sources.
12. **PBT-N.1: source-level property declarations.**
    Parse and typecheck `VERIFICATION DIVISION` /
    `PROPERTY-TESTING SECTION` only after generated replay and command
    surfaces are mature. Normal compilation must ignore these
    declarations for production artifacts. Acceptance: a contract with
    property declarations compiles to the same UPLC/Midnight artifacts as
    the same contract without them, while property commands execute the
    declarations through the replay runner.

#### Critical Path Runbook From HEAD

This is the working order for property-framework commits. It is stricter
than the long phase narrative: every step either adds executable
evidence, a replayable failure format, or a guard that prevents the
generator from silently testing a different language than CABOL accepts.

1. **Preserve the existing corpus guard first.**
   Before changing generated-property code, run
   `dune exec test/property/test_compiler_properties.exe` and confirm
   the existing determinism, optimized-compilation determinism, and
   corpus-totality properties are independent from generated-model
   failures. New
   generated tests may share helper libraries, but they must not make the
   corpus executable depend on generated replay files or external tools.
2. **Keep positive and invalid models separate in the type layer.**
   Every generated program must know whether it is a positive source
   model or an invalid-profile model before rendering. Positive models
   may only use accepted v1 spellings. Invalid models must carry an
   expected phase/code before any renderer can print old hash `CALL`,
   implicit witness-output `USING`, reversed disclosure, byte/scalar
   mixed declarations, malformed artifact rows, or overwide boundary
   scenarios.
3. **Keep seeded invalid-profile families ahead of broad roundtrip.**
   The seeded PBT-F layer already covers target errors, old Midnight
   syntax, mixed type sugar, boundary size errors, witness-return
   errors, duplicate frontend `ENTRY-POINT` declarations, duplicate
   frontend `ENTRY-POINT ... USING` arguments, duplicate boundary inputs,
   duplicate map keys, and malformed direct-emitter artifacts. Future
   breadth must preserve the same stable
   model ID, source span when rendered, expected phase, expected
   diagnostic code, target, backend mode, and redaction policy.
4. **Preserve invalid shrinker locks immediately after the generators.**
   The seeded shrinker-lock guard now minimizes invalid-profile cases
   and rejects repaired bad candidates. Keep it passing while adding
   replay. Shrinkers may delete unrelated declarations, simplify
   expressions, minimize map entries, and reduce overwide payloads to
   the smallest still-failing size. They must not turn an invalid hash
   `CALL` into `FUNCTION PERSISTENT-HASH`, change `OCTET-VECTOR` into a
   field scalar, change `ZK-FIELD-ELEMENT` into bytes, change the
   modeled source construct, accept `PLUTUS-UPLC-V3`, swap disclosure
   operands, drop the duplicate field that triggers an adapter
   diagnostic, drop the duplicate map key, or shrink a 65-byte
   `PIC X(64)` input to a 64-byte success.
5. **Preserve minimized invalid replay before moving to expensive phases.**
   The shipped first replay schema covers source, model IDs, seed,
   shrink path, target, backend mode, expected phase/code, canonical
   PIC/USAGE/domain records, boundary payload lengths, source spans,
   SHA-256 artifact digests, and redaction status. Keep it reproducing
   parser, frontend validation, target/lowerer/type, adapter, proof-setup, and
   malformed-artifact failures without `pluc`, Compact, official
   Midnight tools, or the random generator. Extend it carefully as PBT-G
   and PBT-H add richer intent and ABI-driven scenarios.
6. **Roundtrip positive renderers against parser intent.**
   Once invalid generation has shrink/replay protection, compare parsed
   positive sources back to model intent: `COMPILER-TARGET`, divisions,
   storage sections, canonical PIC/USAGE/domain triples, intrinsic
   `FUNCTION` nodes, host `CALL` nodes, disclosure direction, entry
   boundaries, property-facing names, and privacy roles. Failures should
   report model ID and source span, not just generated source text.
7. **Roundtrip invalid diagnostics by machine fields.**
   Invalid-profile source and scenario failures must compare phase/code,
   `locationKind`/`location`, target, backend mode, and redaction
   status. Source spans are one location kind; ABI-boundary,
   map-ABI-contract, and artifact-JSON rows cover current non-source
   replay failures. Human diagnostic strings can be printed for
   developers, but they must not be the assertion surface for generated
   properties.
8. **Generate scenarios from ABI sidecars, not source-name heuristics.**
   PBT-H should consume `contract.midnight-abi.json`,
   `inputAdapterContract`, proof-plan rows, and direct-boundary metadata
   to build entry arguments, ledger snapshots, witness returns, expected
   returns, and expected ledger writes. Map snapshots must use
   `mapBoundary` and `value.mapEntries`; generated map lookup success
   remains blocked until MZK-K has real proof semantics.
9. **Extend replay before adding backend execution.**
   Replay files must include enough data to rerun the exact failing
   phase: generated source, normalized model intent, scenario values,
   expected result, artifact digests when artifacts exist, tool versions
   when tools participate, and private-value redaction/digest metadata.
   A generated failure that cannot be replayed from disk is not ready for
   CI.
10. **Build the pure oracle before backend comparison.**
    The oracle owns deterministic source semantics for integers,
    booleans, fixed bytes, byte vectors, scalar fields, simple maps and
    vectors, bounded loops, conditionals, deterministic intrinsics,
    explicit rejection codes, and local boundary width/range checks. It
    must model `FUNCTION PERSISTENT-HASH(...)` as a pure expression and
    must model overwide adapter/witness values as local phase errors,
    never as COBOL truncation or `EXPECT REJECTS`.
11. **Layer backends in increasing cost and trust.**
    Run parser/validation/lowering properties first, then Cardano
    `pluc` when available, then Midnight privacy/artifact determinism,
    then Compact-managed comparison, and only then official-direct
    comparison for subsets whose MZK milestones have real official
    artifacts. Optional tools skip in default runs; strict tool-required
    runs fail with missing-tool diagnostics.
12. **Keep command targets and add CI after replay is stable.**
    The local Makefile targets now exist. CI logs should point to replay
    paths and compact summaries rather than dumping large generated
    source or private payloads.
13. **Add source-level property declarations last.**
    `VERIFICATION DIVISION` / `PROPERTY-TESTING SECTION` should consume
    the mature generated replay/oracle/backend runner. Normal compile
    must ignore property declarations for production artifacts, and a
    contract with properties must compile to the same UPLC/Midnight
    artifacts as the same contract with the property section removed.

Hard stop conditions for property work:

- do not let a positive generator emit `PLUTUS-UPLC-V3`,
  `CALL "PERSISTENT-HASH"`, implicit-output witness `USING`,
  `DISCLOSE target FROM source`, byte/scalar mixed storage, or a
  truncating overwide-input success;
- do not let a shrinker repair an invalid-profile case into valid source
  or a local input error into `EXPECT REJECTS`;
- do not run backend comparison for generated failures that lack replay
  files;
- do not promote source-level property declarations before generated
  replay, shrinkers, oracle, and command surfaces exist;
- do not serialize raw private witness values or raw private map payloads
  in replay files, logs, CI output, or human failure summaries.

#### PBT-B.1: Add The Generated-Property Harness Executable

Status: shipped for the harness executable and first concrete Midnight
replay-artifact property.

Next actions:

1. Keep `test_generated_properties.exe` separate from
   `test_compiler_properties.exe`.
2. Keep the deterministic flags stable:
   `--seed`, `--count`, `--shrink-limit`, `--target`,
   `--backend-mode`, `--property`, and `--replay-output`.
3. Keep property output machine-readable enough for CI logs:
   `generated-property-ok`, `generated-property-skip`, and
   `GENERATED-PROPERTY-FAILED` lines must continue to include property,
   seed, target, backend mode, and scenario/failure metadata.
4. Extend the existing `midnight-proof-runner-replay-schema` property
   only through stable replay artifact fields, including the selected
   external contract decision, not by scraping human diagnostics.
5. Keep typed generated model work in `generated_model.ml` and later
   PBT-D/PBT-E modules instead of expanding this harness with ad hoc
   string generators.

Done when:

- `dune exec test/property/test_generated_properties.exe` passes;
- `dune exec test/property/test_generated_properties.exe -- --seed 7 --count 2 --shrink-limit 4 --target MIDNIGHT-ZKIR-V1 --backend-mode official-direct-zkir --property midnight-proof-runner-replay-schema` passes;
- `dune exec test/property/test_generated_properties.exe -- --property midnight-proof-runner-replay-determinism --seed 51915 --count 1` passes when the opt-in determinism guard is being touched;
- `dune exec test/property/test_compiler_properties.exe` still passes.

#### PBT-B.2: Separate Corpus And Generated Failure Reporting

Status: partially shipped. The generated property harness is a separate
executable with generated-specific output and failure headers. Broader
CI grouping remains PBT-M work.

Next actions:

1. Ensure OUnit/QCheck suite names distinguish `corpus` from
   `generated-model`.
2. Keep corpus determinism, optimized-compilation determinism, and
   totality failures from being hidden by generated-model failures.
3. Keep generated-model failures from changing normal compile artifacts,
   UPLC, Compact output, Midnight handoff files, source maps, or
   Blaster metadata.
4. Document the two executables in the property design and update
   `STATE.md` only after generated tests actually exist.

Done when:

- default test output makes the failing property layer obvious;
- the corpus suite remains an always-on guard for every later PBT slice.

#### PBT-C: Build The Typed Model Skeleton

Status: shipped for the initial reusable model skeleton and construction
checks.

Next actions:

1. Keep `test/property/generated_model.ml` free of source rendering and
   parser roundtrips.
2. Keep target and backend-mode model types covering `CARDANO-UPLC-V3`,
   `MIDNIGHT-ZKIR-V1`, `compact-managed-zkir`,
   `experimental-direct-handoff`, and `official-direct-zkir`.
3. Keep program, division, section, declaration, entry point, statement,
   expression, scenario, and expected-outcome records carrying stable
   model IDs.
4. Keep source spelling separate from canonical compiler intent for each
   declaration and statement.
5. Keep expected failures as data: phase, diagnostic code, source
   construct, and whether private data must be redacted.
6. Extend the model only through PBT-D invariants and later renderer
   needs, not by adding ad hoc source strings to generated scenarios.

Done when:

- `dune exec test/property/test_generated_properties.exe -- --property generated-model-skeleton` passes;
- tests can build representative models without rendering strings;
- no generator path needs to parse partial source text to recover type,
  target, privacy, or failure intent.

#### PBT-D: Enforce Canonical Type, Domain, And Privacy Invariants

Status: shipped for initial generated-model invariant validation.

Next actions:

1. Keep `Generated_model.validate_program` and `validate_scenario` as
   the source-free invariant gate before any renderer or shrinker runs.
2. Keep the canonical declaration triple explicit: source spelling,
   canonical `PIC`, canonical `USAGE`, and semantic domain.
3. Keep privacy role separate from type domain: public entry input,
   public ledger snapshot, ledger output, private witness input, local
   scratch, and invalid-profile fixture.
4. Keep boundary phase explicit: source-only, compile, input-adapter,
   proof-setup, contract-reject, verifier-reject, emitter-unsupported,
   artifact-lifecycle, or external-tool.
5. Extend the validator as new model node kinds land; do not move these
   checks into renderers.

Done when:

- `dune exec test/property/test_generated_properties.exe -- --property generated-model-invariants` passes;
- the property rejects `PLUTUS-UPLC-V3` modeled as success,
  byte/scalar mixed declarations, width-based reinterpretation of
  32-byte values as field scalars, field sugar reinterpreted as bytes,
  missing expected diagnostics for invalid-profile nodes, and overwide
  boundary values modeled as success;
- shrinkers and renderers can rely on model invariants for the shipped
  model fields instead of rechecking the same policy ad hoc.

#### PBT-E: Render Positive CABOL Source

Status: shipped for the first positive Cardano/Midnight renderer slice,
the first scalar, exact byte-vector, and scalar Field disclosed-write
slices, the first scalar and byte-vector read-only ledger broadening
slices, the first fixed-byte/Boolean/scalar Field constant return
broadening slice, the first witness-backed hash-disclosure slice, and
the generated two-entry privacy bulletin-board source slice.

Next actions:

1. Keep `Generated_renderer.render_positive_program` validating models
   before source rendering.
2. Keep rendered positive `MIDNIGHT-ZKIR-V1` source on v1 forms:
   `FUNCTION PERSISTENT-HASH(...)`, explicit host calls when present,
   `OCTET-VECTOR LENGTH N` or
   `PIC X(N) USAGE IS OCTET-VECTOR`, scalar-field declarations only for
   scalar-field values, and source-to-target disclosure.
3. Keep rendered programs as complete `.cabol` contracts with
   IDENTIFICATION, ENVIRONMENT, DATA, PROCEDURE, and END CONTRACT forms.
4. Extend renderer coverage beyond the shipped Cardano scalar,
   Midnight pure-hash, scalar/exact-byte/scalar-Field disclosed write,
   exact byte-vector, exact `Bytes<5>`, `Uint<64>`, Field, and Boolean identity,
   scalar/byte-vector read-only ledger,
   fixed-byte/Boolean/scalar Field constant return, witness, and
   bulletin-board shapes to map-boundary and later scenario-backed
   shapes in follow-up slices.
5. Keep every positive rendering parsed through the real parser as part
   of renderer tests.

Done when:

- `dune exec test/property/test_generated_properties.exe -- --property generated-model-positive-renderers` passes;
- rendered Cardano scalar, Midnight pure-hash, Midnight scalar
  disclosed ledger-write, Midnight exact byte-vector disclosed
  ledger-write, Midnight scalar Field disclosed ledger-write, Midnight
  exact byte-vector, `Uint<64>`, scalar Field, and Boolean identity
  assignment-return, Midnight scalar
  read-only ledger, Midnight byte-vector read-only ledger, Midnight
  fixed-byte/Boolean/scalar Field constant return, Midnight pure
  `EXIT-CIRCUIT` / bare `GOBACK` unit completion, Midnight witness-backed
  hash-disclosure, and Midnight privacy bulletin-board
  programs use no generator-only dialect and parse through the real
  parser;
- parser roundtrip checks the parsed compiler target against the model;
- renderer failures preserve model IDs and machine-readable render codes.

#### PBT-F: Render Invalid-Profile Source And Scenario Cases

Status: partially shipped for the first deterministic invalid-profile
renderer/source, ABI-boundary scenario, direct-emitter artifact,
seeded-family, and seeded shrinker-lock slice.

Implemented coverage:

1. `Generated_renderer.render_invalid_profile_program` uses its own
   `generated-invalid-profile-renderer-v1` path and refuses success
   models.
2. `generated-model-invalid-renderers` verifies that the positive
   renderer rejects every invalid fixture before source output.
3. Missing target, unknown target, and rejected `PLUTUS-UPLC-V3` source
   render only as parser-phase expected diagnostics with stable
   `CABOL-TARGET-*` codes.
4. Old `CALL "PERSISTENT-HASH" ... RETURNING ...` renders only as a
   `MIDNIGHT-INTRINSIC-001` fixture.
5. Implicit-output `CALL "GET-LOCAL-WITNESS" USING target` renders only
   as a `MIDNIGHT-WITNESS-002` fixture.
6. `DISCLOSE target FROM source` renders only as a disclosure-direction
   parser diagnostic fixture with `CABOL-DISCLOSURE-DIRECTION` and is
   never repaired by swapping operands.
7. Mixed byte/scalar storage sugar renders only as
   `MIDNIGHT-TYPE-004`/`MIDNIGHT-TYPE-005` type-domain diagnostics.
8. Overwide public entry arguments and ledger snapshots are checked
   through the real ABI input-adapter APIs as `MIDNIGHT-SIZE-001` in
   phase `input-adapter`.
9. Overwide witness returns are checked through the real ABI witness
   return API as `MIDNIGHT-SIZE-001` in phase `proof-setup`.
10. Malformed direct-emitter encoder-input artifact fixtures are checked
    through `Direct_zkir_emit.to_yojson_from_encoder_input` as
    `artifact-lifecycle` failures with `blocked-by-malformed-typed-model`
    status and stable `official-*` issue reasons.
11. `generated-model-invalid-families` generalizes those deterministic
    fixtures into seeded target/old-syntax/byte-scalar/overwide/
    duplicate-entry-point/duplicate-entry-argument/duplicate-boundary/
    duplicate-map/map-ABI-contract/map-proof-spoof/map-lookup-fail-closed/
    map-proof-output/direct-emitter invalid-profile cases with stable model
    IDs, expected phase/code, target, backend mode, and redaction policy.
12. `generated-model-invalid-shrinkers` minimizes those seeded cases,
    records shrink paths, validates them with
    `Generated_model.validate_invalid_profile_shrink_result`, and
    rejects deliberately repaired shrink candidates that would accept
    `PLUTUS-UPLC-V3`, rewrite hash `CALL` to `FUNCTION`, swap disclosure
    operands, rewrite the modeled source construct, reinterpret
    `OCTET-VECTOR` as a scalar, reinterpret `ZK-FIELD-ELEMENT` as bytes,
    truncate overwide payloads to success, remove duplicate boundary
    inputs, remove duplicate `ENTRY-POINT ... USING` arguments, or remove
    duplicate map keys.

Remaining actions:

1. Keep replay files for minimized invalid-profile failures in the
   default generated-property guard.
2. Add broader duplicate declaration/ABI-name variants when they have
   stable phase/code expectations and are not already represented by
   boundary-input diagnostics.
3. Keep the seeded family, shrinker-lock, and replay-file properties as
   guards until the broader PBT-I shrinker layer and PBT-J standalone
   replay runner exist.

Done when:

- no invalid-profile renderer is reachable from a positive generator;
- every invalid-profile model carries a stable expected phase/code;
- shrinking or replaying an invalid-profile case cannot accidentally
  convert it into positive source.

#### PBT-G: Roundtrip Parser And Lowered Intent

Status: shipped for the first positive Cardano/Midnight parser/lowerer
intent guard. `generated-model-positive-renderers` now compares the
current rendered positives to parsed contract names, targets, storage
declarations, canonical PIC/USAGE metadata, Cardano paragraph shape,
Midnight `ENTRY-POINT` boundaries, `FUNCTION PERSISTENT-HASH(...)`
operand shape, disclosure direction, public boundary names, scalar
disclosed ledger-write assignment lowering, scalar and byte-vector
read-only ledger `GOBACK RETURNING` over `LEDGER-STORAGE`, local
fixed-byte constant `GOBACK RETURNING` over initialized
`WORKING-STORAGE`, witness host-call/hash-disclosure shape, and the
two-entry privacy bulletin-board guard/reject/disclosure shape. Broader
map-boundary and scenario-backed positive families plus invalid-profile
diagnostic roundtrip remain open; additional invalid-profile diagnostic
breadth can proceed in parallel only when new variants have stable
phase/code expectations.

Next actions:

1. Broaden positive rendered sources beyond the current Cardano scalar,
   Midnight pure-hash, Midnight scalar disclosed ledger write, Midnight
   exact byte-vector disclosed ledger write, Midnight scalar Field
   disclosed ledger write, Midnight scalar/byte-vector read-only ledger,
   Midnight fixed-byte/Boolean/scalar Field constant return, witness hash-disclosure,
   and privacy bulletin-board models toward map-boundary and
   scenario-backed generated shapes.
2. Extend parsed/lowered intent comparison to host-call nodes,
   privacy roles, richer source spans, ABI-backed ledger-read, and any
   MZK-gated map-boundary positive shape.
3. Run invalid-profile renderings through the parser/validator path and
   compare phase/code against the model.
4. Add a model-vs-AST diff that names model ID, source span, expected
   intent, and actual parsed/lowered intent.
5. Fail renderer bugs before codegen or backend execution begins.

Done when:

- a renderer spelling bug is caught as a property-framework failure;
- a parser regression is caught as a compiler failure with stable
  phase/code and location metadata;
- intent comparison does not rely on human diagnostic text.

#### PBT-H: Generate Scenarios From ABI Metadata

Status: partially shipped for ABI-row replay construction and current
positive proof-output contract projection. Invalid scenario replay files
and the generated Midnight proof-runner replay-schema property now derive
boundary row names/sections from `contract.midnight-abi.json` /
`inputAdapterContract`; current positive proof outputs derive required
return/ledger-write rows from `proofPlan.localProofOutputs` and assert
against `proofRunnerOutputContract`. The map-boundary preflight now owns
wrong-domain, short-byte, and bad-range key/value failures as typed
generated scenarios before replay-value conversion, and the canonical
two-entry map snapshot scenarios are accepted by the shared
ABI/model replay-row adapter as official `value.mapEntries` payloads.
Valid Field map components are rendered as official replay `integer`
payloads; deliberate wrong-domain Field failures preserve their invalid
`bytesHex` payload so the adapter still owns the failure. Full scenario
value generation, map proof-output breadth, standalone replay, and shrink
integration remain open.

Next actions:

1. Keep consuming `contract.midnight-abi.json` and
   `inputAdapterContract` for Midnight scenario generation instead of
   inferring boundary rules from source names.
2. Generate entry arguments, ledger snapshots, map snapshots, witness
   returns, expected public returns, and expected ledger writes.
3. For map snapshots, consume `boundaryKind: "map"` and
   `mapBoundary.key` / `mapBoundary.value` from the ABI, render replay
   values as `value.mapEntries`, and keep key/value failure phases
   separate from any later proof-runner invocation. Until official map
   lookup circuits produce proof artifacts, generated map scenarios are
   adapter/replay fixtures only, not official-direct success scenarios.
4. Generate public boundary width/domain/range errors as
   `input-adapter` failures.
5. Generate witness width/domain/range errors as `proof-setup` failures.
6. Redact or digest private witness payloads in human reports and replay
   files while preserving enough shape metadata to reproduce failures.
7. Broaden pure fixtures beyond the current pure-hash entry payloads,
   then add broader ledger-read, ledger-write, map, witness, and
   bulletin-board scenarios.

Done when:

- a generated scenario replays without rerunning the generator;
- local adapter/proof-setup failures occur before procedure execution;
- private witness values are not leaked by property output.

#### PBT-I: Implement Intent-Preserving Shrinkers

Status: blocked on PBT-H.

Next actions:

1. Shrink typed model nodes before re-rendering source.
2. Shrink identifiers, declarations, expressions, statements, entry
   points, scenarios, expected outcomes, ledger snapshots, maps, and
   witness returns independently.
3. Hold target, backend mode, spelling class, canonical `PIC`, canonical
   `USAGE`, semantic domain, privacy role, disclosure order, boundary
   phase, and diagnostic code fixed.
4. Shrink overwide payloads only to the shortest still-overwide value,
   such as 65 bytes for a `PIC X(64)` adapter failure.
5. Keep direct-ZKIR unsupported-function rows structured; do not shrink
   them into generic Compact-expression fallback rows.
6. Add negative shrinker tests proving it cannot repair hash `CALL` into
   `FUNCTION`, reinterpret octet vectors as scalar fields, reinterpret
   scalar fields as bytes, change the modeled source construct, swap
   disclosure operands, or truncate a failing adapter value into
   success.

Done when:

- every minimized case still tests the same language decision as the
  original generated case;
- shrink logs can explain what changed and which invariants were held.

#### PBT-J: Persist Versioned Replay Files

Status: blocked on PBT-H and PBT-I.

Next actions:

1. Define a versioned replay schema with format name and schema version.
2. Persist source, model IDs, seed, shrink path, target, backend mode,
   scenario values, expected outcome, phase, diagnostic code, and source
   spans.
3. Persist canonical type/domain metadata for every boundary value.
4. Persist ABI digest, direct-artifact digest, source-reference map
   digest, external tool versions, and proof artifact digests as those
   layers become available.
5. Redact or digest private witness values by default.
6. Add a replay runner that executes the file without invoking the
   random generator.
7. Make replay path printing mandatory for generated-property failures
   once this step lands.

Done when:

- parser, validation, lowering, adapter, proof-setup, artifact,
  execution, and comparison failures can be reproduced from disk;
- CI logs point to replay files instead of dumping huge generated
  sources.

#### PBT-K: Implement A Pure Semantic Oracle

Status: blocked on replay stability.

Next actions:

1. Implement an interpreter for the first deterministic subset:
   integers, booleans, fixed bytes, byte vectors, field scalars, simple
   maps/vectors, conditionals, bounded loops, deterministic intrinsics,
   rejection codes, and local boundary width/range checks.
2. Keep the oracle independent from compiler lowering and UPLC/ZKIR
   codegen.
3. Use the model IDs in oracle traces so disagreements point back to
   generated declarations and expressions.
4. Compare oracle results against parser/lowering behavior before
   invoking `pluc`, Compact, or official Midnight tooling.

Done when:

- pure generated Cardano and Midnight cases can fail fast against an
  independent expected result;
- oracle/compiler disagreements produce replayable, minimized cases.

#### PBT-L: Add Backend Property Layers In Strict Order

Status: blocked on PBT-J and PBT-K.

Next actions:

1. Add parser/validation/lowering properties first; these must run in
   the default environment.
2. Add Cardano `pluc` execution properties where the tool is available,
   with a strict tool-required mode for CI profiles that expect it.
3. Add Midnight privacy and artifact-determinism properties that do not
   require official proof artifacts.
4. Add Compact-managed comparison properties when the Compact toolchain
   is present.
5. Add official-direct comparison properties only after real official
   `.zkir`, `.bzkir`, keys, and proof-runner support exist.
6. Preserve source, replay file, artifact digests, phase/code, and tool
   versions for every backend mismatch.

Done when:

- optional external tools skip cleanly in default runs;
- strict modes fail clearly when required tools are unavailable;
- backend mismatches are minimized and replayable.

#### PBT-M: Add Commands, CI Profiles, And Reporting

Status: initial Makefile command surface shipped; CI workflow wiring and
future source-level property declarations remain open.

Next actions:

1. Keep `make test-property` as the fast deterministic local profile:
   corpus QCheck plus the generated harness with overridable seed,
   count, target, backend mode, and shrink-limit flags.
2. Keep `make test-property-pluc` as the explicit tool-required Cardano
   structural profile. It fails early when `pluc` is unavailable and
   validates golden UPLC parsing; full accept/reject execution remains in
   the existing `test-pluc-integration` / `test-o3-correctness` targets
   until PBT-L promotes a green backend execution layer.
3. Keep `make test-property-midnight` as the full local Midnight
   artifact/privacy profile. It writes retained proof-runner,
   direct-comparison, and invalid replay directories under
   `_build/property-replays`, cleans stale JSON before generation, reloads
   replay-file modes, and validates the retained directories through
   production `cabol replay`.
4. Keep `make test-property-long` as the high-count local/nightly
   profile with retained artifacts and replay determinism checks.
5. Add CI workflow grouping and any future strict external-tool
   requirements only after the corresponding backend property layer is
   replayable.
6. Keep long generated source and artifact bodies on disk, not in test
   logs.

Done when:

- developers can rerun a single minimized failure from the printed
  command/replay path;
- CI has a fast default property profile and optional strict profiles.

#### PBT-N: Add Source-Level Property Declarations Last

Status: deliberately last.

Next actions:

1. Parse and typecheck `VERIFICATION DIVISION` /
   `PROPERTY-TESTING SECTION` forms for `PROPERTY`, `GENERATE`,
   `INITIAL LEDGER`, `WITNESS`, `RUN ENTRY-POINT`, `EXPECT ACCEPTS`,
   `EXPECT REJECTS`, `EXPECT INPUT-ERROR`, and `EXPECT LEDGER`.
2. Lower source-level declarations into the same replay/scenario runner
   used by generated properties.
3. Prove normal `cabol compile` ignores property declarations for
   production artifacts.
4. Add a contract-level property example for the Midnight bulletin board
   using `FUNCTION PERSISTENT-HASH(...)`, byte-vector declarations,
   source-to-target disclosure, and phase-qualified overwide-input
   expectations.
5. Add negative tests proving source-level properties cannot use the old
   hash `CALL`, reversed disclosure, byte/scalar conflation, or silent
   truncation expectations as accepted syntax.

Done when:

- a contract with property declarations compiles to the same production
  artifacts as the same contract without them;
- property commands execute those declarations through replay;
- source-level examples use the same v1 language as hand-written
  contracts and generated models.

### Immediate Atomic Work Queue

This is the concrete remaining-work queue for the next implementation
passes. Each item is intentionally small enough to review and commit on
its own. Do not merge a later item into an earlier one unless the earlier
item's acceptance evidence still remains separately visible in tests or
docs.

Current disposition at HEAD: PBT-A exists as the ongoing guard because
the corpus QCheck executable is implemented and passing. PBT-B is
implemented as the generated-property harness plus the first concrete
Midnight proof-runner replay-schema property, now covering static
readiness, untrusted success, verified pure-hash success with
`officialZkir: true` and `officialSuccessAllowed: true`, verified
fixed-byte, Boolean value, and scalar Field constant return successes
with no runtime inputs, verified scalar and exact `Bytes<32>`
disclosed ledger-write success with
redacted `entryArguments` and `ledgerWrites` rows, verified scalar
read-only ledger success with a
redacted `ledgerSnapshots` replay row,
verified byte-vector read-only ledger success with a redacted exact
`ledgerSnapshots` replay row, verified scalar Field identity checked-copy
success from generated `FIELD-IDENTITY-OFFICIAL` source, verified scalar
Boolean identity checked-copy success for both true and false inputs from
generated `BOOLEAN-IDENTITY-OFFICIAL` source, scalar ledger snapshot
overflow failure, byte-vector ledger snapshot exact-width failure, scalar
Field identity over-modulus and wrong-domain replay-validation failures,
scalar Boolean identity wrong-domain replay-validation failure, overwide
input failure,
invalid replay JSON, non-object top-level replay JSON, a missing required
`entryArguments` replay section, proof-output circuit mismatch,
verifier-output circuit mismatch, proof-output non-object artifact
rejection, verification-output non-object artifact rejection, verifier
rejection, verifier success alias conflict, non-Boolean verifier success
alias rejection, verified incomplete proof-circuit replay coverage,
verified bulletin-board bundle replay success from generated source, and
top-level selected external contract decision
assertions for stable ledger-v8 / ZKIR 2.1 proof-tool and proof-runner
contracts.
Map-shaped ledger snapshot replay validation now has focused backend
coverage through ABI `mapBoundary` metadata and redacted
`value.mapEntries` payloads, and the default generated replay-schema
property now includes ABI-derived map-boundary preflights for current
key/value families. The generated model also owns a structured blocked
`LEDGER-MAP-LOOKUP.lookup_balance` fixture: it checks the direct
`map-lookup` row, `Map<Bytes<32>, Uint<64>>` / `Bytes<32>` /
`Uint<64>` type metadata, ready direct-plan and encoder-input handoff,
`rawZkirEmitted: false`, `officialZkir: false`, blocked IrSource
candidate status, complete read-only replay evidence, materialized
membership and selected-value membership witnesses, and the absence of
promoted/release-ready statuses.
This still does not generate official map lookup proof artifacts: map
lookup success remains blocked until MZK-K has honest
membership/non-membership proof semantics.
The 2026-07-08 map lookup replay helper now also asserts the clean
adapter completion row for matched read-only map lookup evidence
(`adapter-read-only-map-lookup-evidence-complete`) and the official-text
selected-value membership hash assertion fields
(`selectedValueMembershipBindingHashAssertionBound`, opcode `assert`,
and `persistent-hash-selected-value-entry-membership-v1`). Generated
invalid replay coverage guards that fail-closed map lookup artifacts do
not claim adapter-complete evidence. This remains replay/evidence
coverage only; generated map lookup success still waits for official
membership and selected-value membership proof semantics.
PBT-C is implemented as the typed generated model skeleton plus
construction property. PBT-D is
implemented as the generated-model invariant validator plus property.
PBT-E is implemented for the first positive renderer/parser-roundtrip
slice plus scalar/exact byte/scalar Field disclosed-write, scalar Field
and Boolean identity assignment-return, scalar/byte-vector ledger,
fixed-byte/Boolean/scalar Field constant, and witness-backed hash-disclosure
broadening.
PBT-F is shipped through the
first deterministic invalid-profile
renderer/source, ABI-boundary scenario, direct-emitter artifact fixture,
seeded invalid-family slice, seeded shrinker-lock guard, and minimized
invalid replay files. Duplicate `ENTRY-POINT` declarations and duplicate
`USING` arguments are both modeled; only narrower duplicate
declaration/ABI-name breadth remains.
PBT-G has its first positive parser/lowerer intent guard, the current
generated invalid machine diagnostic roundtrip guard across source and
non-source replay locations, proof-runner replay-schema machine
diagnostic row assertions for the current 119 replay
scenarios, including the selected same-target scalar Field, Boolean, and
exact `Bytes<32>` branch ledger-write replay cases, the complete
generated bulletin-board bundle and
generated qualified group-leaf ledger replay plus source-level folded
`Uint<64>` constant arithmetic replay plus scalar Field constant-return
replay plus source-level guard-pinned public `Uint<64> + 1` / `- 1` /
`+ 2` / reversed `+ 2` / `- 2`
replay plus source-level Boolean-binary branch-return replay plus
source-level scalar Field equality branch-return replay plus
source-level fixed-byte `STRING ... DELIMITED BY SIZE` /
`bytes-concat` replay plus exact `Bytes<32>` `LENGTH OF` /
`length-property` replay plus static `Vector<Bytes<32>>` `LENGTH OF` /
`length-property` replay plus static `Vector<Bytes<32>>` direct return /
`vectorElements` replay plus static `Vector<Uint<64>>` direct return /
`vectorElements` replay plus static `Vector<Field>` direct return /
`vectorElements` replay plus static `Vector<Boolean>` direct return /
`vectorElements` replay plus static `Vector<Boolean>` membership replay
plus static `Vector<Boolean>` indexed-read replay plus exact fixed-byte `SLICE-BYTES` /
`slice-output` replay plus exact fixed-byte indexed-read /
`index-access-output` replay plus fixed-byte `INSPECT ... REPLACING`
ALL/FIRST/LEADING replay plus pure `EXIT-CIRCUIT` / bare `GOBACK`
unit-completion replay
plus exact `Bytes<32>` and
`Uint<64>` identity replay successes and their generated byte-width /
unsigned-range replay-validation failures plus generated witness-return
proof-setup exact-width failure, the
direct-comparison machine-schema matrix for scalar/exact byte/scalar
Field disclosed-write missing managed proof references, byte mismatches,
and copied byte matches, and the first
scalar/exact byte/scalar Field disclosed-write, scalar/byte-vector
read-only ledger, exact byte-vector/`Uint<64>`/scalar Field/Boolean
identity assignment-return, fixed-byte/Boolean/scalar Field constant,
and witness-backed
hash-disclosure broadening cases, while broader positive families and
broader comparison/property families remain open.
PBT-H through PBT-N should
remain blocked on their listed predecessors, except for small design
spikes that do not claim implementation status.

2026-07-07 generated-ownership note: straight-line fixed-width
delimiter-only runtime `STRING` and `UNSTRING` now have generated
Midnight official-direct ownership instead of focused-backend-only
coverage. The generated model owns one runtime `STRING SOURCE-VALUE
DELIMITED BY DELIM INTO JOINED` program and one runtime `UNSTRING
SOURCE-VALUE DELIMITED BY DELIM INTO LEFT-PART RIGHT-PART` program
followed by fixed-byte reconstruction. The renderer emits COBOL source
for both, the real parser/lowerer roundtrip checks their statement
intent, the official IrSource checks assert delimiter equality and fixed
`slice-output` / `bytes-concat-output` shapes, and the replay-schema /
determinism matrix now has 119 scenarios including
`verified-byte5-identity-success` for a generated
`OCTET-VECTOR LENGTH 5` `FUNCTION IDENTITY` checked-copy replay,
`verified-runtime-string-delimiter-success` and
`verified-runtime-unstring-delimiter-success`, plus
`verified-runtime-string-pointer-success` and
`verified-runtime-unstring-pointer-success` for bounded straight-line
`WITH POINTER` ownership plus
`verified-uint64-guarded-increment-success` for
`PURE-GUARDED-UINT-INCREMENT-OFFICIAL` with `idx=2`, return `3`, and
`IDX-RANGE` guard intent,
`verified-uint64-guarded-decrement-success` for
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL` with `idx=2`, return `1`, and
`IDX-RANGE` guard intent,
`verified-uint64-guarded-add-delta-success` for
`PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL` with `idx=4`, return `6`,
`verified-uint64-guarded-reversed-add-delta-success` for
`PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL` with `idx=4`, return
`6`, and `verified-uint64-guarded-subtract-delta-success` for
`PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL` with `idx=2`, return `0`,
all under the `IDX-RANGE` guard intent, and
`verified-constant-bytes-concat-success` for zero-input local
`PART-A`/`PART-B` concatenation returning `4142434445`, and
`verified-map-insert-success` for a promoted disclosed
`MAP-OF BYTESTRING TO INTEGER` assignment insert whose replay input and
`mapLedgerWrites` proof output are ABI-derived, and
`verified-branch-boolean-ledger-write-success` /
`verified-branch-bytes-ledger-write-success` for generated-owned replay
coverage of the already-promoted selected same-target Boolean and exact
`Bytes<32>` ledger-write families, and
`verified-boolean-binary-success` for generated-owned replay coverage of
the already-lowered source-level Boolean-binary branch-return family, and
`verified-field-equality-success` for generated-owned replay coverage of
the already-lowered source-level scalar Field equality branch-return
family, and `verified-vector-length-success` for generated-owned replay
coverage of the already-lowered source-level static
`Vector<Bytes<32>>` `LENGTH OF` return family, and
`verified-vector-return-success` for generated-owned replay coverage of
the already-lowered source-level static `Vector<Bytes<32>>` direct
public return family with `allowed_keys` as typed `vectorElements` and a
redacted `returnValue.value.vectorElements` proof output, and
`verified-uint-vector-return-success` for generated-owned replay
coverage of the already-lowered source-level static
`Vector<Uint<64>>` direct public return family with
`numbers = [7, 8, 9]`, `boundaryKind: vector`,
`compactType: Vector<Uint<64>>`, and a
redacted numeric `returnValue.value.vectorElements` proof output, and
`verified-field-vector-return-success` for generated-owned replay
coverage of the already-lowered source-level static `Vector<Field>`
direct public return family with `field_values = [7, 8, 9]` as Field
integer `vectorElements`, `boundaryKind: vector`,
`compactType: Vector<Field>`, and a redacted Field
`returnValue.value.vectorElements` proof output, and
`verified-boolean-vector-return-success` for generated-owned replay
coverage of the already-lowered source-level static `Vector<Boolean>`
direct public return family with `flags = [true, false, true]`,
`boundaryKind: vector`, `compactType: Vector<Boolean>`, and a redacted
Boolean `returnValue.value.vectorElements` proof output, and
`field-vector-return-count-mismatch`,
`field-vector-return-over-modulus`, and
`field-vector-return-wrong-domain` for generated-owned replay
validation failures over the same source-level static `Vector<Field>`
direct public return family, pinning count mismatch at
`entryArguments:field_values`, scalar Field range failure at
`entryArguments:field_values.element2`, wrong-domain element failure at
`entryArguments:field_values.element2`, redacted payload rows, and
blocked-before-runner invocation, and
`uint-vector-return-count-mismatch`,
`uint-vector-return-negative`, `uint-vector-return-overflow`, and
`uint-vector-return-wrong-domain` for generated-owned replay validation
failures over the same source-level static `Vector<Uint<64>>` direct
public return family, pinning count mismatch at
`entryArguments:numbers`, negative and overflow element range failures
at `entryArguments:numbers.element2`, wrong-domain element failure at
`entryArguments:numbers.element2`, redacted payload rows including the
overflow decimal text `18446744073709551616`, and blocked-before-runner
invocation, and
`verified-vector-includes-success` for generated-owned replay coverage
of the already-lowered source-level static `Vector<Bytes<32>>`
membership return family with `allowed_keys` as typed `vectorElements`,
`account_key` as the exact `Bytes<32>` needle, and Boolean return, and
`verified-uint-vector-includes-success` for generated-owned replay
coverage of the already-lowered source-level static `Vector<Uint<64>>`
membership return family with `numbers = [7, 8, 9]`, `needle = 8`,
`boundaryKind: vector`, `compactType: Vector<Uint<64>>`, and Boolean
return, and
`verified-field-vector-includes-success` for generated-owned replay
coverage of the already-lowered source-level static `Vector<Field>`
membership return family with `field_values = [7, 8, 9]`, scalar Field
`needle = 8`, `boundaryKind: vector`, `compactType: Vector<Field>`,
and Boolean return, and
`verified-boolean-vector-includes-success` for generated-owned replay
coverage of the already-lowered source-level static `Vector<Boolean>`
membership return family with `flags = [true, false, true]`,
`needle = true`, `boundaryKind: vector`,
`compactType: Vector<Boolean>`, and Boolean return, and
`boolean-vector-includes-count-mismatch`,
`boolean-vector-includes-element-wrong-domain`, and
`boolean-vector-includes-needle-wrong-domain` for generated-owned
replay validation failures over that same source-level static
`Vector<Boolean>` membership family, pinning count mismatch at
`entryArguments:flags`, wrong-domain element failure at
`entryArguments:flags.element2`, wrong-domain scalar needle failure at
`entryArguments:needle`, redacted payload rows, and
blocked-before-runner invocation, and
`verified-vector-index-success` for generated-owned replay coverage of
the already-lowered source-level static `Vector<Bytes<32>>`
indexed-read return family with `allowed_keys` as typed
`vectorElements`, `input_idx=2`, and selected-key return
`202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f`,
`vector-index-count-mismatch`, `vector-index-short-element`,
`vector-index-element-wrong-domain`, `vector-index-index-negative`, and
`vector-index-index-wrong-domain` for generated-owned replay validation
failures over that same source-level static `Vector<Bytes<32>>`
indexed-read family, pinning count mismatch at
`entryArguments:allowed_keys`, byte-width and wrong-domain element
failures at `entryArguments:allowed_keys.element2`, index range failure
at `entryArguments:input_idx`, wrong-domain index failure at
`entryArguments:input_idx`, redacted vector/index payload rows, and
blocked-before-runner invocation; out-of-bounds positive indices remain
circuit-guard semantics rather than fake-runner replay-input validation,
and `verified-uint-vector-index-success` for generated-owned replay
coverage of the already-lowered source-level static `Vector<Uint<64>>`
indexed-read return family with `numbers = [7, 8, 9]`, `input_idx=2`,
`boundaryKind: vector`, `compactType: Vector<Uint<64>>`, and `Uint<64>`
return `8`, plus malformed count, element range/domain, index range, and
index domain replay-input failures over that same Uint-vector indexed-read
family, and `verified-field-vector-index-success` for
generated-owned replay coverage of the already-lowered source-level
static `Vector<Field>` indexed-read return family with
`field_values = [7, 8, 9]`, `input_idx=2`, `boundaryKind: vector`,
`compactType: Vector<Field>`, and Field return `8`, and
`verified-boolean-vector-index-success` for
generated-owned replay coverage of the already-lowered source-level
static `Vector<Boolean>` indexed-read return family with
`flags = [true, false, true]`, `input_idx=1`, `boundaryKind: vector`,
`compactType: Vector<Boolean>`, and Boolean return `true`.
Production
`cabol replay` now exact-recognizes generated raw proof-runner artifacts
for the full 119-scenario matrix when the generated raw artifact
carries `propertyReplay.scenario`; legacy raw artifacts without that
marker still use shape-only matching and can remain generic when
redaction leaves duplicate shapes.

| Order | Status at HEAD | Slice | Build exactly this | Acceptance evidence |
| --- | --- | --- | --- | --- |
| PBT-A | Ongoing guard, implemented | preserve corpus smoke | Keep the existing corpus property executable untouched except for harness plumbing needed to coexist with generated tests. | `dune exec test/property/test_compiler_properties.exe` passes before and after every property-framework slice. |
| PBT-B | Shipped | generated harness executable | Keep `test/property/test_generated_properties.ml` as the generated-property executable with deterministic seed/count/shrink-limit/target/backend/property/replay-output flags, generated-specific output, and the `midnight-proof-runner-replay-schema` property. The default count covers static readiness, untrusted pure replay, verified pure replay, verified fixed-byte constant replay, verified source-level fixed-byte `STRING ... DELIMITED BY SIZE` / `bytes-concat` replay, verified zero-input local constant fixed-byte `STRING ... DELIMITED BY SIZE` replay, verified source-level exact-byte `LENGTH OF` replay, verified source-level static vector `LENGTH OF` replay, verified source-level static vector includes replay, verified source-level static byte-vector and uint-vector indexed-read replays, verified source-level fixed-byte `SLICE-BYTES` replay, verified source-level fixed-byte indexed-read replay, verified source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING replay, verified source-level fixed-byte `INSPECT ... TALLYING` replay, verified guard-pinned public `Uint<64> + 1` replay from `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`, `Uint<64> - 1` replay from `PURE-GUARDED-UINT-DECREMENT-OFFICIAL`, and guarded delta replays `IDX + 2`, `2 + IDX`, and `IDX - 2` from `PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL`, `PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL`, and `PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL`, verified pure `EXIT-CIRCUIT` and bare `GOBACK` unit-completion replay, verified Boolean value constant replay, verified scalar Field constant replay, verified scalar disclosed-write replay, verified exact byte-vector disclosed-write replay, verified scalar Field disclosed-write replay, verified selected same-target scalar Field, Boolean, and exact `Bytes<32>` branch ledger-write replays, verified promoted map-insert replay from `MAP-LEDGER-WRITE`, verified exact `Bytes<32>` identity replay from generated `PURE-IDENTITY-OFFICIAL` source, verified exact `Bytes<5>` identity replay from generated `PURE-IDENTITY-BYTES5-OFFICIAL` source, generated exact `Bytes<32>` identity short-input replay-validation rejection, verified `Uint<64>` identity replay from generated `PURE-IDENTITY-UINT-OFFICIAL` source, generated `Uint<64>` identity negative and overflow replay-validation rejections, verified scalar Field identity replay from generated `FIELD-IDENTITY-OFFICIAL` source, verified scalar Boolean identity replay for true and false inputs from generated `BOOLEAN-IDENTITY-OFFICIAL` source, verified witness-backed hash-disclosure replay, generated witness-backed hash-disclosure short witness-return proof-setup rejection, verified scalar ledger replay, verified byte-vector ledger replay, verified qualified group-leaf ledger replay from generated `READ-ONLY-LEDGER-GROUP-LEAF` source, scalar ledger overflow rejection, byte-vector exact-width rejection, scalar Field identity over-modulus and wrong-domain replay-validation rejection, scalar Boolean identity wrong-domain replay-validation rejection, overwide public input, invalid replay JSON, non-object top-level replay JSON, a missing required `entryArguments` replay section, proof-output circuit mismatch, verifier-output circuit mismatch, proof-output non-object artifact rejection, verification-output non-object artifact rejection, verifier rejection, verifier success alias conflict, non-Boolean verifier success alias rejection, verified incomplete proof-circuit replay coverage, and verified complete bulletin-board bundle replay from generated `PRIVACY-BULLETIN-BOARD` source. The replay property now also asserts top-level replay shape status, redacted pure-hash and other public-input rows plus artifact-level scalar Field boundary metadata, redacted Boolean public-input rows, redacted exact byte-vector, fixed-byte concat, fixed-byte length, vector length, vector membership, vector indexed-read, fixed-byte slice, fixed-byte indexed-read, fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING, fixed-byte `INSPECT ... TALLYING`, guard-pinned `idx : Uint<64>` increment, decrement, add-delta, reversed add-delta, and subtract-delta, selected same-target Field/Boolean/exact byte branch selector/then/else input rows, and `Uint<64>` identity public-input rows including their replay-validation failures, redacted `ledgerSnapshots` rows for scalar, byte-vector, and group-leaf ledgers, proof-runner input-contract source/group metadata for the group-leaf ledger case, redacted `witnessReturns` proof-setup rows including generated exact-width failure, no-input rows for generated byte-vector/Boolean/scalar Field constants, local constant byte concat, and unit completion, structured ledger-write proof-output rows for the generated scalar, exact byte-vector, scalar Field, selected same-target scalar Field/Boolean/exact byte branch, witness-hash, and bulletin-board scenarios plus the structured map-ledger-write proof-output row for promoted map-insert, ABI-derived return proof-output rows for exact `Bytes<32>` and `Bytes<5>` identity copies, fixed-byte concat `Bytes<5>`, zero-input local constant concat `Bytes<5>`, vector length `Uint<64>`, vector membership `Boolean`, vector indexed-read `Bytes<32>`, uint-vector indexed-read `Uint<64>`, fixed-byte slice `Bytes<31>`, fixed-byte indexed-read `Bytes<1>`, fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING `Bytes<5>`, fixed-byte `INSPECT ... TALLYING` `Uint<64>`, guard-pinned increment, decrement, add-delta, reversed add-delta, and subtract-delta `Uint<64>`, identity/constant `Uint<64>`, Boolean, and scalar Field successes, stable proof-runner `machineDiagnostics` row phase/code/redaction/location identity for every scenario, exact manifest/proof-index machine-row projection, complete two-circuit replay coverage for the bundle, release-ineligible direct-comparison gate facts, selected-branch proof-output validation policy/target rows, and top-level selected external contract decision fields for stable ledger-v8 / ZKIR 2.1 proof-tool and proof-runner contracts. The pure-hash, zero-input constant/unit/local-concat, byte-vector, fixed-byte string concat, fixed-byte length, vector length, vector membership, vector indexed-read, fixed-byte slice, fixed-byte indexed-read, fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING, fixed-byte `INSPECT ... TALLYING`, guard-pinned increment/decrement/delta, branch same-target Field/Boolean/exact byte ledger write, unit-exit, unit-goback, `Uint<64>`, Field, Boolean identity, constant-return, witness-hash, bulletin-board, and group-leaf ledger replay JSON plus `scenario_contract` assertions derive the contract from generated models, keeping replay manifests aligned with generated source; the pure-hash, zero-input constant/unit/local-concat, vector length, vector membership, vector indexed-read, guarded increment/decrement/delta, branch selector/then/else Field/Boolean/exact byte, scalar Field, Boolean, and `Bytes<5>` identity replay payloads also derive from typed generated model scenarios, including pure-hash `passing_secret`, explicit `inputs = []`, local `PART-A`/`PART-B` initializers, vector length `allowed_keys` elements, vector-includes `allowed_keys` elements plus `account_key`, vector-index `allowed_keys` elements plus `input_idx=2`, uint-vector-index `numbers` elements plus `input_idx=2`, guarded `idx=2` and `idx=4`, branch `selector=1` / `then_field=42` / `else_field=77`, Field decimal-text values, the `0102030405` byte-vector identity payload, and wrong-domain adapter failures. Malformed proof/verifier/contract runner mutations reuse the pure-hash `verified-success` generated payload while their mutated runner behavior remains harness-owned. Normal replay input rows are now emitted from the lowered ABI/inputAdapterContract rows for the current matrix. The remaining harness-owned replay payloads are malformed top-level/section replay fixtures; bulletin post/clear bundle row values are model-owned section scenarios. Keep map-shaped replay validation as focused backend coverage plus generated-property structured-blocked coverage; official map lookup proof artifacts remain blocked until MZK-K supplies honest membership semantics. | `dune exec test/property/test_generated_properties.exe` and the explicit seed/filter command above pass independently from the corpus executable. |
| PBT-C | Shipped | typed model skeleton | Keep `test/property/generated_model.ml` as the source-free typed model layer for targets, backend modes, programs, divisions, sections, declarations, expressions, conditional statements, entry points, scenarios, and expected outcomes. Every generated node carries a stable model ID. | `dune exec test/property/test_generated_properties.exe -- --property generated-model-skeleton` constructs one Cardano scalar program, one Midnight pure-hash program with `successful-replay`, `verified-success`, and `overwide-public-input` replay scenarios, one Midnight scalar disclosed ledger-write program, one Midnight exact byte-vector disclosed ledger-write program, one Midnight scalar Field disclosed ledger-write program, one Midnight same-target scalar Field branch ledger-write program with `Stmt_if`, one Midnight same-target Boolean branch ledger-write program with `Stmt_if`, one Midnight same-target exact `Bytes<32>` branch ledger-write program with `Stmt_if`, one Midnight exact byte-vector `FUNCTION IDENTITY` assignment-return program, one Midnight exact `Bytes<5>` `FUNCTION IDENTITY` assignment-return program, one Midnight `Uint<64>` `FUNCTION IDENTITY` assignment-return program, one Midnight scalar Field `FUNCTION IDENTITY` assignment-return program, one Midnight scalar Boolean `FUNCTION IDENTITY` assignment-return program, one Midnight scalar read-only ledger program, one Midnight byte-vector read-only ledger program, one Midnight qualified group-leaf read-only ledger program, one Midnight fixed-byte constant return program, one Midnight source-level fixed-byte `STRING ... DELIMITED BY SIZE` concat program with public arguments, one Midnight zero-input local constant fixed-byte `STRING ... DELIMITED BY SIZE` concat program, one Midnight source-level exact-byte `LENGTH OF` program, one Midnight source-level static vector `LENGTH OF` program with typed `Scenario_vector_elements`, one Midnight source-level static vector membership program with typed `Scenario_vector_elements` plus `account_key`, one Midnight source-level static byte-vector indexed-read program with typed `Scenario_vector_elements` plus `input_idx=2`, one Midnight source-level static uint-vector indexed-read program with typed `Scenario_vector_elements` plus `input_idx=2`, one Midnight source-level fixed-byte `SLICE-BYTES` program, one Midnight source-level fixed-byte indexed-read program, three Midnight source-level fixed-byte `INSPECT ... REPLACING` mode programs, one Midnight source-level fixed-byte `INSPECT ... TALLYING` program, one Midnight source-level guard-pinned public `Uint<64> + 1` program, one Midnight source-level guard-pinned public `Uint<64> - 1` program, one Midnight Boolean value constant return program, one Midnight scalar Field constant return program, one Midnight pure `EXIT-CIRCUIT` unit-completion program, one Midnight pure bare `GOBACK` unit-completion program, one Midnight witness-backed hash-disclosure program, one Midnight two-entry privacy bulletin-board program, one invalid target case, one overwide-boundary scenario, the six `Generated_model.map_write_proof_output_case` fixtures for positive map write proof-output preflights, and the four `Generated_model.map_boundary_replay_case` fixtures for two-entry map-boundary preflights without rendering strings. |
| PBT-D | Shipped | canonical declaration intent | Keep `Generated_model.validate_program` and `validate_scenario` as the source-free invariant gate for `(source spelling, canonical PIC, canonical USAGE, semantic domain, privacy role, boundary phase, expected diagnostic)`. Encode the `OCTET-VECTOR` byte-domain and `ZK-FIELD-ELEMENT` scalar-domain decisions here, not in renderers. | `dune exec test/property/test_generated_properties.exe -- --property generated-model-invariants` rejects `PLUTUS-UPLC-V3` modeled as success, byte/scalar mixed declarations, width-based reinterpretation of 32-byte values as field scalars, field sugar reinterpreted as bytes, missing invalid-profile diagnostics, and overwide boundary values modeled as success. It also validates the model-owned map-write proof-output cases, their target/backend/source declaration/rendering metadata, operation/read-modify policy, key/value domains, boundary kinds, payload shapes, redaction requirement, and promoted-vs-blocked proof-output policy; and it validates the model-owned map-boundary replay cases, their `MAP-OF` declarations, expected key/value boundary kinds, public ledger-snapshot role, and canonical two-entry `value.mapEntries` scenario shape. |
| PBT-E | Shipped for first positive slice plus scalar/exact byte/scalar Field disclosed-write, same-target scalar Field/Boolean/exact byte branch disclosed-write, exact byte-vector, exact `Bytes<5>`, `Uint<64>`, Field, and Boolean identity assignment-return, scalar/byte-vector/group-leaf ledger-read, fixed-byte/Boolean/scalar Field constant, pure `EXIT-CIRCUIT` / bare `GOBACK` unit completion, source-level fixed-byte `STRING ... DELIMITED BY SIZE` concat for both public arguments and zero-input local constants, source-level exact-byte `LENGTH OF`, source-level static vector `LENGTH OF`, source-level static vector membership, source-level static byte-vector and uint-vector indexed-read, source-level fixed-byte `SLICE-BYTES`, source-level fixed-byte indexed-read, source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING, source-level fixed-byte `INSPECT ... TALLYING`, guard-pinned public `Uint<64> + 1`, `Uint<64> - 1`, `IDX + 2`, `2 + IDX`, and `IDX - 2`, witness-backed hash-disclosure, and two-entry bulletin-board broadening | positive renderers | Keep `test/property/generated_renderer.ml` as the first positive renderer layer. It renders complete `CARDANO-UPLC-V3` and `MIDNIGHT-ZKIR-V1` CABOL for the Cardano scalar, Midnight pure-hash, Midnight scalar disclosed ledger write, Midnight exact byte-vector disclosed ledger write, Midnight scalar Field disclosed ledger write, Midnight same-target scalar Field/Boolean/exact byte branch ledger write, Midnight exact byte-vector `FUNCTION IDENTITY` assignment-return, Midnight exact `Bytes<5>` `FUNCTION IDENTITY` assignment-return, Midnight `Uint<64>` `FUNCTION IDENTITY` assignment-return, Midnight scalar Field `FUNCTION IDENTITY` assignment-return, Midnight scalar Boolean `FUNCTION IDENTITY` assignment-return, Midnight scalar read-only ledger, Midnight byte-vector read-only ledger, Midnight qualified group-leaf ledger, Midnight fixed-byte constant return, Midnight source-level fixed-byte `STRING ... DELIMITED BY SIZE` concat return with public arguments, Midnight zero-input local constant fixed-byte `STRING ... DELIMITED BY SIZE` concat return, Midnight source-level exact-byte `LENGTH OF` return, Midnight source-level static vector `LENGTH OF` return, Midnight source-level static vector membership Boolean return, Midnight source-level static byte-vector and uint-vector indexed-read returns, Midnight source-level fixed-byte `SLICE-BYTES` return, Midnight source-level fixed-byte indexed-read return, Midnight source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING returns, Midnight source-level fixed-byte `INSPECT ... TALLYING` return, Midnight guard-pinned public `Uint<64> + 1`, `Uint<64> - 1`, `IDX + 2`, `2 + IDX`, and `IDX - 2` returns, Midnight Boolean value constant return, Midnight scalar Field constant return, Midnight pure `EXIT-CIRCUIT` and bare `GOBACK` unit completion, Midnight witness-backed hash-disclosure, and Midnight privacy bulletin-board models, validates models before rendering, and uses only v1 Midnight forms: intrinsic `FUNCTION PERSISTENT-HASH`, intrinsic `FUNCTION IDENTITY`, byte-vector declarations including `OCCURS N TIMES` vectors, canonical or sugar-spelled `PIC 9(78) USAGE IS COMPUTATIONAL-X` / `ZK-FIELD-ELEMENT` scalar Field declarations, canonical `PIC BOOLEAN` Boolean declarations, grouped `LEDGER-STORAGE` with qualified `GOBACK RETURNING ... OF ...`, initialized `WORKING-STORAGE`, source-level `STRING ... DELIMITED BY SIZE ... INTO` over exact `OCTET-VECTOR` public or local initialized inputs, source-level `COMPUTE ... = LENGTH OF ...`, source-level `IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY` vector membership conditions, source-level `MOVE FUNCTION SLICE-BYTES(...) TO ...`, source-level `MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY`, source-level `MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER`, source-level `MOVE SOURCE-BYTES(INPUT-IDX) TO SELECTED-BYTE`, source-level `INSPECT TEXT-DATA REPLACING ALL/FIRST/LEADING SEARCH-BYTE BY REPLACEMENT-BYTE`, source-level `INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE`, guard-pinned `IF IDX < 1 OR IDX > 3 REJECT-TRANSACTION CODE "IDX-RANGE"` before `COMPUTE NEXT-IDX = IDX + 1` or `COMPUTE PREV-IDX = IDX - 1`, selected branch `IF SELECTOR EQUAL 1` with same-target `MOVE ... WITH DISCLOSURE` arms, including `THEN-FIELD`/`CURRENT-FIELD`, `THEN-FLAG`/`CURRENT-FLAG`, and `THEN-KEY`/`CURRENT-KEY` variants, explicit `EXIT-CIRCUIT`, bare `GOBACK`, `WITNESS-STORAGE`, explicit `CALL "GET-LOCAL-WITNESS" RETURNING target`, authored guard `REJECT-TRANSACTION CODE ...`, source-to-target disclosure, `LEDGER-STORAGE`, and `GOBACK RETURNING` for read-only ledger or local constant returns. | `dune exec test/property/test_generated_properties.exe -- --property generated-model-positive-renderers` renders all current positive models, parses them through the real parser, checks parsed targets and parsed/lowered intent, and rejects invalid-target/invariant-broken models before source output. |
| PBT-F | Shipped through seeded invalid families, shrinker locks, and replay files | invalid-profile renderers | Keep `Generated_renderer.render_invalid_profile_program` separate from the positive renderer and continue rendering negative sources/scenarios/artifacts only when the model carries a matching expected diagnostic. Current coverage: missing/unknown target, `PLUTUS-UPLC-V3`, old hash `CALL`, implicit-output witness `USING`, reversed disclosure, byte/scalar mix, overwide public input, overwide ledger snapshot, overwide witness return, duplicate frontend `ENTRY-POINT` declaration validation, duplicate frontend `ENTRY-POINT ... USING` argument validation, duplicate boundary inputs, duplicate map keys, generated map-boundary wrong-domain/short-byte/bad-range key/value component failures, eight map ABI proof-contract field/shape fixtures, four map proof-spoof fixtures, parser diagnostic codes for target/disclosure fixtures, 20 malformed direct-emitter artifact-shape fixtures, fourteen map lookup fail-closed fixtures for membership miss, omitted selected-key row, missing selected-key boundary, missing map boundary, missing snapshot, duplicate normalized keys, missing map value, missing selected-value boundary, selected-value boundary mismatch, selected-value wrong-domain map snapshot payload, selected-entry material mismatch, malformed membership proof contract, and malformed selected-value-membership-binding contract, eight generated map proof-output fixtures for missing `mapLedgerWrites`, missing map write row, missing/duplicate `writeEventId`, missing key, missing value, numeric value payload, and duplicate-normalized `mapLedgerWrites` key, one unsupported direct function-call fixture that proves blocked `wire.expr.function-call` metadata stays structured, seeded invalid-profile shrinker locks, and minimized invalid replay files. `generated-model-invalid-families` selects the target/old-syntax/type/overwide/duplicate-entry-point/duplicate-entry-argument/duplicate-boundary/duplicate-map/map-ABI-contract/map-proof-spoof/map-lookup-fail-closed/map-proof-output/direct-emitter families by seed/count and validates target, backend, model IDs, expected phase/code, source construct, and redaction policy before source, scenario, ABI mutation, or artifact checks. `generated-model-invalid-shrinkers` minimizes those cases, records shrink paths, checks `Generated_model.validate_invalid_profile_shrink_result`, and rejects deliberately repaired bad candidates, including map ABI mutations that change either the contract field or missing-vs-malformed shape. `generated-model-invalid-replays` writes and reloads replay JSON for parser, frontend validation, target/lowerer/type, input-adapter, proof-setup, proof-output, map ABI proof-contract, map proof-spoof, map lookup fail-closed, generated map-proof-output schema/event/key/value failures, generated map-boundary component, and malformed-artifact failures; invalid scenario replay records typed ABI-boundary descriptors, verifies the selected entry, ledger, or witness callback row against `inputAdapterContract`, and checks current payload domains, exact/max widths, witness redaction, unsigned ranges, map boundaries, duplicate names, duplicate keys, missing selected map values, selected-key boundary presence, selected-value boundary consistency, selected-entry material mismatch, malformed membership proof contracts, malformed selected-value-membership-binding contracts, proof-semantic spoof status, and map component failure shapes against those ABI rows before adapter/proof-setup validation. Remaining coverage: narrow duplicate declaration/ABI-name variants beyond entry declarations/arguments and not represented by boundary-input diagnostics. | `dune exec test/property/test_generated_properties.exe -- --property generated-model-invalid-renderers`, `dune exec test/property/test_generated_properties.exe -- --property generated-model-invalid-families --count 26`, `dune exec test/property/test_generated_properties.exe -- --property generated-model-invalid-shrinkers --count 26`, and `dune exec test/property/test_generated_properties.exe -- --property generated-model-invalid-replays --count 56` pass; every current invalid fixture is rejected by the positive renderer where source rendering applies, then fails at the expected parser/validation/lowerer/adapter/proof-setup/proof-output/artifact-lifecycle phase/code, structured unsupported direct-emitter function calls keep function name, expression IDs, wire IDs, output type, and stable blocker metadata, every minimized invalid case preserves its failure class, and replay files reproduce failures without the generator. |
| PBT-G | Initial positive parser/lowerer guard shipped and broadened fourteen times; current generated invalid machine diagnostic roundtrip covers source and current non-source replay locations; current proof-runner replay-schema scenarios assert machine diagnostic rows; current direct-comparison machine-schema property asserts missing-reference, byte-mismatch, and copied-match rows plus manifest projection across scalar, exact byte-vector, and scalar Field disclosed-write fixtures | parser and intent roundtrip | Keep the current positive AST/lowered-intent comparison for target, storage domain, canonical type metadata, intrinsic function expression nodes, disclosure direction, scalar, exact byte-vector, scalar Field disclosed ledger-write assignment nodes, selected same-target scalar Field, Boolean, and exact byte-vector branch `IF` nodes with disclosed THEN/ELSE arms, exact byte-vector, exact `Bytes<5>`, `Uint<64>`, scalar Field, and Boolean identity assignment-return nodes, scalar/byte-vector read-only ledger return nodes, local fixed-byte/Boolean/scalar Field constant return nodes, source-level fixed-byte `STRING ... DELIMITED BY SIZE` concat nodes for both public arguments and local initialized constants, source-level exact-byte `LENGTH OF` nodes, source-level static vector `LENGTH OF` nodes, source-level static byte-vector and uint-vector indexed-read nodes, source-level fixed-byte `SLICE-BYTES` nodes, source-level fixed-byte indexed-read nodes, source-level fixed-byte `INSPECT ... REPLACING` nodes, source-level fixed-byte `INSPECT ... TALLYING` nodes, guard-pinned public `Uint<64> + 1` / `Uint<64> - 1` / `IDX + 2` / `2 + IDX` / `IDX - 2` guard/compute/return nodes, witness host-call nodes, private witness scratch flow, two-entry bulletin guard/reject/disclosure shape, entry boundaries, and property-facing names. Keep invalid replay `machineDiagnostics` stable for parser, Midnight lowerer, adapter, proof-setup, proof-output, map proof ABI, and direct-emitter artifact failures. Keep proof-runner replay-schema `machineDiagnostics` stable for static readiness, untrusted success, input-adapter failures, proof-output failures, verification failures, verifier rejection, observed contract rejection, and replay-coverage failures, including exact manifest/proof-index projection. Keep `midnight-direct-comparison-machine-schema` stable for comparison `phase`, `layer`, code, redaction, location, comparison state/result, manifest `directZkirComparisonStatus.machineDiagnostics` projection, circuit compact names, and release-ineligible provenance on controlled or unaudited byte matches. Extend it to broader positive families, richer source spans, fuller host-call rows, privacy roles, and broader comparison families using the replay-file schema as context. | Current renderer mistakes in the positive Cardano scalar, Midnight pure-hash, Midnight scalar disclosed ledger write, Midnight exact byte-vector disclosed ledger write, Midnight scalar Field disclosed ledger write, Midnight selected same-target scalar Field/Boolean/exact byte branch ledger write, Midnight exact byte-vector/exact `Bytes<5>`/`Uint<64>`/scalar Field/Boolean `FUNCTION IDENTITY` assignment-return, Midnight scalar read-only ledger, Midnight byte-vector read-only ledger, Midnight fixed-byte constant return, Midnight source-level fixed-byte `STRING ... DELIMITED BY SIZE` public concat return, Midnight zero-input local constant `STRING ... DELIMITED BY SIZE` concat return, Midnight source-level exact-byte `LENGTH OF` return, Midnight source-level static vector `LENGTH OF` return, Midnight source-level static byte-vector and uint-vector indexed-read returns, Midnight source-level fixed-byte `SLICE-BYTES` return, Midnight source-level fixed-byte indexed-read return, Midnight source-level fixed-byte `INSPECT ... REPLACING` return, Midnight source-level fixed-byte `INSPECT ... TALLYING` return, Midnight guard-pinned public `Uint<64> + 1`, `Uint<64> - 1`, `IDX + 2`, `2 + IDX`, and `IDX - 2` returns, Midnight Boolean value constant return, Midnight scalar Field constant return, Midnight witness-backed hash-disclosure, and Midnight privacy bulletin-board slices fail before backend compilation. Current invalid replay files compare stable machine phase/layer/code/location rows and assert `humanMessageAsserted: false`; current proof-runner replay-schema rows compare stable phase/code/redaction/location metadata and exact manifest/proof-index projection; current direct-comparison property rows compare missing managed proof reference, managed byte mismatch, and copied byte-match release-ineligible provenance for scalar, exact byte-vector, and scalar Field disclosed writes. Done when broader positive families roundtrip by model ID/source span and invalid-profile failures across parser, lowerer, adapter, proof-setup, proof-output, artifact, proof-runner, and comparison phases compare stable diagnostic machine rows instead of human message strings. |
| PBT-G addendum | Shipped | pure unit roundtrip | Keep the generated pure `EXIT-CIRCUIT` and bare `GOBACK` unit-completion models in the positive roundtrip guard. | Parser/lowerer assertions cover parsed `EXIT-CIRCUIT`, parsed bare `GOBACK`, lowered `[]` return type, `wire.return-unit`, zero scalarized inputs, and zero IrSource instructions. |
| PBT-B/C/E/G/H/J addendum | Shipped | non-32 byte-vector identity ownership | Keep `PURE-IDENTITY-BYTES5-OFFICIAL` as the first generated byte-vector identity replay that is not `Bytes<32>`. The model renders `SOURCE-VALUE` and `OUTPUT-VALUE` as `OCTET-VECTOR LENGTH 5`, preserves `FUNCTION IDENTITY(SOURCE-VALUE)`, and owns the `0102030405` public replay payload. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 38 --count 1`, focused `midnight-proof-runner-replay-determinism --seed 38 --count 1`, and the full retained proof-runner replay-file pass continue to cover it. |
| PBT-B/E/G/H/J addendum | Shipped | promoted map-insert replay ownership | Keep `verified-map-insert-success` as the first positive generated proof-runner replay scenario for a promoted disclosed `MAP-OF` assignment insert. The scenario compiles the existing `MAP-LEDGER-WRITE` fixture, derives the `account_key` replay argument from `inputAdapterContract`, emits a `mapLedgerWrites` proof output from `proofPlan.localProofOutputs`, validates redacted map proof-output rows against `proofRunnerOutputContract`, and exact-recognizes both wrapper and raw production replay artifacts. | `midnight-proof-runner-replay-schema --seed 64 --count 1`, `midnight-proof-runner-replay-determinism --seed 64 --count 1`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | guarded Uint64 delta replay ownership | Keep `verified-uint64-guarded-add-delta-success`, `verified-uint64-guarded-reversed-add-delta-success`, and `verified-uint64-guarded-subtract-delta-success` as generated official-direct replay coverage for the already-lowered guard-pinned public `Uint<64>` delta forms. The models render `IDX + 2`, `2 + IDX`, and `IDX - 2` under `IF IDX IS LESS THAN 2 OR IDX IS GREATER THAN 4`, derive the public `idx : Uint<64>` replay row from `inputAdapterContract`, derive return proof-output rows from `proofPlan.localProofOutputs`, and exact-recognize wrapper/raw production replay artifacts for `PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL`, `PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL`, and `PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL`. This is still the narrow finite-range delta slice, not generic runtime arithmetic. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 61 --count 3`, `midnight-proof-runner-replay-determinism --seed 61 --count 3`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | Boolean binary branch-return replay ownership | Keep `verified-boolean-binary-success` as generated official-direct replay coverage for the already-lowered `PURE-BOOLEAN-BINARY-OFFICIAL.choose_logic` source shape. The model renders six public `PIC 9` arguments, the nested `AND`/`OR` comparison condition, and `GOBACK RETURNING` branch arms, derives all six redacted public replay rows from `inputAdapterContract`, derives return proof-output from `proofPlan.localProofOutputs`, and exact-recognizes wrapper/raw production replay artifacts. This is closed Boolean expression replay ownership, not generic branch/scenario generation. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 67 --count 1`, `midnight-proof-runner-replay-determinism --seed 67 --count 1`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | Field equality branch-return replay ownership | Keep `verified-field-equality-success` as generated official-direct replay coverage for the already-lowered `PURE-FIELD-EQUALITY-OFFICIAL.run` source shape. The model renders two public scalar Field arguments, `IF LEFT-FIELD EQUAL RIGHT-FIELD`, and `GOBACK RETURNING` branch arms, derives both redacted Field replay rows from `inputAdapterContract`, asserts scalar Field replay metadata, derives the Field return proof-output from `proofPlan.localProofOutputs`, and exact-recognizes wrapper/raw production replay artifacts. This is positive equality-path replay ownership, not generic branch generation or asymmetric branch-direction coverage. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 68 --count 1`, `midnight-proof-runner-replay-determinism --seed 68 --count 1`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static vector length replay ownership | Keep `verified-vector-length-success` as generated official-direct replay coverage for the already-lowered `PURE-VECTOR-LENGTH-OFFICIAL.run` source shape. The model renders `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`, computes `LENGTH OF ALLOWED-KEYS`, derives the redacted `vectorElements` public input row from `inputAdapterContract`, checks `occursCount` and `Vector<Bytes<32>>` element metadata, derives the `Uint<64>` return value `3` from `proofPlan.localProofOutputs`, and exact-recognizes wrapper/raw production replay artifacts. This is static vector-length replay ownership, not broad dynamic vector semantics. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 69 --count 1`, `midnight-proof-runner-replay-determinism --seed 69 --count 1`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static vector return replay ownership | Keep `verified-vector-return-success` as generated official-direct replay coverage for the already-lowered `PURE-VECTOR-RETURN-OFFICIAL.run` source shape. The model renders `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES` and `GOBACK RETURNING ALLOWED-KEYS`; derives the redacted `allowed_keys : Vector<Bytes<32>>` replay input row from `inputAdapterContract`; checks `occursCount`, `vectorElementType: Bytes<32>`, and `payloadShape: vectorElements`; derives the returned `vectorElements` proof output from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts. This is static public byte-vector return replay ownership, not broad dynamic vector generation or non-byte vector replay widening. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 74 --count 1`, `midnight-proof-runner-replay-schema --count 75`, `midnight-proof-runner-replay-file` over a retained 75-scenario directory, and production `cabol replay --replay-input <dir> --replay-json` pass. Production replay exact-recognizes 150 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | malformed byte-vector return replay ownership | Keep `vector-return-count-mismatch`, `vector-return-short-element`, and `vector-return-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-VECTOR-RETURN-OFFICIAL.run` source shape. The model reuses `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES` and `GOBACK RETURNING ALLOWED-KEYS`; derives the redacted `allowed_keys : Vector<Bytes<32>>` replay row from `inputAdapterContract`; rejects a two-element vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:allowed_keys`; rejects a one-byte second element as `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:allowed_keys.element2`; rejects an integer-shaped second element as `official-proof-runner-replay-missing-bytes-hex:input-adapter:entryArguments:allowed_keys.element2`; and exact-recognizes wrapper/raw production replay artifacts for all three failures. This is malformed entry-argument validation for one static byte-vector return lane, not broad malformed vector generation across every vector use. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 93 --count 3`, focused replay-file and production `cabol replay` checks, and focused `midnight-proof-runner-replay-determinism --seed 93 --count 3` pass. Later malformed membership/indexed-read replay slices, including the malformed Uint-vector indexed-read slice, raise the active matrix to 119 scenarios / 238 exact wrapper/raw proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | static uint vector return replay ownership | Keep `verified-uint-vector-return-success` as generated official-direct replay coverage for the already-lowered `PURE-UINT-VECTOR-RETURN-GENERATED.run` source shape. The model renders `NUMBERS PIC 9 OCCURS 3 TIMES` and `GOBACK RETURNING NUMBERS`; derives the redacted `numbers : Vector<Uint<64>>` replay input row from `inputAdapterContract`; checks `occursCount`, `vectorElementType: Uint<64>`, `vectorElementKind: uint`, and `payloadShape: vectorElements`; derives the returned integer `vectorElements` proof output from `proofPlan.localProofOutputs`; extends generated ABI value validation beyond byte-vector elements; and exact-recognizes wrapper/raw production replay artifacts. This is static public numeric-vector return replay ownership, not broad dynamic vector generation, non-`Uint<64>` numeric vectors, or arithmetic over vector elements. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 75 --count 1`, `midnight-proof-runner-replay-schema --count 76`, `midnight-proof-runner-replay-file` over a retained 76-scenario directory, and production `cabol replay --replay-input <dir> --replay-json` pass. Production replay exact-recognizes 152 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static Boolean vector return replay ownership | Keep `verified-boolean-vector-return-success` as generated official-direct replay coverage for the already-lowered source-level `PIC BOOLEAN OCCURS` `Vector<Boolean>` direct public return shape. The model renders `FLAGS PIC BOOLEAN OCCURS 3 TIMES` and `GOBACK RETURNING FLAGS`; derives the redacted `flags : Vector<Boolean>` replay input row from `inputAdapterContract`; checks `occursCount: 3`, `vectorElementType: Boolean`, `vectorElementKind: boolean`, and `payloadShape: vectorElements`; derives the returned Boolean `vectorElements` proof output from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts for `PURE-BOOLEAN-VECTOR-RETURN-GENERATED`. This is generated replay ownership for the existing static Boolean vector return lane, not broad dynamic vector generation or new lowering semantics. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 83 --count 1`, focused replay-file and production `cabol replay` checks, the then-current full `midnight-proof-runner-replay-schema --seed 0 --count 84`, and then-current full replay-file / production replay checks passed. Later malformed Field, Uint, Boolean, byte-vector, membership, and indexed-read replay slices, including malformed Uint-vector indexed-read, raise the active matrix to 119 scenarios / 238 exact proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | malformed Field vector return replay ownership | Keep `field-vector-return-count-mismatch`, `field-vector-return-over-modulus`, and `field-vector-return-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-FIELD-VECTOR-RETURN-GENERATED.run` source shape. The model reuses `FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS 3 TIMES` and `GOBACK RETURNING FIELD-VALUES`; derives the redacted `field_values : Vector<Field>` replay row from `inputAdapterContract`; rejects a two-element vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:field_values`; rejects an over-modulus second Field element as `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:field_values.element2`; rejects a bytes-shaped second element as `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:field_values.element2`; and exact-recognizes wrapper/raw production replay artifacts for all three failures. This is malformed entry-argument validation for one static Field vector return lane, not broad malformed vector generation across every element domain. | `generated-model-skeleton`, `generated-model-invariants`, focused `midnight-proof-runner-replay-schema --seed 84/85/86 --count 1`, focused replay-file and production `cabol replay` checks, and the full `midnight-proof-runner-replay-schema --seed 0 --count 87` plus replay-file / production replay checks pass. The later malformed Uint vector replay slice raises production exact recognition to 182 wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | malformed uint vector return replay ownership | Keep `uint-vector-return-count-mismatch`, `uint-vector-return-negative`, `uint-vector-return-overflow`, and `uint-vector-return-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-UINT-VECTOR-RETURN-GENERATED.run` source shape. The model reuses `NUMBERS PIC 9 OCCURS 3 TIMES` and `GOBACK RETURNING NUMBERS`; derives the redacted `numbers : Vector<Uint<64>>` replay row from `inputAdapterContract`; rejects a two-element vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:numbers`; rejects negative and overflowing second elements as `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:numbers.element2`; rejects a bytes-shaped second element as `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:numbers.element2`; and exact-recognizes wrapper/raw production replay artifacts for all four failures. This is malformed entry-argument validation for one static Uint vector return lane, not broad malformed vector generation across every element domain. | `generated-model-skeleton`, `generated-model-invariants`, focused `midnight-proof-runner-replay-schema --seed 87 --count 4`, focused replay-file and production `cabol replay` checks, and the full `midnight-proof-runner-replay-schema --seed 0 --count 91` plus replay-file / production replay checks pass. The later malformed Boolean vector replay slice raises production exact recognition to 186 wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | malformed Boolean vector return replay ownership | Keep `boolean-vector-return-count-mismatch` and `boolean-vector-return-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-BOOLEAN-VECTOR-RETURN-GENERATED.run` source shape. The model reuses `FLAGS PIC BOOLEAN OCCURS 3 TIMES` and `GOBACK RETURNING FLAGS`; derives the redacted `flags : Vector<Boolean>` replay row from `inputAdapterContract`; rejects a two-element vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:flags`; rejects a bytes-shaped second element as `official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flags.element2`; and exact-recognizes wrapper/raw production replay artifacts for both failures. This is malformed entry-argument validation for one static Boolean vector return lane, not broad malformed vector generation across every element domain. | `generated-model-skeleton`, `generated-model-invariants`, focused `midnight-proof-runner-replay-schema --seed 91 --count 2`, focused replay-file and production `cabol replay` checks, and the full `midnight-proof-runner-replay-schema --seed 0 --count 93` plus replay-file / production replay checks pass. The later malformed byte-vector return replay slice raises production exact recognition to 192 wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | read-only ledger vector replay ownership | Keep `verified-ledger-vector-success` and `ledger-vector-count-mismatch` as generated official-direct replay coverage for the rendered `READ-ONLY-LEDGER-VECTOR-GENERATED.read_keys` source shape. The model renders `LEDGER-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES` in `LEDGER-STORAGE` and `GOBACK RETURNING LEDGER-KEYS`; derives the redacted `ledger_keys : Vector<Bytes<32>>` ledger snapshot row from `inputAdapterContract`; checks `payloadShape: vectorElements`, `occursCount: 3`, `vectorElementType: Bytes<32>`, `vectorElementKind: bytes`, and ledger-snapshot redaction; derives the returned byte-vector `vectorElements` proof output from `proofPlan.localProofOutputs`; rejects a two-element replay snapshot as `official-proof-runner-replay-vector-count-mismatch:input-adapter:ledgerSnapshots:ledger_keys`; and exact-recognizes wrapper/raw production replay artifacts for both success and count-mismatch cases. Scenario indices 76 and 77 appear as files/iterations 058 and 059 under the default seed because the harness rotates by `(seed + iteration) mod scenario_count`; docs should name scenario IDs rather than assuming file number equals scenario index. This is static read-only ledger vector return replay ownership, not dynamic ledger-vector generation or map lookup promotion. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 76 --count 1`, focused `midnight-proof-runner-replay-schema --seed 77 --count 1`, focused determinism for seeds 76/77, full `midnight-proof-runner-replay-schema --count 78`, full `midnight-proof-runner-replay-determinism --count 78`, `midnight-proof-runner-replay-file` over a retained 78-scenario directory, and production `cabol replay --replay-input <dir> --replay-json` pass. Production replay exact-recognizes 156 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static vector membership replay ownership | Keep `verified-vector-includes-success` as generated official-direct replay coverage for the already-lowered `PURE-VECTOR-INCLUDES-OFFICIAL.run` source shape. The model renders `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`, public `ACCOUNT-KEY PIC X(32) USAGE IS OCTET-VECTOR`, `IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY`, and Boolean `GOBACK RETURNING` arms; derives `allowed_keys` as `Vector<Bytes<32>>` / `vectorElements` plus `account_key` as the exact `Bytes<32>` needle from the typed generated scenario; checks vector and needle boundary metadata; derives the Boolean return from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts. This is static vector membership replay ownership, not broad dynamic vector generation. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 70 --count 1`, `midnight-proof-runner-replay-determinism --seed 70 --count 1`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static uint vector membership replay ownership | Keep `verified-uint-vector-includes-success` as generated official-direct replay coverage for the already-lowered `Vector<Uint<64>>.includes(Uint<64>)` source shape. The model renders `NUMBERS PIC 9 OCCURS 3 TIMES`, public `NEEDLE PIC 9`, `IF NUMBERS CONTAINS NEEDLE`, and Boolean `GOBACK RETURNING` arms; derives `numbers` as `Vector<Uint<64>>` / `vectorElements` with `[7, 8, 9]` plus `needle = 8` from the typed generated scenario; checks vector and needle boundary metadata; derives the Boolean return from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts for `PURE-UINT-VECTOR-INCLUDES-GENERATED`. This is static numeric vector membership replay ownership, not broad dynamic vector generation. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 72 --count 1`, `midnight-proof-runner-replay-schema --count 74`, `midnight-proof-runner-replay-file` over a retained 74-scenario directory, and production `cabol replay --replay-input <dir> --replay-json` pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static Boolean vector membership replay ownership | Keep `verified-boolean-vector-includes-success` as generated official-direct replay coverage for the already-lowered source-level `PIC BOOLEAN OCCURS` `Vector<Boolean>.includes(Boolean)` shape. The model renders `FLAGS PIC BOOLEAN OCCURS 3 TIMES`, public `NEEDLE PIC BOOLEAN`, `IF FLAGS CONTAINS NEEDLE`, and Boolean `GOBACK RETURNING` arms; derives `flags` as `Vector<Boolean>` / `vectorElements` with `[true, false, true]` plus `needle = true` from the typed generated scenario; checks `occursCount: 3`, `vectorElementType: Boolean`, `vectorElementKind: boolean`, and the scalar Boolean needle row; derives the Boolean return from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts for `PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED`. This is generated replay ownership for the existing static Boolean vector lane, not broad dynamic vector generation or new lowering semantics. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 78 --count 1`, full `midnight-proof-runner-replay-schema --seed 0 --count 79`, and `midnight-proof-runner-replay-file` over the retained boolean replay artifact pass. Production replay exact-recognizes the new wrapper/raw proof-runner artifacts. |
| PBT-B/E/G/H/J addendum | Shipped | malformed Boolean vector membership replay ownership | Keep `boolean-vector-includes-count-mismatch`, `boolean-vector-includes-element-wrong-domain`, and `boolean-vector-includes-needle-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED.run` source shape. The model reuses `FLAGS PIC BOOLEAN OCCURS 3 TIMES`, public `NEEDLE PIC BOOLEAN`, and `IF FLAGS CONTAINS NEEDLE`; derives the redacted `flags : Vector<Boolean>` and `needle : Boolean` replay rows from `inputAdapterContract`; rejects a two-element `flags` vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:flags`; rejects a bytes-shaped second element as `official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flags.element2`; rejects an integer-shaped scalar needle as `official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:needle`; and exact-recognizes wrapper/raw production replay artifacts for all three failures. The needle failure deliberately preserves the declared ABI row as `Boolean` while recording the malformed payload shape as `integer`. This is malformed entry-argument validation for one static Boolean membership lane, not broad malformed vector generation across every vector use. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 96 --count 3`, focused replay-file and production `cabol replay` checks, and focused `midnight-proof-runner-replay-determinism --seed 96 --count 3` pass. Later malformed Boolean indexed-read, byte-vector indexed-read, byte-vector membership, and Uint-vector indexed-read replay slices raise the full matrix to 119 scenarios / 238 exact wrapper/raw proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | static vector indexed-read replay ownership | Keep `verified-vector-index-success` as generated official-direct replay coverage for the already-lowered `PURE-VECTOR-INDEX-OFFICIAL.run` source shape. The model renders `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`, public `INPUT-IDX PIC 9`, `MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY`, and `GOBACK RETURNING SELECTED-KEY`; derives `allowed_keys` as `Vector<Bytes<32>>` / `vectorElements` plus `input_idx=2` from the typed generated scenario; checks vector boundary metadata; derives the selected second `Bytes<32>` return from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts. This indexed-read row itself is not broad dynamic vector generation or membership semantics. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 71 --count 1`, `midnight-proof-runner-replay-determinism --seed 71 --count 1`, `midnight-proof-runner-replay-schema --count 74`, and `midnight-proof-runner-replay-file` over a retained 74-scenario directory pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. |
| PBT-B/E/G/H/J addendum | Shipped | static uint vector indexed-read replay ownership | Keep `verified-uint-vector-index-success` as generated official-direct replay coverage for the already-lowered `Vector<Uint<64>>[Uint<64>]` source shape. The model renders `NUMBERS PIC 9 OCCURS 3 TIMES`, public `INPUT-IDX PIC 9`, `SELECTED-NUMBER PIC 9`, `MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER`, and `GOBACK RETURNING SELECTED-NUMBER`; derives `numbers` as `Vector<Uint<64>>` / `vectorElements` with `[7, 8, 9]` plus `input_idx=2` from the typed generated scenario; checks vector and index boundary metadata; derives the selected `Uint<64>` return `8` from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts for `PURE-UINT-VECTOR-INDEX-GENERATED`. This indexed-read row itself is not broad dynamic vector generation or dynamic indexing semantics. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 73 --count 1`, `midnight-proof-runner-replay-schema --count 74`, `midnight-proof-runner-replay-file` over a retained 74-scenario directory, and production `cabol replay --replay-input <dir> --replay-json` pass. Production replay exact-recognizes 148 supported wrapper/raw proof-runner files with zero generic entries. The later malformed Uint-vector indexed-read replay slice raises the active matrix to 119 scenarios / 238 exact proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | malformed Uint-vector indexed-read replay ownership | Keep `uint-vector-index-count-mismatch`, `uint-vector-index-negative`, `uint-vector-index-overflow`, `uint-vector-index-wrong-domain`, `uint-vector-index-index-negative`, and `uint-vector-index-index-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-UINT-VECTOR-INDEX-GENERATED.run` source shape. The model reuses `NUMBERS PIC 9 OCCURS 3 TIMES`, public `INPUT-IDX PIC 9`, and `MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER`; derives the redacted `numbers : Vector<Uint<64>>` and `input_idx : Uint<64>` replay rows from `inputAdapterContract`; rejects a two-element `numbers` vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:numbers`; rejects negative and overflowing second elements as `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:numbers.element2`; rejects a bytes-shaped second element as `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:numbers.element2`; rejects negative `input_idx` as `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:input_idx`; rejects a Boolean-shaped `input_idx` as `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:input_idx`; and exact-recognizes wrapper/raw production replay artifacts for all six failures. This is malformed entry-argument validation for one static Uint indexed-read lane; out-of-bounds positive indices remain circuit-guard semantics rather than fake-runner replay-input validation. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 113 --count 6`, focused replay-file and production `cabol replay` checks, focused `midnight-proof-runner-replay-determinism --seed 113 --count 6`, full `midnight-proof-runner-replay-schema --seed 0 --count 119`, full replay-file and production replay checks, and full `midnight-proof-runner-replay-determinism --seed 0 --count 119` pass. The full matrix is now 119 scenarios / 238 exact wrapper/raw proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | static Boolean vector indexed-read replay ownership | Keep `verified-boolean-vector-index-success` as generated official-direct replay coverage for the already-lowered source-level `PIC BOOLEAN OCCURS` `Vector<Boolean>[Uint<64>]` shape. The model renders `FLAGS PIC BOOLEAN OCCURS 3 TIMES`, public `INPUT-IDX PIC 9`, local `SELECTED-FLAG PIC BOOLEAN`, `MOVE FLAGS(INPUT-IDX) TO SELECTED-FLAG`, and `GOBACK RETURNING SELECTED-FLAG`; derives `flags` as `Vector<Boolean>` / `vectorElements` with `[true, false, true]` plus `input_idx=1` from the typed generated scenario; checks `occursCount: 3`, `vectorElementType: Boolean`, `vectorElementKind: boolean`, and the scalar `Uint<64>` index row; derives the Boolean return from `proofPlan.localProofOutputs`; and exact-recognizes wrapper/raw production replay artifacts for `PURE-BOOLEAN-VECTOR-INDEX-GENERATED`. This is generated replay ownership for the existing static Boolean vector indexed-read lane, not broad dynamic vector generation or new lowering semantics. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 79 --count 1`, `midnight-proof-runner-replay-file` over the retained boolean indexed-read replay artifact, production `cabol replay --replay-input <artifact> --replay-json`, and full `midnight-proof-runner-replay-schema --seed 0 --count 80` pass. Production replay exact-recognizes the new wrapper/raw proof-runner artifacts. |
| PBT-B/E/G/H/J addendum | Shipped | malformed Boolean vector indexed-read replay ownership | Keep `boolean-vector-index-count-mismatch`, `boolean-vector-index-element-wrong-domain`, `boolean-vector-index-index-negative`, and `boolean-vector-index-index-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-BOOLEAN-VECTOR-INDEX-GENERATED.run` source shape. The model reuses `FLAGS PIC BOOLEAN OCCURS 3 TIMES`, public `INPUT-IDX PIC 9`, and `MOVE FLAGS(INPUT-IDX) TO SELECTED-FLAG`; derives the redacted `flags : Vector<Boolean>` and `input_idx : Uint<64>` replay rows from `inputAdapterContract`; rejects a two-element `flags` vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:flags`; rejects a bytes-shaped `flags.element2` as `official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flags.element2`; rejects negative `input_idx` as `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:input_idx`; rejects a Boolean-shaped `input_idx` as `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:input_idx`; and exact-recognizes wrapper/raw production replay artifacts for all four failures. This is malformed entry-argument validation for one static Boolean indexed-read lane; out-of-bounds positive indices remain circuit-guard semantics rather than fake-runner replay-input validation. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 99 --count 4`, focused replay-file and production `cabol replay` checks, focused `midnight-proof-runner-replay-determinism --seed 99 --count 4`, full `midnight-proof-runner-replay-schema --seed 0 --count 108`, full replay-file and production replay checks, and full `midnight-proof-runner-replay-determinism --seed 0 --count 108` pass. Later byte-vector indexed-read, byte-vector membership, and Uint-vector indexed-read slices raise the full matrix to 119 scenarios / 238 exact wrapper/raw proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | malformed byte-vector indexed-read replay ownership | Keep `vector-index-count-mismatch`, `vector-index-short-element`, `vector-index-element-wrong-domain`, `vector-index-index-negative`, and `vector-index-index-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-VECTOR-INDEX-OFFICIAL.run` source shape. The model reuses `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`, public `INPUT-IDX PIC 9`, and `MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY`; derives the redacted `allowed_keys : Vector<Bytes<32>>` and `input_idx : Uint<64>` replay rows from `inputAdapterContract`; rejects a two-element `allowed_keys` vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:allowed_keys`; rejects a one-byte second element as `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:allowed_keys.element2`; rejects an integer-shaped second element as `official-proof-runner-replay-missing-bytes-hex:input-adapter:entryArguments:allowed_keys.element2`; rejects negative `input_idx` as `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:input_idx`; rejects a Boolean-shaped `input_idx` as `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:input_idx`; and exact-recognizes wrapper/raw production replay artifacts for all five failures. This is malformed entry-argument validation for one static byte-vector indexed-read lane; out-of-bounds positive indices remain circuit-guard semantics rather than fake-runner replay-input validation. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 103 --count 5`, focused replay-file and production `cabol replay` checks, focused `midnight-proof-runner-replay-determinism --seed 103 --count 5`, full `midnight-proof-runner-replay-schema --seed 0 --count 108`, full replay-file and production replay checks, and full `midnight-proof-runner-replay-determinism --seed 0 --count 108` pass. Later byte-vector membership and Uint-vector indexed-read slices raise the full matrix to 119 scenarios / 238 exact wrapper/raw proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | malformed byte-vector membership replay ownership | Keep `vector-includes-count-mismatch`, `vector-includes-short-element`, `vector-includes-element-wrong-domain`, `vector-includes-needle-short`, and `vector-includes-needle-wrong-domain` as generated official-direct replay-input validation coverage for the already-lowered `PURE-VECTOR-INCLUDES-OFFICIAL.run` source shape. The model reuses `ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES`, public `ACCOUNT-KEY PIC X(32) USAGE IS OCTET-VECTOR`, and `IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY`; derives the redacted `allowed_keys : Vector<Bytes<32>>` and `account_key : Bytes<32>` replay rows from `inputAdapterContract`; rejects a two-element `allowed_keys` vector as `official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:allowed_keys`; rejects a one-byte second element as `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:allowed_keys.element2`; rejects an integer-shaped second element as `official-proof-runner-replay-missing-bytes-hex:input-adapter:entryArguments:allowed_keys.element2`; rejects a one-byte `account_key` as `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:account_key`; rejects an integer-shaped `account_key` as `official-proof-runner-replay-missing-bytes-hex:input-adapter:entryArguments:account_key`; and exact-recognizes wrapper/raw production replay artifacts for all five failures. The wrong-domain needle failure deliberately preserves the declared ABI row as `Bytes<32>` while recording the malformed payload shape as `integer`. This is malformed entry-argument validation for one static byte-vector membership lane, not broad malformed vector generation across every vector use. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 108 --count 5`, focused replay-file and production `cabol replay` checks, focused `midnight-proof-runner-replay-determinism --seed 108 --count 5`, full `midnight-proof-runner-replay-schema --seed 0 --count 113`, full replay-file and production replay checks, and full `midnight-proof-runner-replay-determinism --seed 0 --count 113` pass. The later malformed Uint-vector indexed-read slice raises the full matrix to 119 scenarios / 238 exact wrapper/raw proof-runner files. |
| PBT-B/E/G/H/J addendum | Shipped | static Field vector return/membership/index replay ownership | Keep `verified-field-vector-return-success`, `verified-field-vector-includes-success`, and `verified-field-vector-index-success` as generated official-direct replay coverage for the already-lowered static public `Vector<Field>` return, membership, and indexed-read lanes. The models render `FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS 3 TIMES`, scalar Field `NEEDLE` for membership, public `INPUT-IDX PIC 9` for indexed read, local `SELECTED-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X`, `MOVE FIELD-VALUES(INPUT-IDX) TO SELECTED-FIELD`, and the expected `GOBACK RETURNING ...` forms; derive Field integer vector elements `[7, 8, 9]`, scalar Field needle `8`, and `input_idx=2` from typed generated scenarios; check `Vector<Field>` / `vectorElements`, `occursCount: 3`, `vectorElementType: Field`, `vectorElementKind: field`, and the scalar Field/`Uint<64>` companion rows; derive returned vector, Boolean membership, and selected Field return `8` from `proofPlan.localProofOutputs`; and exact-recognize wrapper/raw production replay artifacts for all three generated contracts. This is generated replay ownership for existing static Field vector lanes, not dynamic vector generation or broader Field/Data vector scalarization. | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, focused `midnight-proof-runner-replay-schema --seed 80/81/82 --count 1`, focused replay-file and production `cabol replay` checks, focused determinism for seeds 80/81/82, and the then-current full `midnight-proof-runner-replay-schema --seed 0 --count 83` plus replay-file / production replay checks passed. Later Boolean vector return plus malformed Field, Uint, Boolean, byte-vector, membership, and indexed-read replay slices, including malformed Uint-vector indexed-read, raise the active matrix to 119 scenarios / 238 exact proof-runner files. |
| PBT-B/E/G/H addendum | Shipped | packed public fixed-byte concat ownership | Keep the generated source-level `STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE INTO JOINED` model as the public byte-split packed concat fixture: `PART-A OCTET-VECTOR LENGTH 2`, `PART-B OCTET-VECTOR LENGTH 3`, and `JOINED OCTET-VECTOR LENGTH 5`. This is the already-promoted `2 + 3 -> 5` copy-chain case, not true byte packing or private/local repacking. | `generated-model-positive-renderers` asserts the official candidate-ready status, five scalarized public inputs, `public-input-byte-split`, `bytes-concat-output`, `[1, 1, 1, 1, 1]` output widths, first/final byte copy instructions, absence of the old field-alignment blocker, and `Bytes<5>` return. `midnight-proof-runner-replay-schema --seed 0 --count 74` includes `verified-string-fixed-byte-concat-success` with `part_a=4142`, `part_b=434445`, and return `4142434445`, plus `verified-constant-bytes-concat-success` for zero-input local `PART-A VALUE "AB"` / `PART-B VALUE "CDE"` concat returning the same `4142434445` bytes. |
| PBT-B/C/E/G/H addendum | Shipped | runtime delimiter and pointer generated ownership | Keep the generated straight-line fixed-width runtime delimiter `STRING` and `UNSTRING` models, plus bounded `WITH POINTER` variants, in the typed skeleton, positive renderer, parser/lowerer intent guard, ABI-derived replay rows, proof-output assertions, and replay determinism guard. The delimiter-only runtime `STRING` scenario has one public delimiter replay input and returns `Bytes<2>`; the delimiter-only runtime `UNSTRING` scenario has public source and delimiter replay inputs and returns reconstructed `Bytes<4>`. The pointer `STRING` scenario has public delimiter plus `Uint<64>` pointer replay inputs and returns `Bytes<5>` (`5758414251` for delimiter `2d` and pointer `3`); the pointer `UNSTRING` scenario has one public `Uint<64>` pointer replay input and returns `Bytes<3>` (`424344` for pointer `2`). | `generated-model-skeleton`, `generated-model-invariants`, `generated-model-positive-renderers`, `midnight-proof-runner-replay-schema --seed 0 --count 74`, and `midnight-proof-runner-replay-determinism --seed 0 --count 74` include `verified-runtime-string-delimiter-success`, `verified-runtime-unstring-delimiter-success`, `verified-runtime-string-pointer-success`, and `verified-runtime-unstring-pointer-success`. Renderer mistakes now fail before backend compilation; replay artifacts pin redacted ABI input rows, expected `slice-output` / `conditional-output` / `assignment-output` / `bytes-concat-output` proof rows, stable machine diagnostics, manifest/proof-index projection, and normalized deterministic replay JSON for all four scenarios. |
| PBT-H | Partially shipped for ABI-row replay construction, proof-output contract projection, generated ABI-derived entry-argument and witness-return boundary failures, typed vector `vectorElements` replay values, model-owned generated map assignment/add/subtract `mapLedgerWrites` validator preflights across key/value boundary families, the first positive generated promoted map-insert proof-runner replay, model-owned ABI-derived two-entry map snapshot replay preflights across key/value boundary families, generated structured-blocked read-only map lookup evidence coverage, and standalone generated map-boundary component failure replay files; full generators still open | scenario and ABI generators | Generate entry arguments, ledger snapshots, maps, witness returns, expected returns, expected ledger writes, and local failure phases from the ABI sidecar rather than from source-name heuristics. The current replay-schema matrix derives normal replay row names/sections from lowered `inputAdapterContract` rows before backend validation, including typed scenario-owned pure-hash `passing_secret` rows for `successful-replay`, `verified-success`, and `overwide-public-input`, typed scenario-owned zero-input constant/unit `inputs = []` rows for fixed-byte, Boolean, Field, folded `Uint<64>` arithmetic, local constant byte concat, `EXIT-CIRCUIT`, and bare `GOBACK` successes, typed scenario-owned disclosed scalar, exact byte-vector, scalar Field, same-target scalar Field/Boolean/exact byte branch ledger-write, and promoted disclosed `MAP-OF` assignment replay rows, typed scenario-owned fixed-byte `STRING` concat two-argument `Bytes<2>` / `Bytes<3>` replay rows, typed scenario-owned source-level fixed-byte length, static vector length, static byte-vector/uint-vector/Field/Boolean vector returns, static byte-vector membership, static uint-vector membership, static Field vector membership, static Boolean vector membership, static byte-vector indexed-read, static uint-vector indexed-read, static Field vector indexed-read, static Boolean vector indexed-read, fixed-byte slice, fixed-byte indexed-read, `INSPECT ... REPLACING`, and `INSPECT ... TALLYING` entry-argument replay rows, typed scenario-owned guard-pinned public `Uint<64> + 1`, `Uint<64> - 1`, `IDX + 2`, `2 + IDX`, and `IDX - 2` entry-argument replay rows, typed scenario-owned exact `Bytes<32>` identity success/short-input entry-argument rows, typed scenario-owned exact `Bytes<5>` identity success entry-argument row, typed scenario-owned `Uint<64>` identity success/negative/overflow entry-argument rows, typed scenario-owned scalar Field identity success/over-modulus/wrong-domain entry-argument rows, typed scenario-owned Boolean identity true/false/wrong-domain entry-argument rows, typed scenario-owned witness-hash `get_local_witness` success/short-return witness rows, typed scenario-owned bulletin-board incomplete/bundle section rows for `post_message` and `clear_message`, and typed scenario-owned straight-line runtime `STRING`/`UNSTRING` delimiter and pointer success rows; malformed proof-output, verifier-output, verifier-reject, and contract-reject runner mutation cases reuse the generated `verified-success` pure-hash payload while their runner behavior remains harness-owned. Static vector replay rows must match the ABI's `boundaryKind: vector`, exact `Vector<Bytes<32>>`, `Vector<Uint<64>>`, `Vector<Field>`, or `Vector<Boolean>` `compactType`, `occursCount`, and element boundary metadata before serializing `value.vectorElements`. It derives positive proof-runner return/ledger-write/map-ledger-write output rows plus assertions from `proofPlan.localProofOutputs` / `proofRunnerOutputContract`, separately validates structured map assignment/add/subtract proof-output rows from `Generated_model.map_write_proof_output_case` across declared `BYTESTRING`, `INTEGER`, and `DATA` key/value boundary families against the backend proof-output validator, and now derives the four two-entry `value.mapEntries` ledger snapshot preflight cases from `Generated_model.map_boundary_replay_case`, including source declarations, compact map names, expected key/value boundary kinds, and public ledger-snapshot scenarios. Wrong-domain, short-byte, bad-range, and duplicate-key map failures are typed generated scenario failures before replay-value serialization and now persist as standalone invalid replay files; the current `--count 56` invalid replay directory has 122 files including 20 map-boundary component failure artifacts, the fourteen canonical map lookup fail-closed fixture classes, and the eight generated map-proof-output schema/event/key/value artifacts. The generated replay-schema helper now also asserts the complete structured-but-blocked `LEDGER-MAP-LOOKUP` evidence contract: selected-value proof input, snapshot commitment, selected-entry commitment, membership proof witness, selected-value membership witness, read-only evidence complete status, blocked official promotion status, `rawZkirEmitted: false`, and no promoted/release-ready status. The invalid replay layer fail-closes missing selected-key and map boundaries, missing selected map values, missing or mismatched `selectedValueBoundary` rows, wrong-domain selected map entry values, replay-supplied selected-entry material mismatches, malformed membership proof contracts, and malformed selected-value-membership-binding contracts before map lookup can claim adapter-complete evidence. Next, broaden standalone scenario/shrinker ownership beyond the current preflights. For maps, consume `mapBoundary` and emit `value.mapEntries`; do not promote generated map lookup/read-modify scenarios to official-direct success until MZK-K supplies honest map lookup proof artifacts. | Pure, ledger-read, ledger-write, map, vector, witness, and bulletin-board scenarios replay without rerunning the generator. Public boundary failures are `input-adapter`; witness failures are `proof-setup`; private values are redacted or digested. |
| PBT-I | Blocked on PBT-H | intent-preserving shrinkers | Shrink model nodes, declarations, expressions, statements, scenarios, and expected outcomes while holding target, spelling class, PIC/USAGE/domain, privacy role, disclosure order, boundary phase, source construct, and diagnostic code fixed. | Shrinker tests prove it cannot fix old hash `CALL` into `FUNCTION`, reinterpret `OCTET-VECTOR` as a field scalar, reinterpret `ZK-FIELD-ELEMENT` as bytes, swap disclosure operands, or truncate an overwide boundary value into success. |
| PBT-J | Partially started for invalid replay JSON, proof-runner replay artifacts, direct-comparison artifacts, the public `cabol replay` artifact validator, exact parser/validation/lowerer replay for generated invalid source payloads, exact adapter replay for generated map-evidence and map-boundary component invalid payloads, exact direct-emitter replay for generated malformed encoder-input artifacts, exact proof-output replay for generated map-output schema/event/key/value failures, byte-exact generated invalid replay determinism, and opt-in normalized positive proof-runner replay determinism; broader exact replay runner blocked on PBT-H/PBT-I | standalone versioned replay runner | Keep `generated-model-invalid-replay-file` as the invalid-source/artifact replay-only mode, `midnight-proof-runner-replay-file` as the proof-runner artifact replay-only mode, `midnight-proof-runner-replay-determinism` as the opt-in positive replay determinism guard, and `midnight-direct-comparison-replay-file` as the direct-comparison artifact replay-only mode. The artifact modes accept `--replay-input PATH`, load one wrapper/raw JSON file or every supported JSON file in a directory, and rerun exact scenario/projection assertions for wrapper files plus stable self-consistency checks for raw `contract.midnight-proof-runner-replay.json` or `contract.direct-zkir-comparison.json` artifacts without invoking the generator, compiler, serializer, proof tool, proof runner, or Compact fake toolchain. The positive determinism guard reruns the generated proof-runner replay-schema matrix twice and compares normalized wrapper/raw JSON, deliberately redacting generated temp paths, command/path strings, and path-derived digest fields while leaving byte-exact path/digest stabilization as separate artifact-lifecycle work. Keep `cabol replay [--replay-input PATH] [--json|--replay-json]` as the production validator for supported invalid-profile, proof-runner wrapper/raw, and direct-comparison wrapper/raw JSON, with exact source diagnostic regeneration for generated invalid `payloadKind: "source"` files across parser, frontend-validation, and lowerer replay kinds, exact map-evidence adapter regeneration for `map-abi-contract`, `map-proof-spoof`, `map-lookup-fail-closed`, and generated `mapEntries` component failures, exact direct-emitter validation regeneration for `direct-emitter`, plus exact proof-output validation regeneration for `map-proof-output`. Extend it to reload typed model IDs, seed, shrink path, target, backend mode, scenario data, expected outcome, normalized type/domain metadata, selected external contract decision, artifact digests, and tool versions where relevant. Shrink replay commands and exact generated scenario/model/ABI/artifact replay beyond the current source, map-evidence input-adapter, direct-emitter artifact, and map-proof-output proof-output families remain open. | A replay runner reproduces parser, validation, lowering, adapter, proof-setup, proof-output, artifact, and execution failures without invoking the random generator or guessing which Midnight contract line was selected. |
| PBT-K | Blocked on PBT-J | pure semantic oracle | Implement an independent evaluator for the first deterministic subset: integer/boolean/fixed-byte expressions, byte vectors, field values, simple maps/vectors, conditionals, bounded loops, deterministic intrinsics, rejection codes, and local boundary width checks. | Generated pure Cardano and Midnight cases can be checked against oracle results before any backend execution tool runs. Oracle disagreements name model IDs and source spans. |

| PBT-L | Blocked on PBT-J/PBT-K | backend property layers | Add backend checks in strict order: parser/validation/lowering, Cardano `pluc`, Midnight privacy/artifact determinism, Compact-managed comparison, then official-direct comparison only after real official artifacts exist. | Optional external tools skip cleanly in default runs, strict tool-required runs fail clearly when unavailable, and every backend mismatch preserves replay, source, artifact, and diagnostic context. |
| PBT-M | Initial command surface shipped; CI grouping open | command and CI surface | Keep `make test-property`, `make test-property-pluc`, `make test-property-midnight`, and `make test-property-long` as the local command surface. `test-property-midnight` retains proof-runner, direct-comparison, and invalid replay artifacts; replay-only modes always consume a freshly generated replay directory; production `cabol replay` validates retained directories. | Fast deterministic generated-property runs are CI-safe, long runs retain artifacts on disk, logs point to replay files instead of dumping huge generated sources, and stale replay JSON is removed before retained replay generation. |
| PBT-N | Last implementation slice | source-level declarations | Parse/typecheck `VERIFICATION DIVISION` / `PROPERTY-TESTING SECTION` forms only after generated replay and command surfaces exist. Normal compile must ignore these declarations for production artifacts. | A contract with property declarations compiles to the same production artifacts as the same contract without them, while property commands execute the declarations through the replay runner. |

PBT-F/PBT-H/PBT-J addendum, 2026-07-08: the canonical map lookup
fail-closed matrix now has fourteen cases. The latest case is
`malformed-selected-value-membership-binding-contract`, which mutates
`mapLookupEvidence.selectedValueMembershipBinding.status` so selected
key, snapshot, selected-entry, and membership-proof evidence can
materialize while the selected-value-membership binding remains
contract-invalid. The count-56 generated invalid replay directory now has
122 supported/valid files; production replay reports 86 exact files and
36 generic files.

PBT-J addendum, 2026-07-08: production `cabol replay` exact-checks
generated `map-lookup-fail-closed` replay files against the current
map-evidence completion contract. The exact rerun now rejects any
fail-closed validation JSON that claims
`adapter-read-only-map-lookup-evidence-complete`, and for
`mapLookupEvidence` rows it requires
`readOnlyLookupEvidenceComplete: false` plus the incomplete adapter
status. This keeps the generated replay-file layer aligned with the
new MZK-K adapter-complete evidence without turning map lookup into an
official success path.

PBT-J addendum, 2026-07-06: production `cabol replay` now also
validates generated invalid replay `artifactDigests.replayPayload`
against the actual persisted payload JSON and reports the file invalid on
digest mismatch. Generated proof-runner wrapper files now report
`exactReplay: true` only after the embedded raw replay artifact is
self-consistent and both embedded manifest and proof-index
`officialDirectProofRunnerMachine` summaries exactly project the raw
artifact's status, phase, code, outcome, diagnostic count, and diagnostic
rows. A tampered manifest projection is rejected by the production
validator. Raw `contract.midnight-proof-runner-replay.json` artifacts now
also report `exactReplay: true` when they pass the same self-consistency
checks and, for generated raw files, their persisted
`propertyReplay.scenario` matches the known proof-runner expectation.
Older raw Boolean identity and `Uint<64>` range-failure artifacts without
that generated scenario marker remain valid but generic because their
redacted shapes are intentionally duplicated. The replay-file property
tampers a wrapper scenario name, a raw `propertyReplay.scenario` marker,
and a raw `machineStatus.officialSuccessAllowed` flag and requires
production replay to reject each contradiction. The production raw
expectation list now also covers the generated
`INSPECT-TALLYING-DIRECT-HANDOFF` and
straight-line runtime `STRING` / `UNSTRING` delimiter and pointer
contracts plus `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`,
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`, and
`MAP-LEDGER-WRITE`, `PURE-BOOLEAN-BINARY-OFFICIAL`,
`PURE-FIELD-EQUALITY-OFFICIAL`, `PURE-VECTOR-LENGTH-OFFICIAL`,
`PURE-VECTOR-INCLUDES-OFFICIAL`, `PURE-UINT-VECTOR-INCLUDES-GENERATED`,
`PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED` with one success plus three
malformed input-adapter variants,
`PURE-VECTOR-INDEX-OFFICIAL` with one success plus five malformed
input-adapter variants, `PURE-UINT-VECTOR-INDEX-GENERATED` with one
success plus six malformed input-adapter variants,
`PURE-BOOLEAN-VECTOR-INDEX-GENERATED` with one success plus four
malformed input-adapter variants,
`READ-ONLY-LEDGER-VECTOR-GENERATED`, and
`PURE-VECTOR-RETURN-OFFICIAL`, and
`PURE-UINT-VECTOR-RETURN-GENERATED`; the
full 119-scenario proof-runner replay directory has 119 wrappers
and 119 raw artifacts, with 238 exact replays and zero
generic replay entries after generated raw artifacts started persisting
`propertyReplay.scenario`. Production replay summaries now also
publish additive file-count aliases plus `exactReplayCount` and
`genericReplayCount`; the generated invalid, proof-runner, and
direct-comparison replay-file properties assert those fields against the
same production replay result used for validation. Generated
direct-comparison wrapper
files now also report `exactReplay: true` only after the embedded
`contract.direct-zkir-comparison.json` is self-consistent and
`manifest.directZkirComparisonStatus` exactly matches the backend summary
projection derived from that raw artifact. A tampered direct-comparison
manifest projection is rejected by the production validator. The
production validator also checks that the wrapper's generated scenario
name matches the comparison state/result/provenance/count contract and
that top-level `manifest.officialDirectComparisonGate` matches the
recomputed gate object. Raw `contract.direct-zkir-comparison.json`
artifacts now also report `exactReplay: true` when the same
self-consistency checks pass and the artifact matches exactly one known
generated direct-comparison scenario contract; ambiguous or unknown raw
comparison artifacts remain generic.
Generated invalid `payloadKind: "direct-emitter"` files are now exact
production replays too: `cabol replay` reruns the official-direct emitter
over the persisted encoder input, compares the blocked status,
validation status, issue reasons, encoder-input digest, and artifact-json
machine diagnostic row. The current `--count 56` generated invalid replay
directory has 122 supported/valid files; production replay now reports
86 exact files and 36 generic files.
The opt-in `midnight-proof-runner-replay-determinism` property now
complements those replay-file modes by generating the same positive
proof-runner replay-schema matrix into two temporary directories and
comparing normalized replay directory snapshots. Normalization redacts
the currently path-derived pieces: temp directory strings, command/path
fields, and digest fields whose bytes legitimately change when the
official artifact directory changes. This makes generated replay intent
deterministic at the wrapper/raw JSON contract layer while leaving full
path-independent artifact digest stability for later MZK-I/J lifecycle
work.

Critical ordering rules:

- PBT-B through PBT-G come before any expensive backend execution. The
  generator must first prove it can render and roundtrip real source.
- PBT-H through PBT-J come before CI integration. A generated failure
  without a replay file is not actionable enough for regular runs.
- PBT-K and PBT-L are layered after replay so semantic and backend
  disagreements can be minimized and rerun from disk.
- PBT-N is deliberately last. Source-level property declarations should
  consume the mature runner; they should not be the place where the
  runner semantics are invented.

### Execution Board

Use this board as the day-to-day TODO list. The longer phase sections
below remain the specification; this board says what to do next, what it
depends on, and how to prove that the slice is finished.

PBT-00: Baseline guard.

- Depends on: nothing.
- Touchpoints: `test/property/test_compiler_properties.ml`,
  `test/property/dune`, `STATE.md` when status changes.
- Work:
  keep the current corpus property executable independent from every new
  generated-source executable; keep deterministic seeds for the existing
  compile determinism, optimized-compilation determinism, and corpus
  totality checks.
- Done when:
  `dune exec test/property/test_compiler_properties.exe` still passes,
  a generated-model failure cannot hide a corpus-smoke failure, and no
  normal compile artifact changes.

PBT-01: Generated-property harness skeleton.

- Depends on: PBT-00.
- Touchpoints: new modules under `test/property/` initially; promote to
  `src/property/` only when CLI commands need a reusable library.
- Work:
  add a second property executable with fixed seed/count flags, property
  names, failure-preservation directory, and an output convention that
  always prints property name, seed, target, backend mode, phase, and
  replay path when available.
- Done when:
  the harness can run zero or one placeholder generated property without
  touching production compiler output, and CI/test output distinguishes
  `corpus` from `generated-model`.

PBT-02: Typed model core.

- Depends on: PBT-01.
- Touchpoints: generated model modules; parser AST comparison helpers if
  needed.
- Work:
  define typed records for program, target, backend mode, divisions,
  storage sections, declarations, entry points, statements, expressions,
  scenarios, and expected outcomes. Every node gets a stable model ID.
  Declaration records must store source spelling, canonical `PIC`,
  canonical `USAGE`, semantic domain, privacy role, boundary phase, and
  expected diagnostic metadata.
- Done when:
  unit tests can construct at least one Cardano scalar program, one
  Midnight pure hash program, one invalid target case, and one overwide
  boundary scenario without rendering strings.

PBT-03: Canonical type/domain invariants.

- Depends on: PBT-02.
- Touchpoints: generated model modules and helpers mirroring
  `src/common/type_expansion.ml` / parser type metadata.
- Work:
  encode the v1 rules as model invariants:
  `OCTET-VECTOR LENGTH N` is byte-vector storage
  `PIC X(N) USAGE IS OCTET-VECTOR`; `ZK-FIELD-ELEMENT` is scalar-field
  storage `PIC 9(78) USAGE IS COMPUTATIONAL-X`; ordinary `PIC X(N)` is
  fixed byte/text storage; target names are part of source, not runner
  options.
- Done when:
  property-model unit tests reject byte/scalar mixed declarations,
  rejected aliases such as `PLUTUS-UPLC-V3`, and attempts to interpret a
  32-byte vector as a field scalar by width alone.

PBT-04: Positive source renderers.

- Depends on: PBT-02 and PBT-03.
- Touchpoints: renderer modules under the generated-property harness.
- Work:
  render valid `CARDANO-UPLC-V3` and `MIDNIGHT-ZKIR-V1` source from the
  typed model. The Midnight renderer must use only v1 forms:
  `FUNCTION PERSISTENT-HASH(...)`,
  `CALL "GET-LOCAL-WITNESS" RETURNING target`,
  `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR`,
  scalar-field spellings only for scalar-field values, and
  source-to-target disclosure.
- Done when:
  rendered positive programs parse with the real parser and no
  generator-only syntax exists.

PBT-05: Invalid-profile renderers.

- Depends on: PBT-02 through PBT-04.
- Touchpoints: renderer modules, expected-diagnostic model, parser and
  Midnight validation tests.
- Work:
  render negative source/scenario cases only when the model's expected
  outcome is a diagnostic: missing target, unknown target,
  `PLUTUS-UPLC-V3`, old hash `CALL`, implicit-output witness `USING`,
  reversed `DISCLOSE target FROM source`, byte/scalar mixed storage,
  duplicate boundaries, malformed direct-emitter rows, overwide public
  inputs, and overwide witness returns.
- Done when:
  every invalid-profile generator carries a stable expected phase/code,
  and no invalid-profile renderer is used for positive source.

PBT-06: Parser and intent roundtrip.

- Depends on: PBT-04 and PBT-05.
- Touchpoints: `Cabol_parser.Parse.parse_string`, AST/type comparison
  helpers, Midnight lowering comparison helpers.
- Work:
  parse every positive rendered source with the real parser and compare
  target, storage domains, canonical type metadata, intrinsic function
  expressions, disclosure direction, entry points, and scenario-facing
  boundary names back to the model. Run invalid-profile sources through
  the parser/validator path and check the expected failure phase/code.
- Done when:
  renderer bugs are caught before codegen, and a parser regression
  produces a model-ID/source-span failure rather than a generic string
  mismatch.

PBT-07: Scenario and ABI generators.

- Depends on: PBT-06 and the current Midnight ABI sidecar shape.
- Touchpoints: `src/midnight/input_adapter.ml`,
  `src/midnight/backend.ml`, `contract.midnight-abi.json`,
  `inputAdapterContract`, and generated scenario modules.
- Work:
  generate entry arguments, ledger snapshots, maps, witness returns,
  expected ledger outputs, expected returns, and local failure phases.
  Public entry and ledger snapshot width/domain errors are
  `input-adapter`; witness return width/domain errors are `proof-setup`.
  The generator must consume ABI metadata rather than re-inferring
  boundary rules from names. For map snapshots, the ABI source of truth is
  `boundaryKind: "map"` plus `mapBoundary.key` /
  `mapBoundary.value`; generated replay files should encode entries as
  `value.mapEntries` and preserve duplicate-key failures without leaking
  private payloads.
- Done when:
  pure, ledger-read, ledger-write, map, witness, and bulletin-board
  scenario fixtures can be replayed without rerunning the generator, and
  private witness values are redacted or digested in failure output.

PBT-08: Intent-preserving shrinkers.

- Depends on: PBT-02 through PBT-07.
- Touchpoints: generated model shrinker modules and replay metadata.
- Work:
  shrink model nodes, declarations, expressions, statements, scenarios,
  and expected outcomes while holding fixed target, spelling class,
  canonical `PIC`/`USAGE`, semantic domain, privacy role, disclosure
  direction, boundary phase, and diagnostic code. Overwide payloads may
  shrink only to the shortest still-overwide value.
- Done when:
  tests prove the shrinker cannot repair old hash `CALL` into
  `FUNCTION`, cannot rewrite `OCTET-VECTOR` into a field scalar, cannot
  swap disclosure operands, and cannot truncate a failing adapter value
  into a successful one.

PBT-09: Versioned replay files.

- Depends on: PBT-07 and PBT-08.
- Touchpoints: replay schema, replay runner, failure-preservation
  directory.
- Work:
  persist source, model IDs, seed, shrink path, target, backend mode,
  scenario data, expected outcome, normalized type/domain metadata,
  diagnostic phase/code, source spans, artifact digests, and external
  tool versions when tools participate. Redact or digest private witness
  values.
- Done when:
  every generated failure writes a replay file by default, and the
  replay runner can reproduce parser, validation, lowering, adapter,
  proof-setup, artifact, and execution failures without invoking the
  random generator.

PBT-10: Pure semantic oracle.

- Depends on: PBT-06 and PBT-09.
- Touchpoints: oracle modules in the generated-property harness.
- Work:
  implement an independent evaluator for the first deterministic subset:
  integers, booleans, fixed bytes, byte vectors, field values, simple
  maps/vectors, conditionals, bounded loops, deterministic intrinsics,
  explicit rejection codes, and local boundary width/range checks.
- Done when:
  pure generated Cardano and Midnight programs can be checked against
  oracle results before backend execution, and oracle disagreements name
  model IDs and source spans.

PBT-11: Backend property layers.

- Depends on: PBT-09 and PBT-10.
- Touchpoints: `pluc` integration paths, Midnight artifact generation,
  direct-ZKIR artifact modules, Compact toolchain discovery.
- Work:
  add backend checks in strict order:
  parser/validation/lowering; Cardano `pluc` where available; Midnight
  privacy and artifact determinism; Compact-managed comparisons when
  the toolchain is present; official-direct comparisons only after real
  official artifacts exist.
- Done when:
  optional external tools skip cleanly in default runs, strict
  tool-required runs fail when the tool is unavailable, and every backend
  mismatch preserves replay, source, artifact, and diagnostic context.

PBT-12: Commands, CI, and reporting.

- Depends on: PBT-09 and at least one real generated-property layer.
- Touchpoints: `Makefile`, dune aliases/executables, CI profile docs.
- Work:
  keep the shipped `make test-property`, `make test-property-pluc`,
  `make test-property-midnight`, and `make test-property-long` targets;
  add CI grouping and any future strict backend-tool profile when the
  corresponding property layer is replayable.
- Done when:
  CI has a fast deterministic generated-property profile, local
  developers can rerun one minimized failure, and long source/artifact
  bodies stay on disk instead of flooding logs.

PBT-13: Source-level property declarations.

- Depends on: PBT-09 through PBT-12.
- Touchpoints: parser grammar, AST, validation, property command runner.
- Work:
  parse and typecheck `VERIFICATION DIVISION` /
  `PROPERTY-TESTING SECTION` forms for `PROPERTY`, `GENERATE`,
  `INITIAL LEDGER`, `WITNESS`, `RUN ENTRY-POINT`, `EXPECT ACCEPTS`,
  `EXPECT REJECTS`, `EXPECT INPUT-ERROR`, and `EXPECT LEDGER`.
  Normal `cabol compile` must ignore these declarations for production
  artifact generation.
- Done when:
  compiling a contract with property declarations produces the same
  production artifacts as the same contract without them, while property
  commands can execute those declarations through the same replay runner
  used by generated cases.

PBT-14: Release-quality gate.

- Depends on: PBT-00 through PBT-13.
- Touchpoints: `STATE.md`, `ROADMAP.md`, this design document.
- Work:
  close the documented acceptance gate: corpus, generated-model,
  shrink/replay, oracle, Cardano, Midnight, and source-level property
  layers all exist with documented commands and known unsupported cases.
- Done when:
  `STATE.md` records implemented command names, known gaps, and the
  supported generated subset; this checklist can be marked complete or
  replaced by a smaller maintenance checklist.

### Phase 0: Preserve Existing Corpus Properties

Goal: keep today's QCheck smoke suite useful while the generated-source
framework is introduced.

Required work:

- keep `test/property/test_compiler_properties.ml` as the always-on
  corpus layer;
- keep compile determinism, optimized-compilation determinism, and corpus
  totality checks stable;
- make any new generator failures report separately from existing corpus
  failures;
- ensure property work does not change normal `cabol compile` output,
  UPLC output, Compact output, Midnight handoff artifacts, source maps,
  or Blaster metadata;
- record the active property suite status in `STATE.md` when generated
  property testing first lands.

Exit criteria:

- the current property executable still passes in the default test
  environment;
- a user can distinguish a corpus regression from a generated-model
  regression in test output;
- docs and manifests do not imply source-level property declarations are
  consumed by normal compilation.

### Phase 1: Define the Typed Generator Model

Goal: generate well-formed CABOL intent before rendering source text.

First implementation slice (2026-07-01):

- Build a typed model first; no generator may assemble random source
  strings and then parse them to recover intent.
- Start with parser/desugar/compiler roundtrip seeds for stabilized
  syntax families:
  `ASSERT OUTPUT ... FROM ... REPLACING ... BY ...`,
  `SELECT ... CONTAINING ASSET ...`, theorem arithmetic/grouping,
  map lookup and map iteration, and `EVALUATE MATCHING` constructor
  dispatch.
- For each syntax family, keep positive seeds, negative diagnostic seeds,
  and regression seeds that name the original shipped bug or contract
  shape.
- The first Cardano profile should compare parsed intent and generated
  compiler artifacts only; `pluc` and Blaster proof replay can be layered
  after the typed model and renderer roundtrip are stable.

Required work:

- define a typed model for programs, divisions, storage declarations,
  entry points, statements, expressions, property declarations, and
  scenario data;
- store both source spelling and canonical compiler intent for each
  generated declaration:
  `PIC` shape, `USAGE`, semantic domain, storage section, privacy role,
  target, and boundary phase;
- distinguish byte-vector data, ordinary fixed-width byte/text data,
  scalar field elements, integers, booleans, raw Data, vectors, maps,
  and generated ledger/witness values;
- model target directives as first-class generator choices:
  `CARDANO-UPLC-V3` and `MIDNIGHT-ZKIR-V1`, with invalid-profile target
  names represented as negative cases rather than aliases;
- model Midnight backend mode as a first-class scenario choice:
  `compact-managed-zkir`, `experimental-direct-handoff`, and gated
  `official-direct-zkir`, including both promoted verified subsets and
  fail-closed unsupported shapes;
- model positive and invalid-profile generation separately so old
  bulletin-board sketches can be tested only as diagnostics;
- assign stable IDs to generated declarations, statements, expressions,
  scenario inputs, and expected outcomes for shrinking and replay.
- model the Phase 1 Cardano syntax seeds explicitly:
  output assertions with datum replacement, selected asset-containing
  inputs/outputs, grouped theorem arithmetic operands, map lookup and
  key/value iteration, and constructor-pattern matching with `WHEN OTHER`.

Deliverables:

- generator model module or modules with no direct string-concatenation
  program generation;
- small hand-authored unit tests for model invariants;
- model printers for debugging that show both source spelling and
  canonical intent.

Exit criteria:

- every generated source fragment can be traced back to a typed model
  node;
- no generator path depends on parsing partially generated strings to
  recover type or privacy information;
- invalid-profile cases carry the diagnostic they are expected to
  trigger.

### Phase 2: Implement Source Rendering and Parser Roundtrip Checks

Goal: render generated models into real CABOL source and immediately
prove the parser sees the same intent.

Required work:

- implement renderers for positive `CARDANO-UPLC-V3` programs;
- implement renderers for positive `MIDNIGHT-ZKIR-V1` programs using
  the v1 syntax from `MIDNIGHT_ZKIR_TARGET_DESIGN.md`;
- implement invalid-profile renderers for missing/unknown
  `COMPILER-TARGET`, old hash `CALL`, implicit-output witness `USING`,
  reversed disclosure, byte/scalar mixed declarations, overwide
  scenarios, duplicate boundaries, and malformed direct-emitter
  artifacts;
- parse every rendered source through the real parser;
- compare parsed declarations, storage domains, targets, intrinsic
  calls, disclosure statements, and property declarations back to the
  typed model;
- reject or shrink away generator bugs separately from compiler bugs.

Exit criteria:

- positive generated programs parse without using a generator-only
  dialect;
- invalid-profile generated programs fail with the expected parser,
  target, type, privacy, adapter, or proof-setup diagnostic;
- roundtrip checks catch renderer mistakes before downstream compiler
  tests run.

### Phase 3: Build Scenario and ABI Generators

Goal: generate the inputs around a program, not just the source text.

Required work:

- generate entry-point arguments that match the lowered ABI for positive
  cases;
- generate ledger snapshots for `LEDGER-STORAGE`, including maps and
  groups where the target supports them;
- generate witness returns for `WITNESS-STORAGE` and host callbacks;
- generate overwide public entry arguments and ledger snapshots as
  `input-adapter` negative cases;
- generate overwide witness returns as `proof-setup` negative cases;
- generate duplicate names, missing ledger fields, extra ledger fields,
  bad map keys, bad map values, and wrong scalar ranges as targeted
  negative cases;
- redact private witness payloads in persisted replay metadata while
  preserving enough length/range information to reproduce diagnostics;
- align the Midnight scenario model with the ABI contract and remaining
  ZKIR phases in `MIDNIGHT_ZKIR_TARGET_DESIGN.md`.

Deliverables:

- scenario generator module with explicit public-input, ledger-input,
  witness-input, expected-output, and expected-failure records;
- golden generated scenarios for pure, ledger-read, ledger-write, map,
  witness, and bulletin-board shapes;
- negative scenario fixtures for every phase-qualified local failure.

Exit criteria:

- a generated scenario can be replayed without rerunning the random
  generator;
- adapter/proof-setup failures are represented before procedure
  execution, not as `REJECT-TRANSACTION`;
- private witness data does not appear in human failure output unless it
  was explicitly disclosed by the contract.

### Phase 4: Implement Shrinking Without Changing Intent

Goal: minimize failures while preserving the bug being tested.

Required work:

- shrink the typed model before rerendering source;
- shrink identifiers, declarations, statements, expressions, loops,
  scenario values, ledger snapshots, witness returns, and expected
  outcomes independently;
- preserve target choice, source spelling class, canonical `PIC` /
  `USAGE`, semantic domain, privacy role, boundary phase, and expected
  diagnostic;
- keep `FUNCTION PERSISTENT-HASH(...)` as an intrinsic expression during
  positive shrink;
- keep invalid-profile `CALL "PERSISTENT-HASH"` cases invalid rather
  than rewriting them into valid source;
- keep `OCTET-VECTOR LENGTH N` in the byte-vector domain and
  `ZK-FIELD-ELEMENT` in the scalar-field domain;
- keep disclosure source and target ordering intact;
- shrink overwide boundary payloads only to the shortest still-overwide
  value;
- keep direct-ZKIR unsupported nodes structured instead of collapsing
  them into generic fallback strings.

Exit criteria:

- every minimized case still exercises the same compiler behavior as the
  original failing case;
- shrink logs can explain which model fields changed and which
  invariants were held fixed;
- shrinkers that would "fix" invalid-profile cases are tested and
  rejected.

### Phase 5: Persist Replay Artifacts

Goal: make failures reproducible from disk without relying on a random
seed alone.

Step-by-step execution order:

1. Persist the generated source, typed model IDs, target, backend mode,
   seed, and shrink path.
2. Persist scenario data and expected outcome with private witness values
   redacted or digested.
3. Persist ABI metadata, normalized PIC/USAGE/domain triples, source
   spans, and expected diagnostic phase/code.
4. Persist artifact digests and tool versions only after the corresponding
   backend artifact layer exists.
5. Add a replay runner that executes the file without invoking the
   random generator.
6. Make replay the required attachment for any generated-property CI
   failure.

Required work:

- define a replay file schema with version, property name, seed,
  compiler target, backend mode, optimization level, generated source,
  scenario data, expected result, normalized type/domain metadata,
  failure phase, diagnostic code, source spans, and artifact digests;
- include Midnight manifest paths and direct handoff paths when
  available;
- include Cardano UPLC and source-map paths when available;
- include external tool versions for `pluc`, Compact, and future
  Midnight proof tools when those tools participate in a property;
- redact or digest private witness values while preserving diagnostic
  reproducibility;
- add a replay runner that executes exactly the persisted case;
- make replay stable across repeated runs in the same toolchain
  versions.

Exit criteria:

- every failing generated property writes a replay file by default in
  local failure-preservation mode;
- the replay runner can reproduce parser, validation, lowering,
  adapter, proof-setup, execution, comparison, and artifact failures;
- a replay file remains understandable without reading the generator
  code that produced it.

### Phase 6: Implement Pure Semantic Oracles

Goal: compare simple generated programs against an independent model
instead of only checking that compilation succeeds.

Required work:

- implement a small interpreter for the pure deterministic subset:
  integers, booleans, fixed bytes, byte-vector operations, field values,
  conditionals, bounded loops, selected string/unstring/inspect forms,
  simple maps, vectors, and deterministic intrinsics;
- implement oracle support for `FUNCTION PERSISTENT-HASH(...)` and
  other pure intrinsics whose semantics are specified for generated
  cases;
- model checked boundary width/range validation separately from
  executable procedure semantics;
- model explicit rejection codes and local failure phases;
- produce expected ledger outputs, return values, and rejection/failure
  classifications.

Exit criteria:

- pure generated programs can be checked against oracle output before
  invoking backend execution tools;
- oracle disagreement reports generated model IDs and source spans;
- the oracle never relies on COBOL truncation where the CABOL/Midnight
  contract requires local boundary errors.

### Phase 7: Add Cardano/UPLC Execution Properties

Goal: test generated `CARDANO-UPLC-V3` programs against compiled UPLC
execution where tooling exists.

Required work:

- define the generated subset that can be executed with `pluc`;
- map generated scenarios into `pluc` inputs;
- compare accept/reject behavior, returned values where applicable,
  source-map spans, and execution-unit metadata when available;
- separate missing-tool skips from actual execution failures;
- keep performance metrics in Cardano execution units, not wall-clock
  compiler time;
- add negative tests for target-gated commands and unsupported
  property shapes.

Exit criteria:

- `make test-property-pluc` or equivalent runs only when `pluc` is
  available or explicitly required;
- execution mismatches preserve source, replay, UPLC, source map, and
  `pluc` diagnostic context;
- Cardano property runs do not depend on Midnight tooling.

### Phase 8: Add Midnight Privacy and Artifact Properties

Goal: test generated `MIDNIGHT-ZKIR-V1` programs at the privacy,
adapter, artifact, and backend-parity boundaries.

Step-by-step execution order:

1. Start with privacy-flow acceptance/rejection properties that do not
   require external Midnight tools.
2. Add input-adapter and proof-setup boundary properties for entry
   arguments, ledger snapshots, maps, and witness returns.
3. Add determinism properties for direct plan, boundary, draft, wire,
   encoder, raw-preview, raw-encoder, raw-text, raw-artifact, and
   comparison files while those files remain experimental.
4. Add backend-mode policy properties proving Compact-managed and
   experimental handoff manifests are distinguishable and official mode
   fails closed until available.
5. Add Compact-managed reference comparisons only when the Compact
   toolchain is present or explicitly required.
6. Add official-direct comparison properties only after the target design
   phases enable real official artifacts.

Required work:

- test privacy-flow acceptance and rejection for ledger reads,
  disclosed writes, witness reads, public returns, `DISPLAY`, rejection
  branches, and map updates;
- test local failure phases for entry arguments, ledger snapshots,
  witness returns, and verifier/reference mismatches;
- test direct plan, boundary, draft, wire-program, encoder-input,
  raw-preview, raw-encoder, raw-text, raw-artifact, and comparison
  artifact determinism while those artifacts remain experimental;
- test that experimental direct artifacts keep `officialZkir: false`
  and `rawZkirEmitted: false`;
- test that `official-direct-zkir` remains a fail-closed backend mode
  until the official emitter/key lifecycle phases complete;
- test Compact-managed artifact references when the Compact toolchain is
  present;
- add official-direct-ZKIR comparison properties as the phases in
  `MIDNIGHT_ZKIR_TARGET_DESIGN.md` are completed;
- ensure unsupported direct-emitter nodes fail closed instead of
  emitting partial official ZKIR, and preserve structured unsupported
  function-call metadata instead of collapsing to Compact-expression
  fallback.

Exit criteria:

- `make test-property-midnight` can run the tool-optional Midnight
  property layer and preserve artifacts on failure;
- every privacy and boundary failure is phase-qualified;
- property output distinguishes Compact-managed, experimental direct
  handoff, and future official direct ZKIR modes.

### Phase 9: Implement Source-Level Property Declarations

Goal: let contracts carry reusable property scenarios without changing
normal compilation.

Required work:

- parse `VERIFICATION DIVISION` / `PROPERTY-TESTING SECTION`;
- parse `PROPERTY`, `GENERATE`, `INITIAL LEDGER`, `WITNESS`,
  `RUN ENTRY-POINT`, `EXPECT ACCEPTS`, `EXPECT REJECTS`,
  `EXPECT INPUT-ERROR`, `EXPECT LEDGER`, and expression-bearing
  property clauses;
- typecheck property declarations against the contract's ABI, storage,
  witness callbacks, and target;
- ignore property declarations during normal `compile`;
- consume property declarations in property-test commands;
- support deterministic property expressions such as
  `FUNCTION PERSISTENT-HASH(...)` in `EXPECT` and scenario setup
  clauses;
- reject property-only syntax that would make invalid procedure source
  valid.

Exit criteria:

- normal compilation of a contract with property declarations produces
  the same production artifacts as the same contract without property
  declarations;
- property commands can execute hand-authored property declarations and
  generated properties through the same runner;
- diagnostics for property declarations use source spans and stable
  codes.

### Phase 10: Wire Commands, CI Profiles, and Reporting

Goal: make the framework usable by developers and CI without requiring
manual artifact inspection.

Required work:

- keep `make test-property` for fast parser/validation/corpus/generated
  checks;
- keep `make test-property-pluc` for pluc-required Cardano structural
  checks, while full accept/reject execution remains in the PBT-L
  backend layer;
- keep `make test-property-midnight` for local Midnight artifact,
  replay-file, direct-comparison, and production `cabol replay` checks;
- keep `make test-property-long` for high-count or nightly runs;
- keep the Makefile flags for seed, fast/full/long counts, target,
  backend mode, retained replay path, and shrink limit;
- make default runs skip optional tools gracefully and tool-required
  runs fail strictly;
- print concise failure summaries with property name, seed, source span,
  diagnostic code, phase, target, backend mode, and replay path;
- keep long generated source and artifacts on disk rather than dumping
  them unbounded into CI logs.

Exit criteria:

- CI has a fast, deterministic property profile;
- local developers can rerun a single minimized failure from the command
  line;
- optional external-tool failures are not confused with compiler
  regressions.

### Phase 11: Release-Quality Acceptance Gate

Goal: define when the property-testing framework is complete enough for
the v1 language surface.

The framework is complete only when all of the following are true:

- corpus, generated-model, shrink/replay, oracle, Cardano, and Midnight
  property layers exist with documented command surfaces;
- positive generated sources use only the accepted v1 source language;
- invalid-profile generators produce precise diagnostics without being
  silently repaired;
- replay files are versioned, stable, and privacy-aware;
- minimized cases preserve target, spelling intent, type/domain intent,
  disclosure direction, and failure phase;
- the pure oracle covers the first generated subset for both supported
  targets;
- Cardano execution properties compare against `pluc` where available;
- Midnight properties compare Compact-managed, experimental direct, and
  future official direct artifacts according to the target design gates;
- source-level property declarations can be ignored by normal compile
  and consumed by property commands;
- `STATE.md` records the implemented status, command names, and any
  known gaps.

## Generated Program Model

The first generated subset should be deliberately small:

- scalar numeric fields;
- fixed-width alphanumeric fields;
- `OCTET-VECTOR LENGTH N` fields;
- `ZK-FIELD-ELEMENT` scalar fields when the generated value is
  semantically a backend field element, not merely a 32-byte value;
- fixed-byte indexed reads from `PIC X(N)` / `Bytes<N>` values, where
  generated source indexes use CABOL's 1-based `NAME(index)` spelling,
  expected Compact uses zero-based byte indexing, and invalid-profile
  indexes preserve local range-guard rejection rather than table
  `OCCURS` diagnostics;
- public `LINKAGE SECTION` elementary `OCCURS N TIMES` fields as
  `Vector<T>` entry arguments under `MIDNIGHT-ZKIR-V1`, including
  `LENGTH OF` properties that lower to `.length`, `CONTAINS` / `IN`
  membership properties that lower to `.includes(value)` when the
  generated needle has exactly the element type, and indexed-read
  properties such as `ALLOWED-KEYS(INPUT-IDX)` that preserve CABOL's
  1-based range guard while expecting zero-based Compact `Vector<T>`
  access. Generators must keep this separate from materialized local
  `WORKING-STORAGE OCCURS` tables;
- `MOVE`, `COMPUTE`, `ADD`, `SUBTRACT`;
- exact-width `STRING ... DELIMITED BY SIZE` where source byte widths
  add up to the target width;
- exact-width `STRING` static byte source / static byte delimiter forms
  where the prefix width can be computed before lowering, including
  chains where the generated `STRING` output feeds a later static
  `INSPECT` or `UNSTRING`;
- single-source fixed-width runtime `STRING DELIMITED BY operand`
  forms where the target width determines the required first delimiter
  position, or full-width target forms where the delimiter must be
  absent;
- multi-source fixed-width runtime `STRING DELIMITED BY operand`
  forms where every dynamic source/delimiter has known byte width and
  the generated prefix-length combination exactly fills the target;
- fixed-width runtime `STRING DELIMITED BY operand ... WITH POINTER`
  forms where the local numeric pointer is static or guarded at runtime,
  every candidate transfer width fits the target, and partial writes
  preserve a current local target byte value;
- static `STRING POINTER` forms where the pointer is a positive numeric
  `WORKING-STORAGE` item whose value is known from declaration or a
  prior static local integer assignment from `MOVE`, `COMPUTE`, `ADD`,
  or `SUBTRACT`, and partial writes preserve a static target
  prefix/suffix;
- runtime `STRING POINTER` forms where the generated contract emits a
  local assertion that the pointer is inside the valid one-based range;
  full-width writes assert pointer `1`, and partial writes reconstruct
  the target from a current local byte value with bounded conditional
  prefix/suffix preservation;
- exact-width `UNSTRING` static byte source / one static byte delimiter
  forms where split pieces exactly fit their targets, including static
  `WITH POINTER` and `TALLYING` clauses over local numeric
  `WORKING-STORAGE` fields whose pointer values are declaration-time or
  assigned from prior static local `MOVE`, `COMPUTE`, `ADD`, or
  `SUBTRACT` statements;
- runtime fixed-width `UNSTRING` forms with one fixed non-empty
  delimiter where target widths exactly determine every delimiter
  position, allowing trailing source bytes after the last declared
  target, and including static or bounded-runtime local numeric
  `WITH POINTER` plus local numeric `TALLYING` clauses;
- `MOVE CORRESPONDING`, including `WITH DISCLOSURE` into
  `LEDGER-STORAGE` groups with matching elementary fields;
- `IF` / `ELSE`;
- simple `EVALUATE`;
- `EVALUATE MATCHING` over raw Data with integer, bytes, and raw-Data
  binders plus optional `WHEN OTHER`;
- statically bounded integer `PERFORM VARYING`, including `FROM` /
  `BY` / `UNTIL` operands fed by prior local static integer assignments,
  integer condition-name predicates over statically bound owning fields,
  and valid local `SET condition-name TO TRUE` body effects;
- bounded dynamic integer `PERFORM VARYING` when `FROM`, `BY`, or
  `UNTIL` use public runtime integer data, runtime `FROM` / `BY` are
  snapshot before the loop, runtime `BY = 0` is expected to produce a
  local `PERFORM-ZERO-STEP` rejection, generated runtime `UNTIL`
  conditions may read materialized local `OCCURS` tables through
  active-aware finite selection, and body effects are local integer
  updates, valid local `SET condition-name TO TRUE`
  assignments, ledger `MOVE ... WITH DISCLOSURE` writes to ordinary
  fields or `MAP-OF` entries, local or disclosed-ledger
  `MOVE CORRESPONDING` group leaf copies, disclosed ledger `ADD` /
  `SUBTRACT` updates including `MAP-OF ... TO INTEGER`
  read-modify-write inserts and materialized local `OCCURS` key/source
  reads, deterministic Data-destructuring
  `CALL "data-constr-*"` assignments with `RETURNING` targets and
  literal field indexes, including materialized local `OCCURS` data
  operands, exact-width
  `STRING ... DELIMITED BY SIZE` local byte assignments whose target has
  a current local fallback value or deterministic no-`VALUE` local
  default, fixed-width runtime
  `STRING DELIMITED BY operand` local byte assignments whose finite
  delimiter-position combinations exactly fill the target and whose
  target has a current local fallback value or deterministic no-`VALUE`
  local default, fixed-width
  `STRING ... WITH POINTER` local byte and pointer assignments whose
  selected write widths fit the target, whose target and pointer have
  current local fallback values or deterministic no-`VALUE` local
  defaults, and whose runtime delimiter and pointer
  assertions are active-guarded, fixed-width `UNSTRING` local byte
  assignments with one fixed non-empty delimiter, optional local numeric
  `WITH POINTER`, optional local numeric `TALLYING`, current local
  target/pointer/counter fallback values or deterministic no-`VALUE`
  local defaults, trailing source bytes allowed
  after the last declared target, and active-guarded delimiter/pointer
  assertions, fixed-byte
  `INSPECT TALLYING` local counter assignments whose counter has a
  current local fallback value or deterministic no-`VALUE` local
  default,
  fixed-byte `INSPECT REPLACING` local byte assignments whose target has
  a current local fallback value or deterministic no-`VALUE` local
  default and whose search/replacement widths match, local `MOVE`,
  `SET identifier TO value`, `ADD`, `SUBTRACT`,
  and `COMPUTE` reads from materialized local `OCCURS` tables with
  active-guarded finite index selection, guarded ledger disclosure
  source reads from materialized local `OCCURS` tables, or
  `REJECT-TRANSACTION` statements lowered
  behind active guards, plus other public `DISPLAY` including
  materialized local `OCCURS` reads,
  optionally under public runtime `IF`, ordinary `EVALUATE`, or
  `EVALUATE MATCHING` branches that can also contain `EXIT PERFORM`;
  generated public `IF` and ordinary `EVALUATE` branch conditions may
  themselves read materialized local `OCCURS` tables through
  active-aware finite selection;
- statically bounded integer `PERFORM UNTIL`, including loop conditions
  seeded by prior local static integer assignments or integer
  condition-name predicates over statically bound owning fields, plus
  valid local `SET condition-name TO TRUE` body effects;
- bounded dynamic integer `PERFORM UNTIL` when `UNTIL` is public
  runtime data, generated `UNTIL` conditions may read materialized local
  `OCCURS` tables through active-aware finite selection, and body
  effects are local integer updates, valid local
  `SET condition-name TO TRUE` assignments, ledger `MOVE ... WITH
  DISCLOSURE` writes to ordinary fields or `MAP-OF`
  entries, local or disclosed-ledger `MOVE CORRESPONDING` group leaf
  copies, disclosed ledger `ADD` / `SUBTRACT` updates including
  `MAP-OF ... TO INTEGER` read-modify-write inserts and materialized
  local `OCCURS` key/source reads, deterministic
  Data-destructuring `CALL "data-constr-*"` assignments with
  `RETURNING` targets and literal field indexes, including materialized
  local `OCCURS` data operands, exact-width
  `STRING ... DELIMITED BY SIZE` local byte assignments whose target has
  a current local fallback value, fixed-width runtime
  `STRING DELIMITED BY operand` local byte assignments whose finite
  delimiter-position combinations exactly fill the target and whose
  target has a current local fallback value, fixed-width
  `STRING ... WITH POINTER` local byte and pointer assignments whose
  selected write widths fit the target, whose target and pointer have
  current local fallback values, and whose runtime delimiter and pointer
  assertions are active-guarded, fixed-width `UNSTRING` local byte
  assignments with one fixed non-empty delimiter, optional local numeric
  `WITH POINTER`, optional local numeric `TALLYING`, current local
  target/pointer/counter fallback values, trailing source bytes allowed
  after the last declared target, and active-guarded delimiter/pointer
  assertions, fixed-byte
  `INSPECT TALLYING` local counter assignments whose counter has a
  current local fallback value,
  fixed-byte `INSPECT REPLACING` local byte assignments whose target has
  a current local fallback value and whose search/replacement widths
  match, local `MOVE`, `SET identifier TO value`, `ADD`, `SUBTRACT`,
  and `COMPUTE` reads from materialized local `OCCURS` tables with
  active-guarded finite index selection, guarded ledger disclosure
  source reads from materialized local `OCCURS` tables, or
  `REJECT-TRANSACTION` statements lowered
  behind active guards, plus other public `DISPLAY` including
  materialized local `OCCURS` reads,
  optionally under public runtime `IF`, ordinary `EVALUATE`, or
  `EVALUATE MATCHING` branches that can also contain `EXIT PERFORM`;
  generated public `IF` and ordinary `EVALUATE` branch conditions may
  themselves read materialized local `OCCURS` tables through
  active-aware finite selection;
- top-level `EXIT PERFORM` in statically bounded loop bodies;
- top-level `EXIT PERFORM` in bounded dynamic loop bodies;
- simple integer `MOVE ... WITH DISCLOSURE` statements inside
  statically bounded loop bodies when the source/target are
  statically interpretable;
- statically decidable `IF` and ordinary `EVALUATE` branches inside
  statically bounded loop bodies, including branch-local integer state
  updates;
- nested `EXIT PERFORM` in statically selected `IF` or ordinary
  `EVALUATE` branches inside statically bounded loop bodies;
- nested `EXIT PERFORM` in statically selected `IF` or ordinary
  `EVALUATE` branches inside bounded dynamic loop bodies;
- nested `EXIT PERFORM` in public runtime `IF`, ordinary `EVALUATE`, or
  `EVALUATE MATCHING` branches inside bounded dynamic loop bodies;
- static fixed-byte `INSPECT TALLYING` and `INSPECT REPLACING` over
  local exact-width literals, exact literal moves, or prior exact static
  byte outputs;
- runtime fixed-byte `INSPECT TALLYING` over linkage, ledger, or
  working-storage byte fields whose widths are known from declarations;
- local materialized `OCCURS` `INSPECT TALLYING` where all elements are
  defaults, static values, or stable public runtime values;
- runtime fixed-byte `INSPECT REPLACING ALL/FIRST/LEADING` over
  linkage, ledger, or working-storage byte fields when search and
  replacement widths match;
- statically counted `SEARCH` / `SEARCH ALL` over known `OCCURS`
  tables, with index-only predicates and repeated static initializer
  table-value predicates such as `TABLE(IDX) = 7`, materialized defaults
  for no-`VALUE` local `OCCURS` declarations (`0` for numeric and
  field-element tables, empty bytes for byte tables, or `false` for
  boolean tables), explicit `SEARCH ... VARYING name` indexes as well as
  declared `INDEXED BY` and compiler-default `<table>-IDX` indexes, plus
  per-element local static updates such as
  `MOVE 13 TO TABLE(3)` and `ADD 2 TO TABLE(3)` where every searched
  occurrence has a materialized value before the `SEARCH`; generators
  may also use literal-index `MOVE` from stable public runtime operands
  such as linkage or ledger fields, and direct `WORKING-STORAGE` local
  source moves that the lowerer captures with snapshot bindings; they
  should keep witness-tainted and non-capturable local table values in
  negative cases; generators may include duplicate
  table names disambiguated by `FIELD OF GROUP(index)` qualification
  and may also reuse those literal-index static/runtime materialized
  values in `MOVE` sources, literal-index table-to-table moves,
  dynamic-index `MOVE source TO TABLE(IDX)` writes when every old slot
  is materialized and the source is static/default, stable public
  runtime, or a captured local snapshot, dynamic-index
  `ADD source TO TABLE(IDX)` and
  `SUBTRACT source FROM TABLE(IDX)` over local integer tables under the
  same materialized-slot rule,
  deterministic function-call assignments such as
  `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, TABLE(2))`, `COMPUTE`
  expressions, arithmetic source operands, `IF` / `EVALUATE`
  conditions, and dynamic-index table reads inside `SEARCH` branches
  when every occurrence is materialized;
- ledger `MAP-OF` lookup and `MOVE source TO MAP-NAME(KEY) WITH
  DISCLOSURE` writes for the BYTESTRING / INTEGER / DATA subset when
  key and value generators match the declared map types, including
  map-key and map-write source operands that read materialized local
  `OCCURS` tables through guarded finite selection;
- explicit `ADD source TO MAP-NAME(KEY) WITH DISCLOSURE` and
  `SUBTRACT source FROM MAP-NAME(KEY) WITH DISCLOSURE`
  read-modify-write updates for ledger maps whose value type is INTEGER,
  including materialized local `OCCURS` map-key/source operands;
- explicit success or rejection.

Excluded from the first generated subset:

- Cardano V3 `ScriptContext` destructuring;
- unbounded map/list iteration, non-ledger map values, and map-typed
  entry-point or witness ABI values;
- cryptographic signature builtins;
- COPY/REPLACE;
- source maps;
- paragraph control flow beyond simple bounded loops.

The generator must preserve these invariants:

- every generated identifier is declared exactly once;
- every operand is type-compatible with its destination;
- byte-vector and scalar-field values keep distinct generated types;
- hash preimages, hashes, public keys, and message fragments are
  generated as byte-vector values, not as field scalars merely because
  a backend may serialize both domains into compact byte encodings;
- cryptographic byte-vector values use `PIC X(N) USAGE IS OCTET-VECTOR`
  or `OCTET-VECTOR LENGTH N`, not bare `PIC X(N)` when the property
  oracle needs to preserve hash/preimage/public-key intent;
- `ZK-FIELD-ELEMENT` is generated only for scalar-field arithmetic
  values. It is not a more authentic spelling for a byte-vector secret
  key, digest, public key, or message fragment;
- syntactic sugar is expanded to the same canonical type the compiler
  sees, while the generator still remembers the source intent for
  diagnostics and shrinking;
- deterministic circuit intrinsics are generated as ordinary
  `FUNCTION` expressions, including inside `EXPECT` clauses;
- valid disclosure writes use source-before-target ordering:
  `MOVE source TO target WITH DISCLOSURE` or
  `DISCLOSE source TO target`;
- positive Midnight generators should prefer the canonical `MOVE source
  TO target WITH DISCLOSURE` form, reserving `DISCLOSE source TO target`
  for alias-compatibility properties and examples focused on disclosure
  syntax;
- every loop has a static bound;
- every generated program has an observable result;
- every generated Midnight ledger write either uses disclosure or is
  generated as an intentionally invalid privacy-flow case;
- overwide invalid-profile inputs are kept overwide until the target
  input adapter or proof setup classifies them as local ZK
  circuit generation errors; they must not be pre-truncated by the
  generator and must not be rewritten into contract-level rejection
  cases.

## Shrinking and Replay

Every failing property should print enough information to reproduce it:

- property name;
- random seed;
- compiler target;
- optimization level;
- minimized CABOL source;
- entry point and generated inputs;
- source span of the failing assertion or diagnostic;
- generated artifact path when artifacts were kept.
- for `MIDNIGHT-ZKIR-V1`, the kept
  `contract.midnight-artifacts.json` manifest, including the Compact
  toolchain status, `proofPlan`, `directZkirEligibility`, the
  `contract.direct-zkir-plan.json` operation graph with stable
  operation IDs, flattened `operationOrder`, flat `operationTable`,
  branch child IDs for `if` operations, expression-read edges, explicit
  value read/write edges, typed `valueFlow` entries keyed by operation
  ID, per-operation and per-expression `emitterSupport`, the per-circuit
  `emitterReadiness` summary for planned raw-emitter support, the
  per-circuit value table with roles/storage/types/constant payloads,
  stable expression IDs, `expressionOrder`, child-expression IDs, the
  expression table, structured expression nodes including
  arithmetic/comparison `binary-op` nodes, the
  `contract.direct-zkir-draft.json` draft-only instruction stream with
  topological `expressionEvaluationOrder`, expression instruction order,
  normalized expression opcodes, operation `instructionOrder`,
  normalized draft opcodes, typed value reads/writes, deterministic
  `wireTable` entries, child expression input wires, value dependency
  wires, per-instruction expression/value input wire IDs, value output
  wire IDs, aggregate input/output wire IDs, the
  `contract.direct-zkir-wire-program.json` internal emitter handoff for
  draft-ready pure circuits, plus skipped-circuit `blockedWireProgram`
  rows when a blocked draft is available, with public-input,
  ledger-read, ledger-write, witness-callback argument,
  witness-callback return, witness-storage, constant, and working wire
  groups, return wire IDs, normalized `wireOpcode` rows including typed
  `wire.host-call` and `wire.map-insert` rows for blocked proof
  circuits, and `wireValidation` fields proving supported wire opcodes
  and resolved wire references, plus `officialZkir: false` and
  `rawZkirEmitted: false`, the
  `contract.direct-zkir-encoder-input.json` normalized encoder-facing
  handoff with ordered wires, public-input, ledger-read, ledger-write,
  witness-callback argument, witness-callback return, witness-storage,
  constant, and working wire IDs/rows, return wire IDs, normalized wire
  opcodes, input/output wire IDs, expression/operation identity metadata
  for encoder-ready circuits,
  skipped-circuit `blockedEncoderInput` rows marked
  `blockedForRawEncoder: true` when a blocked wire program is available,
  typed encoder payloads for blocked `wire.host-call` and
  `wire.map-insert` rows, plus `encoderInputValidation`, `readyForRawEncoder`,
  `officialZkir: false`, and `rawZkirEmitted: false`, the
  `contract.direct-zkir-raw-preview.json` experimental raw-preview
  artifact with `rawPreviewEmitted`, `rawPreviewCircuits`, and
  deterministic preview text plus `rawPreviewValidation`,
  `rawPreviewPath`, `rawPreviewMapPath`, `rawPreviewProgramPath`,
  top-level `rawPreviewFiles`, top-level `rawPreviewMapFiles`,
  top-level `rawPreviewProgramFiles`, `rawPreviewProgram`,
  `rawPreviewProgramValidation`, top-level `rawPreviewProgramComplete`,
  `rawPreviewNonEmpty`, `rawPreviewByteLength`, `rawPreviewDigest`, and
  `digestAlgorithm` for encoder-ready pure circuits, plus skipped-row
  `blockedRawPreview` diagnostics marked `blockedForRawPreview: true`
  when a blocked encoder input can be previewed without sidecar emission,
  while still keeping `officialZkir: false` and `rawZkirEmitted: false`; the validation
  metadata records expected instruction counts, emitted row counts,
  required-field completeness, line-number alignment, encoder-payload
  presence, payload-summary presence, and any missing program fields so
  replay can distinguish malformed structured preview output from a
  reference-tool mismatch; when artifacts are kept, encoder-ready pure
  circuits also keep the matching
  `direct-zkir/raw-preview/<circuit>.zkir.preview` sidecar, the
  `direct-zkir/raw-preview/<circuit>.zkir.preview.map.json` line-map
  sidecar, the
  `direct-zkir/raw-preview/<circuit>.zkir.preview.program.json`
  structured-program sidecar, and the manifest's
  `directZkirRawPreviewFileStatus` rows, the
  `contract.direct-zkir-raw-encoder.json` experimental raw-encoder
  handoff with `rawEncoderValidation`, `rawEncoderFiles`,
  `rawEncoderCircuits`, and per-circuit `rawEncoderProgram` rows whose
  canonical opcodes include `encode.expr.persistent-hash`,
  `encode.expr.length-property`, `encode.expr.includes-call`,
  `encode.expr.index-access`, blocked `encode.expr.function-call`,
  `encode.assign`, and `encode.return`,
  plus skipped-row `blockedRawEncoder` diagnostics marked
  `blockedForRawEncoder: true`
  when a blocked raw preview can be encoded without sidecar emission, plus matching
  `direct-zkir/raw-encoder/<circuit>.zkir.encoder.json` sidecars and
  manifest `directZkirRawEncoderFileStatus` rows, the
  `contract.direct-zkir-raw-text.json` experimental raw-text candidate
  with `rawTextCandidateValidation`, `rawTextCandidateFiles`,
  `rawTextCandidateCircuits`, per-circuit text, line/byte counts, md5
  digest metadata, source raw-encoder validation, and source
  `rawEncoderProgram` rows, plus skipped-row
  `blockedRawTextCandidate` diagnostics marked
  `blockedForRawTextCandidate: true` when a blocked raw encoder can be
  rendered without sidecar emission, plus matching
  `direct-zkir/raw-text/<circuit>.zkir.candidate` sidecars and manifest
  `directZkirRawTextCandidateFileStatus` rows while still keeping
  `officialZkir: false` and `rawZkirEmitted: false`, the
  `contract.direct-zkir-raw-artifact.json` final experimental
  direct-emitter handoff with `directRawArtifactValidation`,
  `directRawArtifactFiles`, `directRawArtifactMapFiles`,
  `directRawArtifactCircuits`, source line mappings, and skipped-row
  `blockedDirectRawArtifact` diagnostics marked
  `blockedForDirectRawArtifact: true` when a blocked raw-text candidate
  can be packaged without sidecar emission, the
  `contract.direct-zkir-comparison.json` reference-comparison handoff
  with waiting / ready runtime-reference states for pure circuits and
  waiting / ready ZKIR-reference states for proof circuits, including
  the comparison-level `directWireProgram`, `directEncoderInput`,
  `directRawPreview`, `directRawEncoder`, `directRawTextCandidate`,
  `directRawPreviewSidecar`, `directRawPreviewMapSidecar`,
  `directRawPreviewProgramSidecar`, `directRawEncoderSidecar`,
  `directRawTextCandidateSidecar`,
  `comparisonKind`, `directArtifactKind`, `managedReferenceKind`,
  `requiredForProof`, `byteComparisonAvailable`,
  `runtimeComparisonAvailable`,
  `directRawArtifactDigestForComparison`,
  `managedTextZkirDigestForComparison`, and
  `directRawArtifactMatchesManagedTextZkir`, row-level
  `comparisonResult`, and top-level `comparisonSummary` match/mismatch
  counts, plus the manifest-level `directZkirComparisonStatus` summary
  that carries the same high-level status and condensed per-circuit
  results for property replay,
  top-level `rawPreviewFiles`, top-level `rawPreviewMapFiles`,
  top-level `rawPreviewProgramFiles`, top-level `rawEncoderFiles`,
  top-level `rawTextCandidateFiles`, `rawPreviewReady`,
  `rawEncoderReady`, `rawTextCandidateReady`,
  `blockedRawTextCandidateAvailable` and skipped-row
  `directRawTextCandidate` diagnostics,
  `blockedDirectRawArtifactAvailable` and skipped-row
  `directRawArtifact` diagnostics,
  `blocked-by-wire-unsupported-opcodes`,
  `blocked-by-wire-unresolved-references`, or
  `blocked-by-wire-unsupported-opcodes-and-unresolved-references` states
  when the internal wire program is not encoder-ready for one of those
  known validation buckets, with `blocked-by-wire-validation` retained
  only for unclassified validation failures, and
  `blocked-by-raw-preview-readiness` state when the encoder input cannot
  produce deterministic preview text, and
  `blocked-by-raw-encoder-readiness` state when preview rows cannot be
  canonicalized for the raw encoder, and
  `blocked-by-raw-text-candidate-readiness` state when encoder rows
  cannot be rendered into the deterministic text candidate, and
  generated `compiler/`, `contract/`, `zkir/`, and `keys/` file lists
  plus `proofArtifactStatus` entries for each proof-requiring circuit.
  Artifact status rows include `present`, `byteLength`, `nonEmpty`,
  `contentDigest`, and `digestAlgorithm`, so a replay can confirm it is
  using the same Compact-managed reference bytes instead of only the
  same paths. The current digest algorithm is `md5` from OCaml's
  standard `Digest` module and is used as a reproducibility fingerprint,
  not a proof-system security boundary. The
  `contract.proof-artifacts.json` proof-runner index keeps the compact
  view of `proofCircuits`, `proofPlan`, `proofArtifactStatus`,
  generated artifacts, toolchain status, `directZkirBoundaryArtifact`,
  and embedded `directZkirBoundary` proof-boundary metadata.

Environment controls:

- `CABOL_PROP_SEED=<seed>` replays one seed;
- `CABOL_PROP_KEEP=1` keeps generated sources and artifacts;
- `CABOL_PROP_LONG=1` enables slow tests;
- `CABOL_PROP_TOOLING=1` requires optional external tools instead of
  skipping their checks.
- `CABOL_MIDNIGHT_COMPACT=<path>` pins a `compact`-style command for
  Midnight property runs that should produce ZKIR/key artifacts;
- `CABOL_MIDNIGHT_COMPACTC=<path>` pins a `compactc`-style command;
- `CABOL_MIDNIGHT_SKIP_COMPACT=1` forces Compact/ZKIR generation to be
  skipped while still keeping generated CABOL, Midnight IR, Compact
  source, diagnostics, and the artifact manifest.

Shrinkers should preserve well-typedness:

- delete statements when their outputs are unused;
- replace binary expressions by operands;
- shrink numeric literals toward `0`, `1`, and `-1`;
- shrink byte vectors by reducing changed bytes toward zero;
- remove unused declarations after statement shrinking;
- shrink property scenarios before shrinking the contract body.

## Target-Aware Profiles

### Shared Pure Profile

This profile contains source constructs with the same meaning under
Cardano and Midnight:

- fixed-width scalar data;
- deterministic intrinsic functions;
- arithmetic and comparison;
- bounded control flow;
- explicit failure codes.

The shared pure profile supports cross-target equivalence testing.

### Cardano Profile

This profile uses `COMPILER-TARGET. CARDANO-UPLC-V3.` and may generate:

- Plutus V3 script purposes;
- Cardano linkage records;
- `VALIDATE`, `ASSERT`, `SELECT`, and UPLC-backed `FUNCTION` calls;
- `pluc` input scenarios.

### Midnight Profile

This profile uses `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` and may generate:

- `LEDGER-STORAGE SECTION`;
- `WITNESS-STORAGE SECTION`;
- `ENTRY-POINT` definitions;
- witness callback scenarios;
- direct deterministic Data-destructuring calls such as
  `CALL "data-constr-tag"` and `CALL "data-constr-field-int"`;
- `EVALUATE MATCHING` constructor dispatch;
- public `LINKAGE OCCURS` vector arguments plus `LENGTH OF`,
  `CONTAINS` / `IN` membership checks, and guarded `NAME(index)` reads;
- `MOVE ... WITH DISCLOSURE`;
- rejected privacy-flow programs for negative testing.

### Invalid Profiles

Invalid generators should deliberately produce:

- missing or unknown `COMPILER-TARGET`;
- Cardano-only constructs under `MIDNIGHT-ZKIR-V1`, including
  `VALIDATE`, Cardano `ASSERT`, legacy Cardano `REJECT`, and
  `INSPECT ... FOR ANY ASSET` cases that should report
  `MIDNIGHT-TARGET-001`;
- Midnight-only constructs under `CARDANO-UPLC-V3`;
- old draft Midnight forms such as `CALL "PERSISTENT-HASH"`,
  `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY`, and
  `DISCLOSE target FROM source`;
- any positive-profile generated contract that uses
  `CALL "PERSISTENT-HASH"` for deterministic hashing or
  `DISCLOSE target FROM source` for ledger disclosure, or that fetches a
  witness value through an implicit `USING` output instead of
  `RETURNING`. Those forms are invalid fixtures, not alternate styles;
- witness callbacks whose `RETURNING` target is in `LEDGER-STORAGE`;
  positive-profile generators must return into `WITNESS-STORAGE` or
  `WORKING-STORAGE` first and use explicit disclosure for the ledger
  write;
- `ENTRY-POINT ... USING` names that are undeclared or declared outside
  `LINKAGE SECTION`; positive-profile generators must not promote
  `WORKING-STORAGE`, `LEDGER-STORAGE`, or `WITNESS-STORAGE` items into
  public entry arguments;
- malformed public `LINKAGE OCCURS` vector inputs, including non-vector
  supplied values, wrong occurrence counts, and elements whose width or
  kind does not match the declared element type. These are local
  `input-adapter` diagnostics, not contract rejections;
- out-of-range public indexes for otherwise well-typed `LINKAGE OCCURS`
  vector reads. These should expect the generated `OCCURS-INDEX-RANGE`
  guard/rejection path, not an adapter shape failure and not a
  materialized local-table `OCCURS` diagnostic;
- byte-vector and field-element sugar conflated in the same
  declaration, including fixtures that falsely expand
  `OCTET-VECTOR LENGTH N` to `PIC 9(78) USAGE IS COMPUTATIONAL-X`;
- misspelled sugar such as `OCTET-ECTOR LENGTH N`, which may receive a
  parser suggestion but must not be accepted as another alias;
- `COMPUTE`, `ADD`, or `SUBTRACT` statements with `ON SIZE ERROR` or
  `NOT ON SIZE ERROR` clauses under `MIDNIGHT-ZKIR-V1`, which should
  report `MIDNIGHT-ARITH-001`; positive Midnight arithmetic generators
  should emit handler-free arithmetic plus explicit `IF` /
  `REJECT-TRANSACTION CODE` checks when they need checked failure
  behavior;
- `STRING` width mismatches, non-byte sources, direct ledger targets,
  unknown-width delimiter scans, runtime delimiter combinations that
  cannot exactly fill the target when no `STRING POINTER` is present,
  pointer-combined runtime delimiter widths that cannot fit the target,
  partial runtime/non-static pointer writes whose target has neither a
  current local byte value nor a deterministic no-`VALUE` local default,
  and bounded-dynamic-loop runtime delimiter or
  pointer forms whose finite prefix/write combinations cannot fit the
  target or whose target/pointer has no current or deterministic default
  local fallback value
  under `MIDNIGHT-ZKIR-V1`;
- `UNSTRING` target-count mismatches, width mismatches, non-byte
  targets, unknown-width runtime scans, runtime/nonlocal pointer values
  outside the bounded fixed-width subset, nonlocal pointer or tallying
  fields, bounded-dynamic-loop `UNSTRING` target/pointer/counter fields
  without current or deterministic default local fallback values, or
  direct ledger targets under `MIDNIGHT-ZKIR-V1`;
- Cardano `INSPECT ... FOR ANY ASSET` forms under
  `MIDNIGHT-ZKIR-V1`, unknown-width or non-byte `INSPECT`
  targets/needles/search/replacement operands, and
  `INSPECT REPLACING` forms that would change target width under
  `MIDNIGHT-ZKIR-V1`, including cases that try to treat ledger
  initializers or linkage inputs as compile-time constants;
- `PERFORM VARYING` forms with private or non-integer runtime `FROM` /
  `BY`, private runtime `UNTIL`, unsupported dynamic-loop body effects
  beyond public runtime `IF`, ordinary `EVALUATE`, or
  `EVALUATE MATCHING` branches containing guarded ledger disclosure,
  disclosed ledger arithmetic updates, local integer updates, valid
  local `SET condition-name TO TRUE` assignments, local or
  disclosed-ledger `MOVE CORRESPONDING` group expansion, public
  `DISPLAY` including materialized local `OCCURS` reads, local `MOVE`,
  `SET`, `ADD`, `SUBTRACT`, and `COMPUTE` reads plus guarded ledger
  disclosure source reads from materialized local `OCCURS` tables,
  deterministic
  Data-destructuring
  `CALL "data-constr-*"` assignments with `RETURNING` targets and
  literal field indexes, including materialized local `OCCURS` data
  operands, exact-width
  `STRING ... DELIMITED BY SIZE` local byte assignments with current
  local fallback values or deterministic no-`VALUE` local defaults,
  fixed-byte `INSPECT TALLYING` local counter assignments with current
  local fallback values or deterministic no-`VALUE` local defaults,
  fixed-byte `INSPECT REPLACING` local byte assignments with current
  local fallback values or deterministic no-`VALUE` local defaults and
  matching search/replacement widths, active-guarded
  `REJECT-TRANSACTION`, or `EXIT PERFORM`,
  private/unsupported runtime-controlled exit branches,
  or static non-termination under `MIDNIGHT-ZKIR-V1`;
- `PERFORM UNTIL` forms with private runtime conditions, unsupported
  dynamic-loop body effects beyond public runtime `IF`, ordinary
  `EVALUATE`, or `EVALUATE MATCHING` branches containing guarded ledger
  disclosure, disclosed ledger arithmetic updates, local integer updates,
  valid local `SET condition-name TO TRUE` assignments, local or
  disclosed-ledger `MOVE CORRESPONDING` group expansion, public
  `DISPLAY` including materialized local `OCCURS` reads, local `MOVE`,
  `SET`, `ADD`, `SUBTRACT`, and `COMPUTE` reads plus guarded ledger
  disclosure source reads from materialized local `OCCURS` tables,
  deterministic
  Data-destructuring
  `CALL "data-constr-*"` assignments with `RETURNING` targets and
  literal field indexes, including materialized local `OCCURS` data
  operands, exact-width
  `STRING ... DELIMITED BY SIZE` local byte assignments with current
  local fallback values or deterministic no-`VALUE` local defaults,
  fixed-byte `INSPECT TALLYING` local counter assignments with current
  local fallback values or deterministic no-`VALUE` local defaults,
  fixed-byte `INSPECT REPLACING` local byte assignments with current
  local fallback values or deterministic no-`VALUE` local defaults and
  matching search/replacement widths, active-guarded
  `REJECT-TRANSACTION`, or `EXIT PERFORM`,
  private/unsupported runtime-controlled exit branches,
  or static non-termination under `MIDNIGHT-ZKIR-V1`;
- `PERFORM VARYING key, value IN MAP` under `MIDNIGHT-ZKIR-V1`, which
  should report `MIDNIGHT-MAP-004` until map-entry materialization is
  specified;
- standalone `EXIT PERFORM` outside loop bodies, which should report
  `MIDNIGHT-PERFORM-009`, and nested `EXIT PERFORM` forms whose
  controlling branch is neither statically
  decidable nor a public runtime `IF`, ordinary `EVALUATE`, or
  `EVALUATE MATCHING` in a bounded dynamic loop under
  `MIDNIGHT-ZKIR-V1`;
- malformed `MAP-OF` declarations, bad lookup/write key types,
  map-write value type mismatches, map writes without disclosure, bare
  arithmetic map updates without disclosure, and arithmetic map updates
  over non-INTEGER map values under `MIDNIGHT-ZKIR-V1`;
- `SEARCH` over tables without a known `OCCURS` count, table-value
  predicates without exact repeated, default, per-element static, stable
  public runtime, or captured local snapshot materialized values, and
  dynamic table-value array predicates/source reads/conditions when the
  table cannot be represented as a finite materialized value set;
- bounded dynamic-loop `MOVE`, `ADD`, `SUBTRACT`, `COMPUTE`,
  `MOVE ... WITH DISCLOSURE`, disclosed `ADD` / `SUBTRACT`, or
  `DISPLAY` reads from `OCCURS` tables whose occurrence values cannot be
  represented as a finite materialized value set;
- malformed direct Data-destructuring calls under `MIDNIGHT-ZKIR-V1`,
  including missing `RETURNING`, wrong arity, dynamic field indexes, and
  negative field indexes, or `OCCURS` data operands whose values cannot
  be represented as a finite materialized value set;
- witness-tainted values moved to ledger state without disclosure;
- witness-tainted `IF`, `EVALUATE`, or `SEARCH` conditions that guard
  ledger writes or public `GOBACK RETURNING` results;
- direct `GOBACK RETURNING` of witness-tainted values;
- `DISPLAY` of witness-tainted values;
- oversized literals and runtime inputs for fixed-width fields.

Valid generators should also cover witness-tainted conditions guarding
literal `REJECT-TRANSACTION` statements. Those are contract-level
assertions, not privacy leaks, provided the rejection code and reason are
public literals.

## Source-Level Property Syntax

Property declarations live under `VERIFICATION DIVISION`:

```cobol
       VERIFICATION DIVISION.
       PROPERTY-TESTING SECTION.

       PROPERTY NAME.
           GENERATE X AS PIC 9(4).
           INITIAL LEDGER SOME-FIELD FROM VALUE 0.
           WITNESS SECRET-KEY FROM X.
           RUN ENTRY-POINT SOME-CIRCUIT USING X.
           EXPECT ACCEPTS.
       END-PROPERTY.
```

Design rules:

- property declarations are ignored by normal `compile`;
- property declarations are consumed by property-test commands;
- property names must be stable and unique per contract;
- generators must be typed;
- `EXPECT REJECTS CODE "..."` matches structured reject codes, not
  free-form reason strings;
- `EXPECT INPUT-ERROR CODE "..." PHASE "..."` matches local scenario,
  witness, or circuit-input generation diagnostics before contract
  execution. The phase is required for local input errors so adapter
  failures, proof-setup failures, contract rejections, and verifier
  failures cannot collapse into one generic "rejected" result;
- `FUNCTION` calls in `EXPECT` clauses must be deterministic and
  side-effect free.

Illustrative Midnight property shape:

```cobol
       PROPERTY POST-DISCLOSES-AUTHOR-COMMITMENT.
           GENERATE SK AS OCTET-VECTOR LENGTH 32.
           GENERATE MSG AS PIC X(64).
           INITIAL LEDGER BOARD-STATUS FROM VALUE 0.
           WITNESS SECRET-KEY FROM SK.
           RUN ENTRY-POINT POST-MESSAGE USING MSG.
           EXPECT ACCEPTS.
           EXPECT LEDGER AUTHOR-PUBLIC-KEY
               EQUAL TO FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK).
       END-PROPERTY.

       PROPERTY POST-FAILS-OVERWIDE-MESSAGE-INPUT.
           GENERATE SK AS OCTET-VECTOR LENGTH 32.
      *    MSG is a generated scenario value, not a linkage field.
      *    It is intentionally wider than PASSING-MESSAGE PIC X(64).
           GENERATE MSG AS PIC X(100).
           INITIAL LEDGER BOARD-STATUS FROM VALUE 0.
           WITNESS SECRET-KEY FROM SK.
           RUN ENTRY-POINT POST-MESSAGE USING MSG.
           EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001"
               PHASE "input-adapter".
       END-PROPERTY.
```

The second property intentionally does not use `EXPECT REJECTS`. A
message wider than `PASSING-MESSAGE PIC X(64)` is rejected by the local
entry-point input adapter before the CABOL procedure runs, so no
`REJECT-TRANSACTION` branch is involved. A shrinker may reduce the
100-byte generated message to the minimal still-failing 65-byte message,
but it must preserve the local `input-adapter` phase and must not replay
the accepted 64-byte prefix.

The `INITIAL LEDGER ... FROM ...` and `WITNESS ... FROM ...` clauses are
property-scenario setup syntax. Their `FROM` operand is an ordinary
CABOL expression, so `INITIAL LEDGER AUTHOR-PUBLIC-KEY FROM FUNCTION
PERSISTENT-HASH(...)` is valid property setup. This does not relax the
executable disclosure rule: contract code still uses `MOVE source TO
target WITH DISCLOSURE` or `DISCLOSE source TO target`, and
`DISCLOSE target FROM source` remains an invalid-profile fixture.

This distinction is part of the property contract: generators must model
hashing, disclosure, and fixed-width failures exactly as the source
language does. `FUNCTION PERSISTENT-HASH(...)` is an ordinary
COBOL-85-style expression in both executable code and `EXPECT` clauses.
`CALL "PERSISTENT-HASH"` and `DISCLOSE target FROM source` belong only
in invalid-profile fixtures. Overwide inputs should shrink to the
smallest still-overwide value and remain phase-qualified
`EXPECT INPUT-ERROR` cases, not be truncated into successful inputs or
rewritten as `EXPECT REJECTS`.

## Intrinsics and Calls

Use COBOL-85 style intrinsic functions for deterministic computation:

```cobol
MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.
```

`PERSISTENT-HASH` is intentionally an intrinsic `FUNCTION`, not
`CALL "PERSISTENT-HASH"`. The property oracle can evaluate deterministic
functions directly, shrink them as pure expressions, and compare their
results across targets. Modeling the hash as a host call would obscure
that purity and force every property scenario to bind a fake callback.

Generated properties must not produce this older sketch form:

```cobol-invalid
CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY
    RETURNING DERIVED-KEY.
```

For `MIDNIGHT-ZKIR-V1`, that is a target error. The generator should
emit the `FUNCTION` spelling, and invalid-profile tests may deliberately
emit the `CALL` spelling only when expecting the corresponding
diagnostic.

Use `CALL` for effectful or host-provided operations:

```cobol
CALL "GET-LOCAL-WITNESS"
    RETURNING SECRET-KEY.
```

This distinction matters for properties. Intrinsic `FUNCTION` calls can
be evaluated by the oracle. Host `CALL`s require a scenario binding.
There should be no separate property-only spelling for deterministic
intrinsics; `EXPECT ... EQUAL TO FUNCTION PERSISTENT-HASH(...)` and
procedure `MOVE FUNCTION PERSISTENT-HASH(...) TO ...` are the same
expression grammar. The `EXPECT` form is valid because CABOL adopts
COBOL-85 style intrinsic functions, not because the property language
has a special hash assertion syntax.

The Data-destructuring CALL family is deterministic even though it uses
the historical CABOL `CALL` surface:

```cobol
CALL "data-constr-tag" USING RAW-DATUM
    RETURNING CONSTR-TAG.
CALL "data-constr-field-int" USING RAW-DATUM 0
    RETURNING FIELD-NUM.
```

Property generators may emit these calls directly when testing the
lower-level Data accessor surface, or emit `EVALUATE MATCHING` when the
property is about constructor dispatch. The oracle must treat
`data-constr-tag`, `data-constr-field-int`, `data-constr-field-bytes`,
and `data-constr-field-data` as pure deterministic operations, not as
host witness callbacks. Invalid-profile generators should cover the
strict Midnight requirements: every call needs `RETURNING`, and field
indexes must be literal non-negative integers.

The same deterministic CALL family may appear inside bounded dynamic
`PERFORM VARYING` or `PERFORM UNTIL` bodies. In that position, valid
calls lower as active-guarded local assignments. Property generators
must still avoid treating arbitrary `CALL`s as loop-safe: witness and
host callbacks remain unsupported dynamic-loop effects unless a future
backend model defines active-guarded callback semantics.

Generator conformance rule: deterministic Midnight intrinsics use the
same expression grammar in properties and contracts. The generator may
emit `FUNCTION PERSISTENT-HASH(...)` anywhere an expression is valid,
including after `EQUAL TO` in an `EXPECT` clause and as the source of a
procedure `MOVE`. It must not synthesize a host callback for that hash
or rewrite property expectations into `CALL "PERSISTENT-HASH"` fixtures
except in an explicit invalid-profile case.

Initial property-oracle signature:

| Intrinsic | Oracle treatment | Generated type |
| --- | --- | --- |
| `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)` | pure deterministic expression, evaluated without witness callback plumbing | `OCTET-VECTOR LENGTH 32` |

The property oracle should model this as CABOL expression syntax, not as
a Compact spelling pasted into properties. The Midnight backend may pack
the arguments into the single typed value expected by Compact's
`persistentHash<T>(value)`, but the generated CABOL source remains
`FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)`. Replays and
shrinks must preserve that expression category.

This is also the shrinker rule: a failing property may simplify the
arguments to the intrinsic, but it must keep the source as a
`FUNCTION PERSISTENT-HASH(...)` expression. Rewriting it to a `CALL`
would change the source category from pure expression to host operation
and produce the wrong diagnostic.

## Type Sugar in Generated Sources

Generated CABOL should use canonical PIC/USAGE forms when a test is
about type checking, and may use sugar when the test is about ordinary
contract behavior. The sugar must expand exactly:

| Generated spelling | Canonical form | Generator invariant |
| --- | --- | --- |
| `OCTET-VECTOR LENGTH N` | `PIC X(N) USAGE IS OCTET-VECTOR` | generated value has exactly `N` bytes |
| `ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | generated decimal value is in the pinned Compact v1 Field range |
| `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | generated decimal value is in the pinned Compact v1 Field range |

The generator should model declarations in the same two-layer form as
the compiler: `PIC` shape plus `USAGE` interpretation. Syntactic sugar
is an authoring convenience that expands into those layers before type
checking. It is not a third runtime type and it is not a backend
coercion.

Generator typing is role-first. It should decide "byte-vector hash
preimage" or "field scalar" before choosing a spelling. The fact that a
byte preimage is commonly 32 bytes and a field scalar may occupy a
similar backend-sized representation is not a license to render the
preimage as `PIC 9(78) USAGE IS COMPUTATIONAL-X`. `COMPUTATIONAL-X`
means scalar-field arithmetic in the current design; it does not mark a
value as private, secret, witness-owned, or generally ZK-flavored.

This is the PIC-first compromise for Midnight sources. Authors can write
`OCTET-VECTOR LENGTH 32` or `ZK-FIELD-ELEMENT` instead of the fully
spelled-out PIC/USAGE form, but the expansion is still source typing:
octet-vector sugar fills in byte storage, field-element sugar fills in
scalar storage. The property framework must preserve that distinction in
its typed model before it ever pretty-prints a `.cabol` counterexample.

The generated model should therefore store both facts explicitly: the
canonical post-desugaring PIC/USAGE type and the source spelling that
produced it. The canonical type drives checking and oracle execution; the
source spelling lets replayed counterexamples preserve the author's
intent and lets diagnostics point at the sugar that caused confusion.

The generator must not treat `OCTET-VECTOR LENGTH 32` as a field
element. A byte vector and a field scalar have different shrinking,
range-checking, and equality semantics even when both are commonly
serialized as 32 bytes.

This is not only a CABOL convention. Compact's `Bytes<N>` and `Field`
are distinct source types, and the standard `persistentHash<T>` returns
`Bytes<32>`. A property that needs a field value derived from bytes must
generate an explicit conversion once CABOL defines one; it must not
obtain that field value by printing the byte vector as
`PIC 9(78) USAGE IS COMPUTATIONAL-X` or `ZK-FIELD-ELEMENT`.

When the generator emits `USAGE IS OCTET-VECTOR`, the surrounding `PIC`
must be byte-shaped: `PIC X(N)` or `PIC X`. Numeric PIC shapes and
missing-PIC usage-only forms must stay in the invalid-profile corpus and
expect `MIDNIGHT-TYPE-005`.

Bare `PIC X(32)` is not a field element either. It is ordinary
fixed-width byte/text storage. When a generated value is a hash
preimage, digest, public key, or Compact byte-vector ABI value, the
generator should attach `USAGE IS OCTET-VECTOR` or emit
`OCTET-VECTOR LENGTH 32` so the source intent survives parsing,
shrinking, replay, and diagnostics.

The generator must also not use this false expansion. This line is an
invalid rule for negative tests, not a permissible desugaring:

```text
INVALID: do not map OCTET-VECTOR LENGTH 32 to PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

If the generated value is a byte preimage, digest, public key, or
message fragment, generate the byte-vector form. If it is a backend
field scalar, generate `ZK-FIELD-ELEMENT`, the canonical
`PIC 9(78) USAGE IS COMPUTATIONAL-X` form, or the usage alias
`PIC 9(78) USAGE IS ZK-FIELD-ELEMENT`.

For the bulletin-board examples, generated secrets are byte-vector hash
preimages:

```cobol
GENERATE SK AS OCTET-VECTOR LENGTH 32.
```

The corresponding storage declaration is byte storage:

```cobol
05 SECRET-KEY OCTET-VECTOR LENGTH 32.
```

After desugaring, the generated model must treat that as
`PIC X(32) USAGE IS OCTET-VECTOR`, not as
`PIC 9(78) USAGE IS COMPUTATIONAL-X`. The latter is valid only when the
generated value is semantically a scalar field element.

The generator should use `ZK-FIELD-ELEMENT` only for values that are
semantically scalar field elements. It should not "upgrade" a byte-vector
secret to `PIC 9(78) USAGE IS COMPUTATIONAL-X` just because both can be
represented in roughly 32 bytes.

Rejected generator assumption:

```text
OCTET-VECTOR LENGTH 32  ==  ZK-FIELD-ELEMENT
```

That equivalence is false. `OCTET-VECTOR LENGTH 32` shrinks as bytes and
is checked for exact length. `ZK-FIELD-ELEMENT` shrinks as a scalar and
is checked as a decimal string against the pinned Compact v1 field
maximum.

When the generator emits `USAGE IS ZK-FIELD-ELEMENT`, the surrounding
`PIC` must still be numeric and field-sized: exactly `PIC 9(78)`.
`PIC X(32) USAGE IS ZK-FIELD-ELEMENT` and wrong-width numeric forms such
as `PIC 9(32) USAGE IS COMPUTATIONAL-X` must stay in the invalid-profile
corpus and expect `MIDNIGHT-TYPE-004`. The invalid mixed spelling below
must also stay in the invalid-profile corpus because it combines byte
transport and scalar arithmetic without an explicit conversion.

Generator conformance tests should guard against both accidental
conflations. First, scalar-field storage is legal but semantically wrong
for a hash preimage:

```cobol
      * Wrong for a hash preimage: this is scalar-field storage.
05 SECRET-KEY PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

Second, mixed byte-vector/scalar storage is invalid in v1 and belongs
only in invalid-profile fixtures:

```cobol-invalid
      * Deferred/rejected in v1: byte transport and scalar arithmetic
      * need an explicit conversion, not a combined declaration.
05 SECRET-KEY OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.
```

The first form is legal for scalar-field values, but wrong for the
bulletin-board `SECRET-KEY` because that value is a byte preimage. The
second form is deferred until CABOL specifies explicit bytes-to-field
conversion semantics.

Property reports should keep that distinction visible. A minimized
counterexample may say "role mismatch: hash preimage rendered as scalar"
for the first form, but it should reserve parser/type diagnostics for
the second form. That keeps legal scalar-field programs from being
confused with invalid mixed byte/scalar declarations.

The oracle should mirror the compiler's diagnostic boundary. A generated
`PIC 9(78) USAGE IS COMPUTATIONAL-X` field is legal scalar storage, so a
failure caused by passing it to `FUNCTION PERSISTENT-HASH(...)` is a
byte/scalar domain mismatch at the intrinsic expression or assignment.
The invalid mixed spelling
`OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT` fails earlier, at the
declaration. Shrinking must not move a counterexample from one class to
the other just because both examples mention a 32-byte-looking value.

The generator should therefore track the canonical type after desugaring
and the source-level intent that produced it. `OCTET-VECTOR LENGTH 32`
and `ZK-FIELD-ELEMENT` may both have compact encodings in backend
artifacts, but they do not share generators, range checks, or shrinkers.
Shrinking a 32-byte preimage by interpreting it as a scalar field element
is a property-test bug, not an optimization.

Canonicalization rule for generated models:

```text
OCTET-VECTOR LENGTH N  =>  PIC X(N) USAGE IS OCTET-VECTOR
ZK-FIELD-ELEMENT       =>  PIC 9(78) USAGE IS COMPUTATIONAL-X
```

The first rule is byte storage. The second rule is scalar-field storage.
They are not two spellings for the same generated domain.

## Disclosure Forms in Generated Sources

Generated positive examples should use the canonical COBOL movement
form:

```cobol
MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
```

The accepted alias is:

```cobol
DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE.
```

Generated positive examples must not use the older draft ordering:

```cobol-invalid
DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.
```

Invalid-profile properties may generate that form only when the expected
result is a parser or target diagnostic. The property shrinker should
preserve the source-before-target order for valid disclosure moves so a
shrunk counterexample does not become invalid syntax by accident.

The disclosure alias is source sugar only. After parsing, both valid
forms should test the same checked disclosure assignment; no property
should expect different behavior from `MOVE source TO target WITH
DISCLOSURE` and `DISCLOSE source TO target`.

For valid generated sources, both disclosure spellings normalize to the
same model node:

```text
DisclosureMove(source, target)
```

The invalid `DISCLOSE target FROM source` form must remain an invalid
profile case. The shrinker must not "repair" it by swapping operands,
because that loses the diagnostic being tested.

## Fixed-Width and Truncation Policy

Target-boundary values must not be silently truncated. For
`MIDNIGHT-ZKIR-V1`, oversized entry-point arguments and witness values
are local ZK circuit generation failures before circuit execution:
entry-point arguments fail in the `input-adapter` phase, while witness
values fail in `proof-setup`. No proof is created, no transaction is
submitted, and no contract-level `REJECT-TRANSACTION` branch runs.
`PIC X(N)` boundary width is checked after source encoding against the
lowered ABI byte width. Property fixtures may use ASCII strings to make
character and byte counts line up, but the generator and shrinker must
track the encoded byte count because that is what the adapter rejects.
The property model must not treat this as a `.cabol` runtime `MOVE`,
assignment, or `ON SIZE ERROR` situation. The original generated payload
is the adapter input, and the adapter either accepts it exactly under the
lowered ABI or returns the phase-qualified diagnostic.
In user-facing terms this may be reported as a local ZK circuit
generation error, but replay metadata must still say which local phase
failed: `input-adapter` for public entry arguments and ledger snapshots,
or `proof-setup` for witness callback returns.
The current Midnight input-adapter module exposes this distinction with
phase-aware validation entry points: entry arguments and ledger snapshots
are returned as `input-adapter` diagnostics, while witness callback
returns are returned as `proof-setup` diagnostics. Plain diagnostic
helpers remain a compatibility projection for compiler callers that do
not need replay phases.
Cardano profiles may opt into the same checked-assignment property, but
the Midnight ZK boundary is the mandatory v1 rule.

For generated properties:

- a compile-time literal wider than its declared field is a compile
  error;
- a positive-profile generated scenario input must fit its declared
  field exactly, or fit the field's declared max-width/padding policy
  when that policy is explicit in the lowered ABI;
- an invalid-profile generated scenario input may deliberately be wider
  than its declared entry-point field, but it must be preserved as an
  overwide value and classified as a local ZK circuit generation
  diagnostic in the `input-adapter` phase, never silently truncated by
  the generator and never reclassified as a contract rejection;
- invalid-profile generated scenario inputs may deliberately duplicate
  an entry-point argument or ledger snapshot field, including normalized
  aliases such as `PASSING-MESSAGE` and `passing_message`. These are
  `MIDNIGHT-INPUT-004` local input-adapter diagnostics; generators and
  shrinkers must not hide the defect by keeping only the first or last
  value;
- generated ledger snapshots may also duplicate a `MAP-OF` key in the
  invalid profile. This is the same `MIDNIGHT-INPUT-004`
  input-adapter class; shrinkers should minimize the duplicated entries
  without printing or depending on private key payloads;
- for `MIDNIGHT-ZKIR-V1`, an external entry-point argument wider than
  the declared field is an `input-adapter` error before proof
  construction, while an overwide witness value is a `proof-setup`
  error;
- `OCTET-VECTOR LENGTH N` requires exact length unless an explicit
  padding or truncation intrinsic is used;
- `PIC X(N)` may accept shorter values only where the lowered ABI or an
  explicit source operation defines that behavior, but it never silently
  truncates longer values;
- "max-width" is therefore an adapter acceptance policy, not a
  classic-COBOL movement rule. A generated 100-byte value for
  `PIC X(64)` remains a 100-byte adapter input and must not be reduced to
  64 bytes before validation;
- `Uint<N>` boundary values are generated as non-negative integers;
  negative integers are invalid-profile local input errors;
- scalar `Field` boundary values from lowered `ZK-FIELD-ELEMENT` are
  generated as decimal strings in the pinned Compact v1 Field range;
  negative, non-decimal, and over-modulus values are invalid-profile
  local input errors;
- raw `USAGE DATA` boundary values remain non-empty data payloads;
  wrong-kind or empty payloads are invalid-profile local input errors;
- valid raw `USAGE DATA` payloads that cross unsupported official
  IrSource identity/return/ledger boundaries should assert
  `official-irsource-data-identity-semantics-not-lowered` or
  `official-irsource-data-boundary-semantics-not-lowered`, not generic
  type or temporary-wire blockers;
- generated ledger snapshots are complete when they model local proof
  setup; `MAP-OF` snapshots generate key/value entries from the declared
  map domains, and invalid-profile snapshots preserve malformed keys or
  values as local proof-input diagnostics;
- `MOVE source TO fixed-width-target`, including `MOVE ... WITH
  DISCLOSURE`, is modeled as a checked assignment, not a truncating
  COBOL move;
- a property that expects an overwide boundary value to fail must use
  `EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"` or
  the relevant local diagnostic and phase, not `EXPECT REJECTS`.

Properties must not express this as contract logic. A value rejected by
the input adapter has not reached `PROCEDURE DIVISION`, so
`REJECT-TRANSACTION` and `EXPECT REJECTS` are the wrong abstraction.

Property expectations therefore use the same phase vocabulary as the
compiler artifacts:

| Property expectation | Failure phase | What the generator must preserve |
| --- | --- | --- |
| compile diagnostic | `compile` | the invalid source spelling, such as `CALL "PERSISTENT-HASH"` |
| `EXPECT INPUT-ERROR CODE "..." PHASE "input-adapter"` or `PHASE "proof-setup"` | local adapter or proof setup | the original overwide or wrong-kind scenario value |
| `EXPECT REJECTS CODE "..."` | `contract-reject` | the CABOL path that reaches `REJECT-TRANSACTION CODE ...` |
| verifier/reference mismatch | `verifier-reject` or reference-tool mismatch | generated public artifacts and source-map metadata |

The shrinker must shrink inside the same row of that table. It may
reduce a 100-byte `PIC X(64)` argument to 65 bytes, but not to the
accepted 64-byte prefix. It may simplify an invalid hash-call fixture,
but the minimized source must still contain the invalid `CALL
"PERSISTENT-HASH"` spelling when that is the diagnostic under test. It
may reduce a byte-vector payload, but it must keep the declaration in
the byte domain (`OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS
OCTET-VECTOR`) instead of printing it as `PIC 9(78) USAGE IS
COMPUTATIONAL-X`.

Example diagnostic for a generated 100-character ASCII scenario
argument:

```text
privacy_bulletin_board.cabol:42:16:
  error [MIDNIGHT-SIZE-001]:
  PASSING-MESSAGE is PIC X(64), but caller supplied 100 bytes.
  MIDNIGHT-ZKIR-V1 does not silently truncate or pad fixed-width values before proof construction.
```

In property terms, a 100-byte value passed to a `PIC X(64)` entry-point
argument is an `input-adapter` failure before proof construction. The
harness should assert a phase-qualified local diagnostic such as
`MIDNIGHT-SIZE-001`, not a contract rejection, not `EXPECT REJECTS`, and
not an on-chain verifier rejection.

The generator must keep that 100-byte value intact until the
entry-point adapter sees it. Shrinking may reduce the payload to the
smallest still-overwide case, but it must not shrink by silently
truncating the value to 64 bytes because that changes the expected
failure class.

That means the oversized-message bulletin-board property should use:

```cobol
EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001"
    PHASE "input-adapter".
```

It should not use `EXPECT REJECTS`, because the entry-point adapter never
successfully constructs the circuit inputs and no proof reaches the
verifier.

The property harness should classify size failures by phase:

| Generated case | Expected property result |
| --- | --- |
| overwide source literal in the generated contract | compile diagnostic |
| overwide scenario input for a linkage field | `input-adapter` diagnostic |
| overwide witness value returned by a witness binding | local proof-setup diagnostic |
| explicit public verifier failure after proof generation | rejection diagnostic |

The first three cases must not be modeled as `EXPECT REJECTS`, because
no on-chain verifier has run.

This also constrains shrinking. For an oversized `PIC X(64)` entry-point
argument, the minimal counterexample is the shortest still-overwide
payload, such as 65 bytes. It is not the 64-byte prefix, because that
would turn a local `input-adapter` failure into a different successful
input.

## Illustrative Contract Property Example

This example shows the intended source-level test surface for a
Midnight privacy-preserving bulletin board. It is intentionally verbose:
the goal is to make generated properties inspectable by a CABOL author.
It also demonstrates the resolved review decisions: deterministic hashes
use `FUNCTION PERSISTENT-HASH(...)`, the secret key is a byte vector
rather than a field scalar, ledger writes use `MOVE ... WITH
DISCLOSURE`, and an overwide `PIC X(64)` entry argument is asserted with
`EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"`, not
`EXPECT REJECTS`.

The example uses `OCTET-VECTOR LENGTH N` in a few declarations for
readability. That is accepted source sugar for
`PIC X(N) USAGE IS OCTET-VECTOR`; the compiler, generator, and shrinker
still store the canonical PIC/USAGE/domain metadata. A type-focused
property may render the explicit PIC form instead, but it must not
render the same byte-vector role as `PIC 9(78) USAGE IS
COMPUTATIONAL-X` or `ZK-FIELD-ELEMENT`.

The property runner must preserve those categories during generation,
shrinking, and replay. In particular, the overwide-input property below
is a scenario-adapter test: the 100-byte value is passed to the
entry-point adapter exactly as generated. It must not be rewritten as a
contract-body `MOVE`, shortened to the accepted 64-byte prefix, or
reported as a transaction rejection.

```cobol
       IDENTIFICATION DIVISION.
       PROGRAM-ID.            PRIVACY-BULLETIN-BOARD.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET.       MIDNIGHT-ZKIR-V1.

       DATA DIVISION.

       WORKING-STORAGE SECTION.
       01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                                  VALUE "bboard:pk:".

       LEDGER-STORAGE SECTION.
       01  BOARD-PUBLIC-STATE.
           05  BOARD-STATUS        PIC 9 VALUE 0.
               88  STATUS-VACANT   VALUE 0.
               88  STATUS-OCCUPIED VALUE 1.
           05  CURRENT-MESSAGE     PIC X(64) VALUE SPACES.
           05  AUTHOR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32.

       WITNESS-STORAGE SECTION.
       01  LOCAL-USER-SECRETS.
           05  SECRET-KEY          OCTET-VECTOR LENGTH 32.
           05  DERIVED-KEY         OCTET-VECTOR LENGTH 32.

       LINKAGE SECTION.
       01  POST-INPUTS.
           05  PASSING-MESSAGE     PIC X(64).

       PROCEDURE DIVISION.

       ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
           IF NOT STATUS-VACANT
               REJECT-TRANSACTION
                   BECAUSE "BOARD IS OCCUPIED"
                   CODE "BB-POST-001"
           END-IF.

           CALL "GET-LOCAL-WITNESS"
               RETURNING SECRET-KEY.

           MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
               TO DERIVED-KEY.

           MOVE 1 TO BOARD-STATUS WITH DISCLOSURE.
           MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
           MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

           EXIT-CIRCUIT.

       ENTRY-POINT CLEAR-MESSAGE.
           IF NOT STATUS-OCCUPIED
               REJECT-TRANSACTION
                   BECAUSE "BOARD IS VACANT"
                   CODE "BB-CLEAR-001"
           END-IF.

           CALL "GET-LOCAL-WITNESS"
               RETURNING SECRET-KEY.

           MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
               TO DERIVED-KEY.

           IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY
               REJECT-TRANSACTION
                   BECAUSE "NOT THE AUTHOR"
                   CODE "BB-AUTH-001"
           END-IF.

           MOVE 0 TO BOARD-STATUS WITH DISCLOSURE.
           MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE.
           MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

           EXIT-CIRCUIT.

       VERIFICATION DIVISION.
       PROPERTY-TESTING SECTION.

       PROPERTY POST-ON-VACANT-BOARD-OCCUPIES-BOARD.
           GENERATE MSG AS PIC X(64).
           GENERATE SK  AS OCTET-VECTOR LENGTH 32.

           INITIAL LEDGER BOARD-STATUS FROM VALUE 0.
           INITIAL LEDGER CURRENT-MESSAGE FROM SPACES.
           INITIAL LEDGER AUTHOR-PUBLIC-KEY FROM LOW-VALUES.

           WITNESS SECRET-KEY FROM SK.

           RUN ENTRY-POINT POST-MESSAGE USING MSG.

           EXPECT ACCEPTS.
           EXPECT LEDGER BOARD-STATUS EQUAL TO 1.
           EXPECT LEDGER CURRENT-MESSAGE EQUAL TO MSG.
           EXPECT LEDGER AUTHOR-PUBLIC-KEY
               EQUAL TO FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK).
       END-PROPERTY.

       PROPERTY POST-ON-OCCUPIED-BOARD-REJECTS.
           GENERATE MSG AS PIC X(64).
           GENERATE SK  AS OCTET-VECTOR LENGTH 32.
           GENERATE PK  AS OCTET-VECTOR LENGTH 32.

           INITIAL LEDGER BOARD-STATUS FROM VALUE 1.
           INITIAL LEDGER CURRENT-MESSAGE FROM SPACES.
           INITIAL LEDGER AUTHOR-PUBLIC-KEY FROM PK.

           WITNESS SECRET-KEY FROM SK.

           RUN ENTRY-POINT POST-MESSAGE USING MSG.

           EXPECT REJECTS CODE "BB-POST-001".
       END-PROPERTY.

      * This property tests the entry-point input adapter. PASSING-MESSAGE
      * is PIC X(64), but the scenario supplies a 100-byte argument.
      * The adapter rejects it before proof construction; the contract
      * body never runs and no COBOL truncating MOVE is involved.
       PROPERTY OVERSIZED-POST-INPUT-FAILS-LOCALLY.
           GENERATE TOO-LONG-MESSAGE AS PIC X(100).
           GENERATE SK               AS OCTET-VECTOR LENGTH 32.

           INITIAL LEDGER BOARD-STATUS FROM VALUE 0.
           WITNESS SECRET-KEY FROM SK.

           RUN ENTRY-POINT POST-MESSAGE USING TOO-LONG-MESSAGE.

           EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001"
               PHASE "input-adapter".
       END-PROPERTY.

       PROPERTY CLEAR-REQUIRES-AUTHOR-SECRET.
           GENERATE OWNER-SK    AS OCTET-VECTOR LENGTH 32.
           GENERATE ATTACKER-SK AS OCTET-VECTOR LENGTH 32
               WHERE ATTACKER-SK NOT EQUAL OWNER-SK.

           INITIAL LEDGER BOARD-STATUS FROM VALUE 1.
           INITIAL LEDGER CURRENT-MESSAGE FROM SPACES.
           INITIAL LEDGER AUTHOR-PUBLIC-KEY
               FROM FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, OWNER-SK).

           WITNESS SECRET-KEY FROM ATTACKER-SK.

           RUN ENTRY-POINT CLEAR-MESSAGE.

           EXPECT REJECTS CODE "BB-AUTH-001".
       END-PROPERTY.

       END CONTRACT PRIVACY-BULLETIN-BOARD.
```

## 2026-07-08 Branch Fixture Follow-Up

- The selected same-target scalar Field branch ledger-write fixture is
  typed generated-model-owned, and the same model/renderer/replay path
  now covers Boolean and exact `Bytes<32>` variants. `Generated_model`
  includes recursive `Stmt_if` nodes for `SELECTOR EQUAL 1`, disclosed
  same-target THEN/ELSE arms (`THEN-FIELD` / `THEN-FLAG` / `THEN-KEY`
  to the matching ledger target), and typed selector/then/else scenario
  inputs for all three families.
- The positive renderer emits all three branch contract sources, the
  positive parser/lowerer guard checks the parsed `IF` and lowered
  conditional same-target ledger writes, and
  `midnight-proof-runner-replay-schema` derives the branch replay JSON
  through the ABI/model row adapter.
- Remaining harness-owned replay payloads in the current positive matrix
  are malformed top-level/section replay shape fixtures and runner fault
  injections whose semantic payload intentionally aliases generated
  pure-hash success.

## 2026-07-08 Map Insert Replay Ownership Follow-Up

- The promoted disclosed `MAP-OF BYTESTRING TO INTEGER` assignment
  replay now owns its entry-argument scenario in `Generated_model`.
  `Generated_model.generated_map_insert_replay_scenario` carries the
  `ACCOUNT-KEY` declaration, `account_key` compact name, exact 32-byte
  public value, ABI fixture name, entry boundary, expected ledger write,
  and stable model IDs.
- `verified-map-insert-success` replay JSON now flows through the shared
  ABI/model row adapter. The old harness-local map-insert replay builder
  is removed, so the lowered `inputAdapterContract` remains the single
  source for the row compact name and boundary kind while the typed model
  owns the semantic scenario value.
- The bounded replay-ownership slice now has generated coverage for the
  already-lowered guarded `Uint<64>` deltas `IDX + 2`, `2 + IDX`, and
  `IDX - 2`. This remains a narrow finite-range replay slice and should
  not be treated as generic runtime arithmetic or as permission to broaden
  map lookup/read-modify semantics.

## Test Commands

The current Makefile property surface is:

- `make test-property` - fast generator, parser, validation, and corpus
  properties;
- `make test-property-pluc` - Cardano structural checks requiring
  `pluc`; full accept/reject execution remains a PBT-L backend layer;
- `make test-property-midnight` - local Midnight proof-runner,
  direct-comparison, invalid replay, and production `cabol replay`
  checks with retained artifacts under `_build/property-replays`;
- `make test-property-long` - high-count local or nightly run with
  replay determinism checks.

Optional tools should skip gracefully in the default test suite and fail
strictly only in explicit tool-required targets.

## Acceptance Criteria

The framework is complete enough for v1 when:

- existing corpus properties still pass;
- generated valid programs parse, validate, compile, and shrink;
- invalid generated programs fail with precise source spans;
- replay by seed reproduces a minimized failure;
- the pure subset has an interpreter oracle;
- Cardano properties can compare against `pluc`;
- Midnight properties can check privacy-flow success and failure;
- source-level property declarations can be ignored by normal compile
  and consumed by the property harness;
- the Midnight generator has explicit conformance properties for the
  reviewed syntax decisions: pure hashes stay as `FUNCTION
  PERSISTENT-HASH(...)`, byte-vector values do not shrink or replay as
  `PIC 9(78)` field scalars, disclosure moves preserve source-before-
  target ordering, and overwide boundary inputs remain phase-qualified
  local input/proof-setup errors instead of truncating or becoming
  `EXPECT REJECTS` cases;
- invalid-profile generators can still emit old sketch forms such as
  `CALL "PERSISTENT-HASH"` or `DISCLOSE target FROM source`, but only
  when the expected result is the corresponding parser, target, type, or
  local adapter diagnostic.

## References

- Current in-tree property suite:
  `test/property/test_compiler_properties.ml`
- Cross-language QCheck suite:
  `test/equivalence/test_equivalence.ml`
- Midnight Compact explicit disclosure:
  <https://docs.midnight.network/compact/reference/explicit-disclosure>
- Midnight Compact contract/witness model:
  <https://docs.midnight.network/compact/reference/writing>
