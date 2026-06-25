# CABOL Property-Based Testing Design

> Last updated: 2026-06-25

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
- optimizer idempotence at O1, O2, and O3;
- corpus totality through the compile pipeline.

That suite is useful and should stay. It is not a complete property
testing framework because it does not generate new programs, shrink
failures, replay minimized sources, or test source-level semantic
properties against independent oracles.

## Goals

The framework should catch bugs that fixed examples and golden tests
miss:

- parser and validation edge cases across generated source shapes;
- mutable-state leaks in fresh-name counters and source-map state;
- non-fixpoint optimizer rewrites;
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

## Source-Language Contract for Properties

The property framework must use the same source language as the normal
compiler. It does not get alternate spellings for deterministic hashes,
disclosure, or ZK-oriented storage types.
This is a conformance requirement, not a pretty-printer preference. The
typed generator, shrinker, replay harness, and oracle must preserve the
same syntactic category, storage domain, and failure phase that the real
compiler sees from hand-written CABOL.

The property model should therefore generate from normalized compiler
intent and only then choose a source spelling. For the Midnight review
surface, the normalized choices are:

| Model choice | Positive source rendering | Canonical metadata |
| --- | --- | --- |
| deterministic persistent hash | `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)` | intrinsic expression; byte-vector arguments; byte-vector result |
| witness fetch | `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` | host/witness effect; private-tainted return |
| byte-vector secret or digest | `PIC X(N) USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH N` | `PIC X(N)`, `USAGE OCTET-VECTOR`, exact byte-vector domain |
| scalar field element | `PIC 9(78) USAGE IS COMPUTATIONAL-X` or `ZK-FIELD-ELEMENT` | `PIC 9(78)`, `USAGE COMPUTATIONAL-X`, scalar-field domain and modulus check |
| disclosed ledger write | `MOVE source TO target WITH DISCLOSURE`; alias `DISCLOSE source TO target` | checked `DisclosureMove(source, target)` |
| overwide boundary value | phase-qualified `EXPECT INPUT-ERROR` | original supplied byte width and local phase, not a truncated prefix |

This model makes the old bulletin-board inconsistencies unrepresentable
in positive profiles. `CALL "PERSISTENT-HASH"` is not an alternate
property spelling for the hash expression; `OCTET-VECTOR LENGTH N` is
not a compact way to ask for `PIC 9(78)`; `DISCLOSE target FROM source`
is not an operand-order variant; and a `PIC X(64)` boundary failure is
not shrinkable to the first 64 bytes. Invalid-profile generators may
still emit those old forms, but only with the matching parser, target,
type, or local adapter diagnostic as the expected result.

The latest bulletin-board review turns into five generator-level
obligations:

| Generated semantic choice | Required positive rendering | Invalid-profile or shrinker rule |
| --- | --- | --- |
| pure persistent hash | `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)` | Do not render or shrink it to `CALL "PERSISTENT-HASH" ... RETURNING ...` unless the generated case is explicitly testing that target diagnostic. |
| byte-vector secret, public key, digest, nonce, or message fragment | `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR` | Do not shrink or replay it as `PIC 9(78) USAGE IS COMPUTATIONAL-X`; that changes the semantic domain from bytes to field scalar. |
| scalar field element | `ZK-FIELD-ELEMENT`, `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | Do not combine it with `OCTET-VECTOR LENGTH N` until CABOL has an explicit bytes-to-field conversion intrinsic with visible failure semantics. |
| ledger disclosure | `MOVE source TO ledger-target WITH DISCLOSURE`, with `DISCLOSE source TO ledger-target` only for alias coverage | Keep `DISCLOSE ledger-target FROM source` as an invalid-profile case; never repair it by swapping operands during shrinking. |
| overwide target-boundary value | phase-qualified local input/proof-setup expectation, such as `EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"` | Preserve the original overwide scenario value. Do not truncate to the accepted prefix and do not rewrite the failure as `EXPECT REJECTS`. |

In other words, the property model stores the author's typed intent
before it stores text. A generator may choose source sugar, but the
minimized counterexample must still carry the same canonical `PIC`,
`USAGE`, semantic domain, and failure phase that caused the bug.

The bulletin-board review decisions are mandatory generator invariants:

- deterministic circuit work is printed as COBOL-85-style intrinsic
  expressions such as `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)`;
  only invalid-profile fixtures may print `CALL "PERSISTENT-HASH"`;
- byte-vector values stay byte vectors. `OCTET-VECTOR LENGTH N` shrinks
  and replays as exact byte storage, not as `PIC 9(78)` field storage.
  Field-scalar tests must choose `ZK-FIELD-ELEMENT` or the explicit
  `PIC 9(78) USAGE IS COMPUTATIONAL-X` form;
- valid ledger writes use source-before-target movement:
  `MOVE source TO target WITH DISCLOSURE`, with
  `DISCLOSE source TO target` only as alias coverage;
- width violations at target boundaries are scenario-input failures.
  A 100-byte generated argument for a `PIC X(64)` entry field is kept as
  a 100-byte adapter input and expected to fail with a phase-qualified
  local diagnostic, not truncated into a successful 64-byte value and not
  rewritten as `EXPECT REJECTS`. When examples say "100 characters",
  they mean an ASCII fixture where the encoded ABI width is also 100
  bytes; non-ASCII fixtures must preserve and report the encoded byte
  width that the Midnight adapter actually validates.

Property generation must mirror the compiler's `PIC` / `USAGE`
canonicalization instead of choosing whatever representation is most
compact for a counterexample. `OCTET-VECTOR LENGTH N` is byte-vector
syntax and canonicalizes to `PIC X(N) USAGE IS OCTET-VECTOR`.
`ZK-FIELD-ELEMENT` is scalar-field syntax and canonicalizes to
`PIC 9(78) USAGE IS COMPUTATIONAL-X`. A shrinker that turns a generated
byte-vector secret key into `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or
combines `OCTET-VECTOR LENGTH N` with `USAGE IS ZK-FIELD-ELEMENT`, has
changed the generated program and must be treated as a generator bug.

The generator should label examples by role, not just by syntax
validity. A scalar-field declaration such as
`PIC 9(78) USAGE IS COMPUTATIONAL-X` is valid when the generated value is
a backend scalar, but it is the wrong role for a bulletin-board
`SECRET-KEY` hash preimage. A mixed declaration such as
`OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT` is invalid-profile
source until CABOL defines an explicit bytes-to-field conversion.

`MIDNIGHT_ZKIR_TARGET_DESIGN.md` is the source of truth for Midnight
syntax. Property generators consume that contract instead of inventing a
property-only dialect:

| Generated concept | Positive generated form | Invalid-profile form |
| --- | --- | --- |
| compiler target | `COMPILER-TARGET. CARDANO-UPLC-V3.` or `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` | missing target or aliases such as `PLUTUS-UPLC-V3` |
| deterministic hash | `FUNCTION PERSISTENT-HASH(...)` | `CALL "PERSISTENT-HASH" ... RETURNING ...` |
| witness fetch | `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` | `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` until by-reference host-call outputs are specified |
| byte-vector hash preimage | `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR` | replaying the same value as `PIC 9(78) USAGE IS COMPUTATIONAL-X` |
| field scalar | `ZK-FIELD-ELEMENT`, `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | combining scalar usage with `OCTET-VECTOR LENGTH N` |
| disclosure write | `MOVE source TO ledger-target WITH DISCLOSURE` or alias `DISCLOSE source TO ledger-target` | `DISCLOSE ledger-target FROM source` |
| overwide boundary value | positive profiles generate values that satisfy the boundary width | preserve the original overwide value and expect `EXPECT INPUT-ERROR ... PHASE "input-adapter"` or `PHASE "proof-setup"`; never model it as a successful truncated `MOVE` |

This is the concrete rule for the bulletin-board example: when
`PASSING-MESSAGE` is declared as `PIC X(64)`, a generated 100-character
message is not a source-level COBOL move and not a contract rejection.
It is the original scenario argument supplied to the entry-point adapter,
so the expected result is a local input error before proof construction.
The smallest valid shrink for that class is still overwide, such as 65
characters, because a 64-character replay is a different property.

The `FUNCTION PERSISTENT-HASH(...)` form in an `EXPECT` clause is not an
alternate property syntax. It is the same COBOL intrinsic-function
expression that procedure code uses on the right side of `MOVE`, inside
conditions, or anywhere else an expression is valid. Conversely,
property scenario clauses such as `INITIAL ... FROM expression` and
`WITNESS ... FROM expression` are scenario setup syntax; they do not
make executable `DISCLOSE target FROM source` valid.

The generator must carry this as typed intent, not as text patched in at
the end. At minimum, each generated value records:

- source spelling, so replay can preserve `OCTET-VECTOR LENGTH N` or an
  intentionally invalid `CALL "PERSISTENT-HASH"` fixture;
- canonical post-desugaring `PIC` shape;
- canonical post-desugaring `USAGE` interpretation;
- semantic domain such as ordinary byte/text field, cryptographic byte
  vector, scalar field element, integer, boolean, or Data;
- boundary phase, distinguishing source/local values from entry-point
  inputs, witness returns, and ledger snapshots;
- expected failure class for negative profiles.

For the Midnight review decisions, the typed model should make the
normalized choice explicit before printing COBOL:

| Typed choice | Positive rendering | Canonical metadata kept for shrinking and replay |
| --- | --- | --- |
| pure persistent hash | `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)` | intrinsic expression, byte-vector arguments, byte-vector result |
| invalid hash-call fixture | `CALL "PERSISTENT-HASH" ... RETURNING ...` | invalid-profile host-call statement with expected intrinsic diagnostic |
| byte-vector secret or digest | `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR` | `PIC X(N)`, `USAGE OCTET-VECTOR`, exact byte width, byte-vector domain |
| scalar field element | `ZK-FIELD-ELEMENT` or `PIC 9(78) USAGE IS COMPUTATIONAL-X` | `PIC 9(78)`, `USAGE COMPUTATIONAL-X`, scalar-field domain and range check |
| ledger disclosure | `MOVE source TO target WITH DISCLOSURE` | source-to-ledger disclosure move; alias coverage may render `DISCLOSE source TO target` |
| overwide ABI value | property scenario input, not a contract `MOVE` | original supplied width, declared boundary width, expected local phase |

This prevents superficially smaller shrinks from changing the case being
tested. A byte-vector counterexample may shrink its payload but must
stay a byte-vector declaration. An invalid hash-call counterexample may
delete unrelated code but must remain a `CALL "PERSISTENT-HASH"` fixture.
An oversized message supplied to `POST-MESSAGE` may shrink from 100 bytes
to 65 bytes when the entry field is `PIC X(64)`, but it must never shrink
to the first accepted 64 bytes or become a source-level assignment that
would ask the COBOL runtime to truncate.

That model prevents the review bugs from returning: a pure hash
expression must not become a host `CALL`, an `OCTET-VECTOR LENGTH 32`
secret must not shrink or replay as a `PIC 9(78)` field scalar, a
rejected `DISCLOSE target FROM source` fixture must not be repaired by
swapping operands, and an overwide `PIC X(64)` scenario input must not be
truncated to its accepted prefix.

The generator should treat these as typed choices before it prints
COBOL. `FUNCTION PERSISTENT-HASH(...)` is the ordinary expression node
used by both contract code and `EXPECT` clauses. `OCTET-VECTOR LENGTH N`
and `ZK-FIELD-ELEMENT` are different source domains with different
canonical PIC expansions, not two names for a backend-sized scalar. A
boundary-width failure records the original scenario value and phase; it
is not modeled as a source-level `MOVE` that happens to truncate.

The latest bulletin-board review tightened this into four property
conformance checks:

- procedure and property examples must use the same COBOL-85 intrinsic
  expression spelling for deterministic circuit work. A generator may put
  `FUNCTION PERSISTENT-HASH(...)` after `EQUAL TO`, inside an `IF`, or as
  a `MOVE` source, but it must not invent a property-only hash syntax and
  must not lower the source back into `CALL "PERSISTENT-HASH"`;
- byte-oriented values such as secret keys, public keys, hash preimages,
  digests, and message fragments stay in the byte-vector domain.
  `OCTET-VECTOR LENGTH N` replays as `PIC X(N) USAGE IS OCTET-VECTOR`,
  never as `PIC 9(78) USAGE IS COMPUTATIONAL-X`. Scalar-field cases use
  `ZK-FIELD-ELEMENT` or the matching field-sized numeric PIC instead;
- positive disclosure examples use `MOVE source TO target WITH
  DISCLOSURE`, with `DISCLOSE source TO target` reserved for alias
  coverage. Invalid-profile tests may keep `DISCLOSE target FROM source`
  only when the expected result is the specific parser or target
  diagnostic;
- overwide entry arguments, ledger snapshots, and witness returns are
  local ZK circuit-input construction failures. Shrinking may reduce a
  100-byte `PIC X(64)` case to 65 bytes, but it must not shrink to the
  accepted 64-byte prefix, and it must keep the expected phase
  (`input-adapter` or `proof-setup`) instead of rewriting the case as
  `EXPECT REJECTS`.

The generator must preserve the review decisions as semantic categories,
not as comments around otherwise interchangeable syntax:

- generate `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)` for pure
  deterministic hashes. Do not generate or shrink to
  `CALL "PERSISTENT-HASH" ... RETURNING ...` except in an explicit
  invalid-profile case that expects the hash-call diagnostic;
- generate byte-vector secrets, public keys, digests, and hash preimages
  as `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR`.
  `OCTET-VECTOR LENGTH N` canonicalizes to byte PIC storage; it never
  canonicalizes to `PIC 9(78)`;
- generate field scalars as `ZK-FIELD-ELEMENT`,
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or
  `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT`. Do not repair a byte-vector
  shrink by turning it into scalar-field storage;
- generate ledger writes as `MOVE source TO target WITH DISCLOSURE`, or
  as the accepted alias `DISCLOSE source TO target`. The reversed
  `DISCLOSE target FROM source` form belongs only in invalid-profile
  fixtures and must not be repaired by operand swapping;
- classify overwide ABI and witness values as local ZK circuit
  generation errors in `input-adapter` or `proof-setup`. They are not
  contract-level rejections, and they must not be truncated before the
  property oracle sees them.

Property setup clauses may still use their own
`INITIAL ... FROM expression` and `WITNESS ... FROM expression` syntax.
Those `FROM` clauses belong to the property-scenario DSL; executable
ledger writes still use `MOVE source TO target WITH DISCLOSURE` or
`DISCLOSE source TO target`.

Initial regression properties should name these decisions directly:

| Property | Required behavior |
| --- | --- |
| `prop_midnight_hash_is_intrinsic_expression` | positive generated sources print `FUNCTION PERSISTENT-HASH(...)`; invalid-profile `CALL "PERSISTENT-HASH" ... RETURNING ...` sources keep that spelling through shrinking and expect the intrinsic diagnostic |
| `prop_midnight_octet_vector_stays_byte_domain` | `OCTET-VECTOR LENGTH N` replays as byte-vector storage, desugars to `PIC X(N) USAGE IS OCTET-VECTOR`, and never shrinks or pretty-prints as `PIC 9(78) USAGE IS COMPUTATIONAL-X` |
| `prop_midnight_disclosure_direction_is_not_repaired` | `MOVE source TO target WITH DISCLOSURE` and `DISCLOSE source TO target` normalize to the same disclosure move, while `DISCLOSE target FROM source` stays an invalid-profile fixture instead of being operand-swapped |
| `prop_midnight_overwide_inputs_are_input_errors` | a scenario value wider than its declared boundary field shrinks only to the shortest still-overwide value and expects `EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"`, never `EXPECT REJECTS` |

Property generators should classify the review cases before printing
source. The classification controls both the generated syntax and the
expected failure phase:

| Generated case | Positive-profile form | Invalid-profile expectation |
| --- | --- | --- |
| deterministic hash | `FUNCTION PERSISTENT-HASH(...)` | `CALL "PERSISTENT-HASH" ... RETURNING ...` expects `MIDNIGHT-INTRINSIC-001` or the target diagnostic |
| witness fetch | `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` | implicit-output `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` expects a host-call ABI diagnostic until by-reference witness calls are specified |
| byte-vector secret, digest, public key, or message fragment | `OCTET-VECTOR LENGTH N` or `PIC X(N) USAGE IS OCTET-VECTOR` | `OCTET-ECTOR LENGTH N` expects a parser diagnostic; `PIC 9(N) USAGE IS OCTET-VECTOR` or missing-PIC `USAGE IS OCTET-VECTOR` expects `MIDNIGHT-TYPE-005`; mapping byte vectors to `PIC 9(78)` is a generator bug unless the test is explicitly invalid |
| field scalar | `ZK-FIELD-ELEMENT`, `PIC 9(78) USAGE IS COMPUTATIONAL-X`, or `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT` expects a type diagnostic until explicit bytes-to-field conversion exists |
| disclosure write | `MOVE source TO target WITH DISCLOSURE`; alias `DISCLOSE source TO target` | `DISCLOSE target FROM source` expects a syntax or target diagnostic, not operand swapping |
| overwide `PIC X(64)` boundary value | do not generate in a positive profile | `EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"` for entry arguments, or the exact local proof-setup diagnostic with `PHASE "proof-setup"`; never `EXPECT REJECTS` |

Direct-ZKIR artifact replay has one additional preservation rule:
unsupported generic Compact-style calls must remain structured
`function-call` rows carrying `functionName`, argument expression IDs,
argument input wires, and the `unsupported-function-call` readiness
reason. A shrinker or artifact normalizer that collapses
`sha_256(source_value)` or a similar future handoff candidate back into
`compact-expression-fallback` has destroyed the information a later raw
emitter promotion pass needs, even though the circuit remains blocked
and `rawZkirEmitted` remains `false`.

The oversized-message case is a scenario-input property, not a source
assignment property. A generator may bind a 100-byte value to the
`RUN ENTRY-POINT POST-MESSAGE USING ...` argument when it is testing
the local adapter, but it must not print a successful contract body that
does `MOVE TOO-LONG-MESSAGE TO PASSING-MESSAGE` and relies on classic
COBOL truncation. The replayed counterexample must still show the
overwide input that reached the adapter, because that is the value that
must produce the local ZK circuit generation diagnostic.

This is also the rule for the illustrative bulletin-board contract below:
`PASSING-MESSAGE` is a `LINKAGE SECTION` field with `PIC X(64)`, while
`TOO-LONG-MESSAGE` is generated as `PIC X(100)` only in the property
scenario. The generated contract does not execute a truncating assignment;
the property runner passes the 100-byte value through the entry-point
adapter and expects the adapter to reject it before proof construction.

The generator must not "helpfully" repair invalid-profile cases during
shrinking. If the failure is about the invalid hash spelling, the shrunk
case must still contain `CALL "PERSISTENT-HASH"`. If the failure is
about an oversized entry-point argument, the shrunk payload must still
be wider than the declared field. Repairing those into valid source
changes the property being tested.

The same is true for storage sugar. A shrinker may simplify a byte-vector
payload while keeping `OCTET-VECTOR LENGTH N`, or simplify a scalar while
keeping `ZK-FIELD-ELEMENT`, but it must not cross those domains to make a
case smaller. Crossing from bytes to field scalars requires an explicit
source conversion intrinsic; otherwise the minimized test no longer
describes the failing program.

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
  rows when a blocked draft is available, with public-input / constant /
  working wire groups, return wire IDs, normalized `wireOpcode` rows
  including typed `wire.host-call` and `wire.map-insert` rows for
  blocked proof circuits, and `wireValidation` fields proving supported
  wire opcodes and resolved wire references, plus `officialZkir: false` and
  `rawZkirEmitted: false`, the
  `contract.direct-zkir-encoder-input.json` normalized encoder-facing
  handoff with ordered wires, public-input / constant / working wire
  IDs, return wire IDs, normalized wire opcodes, input/output wire IDs,
  expression/operation identity metadata for encoder-ready circuits,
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
  `blocked-by-wire-validation` state when the internal
  wire program is not encoder-ready, and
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
  generated artifacts, and toolchain status.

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
| `ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | generated value is below the backend field modulus |
| `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | generated value is below the backend field modulus |

The generator should model declarations in the same two-layer form as
the compiler: `PIC` shape plus `USAGE` interpretation. Syntactic sugar
is an authoring convenience that expands into those layers before type
checking. It is not a third runtime type and it is not a backend
coercion.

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
is checked against the backend field modulus.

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
track the byte count because that is what the adapter rejects.
The property model must not treat this as a `.cabol` runtime `MOVE` that
classic-COBOL-truncates before evaluation. The original generated
payload is the adapter input, and the adapter either accepts it exactly
under the lowered ABI or returns the phase-qualified diagnostic.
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
- a positive-profile generated runtime input must fit its declared
  field exactly, or fit the field's declared max-width/padding policy
  when that policy is explicit in the lowered ABI;
- an invalid-profile generated runtime input may deliberately be wider
  than its declared entry-point field, but it must be preserved as an
  overwide value and classified as a local ZK circuit generation
  diagnostic in the `input-adapter` phase, never silently truncated by
  the generator and never reclassified as a contract rejection;
- invalid-profile generated runtime inputs may deliberately duplicate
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
- `Uint<N>` boundary values are generated as non-negative integers;
  negative integers are invalid-profile local input errors;
- `Field` boundary values, including lowered `ZK-FIELD-ELEMENT` and
  `USAGE DATA`, are generated as non-empty field/data payloads;
  wrong-kind or empty payloads are invalid-profile local input errors;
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

Example diagnostic:

```text
privacy_bulletin_board.cabol:42:16:
  error [MIDNIGHT-SIZE-001]:
  PASSING-MESSAGE is PIC X(64), but caller supplied 100 bytes.
  MIDNIGHT-ZKIR-V1 does not silently truncate or pad fixed-width values before proof construction.
```

In property terms, a 100-byte value passed to a `PIC X(64)` entry-point
argument is an `input-adapter` failure before proof construction. The
harness should assert a local diagnostic such as `MIDNIGHT-SIZE-001`,
not an on-chain rejection.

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

## Test Commands

The future Makefile surface should be:

- `make test-property` - fast generator, parser, validation, and corpus
  properties;
- `make test-property-pluc` - Cardano execution properties requiring
  `pluc`;
- `make test-property-midnight` - Midnight artifact and managed-contract
  properties requiring the Compact toolchain;
- `make test-property-long` - high-count local or nightly run.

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
