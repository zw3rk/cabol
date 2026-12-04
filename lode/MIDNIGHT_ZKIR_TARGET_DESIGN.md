# CABOL Midnight ZKIR Target Design

> Last updated: 2026-07-19

This document specifies the planned `MIDNIGHT-ZKIR-V1` compiler target
for CABOL. It also records the required target directive for the
existing Cardano backend.

This document records the target language policy and the planned end
state for the backend. Some pieces are already implemented; `STATE.md`
is authoritative for the exact subset accepted by the current parser and
lowerer.

The compatibility posture is intentionally strict while CABOL is still
unreleased. Older bulletin-board sketches are review inputs, not legacy
source. Positive examples should be rewritten to the v1 forms in this
document; the old spellings belong only in invalid-profile tests with
explicit diagnostics.

## Reading guide: normative spec vs dated execution journal (2026-08-26)

This file mixes the normative spec with dated progress journals added over
time. Read it as two documents:

**Normative spec (stable, cite this):**

- Review Decisions Locked In (line 20)
- ABI Freeze Phase 1 Plan (line 57)
- Normative Syntax Contract (line 84)
- Target Names (line 343)
- Source Authority and CLI (line 381)
- Target Compatibility (line 394)
- Midnight Source Model (line 426)
- Disclosure Syntax (line 820)
- Rejection and Diagnostics (line 887)
- Fixed-Width and Truncation Policy (line 951)
- Backend Architecture (line 1097)
- Midnight IR (line 12743)
- Artifacts (line 13001)
- References (line 15339)

**Execution checklist + dated journals (historical evidence, do not treat as
spec):**

- Remaining Work To Full Midnight/ZKIR, including the authoritative open TODO
  table and every "Current Critical Path TODO" / phase packet dated 2026-07-xx
  (line 1144–12742). The live mirrored view of this checklist is
  `lode/GAPS.md` (2026-08-26 entry) and the slice plan is `lode/MIDNIGHT_NEXT.md`.
- First Golden Contract / Pure-Circuit Golden / Implementation Stages /
  Test Plan (lines 14658–15338): historical stage records; current truth is
  the test suite plus `lode/STATE.md`.

## Review Decisions Locked In

The current design resolves the outstanding CABOL/Midnight syntax
questions as v1 language rules:

- `PERSISTENT-HASH` is a COBOL-85 style intrinsic function. The spelling
  is `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK)` anywhere an
  expression is valid, including procedure `MOVE` sources and property
  `EXPECT` clauses. It is not `CALL "PERSISTENT-HASH"`.
- CABOL remains `PIC` / `USAGE` first. `OCTET-VECTOR LENGTH N` is sugar
  for `PIC X(N) USAGE IS OCTET-VECTOR`; `ZK-FIELD-ELEMENT` is sugar for
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`. The misspelling
  `OCTET-ECTOR` is a diagnostic with a suggestion, not an alias, and
  octet-vector sugar never expands to `PIC 9(78)`.
- Ledger disclosure is source-to-target movement:
  `MOVE source TO ledger-target WITH DISCLOSURE`, with
  `DISCLOSE source TO ledger-target` accepted as an alias. The older
  `DISCLOSE ledger-target FROM source` draft form is invalid and must
  not be repaired by swapping operands.
- Fixed-width boundary failures are local ZK circuit generation errors.
  A 100-byte value supplied to a `PIC X(64)` entry argument fails in the
  `input-adapter` phase before proof construction. It is not silently
  truncated, not a CABOL `REJECT-TRANSACTION`, and not an on-chain
  verifier rejection.

The v1 rule is role-first, not width-first. A value that happens to be
32 bytes is not automatically a backend field element. The
bulletin-board `SECRET-KEY` and `AUTHOR-PUBLIC-KEY` are byte-oriented
hash inputs/outputs, so the positive examples use `OCTET-VECTOR LENGTH
32` or `PIC X(32) USAGE IS OCTET-VECTOR`. `PIC 9(78) USAGE IS
COMPUTATIONAL-X`, `ZK-FIELD-ELEMENT`, and
`PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` are for values whose source
semantics are scalar-field arithmetic. `COMPUTATIONAL-X` is not a
generic marker for "private ZK data"; privacy is determined by storage
section and flow, while scalar/byte intent is determined by the
canonical PIC/USAGE/domain record.

## ABI Freeze Phase 1 Plan

Raw ZKIR emission must not grow ahead of the CABOL-owned ABI contract.
Phase 1 freezes the externally visible envelope first:

- public contract interface shape: entry-point and circuit names,
  ordered arguments, return values, ledger snapshot inputs, ledger output
  rows, declared maps/storage, and witness callback rows;
- manifest fields: target, backend mode, ABI schema version,
  contract/circuit identifiers, boundary rows, proof-plan references,
  artifact paths/digests, direct-ZKIR eligibility, comparison status,
  diagnostics, and toolchain status;
- golden fixtures: keep the existing pure hash, bulletin-board,
  ledger-read, map-boundary, map-insert, witness, and direct-handoff
  fixtures as byte-for-byte ABI guards, with negative manifest fixtures
  for missing, stale, malformed, and mismatched rows;
- error reporting: ABI-freeze violations must produce stable machine
  diagnostics with source/manifest/proof-artifact locations instead of
  prose-only messages;
- compatibility: CABOL is unreleased, so breaking ABI changes are
  allowed only after review, an explicit ABI schema-version bump, and
  synchronized golden/replay fixture updates.

Large raw-ZKIR generation changes should be blocked until they either
preserve this envelope or intentionally update it through the freeze
process above.

## Normative Syntax Contract

This section is the single source of truth for the review decisions that
settled the early bulletin-board sketches. It resolves four common false
equivalences: deterministic hashes are intrinsic `FUNCTION` expressions,
not host `CALL`s; octet vectors are exact byte vectors, not field
scalars; disclosure is source-to-target movement, not reversed
`FROM` syntax; and fixed-width ZK boundary failures are local circuit
generation failures, not classic COBOL truncations. CABOL is unreleased,
so these are v1 language choices rather than compatibility deprecations.
Older sketches remain useful only as invalid-profile tests with explicit
diagnostics.

The short rule is: keep the source COBOL-like, but make every
privacy-critical direction explicit. Pure deterministic computation uses
COBOL-85 style `FUNCTION` expressions; host or witness effects use
`CALL ... RETURNING`; declaration sugar fills a canonical `PIC` /
`USAGE` / semantic-domain record; and every public ledger write reads
left-to-right as `source TO target`.

These are compiler contract rules, not interchangeable style choices. A
positive example, golden fixture, generated property replay, or
direct-ZKIR handoff must use the v1 form. Older discussion spellings may
appear only in invalid-profile tests whose expected result is the
corresponding parser, target, type, or local adapter diagnostic. A
frontend, lowerer, property generator, or replay tool that silently
accepts the old spelling has changed the source program instead of
helping the author.

| Concern | Positive v1 source | Rejected or invalid-profile source | Reason |
| --- | --- | --- | --- |
| required target | `COMPILER-TARGET. CARDANO-UPLC-V3.` or `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` | missing target, unknown target, or `PLUTUS-UPLC-V3` | The target is part of the language contract. `CARDANO` names the current host ledger and Plutus V3 script-context semantics; `UPLC` already names Untyped Plutus Core. |
| deterministic Midnight hash | `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)` anywhere an expression is valid | `CALL "PERSISTENT-HASH" ... RETURNING ...` or `CALL PERSISTENT-HASH ...` | `PERSISTENT-HASH` is pure circuit computation in the COBOL-85 intrinsic-function sense, not a host callback. Procedure code, `IF` conditions, and property `EXPECT` clauses use the same expression node. |
| deterministic identity checked-copy | `FUNCTION IDENTITY(SOURCE-VALUE)` anywhere an expression is valid | `CALL "identity<Bytes<32>>" ...`, source-level angle-bracket `identity<Bytes<32>>(...)`, or arbitrary generic function names | Source CABOL uses COBOL-85 intrinsic syntax; the Midnight lowering infers the argument type and renders the internal direct expression as `identity<T>(x)`. |
| host / witness read | `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY` | implicit-output `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` until by-reference host-call ABI semantics are specified | Witness reads are effectful local-context operations, so `CALL` is appropriate, but output direction must be explicit. |
| byte-vector value | `PIC X(N) USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH N` | treating `OCTET-VECTOR LENGTH N` as `PIC 9(78)` | Byte vectors are exact byte transport data. A 32-byte preimage, digest, public key, signature, nonce, or message is not automatically a scalar field element. |
| scalar field value | `PIC 9(78) USAGE IS COMPUTATIONAL-X`, `ZK-FIELD-ELEMENT`, or `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT`, wrong-width numeric PICs, or byte-shaped PICs with scalar usage | Field elements are arithmetic scalars with backend range checks. Bytes-to-field conversion must be a future explicit intrinsic with visible failure semantics, not declaration sugar. |
| disclosure write | `MOVE source TO ledger-target WITH DISCLOSURE`; accepted alias `DISCLOSE source TO ledger-target` | `DISCLOSE ledger-target FROM source` | Privacy-boundary writes follow ordinary COBOL source-to-target movement. The reversed draft form is too easy to misread at a public-state boundary and must not be repaired by operand swapping. |
| fixed-width ZK boundary | overwide entry arguments and ledger snapshots are local `input-adapter` diagnostics; overwide witness returns are local `proof-setup` diagnostics | silent truncation, contract-level `REJECT-TRANSACTION`, or on-chain rejection for the same input-shape failure | The proof must be about the original value the caller or witness server supplied, not a silently truncated prefix. |

The type model is PIC/USAGE-first. The compiler keeps a canonical
`(PIC shape, USAGE interpretation, semantic domain)` record for every
storage item. Sugar may fill in that record, but it must not change the
domain or perform a hidden conversion:

| Source spelling | Canonical PIC / USAGE | Domain |
| --- | --- | --- |
| `PIC X(N)` | `PIC X(N)` | ordinary fixed byte/text field with checked maximum width at external boundaries; cryptographic byte intent requires explicit `USAGE IS OCTET-VECTOR` or sugar |
| `PIC X(N) USAGE IS OCTET-VECTOR` | `PIC X(N) USAGE IS OCTET-VECTOR` | exact byte vector |
| `OCTET-VECTOR LENGTH N` | `PIC X(N) USAGE IS OCTET-VECTOR` | exact byte vector |
| `PIC 9(78) USAGE IS COMPUTATIONAL-X` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | scalar field element |
| `ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | scalar field element |
| `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | scalar field element |

The tempting rule `OCTET-VECTOR LENGTH 32 => PIC 9(78)` is explicitly
not part of v1. It hides a bytes-to-field conversion inside a declaration
and erases whether the value should be checked as exact byte transport or
as a scalar field element. The misspelling `OCTET-ECTOR` may receive a
spelling suggestion, but it is not a compatibility spelling.

This is deliberately stricter than "hyper-authentic" COBOL-like storage
decoration. A declaration such as `05 SECRET-KEY PIC 9(78) USAGE IS
COMPUTATIONAL-X.` is syntactically meaningful for a scalar secret, but it
is the wrong declaration for a hash preimage unless the contract also
performs an explicit bytes-to-field conversion. That conversion is not a
v1 declaration shortcut.

In other words, `OCTET-VECTOR LENGTH 32` is shorthand for
`PIC X(32) USAGE IS OCTET-VECTOR`, while `ZK-FIELD-ELEMENT` is shorthand
for `PIC 9(78) USAGE IS COMPUTATIONAL-X`. They are two different source
domains with different adapter checks, intrinsic signatures, oracle
generators, and shrinkers.

That keeps the convenient ZK spelling without abandoning the PIC model:
the sugar fills in the missing `PIC` and `USAGE` fields, then the rest of
the compiler reasons over the canonical record. It does not select a
backend wire encoding by size. A 32-byte value can be hash input,
public-key material, a digest, or a scalar candidate; the declaration must
say which semantic domain is intended, and any bytes-to-field conversion
must be explicit source code.

The word "maximum" in the ordinary `PIC X(N)` row does not preserve
classic COBOL truncation. It only means shorter externally supplied byte
values may be accepted when the ABI marks the field as max-width. Values
longer than `N` bytes still fail before proof construction; exact
`OCTET-VECTOR` values must be exactly `N` bytes.

Applied to the bulletin-board sketch, the review resolution is:

- write deterministic hash computation as an intrinsic expression, for
  example `MOVE FUNCTION PERSISTENT-HASH(...) TO DERIVED-KEY`; reject the older
  `CALL "PERSISTENT-HASH" ... RETURNING ...` spelling under
  `MIDNIGHT-ZKIR-V1`;
- keep `PIC` / `USAGE` as the canonical type record. A hash preimage or
  public key is byte storage, so use `PIC X(32) USAGE IS OCTET-VECTOR`
  or the exact sugar `OCTET-VECTOR LENGTH 32`. A scalar field value uses
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`, `ZK-FIELD-ELEMENT`, or
  `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT`;
- do not combine those domains. `OCTET-VECTOR LENGTH 32 USAGE IS
  ZK-FIELD-ELEMENT` is invalid in v1, and `OCTET-VECTOR LENGTH 32`
  never desugars to `PIC 9(78)`;
- write disclosure as ordinary source-to-target movement:
  `MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE`, with
  `DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE` accepted as source
  sugar. Reject `DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE`;
- reject overwide public or witness boundary values locally before proof
  construction. A 100-byte argument for `PASSING-MESSAGE PIC X(64)` is
  `MIDNIGHT-SIZE-001` in the `input-adapter` phase, not a truncated
  64-byte success and not an on-chain rejection.

Canonical bulletin-board procedure fragments therefore look like this:

```cobol
05 SECRET-KEY    OCTET-VECTOR LENGTH 32.
05 SECRET-SCALAR ZK-FIELD-ELEMENT.

CALL "GET-LOCAL-WITNESS"
    RETURNING SECRET-KEY.

MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.

MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
```

The same hash expression is valid inside a property assertion because it
is ordinary CABOL expression syntax:

```cobol
EXPECT LEDGER AUTHOR-PUBLIC-KEY
    EQUAL TO FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK).
```

These older sketch forms are invalid-profile fixtures, not alternate
styles:

```cobol-invalid
CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY
    RETURNING DERIVED-KEY.

CALL "GET-LOCAL-WITNESS" USING SECRET-KEY.

DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.

05 SECRET-KEY OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.
```

The compiler must not treat those invalid-profile forms as a lenient
normalization problem. The correct response is a targeted diagnostic,
with a fix-it when the intended v1 source is obvious:

| Source form | Compiler response | Forbidden recovery |
| --- | --- | --- |
| `CALL "PERSISTENT-HASH" ... RETURNING target` | `MIDNIGHT-INTRINSIC-001`; suggest `MOVE FUNCTION PERSISTENT-HASH(...) TO target` | lowering it as a host callback or silently rewriting the AST |
| `CALL "GET-LOCAL-WITNESS" USING target` | `MIDNIGHT-WITNESS-002`; suggest explicit `RETURNING target` | treating the `USING` argument as an implicit by-reference output |
| `OCTET-ECTOR LENGTH N` | spelling diagnostic that suggests `OCTET-VECTOR LENGTH N` | accepting the misspelling as a compatibility alias |
| `OCTET-VECTOR LENGTH N` | canonicalize to `PIC X(N) USAGE IS OCTET-VECTOR` | canonicalizing to `PIC 9(78)` or any scalar-field storage |
| `OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT` | Midnight type diagnostic because byte transport and scalar arithmetic are mixed | choosing either side of the conflict implicitly |
| `DISCLOSE target FROM source` | parser/target diagnostic; suggest `MOVE source TO target WITH DISCLOSURE` or `DISCLOSE source TO target` | swapping operands and continuing |
| overwide boundary value | local `MIDNIGHT-SIZE-001` in `input-adapter` or `proof-setup` | truncating to fit, reporting `REJECT-TRANSACTION`, or submitting an on-chain verifier failure |

Compiler records must preserve those distinctions after parsing. The
normalized AST/IR should not just remember that a value is "32 bytes" or
that a statement is a "ledger write"; it should carry the source form
that matters for diagnostics:

- `FUNCTION PERSISTENT-HASH(...)` is an intrinsic-expression node, never
  a string-named host-call node with a special callee;
- `OCTET-VECTOR LENGTH N` desugars to a byte-vector
  `PIC X(N) USAGE IS OCTET-VECTOR` record, while `ZK-FIELD-ELEMENT`
  desugars to a scalar-field `PIC 9(78) USAGE IS COMPUTATIONAL-X`
  record;
- `MOVE source TO target WITH DISCLOSURE` and
  `DISCLOSE source TO target` normalize to the same source-to-target
  disclosure node, while `DISCLOSE target FROM source` never reaches
  that node;
- local boundary diagnostics carry the original supplied width/kind,
  expected canonical type, normalized boundary name, source span, stable
  code, and failure phase. They must not carry a silently truncated value
  into later proof artifacts.

Failure-phase vocabulary is also normative:

| Phase | Meaning | Example |
| --- | --- | --- |
| `compile` | source is invalid before artifact generation | `CALL "PERSISTENT-HASH"` under `MIDNIGHT-ZKIR-V1` |
| `input-adapter` | public scenario input does not match ABI metadata | caller supplies 100 bytes for `PASSING-MESSAGE PIC X(64)` |
| `proof-setup` | witness value does not match ABI metadata | witness returns 33 bytes for `OCTET-VECTOR LENGTH 32` |
| `contract-reject` | CABOL procedure reached `REJECT-TRANSACTION CODE ...` | author hash mismatch |
| `verifier-reject` | submitted public proof/input fails verifier checks | malformed public proof artifact |

Only `verifier-reject` is an on-chain rejection. `input-adapter` and
`proof-setup` failures are local ZK circuit generation failures before a
proof exists, and `contract-reject` is a deliberate CABOL circuit branch
that lowers to a public assertion failure with a stable code.
User-facing tooling may summarize `input-adapter` and `proof-setup`
failures as "ZK circuit generation errors", but artifacts, diagnostics,
and property expectations must still preserve the exact phase.

For a source or scenario string literal, the checked width is the lowered
ABI byte width after the configured source encoding. A 100-character
ASCII message passed to `PASSING-MESSAGE PIC X(64)` is a 100-byte
adapter value, so it is an `input-adapter` failure before `PROCEDURE
DIVISION` begins. For non-ASCII text, the encoded byte width is the
acceptance rule; character count is only diagnostic context. No circuit
witness is assembled, no proof is produced, no transaction is submitted,
and contract code cannot catch or reclassify the failure with
`REJECT-TRANSACTION`.

When this document says the local CABOL/Midnight toolchain "throws a ZK
circuit generation error", it means the boundary adapter or proof setup
returns a structured diagnostic such as `MIDNIGHT-SIZE-001` and stops
before witness assembly or proof construction. It does not mean a
`.cabol` procedure exception, a COBOL-style `ON SIZE ERROR` branch, a
contract-level `REJECT-TRANSACTION`, a truncating runtime move, or an
on-chain verifier rejection.

Implementation artifacts must preserve the same distinctions:

- the AST separates intrinsic `FUNCTION PERSISTENT-HASH(...)`
  expressions from host `CALL` statements;
- declaration metadata carries source spelling, canonical `PIC`,
  canonical `USAGE`, semantic domain, and exact-width policy;
- ABI manifests expose that metadata so input adapters and witness
  adapters reject bad values before proof construction;
- disclosure lowering records `DisclosureMove(source, target)` and never
  repairs `DISCLOSE target FROM source` by swapping operands;
- source maps and diagnostics point at the supplied source form while
  offering fix-its such as `FUNCTION PERSISTENT-HASH(...)` or
  `MOVE source TO target WITH DISCLOSURE`;
- property replay and direct-ZKIR plans consume canonical metadata rather
  than inferring byte/scalar domains from names or backend-sized
  encodings.

Implementation checkpoints for these decisions:

- parser diagnostics reject `CALL "PERSISTENT-HASH"` and
  `CALL PERSISTENT-HASH` under `MIDNIGHT-ZKIR-V1` with a fix-it to
  `FUNCTION PERSISTENT-HASH(...)`; the same intrinsic expression node is
  accepted in procedure expressions and property `EXPECT` expressions;
- declaration expansion records both source spelling and canonical
  storage intent. `OCTET-VECTOR LENGTH N` expands only to
  `PIC X(N) USAGE IS OCTET-VECTOR`; `ZK-FIELD-ELEMENT` expands only to
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`; mixed forms are typed errors,
  not heuristic coercions;
- disclosure parsing creates one normalized `DisclosureMove(source,
  target)` node for `MOVE source TO target WITH DISCLOSURE` and
  `DISCLOSE source TO target`. The rejected `DISCLOSE target FROM
  source` form must remain visible in diagnostics and invalid-profile
  tests; it is never recovered by swapping operands;
- the local input adapter and witness setup validate the original value
  supplied at the proof boundary. They report phase-qualified diagnostics
  such as `MIDNIGHT-SIZE-001` before proof construction and never produce
  a truncated value for the circuit to prove;
- Compact, direct-ZKIR, ABI, sourcemap, manifest, and property replay
  artifacts all carry enough canonical metadata to distinguish byte
  vectors, field scalars, ordinary `PIC X(N)` storage, source-level
  rejection paths, and local adapter/proof-setup failures.

## Target Names

Every CABOL source file must declare its compiler target in the
`ENVIRONMENT DIVISION` / `CONFIGURATION SECTION`:

```cobol
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET.       CARDANO-UPLC-V3.
```

or:

```cobol
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET.       MIDNIGHT-ZKIR-V1.
```

There is no implicit default in the planned target-aware language. CABOL
is not released yet, so the project can make this breaking change before
external users depend on legacy behavior.

### Naming Rationale

Use the pattern `PLATFORM-ARTIFACT-VERSION`:

- `CARDANO-UPLC-V3`
- `MIDNIGHT-ZKIR-V1`

`CARDANO-UPLC-V3` is preferred over `PLUTUS-UPLC-V3` because UPLC
already means Untyped Plutus Core. `CARDANO` names the host ledger and
script-context semantics, while `V3` names the current Plutus/Cardano
script context family.
This also keeps the target-name pattern aligned with `MIDNIGHT-ZKIR-V1`:
the left half names the platform semantics, the middle names the emitted
core artifact, and the suffix names the version family.

## Source Authority and CLI

The source directive is authoritative.

- `cabol compile` reads the target from the source and dispatches to the
  corresponding backend.
- v1 should not include a CLI target override. A source/CLI conflict
  class can be added later only if there is a concrete build-system need.
- Cardano-only commands require `CARDANO-UPLC-V3`: `run`, `blueprint`,
  `cip171`, and `--blaster`.
- Missing or unknown targets are parser or validation errors with the
  two canonical target spellings in the diagnostic.

## Target Compatibility

`CARDANO-UPLC-V3` owns the existing backend:

- Plutus V3 script purposes;
- UPLC output;
- source maps;
- CIP-57 blueprint generation;
- CIP-0171 source manifests;
- Blaster theorem artifact generation;
- `pluc` execution.

`MIDNIGHT-ZKIR-V1` owns a new backend:

- Midnight-style public ledger state;
- private witness values;
- exported entry-point circuits;
- explicit disclosure;
- Compact-compatible output;
- ZKIR and keys through the Compact toolchain when available.

The compiler must reject target-incompatible source:

- `SCRIPT-PURPOSE`, Cardano linkage context records, `SELECT
  UTXO-REFERENCE`, `VALIDATE`, legacy Cardano `REJECT`, Cardano
  `ASSERT` forms, `INSPECT ... FOR ANY ASSET`, and Blaster annotations
  are Cardano-only in v1 and fail under `MIDNIGHT-ZKIR-V1` with
  `MIDNIGHT-TARGET-001`.
- `LEDGER-STORAGE`, `WITNESS-STORAGE`, `ENTRY-POINT`,
  `WITH DISCLOSURE`, `DISCLOSE`, `EXIT-CIRCUIT`, and
  `REJECT-TRANSACTION` are Midnight-only in v1.

## Midnight Source Model

### Storage Sections

`WORKING-STORAGE SECTION` remains local scratch and constant storage.

`LEDGER-STORAGE SECTION` declares public contract state. Writes to this
section cross a visibility boundary.

`WITNESS-STORAGE SECTION` declares private local values. Values read
from witness callbacks and values derived from witness fields are
private-tainted unless explicitly disclosed at a boundary.

Example:

```cobol
       DATA DIVISION.

       WORKING-STORAGE SECTION.
       01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                                  VALUE "bboard:pk:".

       LEDGER-STORAGE SECTION.
       01  BOARD-PUBLIC-STATE.
           05  BOARD-STATUS        PIC 9 VALUE 0.
           05  CURRENT-MESSAGE     PIC X(64) VALUE SPACES.
           05  AUTHOR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32.

       WITNESS-STORAGE SECTION.
       01  LOCAL-USER-SECRETS.
           05  SECRET-KEY          OCTET-VECTOR LENGTH 32.
```

### Types

CABOL should keep PIC/USAGE as the canonical source type layer and add
syntactic sugar only where the expansion is exact and unsurprising. The
parser should desugar the convenient forms before type checking so the
rest of the compiler sees one representation.

The canonical model is still PIC/USAGE. The sugar exists so Midnight
authors can say what they mean without repeating the full storage shape
everywhere:

- `OCTET-VECTOR LENGTH N` fills in byte storage:
  `PIC X(N) USAGE IS OCTET-VECTOR`.
- `ZK-FIELD-ELEMENT` fills in scalar storage:
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`.
- `USAGE IS ZK-FIELD-ELEMENT` is only a scalar-field usage alias on an
  explicit numeric PIC; it is not a byte-vector usage.

This is the critical "PIC-first" interpretation: the compiler's
canonical type is a structured pair of shape and backend interpretation,
not a single fallback numeric representation. `OCTET-VECTOR LENGTH N`
fills in an alphanumeric byte shape, `PIC X(N)`, while
`ZK-FIELD-ELEMENT` fills in a numeric field shape, `PIC 9(78)`. Treating
the octet-vector sugar as shorthand for `PIC 9(78)` would be a
byte-to-field coercion, not a declaration desugaring.

Those are source-level type declarations, not conversion operations.
Converting bytes to a field element, if CABOL later supports it, must be
a visible intrinsic with explicit failure semantics.

V1 type policy:

- `PIC X(N) USAGE IS OCTET-VECTOR` is the canonical byte-vector form.
- `OCTET-VECTOR LENGTH N` is sugar for that byte-vector form.
- `PIC 9(78) USAGE IS COMPUTATIONAL-X` is the canonical field-element
  form.
- `ZK-FIELD-ELEMENT` is sugar for that field-element form.
- `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` is also accepted as a
  COBOL-like usage spelling for the same scalar-field form.
- A byte vector is transport data. A field element is arithmetic data.
  The compiler must not silently reinterpret either one as the other.
- Choose the spelling from the value's semantics. A hash preimage,
  public key, hash digest, or message fragment is normally a byte
  vector. A backend scalar used for field arithmetic is a field element.

Desugaring must happen before type checking, and the resulting canonical
type must be visible to later compiler phases, the property-test
generator, and shrinkers. That prevents the testing infrastructure from
shrinking a byte preimage as a field scalar or accepting a field element
without a modulus check.

The desugaring is source sugar over CABOL storage declarations, not a
backend coercion. In particular, `OCTET-VECTOR LENGTH N` is equivalent
to a fixed byte field with byte-vector usage:

```text
OCTET-VECTOR LENGTH N  =>  PIC X(N) USAGE IS OCTET-VECTOR
```

Only field-element sugar expands to the backend scalar representation:

```text
ZK-FIELD-ELEMENT       =>  PIC 9(78) USAGE IS COMPUTATIONAL-X
```

The compiler should keep the post-desugaring canonical type and enough
source-intent metadata to produce good diagnostics. For example, a
generator bug that shrinks a byte-vector secret as a scalar should be
reported as a byte/scalar conflation, not as a mysterious modulus or
length failure.

Canonical byte-vector form:

```cobol
05 SECRET-KEY PIC X(32) USAGE IS OCTET-VECTOR.
```

Sugar:

```cobol
05 SECRET-KEY OCTET-VECTOR LENGTH 32.
```

Canonical field-element form:

```cobol
05 SOME-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

Sugar:

```cobol
05 SOME-FIELD ZK-FIELD-ELEMENT.
```

Usage alias:

```cobol
05 SOME-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.
```

Expansion table:

| Source spelling | Canonical form | Meaning |
| --- | --- | --- |
| `OCTET-VECTOR LENGTH N` | `PIC X(N) USAGE IS OCTET-VECTOR` | exactly `N` uninterpreted bytes |
| `ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | backend-native scalar field element |
| `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | backend-native scalar field element |

Important distinction:

- `OCTET-VECTOR LENGTH 32` is a fixed 32-byte vector.
- `ZK-FIELD-ELEMENT` is a scalar in the backend field and must be
  range-checked against that field's modulus.
- A 32-byte vector is not automatically a valid field element, so bare
  `OCTET-VECTOR LENGTH 32` must not desugar to `PIC 9(78)`.

Rejected desugaring. This is an invalid rule, not an alternate
backend representation:

```text
INVALID: do not map OCTET-VECTOR LENGTH 32 to PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

That expansion would erase the difference between byte transport and
field arithmetic. It would also make length checks and field-modulus
checks ambiguous. The only shorthand that expands to
`PIC 9(78) USAGE IS COMPUTATIONAL-X` is `ZK-FIELD-ELEMENT`.

This matches Compact's own type split. `Bytes<N>` is an exact-length byte
vector type, `Field` is a scalar field type, and `persistentHash<T>`
returns `Bytes<32>`. When Compact code needs to move from a persistent
hash result to a field value, it uses an explicit conversion such as
`degradeToTransient(x: Bytes<32>): Field`; CABOL should follow the same
discipline instead of hiding a bytes-to-field conversion inside
declaration sugar. See the current Compact reference and standard
library documentation:

- <https://docs.midnight.network/compact/reference/compact-reference>
- <https://docs.midnight.network/compact/standard-library/exports>

The bulletin-board `SECRET-KEY` is a hash preimage carried as bytes, so
it should be declared as an octet vector:

```cobol
05 SECRET-KEY PIC X(32) USAGE IS OCTET-VECTOR.
```

or with the exact sugar:

```cobol
05 SECRET-KEY OCTET-VECTOR LENGTH 32.
```

It should not be declared as `PIC 9(78) USAGE IS COMPUTATIONAL-X`
unless the contract is doing scalar-field arithmetic with the secret.

Use the field-element spelling only when the value is semantically a
scalar:

```cobol
05 SECRET-SCALAR PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

or:

```cobol
05 SECRET-SCALAR ZK-FIELD-ELEMENT.
```

If a future source form needs to express a byte transport encoding that
must also be interpreted as a field element, that should be a separate
feature with explicit conversion and range-checking semantics. It
should not be smuggled into a declaration by combining byte-vector and
field-element sugar.

```cobol
05 SECRET-BYTES  OCTET-VECTOR LENGTH 32.
05 SECRET-SCALAR ZK-FIELD-ELEMENT.

MOVE FUNCTION BYTES-TO-FIELD(SECRET-BYTES)
    TO SECRET-SCALAR.
```

`BYTES-TO-FIELD` is illustrative future syntax. The important v1 rule is
that this declaration is rejected or reserved:

```cobol-invalid
05 SECRET-SCALAR OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.
```

It tries to state both "exactly 32 uninterpreted bytes" and "backend
scalar field element" in one type. Those are different checks and
different shrinking domains for property tests.

`COMPUTATIONAL-X` is the planned CABOL usage class for backend-native
ZK field arithmetic. It should be target-specific and rejected under
`CARDANO-UPLC-V3` until a Cardano meaning is specified.

### Entry Points

Midnight contracts use entry points instead of the current single
Cardano validator entry shape:

```cobol
       PROCEDURE DIVISION.

       ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
           ...
           EXIT-CIRCUIT.
```

Rules:

- an entry point exports one circuit;
- `USING` identifiers must be declared in `LINKAGE SECTION`; a
  `WORKING-STORAGE`, `LEDGER-STORAGE`, or `WITNESS-STORAGE` item in the
  public entry argument list reports `MIDNIGHT-ENTRY-ARG-002`;
- entry-point arguments are public unless a future syntax explicitly
  marks them private;
- `EXIT-CIRCUIT` is successful completion;
- bare `GOBACK` and `GO-BACK` are accepted as legacy COBOL-style aliases
  for successful completion and lower to the same empty circuit result;
- `GOBACK RETURNING value` lowers to a Compact circuit return whose
  type is inferred from `value`; this return value is public at the
  circuit boundary, so `value` must not be witness-tainted;
- an entry circuit that uses `GOBACK RETURNING` must return a value of
  the same Compact type, or reject, on every path. Bare `GOBACK`,
  `ACCEPT`, and `EXIT-CIRCUIT` are diagnostics in that same circuit
  because they return `[]`;
- witness-tainted control flow must not choose between public
  `GOBACK RETURNING` results, even when each returned operand is public.

### Intrinsics and Witness Calls

Use `FUNCTION` for deterministic, side-effect-free intrinsics:

```cobol
MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.
```

`PERSISTENT-HASH` is an intrinsic function in the COBOL-85 sense. It
must not be modeled as `CALL "PERSISTENT-HASH"` because it has no host
side effect, should be available to the property-test oracle, and should
lower to deterministic circuit operations.

The same expression form is used in contracts and properties:

```cobol
EXPECT LEDGER AUTHOR-PUBLIC-KEY
    EQUAL TO FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK).
```

There should not be one spelling for executable CABOL and a different
spelling for property expectations. Pure circuit computation is always a
`FUNCTION` expression. `EQUAL TO FUNCTION PERSISTENT-HASH(...)` is not a
property-only invention; it is ordinary CABOL expression syntax using
COBOL-85 style intrinsic functions.

Initial intrinsic signature:

| Intrinsic | Kind | Input policy | Result |
| --- | --- | --- | --- |
| `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)` | pure deterministic expression | byte-vector domain separator plus byte-vector preimage; exact widths are checked before proof construction when inputs come from linkage or witnesses | `OCTET-VECTOR LENGTH 32` |
| `FUNCTION SHA-256(BYTES)`, `SHA2-256`, `SHA3-256`, `BLAKE2B-256`, `KECCAK-256` | pure cryptographic byte-vector expression | exactly one byte-vector argument; non-byte arguments are compile diagnostics under `MIDNIGHT-ZKIR-V1` | `OCTET-VECTOR LENGTH 32` |
| `FUNCTION BLAKE2B-224(BYTES)` | pure cryptographic byte-vector expression | exactly one byte-vector argument; assignment targets must be `OCTET-VECTOR LENGTH 28` | `OCTET-VECTOR LENGTH 28` |
| `FUNCTION VERIFY-ED25519(PK, MSG, SIG)`, `VERIFY-ECDSA-SECP256K1`, `VERIFY-SCHNORR-SECP256K1` | pure cryptographic verifier expression | exactly three byte-vector arguments: public key, message, signature | `BOOLEAN` |

The CABOL intrinsic is intentionally source-friendly and may take the
domain separator and preimage as separate expression arguments. The
Midnight backend lowers that expression by packing the arguments into a
Compact value suitable for `persistentHash<T>(value)`, not by emitting a
host callback. This keeps the source form COBOL-native while preserving
Compact's typed hash API.

The exact hash algorithm and Compact lowering are backend concerns, but
the source contract sees an ordinary expression. That is what makes both
of these forms valid without a property-only special case:

```cobol
MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.

EXPECT LEDGER AUTHOR-PUBLIC-KEY
    EQUAL TO FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SK).
```

Because `FUNCTION PERSISTENT-HASH(...)` is an expression, it can also
be used directly in comparisons and conditions without an intermediate
temporary when the surrounding statement allows an expression. A
temporary is still often clearer when the value is later disclosed or
referenced more than once.

This form is therefore invalid under `MIDNIGHT-ZKIR-V1`:

```cobol-invalid
CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY
    RETURNING DERIVED-KEY.
```

The compiler should reject it with a target diagnostic and suggest:

```cobol
MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.
```

Recommended diagnostic code:

```text
MIDNIGHT-INTRINSIC-001: PERSISTENT-HASH is a deterministic intrinsic;
use FUNCTION PERSISTENT-HASH(...) instead of CALL "PERSISTENT-HASH".
```

This is not merely a pretty-printer preference. `FUNCTION
PERSISTENT-HASH(...)` is an expression in the COBOL-85
intrinsic-function sense: it can appear on the right side of `MOVE`,
inside an `IF` condition, in a `COMPUTE` expression if the result type
fits, and in an `EXPECT` clause used by the property harness. `CALL` is
reserved for operations whose behavior is not a pure expression in the
source model, such as host-provided witness reads.

Use `CALL` for effectful host or local-context operations:

```cobol
CALL "GET-LOCAL-WITNESS"
    RETURNING SECRET-KEY.
```

Witness `CALL`s must be declared or inferred as witness callbacks in
the Midnight IR. Their results are private-tainted.

The existing CABOL Data-destructuring CALL family is a narrow
compatibility exception. These names are deterministic primitives, not
witness callbacks:

```cobol
CALL "data-constr-tag" USING RAW-DATUM
    RETURNING CONSTR-TAG.
CALL "data-constr-field-int" USING RAW-DATUM 0
    RETURNING FIELD-NUM.
CALL "data-constr-field-bytes" USING RAW-DATUM 1
    RETURNING FIELD-BYTES.
CALL "data-constr-field-data" USING RAW-DATUM 2
    RETURNING FIELD-DATA.
```

Under `MIDNIGHT-ZKIR-V1`, the lowerer emits those as Compact helper
expressions (`data_constr_tag(...)`, `data_constr_field_int(...)`,
`data_constr_field_bytes(...)`, and `data_constr_field_data(...)`).
They must not create witness declarations. Each form requires a
`RETURNING` target. The field forms require a literal, non-negative field
index so the target type can drive the generated Compact expression and
the property-test oracle can shrink the same operation deterministically.

New source should prefer `EVALUATE MATCHING` for constructor dispatch
when pattern matching is clearer. The direct CALL family remains valid
because it is already part of the CABOL Cardano/Data surface and is the
desugared shape used by `EVALUATE MATCHING`.

## Disclosure Syntax

Canonical disclosure syntax:

```cobol
MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
```

Accepted alias:

```cobol
DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE.
```

The older `DISCLOSE destination FROM source` draft form is not used.
It is deliberately rejected because it reverses the order used by both
ordinary `MOVE source TO target` and the accepted `DISCLOSE source TO
target` alias.

Rejected example:

```cobol-invalid
DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.
```

Accepted rewrites:

```cobol
MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE.
```

Rationale:

- `MOVE ... TO ...` matches COBOL data movement.
- `WITH DISCLOSURE` marks the privacy boundary explicitly.
- `DISCLOSE source TO target` is readable as an alias but less
  COBOL-native.

The alias is only syntactic sugar. After parsing, both forms should
produce the same disclosure-move node, with the source and target order
matching ordinary COBOL `MOVE source TO target`.

Suggested normalized IR shape:

```text
DisclosureMove {
  source = PASSING-MESSAGE;
  target = CURRENT-MESSAGE;
}
```

Both accepted source spellings above produce that shape. The rejected
`DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE` form must not be
normalized by guessing the author's intended direction, because a wrong
guess at a privacy boundary can disclose the wrong value.

Ledger writes from `PROCEDURE DIVISION` must be explicit disclosures.
A plain `MOVE source TO ledger-storage-field` is a target error under
`MIDNIGHT-ZKIR-V1`, because it hides a public-state transition behind
ordinary local assignment syntax.

Disclosure does not itself make arbitrary values public. It is an
author assertion that a private-tainted value is intentionally crossing
a public boundary. The compiler still decides whether the boundary is
valid and emits diagnostics when the flow is unsafe.

## Rejection and Diagnostics

Midnight rejection should use structured codes:

```cobol
REJECT-TRANSACTION
    BECAUSE "NOT THE AUTHOR"
    CODE "BB-AUTH-001"
```

Rules:

- `CODE` is required for explicit rejection under `MIDNIGHT-ZKIR-V1`;
- `BECAUSE` is local diagnostic metadata;
- rejection text does not enter ledger state or the proof transcript;
- `DISPLAY` is local-only diagnostic metadata and may not reference
  witness-tainted values;
- generated artifacts carry source spans and stable codes so local
  tooling can map proof-generation failures back to CABOL source.

Failure classes:

1. **Compile-time target errors**

   Unsupported constructs, unknown targets, or unsafe privacy flows.

2. **Local input-adapter/proof-setup errors**

   ABI shape failures, bad witness shape, duplicate supplied boundary
   names, or oversized inputs before a transaction is submitted.

3. **On-chain verifier rejections**

   Public proof or input verification failure. Public artifacts should
   rely on stable codes and source-map metadata, not private text.

Logging policy:

- local compile/proof/input failures may show `BECAUSE`, `DISPLAY`, and
  source-level names when they are not witness-tainted;
- local failures must not include private witness values, raw secrets,
  or hashes that were not intentionally disclosed;
- size and shape diagnostics should report the declared field, canonical
  `PIC` / `USAGE`, expected width or range, supplied width or kind,
  failure phase, stable diagnostic code, and source span. They should
  not print the offending payload unless the value is already public and
  the user explicitly enables a local debug mode;
- a local failure must stop proof construction and transaction
  submission;
- on-chain artifacts should carry stable codes and source-map references
  only. Human-readable private diagnostic text stays local.
- an input-adapter or proof-setup failure is not an on-chain rejection.
  Tooling should render a 100-byte `PIC X(64)` entry argument as
  `MIDNIGHT-SIZE-001` or the exact local input diagnostic, not as a
  transaction rejection, not as a `REJECT-TRANSACTION`, and not as a
  verifier failure.
- duplicate supplied boundary names are local input errors. The adapter
  must not use "first wins" or "last wins" host-list order for
  entry-point arguments or ledger snapshots; aliases such as
  `PASSING-MESSAGE` and `passing_message` still identify the same ABI
  field and therefore collide. Ledger `MAP-OF` snapshots must also have
  unique keys; duplicate map keys are reported by entry position, not by
  printing key payloads.

## Fixed-Width and Truncation Policy

`MIDNIGHT-ZKIR-V1` must not silently truncate. Classic COBOL truncation
is intentionally not preserved at a blockchain or ZK circuit boundary.

- overwide compile-time literals fail compilation;
- overwide entry-point arguments fail in the local `input-adapter`
  phase;
- overwide witness values fail in local `proof-setup`;
- `OCTET-VECTOR LENGTH N` requires exact length unless an explicit
  padding or truncation intrinsic is used;
- shorter `PIC X(N)` values are accepted only where the lowered ABI
  defines the field as max-width or the source uses an explicit padding
  operation. The adapter must not invent padding for exact-width values;
- `MOVE source TO fixed-width-target`, including `MOVE ... WITH
  DISCLOSURE`, emits a size/range check before assignment rather than
  compiling to a truncating move.
- the failure is classified before circuit execution when the value
  enters through the external entry-point adapter, so CABOL contract code
  cannot catch it with `REJECT-TRANSACTION`.
- there is no compatibility mode that turns this back into classic
  COBOL truncation. If truncation is ever wanted, it must be an
  explicitly named intrinsic whose result size is visible in the source.

The phase matters:

| Case | Failure phase | Example code |
| --- | --- | --- |
| Literal wider than declared storage | compile-time validation | `05 M PIC X(64) VALUE "...100 bytes..."` |
| Statically known overwide source moved into fixed storage | compile-time validation when provable, otherwise `input-adapter` or `proof-setup` | `MOVE TOO-LONG TO CURRENT-MESSAGE WITH DISCLOSURE` |
| External entry-point argument wider than its declared linkage field | `input-adapter` | caller supplies 100 bytes for `PIC X(64)` |
| Duplicate supplied entry-point argument, ledger state field, or map snapshot key | `input-adapter` | caller supplies both `PASSING-MESSAGE` and `passing_message`, or repeats a `MAP-OF` key |
| Witness callback returns an overwide value | `proof-setup` | witness server returns 33 bytes for `OCTET-VECTOR LENGTH 32` |
| Public proof or public input fails verifier checks | on-chain rejection | malformed public transaction/proof artifact |

Only the last case is an on-chain rejection. The earlier cases are local
errors and must not produce a proof or submitted transaction.

The input adapter must validate the original supplied value, not the
value after a COBOL-style move. If a caller supplies 100 bytes for a
`PIC X(64)` argument, the adapter sees 100 bytes and raises a local
error. It must not first truncate to 64 bytes and then present the
truncated value to the circuit.

The same rule applies to source-language assignments that cross a fixed
width boundary inside the circuit. A `MOVE source TO target`, including
`MOVE source TO target WITH DISCLOSURE`, is a checked assignment in the
Midnight profile. When the compiler can prove the width mismatch from
source literals or static local values, it should report a compile-time
diagnostic. When the bad value is supplied by the caller, a witness
server, or a ledger snapshot, the adapter reports the corresponding local
phase before proof construction. None of these paths silently inherit
COBOL truncation.

CABOL exposes this rule through the Midnight input-adapter API. The
adapter validates supplied entry-point arguments and witness callback
returns against the lowered IR / manifest ABI before proof construction.
Phase-aware adapter entry points attach `input-adapter` to entry-point
argument and ledger snapshot diagnostics, and `proof-setup` to witness
callback return diagnostics; compatibility entry points still return the
plain diagnostic list for existing callers.
For fixed byte values, ordinary `PIC X(N)` arguments reject overwide
values and `OCTET-VECTOR LENGTH N` values require exactly `N` bytes.
Under `MIDNIGHT-ZKIR-V1`, the boundary check is expressed in lowered ABI
bytes after the configured source encoding. The bulletin-board example
usually says "100 characters" only for an ASCII fixture where 100
characters also encode to 100 bytes; a non-ASCII input should report the
encoded byte width, and tooling may also include the source character
count as secondary local context.
Focused lowering coverage now pins the source-literal side of this rule:
a UTF-8 two-byte literal moved into `PIC X(1)` produces
`MIDNIGHT-SIZE-001` and reports the supplied literal as 2 bytes, so the
compiler cannot accidentally validate by source character count.
Witness returns use the same target declaration rule, so an overwide
`GET-LOCAL-WITNESS` result fails during local proof setup before the
Compact or ZKIR proof path sees the value.
The adapter also rejects duplicate supplied entry-point arguments and
duplicate ledger snapshot fields with `MIDNIGHT-INPUT-004`, after
normalizing COBOL and Compact naming conventions. Ledger `MAP-OF`
snapshots reject duplicate keys with the same code. These checks keep a
proof boundary from depending on host-side ordering.

Example:

```text
privacy_bulletin_board.cabol:42:16:
  error [MIDNIGHT-SIZE-001]:
  PASSING-MESSAGE is PIC X(64), but caller supplied 100 bytes.
  MIDNIGHT-ZKIR-V1 does not silently truncate or pad fixed-width values before proof construction.
```

Classic COBOL truncation is not appropriate for a ZK circuit boundary:
it can make the proven statement differ from the author's intended
statement while still producing apparently valid artifacts.

For example, if `PASSING-MESSAGE` is `PIC X(64)` and the caller supplies
100 bytes to `POST-MESSAGE`, the generated local input adapter must
raise `MIDNIGHT-SIZE-001` before proof construction. No proof should be
created, no transaction should be submitted, and this should not be
reported as an on-chain rejection.

Because the entry-point adapter rejects the input before procedure
execution starts, contract code cannot handle this case with
`REJECT-TRANSACTION`; properties should assert the local phase explicitly,
for example
`EXPECT INPUT-ERROR CODE "MIDNIGHT-SIZE-001" PHASE "input-adapter"`,
rather than `EXPECT REJECTS`.

The distinction is intentional:

- `REJECT-TRANSACTION` describes a contract decision reached during
  circuit execution, such as "board already occupied" or "not the
  author".
- `MIDNIGHT-SIZE-001` describes an invalid scenario or proof input. The
  circuit is not run, so no branch in the CABOL procedure can catch or
  convert it into a structured transaction rejection.

The same adapter owns non-byte ABI validation. `Uint<N>` public inputs
and witness returns accept integer values only and reject negative
values with a local input diagnostic. Scalar `Field` ABI slots from
`COMPUTATIONAL-X` / `ZK-FIELD-ELEMENT` accept decimal string payloads
only. The pinned Compact v1 maximum Field value is
`52435875175126190479447740508185965837690552500527637822603658699938581184512`,
so adapters require `0 <= n <= maxField`; negative, non-decimal, and
over-modulus values fail locally. Raw `USAGE DATA` slots keep the
existing non-empty data-payload path and do not claim scalar Field range
semantics. These are proof setup failures, not contract decisions and
not on-chain verifier rejections.

The adapter also validates public ledger snapshots used for local proof
setup and public entry arguments supplied through `LINKAGE SECTION`.
Whole-contract validation remains available for tools that snapshot every
`LEDGER-STORAGE` item. Local proof runners should instead use the
entry-specific ledger snapshot validator derived from the same per-circuit
ledger reads as `proofPlan.localProofInputs.ledgerSnapshots`; for example,
`POST-MESSAGE` only needs `BOARD-STATUS`, while `CLEAR-MESSAGE` needs both
`BOARD-STATUS` and `AUTHOR-PUBLIC-KEY`. Every supplied ledger item must
match a required snapshot field, required fields must be present, and
`MAP-OF` ledger values are checked entry-by-entry against their declared
key/value domains. Read-only `LINKAGE MAP-OF` entry arguments use the same
map validation before circuit execution. For example, `MAP-OF BYTESTRING
TO INTEGER` requires each key to be an exact 32-byte value and each value
to be a non-negative integer. Bad ledger snapshots or public map inputs
are local proof-input diagnostics; they do not run the CABOL procedure and
cannot be caught by `REJECT-TRANSACTION`.

## Backend Architecture

The planned v1 path is:

```text
CABOL source
  -> parser / validation
  -> CABOL Midnight IR
  -> privacy-flow analysis
  -> generated Compact source
  -> compactc
  -> zkir / keys / managed contract artifacts
```

The direct ZKIR backend is intentionally deferred. Emitting raw ZKIR in
v1 would require CABOL to own the full Midnight contract ABI, exported
circuit layout, ledger state encoding, witness callback interface,
disclosure analysis, proving-key generation, verifier-key generation,
and DApp runtime conventions immediately. The Compact route lets CABOL
stabilize source syntax and IR semantics while using the official
artifact generator as an executable reference.

This is a staging decision, not a claim that CABOL cannot compile
straight to ZKIR. CABOL should eventually be able to lower its Midnight
IR directly once the project can state and test the same ABI and proof
artifact contract that the Compact toolchain currently owns. Until then,
the direct-ZKIR plan, draft instruction stream, wire-program artifact,
encoder-input handoff, raw-preview artifact, and comparison handoff are
compiler-development artifacts: they make the future raw emitter's input
and readiness checks reproducible without pretending to be official
`.zkir` / `.bzkir` output.

The first direct raw-ZKIR milestone should therefore be limited to
circuits whose semantics are already closed over public deterministic
expressions: no ledger storage, no witness callbacks, no disclosure
boundary, no contract rejection branch, and no toolchain-owned key
generation requirements. Ledger-touching circuits such as the bulletin
board should stay Compact-backed until CABOL owns the public-state ABI,
local input adapter, and proof/key lifecycle end to end.

Direct ZKIR should be revisited after:

- the Midnight IR has golden tests;
- privacy-flow analysis has negative tests;
- Compact-generated `.bzkir` artifacts exist as reference outputs;
- pure-circuit CABOL fragments can be compared against Compact output.

## Remaining Work To Full Midnight/ZKIR

This section is the authoritative execution checklist for finishing
full Midnight/ZKIR support. The current implementation already has a
Compact-managed Midnight backend and a rich experimental direct-ZKIR
handoff. That is not the same as full support. Full support means CABOL
can compile `MIDNIGHT-ZKIR-V1` source into official Midnight proof
artifacts with a specified ABI, reproducible manifests, local proof input
validation, comparison evidence, and property replay coverage.

Completion must be proven by artifacts and tests, not by the presence of
experimental handoff files. In particular, an official direct path must
not keep `officialZkir: false`, must not keep `rawZkirEmitted: false`,
and must not depend on undocumented Compact runtime behavior for ABI,
ledger, witness, proof, or key conventions.

The checklist is ordered. Later phases may be prototyped early, but a
phase should not be called done until its exit criteria are met.

### Current Critical Path TODO (2026-07-07)

This is the short execution order for the remaining work. The detailed
phase sections below define the full deliverables and exit criteria.

1. Keep the baseline guard green after every slice:
   `dune exec test/test_midnight.exe`,
   `dune exec test/lsp/test_compile_helper.exe`,
   `dune exec test/property/test_compiler_properties.exe`,
   `dune exec test/property/test_generated_properties.exe`,
   `dune build @all`, and `git diff --check`.
2. Treat MZK-A through MZK-D as closed or ongoing guard work, not as
   work to rediscover: the standalone ABI sidecar, ABI-only negative
   adapter validation, explicit backend modes, fail-closed official mode,
   proof-tool contract metadata, and official-direct generation decision
   already exist at HEAD.
3. Treat MZK-E as closed:
   fake official proof-tool lifecycle tests now cover version-probe
   success/failure, missing output, empty `.bzkir`, empty prover key,
   empty verifier key, stale output, incompatible version, and nonzero
   exit. Every fake-tool case remains fail-closed and leaves
   `officialZkir: false` and `rawZkirEmitted: false`.
4. Continue MZK-F and MZK-G hardening:
   the verified serializer-pin intake, first pure-hash v2 `IrSource`
   candidate, external `mock-compile` validation path, and validated
   text/map promotion exist. The remaining work is default tool
   discovery or tool-required policy, audited real tool/library pinning,
   broader pure-public writer coverage, and stable unsupported-row
   diagnostics before any official text is written.
5. Treat MZK-H through MZK-J as partially implemented for the first
   pure-hash success path, the first scalar pure branch-return path, and
   the first boolean-unary and unsigned-literal scalar pure
   branch-return paths plus the first Boolean-binary scalar pure
   branch-return path and first remaining scalar comparison-spelling
   branch-return path: a verified proof-runner replay can now promote
   those narrow paths to `officialZkir: true` and `rawZkirEmitted:
   true`. Do not redo that gate. Multi-proof-circuit contracts now have a
   fail-closed replay coverage gate: a trusted selected-circuit runner
   success records coverage evidence but cannot promote contract-wide
   official success while any proof-required circuit is missing verified
   replay. Harden it with real official
   tool/runner pins, final proof and verifier output schemas, remaining
   fake-runner negatives, generated replay files, and broader
   pure-public fixtures.
6. Continue MZK-K:
   scalar, byte-vector, and qualified group-leaf read-only
   `LEDGER-STORAGE` return circuits now promote through the verified
   official-direct gate using
   `ledgerSnapshots` from the ABI replay contract. Scalar bad replay
   snapshots fail before proof generation, byte-vector snapshots pin
   exact-width and wrong-domain replay failures, and group-leaf reads
   preserve the ABI `groupPath`. Duplicate grouped leaf names now require
   the group-qualified compact `ledgerSnapshots` boundary name; bare
   source-only rows fail locally in `input-adapter`. Whole-group
   `GOBACK RETURNING` fails with `MIDNIGHT-GROUP-001`. The replay
   validator now understands map-shaped snapshot payloads through ABI
   `mapBoundary` metadata plus `value.mapEntries` key/value rows. This
   map replay validation is a
   boundary contract slice only, and ledger lookup expressions now also
   expose `mapLookupEvidence` rows naming the selected key and the
   required commitment/membership evidence vocabulary. The backend replay
   validator now enforces the simple public selected-key case against the
   named map snapshot and records the result as a redacted
   `mapLookupEvidence` input row. Valid map snapshots now also produce a
   redacted SHA-256 adapter-side snapshot commitment digest, digest
   algorithm, and entry count over a domain-separated map-name plus
   normalized key/value fingerprint preimage. Matched selected entries
   additionally produce a redacted SHA-256 selected-entry material digest
   over a domain-separated normalized selected
   `key_fingerprint => value_fingerprint` preimage, and valid replay now
   materializes that selected-entry commitment as a redacted
   `derivedProofInputs` row with binding kind
   `map-lookup-selected-entry-commitment-proof-input`. The matched
   selected value now also materializes as a redacted adapter-derived
   `derivedProofInputs` row with binding kind
   `map-lookup-selected-value-proof-input` and redacted semantic digest
   metadata. Actual map lookup official promotion still needs
   membership/non-membership and selected-value membership proof lowering. Duplicate-key rejection is bound as an adapter fail-closed
   policy over normalized map keys before proof-runner invocation. The IrSource
   candidate path now refuses to scalarize `MAP-OF` boundaries, emits
   `mapLookupEvidenceLowering` rows with map-specific blockers, labels
   the replay-adapter snapshot commitment as the current commitment
   source, binds the derived `Bytes<32>` / `[1, 31]` snapshot commitment
   as a public proof input, also treats that snapshot commitment as the
   bound snapshot-root proof input for this candidate path, binds each selected
   map value to an explicit proof input, binds a `Bytes<32>`
   selected-entry commitment proof input, and emits an official v2
   `assert` over the folded selected key/value hash-equality checks, but
   it deliberately does not
   promote map lookup circuits yet. Add real membership proof lowering
   next. Bad snapshots must fail in
   `input-adapter` before proof setup.
7. Execute MZK-L:
   promote disclosed scalar/byte writes, group disclosure expansion, map
   inserts, and read-modify-write map updates from candidate metadata to
   official proof-output semantics with Compact comparison fixtures.
8. Execute MZK-M:
   promote witness/private inputs, keep proof-setup validation local,
   preserve redaction in diagnostics/replay/manifests, and compare the
   bulletin-board `post_message` / `clear_message` flows. The current
   bulletin-board fixtures validate each entry point separately and now
   also validate a versioned replay bundle that covers both proof circuits
   in one official-success decision. Full release readiness still needs
   audited Compact/direct comparison evidence and public runner/tool
   compatibility beyond the fake verified harness.
9. Execute MZK-N and MZK-O:
    finish the machine failure vocabulary and close or precisely
    diagnose remaining lowerer gaps: maps, bounded dynamic loops, dynamic
    string/table/search shapes, branch/state merge semantics, private
    control flow, and nested exits.
10. Execute MZK-P with the property framework:
    feed ABI sidecars, proof-plan rows, direct artifacts, source maps,
    failure phases, and artifact digests into generated replay files.
11. Execute MZK-Q:
    finish CLI/LSP workflow, artifact summaries, stale-artifact
    reporting, official proof-file discovery from manifests, stable LSP
    preview fields, and strict target/backend gating.
12. Close MZK-R only after the whole official path is real:
    official `.zkir`, `.bzkir`, keys, source maps, manifest/proof index,
    ABI validation, proof input validation, private redaction, Compact
    comparison, property replay, and focused fixtures are all passing.

### Phase 1 ABI Freeze Packet (2026-07-18)

Do not broaden raw ZKIR emission again until this packet is reviewed as
the CABOL/Midnight ABI v1 contract. CABOL is still unreleased, so the
freeze is allowed to break previous sketches, but it must be explicit and
machine-checkable rather than inferred from the current emitter.

- Public contract interface shape: every exported circuit is identified
  by source `ENTRY-POINT` name, normalized compact circuit name, ordered
  public arguments, declared return/output kind, ledger snapshot inputs,
  witness callback returns, and ledger-write proof outputs. Group leaves
  must carry `sourceName`, compact boundary name, and `groupPath`; map
  boundaries must carry key/value boundary contracts rather than being
  scalarized.
- Manifest and sidecar fields: `contract.midnight-abi.json`,
  `contract.midnight-artifacts.json`, proof index, replay artifact, and
  diagnostics must agree on target, backend mode, ABI version, circuit
  names, boundary names, section (`entryArguments`, `ledgerSnapshots`,
  `witnessReturns`, proof outputs), boundary kind, compact type, payload
  shape, redaction status, source span when available, artifact digest,
  and failure phase/code.
- Golden fixtures: freeze at least one positive and one malformed fixture
  for scalar public return, exact byte-vector public return, scalar Field
  public return, read-only ledger scalar/byte/group-leaf, disclosed
  scalar/byte/Field ledger write, witness-backed disclosure, vector
  boundary, and map-shaped boundary/replay rows. Fixtures must assert both
  ABI sidecar rows and their manifest/proof-index projections.
- Error reporting expectations: compile, input-adapter, proof-setup,
  proof-output, verifier-reject, emitter-unsupported, external-tool,
  stale-artifact, and comparison failures must use stable machine fields:
  phase, code, circuit, boundary section/name, payload shape, redaction,
  source span or artifact path, and a human message. Adapter/proof-setup
  failures must stop before proof generation.
- Compatibility expectations: before CABOL is released, obsolete
  bulletin-board spellings and ABI shapes may be removed or renamed after
  review. Once this ABI packet is accepted, later changes require an
  additive field, a version bump, or an explicit migration note; silent
  compatibility aliases such as `PLUTUS-UPLC-V3`, reversed disclosure,
  byte/scalar reinterpretation, or raw map scalarization remain forbidden.

Current implementation status against that path:

### ABI v1 FREEZE SIGN-OFF (2026-08-26)

The Phase-1 freeze packet above is **reviewed and declared frozen** as of
2026-08-26 for `cabol-midnight-abi-v1` schema 3.

- Fixture matrix complete: nine positive golden families
  (`pure_hash_commitment`, `ledger_read_abi`, `map_insert_abi`,
  `privacy_bulletin_board`, `scalar_public_return`, `field_public_return`,
  `ledger_group_leaf_read`, `disclosed_scalar_ledger_write`,
  `vector_boundary`) each with a frozen `contract.midnight-abi.json.golden`
  AND one malformed `replay.malformed.json` pinned to its stable machine
  failure (`official-proof-runner-replay-*:input-adapter|proof-setup:...`)
  via the `malformed replay fixtures rejected per family` test.
- Review dossier: `lode/critical-review/zkir-abi-freeze-review-2026-08-26/`.
- From this date the compatibility expectations above are in force: later
  changes require an additive field, a version bump, or an explicit
  migration note; silent aliases and reinterpretations remain forbidden.

- Done enough to rely on: required target names, strict v1 Midnight
  syntax policy, Compact-managed backend, explicit backend mode enum/CLI,
  experimental direct handoff artifacts, ABI identity fields in
  manifests, a standalone `contract.midnight-abi.json` sidecar, typed
  official-emitter model, AST-backed official-text candidate sidecars,
  fail-closed `official-direct-zkir` readiness by default, and the first
  verified pure-hash official-direct promotion path.
- In progress: official-text candidate coverage. The scope is now
  `deterministic-boundary-circuit-v1`, not the older pure-public-only
  scope. Read-only ledger refs and disclosed ledger writes can pass the
  candidate gate when their typed rows and payloads validate.
- In progress: MZK-F serializer-pin validation. Embedding callers may
  pass an optional versioned serializer pin. The current validator
  distinguishes no pin, invalid pin shape, shape-valid but unverified
  pin, and verified-official pin metadata. Verified serializer command
  pins can now carry the public `midnightntwrk/midnight-ledger` `zkir`
  crate contract: `midnight-zkir` 2.1.0, `IrSource` JSON version
  2.0/2.1, `ir-source[v2-generic]`, `ir-instruction[v2]`, the `zkir`
  CLI subcommands, `.zkir` / `.zkir.map.json` serializer suffixes, and
  the separate `.bzkir` / prover / verifier proof-artifact suffixes. It
  also has a first untrusted `IrSource` JSON candidate writer for the
  pure hash scalarization shape. It can now validate those candidates
  through an explicitly configured external serializer command by
  probing the version and running `mock-compile` against each generated
  IrSource JSON file. Successful validation now promotes the current
  pure hash candidate into `direct-zkir/official/<circuit>.zkir` and
  `.zkir.map.json`, records current-compile trust for those text/map
  artifacts, and can then run a configured proof artifact command to
  produce current `.bzkir`, prover-key, and verifier-key rows. Once
  those rows are trusted, CABOL evaluates a static proof-runner contract:
  no configured runner, missing runner, version-probe failure, and
  version-probed replay readiness are all machine-visible. When an
  explicit replay input file and configured runner are present, the
  promoted pure-hash, scalar branch-return, boolean-unary scalar
  branch-return, unsigned-literal scalar branch-return,
  Boolean-binary scalar branch-return, Boolean constant-only, unsigned
  constant-only, scalar ledger-read, and byte-vector ledger-read paths now
  invoke proof
  generation, validate verifier success, and promote only under verified
  runner-contract metadata. Replay compiles now reuse the same-compile
  proof-runner preflight version probe when the runner command and
  version argument are unchanged, and record that decision explicitly as
  `versionProbeReuseStatus` / `versionProbeReused` in the proof-runner
  contract and standalone replay artifact. The same replay
  validator now has a map-shaped ledger snapshot contract for future map
  lookup promotion: replay rows use `value.mapEntries`, ABI rows expose
  `mapBoundary.key` / `mapBoundary.value`, key and value payloads recurse
  through the existing scalar/byte/field/boolean validators, duplicate
  normalized keys fail locally, and all raw map payloads remain redacted
  from replay reports.
- Still not done: verified official tool/library pin hardening, default
  runtime replay-file workflow, final proof/verifier output schema
  pinning, broader official success manifests, witness/private input
  promotion, Compact/direct semantic comparison, and full generated
  property replay files.

### Completion-campaign journal (2026-09-27..29): freeze, inventories, machine vocabulary, readiness matrix

The slice plan `lode/MIDNIGHT_NEXT.md` drove six bounded implementation
rounds (R1–R6, implementer: muse; controller: architecture/review/gates).
Every round was ACL-scoped to `src/midnight/`, `test/test_midnight.ml`,
`test/golden/midnight/`, `examples/midnight/`, `scripts/test/`; schemas
stayed v1 additive; all gates serialized under `-j 1` with sequential
OUnit. Closure entries live in `lode/MIDNIGHT_NEXT.md`; this journal
mirrors them into the design doc.

- **R1 — vocabulary + v1 fail-closed contract** (`6649a3129`,
  `3ecc30b8d`): stable machine failure vocabulary and the v1
  replay/proof/verification fail-closed contract pinned in-suite.
- **R2 — MZK-J-01 schema freeze (closes S4, `e39afa3f2`)**: commits
  `d9b3c880c`, `fc73cb714`, `f0fa219c1`, `d79c7c456`, `fe8ff093a`,
  `156ecc247`. Suite 616 OK.
- **R3 — MZK-O lowerer inventory (closes S6 §2, `ddcedb385`)**: commits
  `722d56eba`, `7889afc04`, `6b53be4f8`, `b53118b03`, `cabe84572`. Ten
  shapes classified: S1/S4/S5 → `MIDNIGHT-UNDECLARED-001`; S2/S3
  DEFER-NAMED (designed feature round); SITE-1 unreachable (guard-pinned);
  SITE-2..5 generic producer strings replaced with fixed `*.unlowered`
  tokens. `scripts/test/midnight_unlowered_guard.sh` sweeps 29 sources;
  wired as `make test-midnight-unlowered-guard` + CI step (`88bba6f2c`).
  Suite 633 OK.
- **R4 — MZK-K decision (closes S5 §3, `753a8e21e`)**: commit
  `34f71c784`. Verdict **ABSENT** — no official map membership schema in
  the pinned ledger-v8 tree (`b3551952…`, 1178 files fetched, evidence in
  `implementer/midnight-r4/`); blocked state pinned on 15 surfaces;
  upstream-watch filed.
- **R5 — MZK-N machine failure schema (closes S6 §1, `7368cbe06`)**:
  commits `2d732d6a4`, `f651986c7`, `f5f975e0b`, `bfee4e7d2`, `0ad19ff3f`,
  `c47132189`, `3ac2547ae`, `54517ffa2`, `e3a9414ef`, `825564517`. 23-row
  inventory (`failure_surface_inventory.ml`): 14 PIN-ADDED, 7 COVERED,
  2 GAP closed by controller prescriptions — G1 CLI machine-token gate
  (`e5a54f638`, `make test-midnight-cli-tokens`, 5 legs), G2 parser
  diagnostics emit `error: [<code>] file:line:col` (`e069d0643`), G3
  structured LSP compile errors via `Compile_helper.error_to_machine_json`
  (`666cbb893`); G6 guard CI wiring (`88bba6f2c`). Suite 669 with the
  group-26 lifecycle test INCONCLUSIVE under host load (OUnit 600s);
  controller solo rerun OK (1290s) per the recorded convention.
- **R6 — MZK-P property broadening + MZK-R readiness inventory**
  (MIDNIGHT_NEXT closure `493c119a7`): commits `e828ad8d7` (gap
  inventory), `df3c555c1` (ABI boundary legs in `replay_file.ml/.mli`),
  `0a07e1ecf` (standalone exact-replay legs + 9 goldens under
  `test/golden/midnight/mzk_p_replay/`), `0b4ac8eeb`
  (`mzkr_readiness_inventory.ml`). **MZK-P RESOLVED with named
  deferrals:** ABI-driven boundary values and standalone exact-replay are
  DONE; P1 (map read-modify-write under property) and P2 (shrink
  integration) DEFERRED with written prescriptions — both need a
  map-state model / shrinker in the property harness, surfaces that do
  not exist at HEAD (owner: property-harness owner, controller to
  assign). **MZK-R READINESS INVENTORIED:** machine-checkable matrix, 12
  GREEN / 6 BLOCKED / 5 CONTROLLER rows, zero unknowns; all S2–S6 slices
  GREEN with commit/gate evidence; comparison fixtures BLOCKED (S5 §1
  MZK-L.1 tail — gated on managed-zkir reference toolchain availability);
  STATE.md transcription CONTROLLER. S7 does not close until the BLOCKED
  row resolves. Suite 685 (684 pass + group-26 INCONCLUSIVE under load,
  controller rerun per convention). Report:
  `implementer/midnight-r6/REPORT.md`.

Open after R6: **MZK-Q** (CLI summaries + LSP preview navigation — S6 §4,
still open), S2/S3 loop-temp feature round (designed, not a gap — **closed
by R7 below**), P1/P2
property-harness work, and the S7 comparison-fixture row (external
toolchain dependency).

- **R7 — S2/S3 loop-temp/inspect-temp wiring (MZK-O feature round)**:
  commits `07a04f04f` (LoopTemp registration in midnight_ir), `c52a8ff59`
  (plan/emit wiring), `82bcd93a7` (S3 trigger probes), `9c9dd08d2`
  (inventory flip), `15fde4ba0` (12 tests + 5 `golden:r7_*` projection
  families), `04dc10580` + `aa3b2111e` (lifecycle group-index drift
  fixes), `3fcf7f43f` (pre-R7 deferral pins retargeted to the dyn-if
  witness + positive until leg). **S2 perform temps and S3 inspect temps
  IMPLEMENTED** end-to-end (plan declares registered temps with a per-IR
  tables cache; emit indexes wire/instruction tables and memoizes
  dependency walks — the naive paths were quadratic/cubic, dynamic
  VARYING previously never finished, now exit 0 ~108s). S3's R3
  "untriggerable" verdict explained: dynamic-needle INSPECT only
  synthesizes temps above 8 scan positions; R3 probes stayed ≤4. **S2
  `__dynamic_*_condition_*` stays DEFER-NAMED** (controller-authorized
  split): parenthesized-atom operand parsing (classifier fix verified
  then reverted — the paren shape is pinned by the Compact reference
  path) stacked on IrSource retry-loop convergence (~6 instructions
  drained per pass over ~8600 ≈ 19 min; needs topological/worklist
  lowering — architecture follow-up, controller-owned). Gate: 698
  tests, 697 pass, 0 errors, 0 failures, 1 INCONCLUSIVE (group-27
  lifecycle 600s timeout; controller solo rerun OK 1216s per convention).
  Report: `implementer/midnight-r7/REPORT.md`.
- **R8 — MZK-Q midnight-owned half (CLI machine summary)**:
  commits `99f8f44cb` (`cli_summary` broadened to the full
  official-artifact navigation list — direct-ZKIR family, midnight-ir,
  compact, official-text/zkir/keys, live sha256 statuses, manifest
  handoff projection, per-circuit candidate statuses,
  `officialProofCircuitArtifacts` — additive v1), `d9e45e8f4`
  (stale-state truthfulness; absent vs present-empty `proofCircuits`),
  `2abec5576` (navigation pins + `MIDNIGHT-SUMMARY-001` CLI leg +
  machine-tokens script leg 6), `da8c11bf5` (lifecycle group→31).
  **Source-map decision (controller): NO dedicated Midnight
  `--source-map`** — VLQ fits single-text artifacts; Midnight's ~20 JSON
  artifacts join name-keyed rows to IR spans; the emitter-lineMappings
  gap closes LSP-side by reading `contract.midnight-ir.json` directly
  (option b of the R8 proposal). `MIDNIGHT-SOURCEMAP-SKIP` stands.
  Remaining controller half: VSCode `midnightView.ts`. Gate: 702 tests,
  701 pass, 0 errors, 0 failures, 1 INCONCLUSIVE (group-31 lifecycle;
  controller solo rerun per convention). Report:
  `implementer/midnight-r8/REPORT.md`.

### Open-Only Step-by-Step TODO

This is the filtered remaining-work list. It intentionally omits closed
guard, ABI, backend-mode, decision, and fake proof-tool lifecycle work
except where a later step depends on those artifacts. Use this list when
starting a new implementation slice; use the execution board below for
the full historical mapping from MZK-A through MZK-R.
Status-shipped entries in this section are guardrails, not invitations
to redo that work. At HEAD, new implementation work should choose one
packet from "Open Work Packets From HEAD": external contract hardening,
closed-semantics pure IrSource broadening, replay schema finalization,
true map lookup promotion, full witness/private-input promotion, or the
later ledger-write/property/workflow gates. The candidate-only witness
private-input metadata packet is now shipped as a staging guardrail; it
does not close full MZK-M. Qualified group-leaf ledger reads now promote
through the verified official-direct path, and whole-group returns
diagnose with `MIDNIGHT-GROUP-001`.
Map-shaped replay validation has shipped as an ABI/replay boundary
guard, and ledger lookup expressions now emit `mapLookupEvidence` rows.
The remaining map work is not "parse a `mapEntries` payload" or "name the
selected key"; it is the harder compiler work of lowering that evidence
into official IrSource/proof semantics without pretending a whole
`MAP-OF` declaration is a scalar public input.

#### Authoritative Open TODO At HEAD

This is the concise remaining-work list as of 2026-07-07. It is
deliberately ordered by dependency. When in doubt, prefer the earliest
open row whose prerequisites are already true, and keep the result
fail-closed unless the "done when" column is satisfied by executable
evidence.

2026-07-05 refinement: row 2's `wire.expr.conditional` scope now
includes verified official-direct proof-runner replay for standalone
synthetic-IR `Bytes<32>` and native scalar `Field` expression-level
conditional fixtures (`flag ? yes_value : no_value`). This does not
promote arithmetic-dependent conditionals or broader source syntax;
those remain blocked unless a later row/slice pins the missing
semantics.

2026-07-07 refinement: row 2's fixed-byte source subset now includes
the first straight-line runtime `STRING` and `UNSTRING` fixtures,
including bounded `WITH POINTER` forms. The claim is narrow: fixed
declared byte widths determine the selected prefix/split, delimiter and
pointer checks become explicit assertions, constant byte slices are
emitted as fixed `slice-output` bindings, byte-exact concat partitions
may be preserved, and constant conditional arms may be canonicalized.
Dynamic-loop forms and true byte packing remain outside the promoted
subset.

2026-07-07 milestone note: the MZK-L.2 row below predates the
assignment-insert promotion slice. Straight-line disclosed map assignment
inserts now use promoted map-output status and policy; read-modify map
updates and broader map update semantics remain open.

| Order | Open item | Depends on | Immediate next action | Done when |
| --- | --- | --- | --- | --- |
| 0 | Baseline guard | Current HEAD | Run the Midnight, LSP, property, full build, and `git diff --check` guard before and after every slice. | Existing Cardano, Compact-managed Midnight, experimental direct handoff, official-direct fail-closed behavior, source maps, and generated-property harness all stay green. |
| 1 | Real official ZKIR/proof contract pin (`MZK-F/I/J`) | Closed MZK-C/D/E metadata and fake-tool lifecycle; stable ledger-v8 / `midnight-zkir` 2.1 is now selected in a machine-readable external contract decision; ledger-v9 / ZKIR 2.2 is recorded as observed-not-selected pre-release evidence; the decision now also records the selected serializer/proof-tool/proof-runner binary names and structured `selectedContractEvidence` rows for the ledger package, serializer, proof-tool, and proof-runner contracts; those rows repeat the selected authority, source URI/ref/digest, contract identity, binary/tool surface, accepted inputs, and generated outputs while explicitly keeping audited real-tool execution evidence pending; the ledger, serializer, and proof-tool rows are `public-source-backed`, while the proof-runner row remains `public-runner-contract-evidence-unavailable`, `not-release-eligible-without-audited-runner-evidence`, and `test-harness-only`; serializer/proof-tool/proof-runner pins now validate shape/authority, exact selected source URI/ref/digest evidence, selected contract identity, selected binary name, and command-template binary binding before trust; proof-tool/proof-runner version probes must name the declared binary and use `--version`; serializer command/library pins additionally bind the selected crate name/version, IrSource format, and instruction-set version; serializer/proof-tool/proof-runner command/library pins also reject command-surface mismatches for declared `mock-compile`, `compile`, and `prove-and-verify` placeholders, subcommands, trusted input suffixes, and generated output suffixes; all three library-interface pin kinds have direct focused validation coverage | Replace the remaining pending structured evidence statuses and test-harness execution evidence with audited public runner/tool contract evidence for the selected stable contracts; keep authority, URI/ref, version probe, command/library entry points, suffixes, schemas, digest policy, and proof-runner replay evidence synchronized with the selected external contract decision. | No-pin, invalid-pin, selected-name mismatch, selected-evidence mismatch, unverified-pin, verified-but-tool-missing, validation-failed, stale-output, untrusted generation, untrusted replay success, and verified-current states are machine-distinct, and pinning alone cannot produce official success. |
| 2 | Broaden pure IrSource by closed semantics only (`MZK-G/O`) | Existing first pure official-success subset | Add one small pure operation at a time to `src/midnight/direct_zkir_emit.ml` only when the IrSource semantics are explicit. The `wire.expr.function-call` / `identity<T>` checked-copy and `wire.expr.conditional` candidate slices are shipped for scalarized public `Boolean`, `Uint<N>`, and `Bytes<N>` values, plus the narrow source-level `identity<Field>` native-scalar copy and native scalar `Field` conditional copy/select path, fixed `Bytes<N>.length` now lowers to an exact `Uint<64>` constant, fixed byte equality now covers both single-field and the first multi-field `Bytes<32>` branch fixture, field-aligned fixed byte concat lowers when component field widths exactly match output field widths, byte-exact component partitions can be preserved without repacking, and packed public byte-split concat lowers when all public components and the result remain one-byte fields, field-aligned fixed byte slice now lowers only when the requested range selects whole scalarized fields, packed public-input byte-split slice paths now scalarize fixed public `Bytes<N>` into one proof input per byte for the one-byte `SLICE-BYTES(1, 1, SOURCE-VALUE)` fixture and the first multi-byte `SLICE-BYTES(2, 2, SOURCE-VALUE)` fixture, public fixed-byte `Bytes<N>[Uint<64>]` one-byte indexed reads now use the same byte-split receiver layout, source-level fixed byte-length returns over `PIC X(5)` and exact `OCTET-VECTOR LENGTH 32`, source-level `FUNCTION IDENTITY(...)` byte-vector, `Uint<64>`, and scalar `ZK-FIELD-ELEMENT` checked-copy returns, straight source-level public scalar `ZK-FIELD-ELEMENT` returns, source-level public scalar `ZK-FIELD-ELEMENT` return/reject authorization branches, source-level field-aligned `FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE)` return, source-level packed byte-split `FUNCTION SLICE-BYTES` returns for the one-byte and first multi-byte fixtures, source-level fixed-byte indexed read return, source-level `GOBACK RETURNING TRUE` / `FALSE` Boolean literal returns, static vector length, static `Vector<Bytes<N>>.includes(Bytes<N>)`, `Vector<Uint<64>>.includes(Uint<64>)`, `Vector<Field>.includes(Field)`, and source-level `PIC BOOLEAN` `Vector<Boolean>.includes(Boolean)`, vector membership authorization branches, static `Vector<Bytes<N>>[Uint<64>]`, `Vector<Uint<64>>[Uint<64>]`, `Vector<Field>[Uint<64>]`, and source-level `PIC BOOLEAN` `Vector<Boolean>[Uint<64>]` indexed reads, direct static public `Vector<Bytes<N>>`, `Vector<Uint<64>>`, `Vector<Field>`, and source-level `PIC BOOLEAN` `Vector<Boolean>` returns, and local materialized `WORKING-STORAGE OCCURS` finite-conditional returns have focused official-success coverage; vector length/membership/indexed-read, straight static public vector returns, local `OCCURS` return, packed public byte-split concat, packed byte-split slice, fixed-byte indexed-read, scalar Field identity, straight scalar Field return, scalar Field return/reject authorization, native scalar Field equality/inequality, and native scalar Field conditional cases are promoted through verified proof-runner replay; Boolean, `Uint<N>`, and native scalar `Field` constant wires now initialize directly; Field-targeted decimal literals also lower through the native 32-byte scalar Field path. General `Field` / Data scalarization beyond the native scalar copy/select/return/equality shapes, raw `USAGE DATA` identity, generic function calls beyond the explicitly typed pure intrinsics, crypto helper calls without pinned IrSource builtin semantics, Data vector collection/returns, nested vector elements, broader vector returns, general vector scalarization, broader dynamic/private packed/intra-field byte slices, true byte packing, private/local/literal packed concat that requires repacking, runtime/nonconstant arithmetic outside literal-fold and guard-pinned bounded positive literal-delta add/subtract exceptions, broader mutable merges beyond the same-target working assignment-select shape, maps, disclosure, and private data stay blocked. Literal-only `Uint<64>` arithmetic rows may fold to exact immediates only when both operands are compile-time uint literals and the result stays within range; underflow, overflow, and divide-by-zero remain fail-closed with named constant-arithmetic blockers. Guard-pinned public `Uint<64>` add/subtract replay ownership now covers `+1`, `-1`, and the positive literal-delta trio `IDX + 2`, `2 + IDX`, and `IDX - 2`; static vector replay ownership, including `Vector<Uint<64>>[Uint<64>]`, is tracked under MZK-P. The next pure slice must choose another closed-semantics family without relying on unresolved assertion, runtime arithmetic overflow, or proof-output policy. | Each new operation has a positive fixture, malformed-row fixture, source-map and memory-layout assertions, validator evidence, and verified proof-runner replay before joining the official success subset. |
| 3 | Freeze replay input and verifier output schemas (`MZK-J`) | Current replay artifact contract, fake-runner coverage, generated replay-schema coverage for public inputs, ledger snapshots, witness returns, structured ledger writes, verifier outputs, and the first witness-backed hash-disclosure success case; proof-runner replay artifacts now record whether the replay pass reused the same-compile preflight version probe | Finalize versioned replay JSON fields for public inputs, ledger snapshots, witness returns, proof artifacts, command summaries, proof output, verifier output, runner status, digests, and redaction. | Stale ABI/proof-index digests, wrong circuit, malformed command outputs, missing success flags, schema-valid verifier rejection, untrusted success, malformed witness returns, and malformed ledger-write proof outputs all fail by machine phase/code. |
| 4 | True read-only map lookup promotion (`MZK-K`) | Shipped `mapLookupEvidence`, map replay validation, snapshot-root derived proof input, selected-value proof-input staging plus replay materialization, selected-entry commitment staging, selected-entry hash assertion, adapter-bound duplicate-key policy metadata, `selectedValueBoundaryStatus` reporting for match/missing/mismatch/unavailable states, fail-closed selected-value boundary consistency checks against `mapBoundary.value`, materialized redacted `membershipProof` and `selectedValueMembershipBinding` proof-witness boundaries, adapter read-only evidence-complete status for clean matched replay, lowerer-side selected-value membership hash assertion over selected value, selected-entry commitment, and membership proof, and a generated-property guard proving `LEDGER-MAP-LOOKUP.lookup_balance` stays structured but blocked with `rawZkirEmitted: false` and no promoted/release-ready status. `membershipProofBound` and `selectedValueMembershipBindingBound` remain false. | Lower official map root/path membership semantics and selected-value membership binding into IrSource/proof semantics once an official map root/path schema is pinned; until then keep duplicate-key and selected-value-boundary rejection fail-closed before proof-runner invocation and keep map lookup promotion blocked. | A verified official-direct map lookup fixture succeeds, bad map replay rows fail before verifier submission, and no whole-map scalarization path exists. |
| 5 | Disclosed scalar and byte-vector writes (`MZK-L.1`) | Scalar, exact fixed-byte, and straight-line scalar Field `MOVE ... WITH DISCLOSURE` assignments now emit v2 IrSource `output` rows for ledger-write wires, the IrSource map labels those rows as `outputKind: ledger-write` with target metadata, and the proof runner carries a `proofRunnerOutputContract` plus scoped structured `ledgerWrites` validation for scalar, exact `Bytes<32>`, and scalar Field disclosed-write fixtures. The `DISCLOSE source TO target` alias normalizes to the same disclosure node and now has scalar and exact `Bytes<32>` direct-handoff coverage. Configured fake-Compact byte-reference comparison fixtures now cover scalar, exact `Bytes<32>`, and scalar Field disclosed writes as comparison-plumbing evidence across missing-reference, byte-mismatch, and copied-byte-match outcomes. Verified official-direct promotion evidence now covers the canonical scalar, exact `Bytes<32>`, and straight-line scalar Field `MOVE ... WITH DISCLOSURE` fixtures, and generated replay payloads for all three are now typed scenario-owned while ABI/proof-plan rows remain lowered-artifact-owned; independent real-Compact semantic comparison remains open. | Add independent semantic comparison for the simple disclosed-write subset and keep ledger-write outputs separate from return outputs as later group/map/branch shapes are added. | Scalar, byte-vector, and straight-line scalar Field write fixtures have independent semantic comparison or verified official-direct promotion evidence, and ABI/proof-plan/source-map/manifest rows name each ledger target precisely. |
| 6 | Group disclosure and map output ordering (`MZK-L.2`) | Simple `MOVE CORRESPONDING ... WITH DISCLOSURE` group writes now preserve source-order matching leaf writes through boundary metadata, local proof outputs, wire-program / encoder ledger-write wires, raw-artifact metadata, and IrSource `ledger-write` output map rows even when ledger declaration order differs. Straight-line distinct-leaf group writes also have verified official-direct promotion evidence: the lifecycle fixture validates two structured ledger-write proof outputs, zero return outputs, and ordered `ledger_dst_beta`, `ledger_dst_alpha` proof-output contract / redacted validation rows in the manifest, proof index, and standalone replay artifact. Repeated disclosed writes are also preserved in ordered `ledgerWriteEvents` with one-based source traversal ordinals while legacy `ledgerWrites` summaries remain deduplicated, and repeated scalar writes to the same ledger field now fail closed under `reject-repeated-targets-v1` before proof-runner invocation. Disclosed `MAP-OF` insert events now carry stable `writeEventId` values and structured `map-ledger-write` metadata through `ledgerWriteEvents`, `localProofOutputs.mapLedgerWrites`, and `proofRunnerOutputContract.mapLedgerWrites`; proof-output validation now keys those rows by `writeEventId`, validates supplied key/value payload shapes against the expected boundaries, counts map writes separately from scalar `ledgerWrites`, and keeps `reject-repeated-targets-v1` scoped to scalar ledger-field writes. Plain map assignment and `ADD` / `SUBTRACT ... WITH DISCLOSURE` now carry explicit map-write operation metadata (`insert`/`assign`, `add`, `subtract`, read-modify flag, and operator) through IR, boundary, plan, draft, wire, encoder, raw-preview/raw-encoder, ABI, and redacted proof-output validation rows. Observed duplicate normalized map output keys now fail closed in proof-output validation under `reject-duplicate-normalized-map-output-keys-v1` while preserving `writeEventId` row identity. Path-sensitive non-map ledger write events now carry branch-arm path metadata including arm statement counts; exhaustive public `IF` shapes whose arms contain only disclosed assignments to the same non-empty `Uint`/`Boolean` scalar or exact fixed-byte target set, with each target written exactly once per arm, promote under `select-exhaustive-same-target-set-if-else-ledger-write-v1` and lower each target with field-wise `cond_select`; missing targets, repeated targets, extra non-ledger arm statements, branch/path `Field`, group, map, and non-disclosed writes still fail closed under `block-path-sensitive-ledger-writes-v1` or a more specific write policy before proof-runner invocation. Straight-line map assignment inserts now use the promoted map-output insert policy; read-modify map updates remain blocked from semantic promotion under `blocked-map-output-semantics-not-lowered`. Broader branch/path runtime write promotion, read-modify map update outputs, and independent comparison evidence remain open. | Preserve assignment insert proof-output promotion, promote read-modify update event contracts to official map proof-output semantics, broaden branch/path runtime write promotion beyond selected same-target-set `IF`, and add comparison evidence for repeated/write-path policies beyond the scalar same-field, selected-branch, map-key, and path-sensitive fail-closed fixtures. | Manifests, source maps, proof outputs, replay files, and comparison artifacts preserve write order, reject repeated scalar ledger-field writes and duplicate map output keys, promote selected branch `Uint`/`Boolean` scalar and exact fixed-byte write shapes deterministically, and distinguish scalar, group, duplicate, branch-path, and map outputs. |
| 7 | Full witness/private input promotion (`MZK-M`) | Proof-output and replay schemas; private witness inputs, host-call official-text support, proof-setup witness replay validation, unconnected-boundary blocking, first verified witness-hash disclosure promotion, generated typed model/renderer/replay coverage for the same minimal witness path including both success and short-return replay inputs, generated full bulletin-board source coverage for both the incomplete replay scenario and complete replay bundle, bulletin-board `post_message` / `clear_message` IrSource candidate readiness via guard-assert lowering, selected-circuit verified replay runs that fail closed on incomplete two-circuit coverage, bundled two-circuit replay promotion under verified pins, manifest-level `officialDirectComparisonGate`, and separate `managedReferenceRoot` comparison fixtures | Promote remaining witness callback rows and guard assertions to private proof semantics with proof-setup validation and redacted replay. The authorization-assertion boundary is now staged for `clear_message`; full bulletin-board release confidence still needs audited real Compact/direct comparison evidence, promotion enforcement once comparison semantics are stable, and public runner/tool compatibility beyond the fake verified harness. | Bad witness values never reach proof generation; witness-tainted public return/display/control flow is rejected; bulletin-board `post_message` and `clear_message` compare against Compact-managed output. |
| 8 | Machine-classified failure schema (`MZK-N`) | Replay schema and representative compile/adapter/proof/emitter/tool failures; static declared and observed replay contract-reject slices are now covered separately | Apply one schema across the remaining compile, input-adapter, proof-setup, proof-generation, verifier-reject, emitter-unsupported, external-tool, stale-artifact, comparison, and broader contract-reject projection surfaces. | CLI, LSP, manifests, replay files, and properties assert target, backend mode, phase, code, source span where available, circuit, artifact digest/path, redaction status, observation status where relevant, and human message without scraping prose. |
| 9 | Remaining lowerer gap closure (`MZK-O`) | Supported-subset decisions from MZK-G/K/L/M | Inventory maps, dynamic loops, dynamic string/table/search operations, branch/state merge, private loop/control flow, nested exits, deterministic intrinsic gaps, and malformed artifact rows. | Every inventoried shape is implemented, v1-rejected, or deferred behind a named diagnostic; official emission has no unexplained generic fallback for known shapes. |
| 10 | Generated property replay integration (`MZK-P`) | PBT replay files, generated official-direct replay-schema cases, typed model-owned pure-hash `successful-replay` / `verified-success` / `overwide-public-input` entry-argument payloads, typed model-owned zero-input constant/unit replay scenarios, malformed proof/verifier/contract runner mutation scenarios that reuse the generated `verified-success` payload, typed model-owned disclosed scalar/exact byte-vector/scalar Field ledger-write replay rows, typed model-owned static vector `LENGTH OF`, byte/uint membership, and byte/uint indexed-read replay rows using `value.vectorElements`, the first witness-backed typed model/renderer/replay path with model-owned success and short-return witness rows, the generated two-entry privacy bulletin-board source path used by the incomplete replay-coverage scenario, the generated two-circuit bulletin-board bundle replay success scenario, the generated qualified group-leaf ledger replay scenario, ABI-derived replay input row construction for the current generated proof-runner matrix, proof-plan/output-contract projection for scalar/return proof outputs, generated direct-comparison machine/replay coverage for scalar, exact `Bytes<32>`, and scalar Field disclosed writes across the three controlled comparison outcomes, and model-owned generated validator preflights for structured map assignment/add/subtract `mapLedgerWrites` proof-output rows across declared key/value boundary families | Feed ABI sidecars, proof-plan rows, direct artifact digests, source-reference maps, phase/code fields, and redaction metadata into generated property replay. The remaining gap is broader ABI-driven value/output generation, broader map read-modify/lookup output scenarios, standalone replay, and shrink integration, not hand-written bulletin source, generated bundle ownership, generated group-leaf ledger ownership, pure-hash replay ownership, zero-input constant/unit replay ownership, disclosed-write replay ownership, vector-length replay ownership, witness-hash replay ownership, source-name replay row projection for the current generated matrix, direct-comparison replay coverage for the promoted disclosed-write fixture families, or the structured map assignment/add/subtract key/value proof-output row contract. | A minimized Midnight failure can be replayed from disk without rerunning the generator, preserving target, backend, phase, code, source span, ABI artifact, direct artifact digest, and redaction. |
| 11 | CLI/LSP artifact navigation (`MZK-Q`) | Official artifact lifecycle and failure schema | Surface official text, `.bzkir`, keys, source maps, ABI, proof index, replay file, stale-artifact state, backend readiness, and failure phase/code in CLI summaries and LSP previews. | A user or editor client can locate every required artifact from the manifest or preview alone. |
| 12 | Full-support release gate (`MZK-R`) | MZK-F through MZK-Q complete for the documented subset | Run the full guard plus official Midnight tool-required suites and Compact/direct comparison fixtures. | `STATE.md` records exact supported source shapes, commands, artifact names, tool versions, verification commands, and known gaps; only then may this checklist become a maintenance checklist. |

#### Critical Review Of The Remaining Plan

- The MZK-L.2 table row above is superseded for the narrow straight-line
  disclosed assignment insert shape, which now promotes under
  `promoted-map-output-insert-v1`. Disclosed read-modify
  `ADD`/`SUBTRACT` map updates remain blocked, but their artifacts now
  carry explicit old-value/evidence status plus the required map lookup,
  selected-value, membership, and selected-value/membership-binding
  evidence list needed before promotion.
- Do not conflate the three success gates. A validated `.zkir` text/map
  candidate, a delegated `.bzkir`/key artifact set, and verified
  proof-runner replay are separate claims. `officialZkir: true` and
  `rawZkirEmitted: true` require all gates that apply to the selected
  subset.
- Direct `.cabol -> zkir` is viable for closed, typed subsets and is the
  intended official-direct direction. It is not a license to guess
  semantics for maps, private data, branch merges, or disclosure writes.
  Unsupported shapes must fail before official text is written.
- The current map work is still boundary/proof-input staging. A
  redacted map snapshot digest, selected-entry material digest, or
  `mapLookupEvidenceLowering` row is not an in-circuit membership proof.
  The current ledger-8 `zkir` / `zkir-v3` reference material exposes
  generic `assert`, `persistent_hash`, `test_eq`, and proof input/output
  primitives, but no official map/Merkle/membership/non-membership
  instruction or schema in the checked sources; CABOL must not invent a
  private map proof contract and call it official.
- `MZK-M-00` is only candidate-only private input staging. It proves that
  witness callback returns are not declared public; it does not make
  `wire.host-call` an official text opcode or prove bulletin-board
  privacy flows.
- `CARDANO-UPLC-V3` and `MIDNIGHT-ZKIR-V1` are settled target names.
  `PLUTUS-UPLC-V3` remains an invalid-profile fixture, not an alias to
  preserve.
- Compact-managed comparison remains part of promotion evidence whenever
  the direct path claims user-visible semantics, even though direct ZKIR
  emission should not depend on Compact at runtime.

#### Concrete Remaining Work Queue

This queue is the practical step-by-step TODO for implementation from
HEAD. It narrows the larger MZK rows into reviewable commits. Prefer the
first item whose prerequisites are satisfied and whose acceptance
evidence can land with the same patch.

1. **MZK-00: preserve the baseline and hard gates.**
   Touchpoints: `src/midnight/*`, `src/lsp/*`,
   `test/test_midnight.ml`, `test/lsp/test_compile_helper.ml`,
   `test/property/test_compiler_properties.ml`, and
   `test/property/test_generated_properties.ml`.
   Work: keep Compact-managed Midnight, Cardano UPLC, experimental
   direct handoff, LSP previews, generated properties, and fail-closed
   official-direct behavior green after every slice.
   Acceptance: focused tests plus `git diff --check` pass; any deferred
   broad run is recorded with the exact reason. No candidate artifact can
   set `officialZkir: true` or `rawZkirEmitted: true` without the full
   success gate.
2. **MZK-01: replace fake contract confidence with audited public
   tool/runner evidence.**
   Touchpoints: selected external contract metadata, serializer pins,
   proof-tool pins, proof-runner pins, manifests, proof indexes,
   replay artifacts, and CLI/LSP summaries.
   Work: keep stable ledger-v8 / `midnight-zkir` 2.1 selected, keep
   ledger-v9 / ZKIR 2.2 observed-not-selected, and replace remaining
   fake-tool confidence with audited public command/library evidence for
   serializer, proof tool, and proof runner.
   Acceptance: no-pin, invalid-pin, selected-name mismatch,
   selected-evidence mismatch, unverified, verified-but-tool-missing,
   validation-failed, stale-output, untrusted replay, and verified-current
   states remain machine-distinct; pinning alone still cannot produce an
   official success manifest.
3. **MZK-02: shipped straight-line fixed-byte `INSPECT ... TALLYING`
   promotion; keep the boundary narrow.**
   Touchpoints: `src/midnight/direct_zkir_emit.ml`,
   `test/test_midnight.ml`, and the generated model/renderer/replay
   matrix.
   Shipped: the narrow non-dynamic fixed-byte tally count that already
   reached experimental direct/raw handoff now lowers bounded one-byte
   needle tests over fixed public bytes into a finite exact `Uint<64>`
   counter. The official IrSource writer tracks local counter ranges,
   permits only compiler-known bounded `+ 1` increments, emits
   `test_eq` / `cond_select` chains, and no longer applies the
   non-dynamic
   `official-irsource-source-inspect-tallying-arithmetic-not-lowered`
   source blocker for that shape. Keep
   `official-irsource-source-dynamic-inspect-tallying-not-lowered` and
   the general
   `official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:*`
   blockers in place for other unpinned runtime arithmetic.
   Acceptance shipped: the focused source-tallying test requires
   official IrSource readiness, source-map/memory-layout rows, no
   tallying arithmetic blocker, proof-tool/proof-runner lifecycle
   validation, verified replay, and a generated replay-schema scenario
   for `verified-inspect-tallying-success`.
4. **MZK-03: broaden pure IrSource one closed operation family at a
   time.**
   Touchpoints: `direct_zkir_emit`, typed wire/raw artifact models,
   source-map metadata, proof-runner replays, and generated positive
   renderers.
   Work: add only operations whose IrSource semantics are fully pinned:
   broader fixed-byte length shapes, additional byte-split concat
   variants beyond the shipped public `2 + 3 -> 5` packed case,
   additional byte-split slices/indexing, vector scalarization, raw Data
   identity, or crypto helpers only after each has an explicit encoding and replay
   contract. The guarded-delta follow-ups admit only public `Uint<64>`
   add/subtract with an exact positive literal delta when the same
   input/reference family is branch-guarded to a small finite range; the
   current focused source cases cover `IDX + 1`, `IDX - 1`, `IDX + 2`,
   `2 + IDX`, and `IDX - 2`. Wide guarded ranges still hit the
   range-policy blocker. Do not promote generic runtime arithmetic
   outside the explicit literal-fold and guard-pinned bounded
   positive-literal-delta exceptions, Data
   scalarization, broader mutable merges beyond the same-target working
   assignment-select shape, maps, disclosure, or private data under this
   item.
   Acceptance: every new operation has positive source coverage,
   malformed-row coverage, deterministic source-map/value-flow IDs,
   structural emitter validation, external validator evidence, and
   verified proof-runner replay before joining the official subset.
5. **MZK-04: broaden map-lookup fail-closed replay coverage without
   promotion.**
   Touchpoints: generated map lookup fail-closed models, generated replay
   input construction, proof-runner replay assertions, and backend
   adapter/proof-setup diagnostics if existing codes are too coarse.
   Work: continue beyond the shipped thirteen-case matrix
   (`missing-selected-key`, `missing-selected-key-row`,
   `missing-selected-key-boundary`, `missing-map-boundary`,
   `missing-snapshot`, `duplicate-normalized-key`,
   `selected-key-unfingerprintable`,
   `missing-map-value`,
   `missing-selected-value-boundary`,
   `selected-value-boundary-mismatch`,
   `selected-value-wrong-domain`,
   `selected-entry-material-mismatch`, and
   `malformed-membership-proof-contract`) to additional replay failures
   when each can be expressed at the ABI/proof-boundary layer without
   claiming membership proof support.
   Acceptance: failures remain local to `input-adapter` or
   `proof-setup`, payloads remain redacted/digested, machine phase/code
   fields are stable, and no whole-map scalar proof input is introduced.
6. **MZK-05: promote true read-only map lookup only after an official
   membership schema is pinned.**
   Touchpoints: map root/path schema, `mapLookupEvidence`,
   selected-value proof input binding, membership/non-membership
   assertions, direct emitter, replay validation, and Compact/direct
   comparison.
   Work: lower selected-entry membership evidence into official
   IrSource/proof semantics when the official map root/path contract is
   known. Until then, keep map lookup promotion blocked even if replay
   rows are well-formed.
   Acceptance: a verified official-direct map lookup fixture succeeds;
   bad map replay rows fail before verifier submission; no path treats a
   whole `MAP-OF` declaration as a scalar public input.
7. **MZK-06: finish simple disclosed-write comparison evidence.**
   Touchpoints: scalar, exact byte-vector, and scalar Field
   `MOVE ... WITH DISCLOSURE` fixtures, proof-output contracts,
   manifests, replay files, and direct-comparison artifacts.
   Work: keep ledger-write outputs separate from returns, add independent
   semantic comparison where practical, and preserve source target names,
   compact ledger names, ordinals, and redaction metadata.
   Acceptance: simple disclosed writes have verified official-direct
   promotion plus independent comparison or a recorded reason comparison
   is unavailable.
8. **MZK-07: complete group and map output semantics.**
   Touchpoints: `ledgerWriteEvents`, `mapLedgerWrites`,
   `proofRunnerOutputContract`, group write lowering, path-sensitive
   branch writes, and map write proof outputs.
   Work: preserve structured assignment-insert output promotion, promote
   read-modify update outputs only after map proof-output semantics are
   known, add read-modify-write policy;
   broaden selected same-target branch writes only where active-path
   semantics are deterministic.
   Acceptance: write order, duplicate scalar target rejection, duplicate
   normalized map key rejection, branch-path write policy, and
   map-output semantics are all visible in manifests, source maps, proof
   outputs, replay files, and comparison artifacts.
9. **MZK-08: finish witness/private input promotion and bulletin-board
   release evidence.**
   Touchpoints: witness callback lowering, proof-setup validation,
   guard assertions, bulletin `post_message` / `clear_message`, replay
   bundles, comparison gates, and public runner/tool contracts.
   Work: keep witness callbacks private, promote only witness values
   connected to supported proof boundaries, enforce complete circuit
   coverage, and replace controlled fake/self-reference comparison with
   audited Compact/direct evidence for release confidence.
   Acceptance: bad witness values fail before proof generation;
   witness-tainted public return/display/control flow is rejected; both
   bulletin entry points have complete verified replay and release-usable
   comparison evidence.
10. **MZK-09: finish machine-classified failures everywhere.**
    Touchpoints: diagnostics, manifests, proof indexes, replay files,
    CLI summaries, LSP previews, external-tool lifecycle, stale-artifact
    lifecycle, and comparison artifacts.
    Work: ensure every compile, adapter, proof-setup, proof-generation,
    verifier, contract-reject, direct-emitter, external-tool, stale
    artifact, and comparison failure carries stable phase/code, target,
    backend mode, location/source span where available, redaction,
    circuit, artifact identity, and observation status where relevant.
    Acceptance: property and CLI tests assert machine rows instead of
    human prose; adapter/proof-setup failures never produce proof or
    transaction artifacts.
11. **MZK-10: integrate generated property replay with direct artifacts.**
    Touchpoints: generated replay wrappers, raw proof-runner replay,
    direct-comparison replay, ABI/proof-plan digests, source-reference
    maps, and shrink replay.
    Work: feed ABI sidecars, proof-plan rows, direct artifact digests,
    failure phases, redaction metadata, and model/scenario IDs into
    replay so minimized failures reproduce from disk.
    Acceptance: generated parser, lowering, ABI adapter, proof-setup,
    direct-emitter, proof-runner, comparison, and artifact-lifecycle
    failures can be replayed without the generator.
12. **MZK-11: finish CLI/LSP workflow for official artifacts.**
    Touchpoints: `--midnight-summary-json`, batch/watch summaries,
    manifests, proof indexes, LSP previews, proof-file discovery, and
    artifact staleness summaries.
    Work: expose official text, `.bzkir`, keys, source maps, ABI, proof
    index, replay files, stale-artifact state, backend readiness, and
    machine diagnostics consistently across CLI and editor surfaces.
    Acceptance: a build tool or editor can locate every required
    artifact and understand why official mode succeeded, failed, or
    stayed fail-closed without scanning unrelated sidecars.
13. **MZK-12: close the release gate only for documented support.**
    Touchpoints: `STATE.md`, official tool-required suites, Compact/direct
    comparison, generated replay, and full build/test commands.
    Work: record exact supported source shapes, command names, artifact
    names, external tool versions, verification commands, and known gaps.
    Acceptance: `official-direct-zkir` is no longer fail-closed for the
    documented subset, every success claim has replayable proof evidence,
    and the remaining-work checklist can be replaced with maintenance
    work for that subset.

#### Recently Shipped Atomic Slice

The previous immediate slice was deliberately smaller than "broaden pure
expressions" as a category and is now shipped:

1. A source-level official-direct fixture now covers
   `FUNCTION IDENTITY(SOURCE-VALUE)` where `SOURCE-VALUE` and the return
   target are ordinary public numeric CABOL storage:
   `PIC 9(18)` lowering to `Uint<64>`.
2. It reuses the existing checked-copy IrSource lowering. The expected
   internal function row is `identity<Uint<64>>`; the official JSON must
   allocate one public scalar proof input, emit `copy`, record
   `fieldByteWidths: [ 8 ]`, and bind the output as
   `identity-function-call-output`.
3. Replay evidence covers one valid integer input and two local adapter
   failures: a negative value and an overwide `Uint<64>` value. Those
   failures stop before proof generation and are not represented as
   CABOL `REJECT-TRANSACTION` branches.
4. The fixture promotes only through the existing full gate:
   external IrSource validation, promoted text/map, delegated `.bzkir`
   and keys, replay input validation, proof-runner success, verifier
   success, and verified runner-contract metadata.
5. `STATE.md` names both promoted identity shapes: the existing exact
   `Bytes<32>` checked-copy and the new `Uint<64>` checked-copy.

The same ordering rationale still applies to the remaining pure work:
source-level CABOL cases that naturally produce conditionals currently
tend to carry range-guard `REJECT-TRANSACTION` rows, so expression-level
conditional promotion should wait until `wire.reject` / assertion
semantics are explicitly lowered. Official ZKIR has field `add` and
`mul` instructions, but CABOL `PIC 9` / `Uint<64>` arithmetic still
needs an explicit overflow/range policy before a field operation can be
called a source-preserving unsigned operation. Byte slice/concat,
disclosure writes, witness inputs, and map lookup remain separate
packets with their own proof-boundary semantics.

#### Open Work Packets From HEAD

Use this as the precise remaining TODO list when choosing the next
commit. The packets are ordered by dependency and by risk. A later packet
may be prototyped early only if it remains fail-closed and does not claim
official support before its prerequisites are complete.

1. **MZK-F-I-J-01: freeze the real external ZKIR/proof contract.**
   Decide whether HEAD keeps the current `midnight-zkir` 2.1 public
   contract or retargets to a newer verified public contract. Update the
   serializer/proof-tool pin contract, version probes, expected input and
   output suffixes, command summaries, digests, and manifest/proof-index
   rows. The acceptance test is not "a pin exists"; it is that no-pin,
   invalid-pin, unverified-pin, verified-but-tool-missing,
   validation-failed, stale-output, and verified-current states are
   machine-distinct while success remains blocked unless the full
   artifact/replay gate passes.
2. **MZK-G-O-01: broaden pure IrSource only by closed semantics.**
   Extend `src/midnight/direct_zkir_emit.ml` for the next pure-public
   subset only when the operation has explicit IrSource semantics:
   scalar and byte inputs, constants, deterministic comparisons,
   boolean operations, public returns, simple supported branches, and
   deterministic intrinsic calls. The `wire.expr.function-call` /
   `identity<T>` checked-copy candidate slice is now implemented for
   scalarized public `Boolean`, `Uint<N>`, `Bytes<N>`, and the narrow
   native-field `identity<Field>` copy shape; the first source-level
   `FUNCTION IDENTITY(...)` byte-vector, `Uint<64>`, and scalar
   `ZK-FIELD-ELEMENT` checked-copy fixtures now have verified
   official-direct replay evidence;
   `wire.expr.conditional` candidate lowering is implemented for those
   same scalarized domains; fixed `Bytes<N>.length` candidate lowering
   is implemented as an exact `Uint<64>` constant, and the source-level
   `LENGTH OF` shapes over `PIC X(5)` and `OCTET-VECTOR LENGTH 32` now
   have verified official-direct replay evidence, and fixed byte-length
   consumers are layout-compatible side consumers for byte-split
   concat/copy chains because they lower to exact `Uint<64>` constants.
   Single-field fixed
   byte equality (`OCTET-VECTOR LENGTH 5`) can now drive a verified
   branch return, the source-level `GOBACK RETURNING TRUE` /
   `GOBACK RETURNING FALSE` Boolean literal returns now have zero-input
   verified replay evidence, the remaining scalar comparison spellings
   (`<=`, `>=`, `!=`) now have source-level verified replay evidence
   through COBOL `IS NOT GREATER THAN`, `IS NOT LESS THAN`, and `IS NOT
   EQUAL TO` branch guards, and
   field-aligned fixed byte concat can now copy
   component fields directly when their widths match the output field
   layout. Native scalar `ZK-FIELD-ELEMENT` identity and native scalar
   `Field` conditional branches now have verified checked-copy/select
   replay coverage, while raw `USAGE DATA` identity/boundary semantics
   remain blocked in the official IrSource writer with
   `official-irsource-data-identity-semantics-not-lowered` and
   `official-irsource-data-boundary-semantics-not-lowered`. Vector
   `.length` remains outside this native Field scalar path. Boolean,
   `Uint<N>`, and native scalar `Field` constant wires now initialize
   directly in the candidate memory layout, and Field-targeted decimal
   literals use the same one-slot scalar Field layout; malformed scalar
   constants and literals fail closed with constant/literal-specific
   blockers. Keep
   non-identity function calls blocked until their official IrSource
   builtin semantics are pinned. Known crypto helper calls, including
   hash/signature helpers and BLS12-381 helper spellings, use
   `official-irsource-crypto-helper-semantics-not-pinned:<name>` so they
   are deferred as a named helper-semantics gap rather than an arbitrary
   unsupported function call. Keep
   arithmetic, state merge, map lookup, vector membership/indexing,
   witness callbacks, and disclosure writes blocked until their own
   packets define semantics.
   The source-level `FUNCTION IDENTITY(...)` fixture over `PIC 9` /
   `Uint<64>` is now shipped with valid, negative, and overflow replay
   cases, proving the type-general checked-copy path without relying on
   unresolved assertion, arithmetic, or output semantics. The
   source-level scalar `ZK-FIELD-ELEMENT` identity fixture is also
   shipped with valid, negative, over-modulus, and wrong-domain replay
   cases, proving the one-slot native Field copy path under the pinned
   scalar Field replay policy without promoting raw `USAGE DATA`.
   Each new operation needs a positive fixture, a malformed-row fixture,
   source-map/memory-layout assertions, and proof-runner replay evidence
   before it joins the official success subset.
3. **MZK-J-01: freeze replay input and verifier output schemas.**
   Finalize the versioned replay JSON shape for public inputs, ledger
   snapshots, witness returns, artifact digests, command summaries,
   proof output, verifier output, runner status, and redaction policy.
   The validator must reject stale ABI/proof-index digests, missing or
   wrong circuit names, malformed command outputs, missing success flags,
   schema-valid verifier rejection, and untrusted success. Generated
   property replay must assert phase/code fields from this schema rather
   than matching human text.
4. **MZK-K-01: complete true read-only map lookup promotion.**
   Build on the shipped `mapLookupEvidence` rows and replay-side
   `mapEntries` validation. Lower the selected map root or snapshot
   commitment, selected key, selected value, membership or
   non-membership evidence, and selected-value membership binding into
   IrSource/proof inputs; keep duplicate-key
   rejection as an adapter fail-closed rule before proof-runner
   invocation. Whole-map scalarization stays forbidden. Acceptance requires a
   verified official-direct map lookup fixture plus negative replay
   cases for missing key, duplicate key, wrong key domain, wrong value
   domain, stale commitment, and selected-entry mismatch, all failing in
   `input-adapter` or proof setup before verifier submission.
5. **MZK-L-01: add official disclosed scalar and byte-vector writes.**
   Promote `MOVE source TO ledger-target WITH DISCLOSURE` and
   `DISCLOSE source TO ledger-target` to proof output metadata. Return
   outputs and ledger-write outputs must stay separate in ABI rows,
   source maps, manifests, proof plans, replay files, and comparison
   artifacts. The first source-map/IrSource slice is shipped for simple
   scalar and exact fixed-byte `MOVE ... WITH DISCLOSURE`: assignments
   to ledger-write wires now emit official IrSource `output` rows and
   label them as `ledger-write` outputs with target metadata. The first
   proof-runner output-contract slice is also shipped: the runner
   contract derives `proofRunnerOutputContract` from
   `proofPlan.circuits[].localProofOutputs`, validates structured
   `ledgerWrites` proof-output rows for scalar and exact fixed-byte
   disclosed-write replay, and fails missing ledger-write rows in
   `proof-output`. The `DISCLOSE source TO ledger-target` alias now
   lowers through the same direct-handoff path for scalar and exact
   `Bytes<32>` writes. Configured fake-Compact byte-reference
   comparison fixtures now reach `ready-for-byte-comparison` and
   `byte-match` for the same scalar and exact `Bytes<32>` write subset.
   These fixtures prove comparison plumbing and ledger-write metadata
   preservation, not independent real-Compact semantic equivalence.
   Verified official-direct promotion evidence is now shipped for the
   canonical scalar and exact `Bytes<32>` `MOVE ... WITH DISCLOSURE`
   fixtures. Remaining work: independent semantic comparison for the
   write subset plus broader group/runtime, branch/path, and map output
   semantics beyond the straight-line distinct-leaf group fixture below.
6. **MZK-L-02: define grouped and map write output ordering.**
   Simple group `MOVE CORRESPONDING ... WITH DISCLOSURE` now preserves
   source-order matching leaf writes through direct-handoff artifacts,
   even when ledger declaration order differs, and straight-line
   distinct-leaf group writes now have verified official-direct promotion
   evidence with two structured ledger-write outputs and no return
   output. Repeated disclosed writes are now captured as ordered
   `ledgerWriteEvents` with one-based source traversal ordinals while
   `ledgerWrites` remains a deduplicated compatibility summary. Repeated
   scalar writes to the same ledger field now reject before proof-runner
   invocation under `reject-repeated-targets-v1`. Disclosed `MAP-OF`
   insert events now have stable `writeEventId` values and structured
   `map-ledger-write` output-contract rows in `ledgerWriteEvents`,
   `localProofOutputs.mapLedgerWrites`, and
   `proofRunnerOutputContract.mapLedgerWrites`. Proof-output validation
   now treats those rows as a separate `mapLedgerWrites` section keyed by
   `writeEventId`, validates supplied key/value payload shapes against the
   expected boundaries, counts map writes separately from scalar
   `ledgerWrites`, and keeps the scalar duplicate-target policy scoped
   away from map-key policy. Plain map assignment and disclosed
   `ADD`/`SUBTRACT` map updates now also carry explicit
   `mapWriteOperation`, `mapWriteSourceOperation`, read-modify flag, and
   optional operator metadata through the direct handoff artifacts and
   redacted proof-output validation rows. Disclosed read-modify rows also
   carry `mapReadModifyEvidenceStatus`,
   `mapReadModifyOldValueStatus`, required lookup/membership evidence,
   and promotion/IrSource blocker fields so the artifacts state exactly
   which old-value proof obligations are not lowered. Observed duplicate normalized
   map output keys now fail closed during proof-output validation under
   `reject-duplicate-normalized-map-output-keys-v1`; same keys in
   different maps and distinct keys in the same map remain valid. The
   generated replay-schema property now also synthesizes disclosed map
   assignment, `ADD`, and `SUBTRACT` `mapLedgerWrites` proof-output rows
   from `proofPlan.localProofOutputs` across declared `BYTESTRING`,
   `INTEGER`, and `DATA` key/value boundary families, validates them
   through the backend proof-output validator, and asserts the redacted
   map row/count/policy, operation metadata, read-modify flag, optional
   operator, declared boundary kind, payload shape, old-value/evidence
   status, required lookup/membership evidence, and blocker fields against the
   standalone `proofRunnerOutputContract`. Read-modify map rows now type
   the expected proof-output value by the declared map element type
   instead of the intermediate arithmetic expression fallback. Plain
   assignment map inserts now promote under
   `promoted-map-output-insert-v1`; read-modify map updates still remain
   blocked under `blocked-map-output-semantics-not-lowered`.
   Path-sensitive non-map
   ledger write events now carry `ledgerWritePath` branch-arm metadata,
   including arm statement counts. The promoted branch shape is an
   exhaustive public `IF` whose two arms contain only disclosed assignments
   to the same non-empty target set, with each target written exactly once
   per arm. Eligible targets are `Uint`/`Boolean` scalars or exact
   fixed-byte values, including `MOVE CORRESPONDING ... WITH DISCLOSURE`
   after expansion to matching leaves. The emitter lowers each selected
   target to field-wise `cond_select` operations plus logical ledger-write
   output metadata, and the proof-runner contract records
   `select-exhaustive-same-target-set-if-else-ledger-write-v1`. Focused
   parsed-CABOL lifecycle replay now covers the `PIC 9`, `PIC BOOLEAN`, and
   exact `OCTET-VECTOR LENGTH 32` variants; the Boolean fixture pins
   structured Boolean proof-output payloads and one-bit IrSource
   constraints. Unsupported path-sensitive non-map writes still fail closed
   before proof-runner invocation under
   `block-path-sensitive-ledger-writes-v1`. Remaining
   work: broaden branch/path runtime write promotion semantics, promote
   map insert/update output semantics, add read-modify-write map output
   semantics, and add comparison evidence for repeated/write-path policy
   beyond the scalar, selected-branch, map-key, and path-sensitive
   fail-closed fixtures. The scalar ledger-field v1 rule is duplicate
   rejection; the map-key v1 proof-output rule is duplicate normalized-key
   rejection; the branch/path v1 rule is selected same-target-set `IF`
   plus fail-closed unsupported path-sensitive non-map writes.
7. **MZK-M-00: witness private input lowering and first proof-boundary promotion.**
   Shipped at HEAD for both runtime-only staging and the first promoted
   proof-boundary witness fixture.
   The official emitter now normalizes host-call payload handling to the
   current encoder payload fields (`compactTarget`,
   `argumentExpressionInputWireIds`, `returningValueOutputWireId`, and
   `returning` metadata), binds `witnessCallbackReturnWireIds` as
   private proof inputs in the IrSource memory layout, constrains their
   bit widths, and does not emit `declare_pub_input` or `pi_skip` for
   those private indices. `wire.host-call` now passes official-text
   candidate opcode validation for typed callback-return shapes.
   Witness-only runtime circuits expose private-input metadata without
   declaring it public and report
   `private-input-bound-runtime-only-witness-no-proof-promotion`. The
   first supported provable witness fixture (`GET-LOCAL-WITNESS` ->
   `FUNCTION PERSISTENT-HASH` -> disclosed `AUTHOR-PUBLIC-KEY`) now
   reports `private-input-bound-proof-semantics-promoted`, validates
   `witnessReturns` in `proof-setup`, verifies the redacted proof-runner
   replay, and reaches `officialZkir: true` only under the verified
   official-direct gates. Bound witness values that coexist with a
   proof boundary but do not reach a supported ledger-output,
   return-output, or guard-assertion boundary report
   `private-input-bound-not-connected-to-supported-proof-boundary`
   instead of being promoted.
8. **MZK-M-01: full witness/private input promotion.**
   Extend the shipped private proof-input semantics beyond the first
   hash-disclosure fixture. Witness shape failures are `proof-setup`,
   private payloads are redacted or digested, and witness-tainted public
   display, return, or control-flow-to-public writes are diagnostics.
   `post_message` and `clear_message` now reach the IrSource candidate
   layer. Their `GET-LOCAL-WITNESS` returns stay private,
   `PERSISTENT-HASH` feeds the disclosed or asserted author-key flow,
   vacant-board and author-authorization reject guards lower to
   `assert`, and the circuits emit typed ledger-output chunks for the
   post transition and clear reset. This is still not full MZK-M: the
   whole bulletin-board contract cannot promote through official-direct
   success until replay/proof-runner promotion and direct-mode comparison
   evidence cover both entry points.
9. **MZK-N-01: standardize every failure layer.**
   Apply a single machine schema across compile errors,
   input-adapter failures, proof-setup failures, contract rejects,
   proof-generation failures, verifier rejects, unsupported emitter
   rows, external-tool failures, stale artifacts, and comparison
   mismatches. The required fields are target, backend mode, phase,
   stable code, source span when available, circuit, artifact path or
   digest, redaction status, and human message. CLI, LSP, replay, and
   properties must assert the machine fields.
10. **MZK-O-01: remove generic lowerer ambiguity.**
    Inventory remaining Midnight lowerer gaps and classify each as
    implemented, v1 rejected, or deferred with a named diagnostic:
    maps, dynamic loops, dynamic string/table/search operations,
    mutable branch merges, nested exits, private loop control,
    unsupported deterministic intrinsics, and malformed direct-emitter
    artifact rows. Official emission must not encounter an unexplained
    generic fallback for any inventoried shape.
11. **MZK-P-01: connect generated property replay.**
    Feed `contract.midnight-abi.json`, input-adapter rows, proof-plan
    rows, direct artifact digests, source-reference maps, replay
    phase/code fields, and redaction metadata into the property
    framework. The first acceptance point is a minimized replay file that
    reproduces a Midnight parser, adapter, proof-setup, direct-emitter,
    proof-runner, or comparison failure without rerunning the generator.
12. **MZK-Q-01: finish CLI and LSP artifact navigation.**
    Surface official text, `.bzkir`, keys, source maps, ABI, proof
    index, replay file, stale-artifact state, backend readiness, and
    failure phase/code in CLI summaries and LSP previews. Users and
    editor clients must be able to locate every required artifact from
    the manifest or preview alone.
13. **MZK-R-01: release gate.**
    Close full support only when official `.zkir`, `.bzkir`, keys,
    source maps, manifests, proof indexes, ABI validation, proof input
    validation, private redaction, Compact comparison, property replay,
    and focused fixtures all pass for the documented supported subset.
    `STATE.md` must then record exact commands, supported source shapes,
    known gaps, and tool versions.

#### Recommended Next Slices From HEAD

Use this list as the concrete commit sequence. Each slice should be
small enough to review independently, should include focused tests, and
should finish by running the baseline guard unless the slice explicitly
records a narrower verification reason.

2026-07-07 review note: the immediately actionable queue is the
"Concrete Remaining Work Queue" above. The best first implementation
slice from current HEAD is the narrow straight-line fixed-byte
`INSPECT ... TALLYING` official-direct promotion, followed by broader
map-lookup fail-closed replay coverage. The first follow-up
wrong-domain selected-value replay slice is now shipped; remaining work
is narrower selected-entry material or proof-boundary shape coverage
that does not claim successful map membership semantics. The older
grouped-ledger-read entry below is retained as shipped context, not as
the next task.

1. **MZK-K.1: harden grouped ledger reads before map promotion.**
   Shipped at HEAD. A verified official-direct fixture for
   `ACCOUNT-NONCE OF ACCOUNT-STATE` now uses only ABI `ledgerSnapshots`,
   preserves the leaf compact name, source name, type, and group path,
   and reaches verified proof-runner success. Whole-group
   `GOBACK RETURNING GROUP-NAME` now fails with `MIDNIGHT-GROUP-001`
   instead of silently becoming a scalar proof output. Remaining group
   work belongs to disclosed group writes and any future structured
   whole-group ABI design, not to read-only group leaf promotion.
2. **MZK-F/I/J.1: harden the selected external contract decision.**
   CABOL now keeps the current stable ledger-v8 / `midnight-zkir` 2.1
   line and records ledger-v9 / ZKIR 2.2.0 only as observed-not-selected
   pre-release evidence. Remaining work is audited public tool/runner
   evidence for the selected contracts, plus continued checks that
   authority, URI, Git ref, digest, CLI/library entry points, expected
   suffixes, version probes, proof-tool output schemas, proof-runner
   output schemas, and selected contract names/versions stay in sync.
   Acceptance: manifests distinguish unpinned, selected-name mismatch,
   unverified, verified-but-tool-missing, validation-failed, and
   verified-current states without allowing a success manifest from
   pinning alone.
3. **MZK-G.2: broaden the pure-public IrSource writer.**
   Extend the current pure-hash writer to the next deliberately small
   pure subset: public scalar inputs, byte-vector inputs, constants,
   deterministic comparison/boolean operations, deterministic
   intrinsic calls already modeled by the typed AST, public returns, and
   straight-line or clearly supported conditional control flow. The first
   scalar comparison branch-return, boolean-unary branch-return, and
   unsigned-literal branch-return shapes plus the first Boolean-binary
   branch-return shape are already promoted; arithmetic, mutable branch
   merge, and map semantics still need explicit lowerings. The first
   expression-level conditional slice is implemented as a candidate
   lowerer for scalarized public `Boolean`, `Uint<N>`, and `Bytes<N>`
   branch values. The first pure function-call slice,
   `identity<T>` as a checked copy over scalarized public `Boolean`,
   `Uint<N>`, `Bytes<N>`, and the narrow native-field `Field` copy
   shape, is now implemented as a candidate lowerer; the source-level
   spelling is `FUNCTION IDENTITY(x)`, which infers `T` from `x` and
   lowers to the internal `identity<T>(x)` direct expression. The first
   source-level `FUNCTION IDENTITY(...)` fixture over
   `OCTET-VECTOR LENGTH 32` and the first source-level
   `FUNCTION IDENTITY(...)` fixture over `PIC 9` / `Uint<64>` have joined
   the verified proof-runner promoted subset. The first property-access slice, fixed
   `Bytes<N>.length`,
   is now implemented as a candidate lowerer that emits an exact
   `Uint<64>` immediate and records `length-property-output`; the
   source-level `LENGTH OF` fixtures over `PIC X(5)` and exact
   `OCTET-VECTOR LENGTH 32` have joined the verified proof-runner
   promoted subset, the first fixed-byte equality
   branch-return fixture (`OCTET-VECTOR LENGTH 5`) has joined the same
   subset, the first multi-field fixed-byte equality branch-return
   fixture (`OCTET-VECTOR LENGTH 32`) has joined it as well, and the
   first field-aligned fixed-byte concat fixture
   (`OCTET-VECTOR LENGTH 1` plus `OCTET-VECTOR LENGTH 31` into
   `OCTET-VECTOR LENGTH 32`) has joined it as well. The first
   source-level `GOBACK RETURNING TRUE` / `GOBACK RETURNING FALSE`
   Boolean literal fixtures also promote through the verified
   proof-runner path as zero-input constant returns. Vector length
   remains unsupported. Boolean and
   `Uint<N>` constant wires now
   initialize as direct `load_imm` values in the candidate memory layout;
   byte constants keep the existing exact-width path. Native scalar
   `ZK-FIELD-ELEMENT` identity has verified replay coverage, and the
   narrow native scalar `Field` expression-level conditional shape has
   verified replay coverage using the same one-slot public Field layout;
   raw `USAGE DATA` identity and raw Data boundary paths remain
   unsupported, but now use
   `official-irsource-data-identity-semantics-not-lowered` and
   `official-irsource-data-boundary-semantics-not-lowered` instead of
   generic type/unbound-wire failures. Other function-call names remain
   unsupported. Crypto helpers without pinned official IrSource builtin
   semantics are deferred with
   `official-irsource-crypto-helper-semantics-not-pinned:<name>`.
   The source-level numeric identity slice is now shipped: valid integer
   replay promotes through the full official-direct gate, while negative
   and overflow replay inputs fail locally in the adapter before proof
   generation. Dynamic `OCCURS` conditionals should wait until
   `wire.reject` / assertion semantics are explicitly lowered, and
   `PIC 9` arithmetic should wait until the bounded unsigned
   overflow/range policy is encoded rather than relying on raw field
   arithmetic.
   Unsupported
   operations must fail before writing official text. Acceptance:
   additional pure fixtures promote through external validation and the
   verified proof-runner gate; every unsupported pure row has a named
   emitter diagnostic with source span and artifact context.
4. **MZK-J.1: harden replay and verifier schemas before adding private
   data.**
   Partially shipped for verifier-output schema, replay-input object shape,
   replay-input version, required replay sections, and explicit replay digest
   hardening: invalid replay JSON, parsed replay JSON that is not an object,
   missing/non-integer/non-`1` replay `version`, stale or non-string replay
   `midnightAbiDigest` / `proofArtifactIndexDigest`, missing proof output,
   empty verifier output,
   invalid verifier JSON, missing circuit, circuit mismatch, missing
   success flag, runner nonzero exit, schema-valid verifier rejection,
   structured `returnValue` proof-output validation, optional redacted
   SHA-256 semantic digest equality for proof-output return/ledger/map
   payloads, and digest-binding completeness reporting now use machine
   fields rather than human
   message matching. Replay artifacts expose `digestBinding.complete`,
   `digestBinding.missingDigestFields`, and stable v1 command-summary
   rows with explicit kind, plan/result presence, execution state,
   status, exit code, and non-stable command/stdout/stderr length/digest
   evidence, so blocked pre-runner paths and successful runner paths
   have explicit deterministic control metadata without treating
   path-bearing command strings as property-stable values.
   Replay artifacts also expose `replayInputTopLevelShapeStatus`, so
   malformed JSON, non-object top-level JSON, and valid replay objects are
   distinguishable without echoing raw replay payloads. Replay and proof
   output value rows now also expose redacted payload-shape metadata
   (`payloadShape`, `payloadShapeStatus`, `payloadValueFields`,
   `payloadValueFieldCount`, and `payloadValueRefStatus`) across scalar
   values, `valueRef`, `vectorElements`, `mapEntries`, return values,
   ledger writes, and map ledger-write key/value payloads. Ambiguous
   `valueRef`+value and multi-value payloads keep the existing
   fail-closed replay/output diagnostic codes. Remaining work is semantic
   equality for proof outputs and the final digest binding between replay
   input, `.bzkir`, keys, proof output, and the real runner format.
5. **MZK-K.2: design-lock true map lookup semantics before coding
   promotion.**
   Shipped at HEAD as boundary metadata. Ledger map lookup expressions
   now produce `mapLookupEvidence` rows in the direct boundary, proof
   plan, input-adapter contract, and proof-runner input contract. The
   rows bind the selected map name, selected key expression, key/value
   domains, redacted replay payload policy, and required evidence list:
   selected-key binding, selected-value binding, map-root or snapshot
   commitment, membership evidence, non-membership policy,
   duplicate-key rejection, and value-domain checks. They remain marked
   `blocked-map-lookup-evidence-not-lowered` until MZK-K.3 lowers them
   into real IrSource/proof semantics.
6. **MZK-K.3: implement map lookup promotion only after MZK-K.2.**
   In progress. The first replay-adapter slice enforces the simple public
   selected-key case: the selected key must be present in
   `entryArguments`, must fingerprint under the selected-key boundary,
   and must match a key in the named `ledgerSnapshots` map. Valid map
   snapshots also get a redacted adapter-side commitment digest over the
   canonical sorted normalized key/value fingerprints, with algorithm and
   entry-count metadata. Matched selected entries now also get a redacted
   selected-entry material digest over the normalized selected
   key/value fingerprints and emits a redacted `derivedProofInputs` row
   only after selected-key, membership, and selected-value validation
   all succeed. The proof-runner input contract lists expected
   adapter-derived snapshot-root and selected-entry commitments
   separately from `requiredReplayInputCount`. The IrSource candidate path now
   recognizes `wire.expr.map-lookup`, records a
   `mapLookupEvidenceLowering` row, skips whole-map scalarization,
   labels the replay-adapter snapshot commitment as the current source,
   binds the derived `Bytes<32>` / `[1, 31]` snapshot commitment as a
   public proof input, marks that snapshot commitment as the bound
   snapshot-root proof input, binds a `Bytes<32>` selected-entry commitment proof
   input, emits an official v2 `assert` over folded selected key/value
   hash-equality checks, binds the selected value output to a
   selected-value proof input, and resolves map input roles through
   reference-equivalent map wires so `wire.expr.reference` lookup
   receivers inherit the underlying ledger/linkage/public map role. It
   still blocks on explicit
   membership-proof and selected-value membership-binding
   obligations. Replay artifacts now reject top-level replay-supplied
   `derivedProofInputs`, `mapLookupEvidence`, `membershipProof`, and
   `selectedValueMembershipBinding` payloads with map-specific
   `input-adapter` failures; these proof-semantic rows remain
   adapter/ABI-derived and redacted until an official map
   membership-proof schema is pinned. Continue by lowering a simple
   read-only map lookup to official proof inputs using the locked
   semantics. Add positive, missing key, duplicate key, wrong-key-domain,
   wrong-value-domain, and map-root/digest mismatch fixtures. Acceptance:
   the map fixture reaches verified official-direct success, bad replay
   rows fail in `input-adapter`, and no whole-map scalarization path
   exists.
7. **MZK-L.1: promote disclosed scalar and byte-vector ledger writes.**
   Lower `MOVE source TO ledger-target WITH DISCLOSURE` and
   `DISCLOSE source TO ledger-target` to official public output metadata.
   Keep return outputs distinct from ledger-write outputs. Shipped
   staging: simple scalar and exact fixed-byte `MOVE ... WITH
   DISCLOSURE` assignments now emit v2 IrSource `output` rows on the
   assigned ledger-write wires; the IrSource map labels those rows as
   `outputKind: ledger-write` with output wire, value name, source name,
   and type metadata. Shipped proof-runner staging: `proofRunnerOutputContract`
   is emitted beside `proofRunnerInputContract`, replay artifacts carry it
   in deterministic fields, and scalar plus exact `Bytes<32>` disclosed
   writes require structured redacted `ledgerWrites` proof-output rows.
   The `DISCLOSE source TO ledger-target` alias path now has focused
   direct-handoff coverage for scalar and exact `Bytes<32>` writes.
   Configured fake-Compact scalar and byte-vector byte-reference
   comparison fixtures now pass. Verified official-direct promotion now
   covers the canonical scalar and exact `Bytes<32>` `MOVE ... WITH
   DISCLOSURE` fixtures. Remaining MZK-L.1 work is independent
   real-Compact semantic comparison for the simple write subset.
8. **MZK-L.2: add group disclosure and map output writes.**
   Simple group `MOVE CORRESPONDING ... WITH DISCLOSURE` direct-handoff
   artifacts now preserve source-order matching leaf writes, including
   cases where ledger declaration order differs. The same straight-line
   distinct-leaf group shape now has verified official-direct replay
   evidence with two ordered structured ledger-write proof outputs.
   Repeated disclosed writes are recorded in ordered `ledgerWriteEvents`
   metadata with source traversal ordinals. Repeated scalar writes to the
   same ledger field now reject before proof-runner invocation under
   `reject-repeated-targets-v1`; observed duplicate normalized map output
   keys now reject during proof-output validation under
   `reject-duplicate-normalized-map-output-keys-v1`; unsupported
   path-sensitive non-map ledger writes reject before proof-runner
   invocation under `block-path-sensitive-ledger-writes-v1` while
   retaining redacted branch-arm path metadata, and exhaustive public `IF`
   shapes whose arms contain only disclosed assignments to the same
   non-empty `Uint`/`Boolean` scalar or exact fixed-byte target set promote
   under `select-exhaustive-same-target-set-if-else-ledger-write-v1` when
   each target appears exactly once per arm.
   Remaining work: broaden branch/path and map insert/update proof-output
   semantics and add comparison evidence for the repeated/write-path
   policies beyond current selected/fail-closed behavior.
   Acceptance: manifests, source maps, proof outputs, and replay files
   preserve write order and distinguish scalar, group, duplicate, and map
   outputs.
9. **MZK-M.1: promote witness/private inputs.**
   Lower `CALL "GET-LOCAL-WITNESS" RETURNING target` to private proof
   input wires, validate witness payloads in `proof-setup`, and keep all
   private values redacted or digested in artifacts. Acceptance: bad
   witness values never reach proof generation, witness-tainted public
   return/display/control-flow cases get privacy diagnostics, and the
   bulletin-board `post_message` and `clear_message` flows compare
   against Compact-managed output.
10. **MZK-N.1: make every failure layer machine-classified.**
    Apply the same phase/code/source-span/redaction schema to compile,
    input-adapter, proof-setup, contract-reject, proof-generation,
    verifier-reject, emitter-unsupported, external-tool, and
    artifact-lifecycle failures. Acceptance: CLI, LSP, replay artifacts,
    manifests, and property tests can assert phase/code without matching
    human diagnostic text.
11. **MZK-O.1: inventory and close remaining lowerer gaps.**
    Enumerate maps, bounded dynamic loops, dynamic string/table/search
    operations, branch/state merge semantics, private loop control,
    nested exits, intrinsic gaps, and malformed direct-emitter rows.
    Classify each as implemented, v1 rejected, or deferred with a named
    diagnostic. Acceptance: official emission cannot encounter a generic
    fallback for any inventoried source shape.
12. **MZK-P.1: connect generated property replay.**
    Feed ABI sidecars, input-adapter contracts, proof-plan rows, direct
    artifact digests, source-reference maps, failure phases, and replay
    output digests into the generated property framework. The current
    proof-output bridge now covers current scalar/return rows and the
    structured map assignment/add/subtract `mapLedgerWrites` row contract
    across declared key/value boundary families; richer ABI-driven value
    families, broader generated map read-modify/lookup output scenarios, standalone replay,
    and shrink integration remain open. Acceptance:
    minimized Midnight failures
    replay from disk and preserve redaction.
13. **MZK-Q.1: finish user-facing workflow.**
    Add CLI and LSP summaries for official text, binary, keys, source
    map, ABI, manifest, proof index, replay file, stale artifacts, and
    backend readiness. Acceptance: users can locate every required proof
    artifact from the manifest or LSP preview alone.
14. **MZK-R.1: close the release gate.**
    Run the full guard plus official Midnight tool-required suites,
    record the exact supported subset and tool versions in `STATE.md`,
    and replace this checklist with a maintenance checklist only after
    every official success claim has proof artifacts and replayable
    validation evidence.

#### Critical Path Runbook From HEAD

This is the execution order to use when turning the checklist into
commits. It deliberately separates implementation work from design gates
that depend on official Midnight semantics. A slice may stop at metadata,
adapter validation, and fail-closed diagnostics when the official
primitive needed for honest proof semantics has not been verified yet;
it must not invent a CABOL-only proof rule and call that official ZKIR
support.

1. **Run the baseline and capture the starting state.**
   Check `git status --short --untracked-files=all`, confirm unrelated
   local edits are not part of the slice, and run the narrow test that
   already covers the area being changed. For map work this is
   `dune exec test/test_midnight.exe`; for property replay integration it
   is `dune exec test/property/test_generated_properties.exe`.
2. **Freeze the external contract decision before broadening success.**
   Decide whether the current ledger-8 / `midnight-zkir` 2.1 contract
   remains the pinned official contract or whether CABOL retargets to a
   newer public contract. Record authority, source URI, Git ref, content
   digest, command/library entry points, accepted IR versions, output
   suffixes, version probe, validator command, proof command, runner
   command, and verifier-output schema. This step may update docs and
   machine metadata, but pinning alone must still leave unsupported
   compiles fail-closed.
3. **Broaden pure IrSource only where lowering is fully known.**
   Add one pure-public operation family at a time: public input packing,
   literal constants, comparisons, boolean operations, deterministic
   intrinsics with verified instruction mappings, and branch-return
   forms that lower to already verified `cond_select` / `output`
   patterns. Every added row needs a positive fixture, an unsupported
   negative fixture, source-map evidence, external `mock-compile`
   validation when configured, and proof-runner replay before
   `officialZkir: true`.
4. **Freeze replay input and verifier schemas before private data.**
   Complete the replay-input shape for public inputs, ledger snapshots,
   proof artifacts, command summaries, artifact digests, runner outputs,
   verifier JSON, and redaction policy. The acceptance check is not that
   the runner returns success; it is that every malformed, stale,
   mismatched, empty, missing, rejected, or untrusted runner case has a
   stable machine phase/code and cannot accidentally promote.
5. **Resolve the remaining official root and membership primitive
   question for maps.** The official ledger-8 / `midnight-zkir` v2
   assertion primitive is now used for selected-entry commitment equality.
   Before promoting map lookup, verify the official IrSource/ZKIR
   mechanism for binding a map root or snapshot root and consuming
   membership or non-membership evidence. If the official contract does
   not expose those semantics yet, keep map lookup in
   candidate/fail-closed status and only add metadata/tests that make the
   blocker clearer.
6. **Bind map roots as proof inputs without scalarizing the map.**
   Shipped for the current snapshot-root candidate path: the
   replay-adapter snapshot commitment materializes as a redacted
   `derivedProofInputs` row, the proof-runner input contract counts it
   separately from replay-supplied inputs, and `mapLookupEvidenceLowering`
   reports `mapRootProofInputBound: true` without whole-map
   scalarization. The root value is still the repository's canonical
   snapshot commitment over normalized map-entry fingerprints, not a
   final Midnight map root.
7. **Materialize selected-entry field bytes only with verified packing.**
   The current code records redacted selected-entry material digests,
   emits a redacted adapter-derived proof-input row for validated
   selected entries, and exposes a selected-entry commitment proof-input
   contract. The v2 IrSource candidate now asserts the selected
   key/value hash against that selected-entry commitment. The next step
   is not another selected-entry indicator; it is the map root/snapshot
   membership proof that makes that selected entry meaningful.
8. **Lower map membership and non-membership policy.**
   Implement positive membership, missing-key behavior, wrong-key-domain,
   wrong-value-domain, and digest/root mismatch fixtures as
   adapter/proof-input checks first; keep duplicate-key rejection under
   the adapter-bound normalized-key policy. Promote only
   once the circuit proves the selected key/value relationship against
   the committed root, not merely because the replay adapter found a
   matching row.
9. **Bind selected value output to proven membership.**
   The selected value proof input and lookup output must be constrained
   to the same member proven by the membership witness. A fixture that
   swaps the selected value while keeping the selected key and map root
   stable must fail before official success. This is the last map step
   before a simple read-only lookup may promote.
10. **Promote disclosed ledger writes after read-only inputs are honest.**
    Implement scalar and byte-vector `MOVE ... WITH DISCLOSURE` outputs,
    then group disclosure, then map insert/update outputs. Proof outputs
    must distinguish returns from ledger writes, preserve write order,
    and reject duplicate or conflicting write semantics according to a
    documented rule.
11. **Promote witness/private inputs after public output rules exist.**
    Lower `CALL "GET-LOCAL-WITNESS" RETURNING target` to private proof
    inputs, validate witness payloads in `proof-setup`, redact or digest
    private values in all artifacts, and reject witness-tainted public
    return/display/control-flow paths unless the disclosure is explicit.
    The bulletin-board `post_message` and `clear_message` flows belong
    here, not in the earlier pure-public milestone.
12. **Close the failure vocabulary and lowerer inventory.**
    Every remaining source shape must be implemented, v1-rejected, or
    deferred behind a named diagnostic before release. That includes
    maps beyond read-only lookup, bounded dynamic loops, dynamic
    string/table/search operations, mutable branch merges, private loop
    control, nested exits, malformed emitter rows, artifact lifecycle
    failures, and external-tool failures.
13. **Wire generated property replay and user workflow last.**
    Feed ABI sidecars, proof-plan rows, direct artifacts, source maps,
    failure phases, artifact digests, and redaction policy into the
    property framework once replay files exist. Then finish CLI/LSP
    summaries and release documentation so users can find every official
    artifact from manifests or editor previews alone.

Hard stop conditions for every slice:

- do not set `officialZkir: true` or `rawZkirEmitted: true` for a new
  source shape until validated official text/map, current `.bzkir` and
  keys, proof-runner replay, verifier success, and verified runner/tool
  contract metadata all agree;
- do not replace an unknown official assertion, map-root, membership, or
  persistent-hash rule with a CABOL-local convention;
- do not leak raw witness values, raw private map keys, or raw private
  map values in manifests, proof indexes, replay output, CLI summaries,
  LSP previews, or property artifacts;
- do not let Compact-managed artifacts satisfy official-direct
  artifact rows;
- do not promote map lookup while whole-map scalarization is still the
  only available path.

#### MZK-F.1: Finish Serializer Pin Intake Hardening

Status: closed for the current in-tree harness. The typed pin record,
strict JSON file loader, centralized CLI/env source-selection policy,
manifest/proof-index mirroring, verified linter-only handling,
fail-closed readiness gate, malformed pin coverage, env-selected bad
file coverage, CLI-over-env precedence coverage, and stale official
text/map artifact coverage are shipped.

Acceptance evidence:

- pin-source selection is tested through
  `official_serializer_pin_path_from_sources`: blank env values are
  ignored, non-blank env values are selected, and explicit CLI paths win
  over env paths;
- malformed JSON and schema errors cover wrong `format`, wrong
  `version`, wrong `target`, missing required fields, and bad env file
  loading;
- semantic pin validation covers unknown pin kinds, missing official
  source URI, missing content digest, non-official verified source URI,
  and missing validation command;
- stale `direct-zkir/official/<circuit>.zkir` and
  `<circuit>.zkir.map.json` files are listed as stale by
  `officialDirectSerializerToolContract`, marked untrusted, and never
  promoted to current official output;
- linter-only official pins remain distinct from serializer pins:
  `officialLinterContractPinned: true` does not set
  `pinnedOfficialSerializerContract` or `officialGrammarPinned`;
- the official direct backend remains unavailable with
  `official-zkir-serializer-unimplemented` until MZK-G.

Guard commands:

```sh
dune exec test/test_midnight.exe
dune exec test/lsp/test_compile_helper.exe
dune exec test/property/test_compiler_properties.exe
dune exec test/property/test_generated_properties.exe
dune build @all
git diff --check
```

#### MZK-F.2: Pin The Real Official Serializer Contract

Status: partially advanced. The public `midnightntwrk/midnight-ledger`
`zkir` crate now provides a concrete command/library contract CABOL can
record: `midnight-zkir` 2.1.0 accepts `IrSource` JSON version 2.0/2.1,
serializes tagged `.bzkir`, and exposes `zkir` CLI validation/keygen
entry points. A 2026-07-03 external ref check observed that `ledger-8`
is still at `b3551952593f44e82308ca4802bfb849453ea199`, `main` is at
`730dba0875e75bb317e3ac81200326ef634249be`, and a newer public
`zkir-2.2.0` tag exists at
`b49ab46392ba1ad2d1b9625cde293c17747e9b67`; this implementation slice
does not silently retarget, so the current verified pin remains the
ledger-8 / v2.1 contract until a separate retarget decision lands.
That selection is now centralized in
`Official_external_contract.decision_json` and emitted as
`cabol-midnight-official-external-contract-decision` across the official
text, manifest, proof index, proof-tool lifecycle, proof-runner contract,
backend readiness, and standalone replay artifact surfaces. Serializer
command/library pins must match the selected
`midnight-zkir-ir-json-v2` contract/version before validating as
official evidence.
CABOL can ingest that contract through a verified
serializer-command pin and can emit untrusted v2 JSON candidates for the
closed pure-public subset summarized in `MZK-G`, including the early
pure hash and scalar branch-return shapes plus later checked-copy,
length, vector, slice, concat, indexed-read, and selected branch/write
fixtures. It now has a configured-command validation path
that probes the serializer version and runs `mock-compile` against each
generated IrSource JSON candidate, recording captured command status and
stable failure codes in the manifest/proof-index serializer contract.
It still does not ship a default validator discovery policy or a
verified default official toolchain. Promotion and delegated proof
artifact generation exist only through explicit configured commands for
the current narrow pure hash, scalar branch-return, and boolean-unary
branch-return shapes plus the unsigned-literal and Boolean-binary
branch-return shapes, and verified official success is currently limited
to those paths after proof-runner replay and verifier checks pass.
Broader pure-public,
mutable branch, ledger, disclosure, witness, and map cases still remain
blocked until their own writer, replay, and comparison coverage lands.

Next actions:

1. Record the exact authority, source URI, content digest, contract
   name, contract version, target, and pin kind.
2. Record whether the pinned contract is the public ZKIR JSON IR command
   contract, a future textual grammar, a library interface, or a
   validation/linter contract.
3. Record the validation command or library entry point. For the public
   CLI contract this is `zkir mock-compile <candidate>` for JSON IR
   validation before key generation. The configured-command path is now
   implemented; the remaining work is to make this the pinned official
   validator in a tool-required environment rather than an embedding-only
   command.
4. Validate the pin using the same strict loader available to CLI,
   batch, watch, and embedding callers.
5. Update golden manifests/proof indexes so `pinStatus` moves to the
   verified official state while official emission still stays blocked
   until output checks and artifact promotion are implemented.

Done when:

- CABOL can distinguish "official contract pinned but output validation
  missing", "external validation failed", "candidate validated but
  promotion missing", and "official contract unpinned";
- the pin record is enough for a reviewer to reproduce the official
  source and digest;
- no success manifest is possible from pinning alone.

#### MZK-G.1: Add A Serializer Invocation Gate Before Real Emission

Status: closed for the current fail-closed harness. This does not mean
official `.zkir` emission exists; it means the lifecycle gate that will
protect official text emission now exists and is tested.

Acceptance evidence:

- `officialDirectSerializerToolContract` records configured-but-not-run
  serializer commands when the tool is unconfigured or blocked, missing
  serializer commands, tool discovery, real version probing for
  explicitly configured available validators, external `mock-compile`
  validation results, planned candidate inputs, planned official text
  outputs, stale output detection, and fake lifecycle status;
- embedding callers can inject an `official_serializer_tool_config` with
  a fake serializer lifecycle without running a real external command
  and without writing official artifacts;
- fake lifecycle validation checks a structured candidate-input
  preflight before fake invocation: target/format, backend mode,
  contract name, verified serializer pin, pinned serializer contract,
  official-text AST circuits, candidate file paths, source-map paths,
  source encoder/emitter references, AST/candidate digests, per-circuit
  text validation, source-map line references, and the official-shaped
  `IrSource` JSON candidate path, map path, v2.1 version, non-empty
  text, digest, validation-readiness object, `num_inputs` /
  instruction shape, memory layout, and instruction mappings. The ABI
  sidecar check validates the ABI format, target, contract, schema
  version, backend mode, non-official flags, contract interface
  circuits, input-adapter circuits, declaration entries, and proof-plan
  circuits against the planned candidate circuit list. It also checks
  fake version probe success/failure, incompatible versions, fake
  invocation nonzero exits, missing `.zkir`, missing
  `.zkir.map.json`, empty text output, stale source-map output, and
  validation-command nonzero exit;
- fake success still records `officialZkir: false`,
  `rawZkirEmitted: false`, `invoked: false`, and untrusted fake output
  digests;
- real external validation success records
  `externalIrSourceValidationStatus:
  external-validation-succeeded`, `readyForPromotion: true`, promotes
  the validated IrSource candidate and source map into
  `direct-zkir/official/<circuit>.zkir` and `.zkir.map.json`, and then
  reports `official-text-promoted-binary-key-lifecycle-blocked` unless a
  configured proof artifact command is also available;
- after validated text/map promotion, the configured proof artifact
  command is invoked once per compile using the command contract
  `<tool> compile <official.zkir> <official.zkir.map.json>
  <contract.midnight-abi.json> <out.bzkir> <out.prover>
  <out.verifier>`. A successful run records
  `externalProofToolLifecycleStatus: external-proof-artifacts-generated`,
  `toolVersionProbeStatus: version-probe-succeeded`,
  `toolInvocationStatus: proof-artifact-generation-succeeded`,
  `generatedOfficialProofArtifacts`, and
  `generationStatus: generated-current` / `trustedForCurrentCompile:
  true` for `.bzkir`, prover-key, and verifier-key rows;
- promoted text/map rows remain `promoted-current`; generated delegated
  rows are trusted only when all required outputs are present and
  non-empty. Version-probe failures, failed invocations, missing output,
  empty output, and stale pre-existing official files keep the official
  backend fail-closed with `official-proof-tool-*` failure codes;
- even after text/map/binary/key generation succeeds, `officialZkir` and
  `rawZkirEmitted` remain false until proof-runner replay and verifier
  checks exist. The proof-runner contract/readiness layer now records
  whether the runner is configured, available, version-probed, and
  statically ready for replay, but the remaining successful-runner
  blocker is `official-proof-runner-replay-inputs-not-supplied`;
- the manifest and proof index can distinguish no official contract,
  missing serializer implementation, missing serializer command, version
  probe failure, external validator failure, fake serializer validation
  failure, stale serializer outputs, delegated proof-tool failures, and
  the later proof-runner blocker.

#### MZK-G.2: Implement Official Text Serialization For The First Pure Subset

Status: partially advanced. CABOL now emits untrusted v2 `IrSource`
JSON candidates under
`direct-zkir/official-text/<circuit>.ir-source-v2.zkir`, with map
sidecars that record memory slots, source instruction references, and
byte-vector field chunking. The covered shapes are still deliberately
small: the pure hash scalarization path, read-only scalar/byte/group-leaf
ledger returns, the first public scalar branch-return path, the first
boolean-unary scalar branch-return path, the first unsigned-literal
scalar branch-return path, the first Boolean-binary scalar
branch-return path, and the first Boolean and unsigned constant-only
return paths. Those branch paths lower
`wire.expr.binary-op` equality/comparison to upstream `test_eq` /
`less_than`, lower boolean `wire.expr.unary-op` `NOT` to upstream
`not`, lower Boolean `wire.expr.binary-op` `AND` / `OR` to
`cond_select` guarded by the left operand with `00` / `01` immediates,
lower typed literal rows to upstream `load_imm`, lower
`wire.branch` with two `GOBACK RETURNING` arms to `cond_select` plus
`output`, and still reject mutable branch state merge or non-return arms
before official promotion. Non-Boolean `AND` / `OR` operands remain
unsupported and must block before promotion. The official
serializer candidate-input preflight now treats the JSON plus map as a
required validator input and reports stable failures for malformed
paths, digests, validation readiness, JSON shape, or map shape. The
backend can invoke an explicitly configured external validator with
`mock-compile <candidate-irsource-json>` and records success/failure in
`officialDirectSerializerToolContract`. For the covered subset,
successful validation now promotes the candidate and map into
`direct-zkir/official/` with current-compile trust metadata. It is still
blocked on default official tool discovery/selection, broader pure
subset coverage, verified official tool/library hardening, mutable
branch merge semantics, and generalized proof-runner replay/runtime
input values beyond the currently covered fixtures.

Next actions:

1. Select the smallest pure-public subset from the typed official-text
   AST: deterministic public inputs, deterministic expressions, public
   returns, no ledger state, no witness callbacks, no disclosure writes,
   no map writes, and no private-tainted control flow.
2. Continue extending the current v2 JSON writer beyond the pure hash,
   scalar branch-return, boolean-unary branch-return, unsigned-literal
   branch-return, first Boolean-binary branch-return, first Boolean
   constant-only return, and first unsigned constant-only return shapes,
   or deliberately reject
   unsupported opcodes before emission.
3. Broaden promotion beyond the currently covered pure candidates only
   after the corresponding v2 JSON writer rows are externally validated.
4. Reject unsupported opcodes with stable emitter diagnostics before any
   official text file is written.
5. Select the default official validator discovery/tool-required policy;
   validation success remains a precondition for promotion rather than a
   success manifest by itself.
6. Keep candidate artifacts under `direct-zkir/official-text/` separate
   from official artifacts under `direct-zkir/official/`.

Done when:

- pure hash and the other selected pure fixtures produce deterministic
  official text and source maps without Compact;
- unsupported rows fail before output;
- generated official text is never confused with candidate
  `.zkir.candidate` sidecars.

#### MZK-H: Promote First Pure Official Success Manifests

Status: partially implemented for the first pure-hash success path, the
first public scalar branch-return success path, and the first
boolean-unary, unsigned-literal, Boolean-binary scalar branch-return,
and source-level Boolean and unsigned constant-only success paths.
CABOL now promotes
`official-direct-zkir` to selected and sets `officialZkir: true` /
`rawZkirEmitted: true` only when the backend mode is explicitly
`official-direct-zkir`, validated official text and source-map promotion
succeeded, delegated `.bzkir` / prover-key / verifier-key generation
succeeded, the proof runner proved and verified the replay input, and
the runner contract metadata is explicitly verified. Text-only success
was not adopted as a separate success state.

Next actions:

1. Keep the success gate centralized so the manifest, proof index,
   replay artifact, CLI summary, and LSP preview cannot disagree.
2. Broaden the pure-public subset only by reusing the same gate:
   validated official text/map, current trusted `.bzkir` and keys,
   successful proof-runner replay, and verified runner/tool contract
   metadata. Do not treat AST-level branch acceptance as enough for
   promotion; the IrSource writer must also have a semantics-preserving
   lowering such as the current `cond_select` branch-return subset.
3. Add negative tests proving ledger, witness, disclosure, map-write,
   stale artifact, untrusted runner, verifier-rejected, and
   private-tainted fixtures cannot inherit the covered pure success paths.
4. Add generated-property replay assertions for the promoted pure path
   and for the blocked non-pure paths.

Done when:

- success booleans are truthful and internally consistent;
- text-ready, proof-artifact-ready, runner-untrusted, verifier-rejected,
  and proof-ready states cannot be confused;
- every selected pure-public fixture uses the same gate;
- non-pure fixtures remain fail-closed until their own MZK-K/MZK-L/MZK-M
  promotion slices land.

#### MZK-I: Implement Binary `.bzkir` And Key Lifecycle

Status: partially implemented for the promoted pure-hash subset through
the configured external-command lifecycle. The proof-tool side now has a
structured `cabol-official-proof-tool-pin` gate: invalid pins block
before invocation, no-pin/unverified-pin generated artifacts remain
auditable but untrusted, and only `valid-official-pin` proof-tool
evidence can mark `.bzkir`, prover-key, and verifier-key rows trusted.
The first proof-runner replay success gate also exists. The remaining
work is replacing the test pins with audited public tool/library
evidence, final output schema pinning, and broader promoted subsets.

Next actions:

1. Replace the current narrow external command contract and test pin
   with audited official Midnight proof-tool/library evidence:
   `<tool> compile <official.zkir> <official.zkir.map.json>
   <contract.midnight-abi.json> <out.bzkir> <out.prover>
   <out.verifier>`.
2. Preserve the current one-shot lifecycle discipline: after validated
   official text/map promotion, run version probe once and invoke one
   compile command per promoted circuit; pass only validated official
   text, source map, ABI/proof-plan sidecar, and output paths into the
   tool/library.
3. Keep recording `.bzkir`, prover key, verifier key, source map,
   digest, size, freshness, generation status, validation status, tool
   name, tool version, command line, stdout/stderr length/digest
   redaction metadata, and exit code in the proof artifact index and
   primary manifest.
4. Continue to fail official mode on missing, empty, stale,
   incompatible, wrong circuit, wrong target, wrong version,
   digest-mismatched, invalid-pin, unpinned, or unverified-pin outputs.
   Current coverage includes version-probe failure and missing output for
   the real configured path, generated-but-untrusted proof-tool outputs,
   invalid proof-tool pins, and a broader fake lifecycle matrix.
5. Keep Compact-managed `zkir/` and `keys/` artifacts separate from
   `direct-zkir/official/` artifacts and never allow Compact-managed
   files to satisfy official-direct proof artifact rows.

Done when:

- the pure official subset has a complete current proof artifact family
  under audited public proof-tool/library contract evidence, not just a
  verified test command fixture;
- every required artifact can be located from the manifest alone;
- no success manifest is written for incomplete, stale, or incompatible
  proof artifacts.

#### MZK-J: Add Local Proof Generation And Verification

Status: partially started. CABOL now records
`officialDirectProofRunner` after trusted text/map/binary/key artifacts
exist. That contract covers runner configuration, command discovery,
version probing, tool-version capture, ABI-derived replay input
requirements, the `prove-and-verify` command shape, no-runner/missing
runner/version-probe failures, missing replay inputs, replay-input
validation failures, runner invocation failures, proof/verifier output
validation failures, verifier rejection, a
`proof-runner-prove-and-verify-succeeded-untrusted` state, and an
explicitly verified
`proof-runner-prove-and-verify-succeeded-verified` state. CABOL can now
accept an explicit `contract.midnight-replay-input.json`-style file via
embedding configuration or `CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT`, write a
provisional proof artifact index for the runner input, validate the
replay file's top-level format/version/target/contract/backend/circuit
identity, required `entryArguments` / `ledgerSnapshots` /
`witnessReturns` array sections, and input rows against
`inputAdapterContract`, invoke `<runner> prove-and-verify ...`, and
verify non-empty proof output plus an explicit verifier-output schema.
The verifier JSON must parse, must name the replayed circuit, and must
contain Boolean `verified` or `success`; schema defects are
output-validation failures, while a valid false verifier result is a
verifier rejection. The proof-runner contract and standalone replay
artifact now normalize those parsed verifier facts into a stable
`verifierResult` object with accepted/rejected/schema-invalid/not-run
status, raw and normalized circuit names, the accepted success-field
alias, normalized success/verified booleans, and machine failure codes.
For the first pure-hash, scalar branch-return,
boolean-unary branch-return, unsigned-literal branch-return,
Boolean-binary branch-return, Boolean constant-only, and unsigned
constant-only circuits, explicit verified runner-contract metadata now
promotes the
final compile result to `officialZkir: true` and `rawZkirEmitted: true`;
untrusted runner success remains blocked.

Next actions:

1. Harden the replay input value schema beyond the shipped top-level
   object contract, integer `version: 1`, optional digest checks, required
   top-level section array contract, and local vector/map payload
   fingerprints: bind the final real-runner artifact digest chain once
   the official runner format is pinned.
2. Promote proof-setup validation from replay/ABI boundary checks into
   actual private witness proof wires. The current replay validator
   accepts redacted witness handles, validates raw witness values against
   ABI return boundaries, enforces required/extra/duplicate callback
   rows, normalizes COBOL source and Compact callback spellings, and
   redacts private payloads. It still must lower those private values
   into official proof inputs before witness-heavy circuits can promote.
3. Broaden output validation. The current runner output gate requires
   non-empty proof output and JSON verifier output with matching
   `circuit` plus Boolean `verified` or `success` true, and records a
   stable normalized `verifierResult`; it still needs final official
   proof-output schema and circuit/artifact digest binding once the real
   runner format is pinned.
4. Split and normalize failure phases across every runner branch:
   `contract.midnight-proof-runner-replay.json` now exposes a stable v1
   `machineStatus` object with phase/code/status/outcome, but the final
   MZK-N vocabulary still needs matching objects on remaining
   non-emitter diagnostic layers, CLI projections, and broader
   official-workflow LSP surfaces.
5. Persist replay metadata sufficient for deterministic reruns:
   command argv, runner version, ABI digest, proof-artifact digest,
   replay-input digest, trusted official `.bzkir` / prover-key /
   verifier-key digests, output digests, exit code, stdout/stderr
   length/digest summaries, redaction status, and source/circuit context.
   The standalone
   `contract.midnight-proof-runner-replay.json` artifact now carries a
   stable v1 schema contract, machine phase/code/outcome fields,
   ABI/provisional-proof-index/replay-input/trusted-proof-artifact/
   proof-output digests, digest-binding status, command summaries,
   property-replay assertions, and a runner object with raw command logs
   redacted. Command summaries are now a stable v1 sub-contract with command kind,
   plan/result presence, executed state, status, command presence,
   command byte length/digest, exit code, stdout/stderr byte
   lengths/digests, digest algorithms, and an explicit summary redaction
   policy. The raw command and digest/length evidence are artifact-local
   evidence and are deliberately not advertised as property-stable
   replay fields because configured tools and temporary paths vary by
   run; the remaining work is broader generated property replay and final
   official runner/tool verification.
6. Keep official success promotion limited to checks that pass under a
   verified official runner/tool contract. The first pure-hash and scalar
   branch-return paths now use this rule; broader pure, ledger,
   disclosure, witness, and map circuits must each earn it through their
   own replay fixtures.
7. Add the remaining generated replay/property negatives before any real
   official runner is required: broader vector/map value-shape scenarios
   and final digest mismatch cases once the real runner schema is pinned.
   Current focused coverage includes
   no replay file, stale/invalid replay digests, overwide public bytes,
   missing or non-array replay sections,
   missing/extra/duplicate/wrong-domain/range ledger snapshots, short
   and long byte-vector ledger snapshots,
   required witness absence, extra and duplicate witness rows, bad
   witness domain, overwide witness bytes, missing witness value, runner
   nonzero exit, missing proof output, missing or empty verification
   output, invalid verification JSON, missing verifier circuit, verifier
   circuit mismatch, missing verifier success flag, schema-valid verifier
   reject, `success: true` alias acceptance, and successful pure hash
   prove-and-verify. Generated replay-schema coverage also includes
   deterministic invalid-JSON, non-object top-level replay, missing-section,
   verifier-reject, proof-output-circuit-mismatch,
   verification-circuit-mismatch, and verifier-success-alias failure
   scenarios.

Done when:

- the current pure official fixture proves and verifies locally and
  promotes only under verified runner-contract metadata;
- bad public input never reaches proof setup;
- bad witness input never reaches proof generation;
- verifier failures are distinct from CABOL `REJECT-TRANSACTION`.

#### MZK-K: Promote Read-Only Ledger Inputs

Status: partially implemented. Scalar, byte-vector, and qualified
group-leaf read-only ledger return circuits now promote through the same
verified official text/map, delegated `.bzkir`/key, replay, verifier,
and verified-runner success gate used by the pure-hash fixture. The
IrSource writer treats `Uint<N>` wires as single public fields with
N-bit constraints, treats `Bytes<32>` ledger reads as exact byte-vector
inputs scalarized into field byte widths `[1, 31]` / bit widths
`[8, 248]`, and maps `ledgerReadWireIds` to `ledger-snapshot` proof
inputs. Qualified group-leaf reads use the elementary leaf boundary and
preserve `groupPath` in the ABI/proof metadata. When duplicate leaf
names under different ledger groups force compact-name qualification,
the input adapter and official replay contract now require the
group-qualified compact `ledgerSnapshots` name and reject bare
`account_nonce` / source-only `ACCOUNT-NONCE` rows before proof-runner
invocation. Whole-group `GOBACK RETURNING` now fails with
`MIDNIGHT-GROUP-001` because whole-group return ABI encoding is not
specified. Replay validation
rejects missing, extra, duplicate, wrong-domain, negative, and overflow
scalar ledger snapshots in `input-adapter` before proof-runner
invocation. Byte-vector ledger snapshots now also reject short, long,
and wrong-domain payloads before proof-runner invocation. Map-shaped
ledger snapshot replay validation is also shipped at the ABI boundary:
`boundaryKind: "map"` rows expose `mapBoundary.key` /
`mapBoundary.value`, replay payloads must provide `value.mapEntries`,
each entry must contain a valid `key` and `value` payload in the declared
domains, and duplicate normalized keys fail locally before proof-runner
invocation. Ledger map lookup expressions now additionally produce a
`mapLookupEvidence` contract in the direct boundary, proof plan,
input-adapter contract, and proof-runner input contract. The row records
the selected map, selected key expression, key/value domains, redacted
payload policy, required map-root/snapshot commitment, membership
evidence, non-membership policy, duplicate-key rejection, and
selected-value domain checks. It now also exposes explicit
`membershipProof` and `selectedValueMembershipBinding` contracts so the
missing proof obligations are machine-readable rather than implied by
free-form blockers. Backend replay validation now consumes the
row for the simple public selected-key case, rejects a replay where the
selected entry argument is absent from the named `mapEntries`, and adds a
redacted `mapLookupEvidence` row to the replay-validation payload. Valid
map snapshots also produce redacted adapter-side snapshot commitment
metadata: `mapSnapshotCommitmentDigest`,
`mapSnapshotCommitmentDigestAlgorithm`, and `mapSnapshotEntryCount`.
The digest is computed from canonical sorted normalized key/value
fingerprints, not from raw user JSON, and is not the final Midnight map
root. Matched selected entries now also produce
`selectedEntryCommitmentMaterialDigest`,
`selectedEntryCommitmentMaterialDigestAlgorithm`, and
`selectedEntryCommitmentStatus` over the normalized selected
`key_fingerprint => value_fingerprint` pair, preserving payload
redaction while giving the selected-entry proof input a concrete
adapter-side material source. Valid replay now materializes that source
as a redacted `derivedProofInputs` row with
`map-lookup-selected-entry-commitment-proof-input`; missing membership
or an invalid selected value does not materialize the selected-entry row.
Valid replay now also materializes the matched selected value as a
redacted adapter-derived `derivedProofInputs` row with binding kind
`map-lookup-selected-value-proof-input`, the selected value compact type,
field widths, and redacted semantic digest metadata. Valid map snapshots now also materialize the snapshot-root commitment as
a redacted `derivedProofInputs` row with binding kind
`map-lookup-snapshot-commitment-proof-input`; malformed map snapshots and
duplicate keys do not. Valid matched map lookups now additionally
materialize a redacted proof-witness `derivedProofInputs` row with
derivation kind `map-lookup-membership-proof`, binding kind
`map-lookup-membership-proof`, root binding kind
`map-lookup-snapshot-commitment-proof-input`, and selected-entry binding
kind `map-lookup-selected-entry-commitment-proof-input`. The proof-runner input contract lists all four
expected adapter-derived rows without increasing
`requiredReplayInputCount`. Actual official map lookup promotion is
still open, but the
IrSource candidate validator now records a `mapLookupEvidenceLowering`
row for each `wire.expr.map-lookup`, explicitly treats the map boundary
as non-scalar, records the map/key/output wires and scalar key/value
field widths, labels the replay-adapter snapshot commitment as the
current source, binds the derived `Bytes<32>` / `[1, 31]` snapshot
commitment as a public proof input, reports that snapshot commitment as
the bound snapshot-root proof input, binds a `Bytes<32>` selected-entry commitment
proof input, emits an official v2 `assert` over folded selected
key/value hash-equality checks, binds the selected value output to an
explicit selected-value proof
input, binds the membership proof witness as a private proof input, and
blocks with map-specific proof obligations instead of the old generic
`official-irsource-opcode-unsupported:wire.expr.map-lookup` failure.
The evidence rows explicitly report `membershipProofInputBound: true`,
`membershipProofWitnessInputMaterialized: true`,
`membershipProofBound: false`, binding kind
`map-lookup-membership-proof`, root binding kind
`map-lookup-snapshot-commitment-proof-input`, selected-entry binding
kind `map-lookup-selected-entry-commitment-proof-input`, input type
`Bytes<32>` / `[1, 31]`, and status
`adapter-membership-proof-witness-input-materialized`. They also record
`membershipProofSemanticBindingStatus:
blocked-official-map-membership-proof-constraints-not-lowered` plus
`selectedValueMembershipBindingKind:
map-lookup-selected-value-membership-binding` and its dependency on the
map root/snapshot commitment, selected-entry commitment, and membership
proof.
Those rows are not yet lowered into selected-value membership or
proof-runner artifact semantics.
Duplicate-key rejection is an explicit
adapter-bound fail-closed policy before proof-runner invocation.
The same rows are projected through
`officialDirectText.mapLookupEvidenceLoweringSummary` in
manifest/proof-index summaries, the opt-in CLI summary, and LSP previews
as public counts, circuit names, blocker codes, bound/unbound proof
flags, and a fixed fail-closed promotion policy. That projection is
review/navigation metadata only; it does not promote map lookup.

Next actions:

1. Keep supplying ledger values only through `ledgerSnapshots` validated from
   `contract.midnight-abi.json` / `inputAdapterContract`; do not infer
   rules from source names or Compact output.
2. Extend negative replay fixtures for group-leaf ledger reads only if
   future grouped shapes introduce behavior not covered by the scalar
   missing/extra/duplicate/range matrix. Whole-group returns already
   diagnose before replay.
3. Add map lookup ledger reads by lowering the existing
   `mapLookupEvidence` and `mapLookupEvidenceLowering` rows into
   IrSource/proof semantics. Do not promote a map lookup merely because
   the replay validator can parse `value.mapEntries`, because the ABI
   names the selected key, because the IrSource candidate can list the
   proof obligations, because the replay adapter can confirm simple
   public selected-key membership, or because it can compute a redacted
   adapter-side snapshot commitment digest, or because the boundary now
   names a blocked membership-proof contract; the official circuit must
   encode how membership/non-membership is proven and how the map root or
   ledger snapshot is bound into public proof inputs, while duplicate-key
   rejection stays adapter-bound and fail-closed before proof-runner
   invocation.
4. Add Compact-managed comparison fixtures for each promoted shape.

Done when:

- scalar, byte-vector, and qualified group-leaf read-only ledger fixtures
  compile through the official path;
- adapter failures are phase-qualified and replayable;
- map ledger-read fixtures compile through the official path;
- Compact comparison confirms public behavior for the supported subset.

Ninety-second implementation slice (2026-07-04):

- The map lookup IrSource lowering evidence now records the duplicate-key
  rule as an explicit adapter-bound policy:
  `replay-adapter-rejects-duplicate-normalized-map-keys-v1`.
  `mapLookupEvidenceLowering` rows expose
  `duplicateKeyPolicyBound: true`, `duplicateKeyPolicyPhase:
  input-adapter`, the stable duplicate-key replay failure code, and
  `adapterBoundEvidence: [ "duplicate-key-rejection" ]`.
- The IrSource semantic blocker list no longer reports
  `official-irsource-map-lookup-duplicate-key-policy-missing` for
  public/linkage or ledger map lookups. At this slice it still did not
  promote map lookup: membership-proof and selected-value-membership
  blockers remained, and the selected-entry hash/equality row was still
  independent of a committed map membership proof. Later slices
  materialized the membership proof witness; selected-value membership
  binding remains open.
- This slice chooses a precise duplicate-key policy for MZK-K.3 without
  pretending membership has been proved. Map outputs remain blocked on
  the rest of MZK-K map proof semantics.

Ninety-third implementation slice (2026-07-04):

- The selected-entry commitment path now uses the official ledger-8 /
  `midnight-zkir` v2 `assert` instruction shape (`op: assert`,
  `cond: <index>`). After `persistent_hash` derives the selected
  key/value commitment chunks and `test_eq` compares them with the
  redacted selected-entry commitment proof input, the emitter folds the
  chunk equality bits and emits `assert` on the folded condition.
- `mapLookupEvidenceLowering` now reports
  `selectedEntryCommitmentHashBindingStatus:
  selected-key-value-hash-asserted-against-selected-entry-commitment`,
  `selectedEntryCommitmentAssertionBound: true`,
  `selectedEntryCommitmentAssertionOpcode: assert`, and a stable
  selected-entry assertion failure code. This closes the staged
  "assertion not lowered" gap without increasing public input count.
- This still does not promote map lookup. The selected-entry assertion
  only ties the selected key/value proof inputs to the selected-entry
  commitment proof input; it does not prove that selected entry is a
  member of the committed map snapshot/root. Membership/non-membership
  proof semantics and selected-value membership binding remain open.

Ninety-fourth implementation slice (2026-07-04):

- Map lookup boundary metadata now names the remaining proof gap as
  structured contracts instead of only as blocker strings. The
  `membershipProof` contract records binding kind
  `map-lookup-membership-proof`, root binding kind
  `map-lookup-snapshot-commitment-proof-input`, selected-entry binding
  kind `map-lookup-selected-entry-commitment-proof-input`, proof-witness
  visibility, redaction, and status
  `adapter-derived-membership-proof-witness-awaiting-replay`.
- The same boundary row now records
  `selectedValueMembershipBinding` with binding kind
  `map-lookup-selected-value-membership-binding`, selected-value and
  selected-entry proof-input dependencies, membership-proof dependency,
  status `blocked-map-membership-proof-not-lowered`, and the at-the-time
  failure code
  `official-irsource-map-lookup-selected-value-membership-binding-missing`.
- Backend replay validation mirrors those contracts in the redacted
  `mapLookupEvidence` replay row. Valid selected-key membership still
  materializes the snapshot-root, selected-entry commitment, and
  membership proof witness derived proof inputs; it records
  `membershipProofRequired: true`,
  `membershipProofMaterialized: true`,
  `selectedValueMembershipBindingRequired: true`, and
  `selectedValueMembershipBindingMaterialized: false`.
  A later MZK-K boundary-hardening slice materializes that
  selected-value membership binding as a fifth redacted proof-witness row
  while keeping semantic binding blocked.
- `mapLookupEvidenceLowering` rows now carry the same explicit
  membership-proof and selected-value-membership fields for public/linkage
  and ledger map lookup fixtures. The candidate blocker list deliberately
  still included the missing-binding blocker until the later witness-input
  materialization slice replaced it with the constraints-not-lowered
  blocker.
- This is a contract-hardening slice, not promotion. A read-only map
  lookup remains blocked until an official map root/path or equivalent
  membership/non-membership schema is pinned and lowered into actual
  IrSource/proof semantics.

Ninety-fifth implementation slice (2026-07-04):

- The official-text candidate opcode subset now includes
  `wire.host-call` for the already staged witness callback return shape.
  A witness-only runtime circuit can therefore report
  `officialTextCandidateReady: true`,
  `supportedOfficialTextOpcodes: true`, and
  `unsupportedOfficialTextOpcodes: []` while still keeping
  `officialZkir: false` and `rawZkirEmitted: false`.
- `witnessPrivateInputLowering` rows now distinguish host-call text
  syntax support from private-proof semantics. They record
  `officialTextHostCallOpcodeSupported: true`,
  `hostCallLoweringSemantics:
  host-call-return-bound-as-private-proof-input-no-irsource-host-call-op-emitted`,
  and `publicInputDeclared: false`. Runtime-only witness circuits now
  report
  `private-input-bound-runtime-only-witness-no-proof-promotion` with
  `runtime-only-witness-circuit-not-proof-boundary`. Provable circuits
  where a bound witness callback return does not reach a supported
  ledger-output or return-output boundary report
  `private-input-bound-not-connected-to-supported-proof-boundary` with
  `witness-private-input-not-connected-to-supported-proof-boundary`.
  Provable circuits where the bound witness value reaches a supported
  boundary report `private-input-bound-proof-semantics-promoted` with
  an empty `officialPromotionBlockedBy` list.
- The host-call operation itself is not emitted as an upstream
  `IrSource` instruction; its return value is bound as a private proof
  input in the memory layout. A focused verified official-direct fixture
  now proves the first closed MZK-M shape:
  `GET-LOCAL-WITNESS` -> `FUNCTION PERSISTENT-HASH` -> disclosed
  `AUTHOR-PUBLIC-KEY`, with redacted `witnessReturns` replay validation,
  private IrSource chunks, `Bytes<32>` ledger-write proof-output
  validation, and `officialZkir: true` only under verified runner gates.
  CABOL still does not claim full bulletin-board witness promotion until
  privacy-flow authorization and `post_message` / `clear_message`
  comparison evidence are implemented.

#### MZK-L: Promote Disclosed Ledger Writes And Map Outputs

Status: partially implemented. Simple scalar and exact fixed-byte
`MOVE ... WITH DISCLOSURE` assignments now lower to v2 IrSource
`output` rows for the assigned ledger-write wire, and the IrSource map
labels those rows as `ledger-write` outputs with target metadata while
return outputs are labeled `return-value`. These shapes do not need full
map lookup promotion. The proof-output contract/validation part is now
partially shipped for simple scalar and exact fixed-byte `MOVE ... WITH
DISCLOSURE` replay:
circuits with ledger-write proof outputs require structured
`ledgerWrites` proof-output rows. Pure/read-only proof outputs no longer
accept arbitrary opaque blobs: they must be JSON objects with a `circuit`
field matching the replay circuit, and return-producing circuits require
a structured `returnValue` object whose payload validates against the ABI
return boundary. Verified official-direct promotion now covers canonical
scalar `PIC 9` and exact `OCTET-VECTOR LENGTH 32` `MOVE ... WITH
DISCLOSURE` fixtures under the full text/map, `.bzkir`/key, replay,
verifier, and verified-runner gate. The milestone still needs
independent Compact-managed semantic comparison before completion.
Simple group `MOVE CORRESPONDING ... WITH DISCLOSURE` now preserves
source-order leaf writes through direct-handoff artifacts, and the
straight-line distinct-leaf shape has verified official-direct promotion
evidence with two ordered structured ledger-write proof outputs and zero
return outputs. Repeated disclosed writes are preserved as ordered
`ledgerWriteEvents` metadata with source traversal ordinals. Repeated
scalar writes to the same ledger field now reject before proof-runner
invocation under `reject-repeated-targets-v1`. Repeated-write comparison
evidence beyond that fail-closed policy, broader branch/path runtime write
promotion semantics, and promoted map-output semantics remain open.
Path-sensitive non-map ledger writes now retain branch-arm path metadata,
including arm statement counts; exhaustive public `IF` writes whose arms
contain only disclosed assignments to the same non-empty `Uint`/`Boolean`
scalar or exact fixed-byte target set now promote selected ledger-write
outputs, while unsupported path-sensitive non-map writes fail closed under
`block-path-sensitive-ledger-writes-v1` before proof-runner invocation. Disclosed
`MAP-OF` insert events now expose stable `writeEventId` values,
`proofOutputKind: "map-ledger-write"`, compact `mapWrite` metadata, and
aggregate `mapLedgerWriteOutputCount` fields through the direct
boundary/local-output/proof-runner-output contract. Proof-output
validation now validates `mapLedgerWrites` rows by `writeEventId` plus
key/value payload shape, and map writes are counted separately from
scalar `ledgerWrites`. Plain assignment, disclosed `ADD`, and disclosed
`SUBTRACT` map writes now carry explicit operation/source-operation,
read-modify, and operator metadata through the direct handoff artifacts
and redacted proof-output validation rows. Read-modify rows additionally
record `mapReadModifyEvidenceStatus`,
`mapReadModifyOldValueStatus`, the required
`mapLookupEvidence` / selected-value proof-input / membership-proof /
selected-value membership-binding evidence list, and the map-output and
IrSource blockers. Observed duplicate normalized
map output keys now fail closed in proof-output validation under
`reject-duplicate-normalized-map-output-keys-v1`, while duplicate keys
across different maps and distinct keys in the same map remain valid.
This is still not full map-output promotion: actual promoted map
insert/update outputs and read-modify-write output semantics remain
blocked on the MZK-K map-root, membership, and selected-value binding
semantics.

Next actions:

1. Add independent Compact-managed semantic comparison for canonical
   scalar and exact byte-vector `MOVE ... WITH DISCLOSURE` ledger writes.
   The verified official-direct promotion gate is now covered for those
   two canonical fixtures, and the `DISCLOSE` alias already normalizes
   through the same scalar/exact-byte direct-handoff path.
2. Promote map insert/update proof-output semantics beyond the current
   structured, operation-tagged, and validated `mapLedgerWrites` event
   contract, with explicit key and value domains.
3. Broaden branch/path runtime write promotion semantics, using the
   ordered `ledgerWriteEvents` and `ledgerWritePath` metadata as the
   review/comparison surface. The scalar same-field rule is
   `reject-repeated-targets-v1`; the map-key proof-output rule is
   `reject-duplicate-normalized-map-output-keys-v1`; the current
   branch-path rule is selected same-target-set scalar or fixed-byte `IF`
   plus
   `block-path-sensitive-ledger-writes-v1` for unsupported path writes.
4. Add write comparison evidence beyond the scalar same-field,
   selected-branch, map-key, and branch-path fail-closed policies.
5. Keep return outputs distinct from ledger-write outputs in manifests,
   source maps, proof outputs, and property replay.

Done when:

- simple ledger write, group disclosure, map insert, and integer
  read-modify-write fixtures compare against Compact-managed behavior;
- proof outputs identify public ledger updates precisely enough for
  downstream transaction assembly.

Seventy-sixth implementation slice (2026-07-03):

- The v2 IrSource emitter now treats assignments to
  `circuit.ledger_write_wire_ids` as public proof outputs. After the
  assignment copy is materialized, each scalarized output field emits an
  official `output` instruction that points at the assigned ledger-write
  memory slot.
- The IrSource candidate map now carries output metadata on source-map
  rows. Ledger writes are labeled `outputKind: ledger-write` with
  `outputWireId`, `outputValueName`, `outputSourceName`, and
  `outputType`; ordinary return outputs are labeled
  `outputKind: return-value`.
- Focused direct-handoff tests now cover both `PIC 9` disclosed writes
  and exact `OCTET-VECTOR LENGTH 32` disclosed writes. The byte-vector
  fixture asserts the existing `[1, 31]` scalarization and `[8, 248]`
  bit widths in the source map. This is not full MZK-L.1 yet: proof
  output replay validation, generated proof-runner success, and
  comparison evidence remain open at this slice.

Seventy-seventh implementation slice (2026-07-03):

- The official proof-runner contract now includes
  `proofRunnerOutputContract`, derived from
  `proofPlan.circuits[].localProofOutputs`, plus
  `requiredProofOutputCount`, `requiredLedgerWriteOutputCount`, and
  `requiredReturnOutputCount`. The standalone proof-runner replay
  artifact records the same contract under deterministic replay inputs.
- Proof-runner output validation is now scoped by circuit output shape.
  Circuits with ledger-write proof outputs must produce structured proof
  output JSON with matching `ledgerWrites` rows; rows are validated by
  compact name and the existing boundary domain checks, then redacted in
  `proofRunnerOutputValidation`. Later MZK-J hardening supersedes the
  pure/read-only opaque-output allowance by requiring every proof output
  to be JSON with a matching `circuit`; later return-value hardening
  also requires structured `returnValue` payload validation for
  return-producing circuits.
- Focused fake-runner replay now covers scalar `PIC 9` and exact
  `OCTET-VECTOR LENGTH 32` disclosed writes with valid structured
  `ledgerWrites` proof outputs, plus a missing-ledger-write negative
  that fails in `proof-output` with
  `official-proof-runner-output-missing-ledger-write:proof-output:ledgerWrites:current_value`.
  At this slice, MZK-L.1 still lacked Compact-managed write comparison,
  verified-promotion evidence, grouped output ordering, and map output
  semantics.

Seventy-eighth implementation slice (2026-07-03):

- Focused direct-handoff tests now cover the `DISCLOSE source TO target`
  alias for both scalar `PIC 9` ledger writes and exact
  `OCTET-VECTOR LENGTH 32` ledger writes. The fixtures assert Compact
  `disclose(...)` rendering, direct-plan eligibility, direct boundary
  ledger-write outputs, official IrSource candidate output rows,
  source-map `ledger-write` metadata, byte-vector `[1, 31]`
  scalarization, and direct comparison ledger-write counts.
- The current MZK-L TODO no longer treats the alias syntax as open.
  Remaining work after this slice was Compact-managed disclosed-write
  comparison, verified-promotion evidence for the write subset, grouped
  output ordering, and map-output semantics.

Seventy-ninth implementation slice (2026-07-03):

- Focused configured fake-Compact comparison tests now cover scalar `PIC 9`
  and exact `OCTET-VECTOR LENGTH 32` disclosed ledger writes. The fake
  `compact compile` tool runs through `compile_to_directory`, emits
  required `compiler/`, `contract/`, `zkir/`, and `keys/` artifacts, and
  copies the generated direct raw artifact into the managed
  `zkir/<circuit>.zkir` reference path so the existing comparison layer
  performs a real digest comparison against a managed proof-ZKIR slot.
- The comparison artifact reaches `ready-for-byte-comparison` and
  `byte-match`, records `comparisonKind: proof-zkir-byte-reference`,
  shows available managed proof references, and preserves the
  ledger-write boundary / local proof-output counts for both fixtures.
  This closes the first comparison-plumbing evidence gap for simple
  scalar and exact byte-vector disclosed writes, but it is not an
  independent real-Compact semantic oracle. At this point, before the
  ordered group fixture below, remaining MZK-L work still included
  independent semantic comparison or verified official-direct promotion
  evidence, grouped output ordering, and map output semantics.

Eightieth implementation slice (2026-07-03):

- The direct handoff now preserves first-seen write order for ledger-write
  wires instead of sorting write value names in the wire-program layer.
  A focused `GROUP-DISCLOSURE-ORDER-DIRECT` fixture declares source
  leaves as `BETA`, then `ALPHA`, declares ledger leaves as `ALPHA`, then
  `BETA`, and lowers `MOVE CORRESPONDING WS-SRC TO LEDGER-DST WITH
  DISCLOSURE`.
- The group regression asserts the same `ledger_dst_beta`,
  `ledger_dst_alpha` order through `contract.direct-zkir-boundary.json`
  ledger-write boundaries, `localProofOutputs.ledgerWrites`,
  `contract.direct-zkir-wire-program.json` ledger-write wires,
  `contract.direct-zkir-encoder-input.json`, raw-artifact metadata, and
  `run.ir-source-v2.zkir.map.json` `ledger-write` output rows. This
  closes simple group leaf ordering at the direct-handoff artifact layer
  only.
- A companion `REPEATED-LEDGER-WRITE-EVENTS` fixture records two
  disclosures to `current_value`. The legacy `ledgerWrites` field remains
  deduplicated, while `ledgerWriteEvents` preserves both writes with
  one-based source traversal ordinals and source metadata through
  boundary metadata, local proof outputs, proof plan, contract interface,
  proof-runner output contract, and raw-artifact local proof outputs.
  This records the order needed for policy and comparison work; the next
  slice below chooses the scalar same-ledger-field duplicate rule while
  leaving branch/path runtime semantics open.
  MZK-L still needs independent semantic comparison or verified
  promotion, branch/path runtime write semantics, map-key duplicate
  semantics, and map-output semantics.

Eighty-first implementation slice (2026-07-03):

- The official proof-runner output contract now records
  `duplicateLedgerWritePolicy: "reject-repeated-targets-v1"`,
  per-circuit `duplicateLedgerWriteTargets`, aggregate
  `duplicateExpectedLedgerWriteTargets`, and stable duplicate failure
  codes derived from ordered `ledgerWriteEvents`.
- Repeated scalar writes to the same ledger field now fail closed before
  proof-runner invocation with `proofRunnerOutputContractStatus:
  "invalid-duplicate-ledger-write-targets"` and
  `status: "proof-runner-output-contract-invalid"`. The stable failure
  code is
  `official-proof-runner-output-duplicate-expected-ledger-write:proof-output:ledgerWriteEvents:<target>`.
- A focused official-direct replay fixture covers two disclosures to
  `CURRENT-VALUE` and asserts that proof generation is not invoked, the
  output contract carries the duplicate policy/target/count, and the
  manifest, proof index, and standalone replay artifact all expose the
  duplicate failure. This chooses the scalar same-ledger-field v1 rule;
  branch/path runtime semantics, map-key duplicate semantics, and map
  outputs remain open.

Eighty-second implementation slice (2026-07-03):

- CABOL now centralizes the selected Midnight external contract line in
  `Official_external_contract`: stable `ledger-v8`,
  `@midnight-ntwrk/ledger-v8` 8.0.3, `midnight-zkir` 2.1.0,
  `midnight-zkir-ir-json-v2`,
  `midnight-zkir-proof-artifact-compile-v1`, and
  `midnight-zkir-proof-runner-replay-v1` are selected; ledger-v9 / ZKIR
  2.2.0 remains recorded as observed-not-selected pre-release evidence.
- The machine-readable
  `cabol-midnight-official-external-contract-decision` object is now
  emitted through official text, backend policy/readiness,
  proof-artifact lifecycle, proof-runner contract, manifest, proof index,
  and the standalone `contract.midnight-proof-runner-replay.json`
  artifact.
- Verified serializer command/library pins must match the selected
  serializer contract/version, verified proof-tool pins must match the
  selected proof-artifact contract/version, and verified proof-runner
  pins must match the selected proof-runner contract/version. Arbitrary
  official-looking names now fail closed as invalid pins before probing
  or invocation.
- The verified proof-tool/proof-runner lifecycle fixtures and generated
  replay property fixtures now use the selected stable contract names in
  pin evidence while keeping local fake executables as test harnesses.
  The replay artifact advertises selected decision fields in
  `propertyReplay.stableFields`, and the generated property asserts them
  path-aware.
- This still does not close MZK-F/I/J. The selected stable contract
  decision is now machine-readable and enforced by pin identity checks,
  but audited public proof-tool/proof-runner execution evidence and any
  future retarget to ledger-v9 / ZKIR 2.2.0 remain separate slices.

Eighty-third implementation slice (2026-07-03):

- Proof-runner output validation now parses proof output JSON for every
  replayed circuit, including pure/read-only circuits with no ledger
  writes. Such circuits no longer accept an arbitrary non-empty opaque
  proof-output blob: the JSON object must carry a `circuit` field
  matching the replay circuit. Return-value payload validation remains
  deferred until that schema is designed.
- Focused fake-runner negatives now cover invalid proof-output JSON,
  parsed non-object proof-output JSON, missing proof-output `circuit`, and
  proof-output circuit mismatch while verifier output still reports success.
  These fail with phase `proof-output` and stable codes
  `official-proof-runner-proof-output-invalid-json:proof-output:proofOutput`,
  `official-proof-runner-proof-output-not-object:proof-output:proofOutput`,
  `official-proof-runner-output-circuit-missing:proof-output:circuit`,
  or `official-proof-runner-output-circuit-mismatch:proof-output:circuit`.
- Generated replay-schema coverage now includes a deterministic
  `proof-output-circuit-mismatch` scenario and asserts the same
  machine-status phase/code fields. This hardens the replay envelope
  without pinning a final return-output value schema or proving real
  runner compatibility.

Eighty-fourth implementation slice (2026-07-03):

- Proof-runner machine-phase derivation now classifies malformed
  verifier outputs as phase `verification` instead of folding every
  aggregate `proof-runner-output-validation-failed` status into
  `proof-output`. Missing or empty verification output, invalid
  verification JSON, missing verifier circuit, verifier circuit
  mismatch, and missing verifier success flag keep their existing stable
  failure codes and aggregate status, but the standalone replay artifact
  now reports the verifier-output phase precisely.
- Focused fake-runner negatives now assert phase `verification` for the
  verifier-output schema failures while proof-output JSON/envelope
  failures continue to assert phase `proof-output`. A schema-valid
  `verified: false` verifier result remains phase `verifier-reject`.
- Generated replay-schema coverage now includes a deterministic
  `verification-circuit-mismatch` scenario. It asserts status
  `proof-runner-output-validation-failed`, phase `verification`, code
  `official-proof-runner-verification-circuit-mismatch`, normalized
  `verifierResult.status: schema-invalid`, and
  `verifierResult.circuitMatches: false`.

Eighty-fifth implementation slice (2026-07-03):

- Replay row identity matching is now section-aware. `entryArguments`,
  `ledgerSnapshots`, and proof-output `ledgerWrites` rows must identify
  themselves with `compactName` or `sourceName`; callback identity fields
  are accepted only for `witnessReturns`. This prevents
  `callbackCompactName` / `callbackSourceName` from accidentally
  satisfying public input, ledger snapshot, or ledger-write rows.
- Malformed identity rows no longer disappear from
  `filter_map`-based matching. Unnamed rows, non-string or empty name
  fields, callback identity fields in non-witness sections, and
  conflicting aliases now fail with stable
  `official-proof-runner-replay-row-missing-name`,
  `official-proof-runner-replay-row-invalid-name-field`,
  `official-proof-runner-output-row-missing-name`, or
  `official-proof-runner-output-row-invalid-name-field` codes.
- Focused replay-input negatives cover unnamed, callback-named, and
  conflicting public entry rows. Focused proof-output negatives cover
  unnamed and callback-named structured `ledgerWrites` rows while the
  verifier output still reports success. Existing witness replay
  coverage confirms legitimate witness callback identity remains valid.

Eighty-sixth implementation slice (2026-07-03):

- Replay/proof-output scalar payload fields are now strictly typed.
  `bytesHex` and `integer` must be JSON strings; CABOL no longer coerces
  JSON numbers or integer literals into string payloads before replay
  validation, map fingerprinting, or proof-output validation.
- Focused replay-input negatives now cover numeric `bytesHex` in a public
  entry argument, numeric `integer` in a ledger snapshot, and numeric
  `bytesHex` in a witness return. These fail in `input-adapter` or
  `proof-setup` with stable `official-proof-runner-replay-*-not-string`
  codes.
- Focused proof-output coverage now rejects a structured `ledgerWrites`
  row whose `integer` payload is a JSON number while verifier output
  still reports success. The failure is phase `proof-output` with
  `official-proof-runner-output-integer-not-string`.

Eighty-seventh implementation slice (2026-07-03):

- Replay `valueRef` is now witness-only and mutually exclusive with
  inline payloads. `entryArguments`, `ledgerSnapshots`, and proof-output
  `ledgerWrites` / `returnValue` reject any `valueRef` field, even when
  it is empty, malformed, or paired with an inline `value`.
  `witnessReturns` accepts only a non-empty string `valueRef`-only row,
  and rejects rows that include both `valueRef` and an inline witness
  value. The remaining return-output work is semantic equality and
  public official-runner format evidence, not basic payload shape.
- Focused replay-input negatives cover public `valueRef` without an
  inline value, public `valueRef` plus a valid inline value, malformed or
  empty public `valueRef` plus an inline value, and ledger snapshots with
  `valueRef`-only or ambiguous `valueRef` rows. Focused witness replay
  coverage keeps non-empty string `valueRef`-only valid, rejects
  malformed or empty witness references, and rejects `valueRef` plus
  inline secret bytes without echoing the secret.
- Focused proof-output coverage now rejects structured `ledgerWrites`
  rows carrying `valueRef` without an inline payload, `valueRef` plus an
  inline integer, or malformed `valueRef` plus an inline integer while
  verifier output still reports success. The mapped proof-output failure
  codes include `official-proof-runner-output-value-ref-not-allowed` and
  `official-proof-runner-output-ambiguous-value-ref`.

Eighty-eighth implementation slice (2026-07-03):

- Verifier-output success aliases now fail closed. `verified` and
  `success` remain accepted as schema aliases, but every present alias
  must be a JSON Boolean and both aliases must agree when both are present.
  A malformed `verified` field can no longer be ignored just because a
  sibling `success: true` exists.
- Focused proof-runner replay negatives now cover non-Boolean `verified`,
  non-Boolean `verified` plus Boolean `success`, and contradictory
  `verified` / `success` booleans. These failures stay in replay phase
  `verification`, carry stable
  `official-proof-runner-verification-success-flag-not-boolean` or
  `official-proof-runner-verification-success-flag-conflict` codes, and
  keep official success blocked.
- Generated replay-schema coverage now includes deterministic
  `verification-success-conflict` and `verification-success-not-boolean`
  scenarios, raising the default generated scenario count to thirteen.
- This is MZK-J verifier-schema hardening only. It does not change the
  accepted single-alias `success: true` path, prove compatibility with a
  real public Midnight runner, or broaden the official success subset.

Eighty-ninth implementation slice (2026-07-03):

- Replay input validation now requires the parsed replay file to be a JSON
  object before section, digest, or ABI-row validation runs. Invalid JSON
  records `topLevelShapeStatus: replay-top-level-unparseable`; parsed JSON
  arrays or scalars fail with
  `official-proof-runner-replay-top-level-not-object` and
  `topLevelShapeStatus: replay-top-level-not-object`. Both paths keep raw
  replay payloads redacted and block before proof-runner invocation.
- Valid replay objects now record `topLevelShapeStatus:
  replay-top-level-valid` in replay input validation, and the standalone
  `contract.midnight-proof-runner-replay.json` artifact exposes
  `replayInputTopLevelShapeStatus` as a required top-level field and a
  property-stable replay field.
- Generated replay-schema coverage now includes deterministic invalid-JSON,
  top-level-array, and missing-`entryArguments` replay inputs, raising the
  default replay-schema scenario count to sixteen. The remaining MZK-J input
  shape work is broader generated vector/map scenarios and final real-runner
  digest binding, not basic malformed replay-file coverage.

Ninetieth implementation slice (2026-07-04):

- The verified official-direct promotion gate now covers canonical simple
  disclosed ledger writes in addition to the existing pure and read-only
  ledger return subset. Focused lifecycle coverage compiles
  `MOVE PASSING-VALUE TO CURRENT-VALUE WITH DISCLOSURE` and
  `MOVE PASSING-KEY TO LEDGER-KEY WITH DISCLOSURE` through official text
  promotion, delegated `.bzkir` / prover / verifier generation, replay
  input validation, structured `ledgerWrites` proof-output validation,
  verifier acceptance, and a verified proof-runner contract.
- The scalar and exact `Bytes<32>` fixtures now assert final
  `officialZkir: true`, `rawZkirEmitted: true`, proof-index promotion,
  replay-artifact `officialSuccessAllowed: true`, one required
  ledger-write output, and zero return outputs. Existing unverified-runner
  and missing-ledger-write paths remain fail-closed.
- Backend success wording now says "supported official-direct subset"
  instead of "supported pure subset". This reflects the current promoted
  surface without claiming repeated-write behavior, branch/path writes,
  map outputs, witness/private inputs, broader group/runtime disclosure
  shapes, or independent real-Compact semantic comparison.

Ninety-first implementation slice (2026-07-04):

- A focused verified official-direct lifecycle fixture now covers the
  straight-line distinct-leaf group disclosure shape
  `MOVE CORRESPONDING WS-SRC TO LEDGER-DST WITH DISCLOSURE`. The source
  fixture deliberately declares source leaves in `BETA`, `ALPHA`,
  `GAMMA` order and ledger leaves in `ALPHA`, `BETA`, `OMEGA` order, so
  the promoted proof-output order is source-match order rather than
  ledger declaration order or compact-name sort order.
- The fake verified proof-runner emits two structured `ledgerWrites`
  rows, `ledger_dst_beta` and `ledger_dst_alpha`, and no return output.
  The test asserts final `officialZkir: true`, `rawZkirEmitted: true`,
  `officialSuccessPromotionStatus: promoted-official-direct-zkir`,
  trusted verified-runner success, `requiredProofOutputCount: 2`,
  `requiredLedgerWriteOutputCount: 2`, `requiredReturnOutputCount: 0`,
  and `proofRunnerOutputContractStatus:
  valid-for-proof-runner-output-validation`.
- The manifest, proof index, and standalone replay artifact now have
  JSON-level order checks for both the proof-output contract rows and the
  redacted proof-output validation rows. This promotes only the
  straight-line distinct-leaf group shape; repeated same-field writes
  still fail closed under `reject-repeated-targets-v1`, and branch/path
  runtime semantics, map-key duplicate semantics, map outputs, and
  independent real-Compact semantic comparison remain open.

Ninety-sixth implementation slice (2026-07-04):

- Disclosed `MAP-OF` insert events now carry stable `writeEventId`
  values and structured metadata: `proofOutputKind: "map-ledger-write"`,
  `proofOutputSection: "ledgerWriteEvents"`,
  `requiresStructuredProofOutput: true`, and
  map-output semantic status. The original event contract shipped
  blocked under `blocked-map-output-semantics-not-lowered`; the later
  assignment-insert slice promotes non-read-modify rows under
  `promoted-map-output-insert-v1`.
- The boundary/proof-plan/local-output path exposes a compact `mapWrite`
  contract with operation, map name, key/value/boundary field references,
  map boundary, redaction state, and the same blocked semantics status.
  `localProofOutputs` now includes `mapLedgerWrites` plus a count, and
  the proof-runner output contract mirrors those rows with aggregate and
  per-circuit `mapLedgerWriteOutputCount` fields.
- Compatibility `ledgerWrites` still names the map target. Actual
  read-modify-write update semantics, broader map update outputs,
  branch/path runtime semantics, and Compact/official comparison evidence
  remain open.

Ninety-seventh implementation slice (2026-07-04):

- Proof-runner output contracts now separate scalar ledger writes from
  map ledger writes. Map-shaped compatibility `ledgerWrites` no longer
  contribute to the scalar `ledgerWriteOutputCount`; disclosed map writes
  contribute to `mapLedgerWriteOutputCount` and
  `requiredMapLedgerWriteOutputCount`, while the aggregate required proof
  output count still counts each map write exactly once.
- Proof-output validation now handles a structured `mapLedgerWrites`
  section. Rows are keyed by stable `writeEventId`; missing, extra,
  duplicate, malformed-id, missing-section, non-array, and key/value
  payload-shape failures produce `proof-output` phase codes. Key and
  value payloads are validated against the expected map-write boundaries,
  and validation rows stay redacted.
- The scalar duplicate-target rule now runs only over scalar ledger-write
  events, so multiple writes to the same map are not rejected by map name
  before the map-key policy is defined. This still does not promote map
  update semantics: map-key duplicate handling, branch/path runtime
  semantics, read-modify-write output semantics, and Compact/official
  comparison evidence remain open.

Ninety-eighth implementation slice (2026-07-04):

- `Midnight_ir.MapInsert` now preserves the source map-write operation.
  Plain `MOVE ... TO MAP(KEY) WITH DISCLOSURE` is tagged as an insert
  sourced from assignment, while disclosed `ADD` and `SUBTRACT` map
  updates are tagged as read-modify-write `add` / `subtract` operations
  with the corresponding operator.
- The direct handoff artifacts now carry this metadata through boundary,
  plan, draft, wire-program, encoder-input, raw-preview, raw-encoder, ABI,
  and proof-output validation rows. The physical operation remains
  `map-insert` / `wire.map-insert`; the new fields classify the source
  operation without claiming official promoted map-update semantics.
- Proof-output validation preserves the expected operation metadata in
  redacted `mapLedgerWrites` validation rows. Later artifact rows also
  preserve the read-modify old-value/evidence status, required
  lookup/membership evidence list, and promotion/IrSource blockers for
  disclosed `ADD`/`SUBTRACT` map updates without promoting them. Actual
  map-root update semantics, map-key duplicate policy, branch/path runtime semantics, and
  Compact/official comparison evidence remain open.

Ninety-ninth implementation slice (2026-07-04):

- Proof-runner output contracts now declare a v1 map-output duplicate-key
  policy: `reject-duplicate-normalized-map-output-keys-v1`, enforced in
  the `proof-output` phase before verifier success can be trusted.
- Proof-output `mapLedgerWrites` validation still matches rows by
  `writeEventId`, but now fingerprints validated key payloads by map and
  rejects duplicate normalized keys within the same map with
  `official-proof-runner-output-duplicate-map-key`. The validation summary
  exposes only duplicate map names and counts; raw key bytes/integers stay
  redacted. Shape-valid keys that cannot be fingerprinted fail closed with
  `official-proof-runner-output-map-key-unfingerprintable`.
- The shared semantic fingerprint path now recurses through validated
  `vectorElements` and `mapEntries`, so vector-valued proof-output map
  keys can be redacted, semantically digested, and duplicate-checked
  instead of being classified as unfingerprintable.
- The v1 policy deliberately allows the same key value in different maps
  and distinct keys in the same map. It does not promote map-root update
  semantics; branch/path runtime writes, read-modify-write output
  semantics, map-root membership/update proofs, and Compact/official
  comparison evidence remain open.

One hundredth implementation slice (2026-07-04):

- Ledger-write boundary rows now preserve conditional path evidence for
  scalar disclosed writes inside `IF` arms. Each path-sensitive row records
  `pathSensitiveWrite`, `ledgerWritePath`, branch arm, branch arm ordinal,
  branch arm statement count, path depth, condition boundary metadata, and
  the policy `block-path-sensitive-ledger-writes-v1`. Later direct-boundary
  metadata also classifies those rows as selected, ambiguous, or
  unsupported before proof-output validation.
- The official proof-runner output contract now reports
  `pathSensitiveLedgerWriteTargets` and fails closed before proof-runner
  invocation with
  `official-proof-runner-output-path-sensitive-expected-ledger-write` when
  scalar ledger writes are path-sensitive. The focused official lifecycle
  fixture covers distinct `THEN`/`ELSE` ledger targets, proves the runner is
  not invoked, and records redacted path policy metadata in the manifest,
  proof index, and replay artifact.
- At this historical slice, this was not branch write promotion. Exhaustive
  public `IF` shapes that write the same scalar ledger target once per arm,
  nested branch writes, `EVALUATE` path identity, and conditional map writes
  were still blocked until selected-output semantics were lowered into the
  official proof output in the following slice.

One hundred first implementation slice (2026-07-04):

- The first branch/path scalar ledger-write promotion is now implemented
  for exhaustive public `IF` statements whose `THEN` and `ELSE` arms each
  contain exactly one statement, and that statement discloses exactly one
  assignment to the same `Uint`/`Boolean` scalar ledger target.
- The IrSource emitter recognizes that two-arm assignment shape, requires
  disclosed scalar single-field writes to the same ledger-write wire, emits
  one `cond_select`, binds the target as
  `branch-selected-ledger-write-output`, emits one `ledger-write` output,
  and skips both arm assignment operations so they cannot also emit output.
- The proof-runner output contract now records
  `ledgerWritePathSelectionPolicy:
  select-exhaustive-same-target-set-if-else-ledger-write-v1` plus
  `selectedBranchLedgerWriteTargets`. That selected shape no longer trips
  duplicate-target or path-sensitive pre-runner failures; different-target
  branch writes, missing/extra arm shapes, extra source statements in either
  arm, nested branch writes, `EVALUATE` path identity, `Field`, group/map
  targets, and non-disclosed branch writes remain blocked until separately
  promoted.

One hundred second implementation slice (2026-07-04):

- The selected same-target branch shape now also covers exact fixed-byte
  ledger targets, with verified official-direct coverage for a
  `Bytes<32>` / `[1, 31]` ledger write selected from two public
  `OCTET-VECTOR LENGTH 32` entry arguments.
- The emitter reuses the same branch shape but removes the old
  single-field restriction: each scalarized byte field is selected with
  `cond_select`, the target is bound once as
  `branch-selected-ledger-write-output`, and the proof-output contract
  still requires one logical structured `ledgerWrites` row for the byte
  ledger target.
- `Field`, group, map, nested branch, `EVALUATE`, extra-arm-statement,
  different-target, and non-disclosed branch writes remain blocked or
  fail-closed until their semantics are promoted explicitly.

One hundred third implementation slice (2026-07-04):

- The selected branch-write rule is generalized from a singleton target to
  a same-target-set rule. An exhaustive public `IF` may now promote when
  every statement in each arm is a disclosed assignment to a selectable
  ledger target, both arms write the same non-empty target set, and each
  target appears exactly once per arm.
- The backend classifies selected branch writes by branch key rather than
  by independent target groups, so missing targets, repeated targets, and
  extra non-ledger arm statements cannot promote one target independently
  from an incomplete branch set. Selected physical branch events suppress
  path-sensitive failures only for their own branch-event identities, while
  duplicate detection counts each selected branch target as one logical
  ledger write; an invalid same-target branch under another branch key and
  two selected branches writing the same target both remain fail-closed.
- The direct IrSource emitter now pairs branch-arm assignments by target
  wire, validates every selected target for ledger-write disclosure and
  matching scalarized widths before emitting anything, then emits one
  field-wise `cond_select` ledger output per selected target. Reversed arm
  ordering and `MOVE CORRESPONDING ... WITH DISCLOSURE` after leaf
  expansion are covered.
- New fixtures cover a verified official-direct two-target scalar branch
  whose `ELSE` arm is reversed, an expanded `MOVE CORRESPONDING` positive,
  missing-target and repeated-target fail-closed cases, and the preserved
  extra-statement and `Field` blockers. Group-as-structured output, map
  output, nested branch/evaluate path identity, and non-disclosed writes
  remain outside this promotion rule.

#### MZK-M: Promote Witness And Private Inputs

Status: partially implemented. MZK-L supplied the first supported
ledger-output proof boundaries, and MZK-M now has private witness input
binding, proof-setup witness replay validation, unconnected-boundary
blocking, verified witness-hash disclosure promotion, and
bulletin-board `post_message` and `clear_message` IrSource candidate
readiness. The `clear_message` witness-derived authorization comparison
is now a supported guard-assertion proof boundary: the witness hash stays
private, the ledger author key stays a public snapshot input, and the
reject guard lowers to an IrSource `assert`. The remaining large blocker
is full two-circuit privacy-flow promotion through replay/proof-runner
validation and Compact/direct comparison evidence.

Next actions:

1. Lower `CALL "GET-LOCAL-WITNESS" RETURNING target` to private proof
   input wires using witness ABI rows.
2. Validate witness width, scalar range, byte-vector length, map shape,
   and callback result kind in `proof-setup`.
3. Keep deterministic computations over witness values private unless
   an explicit disclosure boundary exists.
4. Lower guard-style contract rejects only when they become an assertion
   over an already-supported condition; the bulletin-board vacant-board
   and author-authorization guards now do this.
5. Preserve authorization-assertion boundary metadata for `clear_message`
   so a private witness hash can be compared to a ledger author key
   without pretending the private value is a public input.
6. Reject witness-tainted public display, public return, ledger write, or
   control-flow cases that would leak private data without an allowed
   disclosure. The current privacy-flow guard covers `IF`, `EVALUATE`,
   `EVALUATE MATCHING`, and unrolled `SEARCH`; for `SEARCH`, the checked
   controlled body includes both matching branches and the continuation,
   so witness-tainted predicates cannot select an `AT END` ledger write or
   public display. Path-sensitive empty successful exits
   (`EXIT-CIRCUIT`, bare `GOBACK`, `ACCEPT`) are also checked against the
   later public continuation for source `IF`, `EVALUATE`,
   `EVALUATE MATCHING`, and unrolled `SEARCH`, including when those
   constructs are nested inside one another or inside performed
   paragraph bodies and `PERFORM ... THRU ...` paragraph ranges, while
   identical empty-success exits on all selected paths are not rejected
   conservatively.
7. Redact or digest private values in diagnostics, manifests, source
   maps, and property replay.
8. Promote replay/proof-runner validation and compare bulletin-board
   `post_message` and `clear_message` against the Compact-managed
   reference path.

Done when:

- bad witness data is local `proof-setup`, not contract rejection;
- privacy-flow diagnostics point at the leaking source construct;
- bulletin-board flows have direct-mode comparison evidence.

#### MZK-N: Finish Machine Failure Semantics

Status: partially specified, not complete. Direct-emitter unsupported
rows now carry `failurePhase: "emitter-unsupported"`, stable
`MIDNIGHT-DIRECT-*` diagnostic codes, public redaction status, and
source-location plus target/backend/contract/circuit/artifact context in
per-reason diagnostic rows through the plan and blocked encoder-input
handoff. Direct comparison rows now also carry `machineDiagnostics` for
managed-reference absence, byte mismatches, direct handoff readiness
blockers, sidecar/payload/source-reference integrity blockers, and
skipped ineligible circuits. Those rows use `phase: "comparison"`, stable
`MIDNIGHT-COMPARISON-*` codes, public-artifact redaction status, and a
`direct-zkir-comparison-circuit` location object. Proof-runner replay
input validation now also emits `machineDiagnostics` and
`machineDiagnosticCount` rows for local `input-adapter` and
`proof-setup` validation failures, deriving stable codes and section/name
locations from the existing replay failure contract while keeping replay
payloads redacted. The top-level `diagnostics.json` artifact now projects
non-info compiler/lowerer diagnostics into machine rows with
`phase: "compile"`, source locations, backend mode, artifact path, and
public-metadata redaction; backend-mode configuration errors and
toolchain-prefixed diagnostics are classified as `configuration` and
`external-tool` respectively in that artifact. The standalone
`contract.midnight-proof-runner-replay.json` artifact now exposes
row-shaped `machineDiagnostics` for replay failures, including
proof-generation invocation failures, observed contract rejection,
proof-output/verification schema failures, true verifier rejection,
replay coverage, and blocked tool/artifact states; those rows share the
proof-runner artifact location, stable code, phase, redaction, and
human-message fields. The manifest and proof index now also carry an
additive `officialDirectProofRunnerMachine` summary that projects the
same replay machine status/count/diagnostic rows without mutating the
redacted `officialDirectProofRunner` object or the stale-artifact-only
`officialDirectProofArtifacts` machine diagnostics.
Path-suffixed proof-tool/proof-runner failures normalize their code
fields while retaining the full raw failure in failure lists and
diagnostic locations.
Manifest and proof-index `officialDirectProofArtifacts` summaries now
machine-classify stale official proof/source-map artifacts with
`machineStatus`, `machineDiagnostics`, and `machineDiagnosticCount`.
Those rows use `phase: "artifact-lifecycle"`, stable
`stale-official-artifacts-present` / `stale-official-proof-artifact`
codes, public artifact locations, redaction status, and human messages,
so stale-artifact lifecycle reporting no longer requires parsing prose or
path-suffixed blockers.
Contract-interface rejection points are now machine-classified in the
standalone ABI, manifest, and proof index. Whole-contract and
per-circuit `contractInterface` rows expose `machineDiagnostics` /
`machineDiagnosticCount`, and each legacy `rejections[]` row carries a
one-row machine projection while preserving the authored rejection code.
These rows use `phase: "contract-reject"`, stable
`MIDNIGHT-CONTRACT-REJECT` machine code, `contractRejectCode`, source
span, target/backend/contract/circuit/artifact metadata, public
redaction, and human message. They also state
`diagnosticKind: "declared-contract-reject-point"`,
`observationStatus: "declared-not-observed"`, and
`observedFailure: false` so static interface metadata is not confused
with an observed replay failure.
Observed proof-runner contract rejection is now a separate replay
classification. When the verifier output reports
`failurePhase: "contract-reject"` with a non-empty `contractRejectCode`,
CABOL records `verifierResult.status: "contract-rejected"`, promotes the
runner status to `proof-runner-contract-rejected`, and emits replay
artifact machine rows with `phase: "contract-reject"`, stable
`MIDNIGHT-CONTRACT-REJECT` code,
`diagnosticKind: "observed-contract-reject"`, `observedFailure: true`,
and the authored contract reject code. Generated replay properties now
include this observed contract-reject scenario so verifier rejection,
schema-invalid verifier output, static declared reject points, and
observed contract branches remain distinguishable.
The LSP in-memory direct-comparison preview now preserves the same
top-level `machineDiagnostics` / `machineDiagnosticCount` fields as the
filesystem comparison artifact, and `cabol.compileToMidnight` projects
the current diagnostics and comparison rows through the compact
`midnightPreviewSummary` response field. That preview now also exposes
proof-runner replay machine-summary metadata: a preview-only
`officialDirectProofRunnerMachine` object with not-run machine status and
empty diagnostics, plus navigation metadata for the later
manifest/proof-index artifacts, including the
`officialDirectProofRunnerMachine` field name, the two artifact names,
and the machine status/diagnostics JSON paths. Filesystem writes and
toolchain invocation remain disabled. The CLI now has an explicit
`--midnight-summary-json` surface for `cabol compile`, `cabol batch`,
and `cabol watch`-driven batch recompiles. It prints a compact
`cabol-midnight-cli-summary` JSON object to stdout after Midnight
artifact generation, derived from the canonical manifest, with artifact
status rows, manifest/proof-index/ABI/replay navigation, and the
`officialDirectProofRunnerMachine` status/diagnostics/count paths. The
flag is fail-closed for Cardano targets, and the default CLI output
remains unchanged. Manifest and proof-index artifacts now also expose
`proofFileDiscovery`, which maps Compact-managed proof files,
official-direct proof files, stale-artifact metadata, and proof-runner
replay/machine-summary paths from one role-indexed object; the CLI
summary forwards it, and LSP previews expose a no-write planned-path
version. LSP previews now also expose an exact-name
`officialDirectProofArtifacts` preview projection with planned
per-circuit official artifact rows, no-write/no-scan/no-tool statuses,
and empty machine diagnostics. Manifest, proof-index, CLI summary, and
LSP preview surfaces now also expose `artifactStalenessSummary`, which
distinguishes Compact-managed potential stale artifacts, digest-bound
candidate direct stale artifacts, and official-direct lifecycle stale
artifacts. Remaining stale-artifact lifecycle variants, full
external-tool lifecycle, remaining official-workflow LSP projections,
human-readable CLI summaries if desired, and broader property expectation
coverage still need the same schema before MZK-N can close.

Next actions:

1. Freeze the failure vocabulary:
   `compile`, `input-adapter`, `proof-setup`, `contract-reject`,
   `proof-generation`, `verifier-reject`, `emitter-unsupported`,
   `external-tool`, and `artifact-lifecycle`.
2. Attach stable diagnostic codes, source spans, target, backend mode,
   circuit name, artifact path when relevant, and redaction status.
   Direct-emitter unsupported rows have phase/code/redaction, source
   locations, and target/backend/circuit/artifact metadata. Direct
   comparison rows have phase/code/redaction and artifact/circuit/digest
   locations for comparison blockers and mismatches. Replay input
   validation rows have phase/code/redaction plus replay artifact,
   circuit, section, and row-name locations for adapter/proof-setup
   failures. `diagnostics.json` rows have phase/code/redaction plus
   source locations and artifact path for compile/lowerer failures.
   Proof-runner replay artifact rows have phase/code/redaction plus
   artifact, contract, status, outcome, replay input, proof-output, and
   verification-output metadata. Contract-interface declared rejection
   points have phase/code/redaction, source span, circuit, ABI artifact
   path, and explicit declared-not-observed markers. Observed
   contract-reject replay rows have phase/code/redaction, replay
   artifact metadata, observed-failure markers, and the authored
   contract reject code. Manifest/proof-index proof-runner summaries now
   project the same replay machine rows through
   `officialDirectProofRunnerMachine`. Other non-emitter layers remain
   open.
3. Ensure boundary failures always outrank executable contract branches:
   an overwide entry argument cannot be reported as
   `REJECT-TRANSACTION`.
4. Add property expectation forms for each failure phase.
5. Finish any needed human-readable CLI summaries plus the remaining
   official-workflow LSP projections so every user-facing workflow
   presents the same machine fields, not message-string parsing.

Done when:

- every supported runner and artifact layer reports failures through the
  same schema;
- property replay can assert phase/code without matching human text.

#### MZK-O: Close Or Diagnose Remaining Lowerer Gaps

Status: open. Generic direct-emitter fallback and unsupported
intrinsic rows are now machine-classified as `emitter-unsupported`.
Structured data-constr helper rows, map-insert operation rows, public
display diagnostics, and unknown serialized wire opcodes now have named
blockers instead of legacy unsupported/generic opcode fallbacks; unskipped
standalone reject rows have since been promoted to unconditional false
assertions. The remaining source-shape inventory
and fixture matrix have started closing at the official IrSource boundary:
bounded dynamic `PERFORM VARYING` / `PERFORM UNTIL` marker rows, dynamic
nested `EXIT PERFORM`, dynamic-loop `STRING` delimiter/pointer,
dynamic-loop `UNSTRING` delimiter/pointer, and dynamic-loop `INSPECT`
tallying/replacing now keep direct handoff/official text intact while
forcing IrSource candidate readiness false with named
`official-irsource-source-*` blockers. Fixed source `SEARCH` /
`SEARCH ALL` branch trees over statically counted local `OCCURS` tables
now promote through official IrSource when the generated nested branches
only select non-disclosed `WORKING-STORAGE` assignment results and then
return the selected value. Dynamic table materialization inside SEARCH
still adds a separate named source blocker while leaving direct/raw
handoff readiness governed by the existing direct pipeline. This is
intentionally narrower than blocking all dynamic table shapes:
source-level local materialized `WORKING-STORAGE OCCURS`
finite-conditional returns remain in the promoted IrSource subset. Known
cryptographic helper function-call rows,
including BLS12-381 helper spellings, now use
`official-irsource-crypto-helper-semantics-not-pinned:<name>` at the
official IrSource layer while arbitrary unknown calls keep the generic
function-call blocker.
Straight-line fixed-width runtime `STRING` and `UNSTRING` source shapes,
including bounded `WITH POINTER` forms, now promote through the narrow
official IrSource subset.
The runtime delimiter is still a public proof input, but the selected
prefix/split widths are fixed by the declared byte targets; the emitter
tracks fixed byte constants through references and byte bindings, emits
constant `slice-output` chunks for selected segments, and records the
delimiter and pointer checks as explicit `test_eq` / `assert` rows.
Pointer-bearing forms preserve byte-exact concat partitions when needed
and canonicalize constant conditional arms so pointer-selected branches
have compatible IrSource field layouts. Dynamic-loop delimiter and
pointer marker rows still use the dynamic source-shape blockers.
Raw `USAGE DATA` / Data-as-`Field` rows now fail closed with named
official IrSource blockers before generic type or temporary-wire
fallbacks: `FUNCTION IDENTITY(RAW-DATUM)` reports
`official-irsource-data-identity-semantics-not-lowered`, while raw Data
return/ledger boundary paths report
`official-irsource-data-boundary-semantics-not-lowered`. This is a
diagnostic refinement only. Native scalar `COMPUTATIONAL-X` /
`ZK-FIELD-ELEMENT` identity remains the promoted `Field` path, and
staged `CALL "data-constr-*"` extraction keeps the
`official-irsource-data-constr-*` blockers.
Source branch-local mutable state joins are now classified at the same
IrSource readiness boundary. `IF`, ordinary `EVALUATE`, and
`EVALUATE MATCHING` shapes that assign `WORKING-STORAGE` state in one or
more branch arms and later return, display, or write a value derived from
that branch-assigned local now report
`official-irsource-source-mutable-branch-state-merge-not-lowered`
instead of relying on the generic branch-arm shape fallback, except for
the narrow working-selection shapes whose arms contain only non-disclosed
assignments to compatible working target sets, local display no-ops, and
generated nested fixed-SEARCH branch trees, and whose assignment sources
either avoid that target set or read only their own target's pre-branch
value. Ordinary public `EVALUATE` branch trees now share that recursive
selection lowerer; `WHEN OTHER` and non-exhaustive forms are both
covered, with a missing arm preserving the target's pre-branch working
value. Promoted shapes lower each scalarized target field with
`cond_select` and bind the merged target as
`branch-selected-working-assignment-output`. Verified official-direct
proof-runner replay now covers the original `IF` assignment-select source
shape with public selector/then/else entry arguments and an ordinary
`EVALUATE MODE-IN` selection with `MODE-IN = 3`, each with one structured
return output, promoted official text, generated binary/key artifacts,
and proof/verifier output validation. Broader mutable joins remain
deferred, including cross-target working-assignment dataflow,
`EVALUATE MATCHING` mutable joins, path-sensitive ledger writes, and
dynamic SEARCH table materialization: already-promoted
branch-return/reject, selected same-target ledger-write, vector,
fixed-byte index, and local materialized `OCCURS` return paths remain
outside this blocker when they do not depend on mutable local state
joins.

Next actions:

1. Inventory every current direct lowerer fallback and generic
   unsupported diagnostic.
2. Classify each shape as v1 implemented, v1 rejected, or deferred:
   maps, bounded dynamic loops, dynamic string/table/search operations,
   branch/state merge semantics, private loop control, nested exits,
   intrinsic gaps, and direct-emitter malformed rows.
3. Replace generic fallbacks with named diagnostics before official
   emission can encounter them.
4. Add one positive or negative fixture per classification.
5. Update the supported-subset table in `STATE.md` whenever a shape is
   promoted.

Done when:

- official emission never reaches an unclassified lowerer fallback;
- unsupported source shapes fail early with stable diagnostics and
  actionable source spans.

#### MZK-P: Integrate Property Replay

Status: partially unblocked by PBT-B through the first deterministic
PBT-F slice. The generated-property harness now exists as
`test/property/test_generated_properties.ml` and includes the first
concrete Midnight property,
`midnight-proof-runner-replay-schema`, which compiles official-direct
fake-runner paths for static readiness, untrusted pure replay, verified
pure-hash success, verified scalar and exact `Bytes<32>` disclosed
ledger-write success through generated source plus redacted
`entryArguments` and structured `ledgerWrites` proof-output rows,
verified Boolean value constant return success through generated source
with zero replay input rows,
verified scalar read-only ledger
success through a `ledgerSnapshots` replay row, verified byte-vector
read-only ledger success through an exact `Bytes<32>` `ledgerSnapshots`
replay row, scalar ledger snapshot overflow rejection, byte-vector
ledger snapshot exact-width rejection, and overwide public-input
rejection. It
checks the stable `contract.midnight-proof-runner-replay.json` schema
for machine status, replay validation, redaction, digest, command
summary, and final official-success fields. The source-free typed model
skeleton also exists in `test/property/generated_model.ml` and is
checked by `generated-model-skeleton`; canonical model invariants are
checked by `generated-model-invariants`; first positive source rendering
and real parser roundtrip are checked by
`generated-model-positive-renderers`; first invalid-profile source and
ABI-boundary scenario fixtures are checked by
`generated-model-invalid-renderers`, including machine-readable parser
codes for target/disclosure fixtures and deterministic malformed
direct-emitter artifact-shape fixtures through the real official-direct
emitter validator. Invalid replay files now persist typed ABI-boundary
descriptors for entry arguments, ledger snapshots, witness returns, and
map snapshots, and prove the selected entry/callback row exists in
`inputAdapterContract` before replaying adapter/proof-setup failures.
They also use production `Input_adapter` row projection helpers to check
the replayed scenario values against selected ABI rows for domain,
exact/max byte width, redaction, unsigned minimum, map key/value
boundary, duplicate-name, and duplicate-key shape. The
`generated-model-invalid-replay-determinism` property now runs invalid
replay-file generation twice for the same seed/count and compares the
sorted replay filenames plus JSON bytes exactly, so this layer has a
direct artifact-determinism guard before standalone replay-runner
extraction. Generated map ABI, map proof-spoof, and map lookup
fail-closed replay files now digest-bind the `ledger-map-lookup`
Midnight ABI plus the official-direct `mapLookupEvidenceLowering`
evidence text, and the missing-selected-key case replays a full
`LEDGER-MAP-LOOKUP.lookup_balance` input that must fail in
`input-adapter` without proof-runner invocation.
The generated fail-closed matrix now also owns a missing-snapshot case:
it omits the `ledgerSnapshots/balances` row, expects
`official-proof-runner-replay-map-lookup-snapshot-not-found`, and
asserts that no snapshot, selected-entry, or selected-value derived
proof input is materialized.
It also owns missing and mismatched selected-value boundary cases: both
keep selected-key membership matched and `selectedValuePresent: true`,
but fail in `input-adapter` at
`mapLookupEvidence:balances.selectedValue`, record
`selectedValueBoundaryStatus`, materialize only the snapshot commitment
proof input, and block selected-entry and selected-value derived proof
inputs.
It also owns the selected-entry material mismatch case: the replay keeps
selected-key membership and selected-value boundary validation matched,
then injects a top-level replay-supplied `derivedProofInputs`
selected-entry material digest that disagrees with the adapter-derived
selected-entry material. The adapter reports
`official-proof-runner-replay-map-lookup-selected-entry-material-mismatch`
at `derivedProofInputs:balances.selectedEntryCommitment`, keeps the
generic proof-semantic spoof rejection for top-level
`derivedProofInputs`, records `proofSemanticSpoofed: true`, and keeps
`readOnlyLookupEvidenceComplete: false` without echoing the mismatched
digest or raw selected key/value payloads.
The generated model/renderer layer now also carries the full two-entry
`PRIVACY-BULLETIN-BOARD` shape: `POST-MESSAGE` and `CLEAR-MESSAGE`,
condition-name guards, authored rejection codes, explicit
`CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY`, intrinsic
`FUNCTION PERSISTENT-HASH`, and six disclosure writes. The
`Verified_incomplete_replay_coverage` generated replay-schema scenario
now compiles that rendered generated source instead of the hand-written
golden fixture while intentionally keeping the single-`post_message`
replay input, so it still proves incomplete proof-circuit coverage for
the whole two-circuit contract.
Full property replay remains blocked on broader generated scenario
families, PBT-G through PBT-J roundtrip and shrinker breadth, standalone
replay-runner extraction, and later semantic/backend property layers.

Next actions:

1. Feed ABI sidecars, input-adapter contracts, proof-plan rows,
   direct-artifact digests, source-reference maps, target/backend mode,
   and failure phase into property replay files.
2. Add generated properties for no silent truncation, byte/scalar
   preservation, disclosure direction, private redaction, artifact
   determinism, stale-artifact rejection, and Compact/direct equivalence
   for promoted subsets.
3. Make minimized Midnight failures replay without rerunning the
   generator.

Done when:

- a replay file can reproduce a Midnight adapter, proof-setup, emitter,
  artifact-lifecycle, proof, or comparison failure from disk;
- private values are never printed raw unless explicitly disclosed.

#### MZK-Q: Finish CLI, LSP, And Developer Workflow

Status: partially implemented for current previews, not complete for
official proof workflows.

Current LSP previews return `midnightPreviewSummary` with stable artifact
names, backend readiness, ABI/proof-plan excerpts, preview sidecar
counts, diagnostics and direct-comparison machine diagnostic rows,
proof-artifact/replay artifact names, proof-runner machine-summary paths
for later manifest/proof-index artifacts, a preview-only
`officialDirectProofRunnerMachine` object with not-run status and empty
diagnostics, explicit no-filesystem-write status, and redaction policy.
This gives editor clients a stable navigation surface for the CABOL-owned
preview path. The remaining MZK-Q work is the finished official
workflow: broader stale-artifact summaries, human-readable CLI summaries
if needed, and official toolchain/version reporting once those contracts
are pinned or discoverable.
Manifest and proof-index official proof-artifact summaries now expose
stale official artifact phase/code/location rows, which is the first
machine-readable stale-artifact navigation surface. The first CLI parity
slice is also shipped: `--midnight-summary-json` emits an opt-in
machine-readable summary for compile/batch/watch users without replacing
the canonical manifest/proof-index artifacts. Manifest/proof-index
`proofFileDiscovery` now gives tools one role-indexed path map for
managed and official proof files, and LSP previews expose the same
planned path families without filesystem writes. LSP previews also now
project `officialDirectProofArtifacts` under the same field name used by
the manifest and proof index, but with preview-specific no-write,
no-scan, no-tool, and untrusted statuses. Remaining LSP
official-workflow projections, human-readable CLI summaries if needed,
and broader stale lifecycle variants remain open. The
`artifactStalenessSummary` family taxonomy is now available from
manifest, proof index, CLI summary, and LSP preview, so users can
distinguish Compact-managed potential stale files, candidate direct
digest mismatches, and official direct lifecycle stale files without
scraping unrelated status rows. `officialDirectText` summaries now also
include `mapLookupEvidenceLoweringSummary`; manifest/proof-index
consumers, `--midnight-summary-json`, and LSP previews can inspect map
lookup candidate blockers, row counts, circuit names, bound selected
value/snapshot-root/selected-entry proof flags, adapter-bound duplicate
key policy, and the staged membership proof witness binding without
opening the full official-text sidecar or exposing replay payloads. LSP
previews also now expose CLI-parity `artifactNavigation` and preview-only
`artifactStatus` rows for the same top-level artifact keys, keeping
`not-written-lsp-preview` / no-toolchain status explicit while letting
editor clients use the same path vocabulary as `--midnight-summary-json`.

Next actions:

1. Keep target/backend gating strict across compile, batch, watch, LSP,
   blueprint, CIP-171, Blaster, and stdout paths.
2. Finish CLI and manifest artifact summaries that name official text,
   binary, keys, source map, ABI, manifest, proof index, replay files,
   stale-artifact state, and diagnostic phases.
3. Keep extending the stable LSP preview summary additively for the
   official workflow: serializer contract, proof artifacts, stale
   artifacts, diagnostics, source spans, and toolchain evidence.
4. Document required external Midnight tool versions only after they are
   pinned or discoverable by a stable command/library contract.
5. Extend stale-artifact lifecycle summaries beyond the current
   family-level `artifactStalenessSummary` where external tool contracts
   expose stronger current-run evidence.

Done when:

- users and editor clients can locate all required artifacts from the
  manifest or LSP response;
- no workflow path can silently select an incompatible backend.

#### MZK-R: Release Gate For Full Support

Status: final gate.

Next actions:

1. Run the full guard set plus any official Midnight tool-required
   suites.
2. Verify official `.zkir`, `.bzkir`, keys, source maps, manifests,
   proof indexes, ABI validation, proof input validation, private
   redaction, Compact comparison, property replay, and focused fixtures.
3. Record the exact supported source subset, command names, artifact
   names, known gaps, verification commands, and external tool versions
   in `STATE.md`.
4. Replace this remaining-work checklist with a maintenance checklist
   only after full support is actually true.

Done when:

- `official-direct-zkir` is no longer fail-closed for the documented
  subset;
- every official success claim has proof artifacts and replayable
  validation evidence behind it.

### Immediate Atomic Work Queue

This is the current remaining-work queue for full Midnight/ZKIR support.
Each item should land as a separately reviewable slice with tests and, if
the support state changes, a `STATE.md` or design-doc update. The
existing candidate handoff files are useful evidence, but they do not
complete any item that requires official `.zkir`, `.bzkir`, keys, proof
runner integration, or official success manifests.

Current disposition at HEAD: MZK-A is the permanent guard and is green
for the latest committed slice. ABI identity, positive ABI sidecars,
backend-mode policy, official-emitter candidate models, official-text
candidate sidecars, official serializer blocking metadata, and stale
official-artifact detection are already shipped. The MZK-C proof-tool
contract metadata is also shipped: manifests and proof indexes can now
report unconfigured, configured-but-not-invoked, missing-tool, and
serializer-blocked states without invoking a tool or claiming official
artifacts. MZK-B has also gained per-entry `MAP-OF` ledger snapshot
negative coverage and proof-setup range-value redaction for private
witness returns. The ABI-only adapter validator now consumes
`contract.midnight-abi.json` / `inputAdapterContract` directly, so MZK-B
is closed for ABI negative fixture closure. MZK-D is also closed: the
official-direct generation decision is now machine-readable and selects
CABOL-owned official text serialization plus delegated official Midnight
binary/key generation. MZK-E is also closed: the fake proof-tool
lifecycle harness exercises version probing, invocation, missing/empty/
stale delegated outputs, and incompatible versions without invoking a
real official tool or claiming official success. MZK-F is now in
progress: the serializer contract records the public `midnight-zkir`
v2 JSON/CLI evidence, the exact missing official pin, and the result of
any explicit serializer-pin record supplied by an embedding caller.
Invalid and unverified pins are machine-visible but remain fail-closed;
verified command pins can identify the public crate, Git ref, IR format,
instruction-set version, CLI subcommands, and artifact suffixes. CABOL
also has untrusted `IrSource` JSON candidate writers for the pure hash
scalarization shape, first scalar branch-return shape, and first
boolean-unary scalar branch-return shape, plus the first unsigned-literal
scalar branch-return shape and the first Boolean-binary scalar
branch-return shape, but later items remain blocked until CABOL
validates and promotes those outputs through the pinned tool contract.
The serializer preflight now validates the `IrSource` JSON candidate as
a required tool input, and an explicitly configured available validator
can run `mock-compile` against those candidates. For the covered pure
shapes, successful validation now promotes text/map artifacts into
`direct-zkir/official/`. A configured proof artifact command can now
consume those promoted files plus the ABI/proof-plan sidecar and produce
current `.bzkir`, prover-key, and verifier-key rows under
`direct-zkir/official/`; those rows are trusted only after non-empty
output validation. A configured proof runner is now probed after those
artifacts are trusted, and CABOL records a replay input contract derived
from `inputAdapterContract`. CABOL can now optionally validate a
`contract.midnight-replay-input.json`-style file, invoke the configured
runner with `prove-and-verify`, and validate proof/verifier outputs for
the first pure hash, scalar branch-return, and boolean-unary
branch-return replay paths plus the unsigned-literal and Boolean-binary
branch-return replay paths. By default a successful replay remains
`proof-runner-prove-and-verify-succeeded-untrusted`; embedding callers
can now opt into explicit runner-contract verification metadata, which
advances the runner machine to
`proof-runner-prove-and-verify-succeeded-verified` and records
`proofRunnerSuccessTrusted: true`. For the covered pure shapes, that
verified replay now promotes the final compile result and top-level
manifest/proof-index summaries to `officialZkir: true`,
`rawZkirEmitted: true`, `backendModeStatus: selected`, and
`effectiveBackendMode: official-direct-zkir`. This is still a narrow
pure-subset milestone: broader official expression/operation coverage,
audited real tool pins, ledger/disclosure/witness promotion, and
generalized replay/property shrinking remain open.
MZK-N has direct-emitter and direct-comparison slices shipped:
unsupported expression/operation rows now carry machine failure phase,
stable diagnostic codes, redaction status, source locations, and
target/backend/circuit/artifact context through the direct plan and
blocked encoder-input handoff. Direct comparison artifacts and manifest
summaries now carry machine diagnostic rows for missing managed
references, byte mismatches, direct artifact readiness blockers, digest
integrity blockers, source-reference integrity blockers, and skipped
ineligible circuits. Other compile/adapter/proof/tool failure layers
remain open.

2026-07-04 MZK-G/H/I/J refinement: standalone scalarized
expression-level conditional now has synthetic-IR verified replay
promotion for public `Boolean` plus exact `Bytes<32>` branches and
return output. The replay fixture validates `flag`, `yes_value`, and
`no_value`, promotes through verified proof-tool/proof-runner pins,
records `wire.expr.conditional` / `cond_select` / `[1, 31]` chunking
evidence, and rejects a short `no_value` branch input before proof-runner
invocation. General arithmetic, `Field` scalarization, maps, private
data, and broader source-level ternary syntax remain outside this
promotion.

2026-07-07 table note: where older MZK-L/MZK-O rows below say map-output
promotion is entirely blocked, read that as superseded for the narrow
straight-line disclosed assignment insert shape. That shape now promotes
with `promoted-map-output-insert-v1`; read-modify `ADD`/`SUBTRACT`,
non-disclosed map writes, non-ledger map writes, and broader map update
semantics remain blocked by named IrSource/proof-output policies. Current
read-modify rows explicitly list the required map lookup, selected-value,
membership, and selected-value/membership-binding evidence they still lack.

| Order | Status at HEAD | Slice | Build exactly this | Acceptance evidence |
| --- | --- | --- | --- | --- |
| MZK-A | Ongoing guard, green for latest slice | baseline guard | Keep the existing Compact-managed backend, experimental direct handoff, fail-closed official mode, LSP preview, source maps, Cardano backend, corpus properties, and generated Midnight property harness green after every slice. | `dune exec test/test_midnight.exe`, `dune exec test/lsp/test_compile_helper.exe`, `dune exec test/property/test_compiler_properties.exe`, `dune exec test/property/test_generated_properties.exe`, `dune build @all`, and `git diff --check` pass or the slice records a precise deferral. |
| MZK-B | Closed | ABI negative fixture closure | Extend ABI v1 negative coverage for duplicate boundary names, missing required ledger snapshots, extra ledger fields, overwide entry inputs, overwide witness returns, wrong map key/value domains, scalar range failures, and private data in public diagnostics. | `contract.midnight-abi.json` plus `inputAdapterContract` is sufficient for a local adapter/property replay runner to validate these failures without scraping Compact or source text. |
| MZK-C | Closed | official proof tool contract metadata | Record the future official proof tool/library contract in manifests and proof indexes without invoking it yet: configured command or library name, discovery source, version-probe policy, required inputs, required outputs, expected artifact suffixes, and fail-closed status. | `officialDirectProofArtifacts` distinguishes unconfigured, configured-but-not-run, missing-tool, and serializer-blocked states while keeping `officialZkir: false` and `rawZkirEmitted: false`. |
| MZK-D | Closed | direct writer versus delegated tool decision | Make the explicit engineering decision for official text/binary/key generation: CABOL-owned serializer/writer, official Midnight tool delegation, or official library binding. Document inputs, outputs, determinism expectations, versioning, and error classification. | The design names one primary path, fallback policy if any, and the exact command/library contract. There is no ambiguous "maybe direct, maybe tool" wording in the active acceptance gate. |
| MZK-E | Closed | fake official proof tool tests | Before real tool integration, add fake-tool tests for version probe success/failure, missing output, empty `.bzkir`, empty prover key, empty verifier key, stale output, incompatible version, and nonzero exit. | The official lifecycle fails closed for every bad fake-tool case and never writes a success manifest when a required artifact is absent, empty, stale, or incompatible. |
| MZK-F | In progress; public `midnight-zkir` v2 JSON/CLI contract metadata accepted by verified pins, stable ledger-v8 / `midnight-zkir` 2.1 selected in the shared external contract decision, ledger-v9 / ZKIR 2.2 recorded as observed-not-selected, first pure-hash `IrSource` JSON writer shipped, configured external validator path available, validated text/map promotion shipped for that first shape | official grammar or serializer contract pin | Keep the public `midnightntwrk/midnight-ledger` `zkir` crate contract machine-recorded: source URI/ref, crate/version, IR format, instruction-set version, binary tool name, CLI subcommands, accepted inputs, generated outputs, validation command, version probe, external validation result, promotion result, and selected serializer/proof contract identity. | Verified pins can identify the selected public ZKIR contract and configured validators can validate/promote generated candidates while `officialZkir: false` and `rawZkirEmitted: false` remain mandatory until CABOL produces binary/key artifacts. |
| MZK-G | In progress; pure-hash, first scalar branch-return, first boolean-unary scalar branch-return, first unsigned-literal scalar branch-return, first Boolean-binary scalar branch-return, fixed-byte equality branch-return including the first multi-field `Bytes<32>` fixture, first field-aligned fixed-byte concat return, first packed public byte-split concat return, first field-aligned fixed-byte slice candidate and source-level `FUNCTION SLICE-BYTES` promotion, first packed single-byte and multi-byte public-input byte-split slice returns, first fixed-byte indexed-read return, first source-level `PIC 9 VALUE` constant-only return, source-level `GOBACK RETURNING TRUE` / `FALSE` Boolean literal constant-only returns, source-level `PIC BOOLEAN VALUE TRUE/FALSE` declaration constant-only returns, source-level fixed `Bytes<N>.length` returns over `PIC X(5)` and exact `OCTET-VECTOR LENGTH 32`, source-level `FUNCTION IDENTITY(...)` byte-vector, `Uint<64>`, and scalar `ZK-FIELD-ELEMENT` checked-copy returns, straight source-level public scalar `ZK-FIELD-ELEMENT` returns, static vector length, static vector membership, static vector indexed-read returns, direct static public `Vector<Bytes<N>>`, `Vector<Uint<64>>`, `Vector<Field>`, and source-level `PIC BOOLEAN` `Vector<Boolean>` returns, local materialized `WORKING-STORAGE OCCURS` finite-conditional returns, expression-level conditional including the narrow native scalar Field conditional fixture, literal-only `Uint<64>` arithmetic constant-fold rows, pure `EXIT-CIRCUIT` / bare `GOBACK` unit-completion, and Boolean / `Uint<N>` constant-wire v2 JSON candidates emit; local IrSource preflight runs, configured `mock-compile` validation is recorded, and validated text/map artifacts promote for the previously covered promoted subset plus the first fixed byte-length, byte-vector/`Uint<64>`/scalar-Field identity, straight scalar Field return, scalar Field return/reject authorization, native scalar Field equality/inequality, native scalar Field conditional, literal-only `Uint<64>` arithmetic, packed public byte-split concat, field-aligned slice, packed byte-split slice, fixed-byte index, Boolean literal, Boolean declaration initializer, static vector length/membership/index/vector-return, pure unit-completion, and local `OCCURS` finite-conditional return fixtures; broader fixed byte-length shapes, private/local/literal packed concat requiring true byte packing, scalar constant-wire proof-runner promotion beyond the source-level Boolean / `Uint<N>` constant-only fixtures, broader dynamic/private packed/intra-field byte slices and true byte packing, identity replay beyond the current `Bytes<5>` / `Bytes<32>` / `Uint<64>` / Boolean / scalar Field, raw `USAGE DATA` identity, Data vector collection/returns, and general Field/Data scalarization are still absent; broader subset and default validator policy still absent | real official text serializer, pure subset | Implement validator-gated official `.zkir` text emission from the typed official-text AST for the first pure-public fixture set only. Keep non-pure rows blocked before official text is written and never treat text/map promotion alone as official success. | Pure hash, the scalar branch-return fixture, the boolean-unary branch-return fixture, the unsigned-literal branch-return fixture, the Boolean-binary branch-return fixture, the fixed-byte equality branch fixtures, the field-aligned fixed-byte concat fixture, the packed public byte-split fixed-byte concat fixture, the field-aligned `FUNCTION SLICE-BYTES` fixture, the packed byte-split `FUNCTION SLICE-BYTES` fixtures, the fixed-byte indexed-read fixture, the source-level `PIC 9 VALUE` constant-only fixture, the source-level `GOBACK RETURNING TRUE` / `FALSE` Boolean literal constant-only fixtures, the source-level `PIC BOOLEAN VALUE TRUE/FALSE` declaration constant-only fixture, the source-level `LENGTH OF` fixed byte-length fixtures over `PIC X(5)` and `OCTET-VECTOR LENGTH 32`, the source-level `FUNCTION IDENTITY(...)` byte-vector, `Uint<64>`, and scalar `ZK-FIELD-ELEMENT` checked-copy fixtures, the straight scalar `ZK-FIELD-ELEMENT` return fixture, the scalar Field return/reject authorization fixture, the native scalar Field equality/inequality fixture, the native scalar Field conditional fixture, the literal-only `Uint<64>` arithmetic fixture, the static vector length/membership/indexed-read fixtures, the direct static public `Vector<Bytes<N>>`, `Vector<Uint<64>>`, `Vector<Field>`, and source-level `PIC BOOLEAN` `Vector<Boolean>` return fixtures, the pure `EXIT-CIRCUIT` / bare `GOBACK` unit-completion fixtures, and the local materialized `OCCURS` finite-conditional return fixture produce deterministic official `.zkir` plus source map without Compact; broader fixed byte-length, remaining scalar constant-wire, private/local/literal packed concat requiring true byte packing, broader dynamic/private packed/intra-field byte slices, true byte packing, Data vector collection/returns, and verified replay for other identity-domain fixtures must add external validation and verified replay before they join this promoted set. Unsupported rows fail with structured emitter diagnostics before writing official text. |
| MZK-H | Partially implemented for the first pure hash success path, first scalar branch-return success path, first boolean-unary scalar branch-return success path, first unsigned-literal scalar branch-return success path, first Boolean-binary scalar branch-return success path, fixed-byte equality branch-return success paths including the first multi-field `Bytes<32>` fixture, first field-aligned fixed-byte concat success path, first packed public byte-split concat success path, first field-aligned fixed-byte slice success path, first packed single-byte and multi-byte public-input byte-split slice success paths, first fixed-byte indexed-read success path, first source-level unsigned constant-only success path, first source-level Boolean literal constant-only success path, first source-level Boolean declaration-initializer constant-only success path, first source-level fixed byte-length success paths over `PIC X(5)` and exact `OCTET-VECTOR LENGTH 32`, first source-level byte-vector, `Uint<64>`, and scalar `ZK-FIELD-ELEMENT` identity checked-copy success paths, first straight scalar Field return success path, first scalar Field return/reject authorization success path, first native scalar Field equality/inequality success path, first native scalar Field expression-conditional success path, first literal-only `Uint<64>` arithmetic success path, first static vector length/membership/indexed-read success paths, first static public vector return success path, first pure unit-completion success paths, and first local materialized `OCCURS` finite-conditional return success path; broader pure subset and non-pure fixtures remain open | first official pure success manifests | Allow `official-direct-zkir` to report success only for the closed pure-public subset and only when all required text/source-map/binary/key/proof-runner checks pass and the backend mode is explicitly promoted from unavailable to available. Do not claim proof artifacts if `.bzkir`/keys are absent, untrusted, not replayed, or replayed only under an unverified runner contract. | The pure hash, scalar branch-return, boolean-unary branch-return, unsigned-literal branch-return, Boolean-binary branch-return, fixed-byte equality branch-return including multi-field `Bytes<32>` equality, field-aligned fixed-byte concat, packed public byte-split concat, field-aligned fixed-byte slice, packed single-byte and multi-byte public-input byte-split slices, fixed-byte indexed read, unsigned constant-only, Boolean literal constant-only, Boolean declaration-initializer constant-only, fixed byte-length, byte-vector plus `Uint<64>` plus scalar `ZK-FIELD-ELEMENT` identity checked-copy, native scalar Field expression-conditional, straight scalar Field return, scalar Field return/reject authorization, native scalar Field equality/inequality, literal-only `Uint<64>` arithmetic, parsed source-level folded `Uint<64>` arithmetic, static vector length/membership/indexed-read/vector-return, pure unit-completion, and local materialized `OCCURS` finite-conditional return fixtures can now truthfully carry `officialZkir: true`, `rawZkirEmitted: true`, `backendModeStatus: selected`, and a clean compile result after verified proof-runner replay; unsupported branch mutation beyond promoted return/selected-write shapes, witness, non-promoted disclosure, private/local/literal packed concat requiring true byte packing, broader dynamic/private packed/intra-field byte slices, true byte packing, and broader non-pure fixtures still fail before official promotion. |
| MZK-I | Partially implemented for promoted pure hash, scalar branch-return, boolean-unary branch-return, unsigned-literal branch-return, Boolean-binary branch-return, fixed-byte equality branch-return including multi-field `Bytes<32>` equality, field-aligned fixed-byte concat, packed public byte-split concat, field-aligned fixed-byte slice, packed single-byte and multi-byte public-input byte-split slices, fixed-byte indexed read, unsigned constant-only, Boolean literal constant-only, fixed byte-length over both `PIC X(5)` and exact `OCTET-VECTOR LENGTH 32`, byte-vector plus `Uint<64>` plus scalar `ZK-FIELD-ELEMENT` identity checked-copy, native scalar Field expression-conditional, straight scalar Field return, scalar Field return/reject authorization, native scalar Field equality/inequality, literal-only `Uint<64>` arithmetic, parsed source-level folded `Uint<64>` arithmetic, static vector length/membership/indexed-read/vector-return, pure unit-completion, and local materialized `OCCURS` finite-conditional return fixtures through configured external command; proof-tool and proof-runner contract pins now validate shape, authority, source URI, digest, command fields, selected stable contract name/version, and `verifiedOfficial`; still needs audited public runner/tool execution evidence beyond the test harness pins | binary `.bzkir` and key lifecycle | Produce or delegate `.bzkir`, prover key, verifier key, source map, digests, sizes, tool versions, command evidence, generation statuses, and proof-tool pin evidence for the pure milestone. Keep the current one-shot post-promotion lifecycle and fail closed on missing/empty/stale/incompatible/invalid-pin/selected-name-mismatch outputs; generated outputs from no-pin or unverified-pin tools remain untrusted. | Official proof artifact index rows show present, non-empty, digest-recorded, current-compile-trusted artifacts under selected verified official proof-tool/library and proof-runner contracts. Any missing/empty/stale/incompatible/invalid-pin/mismatched-selected-contract output, or generated output without a selected verified official proof-tool pin, makes the official compile fail. |
| MZK-J | Partially implemented for configured-runner pure hash, scalar branch-return, boolean-unary branch-return, unsigned-literal branch-return, Boolean-binary branch-return, fixed-byte equality branch-return including multi-field `Bytes<32>` equality, field-aligned fixed-byte concat, packed public byte-split concat, field-aligned fixed-byte slice, packed single-byte and multi-byte public-input byte-split slices, fixed-byte indexed read, unsigned constant-only, Boolean literal constant-only, fixed byte-length over both `PIC X(5)` and exact `OCTET-VECTOR LENGTH 32`, byte-vector plus `Uint<64>` plus scalar `ZK-FIELD-ELEMENT` identity checked-copy replay, native scalar Field expression-conditional replay, straight scalar Field return replay, scalar Field return/reject authorization replay, native scalar Field equality/inequality replay, literal-only `Uint<64>` arithmetic replay, parsed source-level folded `Uint<64>` arithmetic replay, static vector length/membership/indexed-read/vector-return replay, pure unit-completion replay, simple scalar, exact fixed-byte, and scalar Field disclosed-write replay, witness-backed hash-disclosure replay, and local materialized `OCCURS` finite-conditional return replay; replay input validation, runner invocation, output validation, section-aware replay/proof-output row identity validation, strict string typing for replay/proof-output `bytesHex` and `integer` payload fields, witness-only/non-ambiguous/non-empty-string `valueRef` policy, proof-output JSON envelope circuit validation, normalized `verifierResult` metadata with non-Boolean/conflicting success-alias rejection, verifier rejection, success-untrusted states, valid selected official proof-runner-pin success promotion, invalid/no-pin/selected-name-mismatch/legacy-boolean-untrusted states, standalone replay artifacts with top-level selected external contract decision, stable v1 replay machine-status/digest/selected-contract fields, top-level replay object-shape validation, required top-level replay section-shape validation for `entryArguments` / `ledgerSnapshots` / `witnessReturns`, ABI replay validation for witness-return proof-setup rows, over-width fixed-byte entry-argument rejection, exact-width fixed-byte branch argument rejection including the 31-byte `Bytes<32>` branch failure, exact-width field-aligned concat and slice argument rejection, exact-width packed byte-split slice argument rejection, exact-width fixed-byte indexed-read argument rejection, exact-width `OCTET-VECTOR` length and identity byte-vector entry-argument rejection, negative/overflow identity `Uint<64>` entry-argument rejection, negative/over-modulus/wrong-domain scalar Field identity entry-argument rejection, negative scalar Field equality/inequality entry-argument rejection, negative scalar Field conditional branch entry-argument rejection, negative scalar Field return/reject entry-argument rejection, vector count mismatch rejection, negative vector-index and local-`OCCURS` `Uint<64>` entry-argument rejection, zero-input Boolean literal extra-entry-argument rejection, generated scalar, exact byte, and scalar Field disclosed-write success replay-schema coverage, generated witness-backed hash-disclosure success replay-schema coverage, generated witness-return exact-width proof-setup failure coverage, generated scalar Field identity success/over-modulus/wrong-domain replay-schema coverage, generated scalar Boolean identity true/false/wrong-domain replay-schema coverage, generated source-level folded `Uint<64>` constant arithmetic success replay-schema coverage, generated invalid-JSON replay coverage, generated non-object top-level replay coverage, generated missing-section replay coverage, generated verifier-reject replay coverage, generated proof-output-circuit-mismatch replay coverage, generated verification-circuit-mismatch replay coverage, generated verifier-success-alias failure replay coverage, fail-closed per-contract proof-circuit replay coverage metadata, and versioned replay-bundle aggregation for the bulletin-board two-circuit fixture are recorded, but broader generated property replay and audited real runner/tool compatibility remain open | proof runner integration | Harden replay input artifacts and local proof-generation/verifier invocation using the ABI sidecar, artifact index, selected proof-runner contract, public inputs, ledger snapshots, witness values, proof output, and verifier output. Finish generated property replay wiring and audited real runner/tool compatibility beyond the fake-runner contract harness. | A pure official fixture can run through proof generation and verification locally under a configured runner, bad public/proof/verifier or witness replay inputs fail with machine phases rather than message matching, unverified or selected-name-mismatched runner success remains blocked, a valid selected official proof-runner pin promotes the first pure official success paths, and multi-circuit contracts cannot promote until every proof-required circuit has verified replay coverage. |
| MZK-K | Partially implemented; scalar, byte-vector, qualified group-leaf, and static vector read-only ledger returns now promote through verified official-direct replay; scalar bad snapshots, byte exact-width/domain snapshots, and ledger-vector count mismatches fail in `input-adapter`; whole-group returns diagnose with `MIDNIGHT-GROUP-001`; map-shaped replay validation now checks `mapBoundary` / `mapEntries` key-value rows and duplicate keys; ledger lookup expressions now emit `mapLookupEvidence` rows, backend replay validation enforces simple public selected-key membership, valid map snapshots and matched selected entries produce redacted `derivedProofInputs` rows for snapshot-root commitments, selected-entry commitments, membership proof witnesses, selected-value proof inputs, and selected-value membership binding witnesses, replay-supplied proof-semantic map fields now fail closed instead of being accepted, IrSource candidates emit `mapLookupEvidenceLowering` rows with non-scalar map-boundary policy, selected map values are explicit proof inputs bound to lookup outputs, selected-entry commitments are explicit proof inputs asserted with the official v2 `assert` opcode, selected-value membership binding hashes are asserted against the staged selected-value / selected-entry / membership witness tuple while still reporting `selectedValueMembershipBindingBound: false`, duplicate-key rejection is bound as replay-adapter evidence, and selected-value boundary match/missing/mismatch/unavailable states are recorded as `selectedValueBoundaryStatus` with missing, mismatched, or unavailable map value boundaries blocking selected-entry/selected-value derived rows, but actual map lookup promotion remains open | read-only ledger official promotion | Promote `LEDGER-STORAGE` reads from candidate text to official public boundary wires using ABI ledger snapshot rows as the only input contract. Scalar `Uint<64>` ledger snapshots now flow through IrSource as `ledger-snapshot` public proof inputs and reject missing/extra/duplicate/wrong-domain/range replay rows before proof generation; byte-vector `Bytes<32>` ledger snapshots now promote with exact `[1, 31]` field chunking and reject short/long/wrong-domain rows before proof generation; qualified group leaf reads preserve `groupPath`; static vector ledger snapshots preserve `Vector<Bytes<32>>` element metadata and reject count mismatches before proof generation; map-shaped replay payloads, selected-key evidence, candidate lowering evidence, selected-value boundary metadata, selected-value proof inputs, snapshot-root proof inputs, selected-entry commitment proof inputs, selected-entry assertions, membership proof witness inputs, selected-value membership binding witness inputs, adapter-bound duplicate-key policy, and selected-value-boundary consistency are validated at the adapter/proof-boundary layer but must not be promoted to official map lookup until IrSource/proof semantics encode the official map root/path membership proof and selected-value membership binding. | Scalar, byte-vector, qualified group-leaf, static vector, and map lookup ledger-read fixtures compile through the official path; bad snapshots fail in `input-adapter`; Compact comparison confirms public behavior. |
| MZK-L | Partially implemented for simple scalar, exact fixed-byte, and straight-line scalar Field `MOVE ... WITH DISCLOSURE` plus scalar/exact-byte `DISCLOSE source TO target` IrSource output emission/source-map labeling, proof-runner output contracts, scoped structured ledger-write proof-output validation, verified official-direct promotion for canonical scalar, exact `Bytes<32>`, and straight-line scalar Field disclosed writes, configured fake-Compact byte-reference comparison-plumbing fixtures for all three of those disclosed-write families, direct-handoff source-order leaf ordering plus verified official-direct promotion for straight-line distinct-leaf group `MOVE CORRESPONDING ... WITH DISCLOSURE`, ordered `ledgerWriteEvents` metadata for repeated disclosed writes, fail-closed repeated scalar same-ledger-field rejection under `reject-repeated-targets-v1`, branch-arm path metadata with arm statement counts, selected same-target-set `Uint`/`Boolean`/native scalar Field and exact fixed-byte `IF` ledger-write promotion under `select-exhaustive-same-target-set-if-else-ledger-write-v1` with focused verified lifecycle coverage for `PIC 9`, `PIC BOOLEAN`, scalar Field, exact `Bytes<32>`, reversed arm order, and `MOVE CORRESPONDING` leaf expansion, fail-closed remaining unsupported path-sensitive non-map writes under `block-path-sensitive-ledger-writes-v1`, and structured `map-ledger-write` event contracts plus proof-output validation for disclosed `MAP-OF` inserts via stable `writeEventId`, compact `mapWrite`, `localProofOutputs.mapLedgerWrites`, `proofRunnerOutputContract.mapLedgerWrites`, separate map/scalar output counts, key/value payload-shape validation, operation metadata for plain assignment plus disclosed `ADD`/`SUBTRACT` read-modify-write map updates, and fail-closed duplicate normalized map-output-key proof-output validation; independent real-Compact semantic comparison, broader branch/path runtime write promotion semantics, read-modify map update semantics, and broader read-modify map output semantics remain open; assignment insert promotion is covered by structured map-ledger-write proof-output rows while honest lookup/read-modify semantics remain blocked on MZK-K map semantics | disclosed ledger writes and map outputs | Promote disclosed scalar/byte/Field writes, group disclosure expansion, broader branch/path selected-output semantics, read-modify map update semantics beyond the structured event contract and integer read-modify-write outputs to verified official proof output metadata. | Manifest proof outputs distinguish ledger writes from returns, repeated scalar same-field writes, selected branch writes, unsupported path-sensitive non-map writes, and duplicate map output keys deterministically, and simple write/map fixtures have independent semantic comparison or verified official-direct evidence. |
| MZK-M | Partially implemented; witness private-input metadata, proof-setup validation, first verified witness-hash disclosure promotion, generated typed model/renderer/replay coverage including a short witness-return proof-setup failure, full generated bulletin-board source coverage for incomplete and complete bundle replay paths, bulletin `post_message` / `clear_message` IrSource candidate readiness, complete two-circuit replay bundle promotion under verified pins, and provenance-gated controlled comparison evidence are shipped; audited real Compact/direct comparison evidence remains open. | witness/private inputs | Keep witness callback returns private, validate witness shape in `proof-setup`, and continue promoting only witness values that reach supported ledger-output, return-output, or guard-assertion boundaries. The generated property harness renders and parses the full bulletin-board source for `POST-MESSAGE` / `CLEAR-MESSAGE` and uses it for both the incomplete replay-coverage scenario and the complete bundle replay scenario. `officialDirectComparisonGate` records factual two-circuit byte matches but classifies official-direct self-reference evidence as release-ineligible with `releaseGateSatisfied: false`. | Bad witness shape is `proof-setup`; witness-tainted public display/return/control-flow cases are rejected; unrelated witness callbacks are not promoted; the bulletin-board entry points are staged at IrSource candidate readiness, generated source replay, bundled replay validation, and release-ineligible controlled comparison evidence; audited Compact/direct comparison, comparison-gate enforcement, and public runner/tool compatibility are the next MZK-M privacy-flow fixtures. |
| MZK-N | Partially shipped for direct-emitter unsupported rows, direct-boundary path-sensitive ledger-write classification rows, direct-comparison artifact rows, `diagnostics.json`, proof-runner replay input validation rows, standalone replay artifact rows, manifest/proof-index proof-runner machine summaries, generated proof-runner and direct-comparison machine-row properties, static contract-interface rejection rows, and stale official proof-artifact lifecycle rows. | machine failure semantics | Finish the stable failure vocabulary across remaining stale-artifact lifecycle variants, full external-tool lifecycle, CLI/LSP, and broader property expectation surfaces. The generated replay-schema property asserts row count, phase/code/redaction/location metadata, and exact manifest/proof-index projection for the current 119 scenarios, including generated exact `Bytes<32>`, `Bytes<5>`, and `Uint<64>` identity replay successes, selected same-target scalar Field, Boolean, and exact `Bytes<32>` branch ledger-write replays, promoted map-insert replay, generated Boolean-binary branch-return replay, generated scalar Field equality branch-return replay, generated scalar Field identity success/over-modulus/wrong-domain rows, generated Boolean identity true/false/wrong-domain rows, generated byte-vector/Boolean/scalar Field constant-return successes, generated source-level fixed-byte `STRING ... DELIMITED BY SIZE` / `bytes-concat` success, generated zero-input local constant fixed-byte `STRING ... DELIMITED BY SIZE` success, generated source-level exact `OCTET-VECTOR LENGTH 32` `LENGTH OF` / `length-property` success, generated source-level static `Vector<Bytes<32>>` `LENGTH OF` / `length-property` success, generated source-level static `Vector<Bytes<32>>` direct public return / `vectorElements` success, generated source-level static `Vector<Uint<64>>` direct public return / `vectorElements` success plus count-mismatch, negative element, overflow element, and wrong-domain element adapter failures, generated source-level static `Vector<Field>` direct public return / `vectorElements` success plus count-mismatch, over-modulus element, and wrong-domain element adapter failures, generated source-level static `Vector<Boolean>` direct public return / `vectorElements` success plus count-mismatch and wrong-domain element adapter failures, generated read-only ledger static `Vector<Bytes<32>>` snapshot return success and count-mismatch adapter failure, generated source-level static `Vector<Bytes<32>>` membership / `includes-call-output` success plus count-mismatch, short element, wrong-domain element, short needle, and wrong-domain needle adapter failures, generated source-level static `Vector<Uint<64>>` membership / `includes-call-output` success, generated source-level static `Vector<Field>` membership / `includes-call-output` success, generated source-level static `Vector<Boolean>` membership / `includes-call-output` success plus count-mismatch, wrong-domain element, and wrong-domain needle adapter failures, generated source-level static `Vector<Bytes<32>>` indexed-read / `index-access-output` success plus count-mismatch, short element, wrong-domain element, index-range, and index-domain adapter failures, generated source-level static `Vector<Uint<64>>` indexed-read / `index-access-output` success plus count-mismatch, negative element, overflow element, wrong-domain element, index-range, and index-domain adapter failures, generated source-level static `Vector<Field>` indexed-read / `index-access-output` success, generated source-level static `Vector<Boolean>` indexed-read / `index-access-output` success, generated source-level fixed-byte `SLICE-BYTES` / `slice-output` success, generated source-level fixed-byte indexed-read / `index-access-output` success, generated source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING successes, generated source-level fixed-byte `INSPECT ... TALLYING` success, generated guard-pinned public `Uint<64> + 1`, `Uint<64> - 1`, `IDX + 2`, `2 + IDX`, and `IDX - 2` successes, generated straight-line runtime delimiter `STRING` and `UNSTRING` successes, generated bounded runtime `STRING ... WITH POINTER` and `UNSTRING ... WITH POINTER` successes, generated pure `EXIT-CIRCUIT` and bare `GOBACK` unit-completion successes, generated exact byte-vector short-input, `Uint<64>` negative/overflow, malformed Uint-vector return count/range/domain input-adapter failures, malformed Field-vector return count/range/domain input-adapter failures, malformed Boolean-vector return count/domain input-adapter failures, malformed byte-vector return count/width/domain input-adapter failures, malformed byte-vector membership count/width/element-domain/needle-width/needle-domain input-adapter failures, malformed Boolean-vector membership count/element-domain/needle-domain input-adapter failures, malformed Boolean-vector indexed-read count/element-domain/index-range/index-domain input-adapter failures, malformed byte-vector indexed-read count/width/element-domain/index-range/index-domain input-adapter failures, malformed Uint-vector indexed-read count/range/domain/index-range/index-domain input-adapter failures, and a generated witness-return proof-setup exact-width failure; production raw replay exact-recognition also covers `BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`, `BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`, `BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`, `MAP-LEDGER-WRITE`, `PURE-BOOLEAN-BINARY-OFFICIAL`, `PURE-FIELD-EQUALITY-OFFICIAL`, `PURE-VECTOR-LENGTH-OFFICIAL`, `PURE-VECTOR-RETURN-OFFICIAL` including its success and malformed generated scenario markers, `PURE-UINT-VECTOR-RETURN-GENERATED` including its success and malformed generated scenario markers, `PURE-FIELD-VECTOR-RETURN-GENERATED` including its success and malformed generated scenario markers, `PURE-BOOLEAN-VECTOR-RETURN-GENERATED` including its success and malformed generated scenario markers, `PURE-VECTOR-INCLUDES-OFFICIAL` including its success and malformed generated scenario markers, `PURE-UINT-VECTOR-INCLUDES-GENERATED`, `PURE-FIELD-VECTOR-INCLUDES-GENERATED`, `PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED` including its success and malformed generated scenario markers, `PURE-VECTOR-INDEX-OFFICIAL` including its success and malformed generated scenario markers, `PURE-UINT-VECTOR-INDEX-GENERATED` including its success and malformed generated scenario markers, `PURE-FIELD-VECTOR-INDEX-GENERATED`, `PURE-BOOLEAN-VECTOR-INDEX-GENERATED` including its success and malformed generated scenario markers, and `READ-ONLY-LEDGER-VECTOR-GENERATED`; the generated direct-comparison property asserts missing-reference, byte-mismatch, and copied byte-match row/provenance contracts. | Property replay and local proof tooling can classify every failure by machine fields. Adapter/proof-setup failures produce no proof or transaction artifacts; observed contract rejects are separated from verifier rejection and static declared rejection points. |
| MZK-O | In progress; structured data-constr helper rows now stage fixed-width outputs as private proof inputs and fail closed with `official-irsource-data-constr-semantics-not-lowered`; raw `USAGE DATA` identity and raw Data return/ledger boundary rows now fail closed with `official-irsource-data-identity-semantics-not-lowered` / `official-irsource-data-boundary-semantics-not-lowered` instead of generic type or temporary-wire fallbacks; straight-line disclosed ledger assignment `wire.map-insert` rows now promote through the structured map-output insert policy, while non-disclosed or read-modify map update rows still fail closed with named map-output blockers; public `wire.display` diagnostics now lower as local-only IrSource no-ops while staying in the official-text and raw diagnostic sidecars, and unskipped standalone `wire.reject` rows lower to unconditional false assertions; unknown serialized wire opcodes now keep `official-wire-opcode-unknown` typed-model classification and no longer emit the legacy `unsupported-wire-opcode:*` scope blocker or generic IrSource opcode fallback; opaque direct-plan compact-expression rows now use `unsupported-compact-expression-shape` / `MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE` instead of the legacy `compact-expression-fallback` marker; wire-program validation now splits unsupported-opcode and unresolved-reference aggregate statuses with `direct-wire-unsupported-draft-opcode` / `direct-wire-unresolved-reference` failure codes; malformed direct-plan `Bytes[...]` component lists now stay `bytes-concat` shaped and use `unsupported-bytes-concat-component-shape` / `MIDNIGHT-DIRECT-UNSUPPORTED-BYTES-CONCAT-COMPONENT-SHAPE` instead of falling into the opaque compact-expression blocker; malformed or dynamic direct-plan `slice<N>(...)` rows now stay `slice` shaped and use `unsupported-slice-width-shape`, `unsupported-slice-dynamic-offset`, or related slice blockers instead of falling into the opaque compact-expression blocker; known crypto helper function-call rows, including BLS12-381 helper spellings, now fail closed with `official-irsource-crypto-helper-semantics-not-pinned:<name>` while arbitrary unknown calls keep the generic function-call blocker; ordinary `Uint<64>` arithmetic rows now fail closed with `official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:<op>` while the compiler-generated `OCCURS` subtract-one adapter, the source-level fixed-byte `INSPECT ... TALLYING` bounded `+ 1` counter path, and the guard-pinned small public `Uint<64> + 1` / `Uint<64> - 1` paths are promoted under explicit range tracking; source-shape blockers now force official IrSource candidate readiness false for bounded dynamic `PERFORM VARYING` / `PERFORM UNTIL` marker rows, dynamic nested `EXIT PERFORM`, dynamic-loop `STRING` delimiter/pointer, dynamic-loop `UNSTRING` delimiter/pointer, dynamic-loop `INSPECT` tallying/replacing, SEARCH dynamic table materialization, and mutable branch-local `WORKING-STORAGE` state joins except the narrow same-target non-disclosed `IF` assignment-select shape, same-target self-read pre-branch value selection, and compiler-generated fixed SEARCH working-selection trees now lowered with field-wise `cond_select`, without blocking already-promoted branch-return/reject, selected same-target ledger-write, vector, fixed-byte index, fixed-byte source-level `INSPECT ... TALLYING`, straight-line runtime `STRING`/`UNSTRING` including bounded pointer forms, fixed pure `SEARCH` / `SEARCH ALL` working-result selection, or local materialized `OCCURS` finite-conditional return shapes; broader cross-target mutable joins and lowerer gap closure remain blocked on supported-subset decisions | remaining lowerer gap closure | Classify maps, data-constr unpacking semantics, bounded dynamic loops, dynamic string/table/search forms, branch/state merge semantics, and nested exits as implemented, v1-rejected, or deferred behind named diagnostics. | No generic unsupported fallback remains for source shapes that can be diagnosed more precisely before official emission. |
| MZK-P | Partially unblocked by PBT-B/PBT-C/PBT-D/PBT-E and the first deterministic PBT-F slices; generated harness, typed model/invariant/renderer layers, generated replay-schema coverage across static/untrusted/verified/malformed scenarios, typed scenario-owned pure-hash `passing_secret` payloads for successful, verified, and overwide public-input replay, typed scenario-owned zero-input constant/unit replay scenarios for fixed-byte, Boolean, Field, folded `Uint<64>` arithmetic, local constant byte concat, `EXIT-CIRCUIT`, and bare `GOBACK` successes, malformed proof/verifier/contract runner mutation scenarios that alias the generated pure-hash `verified-success` payload while keeping runner behavior harness-owned, generated selected same-target scalar Field, Boolean, and exact `Bytes<32>` branch ledger-write sources and typed selector/then/else replay payload ownership, generated witness-hash disclosure plus ABI-derived witness-return proof-setup failure, generated incomplete bulletin replay coverage, generated complete bulletin bundle replay coverage with typed scenario-owned `post_message` and `clear_message` replay row payloads, generated qualified group-leaf ledger replay coverage, generated read-only ledger static vector replay success and count-mismatch failure, generated source-level folded `Uint<64>` constant arithmetic replay coverage, generated source-level guard-pinned public `Uint<64> + 1` / `Uint<64> - 1` / `IDX + 2` / `2 + IDX` / `IDX - 2` replay coverage, generated source-level scalar Field equality branch-return replay coverage, generated source-level fixed-byte `STRING ... DELIMITED BY SIZE` / `bytes-concat` replay coverage, generated zero-input local constant fixed-byte `STRING ... DELIMITED BY SIZE` replay coverage, generated source-level exact `OCTET-VECTOR LENGTH 32` `LENGTH OF` / `length-property` replay coverage, generated source-level static `Vector<Bytes<32>>` `LENGTH OF` / `length-property` replay coverage with typed `vectorElements`, generated source-level static `Vector<Bytes<32>>` indexed-read / `index-access-output` replay coverage with typed `vectorElements` plus `input_idx=2`, generated source-level static `Vector<Uint<64>>` indexed-read / `index-access-output` replay coverage with typed `vectorElements` plus `input_idx=2` and malformed count, element range/domain, index range, and index domain input-adapter failures, generated source-level fixed-byte `SLICE-BYTES` / `slice-output` replay coverage, generated source-level fixed-byte indexed-read / `index-access-output` replay coverage, generated source-level fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING replay coverage, generated source-level fixed-byte `INSPECT ... TALLYING` replay coverage, typed scenario-owned replay payloads for that source-level fixed-byte public-entry family, generated pure `EXIT-CIRCUIT` and bare `GOBACK` unit-completion replay coverage, generated exact byte-vector, exact `Bytes<5>`, and `Uint<64>` identity replay successes plus ABI-derived byte-width/range replay-validation failures, generated scalar Field and Boolean identity replay successes plus typed scenario-owned wrong-domain/range replay-validation failures, generated replay input row construction from lowered `inputAdapterContract` rows, generated proof-output construction/assertions from `proofPlan.localProofOutputs` and `proofRunnerOutputContract` for the current positive matrix, model-owned generated validator preflights for structured map assignment/add/subtract `mapLedgerWrites` proof-output rows across declared key/value boundary families, generated ABI-derived two-entry `value.mapEntries` ledger snapshot replay preflights across `BYTESTRING`, `INTEGER`, and `DATA` key/value boundary families with typed generated scenario ownership for wrong-domain, short-byte, and bad-range component failures, generated structured-blocked `LEDGER-MAP-LOOKUP` direct-plan/encoder/replay/IrSource evidence guard, generated invalid replay-file reload, generated proof-runner replay-file export/reload, generated normalized positive proof-runner replay determinism, generated direct-comparison replay-file export/reload, generated direct-comparison machine rows, the first public `cabol replay` validator, exact generated invalid source parser/validation/lowerer replay, exact generated map-evidence replay for map ABI contract mutations, forbidden proof-semantic spoofing, membership-miss, omitted selected-key-row, missing selected-key boundary, missing map boundary, missing-snapshot, duplicate-normalized-key, missing-selected-value-boundary, selected-value-boundary-mismatch, selected-value-wrong-domain, and selected-entry-material-mismatch artifacts, exact generated direct-emitter malformed-artifact replay, exact generated map-proof-output duplicate-key proof-output replay, generated duplicate `ENTRY-POINT` and duplicate `ENTRY-POINT ... USING` validation coverage, invalid-profile renderers/replays, direct-emitter artifact guards, and map lookup fail-closed replay evidence exist; broader ABI-driven value/output families, broader generated map read-modify/lookup output scenarios, exact scenario/model/ABI/artifact replay-runner support beyond the current source, map-evidence input-adapter, map-boundary component, direct-emitter artifact, and map-proof-output proof-output families, and shrink integration remain open. | property replay integration | Feed ABI sidecars, proof-plan rows, direct artifacts, source-reference maps, failure phases, and redaction metadata into generated property replay. The remaining gap is broader generated scenario values/output families, map read-modify/lookup output semantics, exact scenario/model/ABI/artifact replay and shrink replay beyond current generated source, map-evidence input-adapter, map-boundary component, direct-emitter artifact, and map-proof-output proof-output exact replays, broader source-name replay/proof-output row projection, broader ABI-derived value/output preflights, generic user-facing artifact validation, and shrink replay integration for the current generated matrix. | Minimized Midnight failures replay from disk with target, backend mode, phase, diagnostic code, source span, ABI artifact, and direct artifact digest. |
| MZK-Q | Partially implemented for current LSP previews, opt-in CLI JSON summaries, manifest/proof-index proof-file discovery, exact-name LSP `officialDirectProofArtifacts` preview parity, family-level `artifactStalenessSummary`, `officialDirectText.mapLookupEvidenceLoweringSummary` projection, and LSP `artifactNavigation` / preview `artifactStatus` parity; finished workflow blocked on official artifact lifecycle | CLI/LSP workflow completion | Finish remaining stale-artifact lifecycle variants, remaining additive official-workflow LSP preview fields, human-readable CLI summaries if needed, and strict target/backend gating for the finished official path. Current LSP previews already expose `midnightPreviewSummary` with ABI/proof/diagnostic/comparison navigation metadata and no-filesystem/no-toolchain status; `--midnight-summary-json` exposes compile/batch/watch artifact navigation plus `officialDirectProofRunnerMachine` paths without changing default CLI output; `proofFileDiscovery` maps managed/official proof file roles from manifests, proof indexes, CLI summaries, and no-write LSP previews; LSP `artifactNavigation` now matches the CLI path vocabulary while preview `artifactStatus` records no-write/no-tool state for the same artifact keys; LSP `officialDirectProofArtifacts` projects planned official artifact rows with no-write/no-scan/no-tool statuses; `artifactStalenessSummary` separates Compact-managed potential stale files, candidate direct digest mismatches, and official direct lifecycle stale files; and `officialDirectText.mapLookupEvidenceLoweringSummary` projects redacted map lookup candidate blockers, proof-boundary flags, and the staged selected-value membership hash assertion fields without promoting map lookup. | A user can locate every required proof artifact from the manifest, proof index, CLI summary, or LSP preview, and editor clients can preview the same ABI/boundary/diagnostic/staleness/map-evidence data without writing official proof artifacts. |
| MZK-R | Final release gate | full-support acceptance gate | Close the release gate only after official `.zkir`, `.bzkir`, keys, source maps, manifest/proof index, ABI validation, proof input validation, private redaction, Compact comparison, property replay, and focused fixtures are all passing. | `STATE.md` records supported source subset, command names, artifact names, known gaps, and verification commands; this checklist is either complete or replaced by a maintenance checklist. |

MZK-G/J/P replay-width note, 2026-07-08: generated official-direct
replay now includes `PURE-IDENTITY-BYTES5-OFFICIAL`, a source-level
`FUNCTION IDENTITY` checked-copy over `OCTET-VECTOR LENGTH 5`. This is
  the first verified identity replay that proves the generated replay,
  proof-output, and production replay-file paths are not implicitly tied to
  `Bytes<32>`. The later map-insert, guarded-delta, selected branch,
  Boolean-binary branch-return, Field-equality branch-return, and static
  vector-length, byte-vector return, uint-vector return success plus
  malformed Uint-vector return input validation, Field-vector
  return success plus malformed Field-vector return input validation,
  Boolean-vector return plus malformed Boolean-vector return input
  validation, byte-vector return plus malformed byte-vector return input
  validation, byte-vector membership plus malformed byte-vector
  membership input validation, uint-vector
  membership, Field-vector membership, byte-vector indexed-read,
  uint-vector indexed-read, Field-vector indexed-read, Boolean-vector
  membership, Boolean-vector indexed-read, malformed Boolean-vector
  indexed-read input validation, malformed byte-vector indexed-read input
  validation, malformed Uint-vector indexed-read input validation, and
  read-only ledger vector replay follow-ups raise the retained
  proof-runner replay directory to 119 wrapper files and 119 raw
  artifacts, 238 exact replay files, all exact
  under production `cabol replay`.

MZK-K/N/P ledger-vector replay note, 2026-07-08:
`verified-ledger-vector-success` and `ledger-vector-count-mismatch` now
cover the rendered `READ-ONLY-LEDGER-VECTOR-GENERATED.read_keys` shape.
The source declares `LEDGER-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS
3 TIMES` in `LEDGER-STORAGE` and returns it directly; replay derives a
redacted `ledgerSnapshots.ledger_keys` row with `Vector<Bytes<32>>`,
`payloadShape: vectorElements`, `occursCount: 3`, and byte element
metadata, then mirrors that vector into the return proof-output. A
two-element snapshot fails in the local input adapter with
`official-proof-runner-replay-vector-count-mismatch:input-adapter:ledgerSnapshots:ledger_keys`.
The generated scenario indices are 76 and 77, but under the default seed
they emit as retained replay files 058 and 059 because the harness rotates
by `(seed + iteration) mod scenario_count`; documentation should name the
scenario IDs instead of assuming file number equals scenario index.

MZK-L/P replay map-insert note, 2026-07-08: generated official-direct
replay now includes `verified-map-insert-success` for the promoted
disclosed `MAP-LEDGER-WRITE` assignment fixture. The replay input is
derived from the `account_key` `inputAdapterContract` row, the fake
proof-runner output derives a single `mapLedgerWrites` row from
`proofPlan.localProofOutputs`, and production replay exact-recognizes
both generated wrapper and raw artifacts. This covers promoted map
assignment inserts only; read-modify map updates and map lookup proofs
remain gated on MZK-K map semantics.

MZK-L/P selected branch replay-ownership note, 2026-07-08: generated
official-direct replay now owns the already-promoted selected
same-target Boolean and exact `Bytes<32>` ledger-write families
alongside the scalar Field branch fixture. The Boolean program renders
`PIC BOOLEAN` `CURRENT-FLAG` / `THEN-FLAG` / `ELSE-FLAG`, the byte
program renders `OCTET-VECTOR LENGTH 32` `CURRENT-KEY` / `THEN-KEY` /
`ELSE-KEY`, both source typed selector/then/else replay payloads from
`Generated_model.scenario.inputs`, and both validate structured
`ledgerWrites` proof-output rows through the same branch proof-output
policy. This is generated replay ownership for existing
`select-exhaustive-same-target-set-if-else-ledger-write-v1` semantics,
not new branch/path promotion semantics.

MZK-P static vector length replay-ownership note, 2026-07-08: generated
official-direct replay now owns `verified-vector-length-success` for
`PURE-VECTOR-LENGTH-OFFICIAL.run`, where `ALLOWED-KEYS PIC X(32) USAGE
IS OCTET-VECTOR OCCURS 3 TIMES` feeds `COMPUTE OUT-LENGTH = LENGTH OF
ALLOWED-KEYS`. The replay input is ABI-derived as
`boundaryKind: vector`, `compactType: Vector<Bytes<32>>`,
`occursCount: 3`, `vectorElementType: Bytes<32>`,
`vectorElementKind: bytes`, and `payloadShape: vectorElements`; the
proof-output row derives the `Uint<64>` value `3` from
`proofPlan.localProofOutputs`; production replay exact-recognizes both
wrapper and raw artifacts. This is generated model/replay ownership for
already-lowered static vector length semantics, not dynamic vector
generation.

MZK-P static vector return replay-ownership note, 2026-07-08: generated
official-direct replay now owns `verified-vector-return-success` for
`PURE-VECTOR-RETURN-OFFICIAL.run`, where `ALLOWED-KEYS PIC X(32) USAGE
IS OCTET-VECTOR OCCURS 3 TIMES` is returned directly with
`GOBACK RETURNING ALLOWED-KEYS`. The replay input is ABI-derived as
`boundaryKind: vector`, `compactType: Vector<Bytes<32>>`,
`occursCount: 3`, `vectorElementType: Bytes<32>`,
`vectorElementKind: bytes`, and `payloadShape: vectorElements`; the
proof-output row derives the returned `vectorElements` payload from
`proofPlan.localProofOutputs`; production replay exact-recognizes both
wrapper and raw artifacts. This is generated model/replay ownership for
the already-lowered static public byte-vector return path, not dynamic
vector generation or non-byte vector replay widening.

MZK-P static uint vector return replay-ownership note, 2026-07-08:
generated official-direct replay now owns
`verified-uint-vector-return-success` for
`PURE-UINT-VECTOR-RETURN-GENERATED.run`, where
`NUMBERS PIC 9 OCCURS 3 TIMES` is returned directly with
`GOBACK RETURNING NUMBERS`. The replay input is ABI-derived as
`boundaryKind: vector`, `compactType: Vector<Uint<64>>`,
`occursCount: 3`, `vectorElementType: Uint<64>`,
`vectorElementKind: uint`, and `payloadShape: vectorElements`; the
proof-output row derives returned integer `vectorElements` from
`proofPlan.localProofOutputs`; generated ABI value validation now checks
numeric vector elements instead of accepting only byte-vector elements;
and production replay exact-recognizes both wrapper and raw artifacts.
This is generated model/replay ownership for the already-lowered static
public `Uint<64>` vector return path, not broad dynamic vector
generation, non-`Uint<64>` numeric vectors, or arithmetic over selected
vector elements.

MZK-P malformed uint vector return replay note, 2026-07-09: generated
proof-runner replay now also owns
`uint-vector-return-count-mismatch`, `uint-vector-return-negative`,
`uint-vector-return-overflow`, and `uint-vector-return-wrong-domain` for
`PURE-UINT-VECTOR-RETURN-GENERATED`. These rows reuse the same
source-level static public `Vector<Uint<64>>` return lane and mutate only
the ABI-derived `entryArguments.numbers` replay payload. Count mismatch
fails at `entryArguments:numbers`; negative and overflowing second
elements fail at `entryArguments:numbers.element2`; and a wrong-domain
second element fails at `entryArguments:numbers.element2` with the
missing-integer diagnostic. The overflowing decimal text
`18446744073709551616` remains redacted in replay artifacts. This is
adapter validation ownership for malformed component rows, not new vector
lowering, arithmetic, or broader numeric vector semantics.

MZK-P static Boolean vector return replay-ownership note, 2026-07-09:
generated official-direct replay now owns
`verified-boolean-vector-return-success` for
`PURE-BOOLEAN-VECTOR-RETURN-GENERATED.run`, where
`FLAGS PIC BOOLEAN OCCURS 3 TIMES` is returned directly with
`GOBACK RETURNING FLAGS`. The replay input is ABI-derived as
`boundaryKind: vector`, `compactType: Vector<Boolean>`,
`occursCount: 3`, `vectorElementType: Boolean`,
`vectorElementKind: boolean`, and `payloadShape: vectorElements`; the
proof-output row derives returned Boolean `vectorElements` from
`proofPlan.localProofOutputs`; and production replay exact-recognizes
both wrapper and raw artifacts. This is generated model/replay ownership
for the already-lowered source-level static public Boolean-vector return
path, not broad dynamic vector generation or new lowering semantics.

MZK-P malformed Boolean vector return replay note, 2026-07-09: generated
official-direct replay now owns `boolean-vector-return-count-mismatch`
and `boolean-vector-return-wrong-domain` for
`PURE-BOOLEAN-VECTOR-RETURN-GENERATED`. These rows reuse the same
generated `FLAGS PIC BOOLEAN OCCURS 3 TIMES` / `GOBACK RETURNING FLAGS`
source shape as the success case and keep replay construction ABI-owned:
a two-element `flags` vector fails at `entryArguments:flags`, while a
bytes-shaped second element fails at `entryArguments:flags.element2` with
the missing-boolean diagnostic. This is adapter validation ownership for
malformed component rows, not new vector lowering or broader Boolean
vector semantics.

MZK-P static vector membership replay-ownership note, 2026-07-08:
generated official-direct replay now owns `verified-vector-includes-success`
for `PURE-VECTOR-INCLUDES-OFFICIAL.run`, where `ALLOWED-KEYS PIC X(32)
USAGE IS OCTET-VECTOR OCCURS 3 TIMES` and public `ACCOUNT-KEY PIC X(32)
USAGE IS OCTET-VECTOR` feed `IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY`.
Parser/lowerer assertions bind the source condition to
`allowed_keys.includes(account_key)`. The replay input uses typed
scenario-owned `allowed_keys` vector elements plus `account_key`; the
ABI rows include `boundaryKind: vector`,
`compactType: Vector<Bytes<32>>`, `occursCount: 3`,
`vectorElementType: Bytes<32>`, `vectorElementKind: bytes`, and the
separate exact `Bytes<32>` needle row; the proof-output row derives the
Boolean membership result from `proofPlan.localProofOutputs`;
production replay exact-recognizes both wrapper and raw artifacts. This
is generated model/replay ownership for already-lowered static vector
membership semantics, not dynamic vector generation.

MZK-P malformed static byte-vector membership replay-ownership note,
2026-07-09: generated official-direct replay now also owns five
`PURE-VECTOR-INCLUDES-OFFICIAL.run` input-adapter failure cases:
`vector-includes-count-mismatch`,
`vector-includes-short-element`,
`vector-includes-element-wrong-domain`,
`vector-includes-needle-short`, and
`vector-includes-needle-wrong-domain`. They preserve the ABI rows for
`allowed_keys : Vector<Bytes<32>>` and `account_key : Bytes<32>`, reject
the vector count mismatch at `entryArguments:allowed_keys`, reject
wrong-width and wrong-domain vector elements at
`entryArguments:allowed_keys.element2`, and reject wrong-width or
wrong-domain scalar needles at `entryArguments:account_key`. The
wrong-domain needle case records the malformed replay payload shape as
`integer` while keeping the declared ABI boundary as exact `Bytes<32>`.
This is static byte-vector membership replay validation only; it does
not claim dynamic vector generation or broad malformed vector coverage.

MZK-P static uint vector membership replay-ownership note, 2026-07-08:
generated official-direct replay now owns
`verified-uint-vector-includes-success` for the already-lowered
`Vector<Uint<64>>.includes(Uint<64>)` source shape. The model renders
`NUMBERS PIC 9 OCCURS 3 TIMES`, public `NEEDLE PIC 9`, and
`IF NUMBERS CONTAINS NEEDLE` with Boolean `GOBACK RETURNING` arms.
Parser/lowerer assertions derive the expected lowered condition from the
model arguments and bind it to `numbers.includes(needle)`. Replay input
uses typed scenario-owned `numbers = [7, 8, 9]` vector elements plus
`needle = 8`; ABI rows include `boundaryKind: vector`,
`compactType: Vector<Uint<64>>`, `occursCount: 3`,
`vectorElementType: Uint<64>`, `vectorElementKind: uint`, and the
separate `Uint<64>` needle row. The proof-output row derives the Boolean
membership result from `proofPlan.localProofOutputs`, and production
replay exact-recognizes both wrapper and raw artifacts for
`PURE-UINT-VECTOR-INCLUDES-GENERATED`. This is generated
model/replay ownership for an already-supported static numeric vector
membership lowering path, not broad dynamic vector generation.

MZK-P static Boolean vector membership replay-ownership note, 2026-07-08:
generated official-direct replay now owns
`verified-boolean-vector-includes-success` for the already-lowered
source-level `PIC BOOLEAN OCCURS` `Vector<Boolean>.includes(Boolean)`
shape. The model renders `FLAGS PIC BOOLEAN OCCURS 3 TIMES`, public
`NEEDLE PIC BOOLEAN`, and `IF FLAGS CONTAINS NEEDLE` with Boolean
`GOBACK RETURNING` arms. Parser/lowerer assertions bind the source
condition to `flags.includes(needle)`. Replay input uses typed
scenario-owned `flags = [true, false, true]` vector elements plus
`needle = true`; ABI rows include `boundaryKind: vector`,
`compactType: Vector<Boolean>`, `occursCount: 3`,
`vectorElementType: Boolean`, `vectorElementKind: boolean`, and the
separate Boolean needle row. The proof-output row derives the Boolean
membership result from `proofPlan.localProofOutputs`, and production
replay exact-recognizes both wrapper and raw artifacts for
`PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED`. This is generated
model/replay ownership for an already-supported static Boolean vector
membership lowering path, not broad dynamic vector generation or new
compiler semantics.

MZK-P malformed Boolean vector membership replay-validation note,
2026-07-09: generated official-direct replay now also owns
`boolean-vector-includes-count-mismatch`,
`boolean-vector-includes-element-wrong-domain`, and
`boolean-vector-includes-needle-wrong-domain` for
`PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED.run`. The input adapter rejects
a two-element `flags` vector with
`official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:flags`,
a bytes-shaped `flags.element2` with
`official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flags.element2`,
and an integer-shaped scalar `needle` with
`official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:needle`.
All three stop before proof-runner invocation, emit one machine
diagnostic at the exact `entryArguments` row location, retain redacted
ABI-derived `flags : Vector<Boolean>` and `needle : Boolean` replay
rows, and exact-recognize both wrapper and raw production replay
artifacts. The malformed scalar needle case deliberately preserves the
declared Boolean row while recording the malformed replay payload shape
as `integer`.

MZK-P static vector indexed-read replay-ownership note, 2026-07-08:
generated official-direct replay now owns `verified-vector-index-success`
for `PURE-VECTOR-INDEX-OFFICIAL.run`, where `ALLOWED-KEYS PIC X(32)
USAGE IS OCTET-VECTOR OCCURS 3 TIMES` and public `INPUT-IDX PIC 9` feed
`MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY`. The replay input uses
typed scenario-owned `allowed_keys` vector elements plus `input_idx=2`;
the ABI rows include `boundaryKind: vector`,
`compactType: Vector<Bytes<32>>`, `occursCount: 3`,
`vectorElementType: Bytes<32>`, `vectorElementKind: bytes`, and the
separate `Uint<64>` index row; the proof-output row derives the second
`Bytes<32>` element
`202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f`
from `proofPlan.localProofOutputs`; production replay exact-recognizes
both wrapper and raw artifacts. This is generated model/replay ownership
for already-lowered static vector indexed-read semantics, not dynamic
vector generation.

MZK-P static uint vector indexed-read replay-ownership note, 2026-07-08:
generated official-direct replay now owns
`verified-uint-vector-index-success` for
`PURE-UINT-VECTOR-INDEX-GENERATED.run`, where
`NUMBERS PIC 9 OCCURS 3 TIMES` and public `INPUT-IDX PIC 9` feed
`MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER`. The replay input uses
typed scenario-owned `numbers = [7, 8, 9]` vector elements plus
`input_idx=2`; the ABI rows include `boundaryKind: vector`,
`compactType: Vector<Uint<64>>`, `occursCount: 3`,
`vectorElementType: Uint<64>`, `vectorElementKind: uint`, and the
separate `Uint<64>` index row; the proof-output row derives the selected
`Uint<64>` element `8` from `proofPlan.localProofOutputs`; production
replay exact-recognizes both wrapper and raw artifacts. This is generated
model/replay ownership for already-lowered static numeric vector
indexed-read semantics, not dynamic vector generation.

MZK-P malformed Uint vector indexed-read replay-validation note,
2026-07-10: generated official-direct replay now also owns
`uint-vector-index-count-mismatch`, `uint-vector-index-negative`,
`uint-vector-index-overflow`, `uint-vector-index-wrong-domain`,
`uint-vector-index-index-negative`, and
`uint-vector-index-index-wrong-domain` for
`PURE-UINT-VECTOR-INDEX-GENERATED.run`. The replay input derives
`numbers : Vector<Uint<64>>` and `input_idx : Uint<64>` from the
lowered `inputAdapterContract`; a two-element `numbers` vector fails as
`official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:numbers`;
negative and overflowing second elements fail as
`official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:numbers.element2`;
a bytes-shaped second element fails as
`official-proof-runner-replay-missing-integer:input-adapter:entryArguments:numbers.element2`;
a negative `input_idx` fails as
`official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:input_idx`;
and a Boolean-shaped `input_idx` fails as
`official-proof-runner-replay-missing-integer:input-adapter:entryArguments:input_idx`.
Production replay exact-recognizes wrapper and raw artifacts for all six
failures. Out-of-bounds positive indices remain circuit-guard semantics
rather than replay-input validation.

MZK-P static Boolean vector indexed-read replay-ownership note, 2026-07-08:
generated official-direct replay now owns
`verified-boolean-vector-index-success` for the already-lowered
source-level `PIC BOOLEAN OCCURS` `Vector<Boolean>[Uint<64>]` shape.
The model renders `FLAGS PIC BOOLEAN OCCURS 3 TIMES`, public
`INPUT-IDX PIC 9`, local `SELECTED-FLAG PIC BOOLEAN`,
`MOVE FLAGS(INPUT-IDX) TO SELECTED-FLAG`, and
`GOBACK RETURNING SELECTED-FLAG`. Replay input uses typed
scenario-owned `flags = [true, false, true]` vector elements plus
`input_idx=1`; ABI rows include `boundaryKind: vector`,
`compactType: Vector<Boolean>`, `occursCount: 3`,
`vectorElementType: Boolean`, `vectorElementKind: boolean`, and the
separate `Uint<64>` index row. The proof-output row derives the Boolean
return from `proofPlan.localProofOutputs`, and production replay
exact-recognizes both wrapper and raw artifacts for
`PURE-BOOLEAN-VECTOR-INDEX-GENERATED`. This is generated model/replay
ownership for an already-supported static Boolean vector indexed-read
lowering path, not broad dynamic vector generation or new compiler
semantics.

MZK-P malformed Boolean vector indexed-read replay-validation note,
2026-07-09: generated official-direct replay now also owns
`boolean-vector-index-count-mismatch`,
`boolean-vector-index-element-wrong-domain`,
`boolean-vector-index-index-negative`, and
`boolean-vector-index-index-wrong-domain` for
`PURE-BOOLEAN-VECTOR-INDEX-GENERATED.run`. The input adapter rejects a
two-element `flags` vector with
`official-proof-runner-replay-vector-count-mismatch:input-adapter:entryArguments:flags`,
a bytes-shaped `flags.element2` with
`official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flags.element2`,
a negative scalar `input_idx` with
`official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:input_idx`,
and a Boolean-shaped `input_idx` with
`official-proof-runner-replay-missing-integer:input-adapter:entryArguments:input_idx`.
All four stop before proof-runner invocation, emit one machine diagnostic
at the exact `entryArguments` row location, retain redacted ABI-derived
`flags : Vector<Boolean>` and `input_idx : Uint<64>` replay rows, and
exact-recognize both wrapper and raw production replay artifacts. This is
malformed entry-argument validation for one static Boolean indexed-read
lane; out-of-bounds positive indices remain circuit-guard semantics, not
fake-runner replay-input validation.

MZK-P static Field vector replay-ownership note, 2026-07-08:
generated official-direct replay now owns
`verified-field-vector-return-success`,
`verified-field-vector-includes-success`, and
`verified-field-vector-index-success` for the already-lowered static
public `Vector<Field>` return, membership, and indexed-read lanes. The
models render `FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS
3 TIMES`, scalar Field `NEEDLE` where membership needs it, public
`INPUT-IDX PIC 9` where indexed read needs it, and local
`SELECTED-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X` for the indexed
output. Replay input uses typed scenario-owned Field decimal integer
payloads `[7, 8, 9]`, scalar Field needle `8`, and `input_idx=2`;
ABI rows pin `Vector<Field>` / `vectorElements`, `occursCount: 3`,
`vectorElementType: Field`, `vectorElementKind: field`, and the
separate scalar Field or `Uint<64>` rows. Proof-output rows derive the
returned vector, Boolean membership result, and selected Field return
`8` from `proofPlan.localProofOutputs`, and production replay
exact-recognizes wrapper/raw artifacts for
`PURE-FIELD-VECTOR-RETURN-GENERATED`,
`PURE-FIELD-VECTOR-INCLUDES-GENERATED`, and
`PURE-FIELD-VECTOR-INDEX-GENERATED`. This is generated model/replay
ownership for already-supported static Field vector lowering paths, not
dynamic vector generation or broader Field/Data vector scalarization.

MZK-P malformed Field vector return replay note, 2026-07-09: generated
proof-runner replay now also owns
`field-vector-return-count-mismatch`,
`field-vector-return-over-modulus`, and
`field-vector-return-wrong-domain` for
`PURE-FIELD-VECTOR-RETURN-GENERATED`. These rows reuse the same
source-level static public `Vector<Field>` return lane and mutate only the
ABI-derived `entryArguments.field_values` replay payload. Count mismatch
fails at `entryArguments:field_values`; an over-modulus second scalar
fails at `entryArguments:field_values.element2`; and a wrong-domain
second element fails at `entryArguments:field_values.element2` with the
missing-integer diagnostic. The raw scalar payload remains redacted in
replay artifacts. This is adapter validation ownership for malformed
component rows, not new vector lowering or broader Field/Data vector
scalarization.

MZK-P malformed byte-vector return replay note, 2026-07-09: generated
proof-runner replay now also owns `vector-return-count-mismatch`,
`vector-return-short-element`, and `vector-return-wrong-domain` for
`PURE-VECTOR-RETURN-OFFICIAL`. These rows reuse the same source-level
static public `Vector<Bytes<32>>` return lane and mutate only the
ABI-derived `entryArguments.allowed_keys` replay payload. Count mismatch
fails at `entryArguments:allowed_keys`; a short second element fails at
`entryArguments:allowed_keys.element2` with the exact-width diagnostic;
and an integer-shaped second element fails at
`entryArguments:allowed_keys.element2` with the missing-bytes-hex
diagnostic. Replay artifacts remain redacted, and production replay
exact-recognizes both wrapper and raw artifacts for the success and all
three malformed generated scenario markers. This is adapter validation
ownership for malformed byte-vector component rows, not broader vector
generation or dynamic vector lowering.

MZK-P replay validator note, 2026-07-07: production `cabol replay`
exact-recognizes generated raw proof-runner artifacts for the then-current
113-scenario matrix when the raw artifact is self-consistent and its
`propertyReplay.scenario` marker matches the known scenario
expectation. Legacy raw artifacts without the generated scenario marker
still fall back to shape-only matching and can remain generic when
redaction leaves duplicate shapes. Tampered generated wrapper/raw
scenario markers are invalid replay artifacts, not valid generic
replays. This is still artifact validation against known generated raw
shapes, not the broader
scenario/model/ABI/shrink replay runner.

MZK-P map proof-output replay note, 2026-07-07: production
`cabol replay` now exact-checks generated invalid
`payloadKind: "map-proof-output"` artifacts by rebuilding the
`LEDGER-MAP-PROOF-OUTPUT` source, regenerated ABI, proof-runner output
contract, and proof-output JSON, then rerunning
`proof_output_validation_json`. The exact replay matrix now covers
missing `mapLedgerWrites`, missing map write row, missing/duplicate
`writeEventId`, missing key, missing value, numeric value payload, and
duplicate normalized key. Older MZK-P shorthand that says exact replay is
limited to source and map-evidence input-adapter families should now be
read as source, map-evidence input-adapter, map-boundary component,
direct-emitter, and map-proof-output proof-output replay. Broader
scenario/model/ABI/shrink replay remains open.

MZK-P map lookup fail-closed replay note, 2026-07-08: production
`cabol replay` now exact-checks that generated
`payloadKind: "map-lookup-fail-closed"` artifacts cannot claim the new
read-only map lookup adapter-complete status. Exact replay reruns the
adapter validation from persisted metadata, requires
`readOnlyLookupEvidenceComplete: false` and
`adapter-read-only-map-lookup-evidence-incomplete` for map-evidence
failure rows, and rejects any
`adapter-read-only-map-lookup-evidence-complete` status in fail-closed
artifacts. The current matrix also exact-checks
`selected-key-unfingerprintable`, `missing-map-value`,
`malformed-membership-proof-contract`, and
`malformed-selected-value-membership-binding-contract`: all fail in
`input-adapter`,
keep payloads redacted, and prevent incomplete proof-boundary evidence
from being reported as official map membership semantics. This is replay
hardening only; it does not promote map lookup or lower official map
membership semantics.

MZK-P direct-emitter replay note, 2026-07-07: production
`cabol replay` now exact-checks generated invalid
`payloadKind: "direct-emitter"` artifacts by rerunning the official-direct
emitter over the persisted encoder input, comparing the expected
blocked status, validation status, issue reasons, encoder-input digest,
and artifact-json machine diagnostic row. For the current `--count 56`
that slice's generated invalid replay corpus kept the file count at 108
and raised production exact replay to 71 files, leaving 37 generic files.
The map proof-output breadth follow-up raised that count-56 generated
invalid corpus to 115 supported/valid files, 78 exact replays, and 37
generic replays; the selected-value wrong-domain map fail-closed slice
raises the current corpus to 116 supported/valid files, 79 exact
replays, and 37 generic replays; the selected-entry material mismatch
fail-closed slice raises it to 117 supported/valid files, 80 exact
replays, and 37 generic replays; the missing-map-value plus malformed
membership-proof-contract fail-closed slice raises it to 119
supported/valid files, 82 exact replays, and 37 generic replays; the
selected-key-unfingerprintable fail-closed slice raises it to 120
supported/valid files, 83 exact replays, and 37 generic replays. This is
replay hardening only; it does not promote new direct-emitter or map
semantics.

MZK-P direct-comparison matrix note, 2026-07-07: older inline text that
summarizes the generated direct-comparison property as three scalar
outcomes should now be read as the nine-case disclosed-write matrix:
scalar `set_value/current_value`, exact `Bytes<32>` `set_key/ledger_key`,
and scalar Field `set_field/current_field`, each under missing managed
proof reference, Compact-managed byte mismatch, and copied byte match.
Generated replay output writes nine wrappers plus nine raw
`contract.direct-zkir-comparison.json` artifacts; production
`cabol replay` exact-recognizes all of them by checking either the
wrapper scenario or the raw circuit compact name plus the
state/result/provenance/count contract. This is still fake
Compact-managed comparison plumbing and does not close the independent
real-Compact semantic comparison gate.

2026-07-06/2026-07-07 generated replay addendum: the MZK-J and MZK-P
status rows now include generated identity replay successes,
ABI-derived boundary failures, and straight-line runtime delimiter and
pointer `STRING`/`UNSTRING` successes in the active matrix even where older
inline list text is not exhaustive: `verified-byte-identity-success`
compiles generated
`PURE-IDENTITY-OFFICIAL` source with exact `Bytes<32>` public input replay,
`byte-identity-short-input` rejects the same generated source with a
31-byte replay payload, `verified-uint64-identity-success` compiles
generated `PURE-IDENTITY-UINT-OFFICIAL` source with `Uint<64>` public input
replay, and `uint64-identity-negative` / `uint64-identity-overflow` reject
the same generated source at the unsigned range boundary;
`verified-field-identity-success`, `field-identity-over-modulus`, and
`field-identity-wrong-domain` now use generated `FIELD-IDENTITY-OFFICIAL`
source plus typed `Scenario_field_integer_text` or wrong-domain byte-vector
scenario values; and `verified-boolean-identity-success`,
`verified-boolean-identity-false-success`, and
`boolean-identity-wrong-domain` now use generated
`BOOLEAN-IDENTITY-OFFICIAL` source plus typed `Scenario_boolean` or
  wrong-domain integer scenario values. The deterministic
  generated replay-schema cycle is now 108 scenarios and includes
`witness-hash-short-return`, which rejects a 31-byte
`witnessReturns/get_local_witness` payload in local `proof-setup`, and
`verified-field-constant-success`, which promotes a zero-input scalar
Field declaration-initializer return from generated source, plus
`verified-string-fixed-byte-concat-success`, which promotes generated
source-level `STRING PART-A DELIMITED BY SIZE PART-B DELIMITED BY SIZE
INTO JOINED` through ABI-derived two-row entry replay and a `Bytes<5>`
return proof-output, `verified-constant-bytes-concat-success`, which
promotes zero-input local `PART-A VALUE "AB"` / `PART-B VALUE "CDE"`
concatenation in `PURE-CONSTANT-CONCAT-OFFICIAL.join_values`, and
`verified-fixed-byte-length-success`, which
promotes generated source-level `LENGTH OF SOURCE-VALUE` over
`OCTET-VECTOR LENGTH 32` through ABI-derived exact `Bytes<32>` entry
replay and a `Uint<64>` return proof-output of `32`,
`verified-vector-length-success`, which promotes generated source-level
`LENGTH OF ALLOWED-KEYS` over `Vector<Bytes<32>>` /
`OCCURS 3 TIMES` through an ABI-derived `vectorElements` entry replay
and a `Uint<64>` return proof-output of `3`, and
`verified-vector-return-success`, which promotes generated source-level
`GOBACK RETURNING ALLOWED-KEYS` over `Vector<Bytes<32>>` /
`OCCURS 3 TIMES` through an ABI-derived `vectorElements` entry replay
and a returned `vectorElements` proof-output, and
`vector-return-count-mismatch`, `vector-return-short-element`, and
`vector-return-wrong-domain`, which reuse the same generated
`Vector<Bytes<32>>` return contract and fail before runner invocation on
malformed `entryArguments.allowed_keys` count, byte width, or
element-domain payloads, and
`verified-uint-vector-return-success`, which promotes generated
source-level `GOBACK RETURNING NUMBERS` over `Vector<Uint<64>>` /
`OCCURS 3 TIMES` through an ABI-derived integer `vectorElements` entry
replay and a returned `vectorElements` proof-output, and
`uint-vector-return-count-mismatch`, `uint-vector-return-negative`,
`uint-vector-return-overflow`, and
`uint-vector-return-wrong-domain`, which reuse the same generated
`Vector<Uint<64>>` return contract and fail before runner invocation on
malformed `entryArguments.numbers` count, range, or element-domain
payloads, and
`verified-vector-includes-success`, which promotes generated source-level
`IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY` over `Vector<Bytes<32>>` /
`OCCURS 3 TIMES` plus an exact public `Bytes<32>` needle through
ABI-derived `vectorElements` and `account_key` entry replay,
`wire.expr.includes-call`, `includes-call-output`, and a Boolean return
proof-output, and
`verified-vector-index-success`, which promotes generated source-level
`MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY` over
`Vector<Bytes<32>>` / `OCCURS 3 TIMES` plus public `Uint<64>` index
through ABI-derived `vectorElements` and `input_idx` entry replay,
`wire.expr.index-access`, `index-access-output`, and a `Bytes<32>`
return proof-output of the selected second element, plus
`vector-index-count-mismatch`, `vector-index-short-element`,
`vector-index-element-wrong-domain`, `vector-index-index-negative`, and
`vector-index-index-wrong-domain`, which reuse that byte-vector
indexed-read contract and fail before runner invocation on malformed
`entryArguments.allowed_keys` count, byte width, or element-domain
payloads, and malformed `entryArguments.input_idx` range or domain
payloads, and
`verified-uint-vector-index-success`, which promotes generated
source-level `MOVE NUMBERS(INPUT-IDX) TO SELECTED-NUMBER` over
`Vector<Uint<64>>` / `OCCURS 3 TIMES` plus public `Uint<64>` index
through ABI-derived integer `vectorElements` and `input_idx` entry
replay, `wire.expr.index-access`, `index-access-output`, and a
`Uint<64>` return proof-output of `8`, and
`verified-field-vector-return-success`, which promotes generated
source-level `GOBACK RETURNING FIELD-VALUES` over `Vector<Field>` /
`OCCURS 3 TIMES` through ABI-derived Field integer `vectorElements`
entry replay and returned `vectorElements` proof-output, and
`field-vector-return-count-mismatch`,
`field-vector-return-over-modulus`, and
`field-vector-return-wrong-domain`, which reuse the same generated
`Vector<Field>` return contract and fail before runner invocation on
malformed `entryArguments.field_values` count, range, or element-domain
payloads, and
`verified-boolean-vector-return-success`, which promotes generated
source-level `GOBACK RETURNING FLAGS` over `Vector<Boolean>` /
`OCCURS 3 TIMES` through ABI-derived Boolean `vectorElements` entry
replay and returned `vectorElements` proof-output, and
`verified-field-vector-includes-success`, which promotes generated
source-level `IF FIELD-VALUES CONTAINS NEEDLE` over `Vector<Field>` /
`OCCURS 3 TIMES` plus scalar Field needle replay, `wire.expr.includes-call`,
`includes-call-output`, and Boolean return proof-output, and
`verified-boolean-vector-includes-success`, which promotes generated
source-level `IF FLAGS CONTAINS NEEDLE` over `Vector<Boolean>` /
`OCCURS 3 TIMES` plus scalar Boolean needle replay, and
`boolean-vector-includes-count-mismatch`,
`boolean-vector-includes-element-wrong-domain`, and
`boolean-vector-includes-needle-wrong-domain`, which reuse the same
generated `Vector<Boolean>` membership contract and fail before runner
invocation on malformed `entryArguments.flags` count,
`entryArguments.flags.element2` domain, or `entryArguments.needle`
domain payloads, and
`verified-field-vector-index-success`, which promotes generated
source-level `MOVE FIELD-VALUES(INPUT-IDX) TO SELECTED-FIELD` over
`Vector<Field>` / `OCCURS 3 TIMES` plus public `Uint<64>` index
through ABI-derived Field integer `vectorElements` and `input_idx`
entry replay, `wire.expr.index-access`, `index-access-output`, and a
Field return proof-output of `8`, and
`verified-boolean-vector-index-success`, which promotes generated
source-level `MOVE FLAGS(INPUT-IDX) TO SELECTED-FLAG` over
`Vector<Boolean>` / `OCCURS 3 TIMES` plus public `Uint<64>` index
through ABI-derived Boolean `vectorElements` and `input_idx` entry
replay, `wire.expr.index-access`, `index-access-output`, and a Boolean
return proof-output of `true`, and
`verified-fixed-byte-slice-success`, which promotes generated source-level
`MOVE FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE) TO TAIL-VALUE` through
ABI-derived exact `Bytes<32>` entry replay, `wire.expr.slice`,
`slice-output`, and a `Bytes<31>` tail return proof-output, and
`verified-fixed-byte-index-success`, which promotes generated source-level
`MOVE SOURCE-BYTES(INPUT-IDX) TO SELECTED-BYTE` through ABI-derived
`Bytes<5>` plus `Uint<64>` entry replay, `wire.expr.index-access`,
`index-access-output`, and a `Bytes<1>` return proof-output, and
`verified-inspect-replacing-success`,
`verified-inspect-replacing-first-success`, and
`verified-inspect-replacing-leading-success`, which promote generated
source-level `INSPECT TEXT-DATA REPLACING ALL/FIRST/LEADING SEARCH-BYTE
BY REPLACEMENT-BYTE` through three ABI-derived public byte-vector entry
rows, fixed byte `test_eq` / `cond_select` / `copy` lowering, and
`Bytes<5>` return proof-output rows, and
`verified-inspect-tallying-success`, which promotes generated
source-level `INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE`
through two ABI-derived public byte-vector entry rows, bounded
`test_eq` / `cond_select` counter increment lowering, and a `Uint<64>`
return proof-output row with value `3`, and
`verified-uint64-guarded-increment-success`, which promotes generated
`PURE-GUARDED-UINT-INCREMENT-OFFICIAL.run` through the public
`idx : Uint<64>` replay row with value `2`, an `IDX-RANGE` guard, bounded
increment lowering, and a `Uint<64>` return proof-output row with value
`3`, and
`verified-uint64-guarded-decrement-success`, which promotes generated
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL.run` through the public
`idx : Uint<64>` replay row with value `2`, an `IDX-RANGE` guard, bounded
decrement lowering, and a `Uint<64>` return proof-output row with value
`1`, and
`verified-unit-exit-success` and `verified-unit-goback-success`, which
promote generated `PURE-UNIT-EXIT-OFFICIAL.run` and
`PURE-UNIT-GOBACK-OFFICIAL.run` through zero-input unit-return paths with no
replay input rows and no proof output rows, plus
`verified-runtime-string-delimiter-success`, which renders runtime
`STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED`, validates one
public `Bytes<1>` delimiter replay input, asserts the fixed delimiter
position, and returns a `Bytes<2>` prefix, and
`verified-runtime-unstring-delimiter-success`, which renders runtime
`UNSTRING SOURCE-VALUE DELIMITED BY DELIM INTO LEFT-PART RIGHT-PART`
followed by fixed-byte reconstruction, validates public `Bytes<5>`
source and `Bytes<1>` delimiter replay inputs, asserts the delimiter
split, and returns reconstructed `Bytes<4>`.
This does not change the policy for broader runtime/nonconstant
`Uint<64>` arithmetic, which remains fail-closed outside the explicit
guard-pinned small positive literal-delta exceptions until overflow/range
semantics are pinned.

2026-07-06 replay determinism addendum: the generated-property
executable now exposes opt-in
`midnight-proof-runner-replay-determinism`. It reruns the positive
`midnight-proof-runner-replay-schema` matrix twice with the same
configuration, writes separate replay directories, and compares
normalized wrapper/raw replay JSON snapshots. The normalizer redacts
generated temp paths, command/path strings, and path-derived digest
fields, so this checks stable generated replay intent without pretending
that current proof-tool working directories or artifact digests are
path-independent. The property is intentionally not included in the
default `all` set because it duplicates the expensive replay-schema
matrix.

2026-07-07 MZK-O `INSPECT TALLYING` promotion addendum: source-level
fixed-byte `INSPECT ... TALLYING` over public bytes now promotes through
official IrSource for the narrow straight-line shape. The writer tracks
the local counter range, emits finite byte equality tests and
`cond_select`-based `Uint<64>` `+ 1` increments, rejects overflow outside
the bounded range, and keeps generic runtime `Uint<64>` arithmetic
blocked outside the later guard-pinned small positive literal-delta
exceptions with
`official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:*`.
Dynamic-loop tallying still keeps
`official-irsource-source-dynamic-inspect-tallying-not-lowered`.

2026-07-08 MZK-G/O guarded uint literal-delta addendum: the direct
official IrSource emitter now generalizes the prior guard-pinned
`Uint<64> + 1` / `Uint<64> - 1` source support to exact positive literal
deltas under the same finite public range cap. Focused source tests cover
`IDX + 2`, reversed `2 + IDX`, and `IDX - 2`, proving parser/lowerer
range refinement and emitter lowering cooperate for both operand orders
without enabling generic runtime arithmetic. The emitted value remains a
finite `test_eq` / `cond_select` mux over the guarded range; wide guarded
ranges and unguarded arithmetic still fail closed under
`official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:*`.
Generated proof-runner replay ownership still covers only the current
`+1` and `-1` scenarios until a later PBT-H/PBT-J slice adds model-owned
delta replay cases.

2026-07-07 MZK-G/O runtime delimiter promotion addendum:
straight-line fixed-width delimiter-only `STRING` and `UNSTRING` source
shapes now have verified official-direct replay promotion. The direct
IrSource writer records fixed byte constants for constant wires,
reference copies, and byte bindings, so a later slice that cuts across
canonical chunk boundaries can still emit constant `slice-output`
bindings rather than failing with
`official-irsource-slice-field-alignment-unsupported`. Runtime
`STRING SOURCE-VALUE DELIMITED BY DELIM` lowers to a public delimiter
input, constant delimiter-byte assertion, constant prefix slice, and
fixed `Bytes<N>` return. Runtime `UNSTRING SOURCE-VALUE DELIMITED BY
DELIM` over public bytes lowers by byte-splitting the source input,
asserting the delimiter position, emitting fixed split slices, and
reconstructing the returned bytes with `bytes-concat-output`. Focused
tests assert official IrSource readiness, expected input counts and
field widths, absence of the old delimiter blockers, generated
`.bzkir`/proof artifacts under the fake verified proof-runner lifecycle,
and proof-runner output validation. The generated model, renderer,
parser/lowerer intent guard, replay-schema property, and replay
  determinism property now own those same two delimiter-only scenarios in
  the 119-scenario matrix, so this is no longer only focused
backend coverage. The matrix now also includes
`verified-runtime-string-pointer-success` and
`verified-runtime-unstring-pointer-success` for straight-line
`STRING ... WITH POINTER` and `UNSTRING ... WITH POINTER` official
IrSource readiness. Production `cabol replay` now exact-recognizes the
unambiguous raw proof-runner artifacts for generated source-level
`INSPECT ... TALLYING`, those four runtime delimiter/pointer
contracts, `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`,
`PURE-GUARDED-UINT-DECREMENT-OFFICIAL`, and
`PURE-CONSTANT-CONCAT-OFFICIAL`, plus
`BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`,
`BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`, and
`MAP-LEDGER-WRITE`, `PURE-BOOLEAN-BINARY-OFFICIAL`,
`PURE-FIELD-EQUALITY-OFFICIAL`, `PURE-VECTOR-LENGTH-OFFICIAL`,
`PURE-VECTOR-RETURN-OFFICIAL` with one success plus three malformed
input-adapter variants, `PURE-UINT-VECTOR-RETURN-GENERATED`
with one success plus four malformed input-adapter variants,
`PURE-FIELD-VECTOR-RETURN-GENERATED` with one success plus three
malformed input-adapter variants,
`PURE-BOOLEAN-VECTOR-RETURN-GENERATED` with one success plus two
malformed input-adapter variants,
`PURE-VECTOR-INCLUDES-OFFICIAL` including its success and malformed
generated scenario markers,
`PURE-UINT-VECTOR-INCLUDES-GENERATED`,
`PURE-FIELD-VECTOR-INCLUDES-GENERATED`,
`PURE-BOOLEAN-VECTOR-INCLUDES-GENERATED` with one success plus three
malformed input-adapter variants,
`PURE-VECTOR-INDEX-OFFICIAL` with one success plus five malformed
input-adapter variants, `PURE-UINT-VECTOR-INDEX-GENERATED` with one
success plus six malformed input-adapter variants,
`PURE-FIELD-VECTOR-INDEX-GENERATED`,
`PURE-BOOLEAN-VECTOR-INDEX-GENERATED` with one success plus four
malformed input-adapter variants, and
`READ-ONLY-LEDGER-VECTOR-GENERATED`; the
119-scenario proof-runner replay-file pass reports 238 supported
files, 238 exact replays, and
zero generic raw shapes for
generated replay files. Dynamic-loop
delimiter/pointer forms keep their dynamic source-shape blockers.

2026-07-04 MZK-G/H/I/J addendum: the first remaining scalar
comparison-spelling branch-return fixture is now part of the promoted
official-direct replay subset. The source-level fixture uses COBOL
`IS NOT GREATER THAN`, `IS NOT LESS THAN`, and `IS NOT EQUAL TO` guards,
emits `less-or-equal`, `greater-or-equal`, and `not-equal` typed binary
rows, lowers them through `less_than`, `test_eq`, `not`, and
`cond_select`, and promotes only after verified proof-runner replay under
the selected fake-runner contract harness. Arithmetic, maps, and broader
branch mutation remain outside this claim.

Hard gates:

- `officialZkir: true` is forbidden until CABOL has validated and
  promoted official `.zkir` for the selected supported subset and the
  success mode's required proof artifacts, replay, verifier, and verified
  runner/tool contract checks have passed.
- `rawZkirEmitted: true` is forbidden for candidate `.zkir.candidate`,
  experimental raw handoff, or any path that skipped official serializer
  validation.
- A success manifest for official proof mode is forbidden unless every
  required `.zkir`, `.bzkir`, prover key, verifier key, source map,
  digest, and tool-version row required by that mode is present,
  non-empty, current, and trusted for the current compile.
- `compact-managed-zkir` remains the default production-like backend
  until the official direct path has proof artifacts, validation, and
  comparison evidence for the selected subset.
- Old discussion spellings remain negative fixtures: no hash `CALL`, no
  implicit-output witness `USING`, no reversed `DISCLOSE target FROM
  source`, no `PLUTUS-UPLC-V3` alias, no byte/scalar conflation, and no
  classic COBOL truncation at Midnight boundaries.

### Execution Board

Use this board as the step-by-step TODO list for the remaining
Midnight/ZKIR work. The phase sections below are the full specification;
this board is the execution plan with dependencies, concrete
touchpoints, and acceptance checks.

MZK-00: Baseline guard for every slice.

- Depends on: nothing.
- Touchpoints: `src/midnight/*`, `test/test_midnight.exe`,
  `test/lsp/test_compile_helper.ml`,
  `test/property/test_compiler_properties.ml`,
  `test/property/test_generated_properties.ml`.
- Work:
  keep the existing Compact-managed Midnight backend, experimental
  direct handoff files, Cardano backend, source maps, and LSP previews
  green after each change. Do not let experimental direct artifacts
  claim official status.
- Done when:
  `dune exec test/test_midnight.exe`,
  `dune exec test/lsp/test_compile_helper.exe`,
  `dune exec test/property/test_compiler_properties.exe`,
  `dune exec test/property/test_generated_properties.exe`,
  `dune build @all`, and `git diff --check` pass for the slice, or the
  slice explicitly records why a broader test is deferred.

MZK-01: Surface the standalone ABI everywhere tooling needs it.

- Depends on: MZK-00 and the existing `contract.midnight-abi.json`
  writer.
- Touchpoints: `src/midnight/backend.ml`,
  `src/lsp/compile_helper.ml`, `src/lsp/compile_helper.mli`,
  `src/lsp/cabol_lsp_server.ml`, `src/lsp/README.md`,
  `test/lsp/test_compile_helper.ml`.
- Work:
  keep writing `contract.midnight-abi.json` on filesystem compiles and
  expose the same ABI JSON as a `midnightAbi` field in
  `cabol.compileToMidnight` success and error-shaped responses. The LSP
  preview must not make clients scrape `midnightIr` or `proofPlan` to
  reconstruct the adapter contract.
- Done when:
  LSP tests assert `midnightAbi` includes
  `format: "cabol-midnight-abi"`, `inputAdapterContract`,
  `contractInterface`, `declarationAbi`, `proofPlan`,
  `officialZkir: false`, and `rawZkirEmitted: false`; docs list the
  field in the preview schema.

MZK-02: Freeze ABI v1 with golden and negative fixtures.

- Depends on: MZK-01.
- Touchpoints: `src/midnight/backend.ml`,
  `src/midnight/input_adapter.ml`, golden fixture directories under
  `test/golden/midnight/`, focused Midnight tests.
- Work:
  add ABI JSON goldens for pure public input/output, read-only ledger,
  disclosed ledger write, disclosed map insert, witness callback, and
  bulletin-board `post_message` / `clear_message`. Add negative adapter
  fixtures for duplicate boundary names, missing ledger snapshots,
  overwide entry inputs, overwide witness returns, wrong map key/value
  domains, and private data in public diagnostic text.
- Done when:
  the ABI sidecar is sufficient for a local input adapter or property
  replay runner to validate public inputs and witness returns without
  reading Compact source or inferring boundary rules from names.

MZK-03: Keep backend modes machine-checkable.

- Depends on: MZK-00.
- Touchpoints: backend mode enum/policy in `src/midnight/backend.ml`,
  CLI option handling, manifests, proof index, LSP helper.
- Work:
  preserve the three-mode contract:
  `compact-managed-zkir` is the default production-like path;
  `experimental-direct-handoff` is analysis-only and non-official;
  `official-direct-zkir` is fail-closed until MZK-05 and MZK-06
  provide real official artifacts. Ensure manifest/proof-index booleans
  cannot contradict the selected/effective backend mode. Keep a single
  machine-checkable consistency object in both primary index files so
  downstream tools can reject contradictory mode claims without
  inspecting every sidecar.
- Done when:
  tests prove experimental output keeps `officialZkir: false` and
  `rawZkirEmitted: false`, unavailable official mode reports
  `MIDNIGHT-BACKEND-MODE-UNAVAILABLE`, manifests/proof indexes carry
  `backendModeConsistency: { consistent: true, contradictions: [] }`
  for all currently supported/fail-closed modes, and manifests carry
  enough policy metadata for build tools to decide what happened without
  reading sidecars.

MZK-04: Pin the official direct serializer contract.

- Depends on: MZK-02 and MZK-03.
- Touchpoints: `src/midnight/direct_zkir_emit.ml`, official-text
  candidate artifact, `src/midnight/backend.ml`, CLI/batch/watch option
  plumbing, manifest/proof-index readiness summaries, source-map
  sidecars, malformed-row and serializer-pin tests.
- Work:
  keep the shipped optional `official_serializer_pin` record
  fail-closed while deciding the exact official textual `.zkir` grammar
  or tool/library contract CABOL will target. Validate pin kind,
  contract name, contract version, authority, required grammar or
  validation-command fields, official source prefix, and content digest
  before treating a pin as verified. Mirror no-pin, invalid-pin,
  shape-valid-unverified, and verified-official states into the
  official-text artifact, manifest summary, backend readiness object,
  and proof index. Provide a strict JSON file intake path for the same
  pin schema through `--midnight-official-serializer-pin` and
  `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN`. Do not emit official
  `.zkir` from this slice.
- Done when:
  the serializer contract has moved from "grammar/tool unpinned" to a
  verified pinned grammar/tool interface with version, digest, authority,
  and validation command or grammar version recorded. Official
  serialization remains blocked until MZK-05 implements the
  validator-gated writer.

MZK-05: First official direct milestone, pure public circuits only.

- Depends on: MZK-04.
- Touchpoints: `direct_zkir_emit`, manifest/proof index summaries,
  pure golden fixtures, comparison artifacts.
- Work:
  enable `official-direct-zkir` success only for the closed pure-public
  subset: no ledger storage, no witnesses, no disclosure, no map writes,
  deterministic public inputs, public returns, and settled rejection
  encoding if included. Cover pure hash, arithmetic, byte concat/slice,
  fixed-byte `LENGTH OF` promotion, vector length/includes/index,
  branch return, data-constr extraction, and `identity<T>`.
- Done when:
  manifests may truthfully record `officialZkir: true` and
  `rawZkirEmitted: true` for that subset only; non-pure fixtures still
  fail before official emission; Compact comparison records either
  byte identity or documented semantic equivalence.

MZK-06: Binary ZKIR and key lifecycle.

- Depends on: MZK-05.
- Touchpoints: proof artifact index, manifest artifact status,
  external Midnight tool/library integration if delegated, fake-tool
  tests.
- Work:
  implement the MZK-D hybrid decision: CABOL owns official textual
  `.zkir` serialization, while binary `.bzkir`, prover-key, and
  verifier-key generation are delegated to an official Midnight tool or
  compatible library binding. Record text `.zkir`, binary `.bzkir`,
  prover key, verifier key, source map, digest, size, generation status,
  tool version, and stale artifact status. Missing, empty, stale, or
  incompatible binary/key outputs are compile failures in official mode.
- Done when:
  official direct mode can produce or delegate a complete proof artifact
  family for the pure milestone, and no success manifest is written when
  any required proof artifact is absent or invalid.

MZK-07: Official read-only ledger circuits.

- Depends on: MZK-02, MZK-05, and MZK-06.
- Touchpoints: ABI ledger snapshot rows, `direct_zkir_boundary`,
  `direct_zkir_encoder_input`, `direct_zkir_emit`, input adapter tests.
- Work:
  lower supported `LEDGER-STORAGE` reads to explicit public boundary
  wires using only ABI ledger snapshot rows. Validate missing, extra,
  duplicate, wrong-width, wrong-domain, bad map key, and bad map value
  inputs before procedure execution.
- Done when:
  read-only scalar, bytes, and map lookup fixtures compile through the
  official path; bad snapshots fail in `input-adapter`; Compact-managed
  comparison confirms matching public behavior.

MZK-08: Official disclosed ledger writes and map inserts.

- Depends on: MZK-07.
- Touchpoints: ledger output ABI rows, boundary/proof-plan rows, map
  insert/update lowering, source maps.
- Work:
  promote `MOVE source TO ledger-target WITH DISCLOSURE` and
  `DISCLOSE source TO ledger-target` to official public output wires;
  expand group `MOVE CORRESPONDING ... WITH DISCLOSURE`; support map
  inserts and integer map read-modify-write updates with explicit
  key/value domains; keep repeated scalar same-field writes rejected and
  keep duplicate normalized map output keys rejected; define branch/path
  runtime write semantics before enabling those shapes.
- Done when:
  official direct circuits produce ledger-write output metadata matching
  the manifest proof outputs, local proof tooling distinguishes return
  values from ledger writes, and Compact comparison passes for simple
  write/map fixtures.

MZK-09: Witness and private input circuits.

- Depends on: MZK-02, MZK-06, MZK-08.
- Touchpoints: witness callback ABI, privacy-flow validation,
  `input_adapter`, direct emitter private wires, bulletin-board goldens,
  replay redaction.
- Work:
  map `CALL "GET-LOCAL-WITNESS" RETURNING target` and future callbacks
  to private proof input wires; validate witness returns in
  `proof-setup`; permit witness-derived deterministic computations only
  when privacy analysis keeps them local or explicitly disclosed; audit
  manifests/source maps/diagnostics/replay for secret leakage.
- Done when:
  bad witness shape is `proof-setup`, not `contract-reject`;
  witness-tainted display/public return/private-control public-write
  cases are rejected; `post_message` and `clear_message` bulletin-board
  circuits have direct-mode comparison evidence.

MZK-10: Machine-classified failure semantics.

- Depends on: MZK-02 and MZK-05; witness-specific cases depend on
  MZK-09.
- Touchpoints: rejection lowering, diagnostic JSON, property
  expectation schema, manifest/proof index failure rows.
- Work:
  encode and test the full failure vocabulary:
  `compile`, `input-adapter`, `proof-setup`, `contract-reject`,
  `verifier-reject`, `emitter-unsupported`, and external tool errors.
  Preserve rejection codes, `BECAUSE` text, source spans, and redaction
  rules without relying on human message strings.
- Done when:
  property replay and local proof tooling can classify every failure by
  machine fields; adapter/proof-setup failures produce no proof or
  transaction artifacts; contract rejection cannot mask boundary
  validation failures.

MZK-11: Close or precisely diagnose remaining Midnight lowerer gaps.

- Depends on: MZK-05 for pure gaps, MZK-07/MZK-08 for ledger/map gaps,
  and MZK-09 for private gaps.
- Touchpoints: `src/midnight/midnight_ir.ml`, Compact generation,
  direct plan/boundary/wire/encoder modules, parser diagnostics.
- Work:
  classify maps, bounded dynamic loops, dynamic string/table/search
  shapes, branch/state merge cases, private runtime loop control, and
  nested `EXIT PERFORM` behavior as implement-now, v1-reject, or
  deferred with a stable code. Replace generic unsupported messages with
  named diagnostics before expanding official source coverage.
- Done when:
  every unsupported lowerer case has either implemented semantics and
  tests or a stable diagnostic that fires before official emission.

MZK-12: Property replay and generated tests for Midnight.

- Depends on: MZK-01 and the property framework PBT-02 through PBT-09;
  backend comparison properties depend on MZK-05 onward.
- Touchpoints: `PROPERTY_TESTING_DESIGN.md`, property replay schema,
  ABI sidecar, direct-ZKIR artifact digests.
- Work:
  feed `contract.midnight-abi.json`, `inputAdapterContract`, proof-plan
  rows, direct artifacts, source-reference maps, and failure phases into
  generated scenarios and replay files. Add properties for no silent
  truncation, byte/scalar preservation, disclosure direction,
  local-failure phase preservation, artifact determinism, and
  Compact/direct equivalence where supported. Invalid replay artifact
  determinism now has a generated-property guard for stable filenames and
  byte-identical replay JSON across repeated same-seed runs; broader
  positive replay artifacts and backend comparison artifacts still need
  matching determinism coverage.
- Done when:
  minimized Midnight failures replay from disk and report target,
  backend mode, phase, diagnostic code, source span, ABI artifact, and
  direct artifact digest.

MZK-13: CLI, LSP, and developer workflow.

- Depends on: MZK-01 for ABI previews; MZK-05/MZK-06 for official
  artifact summaries.
- Touchpoints: CLI compile/batch/watch, `src/lsp/compile_helper*`,
  `src/lsp/cabol_lsp_server.ml`, `src/lsp/README.md`, user-facing docs.
- Work:
  keep target/backend gating strict, reject `--stdout` for Midnight,
  show artifact summaries, detect stale official artifacts, expose
  stable LSP preview fields, and document minimum external tool versions
  if official direct mode delegates binary/key generation.
- Done when:
  a user can locate every required proof artifact from the manifest
  alone, and editor clients can preview the same ABI/boundary/diagnostic
  data without writing official proof artifacts.

MZK-14: Full-support acceptance gate.

- Depends on: MZK-00 through MZK-13.
- Touchpoints: `STATE.md`, `ROADMAP.md`, this design document,
  release checklist.
- Work:
  close the formal definition of full support: official `.zkir`,
  `.bzkir`, keys, source map, manifest, proof index, ABI validation,
  local proof input validation, unsupported-shape diagnostics, private
  redaction, Compact comparison, property replay, and focused fixtures
  all passing.
- Done when:
  `STATE.md` records the official support status with command names,
  artifact names, supported source subset, known gaps, and verification
  commands; this checklist is complete or replaced by a narrower
  maintenance checklist.

### Phase 0: Preserve the Current Baseline

Goal: keep the existing Cardano backend, Compact-managed Midnight path,
and experimental direct handoff stable while the official direct path is
introduced.

Required work:

- keep `CARDANO-UPLC-V3` as the current Cardano target and
  `MIDNIGHT-ZKIR-V1` as the Midnight target;
- keep `compact-managed-zkir` as the default Midnight backend mode until
  the official direct mode satisfies the gates below;
- keep the existing direct artifacts clearly marked experimental:
  `officialZkir: false`, `rawZkirEmitted: false`, and
  `directEmitterAvailable: false` where appropriate;
- keep the current direct plan, boundary, draft, wire-program,
  encoder-input, raw-preview, raw-encoder, raw-text, raw-artifact, and
  comparison files stable enough for downstream tests to consume;
- keep the existing privacy, disclosure, witness-taint, and fixed-width
  adapter diagnostics unchanged unless a phase below explicitly changes
  the contract;
- keep Compact-managed `.zkir`, `.bzkir`, prover-key, and verifier-key
  references as the executable reference while direct output is being
  brought up.

Exit criteria:

- `dune build @all` passes;
- `dune exec test/test_midnight.exe` passes;
- existing Cardano corpus and Blaster tests are not regressed by
  Midnight work;
- `contract.midnight-artifacts.json` still distinguishes
  Compact-managed output from experimental direct handoff output;
- no artifact or manifest claims official direct ZKIR unless it is
  produced by a later completed phase.

### Phase 1: Freeze the CABOL/Midnight ABI Contract

Goal: specify the ABI CABOL owns before emitting official direct ZKIR.
This is the largest correctness boundary. Without this phase, raw ZKIR
output would be a text artifact without a stable meaning.

First implementation slice (2026-07-01):

- Public contract interface shape: define the exported unit as
  `(contract-id, backendMode, abiVersion, circuits[])`, with each circuit
  carrying a stable source name, generated artifact name, visibility,
  entry-argument list, return convention, rejection surface, and source-map
  span set.
- Manifest fields: pin `abiVersion`, `backendMode`, `officialZkir`,
  `proofSurface`, `circuits[].publicInputs`, `circuits[].ledgerReads`,
  `circuits[].ledgerWrites`, `circuits[].witnessCallbacks`,
  `circuits[].witnessReturns`, `circuits[].returns`, and
  `circuits[].rejections` before adding new raw-ZKIR emission behavior.
- Golden fixtures: add ABI JSON goldens for a pure public circuit,
  read-only ledger circuit, disclosed ledger write, disclosed map insert,
  witness callback return, and the bulletin-board `post_message` /
  `clear_message` pair.
- Error reporting: keep duplicate/missing boundary names and overwide
  public values in `input-adapter`, overwide witness returns in
  `proof-setup`, and unsupported emitter rows in the emitter phase; error
  messages must name the source field, boundary role, expected ABI shape,
  and observed shape.
- Compatibility: because CABOL is unreleased, ABI-breaking changes are
  allowed only after review and must bump `abiVersion`; old draft
  Midnight spellings remain invalid-profile tests, not compatibility
  aliases.

Second implementation slice (2026-07-02):

- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now pin `abiVersion: cabol-midnight-abi-v1`, `abiSchemaVersion: 3`,
  `backendMode: compact-managed-zkir`,
  `directBackendMode: experimental-direct-handoff`,
  `officialZkir: false`, `rawZkirEmitted: false`,
  `directEmitterAvailable: false`, aggregate `proofSurface`, and
  `proofSurfaceSummary` at top level.
- Both artifacts carry a versioned `contractInterface` object derived
  from the same direct-boundary/proof-plan rows as the experimental
  handoff. Each exported circuit row records public inputs, ledger
  reads/writes, witness callbacks and witness returns, return
  convention, return boundary, contract-reject rows, and source-map span
  rows.
- The older nested `abi` object remains for declaration-level storage,
  entry, and witness callback metadata, and now also carries the same
  stable `abiVersion` identity alongside schema version `3`.

Third implementation slice (2026-07-02):

- CABOL now writes a standalone `contract.midnight-abi.json` sidecar for
  every Midnight compile. It is derived from the same proof-plan rows,
  boundary rows, declaration ABI rows, and contract-interface rows as the
  manifest/proof index, so replay and proof tooling can consume the ABI
  without scraping `contract.midnight-artifacts.json`.
- The ABI sidecar records `format: "cabol-midnight-abi"`,
  `abiVersion: "cabol-midnight-abi-v1"`, `abiSchemaVersion: 3`, target,
  backend mode, direct backend mode, aggregate proof surface,
  `sourceArtifacts`, `adapterFailurePhases`, `contractInterface`,
  `declarationAbi`, and `proofPlan`.
- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now reference that sidecar via `midnightAbiArtifact` and
  `midnightAbiArtifactStatus`, including presence, byte length, and MD5
  digest metadata. The manifest `artifacts` object also includes
  `midnightAbi`.
- This is an ABI/replay milestone only. The ABI sidecar still records
  `officialZkir: false` and `rawZkirEmitted: false`; it does not make
  `official-direct-zkir` available and does not emit `.zkir`, `.bzkir`,
  or keys.

Fourth implementation slice (2026-07-02):

- `contract.midnight-abi.json` now includes a runner-facing
  `inputAdapterContract` section derived from the same per-circuit
  proof-plan rows. This avoids requiring local proof runners, property
  replay, or future witness servers to scrape nested manifest/proof-plan
  fields to know which boundary values must be supplied.
- Each adapter-contract circuit row carries the circuit name, proof
  surface, proof-required flag, entry argument inputs, ledger snapshot
  inputs, and witness-return proof-setup inputs. The row payloads are
  the same typed local-proof input rows used elsewhere, including
  source/Compact names, expected ABI type, byte policy, and failure
  phase.
- The adapter contract records the machine failure phases and stable
  diagnostic codes used by the existing input-adapter API:
  `MIDNIGHT-SIZE-001`, `MIDNIGHT-INPUT-001`,
  `MIDNIGHT-INPUT-002`, `MIDNIGHT-INPUT-003`, and
  `MIDNIGHT-INPUT-004`, plus the case-insensitive COBOL/Compact name
  normalization policy.
- This still does not execute a proof. It is the ABI contract that local
  adapters and future property replay consume before proof construction.

Fifth implementation slice (2026-07-02):

- The ABI v1 contract now has full JSON golden coverage for the existing
  `pure_hash_commitment` and `privacy_bulletin_board` Midnight goldens.
  The former pins the pure public input / public return shape; the
  latter pins the bulletin-board `post_message` / `clear_message`
  witness callback, ledger snapshot, disclosed ledger write, rejection,
  and proof-plan boundary shape.
- Two ABI-only golden fixtures were added under
  `test/golden/midnight/ledger_read_abi/` and
  `test/golden/midnight/map_insert_abi/`. They pin read-only ledger
  snapshot inputs and disclosed `MAP-OF` ledger output metadata without
  making those fixtures broader Compact/IR golden contracts.
- `test_midnight.exe` compares each golden against
  `Backend.midnight_abi ~backend_mode:Compact_managed_zkir`, so ABI
  drift in `contractInterface`, `inputAdapterContract`,
  `declarationAbi`, `proofPlan`, proof-surface classification, byte
  policies, map boundary metadata, or failure-phase metadata now fails
  the focused Midnight suite.
- This is still an ABI-freeze milestone, not official direct ZKIR. The
  goldens continue to pin `officialZkir: false` and
  `rawZkirEmitted: false` until the official serializer and proof
  artifact lifecycle exist.

Sixth implementation slice (2026-07-02):

- Entry-specific ledger snapshot validation now has focused negative
  fixture coverage for read-only ledger `MAP-OF` rows, not just whole
  contract `LEDGER-STORAGE` snapshots or public map arguments.
- The `LEDGER-MAP-LOOKUP` test fixture reads
  `BALANCES(ACCOUNT-KEY)` from `LEDGER-STORAGE`, forcing local proof
  runners to supply `BALANCES` through the per-entry ledger snapshot
  contract for `LOOKUP-BALANCE`.
- The focused adapter tests cover the accepted map snapshot shape,
  missing snapshot diagnostics, duplicate normalized snapshot names,
  wrong map key kind, short byte keys, wrong map value kind, negative
  unsigned integer values, and duplicate map keys. All failures are
  asserted as `input-adapter` phase diagnostics, with stable
  `MIDNIGHT-INPUT-001`, `MIDNIGHT-INPUT-002`,
  `MIDNIGHT-INPUT-003`, `MIDNIGHT-INPUT-004`, or
  `MIDNIGHT-SIZE-001` codes.
- This moves MZK-B forward but does not close it. Remaining closure work
  still includes a final negative-fixture audit, private-data redaction
  checks for public diagnostics/replay artifacts, and any missing ABI
  golden rows needed by property replay.

Seventh implementation slice (2026-07-02):

- Proof-setup witness return validation now redacts raw range values from
  diagnostics while preserving the public input-adapter behavior for
  public boundary values. A bad public `Uint<N>` entry argument can still
  report the supplied public integer; the same bad integer returned by a
  witness callback reports that the supplied private value is outside the
  expected range without printing the raw value.
- The redaction applies at the input-adapter validator layer, before
  phased diagnostics are projected to plain diagnostics or serialized for
  replay tooling. This avoids a later JSON/string scrubber becoming the
  only privacy boundary.
- Focused tests cover both a private negative integer witness return and
  an empty private field/scalar witness return. The tests assert stable
  `MIDNIGHT-INPUT-003` diagnostics, `proof-setup` classification through
  the witness-return path, and absence of the raw private range payload
  in diagnostic messages.
- This closes the known proof-setup range-value leak for MZK-B. A final
  MZK-B closure pass must still audit all persisted replay/manifest
  diagnostic surfaces and any remaining negative fixtures before marking
  ABI negative fixture closure complete.

Eighth implementation slice (2026-07-02):

- The Midnight input-adapter API now has ABI-only validation entry
  points for replay/proof tooling:
  `validate_entry_arguments_from_abi[_with_phase]`,
  `validate_ledger_snapshots_from_abi[_with_phase]`, and
  `validate_witness_return_from_abi[_with_phase]`.
- Those functions accept either the full `contract.midnight-abi.json`
  object or the extracted `inputAdapterContract` object. They use only
  adapter-contract JSON rows: normalized source/Compact names, required
  flags, compact types, byte-length policy, exact byte length, integer
  minimums, field payload requirements, `OCCURS` count, `MAP-OF` key and
  value domains, callback names, and failure phases.
- The ABI-only negative test covers the full MZK-B fixture list:
  duplicate entry names, duplicate ledger snapshot names, missing ledger
  snapshots, extra ledger snapshots, overwide entry arguments, overwide
  witness returns, wrong map key domains, wrong map value domains,
  duplicate map keys, scalar range failures, and redacted private
  witness diagnostics. One map case validates against the extracted
  `inputAdapterContract` alone, proving replay tooling does not need
  Compact source text or lowered IR to enforce the boundary contract.
- This closes MZK-B. Generated property replay files and randomized
  Midnight replay scenarios are still MZK-P; MZK-B only guarantees that
  the ABI sidecar now contains and exposes enough machine-readable data
  for such a runner.

#### CABOL Midnight ABI v1 (Phase 1 Freeze)

This subsection is the review target for the Phase 1 freeze. Raw ZKIR
emission may grow only when it preserves this CABOL-owned ABI envelope or
when a reviewed change bumps the ABI schema and updates the synchronized
golden/replay fixtures. The current ABI identity is
`abiVersion: "cabol-midnight-abi-v1"` with `abiSchemaVersion: 3`.

The public contract interface is the ordered exported circuit surface:
source `ENTRY-POINT` names, normalized Compact circuit names, public
arguments, ledger snapshot inputs, witness callback rows, witness return
rows, explicit return boundaries, ledger output rows, rejection rows,
and machine diagnostics. Group leaves carry `sourceName`, `compactName`,
`storage`, and `groupPath`. Map boundaries carry `mapOf` and
`mapBoundary` metadata for key/value domains and proof rows; they are not
scalarized as a compatibility shortcut.

The standalone `contract.midnight-abi.json` sidecar is the normative
machine envelope for this ABI. It pins `format`, `version`, `target`,
`contract`, `compactContract`, `abiVersion`, `abiSchemaVersion`,
`backendMode`, `backendModeStatus`, `effectiveBackendMode`,
`directBackendMode`, `officialZkir`, `rawZkirEmitted`, `proofSurface`,
`proofSurfaceSummary`, `sourceArtifacts`, `adapterFailurePhases`,
`contractInterface`, `inputAdapterContract`, `declarationAbi`, and
`proofPlan`. The manifest and proof index may project those rows, but
they must not define a different ABI contract.

Boundary rows in `contractInterface`, `inputAdapterContract`, and
`proofPlan` must preserve the fields a runner needs before proof
construction: `sourceName`, `compactName`, `storage`, `groupPath`,
`compactType`, `picture`, `usage`, `exactByteLength`, `boundaryKind`,
`byteLengthPolicy`, `minimumInteger`, `fieldPayloadRequired`,
`vectorElementType`, `vectorElementKind`, `mapOf`, and `mapBoundary`
where applicable. Public entry arguments fail in `input-adapter`; ledger
snapshots fail in `input-adapter`; witness returns fail in
`proof-setup`. Adapter callers must validate the original supplied value
against these rows and must never feed a silently truncated value to a
proof.

Error reporting is part of the ABI. Machine diagnostics and replay
validation rows preserve stable `phase` / `failurePhase`, `code`,
`layer`, `locationKind`, `sourceLocation` or artifact path, section,
name, `redactionStatus`, `humanMessage`, `machineDiagnostics`, and
`machineDiagnosticCount` fields where the surface supports them. Private
witness payloads may be reported by kind, length, or digest only; raw
private values must not appear in public diagnostics, replay files, or
manifest projections.

The Phase 1 golden set is the ABI regression guard:
`pure_hash_commitment`, `privacy_bulletin_board`, `ledger_read_abi`, and
`map_insert_abi` pin the positive sidecar shape today, while focused
negative tests cover duplicate/missing boundary names, overwide public
inputs, overwide witness returns, wrong map key/value domains, malformed
map lookup evidence, and private diagnostic redaction. Compatibility is
strict while CABOL is unreleased: there is no `PLUTUS-UPLC-V3` alias, no
old hash `CALL` fallback, no implicit witness `USING` output, no
reversed `DISCLOSE ... FROM ...` repair, no byte/scalar
reinterpretation, and no silent Midnight boundary truncation. After this
freeze is accepted, any breaking field or shape change requires an
explicit schema-version bump and fixture/replay refresh.

Required work:

- define the exported contract unit:
  contract name, circuit names, circuit visibility, circuit return
  convention, and source-to-artifact naming;
- define public entry-argument encoding for every supported CABOL type:
  `Uint<64>`, `Boolean`, `Field`, `Bytes<N>`, `Vector<T>`, `Map<K,V>`
  where supported, and raw Data-compatible payloads;
- define ledger snapshot input encoding:
  required fields per circuit, absent-field diagnostics, duplicate-name
  diagnostics, normalized COBOL/Compact name matching, and `MAP-OF`
  key/value validation;
- define ledger output encoding:
  disclosed scalar/byte writes, group `MOVE CORRESPONDING` disclosure
  expansion, map inserts, integer map read-modify-write updates, and
  ordering of multiple writes in one circuit;
- define witness callback ABI:
  callback names, argument wires, return wires, witness-storage sink
  mapping, exact width/range validation, and failure phase
  `proof-setup`;
- define local proof input/output metadata:
  entry arguments, ledger reads, witness returns, ledger writes, return
  values, rejection points, and source-map spans;
- define public/private data classification:
  what enters the proof transcript, what remains local, what may be
  shown in diagnostics, and what must be redacted;
- define stable ABI versioning:
  manifest version, per-artifact schema version, breaking-change policy,
  and compatibility behavior for older generated artifacts;
- document every rule in this file and reflect the machine-readable form
  in the manifest schema.

Deliverables:

- the normative `CABOL Midnight ABI v1` subsection above as the Phase 1
  freeze point for review;
- manifest fields for `abiVersion`, `backendMode`, `proofSurface`,
  public input layout, ledger input layout, ledger output layout,
  witness layout, return layout, and rejection layout;
- golden ABI JSON fixtures for at least:
  pure public input/output circuit, read-only ledger circuit, disclosed
  ledger write circuit, disclosed map insert circuit, witness callback
  circuit, and bulletin-board `post_message` / `clear_message`;
- negative tests for duplicate boundary names, missing ledger snapshot
  fields, overwide entry inputs, overwide witness values, wrong map
  key/value types, and private data in public diagnostic text. This
  requirement is satisfied for MZK-B by the ABI-only adapter-contract
  validator and focused negative fixtures; generated property replay
  remains tracked under MZK-P.

Exit criteria:

- every direct-ZKIR artifact can point to a specific ABI version;
- the input adapter validates against that ABI without scraping Compact
  source;
- property replay can reconstruct the same ABI boundary from persisted
  artifacts;
- there is no undocumented reliance on Compact-generated runtime layout
  for CABOL-owned direct artifacts.

### Phase 2: Split Backend Modes Explicitly

Goal: make official direct ZKIR a distinct backend mode rather than a
silent reinterpretation of today's experimental handoff.

First implementation slice (2026-07-02):

- `Cabol_midnight.Backend.compile_to_directory` now accepts an explicit
  backend mode enum. The default remains `compact-managed-zkir`, so
  existing callers keep the current Compact-managed behavior.
- `experimental-direct-handoff` is a selectable non-official mode. It
  emits the existing direct plan/draft/wire/encoder/preview/text/raw
  artifact handoff stack, keeps `officialZkir: false` and
  `rawZkirEmitted: false`, and does not invoke the Compact toolchain as
  the selected backend.
- At this first slice, `official-direct-zkir` was declared ahead of
  implementation and failed closed with diagnostic
  `MIDNIGHT-BACKEND-MODE-UNAVAILABLE`. The manifest and proof index
  recorded `backendModeStatus: unavailable`,
  `effectiveBackendMode: null`, `officialDirectAvailable: false`,
  `officialZkir: false`, and `rawZkirEmitted: false`.
- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now include a versioned `backendModePolicy` object listing supported
  modes (`compact-managed-zkir`, `experimental-direct-handoff`) and the
  then-unavailable official-direct mode (`official-direct-zkir`), so build tools can
  decide from the manifest alone which backend path produced the
  artifacts.

Second implementation slice (2026-07-02):

- `cabol compile`, `cabol batch`, and `cabol watch` now carry an
  explicit `--midnight-backend MODE` selection. Valid modes are
  `compact-managed-zkir`, `experimental-direct-handoff`, and
  `official-direct-zkir`. The default remains
  `compact-managed-zkir`.
- `experimental-direct-handoff` is available from the CLI for
  analysis-only direct handoff output. It still writes manifests that
  say `officialZkir: false`, `rawZkirEmitted: false`, and selected
  backend mode `experimental-direct-handoff`.
- At this second slice, `official-direct-zkir` was selectable only as a
  fail-closed not-yet-promoted mode. It produced
  `MIDNIGHT-BACKEND-MODE-UNAVAILABLE` and recorded the unavailable
  backend policy in the manifest/proof index without emitting official
  direct artifacts.
- `cabol.compileToMidnight` now returns `backendMode` and
  `backendModePolicy` in both success and error-shaped responses. The
  in-memory preview mode is `experimental-direct-handoff`, because the
  LSP exposes CABOL-owned direct handoff artifacts without invoking
  Compact or writing official proof artifacts.

Third implementation slice (2026-07-02):

- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now include `officialDirectBackendReadiness`, a fail-closed readiness
  object for the selected backend mode. For non-official modes it records
  `status: "not-requested"`.
- When `official-direct-zkir` is requested, the readiness object is
  derived from the AST-backed official-text candidate artifact. A pure
  hash fixture that reaches `official-text-candidate-ready` now reports
  `status: "blocked-after-official-text-candidate"` plus the concrete
  blockers `official-zkir-serializer-unimplemented` and
  `binary-zkir-key-lifecycle-unimplemented`.
- This does not make `official-direct-zkir` successful. It still emits
  `MIDNIGHT-BACKEND-MODE-UNAVAILABLE`, keeps
  `officialDirectAvailable: false`, `officialZkir: false`, and
  `rawZkirEmitted: false`, and produces no official proof artifacts.
  The improvement is that build tools can distinguish "candidate AST is
  ready, official serializer/key lifecycle missing" from "candidate did
  not pass validation" without scraping sidecar files.

Fourth implementation slice (2026-07-02):

- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now include `backendModeConsistency`, a versioned object that repeats
  the selected mode, backend status, effective mode, `officialZkir`,
  `rawZkirEmitted`, `directEmitterAvailable`, direct handoff stage, and
  availability booleans.
- The object computes `contradictions` and `consistent`. Current
  Compact-managed, experimental direct handoff, and fail-closed official
  direct compiles are pinned with `consistent: true` and
  `contradictions: []`.
- The guarded contradictions include: official mode with an effective
  backend, selected non-official modes without an effective backend,
  wrong selected/unavailable status, official ZKIR claimed while the
  official direct backend is unavailable, raw ZKIR emission without
  official ZKIR, and experimental handoff artifacts claiming raw ZKIR.
- This slice closes the "booleans must not contradict mode policy" part
  of MZK-03. It still does not make `official-direct-zkir` available:
  official serializer, binary `.bzkir`, key lifecycle, proof runner, and
  official artifact validation remain future slices.

Required work:

- keep `compact-managed-zkir` for the current production-like path:
  CABOL emits Compact and invokes or records the Compact toolchain;
- keep `experimental-direct-handoff` or equivalent for today's plan,
  draft, wire, encoder, preview, text-candidate, raw-artifact, and
  comparison research files;
- introduce an explicit `official-direct-zkir` mode only when phases 1
  through 4 can produce real official direct artifacts for the first
  supported scope;
- keep CLI selection policy stable through `--midnight-backend MODE`.
  The source `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` remains authoritative
  for the platform target; the backend mode selects Compact-managed
  versus experimental or future official direct artifact generation;
- reject impossible mode/source combinations before lowering;
- keep LSP preview exposing the selected preview mode without claiming
  official direct output during preview-only operation;
- keep regression coverage around `backendModeConsistency` so
  `rawZkirEmitted`, `officialZkir`, `directEmitterAvailable`,
  `backendMode`, and `directHandoffStage` cannot silently drift into
  contradictory claims.

Deliverables:

- manifest mode enum with at least:
  `compact-managed-zkir`, `experimental-direct-handoff`, and
  `official-direct-zkir`;
- CLI/LSP tests or smoke checks for mode selection, default behavior,
  invalid mode diagnostics, and output directory behavior;
- manifest tests proving that experimental artifacts never claim
  official status;
- migration note in `STATE.md` when the first official direct mode lands.

Exit criteria:

- a build tool can decide from the manifest alone whether it received
  Compact-managed artifacts, experimental handoff artifacts, or official
  direct ZKIR artifacts;
- no official direct artifact is emitted from a path that skipped ABI
  validation or skipped readiness checks.

### Phase 3: Build the Official Direct Emitter Core

Goal: replace the current raw-text/raw-artifact candidate with an
emitter that targets the official ZKIR format for a deliberately small
scope.

Step-by-step execution order:

1. Introduce a typed direct-emitter AST that is separate from Compact
   source text and separate from the existing JSON handoff rows.
2. Write a deterministic translator from validated direct plan/draft
   rows into that AST for the pure public subset only.
3. Add an emitter validator that refuses unknown values, missing wires,
   duplicate outputs, unsupported opcodes, private-to-public leaks, and
   unsupported proof-surface rows before any `.zkir` text is written.
4. Emit source-map rows from the preserved source instruction,
   expression, value-flow, and wire IDs.
5. Gate the CLI `official-direct-zkir` path on this validator; until the
   pure subset passes, it must continue to fail closed.
6. Add negative tests before positive expansion so unsupported handoff
   rows cannot accidentally become partial official ZKIR.

First implementation slice (2026-07-02):

- Added `src/midnight/direct_zkir_emit.ml`, a typed official-direct
  emitter model derived from the validated encoder-input handoff. The
  model has typed wires, typed instructions, opcode variants, role
  classification, structural blockers, and official-emission blockers.
- `cabol compile` now writes
  `contract.direct-zkir-official-emitter.json` for every Midnight
  compile. The artifact records `officialZkir: false`,
  `rawZkirEmitted: false`, `officialEmitterAvailable: false`, and
  `officialEmissionReady: false`.
- `cabol compile` also writes
  `contract.direct-zkir-official-emitter.map.json`, a source-reference
  sidecar for the typed official-emitter model. It preserves typed
  circuit, wire, instruction, expression, source instruction reference,
  and future `.zkir` line placeholders without claiming that official
  `.zkir` text exists yet.
- Pure public circuits that pass encoder-input validation are classified
  as `phaseScopeCandidateCircuits`; for example, the pure hash
  commitment `commit` circuit reaches
  `typed-model-ready-official-format-unimplemented` and is blocked only
  by `official-zkir-format-unimplemented`.
- Ledger, disclosure, witness, map, rejection, display, unsupported
  opcode, missing payload, and unresolved-wire cases are classified as
  structural blockers before any future official `.zkir` text emission.
- `contract.midnight-artifacts.json` and
  `contract.proof-artifacts.json` now include
  `officialDirectEmitterArtifact`, `officialDirectEmitterMapArtifact`,
  and an `officialDirectEmitter` summary so build tools can see whether
  a typed official-emitter model and reference map exist without
  confusing them with official ZKIR.

Second implementation slice (2026-07-02):

- The typed official-direct emitter now exposes an explicit
  `officialEmitterValidation` object at the top level, per circuit, and
  in the manifest/proof-index `officialDirectEmitter` summary. The
  validation phase is named `official-emitter-validation`, records
  `typedModelValid`, `officialScopeReady`,
  `officialTextEmissionImplemented: false`,
  `readyForOfficialTextEmission: false`, issue counts, issue reasons,
  and per-issue structured metadata.
- The validator rejects malformed typed rows before any future `.zkir`
  text can be written. Current blockers include duplicate wire IDs,
  duplicate instruction IDs, duplicate output wires, unresolved
  instruction and boundary wires, unknown wire source kinds, unknown
  roles, unknown opcodes, missing encoder payloads, missing source
  instruction references, and witness/private return wires at public
  return boundaries.
- The role vocabulary now matches the encoder-input surface used by
  direct handoff: `public-input`, `public-argument`, `constant`,
  `working`, `ledger`, `ledger-read`, `ledger-write`, `linkage`, and
  `witness`.
- A direct malformed-row regression test feeds synthetic encoder-input
  JSON into `Direct_zkir_emit.to_yojson_from_encoder_input`, proving the
  official model reports `blocked-by-malformed-typed-model` and preserves
  every blocker as structured validation metadata without claiming
  official or raw ZKIR emission.

Third implementation slice (2026-07-02):

- Typed official-emitter instructions now retain an
  `officialEmitterPayload` object plus `typedPayloadValidation` metadata.
  The model records the normalized payload kind, payload digest, digest
  algorithm, payload readiness, required payload fields, and missing
  payload fields.
- The first payload validation table covers the pure-public serializer
  prerequisites already exercised by the pure hash fixture:
  `reference`, `persistent-hash`, `assign`, and `return`, plus the
  broader direct-handoff opcode families whose payload fields are already
  represented by encoder-input rows. This gives the future serializer a
  typed payload surface instead of a boolean `encoderPayloadPresent`
  check.
- Missing opcode-specific payload fields now block as
  `official-payload-field-missing` before any future official `.zkir`
  text can be emitted. The malformed-row regression test covers this
  failure alongside missing whole payloads and missing source-reference
  metadata.

Fourth implementation slice (2026-07-02):

- CABOL now writes `contract.direct-zkir-official-text.json`, a
  validator-gated official-text candidate artifact derived from the
  typed official-emitter model. It is intentionally not final Midnight
  ZKIR: the artifact and all sidecars keep `officialZkir: false`,
  `rawZkirEmitted: false`, and `officialFormatFinalized: false`.
- Pure-public circuits that pass typed-model validation, payload
  validation, and the first official-text opcode subset
  (`reference`, `persistent-hash`, `assign`, `return`, and unit return)
  emit deterministic sidecars under
  `direct-zkir/official-text/<circuit>.zkir.candidate` plus
  `.map.json` source-reference sidecars.
- The official IrSource candidate lowerer also treats `wire.return-unit`
  as closed no-output semantics: pure `EXIT-CIRCUIT` / bare `GOBACK`
  circuits with return type `[]` emit a v2.1 candidate with
  `num_inputs: 0`, `instructions: []`, and an empty memory/source-map
  layout. Verified official-direct lifecycle fixtures now promote those
  unit-completion shapes through `.zkir`, `.bzkir`, and replay proof
  output generation when the same fake-tool pin gates used by the other
  promoted pure fixtures pass.
- The manifest and proof index now include `officialDirectTextArtifact`
  and an `officialDirectText` summary, and the manifest records
  `directZkirOfficialTextCandidateFileStatus` for candidate text/map
  sidecars. LSP `compileToMidnight` returns the same
  `directZkirOfficialText` JSON for editor preview.

Fifth implementation slice (2026-07-02):

- The official-text candidate path now builds an explicit deterministic
  `cabol-official-direct-zkir-text-ast` before rendering candidate text.
  The AST is separate from Compact source text and separate from the
  encoder-input JSON rows. It records contract/circuit identity,
  return type, stable wire order, stable instruction order, normalized
  payload kinds, payload digests, and preserved source-instruction
  references.
- Candidate `.zkir.candidate` text and `.map.json` sidecars are rendered
  from this AST instead of directly from the typed row stream. The map
  sidecar records AST wire/instruction indexes plus the AST digest, so a
  later official serializer can prove which AST it consumed.
- `contract.direct-zkir-official-text.json`, manifest summaries, proof
  index summaries, and LSP previews now expose
  `officialTextAstBuiltCount` / `officialTextAstCircuits` and per-circuit
  `officialTextAst` metadata. The AST and all derived sidecars still
  keep `officialZkir: false`, `rawZkirEmitted: false`, and
  `officialFormatFinalized: false`.

Sixth implementation slice (2026-07-02):

- The official-text AST candidate gate now accepts the pure deterministic
  expression opcode families already represented by the encoder-input
  ABI: references, persistent hash, boolean/bytes/uint literals,
  padded bytes literals, byte concat, bounded byte slice, conditionals,
  unary boolean operators, binary arithmetic/comparison/boolean
  operators, `length`, vector `includes`, vector/index access, generic
  function calls such as known crypto helpers and `identity<T>`, and
  data-constr helper calls.
- The typed payload validator now checks the actual encoder-input field
  names for those families, such as `sliceOffset` / `sliceWidth`,
  `conditionInputWireId`, `leftInputWireId`, `receiverInputWireId`,
  `needleInputWireId`, and `indexInputWireId`, rather than stale draft
  field names.
- A pure-public in-memory fixture covering slice, concat, conditional,
  unary, binary, data-constr, length, includes, index, crypto
  function-call, and identity-call opcodes now reaches
  `official-text-candidate-ready` and produces AST-backed sidecar rows.
  Map lookup was still out of this gate in this slice and continued to
  block official-text candidate emission through
  `official-map-lookup-deferred`.

Seventh implementation slice (2026-07-02):

- Pure public `IF` branches now pass the official-text AST candidate
  gate when the condition and both branch bodies are otherwise in the
  supported pure subset. The branch fixture lowers to a typed
  `wire.branch` operation plus condition `wire.expr.binary-op`, branch
  arm assignments, and a return expression, then reaches
  `official-text-candidate-ready`.
- The typed official-emitter model now preserves source operation
  identity (`operationId` / `operationKind`) alongside emitter
  instruction identity. This matters because branch payloads refer to
  source operation IDs such as `op-0002`, while the validated emitter row
  stream uses instruction IDs such as `instr-0002`.
- Duplicate output-wire validation is now branch-aware but still
  conservative. A duplicate output wire is allowed only when the two
  producers are exactly one operation in the same branch's
  `thenOperationIds` and exactly one operation in that branch's
  `elseOperationIds`. Unguarded duplicate outputs, missing arm
  references, duplicate writes inside one arm, and duplicates spanning
  unrelated branch groups still block as `official-duplicate-output-wire`.
- The branch official-text sidecar remains a staging artifact. It
  records `wire.branch` and its payload in the AST-backed candidate text
  and map sidecar, but still keeps `officialZkir: false`,
  `rawZkirEmitted: false`, and `officialFormatFinalized: false`.

Eighth implementation slice (2026-07-02):

- Pure public `REJECT-TRANSACTION` and public `DISPLAY` operation rows
  now pass the official-text AST candidate gate when their surrounding
  circuit is otherwise in the supported pure subset. This covers the
  assertion/diagnostic operations that realistic Midnight contracts use
  before ledger and witness boundaries are fully promoted.
- The official-emitter payload validator now uses the encoder-input
  literal field names for literal expressions: `literalValue` for
  boolean, bytes, and uint literals, and `literalValue` plus
  `literalWidth` for padded byte literals. This fixes conditions such as
  `IF INPUT-VALUE EQUAL 0` in reject/assertion circuits.
- Reject payload validation requires both `code` and `reason`, matching
  the encoder-input and raw-preview payload summaries. Display payload
  validation continues to require the public `messageExpressionInputWireId`;
  witness-tainted display messages remain rejected by the Midnight
  privacy checker before the official-emitter stage.
- The reject and display official-text sidecars remain staging artifacts.
  They carry `wire.reject` / `wire.display` AST-backed candidate rows and
  source-reference maps, but still keep `officialZkir: false`,
  `rawZkirEmitted: false`, and `officialFormatFinalized: false`.
- IrSource lowering now distinguishes the supported branch-guard
  rejection path from unskipped standalone operation rows without using
  a generic opcode fallback: branch-shaped `REJECT-TRANSACTION` guards
  lower to conditional assertions, while a standalone `wire.reject` row
  lowers to `load_imm "00"` plus `assert` and keeps the reject row in the
  IrSource source map. Malformed reject rows still fail before lowering
  through `official-encoder-payload-missing` /
  `official-payload-field-missing`; public diagnostic `DISPLAY` rows
  lower as local-only IrSource no-ops while remaining present in the
  official-text and raw diagnostic sidecars.

Ninth implementation slice (2026-07-02):

- `wire.expr.map-lookup` now passes the official-text AST candidate gate
  when the map itself is a public/linkage input. This promotes the
  existing linkage-map direct handoff while keeping ledger-state map
  support tied to the explicit ledger-boundary rows promoted below.
- The official-emitter payload validator now uses the encoder-input map
  lookup field names: `mapExpressionId`, `mapType`, `mapInputWireId`,
  `keyExpressionId`, `keyType`, and `keyInputWireId`, plus the ordinary
  expression type/dependency/output fields.
- Ledger map lookups are not treated as pure expressions. They are
  eligible only when represented by the deterministic ledger-read
  boundary metadata and still remain staging candidate text until the
  official serializer/proof ABI exists.
- The linkage-map lookup official-text sidecar remains a staging
  artifact. It carries the `wire.expr.map-lookup` AST-backed candidate
  row and source-reference map, but still keeps `officialZkir: false`,
  `rawZkirEmitted: false`, and `officialFormatFinalized: false`.

Tenth implementation slice (2026-07-02):

- `wire.map-insert` now passes the official-text AST candidate gate for
  non-disclosed map inserts whose map is local to the circuit. This
  promotes the existing working-map direct handoff without itself
  claiming official ledger-state write support.
- The official-emitter payload validator now uses the encoder-input map
  insert field names: `mapName`, `mapValueType`, `keyExpressionId`,
  `keyExpressionInputWireId`, `valueExpressionId`,
  `valueExpressionInputWireId`, and `disclosure`.
- Disclosed ledger map inserts no longer block because of the
  `wire.map-insert` opcode itself. They still require ledger-write
  boundary metadata and remain staging candidate text rather than
  official ZKIR.
- The non-disclosure map-insert official-text sidecar remains a staging
  artifact. It carries the `wire.map-insert` AST-backed candidate row and
  source-reference map, but still keeps `officialZkir: false`,
  `rawZkirEmitted: false`, and `officialFormatFinalized: false`.

Eleventh implementation slice (2026-07-02):

- The official-text candidate scope is widened from
  `pure-public-circuit-v1` to `deterministic-boundary-circuit-v1`.
  The older JSON fields `purePublicCandidate` and
  `phaseScopeCandidateCircuits` remain as compatibility aliases, while
  new `deterministicBoundaryCandidate` and
  `deterministicBoundaryCandidateCircuits` fields expose the current
  meaning.
- `official-ledger-read-deferred` and
  `official-ledger-write-deferred` are no longer structural blockers for
  AST-backed official-text candidate construction. Read-only ledger refs
  and disclosed ledger writes can pass the candidate gate when the
  underlying wires, opcodes, payloads, and boundary metadata validate.
- Read-only ledger fixtures now reach `official-text-candidate-ready`
  with ledger-read wires and `wire.return` rows preserved in the AST and
  candidate sidecar. Simple disclosed ledger writes reach the same gate
  with ledger-write wires and `wire.assign` rows. Disclosed map inserts
  reach the gate through a ledger map wire plus a `wire.map-insert`
  instruction whose payload records `disclosure: true`.
- This is not official ZKIR. The candidate JSON, text sidecars, source
  maps, manifests, and proof index still keep `officialZkir: false`,
  `rawZkirEmitted: false`, and `officialFormatFinalized: false`.
- Witness callbacks, witness callback argument wires, unsupported
  opcodes, unresolved wires, malformed rows, missing payload fields, and
  invalid privacy flows still fail before candidate text can be treated
  as ready.

Map assignment insert promotion slice (2026-07-07):

- Straight-line `MOVE value TO MAP-NAME(KEY) WITH DISCLOSURE` now
  promotes beyond the map-output semantic blocker for direct IrSource
  candidates. The lowerer emits ordinary v2 `output` instructions for
  the already-lowered key and value expression wires, then records
  `map-ledger-write-key` / `map-ledger-write-value` source-map metadata
  with `mapName`, operation/source/semantics fields, the promoted status,
  and the structured-output grouping policy. No synthetic IrSource
  `map_insert` opcode is invented.
- Boundary and proof-runner output-contract rows for non-read-modify
  map assignment inserts now use `promoted-map-output-insert-v1` and
  `accept-structured-map-insert-outputs-v1`. The ABI golden
  `map_insert_abi` pins the promoted status.
- Disclosed `ADD` / `SUBTRACT ... WITH DISCLOSURE` over integer
  `MAP-OF` targets still carry read-modify metadata but remain blocked
  under `blocked-map-output-semantics-not-lowered` and
  `official-irsource-map-insert-read-modify-semantics-not-lowered`. Their
  boundary, `mapWrite`, manifest, proof-index, and redacted validation
  rows now expose `mapReadModifyEvidenceStatus`,
  `mapReadModifyOldValueStatus`, the required `mapLookupEvidence`,
  `map-lookup-selected-value-proof-input`,
  `map-lookup-membership-proof`, and
  `map-lookup-selected-value-membership-binding` evidence list, plus the
  promotion/IrSource blocker fields.
  Non-disclosed or non-ledger map inserts fail closed with precise
  disclosure/ledger-write blockers rather than the old catch-all
  `official-irsource-map-insert-semantics-not-lowered`.

Twelfth implementation slice (2026-07-02):

- `contract.direct-zkir-official-text.json` now carries an
  `officialSerializerContract` object plus summary fields mirrored into
  manifest/proof-index `officialDirectText` summaries and
  `officialDirectBackendReadiness`.
- The contract records the current target scope
  (`deterministic-boundary-circuit-v1`), the source AST format
  (`cabol-official-direct-zkir-text-ast`), the staging text/map formats,
  candidate and future official artifact suffixes (`.zkir.candidate`
  versus `.zkir`), supported candidate opcode/payload rows, candidate
  circuit counts, and fail-closed requirements before official emission.
- It explicitly keeps `candidateIsOfficialZkir: false`,
  `officialGrammarPinned: false`, `officialSerializerImplemented:
  false`, `officialTextEmissionImplemented: false`,
  `readyForOfficialTextEmission: false`, and `readyForOfficialZkir:
  false`. The contract status is
  `blocked-official-zkir-format-unimplemented`, with blockers
  `official-zkir-format-unimplemented`,
  `official-zkir-grammar-unpinned`, and
  `official-zkir-serializer-unimplemented`.
- The official backend readiness object now repeats the serializer
  contract status, grammar-pinned flag, serializer-implemented flag, and
  serializer blockers, so `official-direct-zkir` failure can be
  diagnosed from the manifest without opening candidate sidecars.
- This slice does not invent an official raw ZKIR grammar. Current
  Midnight public documentation still presents Compact/devtools as the
  supported compiler/toolchain path; CABOL therefore keeps official
  direct success blocked until the official `.zkir` grammar or tool
  contract is pinned and validated.

Thirteenth implementation slice (2026-07-02):

- MZK-F now has a machine-readable preflight surface in the serializer
  contract. The contract still reports
  `blocked-official-zkir-format-unimplemented`, but now also records
  `mzkSlice: "MZK-F"`,
  `pinStatus: "blocked-no-public-official-zkir-contract"`, and
  `pinDecisionStatus:
  "awaiting-official-grammar-or-serializer-interface"`.
- The contract exposes the difference between CABOL's staging candidate
  and an official pin: `pinnedOfficialContract`,
  `pinnedOfficialContractVersion`, `officialTextGrammarVersion`, and
  `officialZkirInstructionSetVersion` are `null`;
  `officialLinterContractPinned` and
  `officialSerializerToolContractPinned` are false; and
  `candidateContractRole` is
  `staging-candidate-only-not-official-zkir`.
- Current public Midnight evidence is now explicit in the artifact. The
  public docs say Compact produces ZKIR circuits and uses a ZKIR compiler
  to produce proving keys; tutorials show `compiler/`, `contract/`,
  `keys/`, and `zkir/` output directories; and the Private Party
  tutorial exposes `compact-zkir-lint -r .../zkir` as an optional
  inspection tool with observed circuit summaries such as `(v2, k=...)`.
  The docs pass did not find a public textual ZKIR grammar, so CABOL
  keeps `candidateIsOfficialZkir: false`.
- `officialSerializerPinStatus`,
  `officialSerializerPinDecisionStatus`,
  `pinnedOfficialSerializerContract`,
  `pinnedOfficialSerializerContractVersion`, and
  `officialTextGrammarVersion` are mirrored into
  `officialDirectText` summaries and
  `officialDirectBackendReadiness`, so build tools can classify the
  missing MZK-F pin from the manifest alone.
- This is not MZK-F closure. It removes ambiguity and gives downstream
  tooling a stable failure contract, but MZK-F only closes when CABOL can
  name the actual official grammar or serializer/tool interface version
  and validate candidate output against it.

Fourteenth implementation slice (2026-07-02):

- `Cabol_midnight.Direct_zkir_emit` now exposes a versioned
  `official_serializer_pin` record plus
  `make_official_serializer_pin` for embedding callers that want to pass
  a candidate official grammar/tool contract into the fail-closed
  official-text path.
- The validator classifies four states:
  `no-pin-provided`, `invalid-pin`, `valid-pin-shape-unverified`, and
  `valid-official-pin`. Accepted pin kinds are
  `official-text-zkir-grammar`,
  `official-serializer-command-contract`,
  `official-serializer-library-interface`, and
  `official-zkir-linter-validation-contract`.
- Invalid pins report stable failure atoms. Required structural fields
  are pin kind, contract name, contract version, and authority. Grammar
  pins require a text grammar version; command/library/linter pins
  require a validation command. A verified-official pin must use
  `authority: "midnight-official"`, an official Midnight docs or
  `midnightntwrk` GitHub source URI, and a non-empty content digest.
  Current selected serializer command/library pins are stricter: their
  source URI/ref/digest, crate, IrSource format, and instruction-set
  version must match the selected external contract decision exactly.
- A verified linter-validation pin is official validation evidence, not
  a serializer contract. It sets `officialLinterContractPinned: true`,
  but keeps `pinnedOfficialSerializerContract: null`,
  `officialGrammarPinned: false`, `officialFormatFinalized: false`, and
  adds `official-zkir-serializer-contract-unpinned` until a verified
  grammar, serializer command contract, or serializer library contract
  is also pinned.
- `contract.direct-zkir-official-text.json`,
  `officialDirectText` manifest summaries,
  `officialDirectBackendReadiness`, and
  `contract.proof-artifacts.json` now mirror
  `serializerPinProvided`, `serializerPinValidationStatus`,
  `serializerPinValidationFailures`, `serializerPinValidShape`,
  `serializerPinVerifiedOfficial`, and the provided
  contract/version/kind. Invalid pins report
  `blocked-invalid-official-zkir-contract`; shape-valid but unverified
  pins report `blocked-unverified-official-zkir-contract`.
- The focused Midnight tests cover the default no-pin state, invalid
  missing-field pins, a verified-looking pin rejected for missing digest,
  and an observed `compact-zkir-lint` pin that has valid shape but is
  not verified official, plus a digest-backed official linter pin that
  remains blocked because it is not a serializer contract. Every case
  keeps `candidateIsOfficialZkir: false`, `officialZkir: false`, and
  `rawZkirEmitted: false`.
- This still does not close MZK-F. It gives future official docs/tooling
  a deterministic intake and validation surface. The remaining MZK-F
  work is to identify and pin the actual official grammar/tool contract
  with digest/version evidence.

Fifteenth implementation slice (2026-07-02):

- The serializer-pin contract is now loadable from strict JSON through
  `Cabol_midnight.Direct_zkir_emit.official_serializer_pin_of_string`
  and `official_serializer_pin_from_file`. The file schema is the same
  versioned object emitted by `official_serializer_pin_to_json`:
  `format: "cabol-official-zkir-serializer-pin"`, `version: 1`,
  `target: "MIDNIGHT-ZKIR-V1"`, `pinKind`, `contractName`,
  `contractVersion`, `authority`, optional source/digest/version/
  command fields, and explicit `verifiedOfficial`.
- `cabol compile`, `cabol batch`, and `cabol watch` now carry
  `--midnight-official-serializer-pin FILE`. The default may also come
  from `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN`. Bad JSON, a missing
  file, a wrong format/version/target, or a missing required field fails
  the compile before artifact generation with
  `MIDNIGHT-SERIALIZER-PIN-001`.
- The focused tests now round-trip a verified serializer-command pin
  through the strict JSON loader and prove that it reaches the manifest
  as `pinned-official-zkir-contract` with
  `officialSerializerToolContractPinned: true` and
  `officialFormatFinalized: true`.
- Readiness was tightened: pinning the official serializer contract does
  not imply CABOL has implemented the serializer. Until MZK-G lands the
  actual writer, `officialSerializerImplemented: false`,
  `official-zkir-serializer-unimplemented`, `officialZkir: false`, and
  `rawZkirEmitted: false` remain mandatory.
- This still does not close MZK-F. The compiler can now ingest the real
  official pin once one is selected, but at that point the concrete
  public ZKIR command/library contract had not yet been recorded in
  CABOL's pin metadata.

Sixteenth implementation slice (2026-07-02):

- `contract.midnight-artifacts.json` and
  `contract.proof-artifacts.json` now include
  `officialDirectSerializerToolContract`, a fail-closed preflight
  surface for the future official text serializer lifecycle.
- The contract is derived from `contract.direct-zkir-official-text.json`
  and the optional serializer pin. It records the pin status, pinned
  serializer contract/version, validation command, whether a grammar or
  serializer tool contract is pinned, whether the serializer is
  implemented, and the planned official text artifacts under
  `direct-zkir/official/<circuit>.zkir` and
  `direct-zkir/official/<circuit>.zkir.map.json`.
- The contract also records the candidate inputs the future serializer
  would consume:
  `direct-zkir/official-text/<circuit>.zkir.candidate` and
  `.zkir.candidate.map.json`, plus the ABI/source-reference inputs
  listed in `requiredInputs`.
- Stale text `.zkir` / `.zkir.map.json` files under
  `direct-zkir/official/` are detected and reported by the serializer
  contract. Binary/key stale artifacts remain the responsibility of the
  existing `officialDirectProofArtifacts` lifecycle.
- The serializer contract is intentionally not invoked yet. Even with a
  verified serializer-command pin, the lifecycle reports
  `invoked: false`,
  `invocationStatus: "not-invoked-serializer-unimplemented"`,
  `officialSerializerImplemented: false`, `officialZkir: false`, and
  `rawZkirEmitted: false`.
- This is an MZK-G/MZK-I preparatory slice, not official emission. It
  gives tooling a stable place to inspect the future serializer inputs,
  planned outputs, validation command, and blockers before CABOL is
  allowed to write official `.zkir`.

Seventeenth implementation slice (2026-07-02):

- Serializer-pin source selection is now centralized in
  `Direct_zkir_emit`. Blank
  `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_PIN` values are ignored, a
  non-blank environment path is used as the default, and an explicit
  `--midnight-official-serializer-pin` path overrides the environment.
  An explicit blank CLI path is still treated as explicit input so it
  fails as a bad file path instead of silently falling back.
- Focused tests now cover malformed pin JSON, wrong schema `format`,
  wrong schema `version`, wrong target, missing required fields,
  env-selected bad files, unknown pin kinds, verified pins without
  official source URI, verified pins without content digest, verified
  pins with non-official source URI, and serializer-command pins without
  validation commands.
- The stale official serializer-artifact test now covers both planned
  text outputs:
  `direct-zkir/official/<circuit>.zkir` and
  `direct-zkir/official/<circuit>.zkir.map.json`. The manifest and proof
  index must list them as stale, keep them untrusted for the current
  compile, report
  `status: "stale-official-serializer-artifacts-present"`, and keep
  `invocationStatus: "not-invoked-stale-artifacts-present"`.
- This still does not close MZK-F. CABOL has stronger intake and stale
  artifact evidence, but a real official grammar, command contract, or
  library interface is still required before MZK-G can write official
  text `.zkir`.

Eighteenth implementation slice (2026-07-02):

- `officialDirectSerializerToolContract` now has a dedicated serializer
  tool configuration path separate from the proof-tool configuration.
  Embedding callers can pass `official_serializer_tool_config`; the
  default reads `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL` and
  `CABOL_MIDNIGHT_OFFICIAL_SERIALIZER_TOOL_VERSION_ARG`.
- The serializer contract now reports configured-but-not-run commands,
  missing commands, command discovery, deferred version probing,
  deferred invocation, a structured candidate-input readiness report,
  fake lifecycle status, fake output validation status, and fake
  validation-command status.
- A fake serializer lifecycle can be injected for tests without running
  a real external command and without writing
  `direct-zkir/official/*` files. It first requires the official-text
  candidate input preflight to pass: target/format, backend mode,
  contract agreement, verified serializer pin, pinned serializer
  contract, AST/candidate circuit agreement, candidate and source-map
  paths, source encoder/emitter references, non-empty candidate text,
  AST/candidate digests, source-map line references, and the planned ABI
  sidecar. The ABI sidecar is now checked structurally: top-level ABI
  format/target/contract/version/backend mode, non-official flags,
  `contractInterface.circuits`, `inputAdapterContract.circuits`,
  `declarationAbi.entries`, and `proofPlan.circuits` must all agree
  with the planned candidate circuit list. The candidate sidecars are
  now self-checked as data, not only as named files: preflight
  recomputes candidate text byte length, candidate text line count, the
  MD5 digest over the JSON string payload, source-map line count, source
  mapping row count, and consecutive source-map line numbers. It then
  checks fake version probe success/failure, incompatible versions, fake
  invocation nonzero exit, missing official text `.zkir`, missing
  `.zkir.map.json`, empty text output, stale source-map output, and
  validation-command nonzero exit.
- A follow-up hardening pass fixed the candidate-input failure
  accumulator so every readiness condition is evaluated. Focused tests
  now corrupt the candidate byte length, candidate digest, source-map
  line count, and ABI contract-interface circuit list and require stable
  `candidate-input-*` failures before fake invocation can proceed.
- Fake serializer success remains untrusted evidence only:
  `invoked: false`, `officialZkir: false`, and `rawZkirEmitted: false`
  remain mandatory, and generated manifests/proof indexes report fake
  digests only inside the lifecycle metadata.
- This closes MZK-G.1. MZK-G.2 remains blocked on the real official
  serializer grammar, command contract, or library interface; CABOL still
  does not write official `.zkir`.

Still open in this phase:

- implement the official textual `.zkir` serializer from the explicit
  AST;
- replace the current candidate AST renderer and source-reference
  sidecar with a real official `.zkir` serializer/source map once the
  official grammar or tool contract is locked;
- replace the hard fail-closed `official-direct-zkir` backend with a
  validator-gated path for the first official scope;
- broaden direct malformed-row and AST-node tests as new official
  emitter nodes are introduced;
- define full SSA/merge semantics before accepting multiple sequential
  writes to the same value inside a single branch arm or across nested
  branch groups.

Nineteenth implementation slice (2026-07-02):

- MZK-N/O gained a machine-readable direct-emitter unsupported failure
  surface. Every unsupported expression or operation row in the direct
  plan now keeps the existing `unsupportedReasons` list and also records
  `failurePhase: "emitter-unsupported"`, deterministic
  `MIDNIGHT-DIRECT-*` diagnostic codes derived from the reason atoms,
  public redaction status, source locations,
  target/backend/contract/circuit/artifact context, and per-reason
  diagnostic rows. Supported rows carry empty diagnostic lists and a
  null failure phase.
- Statement expressions use the statement source location; parsed child
  expressions inherit their parent expression's source location. The
  operation table also carries `sourceLocation`, so operation-level
  unsupported diagnostics have the same span surface.
- Circuit-level `emitterReadiness` now aggregates
  `failurePhases`, `diagnosticCodes`, and `unsupportedDiagnostics`, so
  replay, CLI, and LSP consumers do not need to infer the machine phase
  by walking every expression or parsing human messages.
- The draft layer now preserves `emitterSupport` on expression and
  operation instructions. Blocked wire-program and encoder-input
  handoffs therefore retain the original unsupported reason, phase, and
  diagnostic code even though the circuit never reaches raw encoding.
- Focused regression coverage extends the unknown-function-call direct
  fixture: `opaque_hash(source_value)` remains an eligible but
  emitter-blocked circuit, the plan reports
  `MIDNIGHT-DIRECT-UNSUPPORTED-FUNCTION-CALL`, and the blocked
  encoder-input artifact preserves the same `emitter-unsupported`
  phase/code/source-location/context metadata.
- This does not close MZK-N or MZK-O. Non-emitter failure layers, the
  full lowerer-gap inventory, and property expectation forms remain
  open.

Twentieth implementation slice (2026-07-03):

- CABOL's official serializer pin schema now records the public
  `midnightntwrk/midnight-ledger` ZKIR v2 command/library contract:
  source repository ref, crate name/version, IR format, instruction-set
  version, binary tool name, supported CLI subcommands, accepted input
  suffixes, and generated output suffixes.
- The in-tree verified serializer-command pin used by tests now points
  at `midnight-zkir` 2.1.0 on the public `ledger-8` source ref
  `b3551952593f44e82308ca4802bfb849453ea199`, with
  `ir-source-v2.1`, `serde-json-ir-source-v2-generic`, `zkir
  mock-compile <candidate>`, `.zkir` / `.zkir.map.json` / `.json`
  inputs, and `.zkir` / `.zkir.map.json` serializer outputs. `.bzkir`,
  `.prover`, and `.verifier` remain proof-tool outputs, not serializer
  outputs.
- `contract.direct-zkir-official-text.json`,
  `officialDirectText` summaries,
  `officialDirectSerializerToolContract`, and
  `officialDirectBackendReadiness` now surface the pinned source URI,
  digest/ref, crate metadata, IR format, instruction-set version, tool
  name, CLI subcommands, and artifact suffix lists when a verified
  serializer-command pin is supplied.
- Verified serializer command/library pins now require both
  `instructionSetVersion` and `binaryToolName` in addition to the
  validation command. Linter-only pins remain separate and do not pin a
  serializer contract.
- This still does not close MZK-F or MZK-G. CABOL can record the public
  ZKIR contract precisely, but it still has not implemented a writer
  from the typed official-text AST to official `IrSource` JSON, has not
  invoked `zkir mock-compile` on generated output, and still keeps
  `officialSerializerImplemented: false`, `officialZkir: false`, and
  `rawZkirEmitted: false`.

Twenty-first implementation slice (2026-07-03):

- CABOL now emits a first untrusted official-IR-shape sidecar for the
  pure hash fixture:
  `direct-zkir/official-text/<circuit>.ir-source-v2.zkir` plus
  `<circuit>.ir-source-v2.zkir.map.json`.
- The emitted JSON targets the public `midnight-zkir` v2 serde shape:
  `version: { major: 2, minor: 1 }`, `num_inputs`,
  `do_communications_commitment`, and snake-case instruction rows. The
  map sidecar records `ir-source[v2-generic]`,
  `ir-instruction[v2]`, memory slots, source instruction references, and
  per-wire field chunk widths.
- The first supported lowering is deliberately small:
  public `Bytes<N>` inputs scalarize into v2 field chunks using the
  observed Midnight rule of a leading remainder chunk followed by
  31-byte chunks; `Bytes<32>` therefore records `[1, 31]` /
  `[8, 248]`. The writer emits `constrain_bits`, `load_imm`,
  `declare_pub_input`, `pi_skip`, `copy`, `persistent_hash`, and
  `output` for the pure hash commitment shape. Exact `pad(N, "...")`
  byte constants lower to `load_imm` only when the literal is not
  overwide. References to working values are lowered with a deterministic
  deferred pass so assignment rows can bind the value before return
  references are emitted.
- `contract.direct-zkir-official-text.json`,
  `officialDirectText` summaries, and
  `contract.midnight-artifacts.json` now report
  `officialIrSourceJsonWriterImplemented: true`,
  `officialIrSourceJsonExternalValidationImplemented: false`,
  `officialIrSourceJsonCandidateReadyCircuitCount`, the candidate file
  paths, and `directZkirOfficialIrSourceCandidateFileStatus`.
- At this slice boundary MZK-G remained open. The files lived under
  `direct-zkir/official-text/`, not `direct-zkir/official/`; they were
  not passed to `zkir mock-compile`; `officialSerializerImplemented`
  remained false; `official-zkir-output-validation-unimplemented`,
  `officialZkir: false`, and `rawZkirEmitted: false` remained
  mandatory.

Twenty-second implementation slice (2026-07-03):

- The official serializer candidate-input preflight now treats
  `direct-zkir/official-text/<circuit>.ir-source-v2.zkir` and its map as
  required inputs alongside the older human-readable staging candidate.
- Per-circuit readiness checks cover the expected IRSource path and map
  path, v2.1 JSON version, non-empty text, digest match,
  `officialIrSourceJsonCandidateValidation`, `num_inputs`, instruction
  presence, map digest, memory layout, and instruction mappings. Stable
  failure reasons include
  `candidate-input-irsource-digest-mismatch:<circuit>`,
  `candidate-input-irsource-validation-not-ready:<circuit>`,
  `candidate-input-irsource-json-shape-invalid:<circuit>`, and
  `candidate-input-irsource-map-invalid:<circuit>`.
- `officialDirectSerializerToolContract` planned outputs and required
  inputs now name `candidateIrSourceJson` and `candidateIrSourceMap`, so
  downstream tooling can see the exact artifact that future
  `zkir mock-compile <candidate>` validation must consume.
- At this slice boundary MZK-G remained open: the validator preflight
  was local and structural; CABOL did not invoke `zkir mock-compile`,
  did not promote files into `direct-zkir/official/`, and kept
  `officialZkir: false` and `rawZkirEmitted: false`.

Twenty-third implementation slice (2026-07-03):

- CABOL now has a real external IrSource validator lifecycle for
  configured serializer commands. The backend runs the configured
  command's version probe, then invokes
  `<serializer> mock-compile <candidate-irsource-json>` for each planned
  official IrSource candidate when the compile is in
  `official-direct-zkir`, the serializer pin is verified, candidate
  preflight passes, the validator command exists, and no stale official
  artifacts are present.
- `officialDirectSerializerToolContract` and
  `contract.proof-artifacts.json` now embed an
  `externalIrSourceValidation` report with captured command lines,
  stdout, stderr, exit codes, per-circuit validation rows, validator
  invocation flags, `externalIrSourceValidationStatus`,
  `externalIrSourceValidationCommandStatus`, `validatedCircuitCount`,
  `readyForPromotion`, and `promoted: false`.
- Stable not-run and failure states now distinguish not requested,
  fake-lifecycle configured, stale official artifacts, missing tool
  configuration, missing command, invalid candidate inputs, missing
  validation-command evidence, missing candidate files, failed version
  probe, failed `mock-compile`, and successful validation without
  promotion.
- At this slice boundary the focused Midnight test suite covered three
  real-command paths:
  version probe plus successful `mock-compile`,
  version probe success plus failed `mock-compile`, and version probe
  failure. The success case reports
  `candidate-validated-not-promoted`, `readyForPromotion: true`, and
  `promoted: false`; it still keeps `officialZkir: false` and
  `rawZkirEmitted: false`.
- At this slice boundary MZK-G remained open. CABOL had not selected a
  default official validator discovery policy, had not promoted
  validated candidate output into `direct-zkir/official/`, had not made
  `direct-zkir/official/*.zkir` trusted for the current compile, and had
  not implemented the `.bzkir` / prover-key / verifier-key lifecycle.

Twenty-fourth implementation slice (2026-07-03):

- Successful configured external IrSource validation now triggers a
  conservative current-compile promotion step for the first pure hash
  shape. CABOL copies
  `direct-zkir/official-text/<circuit>.ir-source-v2.zkir` and its map to
  `direct-zkir/official/<circuit>.zkir` and
  `direct-zkir/official/<circuit>.zkir.map.json` only after version
  probing and `mock-compile` succeed.
- Promotion refuses to overwrite pre-existing official files, writes via
  temporary files before rename, records
  `officialTextPromotionStatus: promotion-succeeded`,
  `officialTextPromotionSucceeded: true`, `promotedOfficialArtifacts`,
  byte lengths, file MD5 digests, and per-circuit promotion rows.
- `officialDirectProofArtifacts` now treats promoted text/map files as
  `trustedForCurrentCompile: true` with
  `generationStatus: promoted-current`, while `.bzkir`, prover, and
  verifier rows remain absent with
  `generationStatus: not-generated-binary-key-lifecycle`.
- The official backend still fails closed:
  `officialZkir: false`, `rawZkirEmitted: false`,
  `officialDirectProofArtifacts.status:
  official-text-promoted-binary-key-lifecycle-blocked`, and
  `binary-zkir-key-lifecycle-unimplemented` remain mandatory.
- At this slice boundary, this advanced MZK-G for the first pure hash
  text/map artifact only. MZK-G remained open for broader pure subset
  coverage and default official validator selection; MZK-H/MZK-I still
  had no current binary ZKIR or key generation evidence until the next
  slice.

Twenty-fifth implementation slice (2026-07-03):

- CABOL now has a real configured proof artifact lifecycle after
  validated official text/map promotion. The backend computes the
  lifecycle once per compile and shares that immutable evidence between
  `contract.midnight-artifacts.json` and
  `contract.proof-artifacts.json`, so manifest generation cannot invoke
  the tool twice or reclassify current outputs as stale.
- The command contract for this slice is explicit:
  `<tool> compile <official.zkir> <official.zkir.map.json>
  <contract.midnight-abi.json> <out.bzkir> <out.prover>
  <out.verifier>`. CABOL probes `<tool> <version-arg>` first, then runs
  one compile command per promoted circuit. The ABI sidecar carries the
  proof plan input for this contract.
- A successful lifecycle records
  `externalProofToolLifecycleStatus: external-proof-artifacts-generated`,
  `toolVersionProbeStatus: version-probe-succeeded`,
  `toolInvocationStatus: proof-artifact-generation-succeeded`,
  the captured command line/stdout/stderr/exit code, generated paths,
  byte lengths, MD5 digests, and `generationStatus:
  generated-current` / `trustedForCurrentCompile: true` for `.bzkir`,
  prover-key, and verifier-key rows. Promoted `.zkir` and map rows stay
  `promoted-current`.
- Failure remains fail-closed. Version-probe failure prevents
  invocation, missing/empty outputs are rejected after invocation, stale
  pre-existing official files still block before overwrite, and the
  manifest records stable `official-proof-tool-*` failure codes. Fake
  proof lifecycle tests remain test-only and untrusted.
- At this slice, even when text/map/binary/key artifacts were current
  and trusted, CABOL still kept `officialZkir: false` and
  `rawZkirEmitted: false`. `officialDirectBackendReadiness`, the
  serializer contract, and proof artifact index advanced the remaining
  blocker to proof-runner replay. Later proof-runner and success
  promotion slices build on this MZK-I artifact lifecycle.

Twenty-sixth implementation slice (2026-07-03):

- CABOL now records an `officialDirectProofRunner` contract after the
  proof artifact lifecycle has produced trusted current `.zkir`, map,
  `.bzkir`, prover-key, and verifier-key rows. This is a static
  readiness contract, not proof generation.
- The proof-runner configuration is explicit:
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER` selects the command and
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_VERSION_ARG` selects the
  version argument, defaulting to `--version`. CABOL probes the runner
  only after proof artifacts are trusted, so missing or failed proof
  artifacts do not trigger a runner check.
- The runner contract derives `proofRunnerInputContract` from
  `contract.midnight-abi.json` / `inputAdapterContract`. It records each
  circuit's entry arguments, ledger snapshots, witness returns, required
  witness-return count, total `requiredReplayInputCount`, and
  `runtimeInputValueStatus: not-supplied-by-compile`.
- The failure/status vocabulary is now precise at the runner gate:
  `blocked-before-proof-artifacts`, `proof-runner-tool-not-configured`,
  `proof-runner-tool-missing`, `proof-runner-version-probe-failed`, and
  `proof-runner-contract-ready-runtime-inputs-required`. On successful
  version probe, `readyForReplay: true` means the static artifacts and
  runner are ready for a future replay file; `proofGenerationInvoked`
  and `verificationInvoked` remain false.
- `officialDirectProofArtifacts` now mirrors the runner gate instead of
  emitting the broad `official-proof-runner-unimplemented` blocker. Its
  generated-artifact statuses distinguish runner inputs required,
  runner not configured, runner missing, and runner version-probe
  failure while keeping `officialZkir: false` and `rawZkirEmitted:
  false`.
- Focused lifecycle coverage exercises three runner states on top of
  successful delegated proof artifacts: configured runner/version probe
  success, no runner configured, and runner version-probe failure. The
  fake runner exits with an error for any invocation other than the
  version probe, proving that compile-time manifest generation still does
  not run proof generation or verification.

Twenty-seventh implementation slice (2026-07-03):

- CABOL now accepts an optional proof-runner replay input path through
  embedding configuration or `CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT`.
  Without that input, the previous
  `proof-runner-contract-ready-runtime-inputs-required` state remains
  unchanged.
- When replay is requested, CABOL writes a provisional
  `contract.proof-artifacts.json` carrying the pre-runner readiness
  result, then invokes the final runner lifecycle against that real
  artifact-index path. The final manifest and proof index are then
  overwritten with the completed replay evidence.
- Replay validation recognizes `contract.midnight-replay-input.json`
  shape: target, contract, backend mode, circuit, optional ABI digest,
  optional proof-artifact-index digest, `entryArguments`,
  `ledgerSnapshots`, and `witnessReturns`. It validates required,
  duplicate, and extra inputs by case-insensitive, hyphen/underscore
  normalized Compact/source name, checks exact/max byte widths from the
  ABI boundary rows, checks unsigned integer shape for `Uint<N>` values,
  checks scalar `Field` decimal strings against the pinned Compact v1
  maximum field value, checks booleans, and redacts payloads from
  manifest output.
  Entry arguments and ledger snapshots are classified as
  `input-adapter`; witness returns are classified as `proof-setup`.
- The configured runner is invoked only after proof artifacts are
  trusted, the runner version probe succeeds, the provisional proof index
  exists, and replay input validation passes:
  `<runner> prove-and-verify <contract.midnight-abi.json>
  <contract.proof-artifacts.json> <replay-input.json>
  <proof-output.json> <verification-output.json>`.
- Proof output must be present and non-empty. Verification output must be
  present, non-empty, valid JSON, and carry `verified: true` or
  `success: true`; if it names a circuit, that circuit must match the
  replay input circuit. The manifest records command stdout/stderr/exit
  status, output file status/digest/size, `proofGenerationInvoked`,
  `verificationInvoked`, `proofRunnerSucceeded`, and
  `proofRunnerOutputValidationStatus`.
- New runner statuses include
  `proof-runner-replay-input-validation-failed`,
  `proof-runner-invocation-failed`,
  `proof-runner-output-validation-failed`,
  `proof-runner-verifier-rejected`, and
  `proof-runner-prove-and-verify-succeeded-untrusted`. Even the
  succeeded state keeps `officialZkir: false` and `rawZkirEmitted:
  false`, with the blocker
  `official-success-disabled-unverified-proof-runner-contract`.
- Focused coverage now includes successful pure hash fake replay,
  overwide `Bytes<32>` public input rejection before invocation, runner
  nonzero `prove-and-verify` exit, and verifier rejection. Remaining
  fake-runner negatives are listed under MZK-J.

Twenty-eighth implementation slice (2026-07-03):

- CABOL now writes a standalone
  `contract.midnight-proof-runner-replay.json` artifact for the
  proof-runner lifecycle. This artifact is deliberately not a runner
  input, so it does not create a circular proof-index digest dependency.
- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now expose `officialDirectProofRunnerReplayArtifact` and
  `officialDirectProofRunnerReplayArtifactStatus`, making the replay
  artifact discoverable from the manifest/proof index alone.
- The replay artifact records the target, contract, backend mode, source
  artifact names, runner status, version-probe status, optional tool
  version, replay input path, replay input validation status, runtime
  input status, proof/verification output status, output file metadata,
  redaction policy, deterministic runner inputs, the full
  `officialDirectProofRunner` object, and failure codes.
- Focused coverage now checks that the artifact exists for both static
  readiness and successful fake replay, records redaction policy,
  preserves the proof-index source artifact name, captures invocation and
  verifier-success booleans, and is referenced from both manifest and
  proof index.

Twenty-ninth implementation slice (2026-07-03):

- The standalone proof-runner replay artifact now carries a stable v1
  `schemaContract` with the required replay-facing top-level fields and
  digest algorithm.
- It exposes a top-level `machineStatus` object with `phase`, `code`,
  `status`, `outcome`, invocation booleans, and `officialSuccessAllowed:
  false`, so property replay can assert machine fields without scraping
  human messages or nested runner data.
- It records `sourceArtifactStatuses` and `artifactDigests` for the
  Midnight ABI, the provisional proof index consumed by the runner, the
  replay input, proof output, and verification output. The proof index is
  deliberately named `preReplayProofArtifactIndex` because the final
  proof index references the replay artifact and must not be folded into
  the replay artifact digest dependency.
- It adds `commandSummaries` with stable v1 version-probe and
  proof-runner command rows. Each row records kind, plan/result
  presence, executed state, status, exit code, command length/digest,
  stdout/stderr byte lengths/digests, digest algorithms, and a redaction
  policy. Raw command strings are retained as non-stable artifact
  evidence; full captured stdout/stderr are not retained in the embedded
  `officialDirectProofRunner` object. Public manifest, proof-index, and
  replay-artifact embeddings recursively replace those fields with
  length/digest redaction metadata.
- It adds a `propertyReplay` object with generator-free replay intent,
  assertable phase/code/status/outcome fields, private-payload redaction
  policy, and stable field names for the future generated PBT replay
  runner.
- Focused coverage now checks static readiness, successful replay, and
  overwide public input rejection through the standalone artifact's
  schema, machine-status, digest, command-summary, and property-replay
  fields.

Thirtieth implementation slice (2026-07-03):

- CABOL now models an explicit verified proof-runner contract gate in
  the official proof-runner configuration. Embedding callers can set
  `contract_verified` plus optional contract name, version, and
  authority metadata; environment-driven configuration also exposes
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERIFIED`,
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_NAME`,
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_VERSION`, and
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_AUTHORITY`.
- The default remains fail-closed and untrusted. A replay that validates
  inputs, invokes `prove-and-verify`, and receives verifier-success
  output still records
  `proof-runner-prove-and-verify-succeeded-untrusted`,
  `proofRunnerSuccessTrusted: false`, and
  `officialSuccessGateStatus:
  blocked-unverified-proof-runner-contract` unless the runner contract
  was explicitly marked verified.
- When the same replay succeeds under verified runner-contract metadata,
  the runner contract records
  `proof-runner-prove-and-verify-succeeded-verified`,
  `runnerContractStatus: verified-official-proof-runner-contract`,
  `proofRunnerSuccessTrusted: true`, and
  `officialSuccessGateStatus: proof-runner-success-trusted`.
  `officialDirectProofArtifacts` mirrors this as
  `official-proof-artifacts-generated-proof-runner-succeeded-verified`
  and the standalone replay artifact reports `outcome:
  success-verified`.
- At this slice, the top-level official backend still did not promote.
  The manifest, proof index, readiness object, and replay artifact kept
  `officialZkir: false`, `rawZkirEmitted: false`, and
  `officialSuccessAllowed: false`. The trusted replay state advanced
  the remaining readiness blocker to
  `official-direct-backend-availability-not-promoted` with
  `officialSuccessPromotionStatus:
  blocked-before-official-backend-promotion`.
- Focused coverage now checks both sides of the gate: the existing
  successful replay remains untrusted by default, while an opt-in
  verified runner contract records trusted success metadata, contract
  identity fields, `success-verified` replay outcome, and the explicit
  backend-promotion blocker. The generated
  `midnight-proof-runner-replay-schema` property also covers the
  verified-success machine outcome alongside static readiness,
  untrusted success, and overwide public-input rejection.

Thirty-first implementation slice (2026-07-03):

- CABOL now derives a final official-direct success decision after the
  proof-runner lifecycle. The decision is true only for
  `official-direct-zkir` compiles where official text/map promotion
  succeeded, delegated `.bzkir` / prover-key / verifier-key generation
  succeeded, replay input validation passed, proof generation and
  verifier acceptance succeeded, and the proof-runner status is
  `proof-runner-prove-and-verify-succeeded-verified` with no runner
  blockers.
- When that decision is true, CABOL rewrites the final diagnostics,
  `contract.midnight-ir.json`, direct comparison artifact, replay
  artifact, manifest, and proof index from the promoted state. The final
  compile result no longer carries `MIDNIGHT-BACKEND-MODE-UNAVAILABLE`;
  it records an info-level
  `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-ZKIR` diagnostic instead.
- The promoted manifest/proof index now report
  `backendModeStatus: selected`,
  `effectiveBackendMode: official-direct-zkir`,
  `officialDirectAvailable: true`, `officialZkir: true`,
  `rawZkirEmitted: true`, and `officialDirectBackendReadiness.status:
  official-direct-zkir-ready`. The standalone replay artifact reports
  `officialSuccessAllowed: true` and
  `officialSuccessPromotionStatus: promoted-official-direct-zkir`.
- Failed, missing, untrusted, stale, overwide, verifier-rejected, and
  unverified-runner paths remain fail-closed. They continue to report
  unavailable official mode and retain the existing machine failure
  phases and blockers.
- Focused coverage now asserts that the verified pure hash fake-runner
  path returns `has_errors = false`, clears the unavailable backend
  diagnostic, sets final official flags to true, and keeps the untrusted
  replay path blocked. The generated
  `midnight-proof-runner-replay-schema` property also asserts that only
  the verified-success scenario has `officialZkir: true`,
  `rawZkirEmitted: true`, and `officialSuccessAllowed: true`.

Thirty-second implementation slice (2026-07-03):

- CABOL now promotes the first scalar read-only `LEDGER-STORAGE` return
  circuit through the same verified official-direct lifecycle as the
  pure-hash milestone. The direct IrSource candidate treats `Uint<N>` as
  a single public proof field constrained to N bits and initializes
  `ledgerReadWireIds` as `ledger-snapshot` proof inputs rather than
  ordinary entry arguments.
- Focused coverage compiles `READ-ONLY-LEDGER-DIRECT` with a
  `ledgerSnapshots` replay input for `current_value`, delegates
  `.bzkir`, prover-key, and verifier-key generation through the fake
  official tool, runs a verified fake proof runner, and asserts final
  manifest, proof index, replay artifact, official-text, IrSource map,
  binary/key, proof, and verification artifacts for `read_value`.
- The generated
  `midnight-proof-runner-replay-schema` property now has a fifth default
  deterministic scenario, `verified-ledger-success`. It asserts the
  read-only ledger replay contract, the redacted
  `ledgerSnapshots/current_value` input row, `input-adapter` failure
  phase metadata for that row, and the same final
  `officialZkir: true` / `rawZkirEmitted: true` promotion policy as the
  pure verified path.
- This is still only a scalar ledger-read promotion. Byte-vector,
  group, and map lookup ledger reads, the negative ledger snapshot
  replay matrix, disclosed writes, witness/private inputs, and the full
  bulletin-board flows remain open MZK-K/MZK-L/MZK-M work.

Thirty-third implementation slice (2026-07-03):

- Official proof-runner replay validation now enforces the upper bound
  for `Uint<N>` replay values using decimal-string comparison rather
  than native integers, so values such as `2^64` for `Uint<64>` are
  rejected as local `input-adapter` failures before proof generation.
- Focused coverage for the promoted scalar read-only ledger circuit now
  checks missing, extra, duplicate, wrong-domain, negative, and overflow
  `ledgerSnapshots` rows. Each case runs under verified runner-contract
  metadata with a runner script that would fail if `prove-and-verify`
  were invoked, then asserts
  `proof-runner-replay-input-validation-failed`, stable machine codes,
  redacted payload reporting, no proof/verifier invocation, no proof
  output file, and `officialZkir: false` / `rawZkirEmitted: false`.
- The generated
  `midnight-proof-runner-replay-schema` property now has a sixth default
  deterministic scenario, `ledger-snapshot-overflow`, proving the same
  scalar range failure through the replay artifact contract.
- At this scalar slice boundary, group and map lookup reads were still
  future work. Qualified group-leaf reads are now covered by the
  thirty-sixth slice below; map lookup reads still need a real official
  proof representation before their replay boundary can be connected to
  generated proof-runner artifacts.

Thirty-fourth implementation slice (2026-07-03):

- CABOL now promotes a byte-vector read-only `LEDGER-STORAGE` return
  circuit through the verified official-direct lifecycle. The focused
  `READ-ONLY-LEDGER-BYTES` fixture uses
  `01 LEDGER-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES` and
  `GOBACK RETURNING LEDGER-KEY`, supplies `ledger_key` through
  `ledgerSnapshots`, and reaches `officialZkir: true` /
  `rawZkirEmitted: true` only after official text/map promotion,
  delegated `.bzkir`/key generation, replay validation, proof
  generation, verifier success, and verified runner-contract metadata.
- The v2 `IrSource` map for `read_key` now pins the byte-vector
  scalarization contract: the ledger snapshot binding is
  `ledger-snapshot`, the compact type is `Bytes<32>`, field byte widths
  are `[1, 31]`, and field bit widths are `[8, 248]`.
- Focused replay coverage rejects 31-byte, 33-byte, and wrong-domain
  byte-vector `ledgerSnapshots` rows before proof-runner invocation,
  records stable `input-adapter` machine codes, redacts raw replay
  payloads, writes no proof output, and keeps `officialZkir: false` /
  `rawZkirEmitted: false`.
- The generated
  `midnight-proof-runner-replay-schema` property now has eight default
  deterministic scenarios. The new byte-vector scenarios are
  `verified-ledger-bytes-success` and
  `ledger-bytes-short-snapshot`, proving both the redacted
  `ledgerSnapshots/ledger_key` replay row and the exact-width failure
  through the standalone replay artifact contract.

Thirty-fifth implementation slice (2026-07-03):

- ABI and proof-boundary rows for `MAP-OF` declarations now carry a
  structured `mapBoundary` object with typed `key` and `value` boundary
  metadata. The same metadata is mirrored into `localProofInputs`,
  proof-plan/input-adapter rows, ABI goldens, and redacted replay reports.
- Official proof-runner replay validation now understands
  `boundaryKind: "map"` ledger snapshots. A replay value must contain
  `mapEntries`, each entry must be an object with `key` and `value`
  payloads, those payloads are recursively checked against the declared
  key/value boundary domains, and duplicate normalized map keys are local
  `input-adapter` failures. The new focused coverage checks valid
  map-shaped ledger snapshots plus missing `mapEntries`, short byte keys,
  negative unsigned values, and duplicate normalized keys, while also
  asserting that raw key/value payloads stay redacted.
- This slice deliberately does not promote official map lookup circuits.
  The current v2 IrSource scalarization supports scalar and fixed-byte
  public ledger snapshots, but it does not yet encode map-root binding,
  membership/non-membership evidence, duplicate-key semantics, or the
  selected lookup key as proof data. Generated proof-runner replay
  scenarios therefore remain limited to promoted scalar/byte official
  artifacts until map lookup has an honest official lowering.

Thirty-sixth implementation slice (2026-07-03):

- CABOL now promotes a qualified group-leaf read-only
  `LEDGER-STORAGE` return circuit through the verified official-direct
  lifecycle. The focused `READ-ONLY-LEDGER-GROUP-LEAF` fixture declares
  `01 ACCOUNT-STATE` with elementary ledger fields and returns
  `ACCOUNT-NONCE OF ACCOUNT-STATE`; replay supplies the leaf compact
  name `account_nonce` through `ledgerSnapshots`, and the compile reaches
  `officialZkir: true` / `rawZkirEmitted: true` only after official
  text/map promotion, delegated `.bzkir`/key generation, replay
  validation, proof generation, verifier success, and verified
  runner-contract metadata.
- The manifest and proof metadata preserve the group leaf boundary:
  `sourceName` remains `ACCOUNT-NONCE`, `compactName` remains
  `account_nonce`, and `groupPath` records `ACCOUNT-STATE`. The v2
  IrSource map for `read_nonce` records the leaf as a
  `ledger-snapshot` input with `[64]` field-bit width.
- Whole-group returns are now rejected before official emission:
  `GOBACK RETURNING ACCOUNT-STATE` produces `MIDNIGHT-GROUP-001`
  instead of silently treating the group name as an unbound scalar
  `Field`. Structured whole-group ABI returns remain a future design
  item; disclosed group writes remain MZK-L work beyond the simple
  direct-handoff leaf-ordering fixture.

Thirty-seventh implementation slice (2026-07-03):

- Proof-runner verifier output validation is now schema-sensitive. A
  successful `prove-and-verify` invocation must produce a non-empty proof
  output plus well-formed verification JSON with a `circuit` equal to the
  replayed circuit and a Boolean `verified` or `success` field. Missing
  proof output, empty verification output, invalid verification JSON,
  missing circuit, circuit mismatch, and missing success flag are all
  classified as `proof-runner-output-validation-failed` with stable
  `official-proof-runner-*` failure codes.
- A schema-valid verifier result with `verified: false` or
  `success: false` remains a distinct
  `proof-runner-verifier-rejected` machine state, so local output schema
  failures do not get confused with verifier rejection.
- Focused fake-runner coverage now proves those output-schema failures
  invoke proof generation and verification, keep `officialZkir: false`
  and `rawZkirEmitted: false`, record `proof-output` machine phase in
  `contract.midnight-proof-runner-replay.json`, and block official
  success promotion.

Thirty-eighth implementation slice (2026-07-03):

- Official proof-runner replay input validation now treats the top-level
  replay schema version as part of the fail-closed contract. The accepted
  replay input shape requires integer `version: 1`; missing versions,
  string versions, and future integer versions all fail with
  `official-proof-runner-replay-version-mismatch`.
- Version failures are classified as
  `proof-runner-replay-input-validation-failed` in the manifest, proof
  index, and standalone `contract.midnight-proof-runner-replay.json`
  artifact. They keep the machine phase at `input-adapter`, block before
  runner invocation, leave `proofGenerationInvoked` and
  `verificationInvoked` false, and keep `officialZkir`/`rawZkirEmitted`
  false even when the fake runner contract is marked verified.
- Redacted replay payload summaries now preserve the replay `version`
  field, so property replay and schema-audit tooling can distinguish a
  missing version from a wrong-typed or unsupported version without
  exposing private payload values.

Thirty-ninth implementation slice (2026-07-03):

- Replay inputs that explicitly carry `midnightAbiDigest` or
  `proofArtifactIndexDigest` now fail closed unless the field is a string
  matching either the current legacy MD5 artifact digest or the current
  SHA-256 artifact digest. Non-string digest fields are no longer treated
  as absent optional metadata.
- Focused fake-runner coverage proves stale ABI digest, stale
  proof-artifact-index digest, and wrong-typed ABI digest inputs all become
  `proof-runner-replay-input-validation-failed` before proof generation.
  The manifest, proof index, and standalone replay artifact preserve only
  redacted digest metadata, keep the machine phase at `input-adapter`, and
  keep `officialZkir` / `rawZkirEmitted` false.
- This hardens the current optional replay digest guard. It does not yet
  close the final real-runner digest-binding work: once the official runner
  format is pinned, CABOL still needs to bind replay input, `.bzkir`,
  prover/verifier keys, proof output, verification output, and command
  summary evidence into the accepted runner contract.

Fortieth implementation slice (2026-07-03):

- The v2 `IrSource` writer now lowers the first non-hash pure public
  official success shape: a public scalar `IF` whose condition is a
  `Uint<64>` comparison and whose `then` / `else` arms both
  `GOBACK RETURNING` compatible public values.
- The lowering maps the CABOL official-text AST `wire.expr.binary-op`
  comparison to upstream ZKIR `less_than` and maps `wire.branch` to
  upstream `cond_select` plus `output`. Branch arm returns are marked as
  consumed so the later linear pass does not emit both return arms.
- A new verified fake-runner lifecycle fixture compiles
  `PURE-BRANCH-OFFICIAL.choose` with integer replay arguments, promotes
  validated `choose.zkir` / source-map artifacts, generates `.bzkir`,
  prover, and verifier artifacts, runs proof replay, and records
  `officialZkir: true`, `rawZkirEmitted: true`, and
  `backendModeStatus: selected`.
- This intentionally does not implement general branch semantics.
  Branch-local assignments followed by a post-branch return, mutable
  state merge across arms, private-tainted conditions, non-return arms,
  and wider branch shapes remain outside the official IrSource subset
  until they have explicit typed lowering and replay evidence.

Forty-first implementation slice (2026-07-03):

- The v2 `IrSource` writer now lowers the first boolean unary operation
  in a promoted official path. `wire.expr.unary-op` with
  `operatorKind: "not"` or `operator: "!"` is accepted only when the
  operand and result are both `Boolean`; it emits upstream ZKIR `not`,
  binds the expression output as `unary-op-output`, and rejects missing,
  non-Boolean, or non-scalar shapes with explicit
  `official-irsource-unary-op-*` blockers.
- A new verified fake-runner lifecycle fixture compiles
  `PURE-UNARY-OFFICIAL.choose_different`, whose CABOL source contains
  `IF NOT (LEFT-VALUE EQUAL RIGHT-VALUE)`. The official IrSource path
  lowers the equality to `test_eq`, the unary guard to `not`, and the
  two returning branch arms to `cond_select` plus `output`.
- The replay fixture supplies integer `left_value` / `right_value`
  entry arguments, promotes `choose_different.zkir` and source-map
  artifacts, generates `.bzkir`, prover, and verifier artifacts, runs
  proof replay under explicitly verified fake-runner metadata, and
  records `officialZkir: true`, `rawZkirEmitted: true`, and
  `backendModeStatus: selected`.
- This intentionally does not implement unary over integer/byte values,
  arithmetic lowering, expression-level conditionals, mutable branch
  merge, branch-local assignment joins, or map lookup proof semantics.
  Those remain separate MZK-G/MZK-K slices because they need explicit
  width, overflow, and proof-boundary contracts.

Forty-second implementation slice (2026-07-03):

- The v2 `IrSource` writer now lowers typed literal expression rows.
  Boolean literals emit `load_imm` with `00` or `01`; `Uint<N>`
  literals emit fixed-width big-endian immediate bytes and reject
  malformed, negative, or overwide payloads; exact `Bytes<N>` literals
  preserve their decoded payload bytes; padded byte literals append zero
  bytes to the declared width. All literal outputs are bound in the
  IrSource memory map with literal-specific binding kinds.
- A new verified fake-runner lifecycle fixture compiles
  `PURE-LITERAL-OFFICIAL.zero_or_value`, whose CABOL source contains
  `IF INPUT-VALUE EQUAL 0`. The official IrSource path lowers the
  unsigned integer literal to `load_imm` with
  `imm: "0000000000000000"`, lowers equality to `test_eq`, and lowers
  the two returning branch arms to `cond_select` plus `output`.
- The replay fixture supplies integer `input_value` / `fallback_value`
  entry arguments, promotes `zero_or_value.zkir` and source-map
  artifacts, generates `.bzkir`, prover, and verifier artifacts, runs
  proof replay under explicitly verified fake-runner metadata, and
  records `officialZkir: true`, `rawZkirEmitted: true`, and
  `backendModeStatus: selected`.
- This still does not implement arithmetic expressions, expression-level
  conditionals, mutable branch assignment joins, rejection/assertion
  semantics in IrSource, or map lookup proof semantics.

Forty-third implementation slice (2026-07-03):

- The v2 `IrSource` writer now lowers Boolean binary `AND` and `OR`
  rows for the promoted pure branch-return subset. The lowerer accepts
  only `Boolean` left operand, right operand, and result metadata with a
  one-bit output. `AND` emits `cond_select` as `left ? right : false`
  after loading `false` as `imm: "00"`; `OR` emits `cond_select` as
  `left ? true : right` after loading `true` as `imm: "01"`. Missing
  type metadata, non-Boolean operands, and non-scalar outputs block with
  `official-irsource-binary-op-boolean-*` diagnostics before promotion.
- A new verified fake-runner lifecycle fixture compiles
  `PURE-BOOLEAN-BINARY-OFFICIAL.choose_logic`, whose CABOL source uses a
  composite guard with both `(A EQUAL B) AND (...)` and
  `(... OR ...)`. The official IrSource path lowers equality to
  `test_eq`, greater-than to `less_than` with reversed operands, Boolean
  `AND` / `OR` to `cond_select` plus `load_imm`, and the two returning
  branch arms to `cond_select` plus `output`.
- The replay fixture supplies six integer entry arguments, promotes
  `choose_logic.zkir` and source-map artifacts, generates `.bzkir`,
  prover, and verifier artifacts, runs proof replay under explicitly
  verified fake-runner metadata, and records `officialZkir: true`,
  `rawZkirEmitted: true`, and `backendModeStatus: selected`.
- This still does not implement arithmetic expressions, expression-level
  conditionals, mutable branch assignment joins, rejection/assertion
  semantics in IrSource, non-Boolean binary operands, or map lookup proof
  semantics.

Forty-fourth implementation slice (2026-07-03):

- Ledger `MAP-OF` lookup expressions now emit explicit
  `mapLookupEvidence` metadata in the direct boundary, ABI proof plan,
  input-adapter contract, and proof-runner input contract. The first
  covered source shape is `LEDGER-MAP-LOOKUP.lookup_balance`, where
  `BALANCES(ACCOUNT-KEY)` lowers to the existing map lookup expression
  and records `balances` as the ledger snapshot, `account_key` as the
  selected key expression, `Bytes<32>` as the key domain, and `Uint<64>`
  as the selected value domain.
- The evidence row is deliberately a proof-boundary contract, not a
  promotion. It is marked
  `blocked-map-lookup-evidence-not-lowered`, keeps raw replay map
  payloads redacted, and lists the still-required evidence vocabulary:
  selected-key binding, selected-value binding, map-root or snapshot
  commitment, membership evidence, non-membership policy,
  duplicate-key rejection, and value-domain checks.
- Focused Midnight coverage now asserts the evidence row appears in
  `contract.direct-zkir-boundary`-style metadata, the Midnight ABI
  `proofPlan`, the `inputAdapterContract`, and the proof-runner input
  contract without increasing `requiredReplayInputCount`; the selected
  key and map snapshot still come from existing entry arguments and
  `ledgerSnapshots`.
- This still does not lower map lookup evidence into v2 `IrSource`,
  promote a map lookup to official `.zkir`, produce map-root/digest
  proof inputs, or compare direct map lookup behavior against
  Compact-managed artifacts.

Forty-fifth implementation slice (2026-07-03):

- Backend official replay input validation now consumes
  `mapLookupEvidence` rows for the simple public selected-key case. For
  `LEDGER-MAP-LOOKUP.lookup_balance`, the replay adapter requires
  `account_key` to be present in `entryArguments`, fingerprints it under
  the selected-key boundary, fingerprints valid keys from the named
  `balances` `ledgerSnapshots.value.mapEntries`, and rejects a replay
  where the selected key is absent from the map snapshot before the
  proof runner can be invoked.
- The replay-validation payload now includes a redacted
  `mapLookupEvidence` input row with the selected key compact name,
  map-snapshot presence, selected-key presence, membership-match status,
  selected-value presence, and blocked-by-validation booleans. It does
  not echo the selected key or supplied map keys. Later slices extend
  this same redacted row with adapter-side snapshot commitment metadata;
  the forty-fifth slice only established the membership evidence row.
- Focused Midnight backend coverage now checks both the valid membership
  path and a missing-selected-key replay failure:
  `official-proof-runner-replay-map-lookup-key-not-found:input-adapter:mapLookupEvidence:balances`.
- This remains adapter evidence validation only. It does not generate
  map-root or digest proof inputs, lower map lookup evidence into
  committed v2 `IrSource` proof semantics, promote a map lookup circuit
  to official `.zkir`, handle non-public/computed selected keys beyond
  fail-closed materialization, or compare map lookup behavior against
  Compact-managed artifacts.

Forty-sixth implementation slice (2026-07-03):

- The v2 `IrSource` candidate validator now has first-class map lookup
  awareness. `wire.expr.map-lookup` no longer falls through to the
  generic `official-irsource-opcode-unsupported:wire.expr.map-lookup`
  blocker. The lowerer parses the map, key, and output payload fields,
  validates the declared `Map<K, V>` key/value relationship, requires a
  supported public/linkage/ledger map boundary role, checks that key and
  selected-value types have scalar field widths, and then blocks on the
  still-missing proof semantics.
- Scalar proof input initialization now skips `MAP-OF` / `Map<K, V>`
  boundary wires instead of treating a whole map as a single public
  field. This is deliberate: map lookup proof inputs must be map-root,
  membership/non-membership, duplicate-key, and selected-value evidence,
  not a fake scalarized map value.
- `officialIrSourceJsonCandidateValidation` now includes
  `mapLookupEvidenceLowering` rows. Each row records the instruction,
  map/key/output wires, wire roles, declared key/value types, field byte
  widths, `proofInputPolicy:
  map-boundary-is-non-scalar-evidence`, `scalarMapInput: false`, the
  required evidence vocabulary, and the then-current candidate blockers
  for missing root binding, missing membership proof, missing
  duplicate-key policy, and missing selected-value binding.
  Later slices add selected-value proof-input binding and
  replay-adapter snapshot commitment source metadata to this row; the
  current well-typed path has only the selected-value membership binding
  blocker left.
- Focused Midnight tests now cover both the public/linkage map lookup
  fixture and the ledger map lookup fixture. They assert that map lookup
  remains `officialIrSourceJsonCandidateReady: false`, records the new
  evidence-lowering rows, avoids `official-irsource-type-unsupported`
  from accidental map scalarization, and avoids the old generic
  unsupported-opcode blocker.
- This is still not official map lookup promotion. CABOL still needs to
  turn the evidence rows into committed IrSource/proof inputs, bind the
  selected value to the proven map entry, encode root/digest semantics,
  enforce duplicate-key and non-membership policy in-circuit, and compare
  the resulting managed artifacts against Compact-generated behavior.

Forty-seventh implementation slice (2026-07-03):

- The v2 `IrSource` candidate writer now allocates an explicit public
  proof input for each selected map value in a `wire.expr.map-lookup`.
  Whole `Map<K, V>` boundaries are still not scalarized; the extra input
  is only the selected `V`, using the map lookup expression's value type
  and field-byte widths.
- Map lookup output wires are bound to that input with memory binding kind
  `map-lookup-selected-value-proof-input`. This lets downstream returns
  lower against a real selected-value field instead of leaving the lookup
  output unbound, and it increments `officialIrSourceJsonCandidateNumInputs`
  for the simple `Bytes<32> -> Uint<64>` fixtures from two key fields to
  three fields.
- `mapLookupEvidenceLowering` rows now report
  `selectedValueProofInputBound: true`,
  `selectedValueProofInputBindingKind:
  map-lookup-selected-value-proof-input`, and
  `selectedValueMembershipBindingStatus:
  blocked-map-membership-proof-not-lowered`. At that point the remaining
  selected-value blocker was
  `official-irsource-map-lookup-selected-value-membership-binding-missing`,
  distinguishing "output is wired to the selected value proof input" from
  "that value is proven to be the value at the committed map entry".
  Later MZK-K boundary hardening materializes the selected-value
  membership binding witness input and replaces that well-typed blocker
  with
  `official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered`.
- Focused Midnight tests now assert the selected-value proof input count,
  binding metadata, and absence of
  `official-irsource-map-lookup-output-unbound` /
  `official-irsource-map-lookup-selected-value-proof-input-unbound` for
  both ledger and public/linkage map lookup fixtures.
- This is still not official map lookup promotion. CABOL still needs
  committed map-root/digest inputs, in-circuit membership and
  non-membership checks, duplicate-key policy, and the constraint tying
  the selected-value proof input to the proven map entry.

Forty-eighth implementation slice (2026-07-03):

- Backend official replay input validation now computes a deterministic
  adapter-side snapshot commitment for valid map snapshots. The
  canonical input is the sorted set of normalized
  `key_fingerprint => value_fingerprint` rows derived by the same
  key/value boundary validation used for replay checks; raw selected
  keys, map keys, and map values remain redacted from the emitted
  replay-validation payload.
- The redacted `mapLookupEvidence` row now records
  `mapSnapshotCommitmentPresent`, `mapSnapshotCommitmentDigest`,
  `mapSnapshotCommitmentDigestAlgorithm`, `mapSnapshotEntryCount`, and
  `mapSnapshotCommitmentStatus`. The current algorithm label is
  `sha256-adapter-map-snapshot-commitment-v1`; it hashes a
  domain-separated map-name plus sorted normalized entry-fingerprint
  preimage. It is deliberately named as adapter evidence and must not be
  treated as the final Midnight map root or an in-circuit membership
  commitment.
- `mapLookupEvidenceLowering` rows now record
  `mapSnapshotCommitmentSource` as
  `replay-adapter-map-snapshot-commitment`, `mapRootProofInputBound` as
  false, and `mapRootBindingStatus` as
  `blocked-map-root-proof-input-not-lowered`. This gives downstream
  tooling a precise bridge from replay evidence to the still-open root
  binding obligation without pretending the root proof input has been
  lowered.
- Focused Midnight tests now assert the redacted commitment fields in
  valid and missing-selected-key map replay scenarios, and assert the
  new commitment-source/root-binding metadata for both ledger and
  public/linkage map lookup IrSource candidates.
- This is still not official map lookup promotion. CABOL still needs a
  real map-root proof input, in-circuit membership/non-membership
  constraints, duplicate-key policy in the proof semantics, and the
  constraint tying the selected-value proof input to the committed map
  entry.

Forty-ninth implementation slice (2026-07-03):

- Map lookup boundary metadata now exposes a redacted
  `mapSnapshotCommitment` proof-input contract next to the selected-value
  evidence. The contract identifies the replay-adapter snapshot
  commitment source, binding kind
  `map-lookup-snapshot-commitment-proof-input`, `Bytes<32>` type,
  `[1, 31]` field-byte widths, and
  `sha256-adapter-map-snapshot-commitment-v1` digest algorithm.
- The v2 `IrSource` candidate writer now allocates that derived snapshot
  commitment as an additional public proof input for each well-typed map
  lookup expression. The simple `Bytes<32> -> Uint<64>` map fixtures now
  report five public input fields before selected-entry commitment
  staging: two selected-key fields, one selected value field, and two
  snapshot-commitment fields. The commitment input uses the same
  `[1, 31]` exact `Bytes<32>` layout as other public byte-vector proof
  inputs.
- `mapLookupEvidenceLowering` rows now report
  `mapSnapshotCommitmentProofInputBound: true`,
  `mapSnapshotCommitmentProofInputBindingKind:
  map-lookup-snapshot-commitment-proof-input`,
  `mapSnapshotCommitmentProofInputType: Bytes<32>`,
  `mapSnapshotCommitmentProofInputFieldByteWidths: [1, 31]`, and the digest
  algorithm. `mapRootProofInputBound` intentionally remains false, with
  status
  `snapshot-commitment-proof-input-bound-root-proof-input-not-lowered`.
- Focused Midnight tests now assert the boundary commitment contract, the
  widened IrSource proof inputs, and the new commitment proof-input
  metadata for both ledger and public/linkage map lookup fixtures.
- This is still not official map lookup promotion. The snapshot
  commitment input is a bridge from replay evidence into the proof-input
  surface; it does not prove membership. CABOL still needs a real map
  root or agreed snapshot-root semantics, in-circuit
  membership/non-membership constraints, duplicate-key policy in proof
  semantics, and the constraint tying the selected-value proof input to
  the committed map entry.

Fiftieth implementation slice (2026-07-03):

- Map lookup boundary metadata now also exposes a redacted
  `selectedEntryCommitment` proof-input contract. The contract records
  source `selected-key-value-proof-inputs`, binding kind
  `map-lookup-selected-entry-commitment-proof-input`, `Bytes<32>` type,
  `[1, 31]` field-byte widths, and digest algorithm
  `persistent-hash-selected-key-value-v1`.
- The v2 `IrSource` candidate writer allocates that selected-entry
  commitment as two additional public proof-input fields for each
  well-typed map lookup expression. The simple `Bytes<32> -> Uint<64>`
  map fixtures now report six public input fields: two selected-key
  fields, one selected-value field, one snapshot-commitment field, and
  two selected-entry commitment fields.
- When the selected key, selected value, and selected-entry commitment
  proof inputs are all bound, the candidate now emits a
  `persistent_hash` over the selected key/value proof inputs, compares
  the chunks against the selected-entry commitment, folds those equality
  bits, and emits the official v2 `assert` instruction. This is recorded
  as `selectedEntryCommitmentHashBindingStatus:
  selected-key-value-hash-asserted-against-selected-entry-commitment`.
- This is still not official map lookup promotion. The selected-entry
  assertion does not prove that the selected entry is present under a
  committed map root or snapshot root. CABOL still needs agreed root
  semantics, in-circuit membership/non-membership constraints, and
  selected-value membership binding before generated map lookup
  proof-runner artifacts can be honest.

Fifty-first implementation slice (2026-07-03):

- Backend replay validation now computes selected-entry material evidence
  for matched map lookups. Once the selected key is materialized,
  membership matches a ledger snapshot entry, and the selected value
  validates under the value boundary, the redacted replay row records
  `selectedEntryCommitmentMaterialPresent: true`,
  `selectedEntryCommitmentMaterialDigest`,
  `selectedEntryCommitmentMaterialDigestAlgorithm:
  sha256-adapter-selected-entry-material-v1`, and
  `selectedEntryCommitmentStatus:
  adapter-selected-entry-material-computed-proof-input-commitment-not-materialized`.
- The selected-entry material digest is computed from the normalized
  domain-separated selected `key_fingerprint => value_fingerprint`
  preimage. It does not echo raw selected keys, supplied map keys, or map
  values, and missing membership leaves the material absent with status
  `blocked-selected-entry-membership-not-matched`.
- The replay row also carries
  `selectedEntryCommitmentProofInputDigestAlgorithm` from the boundary
  contract, currently `persistent-hash-selected-key-value-v1`, so tooling
  can distinguish adapter-side material evidence from the future proof
  input commitment.
- This is still not official map lookup promotion. CABOL still needs to
  materialize the persistent-hash commitment value, assert the staged
  hash/equality indicator, bind it to a committed map root or snapshot
  root through membership/non-membership proof semantics, and tie the
  selected value proof input to that proven entry.

Fifty-second implementation slice (2026-07-03):

- The standalone proof-runner replay artifact now binds the replay run to
  the trusted official proof artifact family, not just to the replay
  input and runner outputs. `sourceArtifactStatuses` and
  `artifactDigests` now include the trusted official `.bzkir`,
  prover-key, and verifier-key rows that were generated and trusted
  before runner invocation.
- A new `digestBinding` block records the trusted artifact count,
  trusted artifact digest count, replay-input digest, proof-output
  digest, verification-output digest, digest algorithm, and binding
  scope:
  `replay-input-current-official-proof-artifacts-proof-output-verification-output`.
  Successful proof-runner replay records
  `trusted-proof-artifact-digests-recorded`; missing or incomplete
  trusted artifact digests remain machine-visible instead of being
  implied by the proof artifact index alone.
- The generated-property replay-schema guard and focused Midnight test
  now assert this digest-binding metadata for successful untrusted and
  verified fake-runner replay. This advances MZK-J replay hardening but
  does not broaden official success to any new source shape.

Fifty-third implementation slice (2026-07-03):

- Replay input name matching now normalizes COBOL source spelling and
  Compact spelling together: matching is case-insensitive and maps
  hyphens to underscores before comparing boundary or callback names.
  This means a replay row may identify a witness callback as
  `get_local_witness`, `GET_LOCAL_WITNESS`, or `GET-LOCAL-WITNESS`
  without bypassing duplicate or missing-row checks.
- ABI replay validation now treats witness callback rows as first-class
  proof-setup inputs. Expected witness rows are matched by
  `callbackCompactName` / `callbackSourceName`; value validation reads
  `returnType`, `returnBoundaryKind`, `returnExactByteLength`, and
  `returnByteLengthPolicy` when ordinary boundary fields are absent.
- Focused Midnight coverage now pins valid raw witness replay, valid
  redacted `valueRef` replay, source-name callback replay, missing
  required witness rows, extra and duplicate witness rows, wrong witness
  value domain, overwide exact-width witness bytes, missing witness
  values, and private-payload redaction. These are local
  `proof-setup` replay-validation failures and never proof-generation or
  contract-rejection paths.
- This advances the MZK-J/MZK-M boundary only at the replay/ABI layer.
  CABOL still does not claim official promotion for witness-heavy
  circuits until MZK-M lowers those private witness values into official
  proof input wires and validates the resulting proof semantics.

Fifty-fourth implementation slice (2026-07-03):

- The official IrSource candidate path now has a candidate-only lowering
  for witness callback returns. `wire.host-call` no longer blocks the
  typed official-emitter model structurally, and the emitter validates
  the current encoder payload fields: `compactTarget`,
  `argumentExpressionInputWireIds`, `returningValueOutputWireId`, and
  `returning` metadata.
- `witnessCallbackReturnWireIds` are bound as
  `witness-callback-return-private-input` entries in the IrSource
  memory layout. Their field widths are constrained, but their proof
  input indices are not emitted through `declare_pub_input` or grouped
  by `pi_skip`. Public entry arguments, ledger snapshots, and map
  evidence inputs keep their existing public declaration behavior.
- At this slice, the candidate validation JSON included
  `witnessPrivateInputLowering` rows with callback name, return wire,
  return type, field widths, private binding kind, `publicInputDeclared:
  false`, and explicit blockers
  `wire.host-call-official-text-unsupported` plus
  `full-witness-proof-semantics-not-promoted`. A later 2026-07-04 slice
  removed the host-call official-text opcode blocker. A subsequent
  2026-07-04 slice replaced the blanket witness-semantics blocker with
  proof-boundary-aware statuses:
  `private-input-bound-runtime-only-witness-no-proof-promotion` for
  runtime-only witness callbacks,
  `private-input-bound-not-connected-to-supported-proof-boundary` for
  proof-boundary circuits whose witness return does not reach a
  supported boundary, and
  `private-input-bound-proof-semantics-promoted` for supported provable
  witness flows.
- This was deliberately not full MZK-M. The first promoted witness-heavy
  circuit is the closed hash-disclosure shape
  `GET-LOCAL-WITNESS` -> `FUNCTION PERSISTENT-HASH` -> disclosed
  `AUTHOR-PUBLIC-KEY`, verified through replay, proof-output validation,
  and official-direct success gates. Full witness promotion still needs
  privacy-flow authorization semantics and bulletin-board
  `post_message` / `clear_message` comparison evidence.
- Later 2026-07-04 slices moved the real bulletin-board `post_message`
  and `clear_message` circuits to IrSource candidate readiness. The
  direct IrSource writer lowers guard-style reject branches as assertions
  when one branch arm is a single `REJECT-TRANSACTION` operation and the
  opposite arm is empty. For `post_message`, this turns
  `IF NOT STATUS-VACANT REJECT-TRANSACTION` into an IrSource `assert`
  over the vacant-board condition, skips the `wire.reject` row, keeps
  `SECRET-KEY` as two private witness input chunks, computes
  `persistent_hash`, and emits ledger outputs for `BOARD-STATUS`,
  `CURRENT-MESSAGE`, and `AUTHOR-PUBLIC-KEY`. For `clear_message`, the
  same guard lowering plus guard-assertion proof-boundary metadata lets
  the witness-derived author check promote without declaring witness hash
  chunks public; the circuit now emits vacancy and authorization
  assertions plus typed reset outputs. Full privacy-flow official success
  still needs complete replay/proof-runner promotion and Compact/direct
  comparison evidence across both entry points.
- The next 2026-07-04 slice added focused verified proof-runner replay
  evidence for both bulletin-board circuits without promoting the whole
  contract. Separate `post_message` and `clear_message` runs validate
  replay input rows, redacted witness returns, guard or ledger-output
  proof boundaries, proof outputs, and verifier success under verified
  serializer/proof-tool/proof-runner pins. They now report
  `replayCoveragePolicy: all-proof-circuits-require-verified-replay-v1`
  with normalized replay-name matching, canonical ABI names in the
  required/covered/missing lists, one covered and one missing proof
  circuit, status
  `proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage`,
  blocker `official-proof-runner-replay-incomplete-proof-circuit-coverage`,
  replay artifact outcome `success-trusted-incomplete-replay-coverage`,
  machine phase `replay-coverage`, and `officialZkir: false`. This is
  MZK-J/MZK-M fail-closed evidence for incomplete selected-circuit replay.
- The next MZK-J/MZK-M slice added the supported complete-coverage
  model for the bulletin fixture: a versioned
  `cabol-midnight-replay-input-bundle` expands to generated per-circuit
  v1 replay inputs, runs and validates both `post_message` and
  `clear_message`, records two proof-runner invocations, reports
  `complete-proof-circuit-coverage`, digest-binds proof/verifier output
  arrays in the replay artifact, and promotes `officialZkir: true` under
  verified serializer/proof-tool/proof-runner pins. Full release
  confidence still needs audited Compact/direct comparison and public
  runner/tool compatibility beyond the fake verified harness.
- The replay bundle expansion now propagates top-level
  `midnightAbiDigest` and `proofArtifactIndexDigest` fields into
  generated member replay inputs when the member omits them. Stale
  wrapper-level ABI or proof-index digests therefore fail in the expanded
  member's input-adapter validation before proof-runner invocation instead
  of being silently ignored by the bundle wrapper.
- The next comparison-evidence slice added a manifest-level
  `officialDirectComparisonGate` derived from
  `contract.direct-zkir-comparison.json`, including proof-circuit counts,
  byte-comparison availability, match/mismatch counts, release-gate
  satisfaction, and an explicit advisory promotion mode. The comparison
  renderer now accepts a separate `managedReferenceRoot`, and the
  bulletin comparison fixture uses that separate root for managed
  references. The bundled official replay fixture also records two
  controlled byte-reference matches. This is still not audited public
  Compact/direct equivalence and is not yet enforced as an official
  success gate.
- A follow-up public tool/runner compatibility slice hardened
  serializer, proof-tool, and proof-runner pin validation: official
  command/library pins must declare the same `mock-compile`, `compile`,
  and `prove-and-verify` command surfaces CABOL invokes, including
  required placeholders, supported subcommands, trusted input suffixes,
  and generated output suffixes. Mismatched command surfaces are now
  `invalid-pin` blockers before version probing or external invocation.
  Runtime compile fixtures now cover selected-looking command-surface
  mismatches for all three external surfaces and assert that no
  validator, proof-tool, proof-runner, or version-probe command is
  invoked. This is local contract-surface hardening, not yet audited
  public tool/runner execution evidence.
- Focused Midnight coverage now asserts that a witness-only runtime
  circuit emits an IrSource sidecar with two private witness input
  fields, records the private binding in the candidate map, and contains
  no public input declarations for those private fields.

Fifty-fifth implementation slice (2026-07-03):

- The official IrSource candidate path now lowers the first
  closed-semantics function-call family: `wire.expr.function-call` for
  `identity<T>` over scalarized public `Boolean`, `Uint<N>`, `Bytes<N>`,
  and the narrow native-field `Field` copy shape.
  The lowerer validates the typed payload, requires exactly one
  argument, checks that the argument, expression, and output types match
  `T`, cross-checks payload argument/output wires against the typed
  instruction row, reuses the existing scalarized field widths, and
  emits `copy` instructions from the argument wire to the function-call
  output wire.
- The candidate map records the new
  `identity-function-call-output` binding kind with field indices and
  byte widths, so source-map and memory-layout consumers can distinguish
  the no-op function-call result from assignment copies.
- Non-identity `wire.expr.function-call` rows, including known crypto
  helper names such as `sha_256` and BLS12-381 helper spellings, remain
  blocked at the IrSource layer
  until their official IrSource builtin semantics are pinned. Known
  crypto helpers now use
  `official-irsource-crypto-helper-semantics-not-pinned:<name>`; unknown
  non-identity calls keep `official-irsource-function-call-unsupported:<name>`.
  They can still appear in the typed
  official-text AST and experimental direct handoff artifacts, but they
  do not produce an IrSource JSON candidate.
- Focused Midnight coverage now asserts the ready identity IrSource
  candidate, copy op emission, map memory-layout binding, malformed
  identity arity blocking, payload/input wire-divergence blocking,
  explicit `identity<Field>` lowering for synthetic and source-level
  `ZK-FIELD-ELEMENT` rows, and continued non-identity function-call
  blocking. This advances MZK-G/O by one pure expression family at the
  candidate layer; it does not broaden verified official success or
  promote cryptographic function calls, slice/concat, arithmetic, maps,
  disclosure writes, general Field/Data scalarization, or private
  witness semantics.

Fifty-sixth implementation slice (2026-07-03):

- The official IrSource candidate path now lowers
  `wire.expr.conditional` for scalarized public `Boolean`, `Uint<N>`,
  and `Bytes<N>` result values. The lowerer requires a Boolean condition,
  matching then/else/output types, typed-row input/output wire
  consistency, and identical field widths before emitting one
  `cond_select` per result field.
- The candidate map records the new `conditional-output` binding kind,
  preserving field indices and byte widths for source-map and memory
  layout consumers. A `Bytes<32>` conditional therefore selects both
  chunks explicitly instead of relying on an opaque byte-vector opcode.
- Malformed conditionals remain fail-closed. A typed row with a
  non-Boolean condition now blocks with
  `official-irsource-conditional-condition-type-mismatch` and does not
  fall back to the generic unsupported-opcode blocker.
- This advances MZK-G/O at the IrSource candidate layer only. It does
  not promote expression-conditional circuits through the verified
  proof-runner success path, and it does not broaden support for `Field`
  conditionals, slice/concat, arithmetic, maps, disclosure writes, or
  private witness semantics.

Fifty-seventh implementation slice (2026-07-03):

- The official IrSource candidate path now lowers
  `wire.expr.length-property` for fixed `Bytes<N>.length` only. The
  lowerer requires `property = "length"`, a receiver payload/wire type
  that resolves to fixed `Bytes<N>`, a `Uint<64>` expression/output type,
  typed-row input/output wire consistency, and an `[8]` output field
  width before emitting one fixed-width big-endian `load_imm` for `N`.
- The candidate map records the new `length-property-output` binding
  kind, preserving the `Uint<64>` field width and source opcode mapping.
  At this slice boundary, a source `LENGTH OF PASSING-TEXT` fixture over
  `PIC X(5)` therefore emitted `0000000000000005` and remained
  candidate-only; the Sixtieth implementation slice later promoted the
  first source-level fixed byte-length fixture.
- Malformed length rows remain fail-closed. Unsupported receivers such
  as `Uint<64>`, unsupported property names, and output type mismatches
  now block with `official-irsource-length-property-*` diagnostics and
  no longer rely on the generic unsupported-opcode blocker.
- This advanced MZK-G/O at the IrSource candidate layer only. At this
  slice boundary it did not promote fixed byte-length circuits through
  the verified proof-runner success path, and it did not broaden support
  for vector length, includes, indexed reads, slice/concat, arithmetic,
  maps, disclosure writes, or private witness semantics. The later
  Sixtieth slice supersedes only the first fixed byte-length promotion
  claim.

Fifty-eighth implementation slice (2026-07-03):

- The official IrSource candidate path now initializes typed constant
  wires for `Boolean` and `Uint<N>` in addition to the existing exact
  byte-constant path. Boolean constants emit `00` / `01`; unsigned
  constants use fixed-width big-endian bytes based on the declared
  `Uint<N>` width.
- Source-level `PIC 9 VALUE 1` returning through a pure Midnight
  circuit now emits an IrSource candidate with zero proof inputs and a
  `0000000000000001` immediate instead of blocking with
  `official-irsource-constant-type-unsupported`.
- Malformed scalar constants remain fail-closed. Negative, malformed,
  or overwide unsigned constants report
  `official-irsource-uint-constant-*`; malformed Boolean constants
  report `official-irsource-boolean-constant-*`. `Field` constants and
  unsupported constant wire types remain blocked.
- This advances MZK-G/O at the IrSource candidate layer only. It does
  not promote scalar constant-only circuits through the verified
  proof-runner success path, and it does not change arithmetic,
  slice/concat, vector collection, map, disclosure, or private witness
  semantics.

Fifty-ninth implementation slice (2026-07-03):

- The source-level `PIC 9 VALUE 1` zero-input constant-return fixture now
  has verified official-direct promotion evidence. The existing generic
  official-success gate accepts the circuit after external IrSource
  validation, delegated `.bzkir` / prover / verifier artifact
  generation, and verified proof-runner replay under the fake verified
  runner contract.
- The replay artifact for this shape declares
  `requiredReplayInputCount: 0`, validates empty `entryArguments`,
  `ledgerSnapshots`, and `witnessReturns`, and emits trusted success
  with `officialZkir: true` / `rawZkirEmitted: true`.
- A negative replay fixture with an unexpected `entryArguments` row now
  fails before proof-runner invocation with
  `official-proof-runner-replay-extra-input:input-adapter:entryArguments:unexpected_value`
  and keeps `officialZkir: false`.
- This promotes the closed source-level unsigned constant-only shape
  only. At this slice boundary, synthetic Boolean constant-wire rows,
  fixed byte-length, `identity<T>`, expression-level conditional,
  arithmetic, maps, disclosure writes, and private witness semantics
  still needed their own promotion evidence before joining the verified
  official success set. The later Sixtieth slice supersedes this for the
  first source-level fixed byte-length fixture, and the later
  Seventy-first slice supersedes it for the first source-level Boolean
  literal return fixture.

Sixtieth implementation slice (2026-07-03):

- The source-level `LENGTH OF PASSING-TEXT` fixture over `PIC X(5)` now
  has verified official-direct promotion evidence. The existing generic
  official-success gate accepts the circuit after external IrSource
  validation, delegated `.bzkir` / prover / verifier artifact
  generation, and verified proof-runner replay under the fake verified
  runner contract.
- The replay artifact for this shape declares
  `requiredReplayInputCount: 1`, validates the single public
  `entryArguments` row for `passing_text` with a five-byte `bytesHex`
  payload, and emits trusted success with `officialZkir: true` /
  `rawZkirEmitted: true`.
- A shorter four-byte `PIC X(5)` replay payload is also accepted and
  promotes successfully under the ordinary max-width `PIC X(N)` replay
  policy. Fixed byte-length source promotion therefore does not imply
  exact-width external entry-argument validation.
- A negative replay fixture with a six-byte payload for the `PIC X(5)`
  argument now fails before proof-runner invocation with
  `official-proof-runner-replay-bytes-over-maximum-width:input-adapter:entryArguments:passing_text`
  and keeps `officialZkir: false`.
- This promotes the first closed fixed byte-length source shape only.
  Vector length, includes, indexed reads, slice/concat, arithmetic, maps,
  disclosure writes, `identity<T>`, expression-level conditional, and
  private witness semantics still needed their own promotion evidence
  before joining the verified official success set at this slice
  boundary. The later Sixty-first slice supersedes this for the first
  source-level byte-vector identity checked-copy fixture, the later
  Sixty-second slice adds the first numeric identity checked-copy
  fixture, the later Sixty-third slice adds the first exact
  `OCTET-VECTOR LENGTH 32` length fixture, and the later one hundredth
  slice adds the first source-level Boolean identity checked-copy
  fixture.

Sixty-first implementation slice (2026-07-03):

- Source CABOL now exposes the narrow no-op checked-copy helper as
  `FUNCTION IDENTITY(x)`. The Midnight lowering infers the argument's
  Compact type and renders the existing internal direct expression
  `identity<T>(x)`, preserving the direct emitter's type-argument
  semantics without adding angle-bracket syntax to the parser.
- The first source-level identity fixture,
  `FUNCTION IDENTITY(SOURCE-VALUE)` over `OCTET-VECTOR LENGTH 32`, now
  has verified official-direct promotion evidence. The circuit lowers to
  `wire.expr.function-call`, IrSource emits two checked `copy`
  instructions over `[1, 31]` byte chunks, and the replay/proof path
  reaches verified success with `officialZkir: true` /
  `rawZkirEmitted: true`.
- Replay validation for this promoted shape uses the exact
  `OCTET-VECTOR` byte-width policy: the valid replay row supplies one
  `source_value` `bytesHex` payload with 32 bytes, while a 31-byte
  payload fails before proof-runner invocation with
  `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:source_value`.
- This promotes the first closed source-level identity checked-copy shape
  only. Expression-level conditional, broader identity domains,
  non-identity function calls, crypto helper calls deferred under
  `official-irsource-crypto-helper-semantics-not-pinned:<name>`,
  arithmetic, maps, disclosure writes, and private witness semantics
  still need their own promotion evidence before joining the verified
  official success set. The later
  Sixty-second slice adds `Uint<64>` identity evidence, the later one
  hundredth slice adds Boolean identity evidence, and a later candidate
  slice adds native `ZK-FIELD-ELEMENT` `identity<Field>` lowering without
  verified Field identity promotion.

Sixty-second implementation slice (2026-07-03):

- The source-level numeric identity fixture,
  `FUNCTION IDENTITY(SOURCE-VALUE)` over `PIC 9` / `Uint<64>`, now has
  verified official-direct promotion evidence. The circuit lowers to
  `wire.expr.function-call`, IrSource emits one checked scalar `copy`
  over `[8]`, and the replay/proof path reaches verified success with
  `officialZkir: true` / `rawZkirEmitted: true`.
- Replay validation for the numeric identity shape uses the `Uint<64>`
  integer range policy: the valid replay row supplies
  `source_value.integer = "42"`, while negative and `2^64` replay values
  fail before proof-runner invocation with
  `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:source_value`.
- This promotes the first numeric source-level identity checked-copy
  shape. Expression-level conditional, other identity domains,
  non-identity function calls, crypto helper calls deferred under
  `official-irsource-crypto-helper-semantics-not-pinned:<name>`,
  arithmetic, maps, disclosure writes, and private witness semantics
  still need their own promotion evidence before joining the verified
  official success set. The later
  one hundredth slice adds Boolean identity evidence, and a later
  candidate slice adds native `ZK-FIELD-ELEMENT` `identity<Field>`
  lowering without verified Field identity promotion.

Sixty-third implementation slice (2026-07-03):

- The source-level exact byte-vector length fixture,
  `LENGTH OF SOURCE-VALUE` over `OCTET-VECTOR LENGTH 32`, now has
  verified official-direct promotion evidence. The circuit lowers to
  `wire.expr.length-property`, IrSource emits a `Uint<64>` `load_imm`
  for `32` (`0000000000000020`), records `length-property-output`, and
  the replay/proof path reaches verified success with
  `officialZkir: true` / `rawZkirEmitted: true`.
- This fixture deliberately differs from the earlier `PIC X(5)` length
  promotion. `PIC X(N)` entry arguments are max-width replay values, so
  a shorter payload is valid there. `OCTET-VECTOR LENGTH 32` is exact
  byte-vector storage and proof-boundary metadata: the replay adapter
  accepts the 32-byte `source_value` payload but rejects both 31-byte and
  33-byte payloads before proof-runner invocation with
  `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:source_value`.
- This closes the first exact-byte `LENGTH OF` official-direct promotion
  only. Vector length, includes, indexed reads, slice/concat,
  arithmetic, maps, disclosure writes, expression-level conditional
  promotion, and private witness semantics still need their own evidence
  before joining the verified official success set.

Sixty-fourth implementation slice (2026-07-03):

- The source-level fixed byte equality branch fixture,
  `IF LEFT-BYTES EQUAL RIGHT-BYTES` over two public
  `OCTET-VECTOR LENGTH 5` arguments, now has verified official-direct
  promotion evidence. The equality condition lowers to
  `wire.expr.binary-op` / `test_eq` over the single `[5]` byte field,
  the branch return lowers to `cond_select` over the scalar
  `MATCH-VALUE` / `OTHER-VALUE` return arms, and the replay/proof path
  reaches verified success with `officialZkir: true` /
  `rawZkirEmitted: true`.
- Replay validation for this promoted shape uses exact `OCTET-VECTOR`
  width for both `left_bytes` and `right_bytes`, plus normal
  `Uint<64>` range validation for the scalar return values. The negative
  replay fixture supplies a four-byte `left_bytes` payload and fails
  before proof-runner invocation with
  `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:left_bytes`.
- At this slice boundary only single-field fixed byte equality promoted.
  The later sixty-sixth slice supersedes this caveat for the first
  multi-field `OCTET-VECTOR LENGTH 32` equality fixture.

Sixty-fifth implementation slice (2026-07-03):

- The official IrSource writer now lowers the first field-aligned fixed
  byte concat shape. The accepted subset requires every component to
  already be bound as complete fields and requires the concatenated
  component field widths to exactly match the output field layout. The
  source-level fixture uses `STRING PART-A DELIMITED BY SIZE PART-B
  DELIMITED BY SIZE INTO JOINED` with `OCTET-VECTOR LENGTH 1`,
  `OCTET-VECTOR LENGTH 31`, and `OCTET-VECTOR LENGTH 32`, which maps to
  `[1] + [31] -> [1, 31]`.
- The lowerer emits checked `copy` instructions for each component field
  and records `bytes-concat-output` before the ordinary assignment and
  return output. The source-level fixture now has verified
  official-direct promotion evidence through external validation,
  delegated proof artifact generation, replay validation, proof
  generation, verifier success, and verified proof-runner contract
  metadata.
- Replay validation for this promoted shape enforces exact byte-vector
  widths for `part_a` and `part_b`; a 30-byte `part_b` payload for
  `OCTET-VECTOR LENGTH 31` fails locally before proof-runner invocation
  with
  `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:part_b`.
- Packed byte concat remains blocked only when the requested result
  layout would require true byte packing into a different field shape.
  Byte-exact component partitions may now be preserved, so a result can
  carry widths such as `[1, 2]` when those fields exactly cover the
  declared `Bytes<N>` value. Shapes that would require packing multiple
  runtime component fields into a single canonical result field still
  fail closed with
  `official-irsource-bytes-concat-field-alignment-unsupported`.

Sixty-sixth implementation slice (2026-07-03):

- The official IrSource writer now lowers fixed byte equality over
  multi-field scalarized operands. The first promoted source-level
  fixture uses `IF LEFT-BYTES EQUAL RIGHT-BYTES` over two
  `OCTET-VECTOR LENGTH 32` public arguments, which scalarize as
  `[1, 31]` fields. The lowerer emits one `test_eq` per field and folds
  those Boolean results with `cond_select`-and; `NOT EQUAL` remains the
  same folded equality followed by `not`.
- The source fixture now has verified official-direct promotion evidence
  through external validation, delegated proof artifact generation,
  replay validation, proof generation, verifier success, and verified
  proof-runner contract metadata. The IrSource candidate records six
  scalarized public inputs for two `Bytes<32>` arguments plus two
  `Uint<64>` branch-return values.
- Malformed byte-equality rows with mismatched fixed byte widths fail
  closed with
  `official-irsource-binary-op-byte-equality-width-mismatch`, rather than
  falling through to the generic scalar-width blocker.
- Replay validation for the promoted shape enforces exact byte-vector
  widths; a 31-byte `left_bytes` payload for `OCTET-VECTOR LENGTH 32`
  fails locally before proof-runner invocation with
  `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:left_bytes`.
- This does not promote `Field` equality, packed byte concat, bounded
  byte slice, arithmetic, maps, disclosure writes, or private data.

Sixty-seventh implementation slice (2026-07-03):

- The official IrSource writer now lowers field-aligned fixed byte
  slices. The first covered fixture is a typed `wire.expr.slice` row for
  `slice<31>(source_value, 1)` over a `Bytes<32>` public input, whose
  scalarized source layout is `[1, 31]`. Because the requested range
  selects the second field exactly, the lowerer emits a `copy` from that
  source field and records a `slice-output` layout with `[31]`.
- Slice lowering is deliberately alignment-only. It validates source
  and output types, byte bounds, input/output wire agreement, output
  field widths, and field counts before emitting. At this slice
  boundary, a partial-field slice such as `slice<2>(source_value, 1)`
  over `Bytes<5>` failed closed with
  `official-irsource-slice-field-alignment-unsupported` rather than
  pretending that byte packing was available; a later byte-split slice
  promotes that static public shape without adding true byte packing.
- Malformed slice rows with incompatible expression/output widths fail
  closed with slice-specific diagnostics such as
  `official-irsource-slice-output-width-mismatch`; they no longer fall
  through to the generic
  `official-irsource-opcode-unsupported:wire.expr.slice` blocker.
- This slice began as IrSource candidate broadening only. The later
  source-level `FUNCTION SLICE-BYTES` promotion below adds proof-runner
  success evidence for the same whole-field shape; later byte-split
  slices narrow the packed/intra-field caveat only for static public
  slices that can be represented as one proof field per selected byte.

Sixty-eighth implementation slice (2026-07-03):

- The official proof-runner contract gate now uses a structured
  `cabol-official-proof-runner-pin` instead of trusting the legacy
  `runner_contract_verified` boolean. The pin schema records pin kind,
  contract name/version, authority, source URI, content digest, source
  repository ref, binary tool name, version probe command,
  `prove-and-verify` command, supported subcommands, accepted inputs,
  generated outputs, and `verifiedOfficial`.
- `CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER_CONTRACT_PIN` loads the pin from
  JSON. Parse/load errors and invalid shapes are carried into the
  manifest as `runnerContractPinValidationStatus: invalid-pin`.
  Verified pins require `midnight-official` authority, an official
  Midnight docs or `github.com/midnightntwrk/` source URI, a non-empty
  content digest, and command-contract fields appropriate to the pin
  kind. Later selected-contract hardening also requires verified runner
  pins to match `midnight-zkir-proof-runner-replay-v1` /
  `ledger-v8-8.0.3-zkir-2.1.0`; current selected-decision hardening also
  requires the source URI/ref/digest to match the selected external
  contract decision exactly.
- Proof-runner success is trusted only when that validation returns
  `valid-official-pin`. Successful replay with no pin or an unverified
  pin remains `proof-runner-prove-and-verify-succeeded-untrusted`; a
  successful replay with only the legacy boolean records
  `runnerContractStatus: legacy-verified-flag-untrusted` plus
  `official-proof-runner-legacy-verified-flag-untrusted`. Invalid pins
  fail closed before version probing or runner invocation with
  `proof-runner-contract-pin-invalid`; selected-name/version mismatches
  use the same invalid-pin gate before probing.
- The existing fake-runner promoted fixtures now pass a verified test
  pin to exercise the trusted path. This does not freeze the real public
  Midnight proof-runner/tool contract, does not retarget the serializer
  contract, and does not let pinning alone produce official success:
  text/map promotion, binary/key artifact generation, replay validation,
  proof output validation, and verifier success still have to pass.

Sixty-ninth implementation slice (2026-07-03):

- The official proof-artifact generation gate now uses a structured
  `cabol-official-proof-tool-pin`. The pin schema records pin kind,
  contract name/version, authority, source URI, content digest, source
  repository ref, binary tool name, version probe command, compile
  command, supported subcommands, accepted inputs, generated outputs, and
  `verifiedOfficial`.
- `CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_CONTRACT_PIN` loads the pin from
  JSON through the backend default proof-tool config. Parse/load errors
  and invalid shapes are carried into manifests and proof indexes as
  `toolContractPinValidationStatus: invalid-pin`. Verified pins require
  `midnight-official` authority, an official Midnight docs or
  `github.com/midnightntwrk/` source URI, a non-empty content digest, and
  command-contract fields appropriate to the pin kind. Later
  selected-contract hardening also requires verified proof-tool pins to
  match `midnight-zkir-proof-artifact-compile-v1` /
  `ledger-v8-8.0.3-zkir-2.1.0`; current selected-decision hardening also
  requires the source URI/ref/digest to match the selected external
  contract decision exactly.
- Delegated proof-tool outputs are trusted only when validation returns
  `valid-official-pin`. Successful generation with no pin or an
  unverified pin now reports
  `external-proof-artifacts-generated-untrusted`,
  `external-artifacts-present-nonempty-untrusted`,
  `generationStatus: generated-current-untrusted`, and
  `delegatedProofArtifactsTrusted: false`; the generated paths remain
  visible for audit but do not feed proof-runner readiness. Invalid pins
  fail closed before version probing or proof-tool invocation with
  `proof-tool-contract-pin-invalid` /
  `invalid-official-proof-tool-contract-pin`; selected-name/version
  mismatches use the same invalid-pin gate before probing.
- The existing external proof-tool lifecycle success fixtures now pass a
  verified test pin to exercise the trusted `.bzkir`/key path. This still
  does not freeze the real public Midnight proof-tool contract and does
  not let proof-tool pinning alone produce official success: validated
  text/map promotion, proof-runner replay, proof output validation, and
  verifier success remain separate gates.

Seventieth implementation slice (2026-07-03):

- The Midnight frontend now treats `FUNCTION SLICE-BYTES(start, length,
  bytes)` / `FUNCTION SLICE-BYTESTRING(...)` as a typed pure byte
  intrinsic when `start` and `length` are non-negative integer literals.
  The supported source form lowers to the same Compact-shaped
  `slice<N>(bytes, offset)` expression used by the direct handoff and
  IrSource writer.
- The first source-level promoted fixture is
  `MOVE FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE) TO TAIL-VALUE` over an
  exact `OCTET-VECTOR LENGTH 32` public argument and an exact
  `OCTET-VECTOR LENGTH 31` local return. Verified proof-runner replay now
  promotes `take_tail` with official text, source map, `.bzkir`, proof
  artifact, and proof index evidence.
- Replay validation rejects malformed public inputs before runner
  invocation; a 31-byte `source_value` for the 32-byte entry argument
  reports
  `official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:source_value`.
- This does not promote dynamic slice bounds, packed/intra-field
  byte-split slices, `UNSTRING` delimiter guards, or general function calls.
  Later slices promote selected static public byte-split cases only. Slice
  bounds that exceed a fixed source width fail with `MIDNIGHT-SIZE-001`,
  and target type mismatches fail with `MIDNIGHT-TYPE-001` rather than
  using COBOL-style truncation or padding.

Seventy-first implementation slice (2026-07-03):

- The source-level Boolean literal constant-return fixtures,
  `GOBACK RETURNING TRUE` and `GOBACK RETURNING FALSE`, now have
  verified official-direct promotion evidence. The generic
  official-success gate accepts the zero-input circuits after external
  IrSource validation, delegated `.bzkir` / prover / verifier artifact
  generation, and verified proof-runner replay under the fake verified
  runner contract.
- The IrSource candidate records `wire.expr.boolean-literal`, zero proof
  inputs, a `boolean-literal-output` map binding with field width `[1]`,
  and a `load_imm` immediate of `01` for `TRUE` or `00` for `FALSE`.
- Replay validation requires empty `entryArguments`, `ledgerSnapshots`,
  and `witnessReturns`. A negative replay fixture with an unexpected
  `entryArguments` row now fails before proof-runner invocation with
  `official-proof-runner-replay-extra-input:input-adapter:entryArguments:unexpected_value`
  and keeps `officialZkir: false`.
- This promotes only the closed source-level Boolean literal return
  shapes. It does not promote arbitrary synthetic Boolean constant-wire
  rows, non-literal Boolean expressions, arithmetic, maps, disclosure
  writes, or private witness semantics.

Seventy-second implementation slice (2026-07-03):

- Official proof-runner replay input validation now treats
  `entryArguments`, `ledgerSnapshots`, and `witnessReturns` as required
  top-level JSON arrays. Missing or non-array sections fail before runner
  invocation instead of being interpreted as empty replay rows.
- Malformed section shapes use phase-specific machine codes:
  `official-proof-runner-replay-section-missing:input-adapter:entryArguments`,
  `official-proof-runner-replay-section-not-array:input-adapter:entryArguments`,
  and
  `official-proof-runner-replay-section-not-array:proof-setup:witnessReturns`
  are covered by focused fixtures. The witness section deliberately maps
  to `proof-setup`; public entry and ledger sections map to
  `input-adapter`.
- Replay validation JSON and the redacted replay payload now record
  `sectionShapeStatus` plus a `sectionShapes` array. The standalone
  `contract.midnight-proof-runner-replay.json` artifact records
  top-level `replayInputSectionShapeStatus` and
  `replayInputSectionShapes`, and advertises the status field in both
  `schemaContract.requiredTopLevelFields` and
  `propertyReplay.stableFields`.
- This is MZK-J replay schema hardening only. It does not alter the
  runner command format, verifier-result normalization, private witness
  proof wires, real-runner compatibility, or the closed set of official
  success promotions.

Seventy-third implementation slice (2026-07-03):

- Official proof-runner verifier output parsing now produces a stable
  `verifierResult` object in both `officialDirectProofRunner` and the
  standalone `contract.midnight-proof-runner-replay.json` artifact. The
  object is self-describing (`format`, `version`), reports
  `accepted` / `rejected` / `schema-invalid` / `not-run`, records raw and
  normalized circuit names, records which verifier-success alias was
  used (`verified` or `success`), exposes normalized `success` /
  `verified` booleans, and carries machine failure codes without
  exposing private replay payloads.
- Missing verification output now has focused negative coverage with
  `official-proof-runner-missing-verification-output:direct-zkir/official/commit.verification.json`.
  Existing empty-output, invalid-JSON, missing-circuit, circuit-mismatch,
  missing-success-flag, and schema-valid reject cases now assert the
  normalized verifier result in both manifest and standalone replay
  artifact output. A positive `success: true` alias fixture confirms the
  alias remains accepted and normalized.
- Generated replay-schema coverage now includes a deterministic
  `verifier-reject` scenario and asserts `verifierResult` for proof-output
  scenarios. The replay artifact schema advertises `verifierResult` as a
  required top-level field and keeps `verifierResult.status`,
  `verifierResult.successField`, and `verifierResult.success` in
  `propertyReplay.stableFields`.
- This remains schema/replay hardening. It does not pin the final
  official runner verifier-output format, prove any real Midnight runner
  compatibility, or add new CABOL source semantics.

Seventy-fourth implementation slice (2026-07-03):

- Map lookup replay validation now materializes the matched selected-entry
  commitment as a redacted adapter-derived proof-input row. A valid
  simple public selected-key replay emits `section: derivedProofInputs`,
  `derivationKind: map-lookup-selected-entry-commitment`, binding kind
  `map-lookup-selected-entry-commitment-proof-input`, `Bytes<32>` type,
  `[1, 31]` field widths, the redacted material digest, and status
  `adapter-selected-entry-material-bound-as-redacted-proof-input`.
- The proof-runner input contract now lists the expected
  adapter-derived selected-entry commitment row under
  `derivedProofInputs` and reports `derivedProofInputCount` /
  `adapterDerivedProofInputCount` separately from
  `requiredReplayInputCount`; map evidence still keeps the selected key
  and map snapshot in the existing replay sections.
- Missing selected-key membership and invalid selected-value domains do
  not materialize the selected-entry proof-input row. The row remains
  payload-redacted and never echoes raw selected keys, supplied map keys,
  or selected map values.
- `mapLookupEvidenceLowering` now records
  `selectedEntryCommitmentReplayMaterializationStatus:
  replay-adapter-materializes-redacted-proof-input-row-when-membership-matches`.
  The map-root proof input, membership/non-membership proof, and
  selected-value membership binding remained explicit blockers at this
  slice; the selected-entry assertion and duplicate-key policy were
  closed by later slices. This is still not official map lookup
  promotion.

Seventy-fifth implementation slice (2026-07-03):

- Map lookup replay validation now also materializes valid map snapshot
  commitments as redacted adapter-derived proof-input rows. The row uses
  `derivationKind: map-lookup-snapshot-commitment`, binding kind
  `map-lookup-snapshot-commitment-proof-input`, `Bytes<32>` type,
  `[1, 31]` field widths, the replay-adapter snapshot digest/algorithm/entry
  count, and status
  `adapter-map-snapshot-commitment-bound-as-redacted-proof-input`.
- The proof-runner input contract now lists both adapter-derived map
  proof inputs for the simple lookup case: snapshot-root commitment and
  selected-entry commitment. They are counted by
  `derivedProofInputCount` / `adapterDerivedProofInputCount` and still do
  not increase `requiredReplayInputCount`.
- Malformed map snapshots, duplicate normalized map keys, wrong key
  domains, and wrong value domains do not materialize the snapshot-root
  proof-input row. A valid map snapshot with a missing selected key may
  still materialize the snapshot-root row, but it does not materialize
  the selected-entry commitment row.
- `mapLookupEvidenceLowering` now reports `mapRootProofInputBound: true`
  for the snapshot-root candidate path, mirrors the snapshot commitment
  binding kind/type/width/digest algorithm into `mapRoot*` fields, and
  removes `official-irsource-map-lookup-root-binding-missing` from the
  candidate blockers for well-typed map lookups. Membership proof and
  selected-value membership binding still remain blockers, so this is
  still not official map lookup promotion; duplicate-key policy and
  selected-entry assertion were closed by later slices.

Current implementation slice (2026-07-07):

- Map lookup IrSource blocker analysis now resolves `mapInputWireId`
  through reference-equivalent wires. A lookup receiver lowered through
  `wire.expr.reference` is accepted when its source-equivalent map wire
  has a ledger, ledger-read, public-input, public-argument, or linkage
  role and a map-shaped type.
- The CLI/LSP `mapLookupEvidenceLoweringSummary` for the well-typed
  `LEDGER-MAP-LOOKUP.lookup_balance` path now reports two remaining
  well-typed candidate blockers:
  `official-irsource-map-lookup-membership-proof-constraints-not-lowered`
  and
  `official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered`.
  The staged membership proof witness input and selected-value
  membership binding witness input are materialized, but their official
  map path/root and selected-value membership constraints are not lowered
  and they are not yet sufficient for official map lookup promotion.
  `official-irsource-map-lookup-map-wire-role-unsupported` is retained as
  a malformed/reference-unresolved fallback, but no longer appears for
  valid reference-backed map receivers.
- This remains a presemantic cleanup only. It does not promote map
  lookup, does not scalarize whole maps, and does not claim membership or
  selected-value membership proof support.

Eighty-first implementation slice (2026-07-03):

- The standalone proof-runner replay artifact now records explicit
  digest-binding completeness. `digestBinding.complete` is true only when
  the replay input digest, all trusted official proof artifact digests,
  proof-output digest, and verification-output digest are present.
  `digestBinding.missingDigestFields` names absent components such as
  `replayInputDigest`, `proofOutputDigest`, or
  `verificationOutputDigest` for blocked pre-runner paths.
- The generated Midnight replay-schema property and focused Midnight
  backend test now assert the new fields for blocked readiness,
  input-adapter failures, untrusted runner success, and verified runner
  success. The replay artifact advertises both fields in
  `propertyReplay.stableFields`.
- This remains replay schema hardening only. It does not yet validate
  structured `returnValue` proof-output payloads, separate the
  provisional proof-index digest from a final post-replay proof-index
  digest, or prove compatibility with a public official runner output
  format.

Eighty-second implementation slice (2026-07-03):

- Proof-runner output validation now covers structured `returnValue`
  payloads for return-producing circuits. The output contract still
  derives expected return shape from `proofPlan.circuits[].localProofOutputs`;
  if `returnValue.present` is true, the runner output must include a
  JSON `returnValue` object whose payload validates against the ABI
  return boundary and carries exactly one inline domain (`bytesHex`,
  `integer`, `boolean`, or `mapEntries`). Missing, malformed,
  ambiguous, overwide, or `valueRef`-based return payloads fail in
  `proof-output` with stable `official-proof-runner-output-*` codes.
- Circuits with no return output continue to accept absent or null
  `returnValue`, but reject a non-null stray return object. The
  validation summary now records
  `structuredReturnOutputRequired`, `expectedReturnOutputCount`,
  `observedReturnOutputCount`, and a payload-redacted `returnValue`
  summary beside the existing redacted `ledgerWrites` rows.
- Focused fake-runner replay now covers valid return payloads for pure
  byte, integer, boolean, read-only ledger, and grouped read fixtures,
  plus missing/malformed/ambiguous/overwide/`valueRef` return negatives
  and an extra-return negative for a ledger-write-only circuit. This
  validates shape and domain only; semantic equality between the return
  value and the circuit computation still belongs to verifier acceptance
  and later
  Compact/direct comparison evidence.

Eighty-third implementation slice (2026-07-04):

- The command-surface pin gate now has runtime compile coverage, not
  only parser-level shape coverage. Selected-looking serializer,
  proof-tool, and proof-runner pins with the right official contract
  name/version, authority, source URI, digest, and `verifiedOfficial`
  flag but mismatched command subcommands still validate as
  `invalid-pin`.
- The serializer fixture configures an executable fake serializer whose
  marker file would be written on version probe or validation. The
  invalid `zkir validate <candidate>` pin records
  `validation-command-must-name-mock-compile-subcommand`,
  `candidate-input-serializer-pin-not-verified`,
  `externalIrSourceValidatorInvoked: false`, and
  `toolVersionProbeStatus: not-run-candidate-inputs-invalid` while the
  marker stays absent.
- The proof-tool lifecycle fixture records
  `proof-tool-contract-pin-invalid`, `toolContractPinValidationStatus:
  invalid-pin`, `compile-command-must-name-subcommand`,
  `versionProbeStatus: not-run-invalid-proof-tool-pin`,
  `externalProofToolInvoked: false`, and
  `toolInvocationStatus: not-invoked-invalid-proof-tool-pin`, with no
  binary `.bzkir` promoted.
- The proof-runner lifecycle fixture records
  `proof-runner-contract-pin-invalid`,
  `runnerContractPinValidationStatus: invalid-pin`,
  `prove-and-verify-command-must-name-subcommand`,
  `versionProbeStatus: not-run-invalid-proof-runner-pin`, and
  `proofGenerationInvoked: false`; the standalone replay artifact also
  blocks official success. This closes the command-surface invocation
  evidence gap only. Audited public tool/runner execution remains
  separate open work.

Eighty-fourth implementation slice (2026-07-04):

- Selected external contract identity now has compile-runtime matrix
  coverage for all three external pin surfaces. Serializer, proof-tool,
  and proof-runner fixtures independently exercise selected-name-only
  mismatch, selected-version-only mismatch, and combined mismatch while
  keeping authority, official source URI, digest, command surface,
  suffix declarations, and `verifiedOfficial` otherwise valid.
- Serializer mismatch fixtures record `serializerPinValidationStatus:
  invalid-pin`, the relevant
  `verified-pin-contract-*-not-selected-serializer-contract` blocker in
  both manifest and proof index, `candidate-input-serializer-pin-not-verified`,
  `externalIrSourceValidatorInvoked: false`, and
  `toolVersionProbeStatus: not-run-candidate-inputs-invalid`. Marker
  scripts prove the configured serializer is not probed or invoked.
- Proof-tool mismatch fixtures record
  `externalProofToolLifecycleStatus: proof-tool-contract-pin-invalid`,
  `toolContractPinValidationStatus: invalid-pin`, the relevant
  `verified-pin-contract-*-not-selected-proof-tool-contract` blocker in
  both manifest and proof index,
  `versionProbeStatus: not-run-invalid-proof-tool-pin`,
  `externalProofToolInvoked: false`, and
  `toolInvocationStatus: not-invoked-invalid-proof-tool-pin`. Marker
  scripts prove the configured proof tool is not probed or invoked.
- Proof-runner mismatch fixtures record
  `status: proof-runner-contract-pin-invalid`,
  `runnerContractPinValidationStatus: invalid-pin`, the relevant
  `verified-pin-contract-*-not-selected-proof-runner-contract` blocker
  in both manifest and proof index,
  `versionProbeStatus: not-run-invalid-proof-runner-pin`, and
  `proofGenerationInvoked: false`; replay artifacts record
  `code: official-proof-runner-contract-pin-invalid` and
  `officialSuccessAllowed: false`. Marker scripts prove the configured
  runner is not probed or invoked.
- This closes the local selected-contract invocation evidence gap. It
  still does not prove compatibility with the public official serializer,
  proof tool, or proof runner binaries/libraries.

Eighty-fifth implementation slice (2026-07-04):

- Source-level `LINKAGE SECTION` elementary `OCCURS N TIMES` vector
  `LENGTH OF` now carries static vector metadata through the direct
  plan, draft, encoder-input payload, and official IrSource writer:
  `receiverVectorElementType` records the element compact type and
  `receiverVectorLength` records the declared `OCCURS` count.
- The official IrSource writer lowers `LENGTH OF` over a static
  `Vector<T>` receiver to a `Uint<64>` constant without scalarizing the
  vector argument into proof inputs. This skip is intentionally narrow:
  it applies only to vectors whose real consumers are static
  `length-property` rows; vector references that feed membership,
  indexing, hashing, returns, or other computation still fail closed
  until proper vector lowering exists. Assignment dependency rows may
  carry the vector wire as bookkeeping only when the assignment source is
  the non-vector length result.
- Official replay input validation now recognizes
  `value.vectorElements` as a first-class replay payload. Vector rows
  validate `occursCount`, reject malformed or wrong-count arrays with
  `official-proof-runner-replay-vector-*` codes, and recursively validate
  each element against the vector element boundary. Exact
  `PIC X(N) USAGE IS OCTET-VECTOR OCCURS ...` elements therefore reject
  short or long byte payloads before proof-runner invocation.
- Verified official-direct lifecycle coverage now includes
  `PURE-VECTOR-LENGTH-OFFICIAL`: a valid `allowed_keys` vector replay
  promotes through official text/map, IrSource JSON, delegated
  `.bzkir`/key artifacts, verified proof-runner replay, and proof index;
  a bad-count replay input fails before runner invocation and keeps
  `officialZkir: false`.
- At this slice boundary, CABOL promoted only static vector length; vector
  membership, vector indexed reads, vector returns, and general vector
  scalarization still failed closed until later slices.

Eighty-sixth implementation slice (2026-07-04):

- Source-level `LINKAGE SECTION` elementary `OCCURS N TIMES` vector
  membership now carries static vector metadata through the direct plan,
  draft, wire program, encoder input, and official IrSource writer. The
  wire rows preserve `occursCount` and `vectorElementType`; includes-call
  and index-access payloads preserve `receiverVectorElementType` and
  `receiverVectorLength`.
- The official IrSource writer lowers `Vector<Bytes<N>>.includes(needle)`
  when the vector length is statically known and the needle type is the
  same `Bytes<N>` element type. Vector public inputs are scalarized as
  repeated fixed-byte chunks only for supported collection consumers. For
  example, `Vector<Bytes<32>> OCCURS 3` plus a `Bytes<32>` needle uses
  eight proof inputs: six vector chunks (`[1,31]` times three) and two
  needle chunks. The same vector plus a `Uint<64>` index uses seven proof
  inputs: six vector chunks and one index field.
- The lowering compares each vector element field-by-field with `test_eq`,
  combines fields with Boolean `and`, combines element matches with
  Boolean `or`, and binds the result as an `includes-call-output` Boolean.
  Malformed rows now report includes-specific blockers such as
  `official-irsource-includes-call-vector-length-missing`,
  `official-irsource-includes-call-needle-type-mismatch`, and
  `official-irsource-includes-call-output-type-mismatch` instead of
  falling through to a generic unsupported opcode.
- The official IrSource writer also lowers static
  `Vector<Bytes<N>>[Uint<64>]` reads. It emits upper-bound assertions for
  zero-based direct reads and both lower/upper assertions for CABOL
  source reads that arrive as the compiler-generated `(index - 1)`
  adapter. Element selection is a finite mux: compare the index to every
  non-final position with `test_eq`, then use `cond_select` per scalarized
  byte field. Malformed rows report index-specific blockers such as
  `official-irsource-index-access-vector-length-missing`,
  `official-irsource-index-access-index-type-mismatch`, or
  `official-irsource-index-access-output-type-mismatch`.
- Verified official-direct lifecycle coverage now includes
  `PURE-VECTOR-INCLUDES-OFFICIAL`: replay validation accepts two entry
  arguments (`allowed_keys` vector plus `account_key`), validates the
  vector recursively, emits a ready IrSource candidate with eight scalar
  inputs, runs the fake verified proof runner, and promotes the proof
  index to `officialZkir: true`.
- At this slice boundary, CABOL promoted static fixed-byte vector length,
  membership, membership authorization branches, and indexed reads.
  Fixed-byte indexing in the official path, vector returns, non-byte
  vector elements, nested vectors, and general vector scalarization still
  fail closed until later slices.

Eighty-seventh implementation slice (2026-07-04):

- Official IrSource branch lowering now accepts the narrow authorization
  shape with exactly one `GOBACK RETURNING ...` arm and exactly one
  `REJECT-TRANSACTION CODE ...` arm. The lowerer emits an `assert` for
  the condition that reaches the return arm, emits the return arm's value
  as the circuit output, and marks both branch-arm operations as consumed
  so the standalone `wire.return` / `wire.reject` rows do not emit again.
- The implementation accepts either polarity: `THEN return ELSE reject`
  asserts the branch condition, while `THEN reject ELSE return` asserts
  its negation. This is intentionally not general path-sensitive control
  flow; extra branch statements, nested effects, ledger writes, or
  multiple returns/rejects remain unsupported unless covered by the
  existing selected ledger-write branch lowerer or return/return branch
  lowerer.
- Focused source-level coverage now includes the original vector
  membership authorization pattern:
  `IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY` / `GOBACK RETURNING ACCOUNT-KEY`
  / `ELSE REJECT-TRANSACTION ... CODE "KEY-001"`. It proves that static
  `Vector<Bytes<N>>.includes(Bytes<N>)` still scalarizes to the eight
  expected proof inputs for the `OCCURS 3`/`Bytes<32>` case, emits
  membership `test_eq` constraints, emits the authorization `assert`, and
  no longer reports the return/return-only branch blockers. A companion
  inverted-polarity fixture covers `THEN REJECT-TRANSACTION ... ELSE
  GOBACK RETURNING ...` and verifies the generated `not` plus `assert`
  success condition.

Eighty-eighth implementation slice (2026-07-04):

- Static `Vector<Bytes<N>>[Uint<64>]` indexed reads now reach the official
  IrSource success subset. The direct plan and draft/encoder rows carry
  `receiverVectorElementType` and `receiverVectorLength` for
  `index-access` payloads, letting the IrSource writer validate element
  type, static count, index type, output type, and scalarized field
  widths without rediscovering facts from Compact text.
- CABOL source reads such as `ALLOWED-KEYS(INPUT-IDX)` keep CABOL's
  one-based table semantics. The source lowerer still emits the public
  `OCCURS-INDEX-RANGE` guard and zero-based Compact expression
  `allowed_keys[(input_idx - 1)]`; the official writer recognizes only
  that compiler-generated subtract-one shape as an index adapter. It does
  not promote general unsigned subtraction.
- The emitted IrSource scalarizes the vector argument into repeated
  fixed-byte chunks, keeps the public index as a single `Uint<64>` proof
  input, emits range assertions, compares the index to each non-final
  position with `test_eq`, and selects each scalarized element field with
  `cond_select`. The selected value is bound as `index-access-output` in
  the candidate map.
- Focused coverage now proves the `OCCURS 3` / `Bytes<32>` source case
  has seven proof inputs, emits `less_than`, `assert`, `test_eq`,
  `cond_select`, and `output`, and records vector field widths
  `[1,31,1,31,1,31]`. Malformed synthetic rows cover missing static
  vector length, non-`Uint<64>` index type, and output type mismatch with
  index-specific blockers rather than generic unsupported-opcode
  fallthrough.

Eighty-ninth implementation slice (2026-07-04):

- Official IrSource scalar binary lowering now validates the typed row
  before emitting `test_eq`, `less_than`, `not`, or `cond_select`.
  Payload type metadata and wire type metadata must agree when both are
  present, Boolean binary operators must have Boolean operands and a
  Boolean result, scalar equality/inequality requires matching promoted
  scalar types and a Boolean result, and unsigned comparisons require
  matching `Uint<N>` operands plus a Boolean result.
- The writer also checks that Boolean binary results occupy exactly one
  IrSource field. This prevents malformed rows such as `Boolean ==
  Uint<8>` or `Uint<64> < Uint<64> -> Bytes<1>` from becoming valid
  official candidates merely because the values have compatible scalar
  field widths.
- Focused coverage now exercises the remaining comparison spellings
  (`<=`, `>=`, `!=`) and malformed scalar binary rows for scalar equality
  type mismatch, comparison result type mismatch, and payload/wire type
  divergence. Arithmetic operators remain blocked except for the narrow
  compiler-generated subtract-one adapter used by source `OCCURS`
  vector indexing.

Ninetieth implementation slice (2026-07-04):

- Source-level `LINKAGE OCCURS` vector indexed reads now have verified
  official-direct replay promotion evidence, not just IrSource candidate
  evidence. The lifecycle fixture compiles
  `MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY` for an `OCCURS 3`
  `Bytes<32>` vector, validates the vector replay payload plus
  `input_idx`, delegates `.bzkir` / proof / verifier artifacts through
  the verified fake-tool pins, and promotes the run with
  `officialZkir: true`.
- The promoted manifest and official-text artifact assert the expected
  seven proof inputs, vector boundary metadata, `index-access-output`
  binding, range assertions, equality checks, field-wise `cond_select`
  muxes, final `output`, promoted official text, generated binary ZKIR,
  and proof output.
- The negative replay fixture supplies a valid vector but a negative
  `input_idx`; replay validation fails in the input adapter with the
  stable `official-proof-runner-replay-integer-out-of-range` code and
  `proofGenerationInvoked: false`. This is intentionally not a
  circuit-level out-of-range proof failure; contract-level runtime
  rejection evidence remains separate from replay type/range validation.

Ninety-first implementation slice (2026-07-04):

- Source-level dynamic `WORKING-STORAGE OCCURS` returns now have verified
  official-direct replay promotion evidence when every table slot is
  statically materialized. The lifecycle fixture compiles
  `GOBACK RETURNING NUMS(INPUT-IDX)` after literal assignments to
  `NUMS(1)`, `NUMS(2)`, and `NUMS(3)`, validates a public `input_idx`
  replay row, delegates official text/binary/proof/verifier generation
  through the verified fake-tool pins, and promotes the run with
  `officialZkir: true`.
- The emitted proof boundary is not public `Vector<T>` support. The
  local table is represented by constants and finite
  `wire.expr.conditional` selection, with range assertions, equality
  checks, `conditional-output` map rows, and a scalar return `output`.
- A negative `input_idx` replay row fails in the input adapter under the
  same stable `official-proof-runner-replay-integer-out-of-range` code
  and records `proofGenerationInvoked: false`. Valid `Uint<64>` values
  that are outside the source table range, such as `0` or `4`, remain
  contract-level assertion/rejection evidence rather than adapter range
  failures.

Ninety-second implementation slice (2026-07-04):

- The official IrSource writer now supports the narrow packed
  single-byte public-input slice shape. For fixed public `Bytes<N>` /
  `OCTET-VECTOR LENGTH N` entry arguments used only by
  `SLICE-BYTES(1, 1, SOURCE-VALUE)` and bookkeeping dependencies, the
  proof input is scalarized as one byte per input field and recorded with
  `bindingKind: "public-input-byte-split"`.
- The covered source-level fixture compiles `MOVE FUNCTION
  SLICE-BYTES(1, 1, SOURCE-VALUE) TO SELECTED-BYTE`, lowers the selected
  byte to a `slice-output` with field width `[1]`, emits a `copy` and
  public `output`, validates exact replay width before runner
  invocation, and promotes through the verified official-direct
  lifecycle with `.zkir`, `.bzkir`, proof, verifier, manifest, and proof
  index evidence.
- This supersedes the old blanket packed-slice caveat only for the
  first public-input byte-split case. At this slice boundary wider
  packed or intra-field slices such as `slice<2>(source_value, 1)` over
  `Bytes<5>` still failed closed with
  `official-irsource-slice-field-alignment-unsupported`; the later
  multi-byte byte-split slice below narrows that caveat.

Ninety-third implementation slice (2026-07-04):

- Runtime public fixed-byte indexed reads now join the verified
  official-direct subset for the one-byte result shape. A fixed public
  `Bytes<N>` / `OCTET-VECTOR LENGTH N` receiver used by
  `SOURCE-BYTES(INPUT-IDX)` is scalarized with the same
  `public-input-byte-split` proof-input layout as the packed single-byte
  slice path.
- The `wire.expr.index-access` lowerer treats fixed `Bytes<N>` receivers
  as a finite collection of `Bytes<1>` elements. It reuses the existing
  source one-based index adapter, emits lower/upper range assertions,
  selects the byte with finite `test_eq` / `cond_select`, and records the
  selected proof field as an `index-access-output` with `[1]`.
- The promoted replay fixture validates exact `OCTET-VECTOR` width and
  a public `Uint<64>` index before proof-runner invocation. Negative
  index replay rows and wrong exact byte widths fail in the input adapter
  with no proof generation. This does not promote multi-byte dynamic
  slices, packed concat, private fixed-byte reads, or broader mutable
  merge/indexing shapes.

Ninety-fourth implementation slice (2026-07-04):

- Static public packed byte slices now promote beyond the one-byte case
  when byte-splitting is the complete representation. A fixed public
  `Bytes<N>` / exact `OCTET-VECTOR LENGTH N` argument used by
  `SLICE-BYTES(2, 2, SOURCE-VALUE)` is scalarized as one proof input per
  byte, and the `Bytes<2>` result is represented as two one-byte proof
  fields `[1, 1]` under `bindingKind: "slice-output"`.
- The slice lowerer keeps the canonical field-aligned path unchanged for
  whole-field slices, but when a static slice cuts through canonical
  field chunking it accepts byte-split source widths, selects adjacent
  one-byte fields, copies them, and binds the output with the selected
  byte widths. The source-level fixture returns `0203` from
  `0001020304`, promotes through verified replay, and rejects wrong exact
  replay width before proof-runner invocation.
- This is not a general byte-pack operation. Dynamic/private slices,
  mutable byte merges, packed concat, and output shapes that require
  recombining proof fields into a canonical packed field remain blocked.

Ninety-fifth implementation slice (2026-07-04):

- Static public fixed-byte concat now promotes when byte-splitting is
  the complete representation. The first source-level fixture uses
  `OCTET-VECTOR LENGTH 2` plus `OCTET-VECTOR LENGTH 3` public entry
  arguments and returns `OCTET-VECTOR LENGTH 5`; each component is
  scalarized as one proof input per byte, and the `Bytes<5>` result is
  recorded as five one-byte fields `[1, 1, 1, 1, 1]` under
  `bindingKind: "bytes-concat-output"`.
- The concat lowerer keeps the earlier field-aligned path unchanged for
  layouts such as `[1] + [31] -> [1, 31]`. When canonical component
  widths do not match the canonical output layout, it accepts only the
  byte-split component layout and binds the output as byte-split; it
  still rejects local/literal packed concat where the inputs are
  canonical `[2]` and `[3]`.
- Replay validation keeps exact byte-vector widths for each entry
  argument. The promoted fixture returns `0001020304` from
  `0001 || 020304` through verified replay, while a short `part_b`
  payload fails before proof-runner invocation with the existing exact
  width diagnostic. This is still not true byte packing, mutable byte
  merge support, private packed concat, or recombination into canonical
  packed result fields.

Ninety-sixth implementation slice (2026-07-04):

- Source-level fixed-byte constants now have verified official-direct
  promotion evidence for zero-input `Bytes<N>` return circuits. The
  first promoted fixture returns `OCTET-VECTOR LENGTH 5 VALUE "HELLO"`,
  emits a canonical `load_imm` for `48454C4C4F`, records a
  `bindingKind: "constant"` memory row with field width `[5]`, and
  promotes through verified replay with no required public inputs.
- Local/literal fixed-byte concat now promotes only when every component
  is compile-time fixed bytes and the result can be folded to a single
  constant `Bytes<N>` value. The first promoted source-level fixture is
  `STRING PART-A VALUE "AB" PART-B VALUE "CDE" INTO JOINED`, which
  lowers through padded byte literal expression rows and then folds the
  concat to `load_imm "4142434445"` under
  `bindingKind: "bytes-concat-output"`.
- This is a constant-folding rule, not runtime byte packing. The
  lowerer still rejects mixed constant/public packed concat and any
  dynamic/local/private concat that would require packing runtime fields
  into a canonical result field.

Ninety-seventh implementation slice (2026-07-04):

- Source-level padded byte literals now have verified official-direct
  promotion evidence through a zero-input `STRING ... DELIMITED BY`
  fixture. The promoted case takes `SOURCE-VALUE PIC X(5) VALUE "AB-CD"`
  and `DELIMITER-BYTE PIC X(1) VALUE "-"`, emits the fixed result
  `pad(2, "AB")` as `load_imm "4142"`, records
  `bindingKind: "pad-bytes-literal-output"` with field width `[2]`,
  and promotes through verified replay with no public inputs.
- The official IrSource lowerer now rechecks the required
  `literalWidth` payload for `wire.expr.pad-bytes-literal` against the
  output `Bytes<N>` type. Malformed handoff rows with divergent payload
  width and expression type fail closed with
  `official-irsource-pad-bytes-literal-width-mismatch` instead of
  silently trusting the output type.

Ninety-eighth implementation slice (2026-07-04):

- Mixed constant/public fixed-byte concat now reaches the official
  IrSource success subset when the runtime public components are already
  byte-split and the remaining components are compile-time fixed bytes.
  The first promoted source-level fixture is `PART-A VALUE "AB"` plus
  public `PART-B OCTET-VECTOR LENGTH 3`, producing `Bytes<5>` as five
  one-byte output fields. CABOL emits `load_imm "41"` and
  `load_imm "42"` for the constant prefix, copies the three public input
  bytes, records `bindingKind: "bytes-concat-output"` with
  `fieldByteWidths: [1, 1, 1, 1, 1]`, and promotes through verified
  replay for `PART-B = 434445`.
- This still does not implement true byte packing. Runtime components may
  now flow through preserved byte-exact result partitions, but components
  that must be repacked into a different canonical `Bytes<N>` field
  layout remain blocked with
  `official-irsource-bytes-concat-field-alignment-unsupported` because
  that operation needs explicit packing semantics.

Ninety-ninth implementation slice (2026-07-04):

- Byte-split fixed-byte layouts now propagate through copy-only local
  chains before concat. The official IrSource receiver analysis treats
  `MOVE FUNCTION IDENTITY(PART-A) TO LEFT-COPY` as byte-split preserving
  only when `PART-A`, the identity expression output, the assignment
  target, and every downstream consumer are fixed-byte and byte-split safe.
  Fixed `LENGTH OF` consumers and static byte-split `SLICE-BYTES`
  consumers are accepted as layout-compatible side consumers because
  they lower to exact `Uint<64>` constants and direct one-byte copies
  without reading canonical byte-field memory.
  The promoted source fixture takes public `PART-A OCTET-VECTOR LENGTH 2`
  and `PART-B OCTET-VECTOR LENGTH 3`, computes `LENGTH OF PART-A`,
  computes `SLICE-BYTES(1, 1, PART-A)`, copies `PART-A` through
  `identity<Bytes<2>>` and `MOVE`, then concatenates `LEFT-COPY ||
  PART-B` as five one-byte output fields.
- The lowerer still emits only existing IrSource `copy` rows for this
  path. It records `identity-function-call-output` and `assignment-output`
  with `fieldByteWidths: [1, 1]`, records the `length-property-output`
  side product as `0000000000000002`, records the `slice-output` side
  product as one selected byte, records the final `bytes-concat-output`
  with `[1, 1, 1, 1, 1]`, and promotes through verified replay for
  `PART-A = 4142` and `PART-B = 434445`.
- This is not mutable byte merging or true packing. Any non-copy
  transformation that would need to split an already canonical runtime
  field, merge dynamic/private bytes, or recombine proof fields into one
  packed field remains outside the official subset.

One hundredth implementation slice (2026-07-04):

- The source-level Boolean identity fixture,
  `GOBACK RETURNING FUNCTION IDENTITY(TRUE)`, now has verified
  official-direct promotion evidence. The Midnight lowering preserves the
  source as `wire.expr.function-call` with the function name
  `identity<Boolean>`; the IrSource writer emits a Boolean literal
  immediate followed by a checked `copy`, records
  `identity-function-call-output` with `fieldByteWidths: [1]`, and
  promotes through verified proof-runner replay with zero replay inputs.
- Focused synthetic encoder coverage also proves the public Boolean
  input case: one `Boolean` public wire feeding `identity<Boolean>` emits
  exactly one proof input, one checked `copy`, a public `output`, and
  `[1]` memory-layout metadata.
- This closes the promoted checked-copy evidence for the scalarized
  `Boolean`, `Uint<64>`, fixed-byte, and scalar Field identity domains
  that already had explicit IrSource semantics. A later slice promoted
  `identity<Field>` lowering for public/source-level `ZK-FIELD-ELEMENT`
  checked-copy rows using the native one-slot Field layout. Non-identity
  function calls, broader private/disclosed identity flows, and general
  Field/Data scalarization remain blocked or out of the promoted subset.
  Crypto helper calls without pinned official IrSource builtin semantics
  are blocked with
  `official-irsource-crypto-helper-semantics-not-pinned:<name>`.

One hundred-first implementation slice (2026-07-04):

- MZK-J.1 replay/proof-output schema hardening now records a stable,
  redacted payload-shape summary for every replay/proof value row. The
  backend classifies accepted payload families as `bytesHex`, `integer`,
  `boolean`, `vectorElements`, `mapEntries`, and `valueRef`, records the
  chosen `payloadShape`, `payloadShapeStatus`, `payloadValueFields`,
  `payloadValueFieldCount`, and `payloadValueRefStatus`, and never echoes
  raw byte, integer, map-key, map-value, or witness material in those
  summaries.
- The same classifier is reused for replay entry arguments, ledger
  snapshots, witness returns, proof-output return values, scalar ledger
  writes, and structured map ledger-write key/value payloads. Map proof
  rows use `keyPayload*` and `valuePayload*` prefixes so key and value
  shapes remain distinguishable while still redacted.
- Existing fail-closed codes are preserved: ambiguous `valueRef`+value
  rows still report `official-proof-runner-replay-ambiguous-value-ref` or
  the corresponding `official-proof-runner-output-*` code, and multi-kind
  value payloads still report `ambiguous-value-payload`. Focused tests now
  assert vector/map compound replay shapes, valid and invalid witness
  `valueRef` rows, ambiguous proof-output return values, disallowed
  proof-output `valueRef`, and map ledger-write key/value payload shapes.

One hundred-second implementation slice (2026-07-04):

- MZK-J.2 proof-output semantic equality now has a local fail-closed
  contract check for structured proof-output rows. `returnValue`, scalar
  `ledgerWrites`, and structured `mapLedgerWrites` key/value boundaries
  may carry `expectedSemanticValueDigest` plus
  `expectedSemanticValueDigestAlgorithm`; after ordinary payload/schema
  validation succeeds, the backend computes a SHA-256 digest of the
  normalized semantic payload fingerprint and compares it to the expected
  digest.
- The check rejects missing expected algorithms, unsupported algorithms,
  unavailable observed semantic fingerprints, and digest mismatches using
  stable `official-proof-runner-output-semantic-value-*` machine codes in
  the `proof-output` phase. Focused coverage now exercises matched
  return/ledger rows, return mismatch, ledger mismatch, missing algorithm,
  unsupported algorithm, map key mismatch, and map value mismatch.
- Redacted validation rows report only digest presence, algorithm,
  redaction state, and match status. They intentionally do not echo the
  expected or observed digest strings because deterministic hashes of
  `Boolean` and small `Uint` payloads are enumerable. This slice is not a
  general proof-output evaluator, does not expose raw values, and does not
  yet bind to a real Midnight runner's final proof-output digest format.

One hundred-third implementation slice (2026-07-04):

- MZK-J replay digest binding now uses SHA-256 on the stable replay
  evidence surface. The standalone proof-runner replay artifact's
  `schemaContract.digestAlgorithm`, file status rows, `artifactDigests`,
  and `digestBinding` rows now bind the replay input, source proof
  artifacts, trusted current official proof artifacts, proof output, and
  verification output with `sha256` digests.
- The proof runner's generated proof-output and verification-output
  status rows now use SHA-256 as well, and optional replay input
  `midnightAbiDigest` / `proofArtifactIndexDigest` validation accepts
  either the current legacy MD5 digest or the current SHA-256 digest.
  Command summaries keep their separate redacted command/stdout/stderr
  fingerprints and are not part of the proof artifact binding.
- Focused backend coverage and the generated replay-schema property now
  assert `schemaContract.digestAlgorithm = "sha256"`,
  `digestBinding.digestAlgorithm = "sha256"`, SHA-256 replay/source file
  status rows, trusted proof-artifact status rows, and SHA-256
  proof-output / verification-output status rows. This is still CABOL's
  local replay artifact binding; compatibility with a public real-runner
  envelope and any runner-native digest fields remains open.

One hundred-fourth implementation slice (2026-07-04):

- MZK-J compound value fingerprinting now recurses through validated
  `vectorElements` and `mapEntries` in the shared normalized semantic
  fingerprint path. Proof-output map keys that are vectors of supported
  element payloads are no longer treated as unfingerprintable after schema
  validation succeeds.
- The proof-output map duplicate-key policy now applies to vector-valued
  keys using the same redacted semantic fingerprinting used for scalar
  keys. Duplicate vector keys fail with
  `official-proof-runner-output-duplicate-map-key`, while the validation
  summary continues to expose only duplicate map names/counts and redacted
  digest-presence metadata.
- Focused map proof-output coverage now asserts a vector key stays
  `proof-output-valid`, records `keyPayloadShape = "vectorElements"`,
  emits redacted key semantic-digest metadata, redacts the raw key bytes,
  and rejects duplicate vector keys before verifier success can be
  trusted. This still does not promote map-root update semantics or bind
  to a public runner-native proof-output schema.

One hundred-fifth implementation slice (2026-07-04):

- MZK-G/H/I/J pure scalar comparison promotion now covers the remaining
  comparison spellings under verified replay. A source-level CABOL
  fixture using `IS NOT GREATER THAN`, `IS NOT LESS THAN`, and
  `IS NOT EQUAL TO` lowers through the existing typed binary rows as
  `less-or-equal`, `greater-or-equal`, and `not-equal`.
- The official IrSource candidate emits the expected closed primitive
  shape (`less_than`, `test_eq`, `not`, and `cond_select`) and the
  proof-runner lifecycle promotes only after replay input validation,
  proof output validation, verifier success, and the selected verified
  fake-runner contract gate. This is evidence for scalar public branch
  returns only; arithmetic overflow/range semantics, maps, and broader
  mutable branch merges beyond the same-target assignment-select shape
  remain outside the promoted subset.

One hundred-sixth implementation slice (2026-07-04):

- Proof-output and verifier-output envelope validation now require parsed
  JSON to be a top-level object before circuit, return-value, ledger-write,
  and success-alias checks run. A valid JSON array or scalar proof output
  fails under
  `official-proof-runner-proof-output-not-object:proof-output:proofOutput`;
  a valid JSON array or scalar verifier output fails under
  `official-proof-runner-verification-output-not-object`.
- Focused proof-runner lifecycle coverage now writes `[]` independently as
  the proof output and as the verification output. The proof-output case
  stays in replay machine phase `proof-output` while the verifier-output
  case stays in phase `verification`; both record stable failure codes and
  block official success. Invalid JSON and object-shaped output schema
  failures keep their existing codes.
- This is MZK-J output-envelope hardening only. It does not change the
  accepted object-shaped proof/verifier outputs, prove real public-runner
  compatibility, or broaden the official success subset.

One hundred-seventh implementation slice (2026-07-04):

- MZK-J digest binding now participates in official-direct promotion.
  CABOL computes the replay-input, trusted official proof-artifact,
  proof-output, and verification-output digest-binding status through one
  shared helper used by both `contract.midnight-proof-runner-replay.json`
  rendering and the final `official_direct_success` predicate.
- A verified proof-runner replay can still record
  `proofRunnerSuccessTrusted: true` and
  `proof-runner-prove-and-verify-succeeded-verified`, but final promotion
  now also requires `digestBinding.complete: true`. If a runner writes
  valid proof/verifier outputs and then deletes the replay input before
  CABOL writes the standalone replay artifact, the replay artifact records
  `missingDigestFields: [ "replayInputDigest" ]`,
  `officialSuccessPromotionStatus: blocked-incomplete-digest-binding`, and
  `officialSuccessAllowed: false`; the manifest and proof index keep
  `officialZkir: false` / `rawZkirEmitted: false`.
- This remains local replay-artifact binding hardening. It does not prove
  a public runner-native digest field format, and broader real-runner
  semantic compatibility remains open.

One hundred-eighth implementation slice (2026-07-04):

- Official IrSource now recognizes structured
  `wire.expr.data-constr-call` rows instead of falling through to the
  generic unsupported-opcode blocker. The lowerer validates the helper
  name, argument arity, payload-vs-instruction input/output wire shape,
  argument wire types, and result/output type family for
  `data_constr_tag`, `data_constr_field_int`,
  `data_constr_field_bytes`, and `data_constr_field_data`.
- Well-shaped fixed-width helper outputs are staged as private proof
  inputs with binding kind `data-constr-extraction-proof-input`.
  `data_constr_tag` and `data_constr_field_int` require `Uint<64>`;
  `data_constr_field_bytes` requires a concrete `Bytes<N>` result and
  uses the existing field-byte scalarization; `data_constr_field_data`
  remains blocked because `Field` values are not yet scalarized by the
  IrSource input contract.
- `officialIrSourceJsonCandidateValidation` now emits
  `dataConstrExtractionLowering` rows. These rows expose the helper
  function, argument wires/types, output wire, result type, result field
  widths, extraction proof-input binding status, and the explicit
  semantic blocker
  `official-irsource-data-constr-semantics-not-lowered`.
- This is staging, not Data-unpacking promotion. Data constructors and
  fields are not decoded or constrained in the IrSource program yet, so
  every data-constr candidate remains fail-closed even when the extracted
  output is bound. Malformed synthetic rows now receive data-constr
  blockers such as `official-irsource-data-constr-arity-unsupported` and
  `official-irsource-data-constr-output-proof-input-unbound` instead of
  ambiguous generic lowerer failure.

One hundred-ninth implementation slice (2026-07-05):

- CABOL now pins scalar Midnight/Compact `Field` replay to the Compact
  v1 proving-field limit. Scalar `COMPUTATIONAL-X` /
  `ZK-FIELD-ELEMENT` boundaries accept only decimal string payloads with
  `0 <= n < fieldModulus`, where `fieldMaximumInteger` is
  `52435875175126190479447740508185965837690552500527637822603658699938581184512`
  and `fieldModulus` is one greater. Negative, non-decimal, and
  over-modulus values fail in the local `input-adapter` phase before the
  proof runner is invoked.
- Field boundary metadata is now explicit in ABI/proof-boundary rows:
  scalar Field rows carry `fieldPayloadKind: "scalar-field"`,
  `fieldPayloadShape: "decimal-integer-string"`,
  `fieldRangePolicy: "compact-v1-scalar-field"`,
  `fieldMinimumInteger`, `fieldMaximumInteger`, and `fieldModulus`.
  Raw `USAGE DATA` and `MAP-OF DATA` remain raw-data shaped rather than
  silently inheriting scalar Field range semantics.
- Focused coverage uses a source-level `ZK-FIELD-ELEMENT`
  `FUNCTION IDENTITY(...)` fixture only for invalid replay cases:
  negative Field, over-modulus Field, and `bytesHex`-instead-of-decimal
  payloads all fail before proof generation while preserving redacted
  payload reporting and scalar Field metadata. The local
  `Input_adapter.Field` path now accepts the maximum scalar Field value,
  rejects non-decimal and over-modulus scalar values, and still accepts
  non-empty raw `USAGE DATA` payload strings.
- This is replay/schema hardening, not promotion. Native
  `identity<Field>` lowering remains candidate-only until a valid
  scalar Field replay success fixture is verified under the official
  proof-runner lifecycle.

One hundred-tenth implementation slice (2026-07-05):

- The narrow source-level scalar `ZK-FIELD-ELEMENT`
  `FUNCTION IDENTITY(...)` shape now promotes through the same verified
  official-direct lifecycle as the existing `Bytes<32>`, `Uint<64>`,
  and Boolean checked-copy identity fixtures. The positive replay case
  validates a decimal scalar Field entry argument under the pinned
  Compact v1 range policy, emits the native one-slot `identity<Field>`
  copy, validates a scalar Field return payload from the proof runner,
  and records `officialZkir: true`, `rawZkirEmitted: true`,
  `proofRunnerSuccessTrusted: true`, and
  `officialSuccessPromotionStatus: promoted-official-direct-zkir`.
- The invalid replay coverage from the previous slice remains in place:
  negative scalar Field values, over-modulus values, and `bytesHex`
  payloads for scalar Field inputs still fail in `input-adapter` before
  proof generation, with payloads redacted and scalar Field boundary
  metadata preserved.
- This promotes only the public scalar checked-copy shape. Raw
  `USAGE DATA` identity, private/disclosed identity flows,
  and general Field/Data scalarization remain outside the promoted subset
  until their semantics are explicit. Native public scalar `Field`
  conditionals were promoted later as a separate one-slot copy/select
  shape rather than as general Field scalarization.

One hundred-eleventh implementation slice (2026-07-05):

- The deterministic generated replay-schema property now includes the
  promoted scalar `ZK-FIELD-ELEMENT` identity path. Its default
  scenario cycle covers verified `FUNCTION IDENTITY(SOURCE-FIELD)`
  success, an over-modulus scalar Field replay input, and a wrong-domain
  `bytesHex` payload for the same scalar Field boundary.
- The generated assertions check the replay artifact's stable
  target/backend/status fields, the redacted `entryArguments` row for
  `source_field`, the scalar Field ABI boundary metadata
  (`fieldPayloadKind`, `fieldPayloadShape`, `fieldRangePolicy`,
  `fieldMaximumInteger`), and raw over-modulus value redaction.
- This is MZK-P/MZK-J replay-harness hardening only. It does not broaden
  the official ZKIR semantics beyond the already promoted public
  scalar checked-copy shape.

One hundred-twelfth implementation slice (2026-07-05):

- Map lookup replay validation now fails closed when the trusted
  Midnight ABI/input-adapter `mapLookupEvidence` row is missing or
  malforms any required proof-contract object:
  `mapSnapshotCommitment`, `selectedEntryCommitment`,
  `membershipProof`, or `selectedValueMembershipBinding`.
- The new stable machine codes are
  `official-proof-runner-replay-map-lookup-snapshot-commitment-contract-missing`,
  `official-proof-runner-replay-map-lookup-selected-entry-commitment-contract-missing`,
  `official-proof-runner-replay-map-lookup-membership-proof-contract-missing`,
  and
  `official-proof-runner-replay-map-lookup-selected-value-membership-binding-contract-missing`,
  all reported in the local `input-adapter` phase before proof-runner
  invocation.
- The redacted replay evidence row now distinguishes computed
  snapshot/selected-entry material from the presence of the ABI proof
  contract. If the material can be computed but the contract object is
  missing, status fields report the missing contract instead of claiming
  the proof input was bound.
- This is ABI contract-integrity hardening only. It does not make map
  lookup official-direct promotable; in-circuit membership/non-membership
  semantics and selected-value membership binding remain required before
  generated map proof-runner artifacts can be trusted.

One hundred-thirteenth implementation slice (2026-07-05):

- The generated invalid-profile harness now models map proof ABI
  contract failures directly instead of relying only on focused
  hand-written backend tests. `Generated_model` has a
  `map-abi-contract` family covering each required
  `mapLookupEvidence` proof-contract field
  (`mapSnapshotCommitment`, `selectedEntryCommitment`,
  `membershipProof`, and `selectedValueMembershipBinding`) under
  missing-field, malformed-non-object, and nested-malformed-field
  shapes. Later replay hardening also adds a separate `map-proof-spoof`
  family for replay-supplied proof-semantic sections/fields and a
  `map-lookup-fail-closed` family for missing selected-key membership,
  omitted selected-key row, missing selected-key boundary, missing map
  boundary, missing-snapshot, duplicate-normalized-key,
  missing-selected-value-boundary, selected-value-boundary-mismatch, and
  selected-value-wrong-domain lookup evidence paths.
- `generated-model-invalid-families` includes that family in the seeded
  rotation. `generated-model-invalid-shrinkers` rejects minimizations
  that change the ABI field, nested field, or malformed shape, even when
  the backend failure code is identical for the same field.
- `generated-model-invalid-replays` persists a new
  `map-abi-contract` replay payload kind. It records the mutation
  recipe, expected phase/code/status, model IDs, and SHA-256 digests,
  but not raw selected map keys, map values, or malformed ABI payload
  strings. Replay execution rebuilds the valid map replay input locally,
  mutates the trusted Midnight ABI, invokes
  `official_replay_input_validation_json`, and asserts the same
  fail-closed `input-adapter` diagnostics and redacted status fields as
  the focused backend test. Later replay hardening also digest-binds the
  `ledger-map-lookup` Midnight ABI and official-direct
  `mapLookupEvidenceLowering` evidence text in generated map replay
  files.
- This is still property/replay hardening, not MZK-K promotion. The
  generated replay proves the ABI contract cannot be weakened by a
  malformed sidecar, but real map lookup proof semantics remain blocked
  on official membership/non-membership and selected-value membership
  lowering.

One hundred-fourteenth implementation slice (2026-07-05):

- The generated positive model and replay harness now include the exact
  `Bytes<32>` disclosed ledger-write fixture:
  `MOVE PASSING-KEY TO LEDGER-KEY WITH DISCLOSURE` in
  `DISCLOSED-LEDGER-BYTES-OFFICIAL.set_key`.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` now treat the byte disclosed
  write as a first-class positive model. The renderer emits
  `OCTET-VECTOR LENGTH 32` source sugar, the parser/lowerer roundtrip
  checks the disclosed assignment, and the generated replay-schema
  property covers a twenty-fifth deterministic scenario,
  `verified-disclosed-bytes-success`.
- The replay assertion checks the redacted
  `entryArguments/passing_key` row as `boundaryKind: bytes`,
  `compactType: Bytes<32>`, `payloadShape: bytesHex`, and the
  structured redacted `ledgerWrites/ledger_key` proof-output row with a
  redacted semantic digest. The scalar disclosed-write assertion path
  remains unchanged and no longer hard-codes integer payload shape for
  all disclosed writes.
- This is MZK-P/PBT-G replay coverage for the MZK-L byte-write subset
  that was already promoted by hand fixtures. It does not broaden the
  official ZKIR semantics beyond scalar and exact fixed-byte disclosed
  ledger writes.

One hundred-fifteenth implementation slice (2026-07-05):

- The generated positive model now includes
  `WITNESS-HASH-DISCLOSE-OFFICIAL.post`, the minimal witness-backed
  official-direct path:
  `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY`,
  a `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)` assignment
  to `DERIVED-KEY`, and
  `MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE`.
- `generated_renderer.ml` renders the corresponding `WITNESS-STORAGE`,
  local scratch, source-only domain separator, and public ledger output
  declarations. The positive parser/lowerer guard now checks the lowered
  four-statement shape: host-call witness fetch, non-disclosed local hash
  assignment, disclosed ledger write, and `EXIT-CIRCUIT`.
- The generated replay-schema property then gained a deterministic
  witness scenario,
  `verified-witness-hash-disclose-success`. It supplies the private
  secret through a redacted `witnessReturns/get_local_witness`
  proof-setup replay row and validates the disclosed
  `ledgerWrites/author_public_key` proof-output row as `Bytes<32>`.
- The property also protects the current surface decision: hash remains
  a COBOL intrinsic `FUNCTION PERSISTENT-HASH(...)`, while witness access
  remains an explicit host `CALL ... RETURNING`; generated positive
  source must not regress to `CALL "PERSISTENT-HASH"` or
  `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY`.
- This is MZK-P/PBT-G generated coverage for the MZK-M witness-hash path
  that already had focused verified promotion. It does not close full
  bulletin-board promotion or replace the remaining Compact/direct
  comparison work.

One hundred-sixteenth implementation slice (2026-07-05):

- Generated invalid scenario models now carry typed ABI-boundary
  descriptors instead of relying on `entry_point` string conventions.
  The descriptor records the ABI fixture plus the entry-argument,
  ledger-snapshot, or witness-return boundary identity that should own
  the failure.
- `generated-model-invalid-replays` derives replay adapter metadata from
  that descriptor and asserts the selected entry, ledger, or witness
  callback exists in `inputAdapterContract` before replaying adapter or
  proof-setup diagnostics.
- The shipped invalid cases cover the overwide `POST-MESSAGE` entry
  argument, overwide `CLEAR-MESSAGE` ledger snapshot, overwide
  `GET-LOCAL-WITNESS` witness return, duplicate `PASSING-MESSAGE` entry
  inputs, and duplicate `BALANCES` map keys. Missing or renamed ABI
  boundaries fail with stable
  `CABOL-GENERATED-REPLAY-MISSING-ABI-CONTRACT` replay assertions
  instead of falling back to hard-coded source names.
- This is PBT-F/PBT-H replay hardening only. Full ABI-driven value
  generation, positive scenario families, and map lookup proof semantics
  remain open.

One hundred-seventeenth implementation slice (2026-07-05):

- `Input_adapter` now exposes ABI row projection helpers for generated
  replay tooling: `find_adapter_circuit_row`,
  `adapter_boundary_rows`, and `witness_return_boundary_row`. Adapter
  circuit lookup matches both source and Compact spellings under the same
  normalization used by replay validation.
- `generated-model-invalid-replays` consumes those production helpers
  when resolving ABI rows for scenario replay instead of carrying its
  own independent circuit/callback matching logic.
- The invalid replay assertion checks replayed scenario values against
  selected ABI contract rows before invoking the adapter: byte/scalar
  domains, exact or max byte widths, witness-return redaction, unsigned
  minima, `mapBoundary` key/value shapes, duplicate boundary names, and
  duplicate map keys are tied to the ABI row.
- This is a PBT-H bridge, not full PBT-H. It proves ABI contract
  selection and value-contract assertions, but still leaves actual
  invalid replay input construction and broader scenario families to the
  next slice.

One hundred-eighteenth implementation slice (2026-07-05):

- `generated-model-invalid-replays` now constructs invalid scenario
  replay input rows from the selected `inputAdapterContract` ABI rows
  instead of serializing the model boundary literals directly. The ABI
  row supplies source/Compact names, Compact type, boundary kind,
  exact/max byte width, witness callback identity, and map key/value
  boundary metadata.
- The existing generated model values remain as deterministic payload
  profiles: fill-byte choice, scalar amounts, duplicate boundary names,
  duplicate map keys, and overwide-vs-exact failure intent. This keeps
  the minimized replay files stable while removing the old hard-coded
  boundary contract from the replay payload builder. Replay input rows
  now record `boundaryContractSource: "inputAdapterContract"` separately
  from `payloadProfileSource: "generatedModel"`.
- ABI row selection is strict and aligned with replay validation:
  ordinary entry/ledger rows must match by ABI source or Compact name,
  missing row names do not inherit model declaration names, and
  ambiguous matches fail replay generation instead of selecting the
  first row.
- Persisted `boundaryPayloads` are now derived from the same ABI-built
  scenario input JSON as the replay payload, so replay summaries cannot
  drift back to the old model literal names or lengths.
- The replay validator continues to re-resolve the ABI rows and recheck
  byte/scalar domains, exact/max widths, witness redaction, unsigned
  minima, `mapBoundary` key/value shape, duplicate boundary names, and
  duplicate map keys before invoking the adapter/proof-setup validator.
- This advances PBT-H for the current invalid scenario families only.
  Positive scenario family breadth, expected ledger writes/returns, and
  honest map lookup proof semantics remain open.

One hundred-nineteenth implementation slice (2026-07-05):

- Map lookup replay validation now content-validates the ABI-side
  `mapLookupEvidence` proof-contract objects instead of accepting any
  object-shaped field. The checked contract schema covers snapshot-root,
  selected-entry, membership-proof, and selected-value-membership
  contracts, including binding kinds, sources, Compact types, field
  widths, digest algorithms, visibility, redaction, and blocked-status
  fields.
- The backend now uses those same schema checks when reading proof
  contract metadata for redacted replay summaries and derived
  proof-input rows. A malformed object is treated as unavailable, emits
  a stable `official-proof-runner-replay-map-lookup-*-contract-malformed`
  `input-adapter` failure, and is not reused to materialize snapshot or
  selected-entry proof inputs.
- Focused Midnight replay tests now mutate nested ABI contract fields
  such as the snapshot digest algorithm, selected-entry field widths,
  membership-proof binding kind, and selected-value-membership blocked
  status. The failures remain redacted and do not echo selected keys,
  map keys, map values, or malformed ABI payload strings.
- This is MZK-K fail-closed schema hardening only. It deliberately does
  not promote map lookup circuits; real map-root/path membership,
  non-membership, and selected-value membership binding still require
  an official IrSource/ZKIR proof schema.

One hundred-twentieth implementation slice (2026-07-05):

- Map lookup adapter snapshot commitments now use a
  `Bytes<32>` / `[1, 31]` proof-input contract with digest algorithm
  `sha256-adapter-map-snapshot-commitment-v1`. The digest preimage is
  domain-separated and includes the map name plus sorted normalized
  key/value fingerprints. The IrSource map/root evidence mirrors the
  widened proof-input type and field widths, so the simple lookup
  candidate input count increases by one.
- Matched selected-entry material digests now use
  `sha256-adapter-selected-entry-material-v1` over a domain-separated
  map-name plus selected `key_fingerprint => value_fingerprint`
  preimage. This remains redacted adapter metadata; the selected-entry
  proof input itself still uses the pinned
  `persistent-hash-selected-key-value-v1` in-circuit assertion path.
- The generated invalid-profile replay harness now covers nested
  malformed map proof ABI fields in addition to missing/non-object
  contract fields, and adds a `map-proof-spoof` family for
  replay-supplied `derivedProofInputs`, `mapLookupEvidence`,
  `membershipProof`, and `selectedValueMembershipBinding` payloads.
- This hardens the MZK-K proof boundary without changing the promotion
  gate: map lookup remains blocked until official membership,
  non-membership, and selected-value membership binding semantics are
  pinned and lowered.

One hundred-twenty-first implementation slice (2026-07-05):

- Direct source-level static public `Vector<Bytes<N>>` returns now reach
  official IrSource JSON/text/map candidate readiness. The lowerer
  recognizes counted `LINKAGE SECTION` `OCCURS N TIMES` byte-vector
  inputs that flow through direct reference/assignment handoff into
  `wire.return`, scalarizes the counted public vector as repeated
  fixed-byte field chunks, and emits one `return-value` output per
  scalarized field.
- Expression reference wires for `GOBACK RETURNING ALLOWED-KEYS` do not
  carry their own `occursCount`; the return-only vector-flow predicate now
  permits handoff from the counted source vector to such expression wires
  while deriving field widths only from the counted source binding.
- At this slice boundary, non-byte vector returns still remained
  fail-closed with the named blocker
  `official-irsource-vector-return-element-type-unsupported`, without
  falling through to `official-irsource-wire-memory-unbound`. Later
  slices narrow this for static public `Vector<Uint<64>>` returns and
  then for static public `Vector<Field>` returns using native 32-byte
  Field slots. Data vectors, nested vectors, private vectors, dynamic
  vector construction, broader Field usage, and general vector
  scalarization remain open.

One hundred-twenty-second implementation slice (2026-07-05):

- At that slice boundary, ordinary `Uint<64>` arithmetic
  `wire.expr.binary-op` rows failed closed with
  `official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:<op>`
  for `add` / `+`, `subtract` / `-`, `multiply` / `*`, and `divide` /
  `/` when both operands and the output are unsigned integer scalars.
- This was diagnostic hardening, not arithmetic promotion. Later slices
  add literal-only constant folding, the first guard-pinned public
  `Uint<64> + 1` bounded-increment shape, the sibling guarded
  `Uint<64> - 1` bounded-decrement shape, and then exact positive
  literal-delta `+N` / `-N` finite muxes for the same guarded public
  range class; broader runtime/nonconstant arithmetic still does not
  emit arithmetic instructions until CABOL pins bounded unsigned
  overflow/range semantics instead of relying on raw field arithmetic.
- Deferred consumers of arithmetic-policy-blocked outputs inherit the
  same named blocker instead of adding
  `official-irsource-wire-memory-unbound`. The compiler-generated
  subtract-one adapter for source `OCCURS` indexed reads remains ordered
  before the arithmetic policy check and continues to promote.

One hundred-twenty-third implementation slice (2026-07-05):

- Straight-line source-level static public `Vector<Bytes<N>>` returns now
  have verified official-direct replay promotion, not just IrSource
  candidate readiness. The proof-plan return boundary derives
  `occursCount` only from the concrete returned `OCCURS` declaration when
  all value-return exits agree on the same static count; it never derives
  element count from `Vector<T>` type text alone.
- The ABI entry records `returnOccursCount`, while `returnBoundary` and
  `localProofOutputs.returnValue.boundary` carry the unprefixed
  `occursCount`, `boundaryKind: "vector"`, and
  `vectorElementType: "Bytes<N>"` metadata used by proof-output
  validation.
- The lifecycle fixture covers `GOBACK RETURNING ALLOWED-KEYS` for a
  `PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES` public argument,
  validates redacted `returnValue.value.vectorElements`, observes one
  structured return output, promotes to `officialZkir: true` /
  `rawZkirEmitted: true`, and writes the promoted `.zkir`, `.bzkir`, and
  proof output artifacts under verified fake-tool pins.
- At this slice boundary, non-byte vector returns still failed closed
  with `official-irsource-vector-return-element-type-unsupported`. Later
  slices narrow this for static public `Vector<Uint<64>>` returns and
  then for static public `Vector<Field>` returns using native 32-byte
  Field slots. Data vectors, nested vectors, private vectors, dynamic
  vector construction, branch returns whose static counts do not agree,
  broader Field usage, and general vector scalarization remain open.

One hundred-twenty-fourth implementation slice (2026-07-05):

- Pure unit completion now promotes through verified official-direct
  replay for both source spellings: `EXIT-CIRCUIT` and bare `GOBACK`.
  The lifecycle fixtures validate empty replay sections, zero required
  proof outputs, zero required return outputs, absent `returnValue`, and
  the `proof-runner-outputs-present-verified` machine status before
  allowing `officialZkir: true` / `rawZkirEmitted: true`.
- The serializer candidate-input readiness gate now treats an empty
  v2.1 IrSource program as valid only when the typed official-text AST
  is exactly a one-instruction `wire.return-unit` circuit with return
  type `[]`. The candidate map must still carry explicit
  `memoryLayout: []` and `instructionMappings: []` arrays, so missing
  map fields and non-unit empty candidates remain fail-closed.
- This slice intentionally does not introduce an IrSource no-op
  instruction. Unit completion remains represented as `return-unit` in
  plan/draft/wire/direct artifacts and as no emitted IrSource
  instruction at the official v2.1 layer.

One hundred-twenty-fifth implementation slice (2026-07-05):

- Grouped read-only ledger snapshot identity is now hardened for
  duplicate COBOL leaf names. ABI-derived boundary declarations preserve
  `groupPath`, and the local adapter no longer lets a grouped leaf whose
  compact name was qualified for disambiguation be satisfied by the bare
  source leaf name.
- The new focused duplicate-group fixture declares both `LEFT-STATE` and
  `RIGHT-STATE` with an `ACCOUNT-NONCE` leaf. The verified
  official-direct replay succeeds only when `ledgerSnapshots` supplies
  `right_state_account_nonce`; bare `account_nonce` and source-only
  `ACCOUNT-NONCE` rows fail in `input-adapter` before proof generation
  or verifier invocation.
- The promoted duplicate-group path still preserves `sourceName:
  ACCOUNT-NONCE`, `compactName: right_state_account_nonce`, and
  `groupPath: [RIGHT-STATE]` in ABI/proof metadata, while the IrSource
  map records the same ledger snapshot as `valueName:
  right_state_account_nonce` with `[64]` field-bit width. This is grouped
  ledger-read hardening only; map membership/non-membership promotion
  remains open.

One hundred-twenty-sixth implementation slice (2026-07-05):

- Verified selected external pins are now bound to the exact selected
  evidence tuple, not just selected contract name/version. Serializer
  command/library pins must match the selected source URI, source
  repository ref, content digest, `midnight-zkir` crate name/version,
  IrSource format, and instruction-set version. Proof-tool and
  proof-runner pins must match the selected source URI, source
  repository ref, and content digest.
- New focused pin-validation coverage rejects official-looking but stale
  selected evidence: wrong selected source URI, wrong digest, wrong
  source repository ref, wrong serializer crate version, and wrong
  serializer instruction-set version all classify as `invalid-pin` with
  stable `verified-pin-*-not-selected-*` blockers. Linter-only evidence
  remains distinct from serializer command/library evidence and still
  cannot pin the serializer contract by itself.
- This is MZK-F/I/J selected-decision hardening only. It does not replace
  the fake verified tool/runner harness with audited public runner/tool
  execution evidence; that remains the first open row in the
  `Real official ZKIR/proof contract pin` work packet.

One hundred-twenty-seventh implementation slice (2026-07-05):

- The three library-interface pin kinds now have direct focused
  validation coverage instead of relying on their command-contract
  siblings. `official-serializer-library-interface`,
  `official-proof-tool-library-interface`, and
  `official-proof-runner-library-interface` each have a positive
  selected-evidence fixture that validates as `valid-official-pin` and a
  negative selected-evidence mismatch fixture that remains `invalid-pin`.
- The tests intentionally keep the library-interface command-surface
  shape aligned with command-contract pins: serializer library pins still
  declare `mock-compile <candidate>`, proof-tool library pins still
  declare the `compile` surface, and proof-runner library pins still
  declare `prove-and-verify`. This is branch coverage and regression
  protection only; audited public tool/library execution evidence
  remains open.

One hundred-twenty-eighth implementation slice (2026-07-05):

- The official IrSource helper classifier now treats BLS12-381 helper
  spellings as known cryptographic helpers instead of arbitrary
  non-identity calls. Focused synthetic encoder-input coverage checks
  `bls12_381_g1_equal`, `bls12_381_g2_hashToGroup`,
  `bls12_381_mulMlResult`, and `BLS12-381-FINALVERIFY`.
- These rows still fail closed with
  `official-irsource-crypto-helper-semantics-not-pinned:<name>` and do
  not emit official IrSource instructions. This is MZK-O diagnostic
  hardening only; BLS builtin/proof semantics remain unpinned for
  `MIDNIGHT-ZKIR-V1`.

One hundred-twenty-ninth implementation slice (2026-07-05):

- Static public `Vector<Uint<64>>` returns now join the promoted
  official IrSource subset. The return-only vector path still requires a
  counted public vector flow into `wire.return`, but the supported return
  element set now covers `Bytes<N>` and exactly `Uint<64>`.
- The IrSource writer scalarizes `PIC 9 OCCURS 3 TIMES` return inputs as
  `[8, 8, 8]`, emits one public input and one return output per
  occurrence, and records 64-bit field-width metadata in the source map.
  Focused coverage also keeps raw `USAGE DATA OCCURS` returns blocked
  with `official-irsource-vector-return-element-type-unsupported`.
- Verified fake-runner replay now covers a source-level
  `GOBACK RETURNING NUMBERS` fixture with integer `vectorElements`,
  `returnOccursCount: 3`, `returnVectorElementType: "Uint<64>"`, and
  official-direct promotion under verified pins. A negative integer
  vector element fails in the replay input adapter before proof-runner
  invocation. At this slice boundary, numeric vector
  membership/indexing, `Vector<Field>`, `Vector<Data>`, nested vectors,
  private vectors, dynamically constructed vectors, and general vector
  scalarization remained out of the promoted subset; later slices add
  numeric membership/indexing and a narrow native-Field vector subset.

One hundred-thirtieth implementation slice (2026-07-05):

- Static public `Vector<Uint<64>>.includes(Uint<64>)` and
  `Vector<Uint<64>>[Uint<64>]` reads now join the official IrSource
  success subset. They reuse the scalarized public-vector path already
  used for fixed-byte vectors. At this slice boundary, the shared
  supported-element allowlist is intentionally still only `Bytes<N>` or
  exactly `Uint<64>`; the next slice extends that list only for native
  scalar Field vector shapes.
- The includes path for `PIC 9 OCCURS 3 TIMES` plus a `PIC 9` needle
  emits four 8-byte public inputs, compares elements with `test_eq`,
  combines matches through Boolean OR lowering, and binds the Boolean
  result as an `includes-call-output`.
- The indexed-read path for `PIC 9 OCCURS 3 TIMES` plus a `PIC 9` index
  emits three 8-byte vector inputs plus one 8-byte index input, preserves
  CABOL's one-based source index range assertions, and binds the selected
  8-byte field as an `index-access-output`.
- Verified fake-runner replay now covers numeric membership returning the
  matched `Uint<64>` needle and numeric indexing returning the selected
  `Uint<64>` element. At this slice boundary, `Vector<Field>`,
  `Vector<Data>`, nested vectors, private vectors, dynamically
  constructed vectors, non-`Uint<64>` numeric vector element types,
  arithmetic over selected numeric elements, map/vector combinations,
  and general vector scalarization remain blocked.

One hundred-thirty-first implementation slice (2026-07-05):

- Static public `Vector<Field>` returns,
  `Vector<Field>.includes(Field)`, and `Vector<Field>[Uint<64>]` reads
  now join the official IrSource success subset. This is native Field
  vector support only: each Field occurrence or includes needle uses the
  same one-slot 32-byte native scalar layout already used by the narrow
  Field identity/conditional paths.
- The return path scalarizes `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS
  N TIMES` public arguments as repeated `[32]` Field slots, emits one
  return output per occurrence, preserves `returnOccursCount` /
  `occursCount` metadata, and validates integer `vectorElements` replay
  payloads against the Field range before proof-runner invocation.
- The includes path initializes only scalar public Field inputs that
  flow through references/assignments into a supported
  `Vector<Field>.includes(Field)` needle position. It emits field
  equality checks plus Boolean OR lowering and returns the membership
  Boolean in the lifecycle fixture; it does not promote arbitrary scalar
  Field returns.
- The indexed-read path reuses the static vector mux lowering, keeps
  CABOL's one-based index range assertions, and binds the selected
  element as a one-slot 32-byte `index-access-output`.
- `Vector<Data>`, nested vectors, private vectors, dynamically
  constructed vectors, broader scalar Field usage, map/vector
  combinations, arithmetic over selected elements, and general vector
  scalarization remain blocked.

One hundred-thirty-second implementation slice (2026-07-05):

- Literal-only `Uint<64>` arithmetic `wire.expr.binary-op` rows now
  fold inside the official IrSource writer when both operands are
  `wire.expr.uint-literal` producers and the exact result fits the
  unsigned 64-bit range. The fold emits a single `load_imm` for the
  result and records the output wire with
  `bindingKind: binary-op-constant-fold-output`.
- The fold is intentionally compile-time only. Public-input, ledger,
  witness, selected-vector, and otherwise runtime arithmetic still
  fails closed with
  `official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:<op>`
  except for the later guard-pinned small public positive literal-delta
  `Uint<64>` add/subtract shapes; broader bounded unsigned overflow/range
  semantics remain unpinned for official IrSource.
- Constant arithmetic underflow, overflow, and divide-by-zero fail with
  dedicated blockers:
  `official-irsource-binary-op-uint-arithmetic-constant-underflow`,
  `official-irsource-binary-op-uint-arithmetic-constant-overflow`, and
  `official-irsource-binary-op-uint-arithmetic-constant-divide-by-zero`.
  Dependency-based fallback reporting reuses those blockers instead of
  degrading to the runtime range-policy diagnostic.
- The Midnight library now links `zarith` directly so this fold can
  evaluate max-width `Uint<64>` literals exactly instead of truncating
  through OCaml `int`.

One hundred-thirty-third implementation slice (2026-07-06):

- The selected external contract decision now records selected binary
  tool names alongside the selected serializer, proof-tool, and
  proof-runner contracts: `zkir` for the serializer/proof-tool surface
  and `midnight-proof-runner` for replay.
- Verified serializer, proof-tool, and proof-runner pins now fail closed
  if their declared `binaryToolName` does not match the selected binary
  name in the shared decision. This is separate from command-template
  validation, so an internally consistent wrapper such as
  `midnight-proof-tool --version` plus
  `midnight-proof-tool compile ...` still remains untrusted unless that
  binary is the selected one.
- Command-bearing pins now bind executable templates to their declared
  binary. Serializer `validationCommand`, proof-tool
  `versionProbeCommand` / `compileCommand`, and proof-runner
  `versionProbeCommand` / `proveAndVerifyCommand` must start with the
  declared binary name, allowing a path whose basename matches the
  selected name but rejecting a different tool. Proof-tool and
  proof-runner version probes also require an explicit `--version`
  argument.
- Focused validation coverage now distinguishes
  `validation-command-binary-mismatch`,
  `version-probe-command-binary-mismatch`,
  `compile-command-binary-mismatch`,
  `prove-and-verify-command-binary-mismatch`,
  `verified-pin-binary-tool-not-selected-serializer`,
  `verified-pin-binary-tool-not-selected-proof-tool`, and
  `verified-pin-binary-tool-not-selected-proof-runner`.
- This is local contract hardening only. Row 1 still remains open for
  audited public serializer/proof-tool/proof-runner execution evidence
  and any future real-tool stdout/version-output contract; this slice
  deliberately does not guess a stricter version-output parser.

One hundred-thirty-fourth implementation slice (2026-07-06):

- Typed static public `Vector<Boolean>` returns,
  `Vector<Boolean>.includes(Boolean)`, and
  `Vector<Boolean>[Uint<64>]` reads now join the official IrSource
  success subset at the Midnight-IR layer. At this slice, CABOL source
  still lacked a first-class Boolean storage / `OCCURS` declaration
  spelling, so these fixtures intentionally entered through synthetic
  typed IR rather than parsed `.cabol` source; slice 135 below adds the
  parsed `PIC BOOLEAN` spelling.
- The Boolean vector return path scalarizes each occurrence as one
  proof field with byte width `[1]` and semantic bit width `[1]`, emits
  one return output per occurrence, preserves `returnOccursCount` /
  `occursCount` metadata, and validates Boolean `vectorElements` replay
  payloads before proof-runner invocation. A replay element shaped as an
  integer now fails in the `input-adapter` phase with the same
  section/name-qualified vector-element diagnostics as the byte, uint,
  and Field vector paths.
- The Boolean includes path compares each one-bit element with a
  one-bit Boolean needle using `test_eq`, combines matches through the
  existing Boolean OR lowering, and binds the result as an
  `includes-call-output`. The indexed-read path reuses the static vector
  mux lowering, keeps CABOL's one-based range assertions, and binds the
  selected one-bit Boolean as an `index-access-output`.
- Public proof-input initialization now derives `constrain_bits` from
  semantic field bit widths for typed wires rather than blindly using
  byte width. Existing byte, uint, and Field vector widths are
  unchanged; `Vector<Boolean>` now records and constrains one-bit
  scalarized inputs.
- Typed-model validation now rejects wires whose `type` and
  `vectorElementType` metadata disagree, including scalar `type` rows
  carrying vector metadata. This keeps malformed typed IR from reaching
  IrSource memory layout / proof-input constraint emission.
- `Vector<Data>`, nested vectors, private vectors, dynamically
  constructed vectors, broader
  scalar Field usage, map/vector combinations, arithmetic over selected
  elements, and general vector scalarization remain blocked.

One hundred-thirty-fifth implementation slice (2026-07-06):

- Source-level Boolean vector declarations are now supported for the
  promoted static public vector subset through the explicit
  `PIC BOOLEAN` spelling. The lexer accepts `BOOLEAN` as a whole picture
  token only in PIC/PICTURE mode, so the change does not reserve
  `BOOLEAN` as a normal identifier or introduce a global Boolean
  `USAGE` constructor. Generic validation suppresses the old unusual-PIC
  warning for this spelling and rejects it under `CARDANO-UPLC-V3` with
  `TARGET018`.
- Midnight source typing maps `PIC BOOLEAN` declarations to Compact
  `Boolean`; existing `LINKAGE SECTION ... OCCURS N TIMES` wrapping then
  produces `Vector<Boolean>` without a separate vector type constructor.
  Explicit `USAGE` clauses on `PIC BOOLEAN` are rejected with
  `MIDNIGHT-TYPE-006` rather than being interpreted as byte, integer,
  Field, or Data storage.
- Parsed CABOL fixtures now cover `PIC BOOLEAN OCCURS 3 TIMES` direct
  returns, `PIC BOOLEAN` vector membership, and `PIC BOOLEAN` vector
  indexed reads through IrSource preflight and verified official-direct
  lifecycle replay. The proof layout remains the typed-IR layout from
  slice 134: one proof byte slot per Boolean occurrence with semantic
  one-bit constraints.
- Data vectors, nested vectors, private vectors, dynamically constructed
  vectors, broader scalar Field usage, map/vector combinations,
  arithmetic over selected elements, and general vector scalarization
  remain blocked or unspecified.

One hundred-thirty-sixth implementation slice (2026-07-06):

- Source-level scalar `PIC BOOLEAN` public inputs now have a verified
  official-direct checked-copy identity path. The parsed CABOL fixture
  declares `FLAG PIC BOOLEAN`, moves
  `FUNCTION IDENTITY(FLAG)` into a local `OUT-FLAG PIC BOOLEAN`, and
  returns that local value. Lowering renders the Compact signature as
  `export pure circuit run(flag: Boolean): Boolean`, preserving the
  source-level Boolean storage spelling rather than relying on a
  synthetic typed row.
- The official IrSource candidate emits the same closed
  `identity<Boolean>` shape as the synthetic Boolean-input coverage: one
  public Boolean wire, `wire.expr.function-call`, `wire.return`, one
  proof input, `copy`, and a `constrain_bits` row with `bits: 1`.
  The IrSource map records `fieldByteWidths: [ 1 ]`,
  `fieldBitWidths: [ 1 ]`, and
  `bindingKind: "identity-function-call-output"`.
- Verified replay accepts both `{ "boolean": true }` and
  `{ "boolean": false }` for the scalar `flag` argument, records the
  Boolean boundary/payload shape, generates official `.zkir`, `.bzkir`,
  `.prover`, `.verifier`, proof, and verification artifacts, and
  promotes with
  `officialSuccessPromotionStatus: promoted-official-direct-zkir`.
  A non-Boolean replay payload such as `{ "integer": "1" }` fails in
  the input adapter with
  `official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flag`
  before proof-runner invocation and keeps `officialZkir: false`.
- This closes the scalar source-level Boolean input gap left by the
  earlier zero-input Boolean literal identity and source-level
  `PIC BOOLEAN OCCURS` vector slices. It does not change the fail-closed
  status for arbitrary Boolean mutation/merge shapes, private Boolean
  witnesses, map/vector combinations, or non-identity Boolean functions.

One hundred-thirty-seventh implementation slice (2026-07-06):

- Source-level public scalar `ZK-FIELD-ELEMENT` branch returns now join
  the promoted official-direct subset for the narrow immediate-return
  source shape:
  `IF FLAG GOBACK RETURNING YES-FIELD ELSE GOBACK RETURNING NO-FIELD`.
  The fixture is parsed from CABOL, renders
  `choose_field_branch(flag: Boolean, yes_field: Field, no_field: Field): Field`,
  and keeps `YES-FIELD` / `NO-FIELD` as `PIC 9(78) USAGE IS
  ZK-FIELD-ELEMENT` public arguments.
- The direct IrSource emitter now recognizes Field wires flowing through
  a `wire.expr.reference` into a branch arm `wire.return` as native
  Field-safe only when the enclosing `wire.branch` has exactly one then
  operation, exactly one else operation, both operations resolve to
  Field returns, neither returned wire is raw `USAGE DATA`, and the
  condition is Boolean. This deliberately avoids changing
  `field_byte_widths_for_type`, `wire_widths`, or generic Field return
  handling, so arbitrary Field/Data scalarization beyond the promoted
  native return/copy/select shapes remains blocked.
- The candidate uses three public proof inputs, one one-bit Boolean
  condition slot and two native 32-byte Field slots, lowers the branch
  return to `cond_select` plus `output`, records the public Field inputs
  and expression-reference copies in the IrSource map, and no longer
  reports `official-irsource-type-unsupported` or
  `official-irsource-wire-memory-unbound` for this source shape.
- Verified replay now promotes both true-branch and false-branch
  executions under the fake official proof-runner contract, checks the
  returned scalar Field proof output against the selected branch value,
  and rejects a negative `yes_field` replay payload in the local input
  adapter with
  `official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:yes_field`
  before proof-runner invocation.

One hundred-thirty-eighth implementation slice (2026-07-06):

- Literal-only `Uint<64>` arithmetic rows now have verified
  official-direct proof-runner promotion for the already-implemented
  constant-fold path. The lifecycle fixture is synthetic Midnight IR so
  the direct emitter sees `wire.expr.uint-literal`, `wire.expr.binary-op`
  with `operatorKind: "add"`, assignment, and return rows rather than a
  parsed-source `COMPUTE` that has already folded before the direct
  emitter.
- The IrSource candidate stays zero-input, emits
  `load_imm "0000000000000003"` for `(1 + 2)`, records
  `bindingKind: "binary-op-constant-fold-output"` with
  `fieldByteWidths: [ 8 ]`, and writes the folded value to the public
  return boundary. Verified replay checks the structured scalar integer
  proof-output boundary, generates official `.zkir`, `.bzkir`,
  `.prover`, `.verifier`, proof, and verification artifacts, and
  promotes with
  `officialSuccessPromotionStatus: promoted-official-direct-zkir`.
- This does not change the fail-closed runtime arithmetic policy for
  broad arithmetic: public-input, ledger, witness, selected-vector, and
  otherwise nonconstant `Uint<64>` arithmetic still reports
  `official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:<op>`
  unless it is a later guard-pinned small positive literal-delta add/subtract shape. Full official unsigned
  overflow/range semantics remain unpinned.

One hundred-thirty-ninth implementation slice (2026-07-06):

- Straight source-level public scalar Field returns now have a narrow
  official IrSource and verified replay path. The direct emitter accepts
  public `COMPUTATIONAL-X` / `ZK-FIELD-ELEMENT` Field wires when their
  only semantic receiver is a standalone `wire.return`, either directly
  via `GOBACK RETURNING SOURCE-FIELD` or through a copy-only
  `MOVE SOURCE-FIELD TO OUTPUT-FIELD` followed by
  `GOBACK RETURNING OUTPUT-FIELD`.
- The path keeps generic `field_byte_widths_for_type` unchanged. It
  allocates one native 32-byte proof input for the public Field,
  records `fieldByteWidths: [ 32 ]`, emits the return `output`, and
  avoids the old `official-irsource-type-unsupported` /
  `official-irsource-wire-memory-unbound` blockers for this exact
  receiver chain.
- Verified official-direct replay now promotes the direct-return fixture,
  records scalar Field replay policy for `source_field`, writes the
  official text/binary/key/proof/verification artifacts, and rejects a
  negative scalar Field replay payload in the input adapter before the
  proof runner is invoked.
- At this slice, branch return/reject Field authorization remained
  outside the promoted subset; it was promoted later by the dedicated
  return/reject Field branch slice. Raw `USAGE DATA`, private Field
  values, disclosed Field writes, and general Field/Data scalarization
  remain outside the promoted subset. The straight-return receiver
  explicitly excludes `wire.return` operations that are branch arms
  unless they are already covered by a dedicated branch receiver rule.

One hundred-fortieth implementation slice (2026-07-06):

- Public native scalar Field equality now has a narrow official IrSource
  path, with verified replay for the source-level equality branch. The
  direct emitter treats public
  `COMPUTATIONAL-X` / `ZK-FIELD-ELEMENT` Field wires as native only when
  their receiver is a `wire.expr.binary-op` equality/inequality row with
  both operands typed `Field`, matching instruction input/output wire
  lists, a Boolean output, and no raw `USAGE DATA` operand.
- The row lowers to `test_eq` over the two native 32-byte Field proof
  inputs, plus `not` for `Field != Field`, and records the Boolean
  `binary-op-output` in the IrSource map. This keeps generic
  `field_byte_widths_for_type` unchanged and avoids opening arbitrary
  Field/Data scalarization.
- Parsed source-level `IF LEFT-FIELD IS EQUAL TO RIGHT-FIELD` now has
  source coverage and verified official-direct replay for the
  Boolean-return branch shape. The replay fixture records two scalar
  Field entry arguments, validates the Boolean proof output, and rejects
  a negative `left_field` value in the input adapter before invoking the
  proof runner.
- Malformed binary-op rows whose payload wire IDs disagree with
  `inputWireIds` / `outputWireIds` stay fail-closed with named
  `official-irsource-binary-op-*-wire-mismatch` blockers before the row
  can emit `test_eq` or bind a `binary-op-output`.
- Parsed source-level `COMPUTE RESULT-VALUE = 1 + 2` now also has
  verified replay evidence. Source lowering folds that expression before
  direct emission into a zero-input `wire.expr.uint-literal` /
  `uint-literal-output` path, distinct from the synthetic
  `wire.expr.binary-op` literal-only arithmetic fixture.

One hundred-forty-first implementation slice (2026-07-06):

- Source-level public scalar Field inequality now has the same verified
  official-direct replay evidence as the equality branch shape.
  `IF LEFT-FIELD IS NOT EQUAL TO RIGHT-FIELD` lowers to a
  `wire.expr.binary-op` row with `operatorKind: not-equal`, emits
  `test_eq` plus `not`, feeds the Boolean branch `cond_select`, and
  returns a Boolean output.
- The replay fixture uses two valid native scalar Field entry arguments
  for the unequal branch, records the same two 32-byte public proof
  inputs, and rejects an out-of-range `right_field` replay payload in the
  input adapter before invoking the proof runner.
- This closes the previous evidence gap where `Field != Field` had
  focused IrSource lowering coverage but source-level verified lifecycle
  replay covered only the `IS EQUAL TO` spelling. It does not broaden raw
  `USAGE DATA`, private Field, mutable Field, or general Field/Data
  scalarization.

One hundred-forty-second implementation slice (2026-07-06):

- Native scalar Field constants now promote through the official IrSource
  path. A working-storage declaration such as
  `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT VALUE 42` reaches the emitter as
  a `Field` constant wire and initializes one native 32-byte slot with a
  big-endian `load_imm`, recorded as `bindingKind: "constant"` and
  `fieldByteWidths: [ 32 ]`.
- Decimal literals assigned to scalar Field targets now use the target
  type context in the direct plan. The wire opcode remains
  `wire.expr.uint-literal` because the payload is a decimal integer, but
  `expressionType: "Field"` drives the emitter into a
  `field-literal-output` path with the same native 32-byte layout.
- Both constant and literal paths validate decimal payloads under the
  pinned Compact v1 scalar Field range. Negative, malformed, or
  over-modulus values fail closed with
  `official-irsource-field-constant-*` or
  `official-irsource-field-literal-*` blockers. Raw `USAGE DATA`, private
  Field, disclosed Field writes, mutable Field merges, and general
  Field/Data scalarization remain outside this slice.
- Verified replay now covers a zero-input source-level scalar Field
  constant return. Focused IrSource tests also cover `MOVE 42 TO
  RESULT-FIELD` and synthetic over-range/negative blocker cases.
- This slice does not replace the parser-wide `INTEGER_LITERAL` payload
  type. Arbitrary 78-digit source numerals remain a frontend literal
  representation task; the new emitter range checks cover direct
  IrSource payloads and source literals that already pass the parser.

One hundred-forty-third implementation slice (2026-07-06):

- Source-level public scalar Field return/reject authorization branches
  now promote through the official IrSource path for the narrow parsed
  CABOL shape whose `IF FLAG` arms are one immediate
  `GOBACK RETURNING SOURCE-FIELD` and one immediate
  `REJECT-TRANSACTION CODE ...`. The direct emitter recognizes the
  return-arm Field wire as native only when the enclosing `wire.branch`
  has exactly one return operation, one reject operation, and a Boolean
  condition.
- The branch lowerer emits an authorization `assert` against the branch
  condition and then emits the surviving return `output`; the inverted
  reject/return polarity emits `not` before `assert`. The promoted shape
  preserves the same native scalar Field ABI as straight returns:
  one public 32-byte Field proof input and `fieldByteWidths: [ 32 ]`.
- Verified lifecycle replay covers the successful return/reject path and
  rejects a negative `source_field` replay payload in the input adapter
  before proof-runner invocation. Focused IrSource tests cover both
  branch polarities and assert that the old two-return-arm blocker and
  unbound Field wire fallback are absent.
- This is intentionally not a general Field control-flow promotion. Raw
  `USAGE DATA`, private Field values, branch/path-sensitive disclosed
  Field writes, mutable Field branch-state joins, nested/multi-operation
  branch bodies, and arbitrary Field/Data scalarization remain outside
  the promoted subset.

One hundred-forty-fourth implementation slice (2026-07-06):

- Straight-line source-level public scalar Field disclosed ledger writes
  now promote through the official IrSource path for the narrow
  `MOVE PASSING-FIELD TO CURRENT-FIELD WITH DISCLOSURE` shape. The
  direct emitter treats the source `Field` wire as native only when the
  terminal assignment is disclosed, writes a `Field` ledger target, is
  not a branch arm, and reaches a ledger-write wire.
- The IrSource writer reuses the same one-slot scalar Field ABI as
  Field returns and equality: one public 32-byte proof input,
  `bindingKind: "assignment-output"`, and one `outputKind:
  "ledger-write"` row with `fieldByteWidths: [ 32 ]`.
- Verified lifecycle replay covers the successful disclosed Field write,
  validates a structured `ledgerWrites` proof-output row named
  `current_field`, writes binary/proof artifacts for `set_field`, and
  rejects a negative `passing_field` replay payload in the input adapter
  before proof-runner invocation.
- At this slice, selected or path-sensitive Field ledger writes remained
  unpromoted. The later two hundred-second implementation slice promotes
  the exhaustive same-target Field branch-write case under the selected
  branch policy.

One hundred-forty-fifth implementation slice (2026-07-06):

- The generated-property harness now carries the straight-line scalar
  Field disclosed ledger-write path as a first-class positive model and
  replay-schema scenario. `generated_model.ml` models
  `DISCLOSED-LEDGER-FIELD-OFFICIAL.set_field` with canonical
  `PIC 9(78) USAGE IS COMPUTATIONAL-X` declarations while retaining
  `ZK-FIELD-ELEMENT` source-sugar spelling metadata.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` now validate and parse that
  generated source. At this slice the replay-schema cycle was twenty-eight
  scenarios wide; a then-current later cycle was forty-four scenarios. It includes
  `verified-disclosed-field-success` with a redacted
  `entryArguments/passing_field` row and a structured
  `ledgerWrites/current_field` proof-output row. Row assertions pin
  section/name/kind/type/payload shape, while artifact-level checks pin
  the scalar Field policy metadata and decimal-integer payload shape.
- This is MZK-P/PBT-B/C/E/G coverage for the already-promoted MZK-L
  straight-line Field write subset. It does not broaden Field disclosure
  semantics to branch/path-sensitive ledger writes or maps.

One hundred-forty-sixth implementation slice (2026-07-06):

- The selected same-target branch ledger-write rule now has focused
  parsed-CABOL Boolean replay evidence. The new
  `BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL` lifecycle fixture discloses
  either `THEN-FLAG` or `ELSE-FLAG` into a `PIC BOOLEAN` ledger target under
  an exhaustive public `IF`, then runs both true and false replays through
  the verified fake proof-tool and proof-runner gate.
- The assertions pin the existing MZK-L policy rather than broadening it:
  the manifest and proof index record
  `select-exhaustive-same-target-set-if-else-ledger-write-v1`, one selected
  target (`current_flag`), no path-sensitive targets, `compactType:
  "Boolean"`, a `branch-selected-ledger-write-output` binding, a
  `ledger-write` output, one-byte field storage, and one-bit IrSource
  constraints. The proof-output validator accepts structured Boolean
  `ledgerWrites` payloads for both selected arms.
- This closes the evidence gap between the documented `Uint`/`Boolean`
  scalar selected-branch policy and the prior lifecycle fixtures, which
  covered `PIC 9` scalar and exact `OCTET-VECTOR LENGTH 32` branch writes.
  At this slice it did not promote Field branch writes; those are
  promoted later by the two hundred-second implementation slice. It also
  does not promote map writes, non-exhaustive branches, missing/repeated
  target sets, or arm bodies with extra non-ledger statements.

One hundred-forty-seventh implementation slice (2026-07-06):

- CABOL declaration `VALUE` clauses now accept the COBOL-85-style
  Boolean operands `TRUE` and `FALSE`. This resolves the parser
  inconsistency where expression operands could use Boolean literals but
  declarations such as `01 SOURCE-FLAG PIC BOOLEAN VALUE FALSE.` failed
  before Midnight lowering.
- Midnight initializer validation now routes every declaration
  initializer through the same assignment-source type rules used for
  `MOVE`. That preserves existing literal-width checks while making
  mismatched initializers fail closed: `PIC BOOLEAN VALUE TRUE/FALSE` is
  valid, but `PIC 9 VALUE TRUE` and `PIC BOOLEAN VALUE 1` report
  `MIDNIGHT-TYPE-002` instead of being coerced into another domain or
  silently accepted.
- The source-level Boolean declaration-initializer path now has parser,
  lexer, IrSource, and verified official-direct lifecycle evidence.
  `PIC BOOLEAN VALUE FALSE` lowers as a zero-input Boolean constant with
  `bindingKind: "constant"`, `fieldByteWidths: [ 1 ]`,
  `fieldBitWidths: [ 1 ]`, and `load_imm "00"`. The lifecycle fixture
  also covers `PIC BOOLEAN VALUE TRUE`, zero required replay inputs,
  `load_imm "01"`, and promotion through the verified fake proof-tool
  and proof-runner gate.
- This is intentionally just declaration initializer support for the
  existing Boolean constant-wire subset. It does not broaden Boolean
  mutation, branch-state joins, private Boolean witnesses, map/vector
  combinations, or non-Boolean initializer coercions.

One hundred-forty-eighth implementation slice (2026-07-06):

- The generated-property harness now carries the promoted source-level
  Boolean declaration-initializer constant-return path as a first-class
  positive model and replay-schema scenario.
  `generated_model.ml` models
  `PURE-BOOLEAN-VALUE-CONSTANT-OFFICIAL.run` with
  `01 SOURCE-FLAG PIC BOOLEAN VALUE TRUE.` in `WORKING-STORAGE` and
  `GOBACK RETURNING SOURCE-FLAG.` as a zero-argument return.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the model, render the
  source, parse it through the real parser, and assert the lowered
  Midnight IR preserves `OpBool true` plus return type `Boolean` rather
  than accidentally using the fixed-byte constant path.
- The deterministic replay-schema cycle reached thirty-two scenarios
  at this slice; a then-current later cycle was forty-four scenarios. It includes
  `verified-boolean-value-constant-success`. The fake
  proof runner returns a structured Boolean `returnValue`, the replay
  input has empty `entryArguments`, `ledgerSnapshots`, and
  `witnessReturns`, and the artifact assertions pin that no replay input
  rows are required before verified official-direct promotion.
- This is MZK-P/PBT-C/E/G coverage for an already promoted MZK-G/H/J
  source shape. It does not broaden Boolean lowering semantics beyond
  source-level declaration initializers and the existing Boolean
  constant-wire subset.

One hundred-forty-ninth implementation slice (2026-07-06):

- `generated-model-invalid-replay-determinism` is now a first-class
  generated-property harness command. It runs
  `generated-model-invalid-replays` twice with the same seed/count into
  separate replay directories and compares the sorted filenames plus
  exact JSON bytes.
- The guard exercises the existing invalid replay families, including
  parser/lowerer source failures, ABI-boundary input-adapter and
  proof-setup failures, map proof ABI contract failures, map proof
  spoofing failures, and malformed direct-emitter artifact-shape
  failures. With `--count 9`, the current fixture set compares 32 replay
  files across the two runs.
- This advances MZK-P's artifact-determinism requirement for minimized
  replay files. It intentionally does not extract the standalone replay
  runner, broaden positive scenario generation, or promote any new
  Midnight/ZKIR source semantics.

One hundred-fiftieth implementation slice (2026-07-06):

- The generated invalid-profile model now has a
  `map-lookup-fail-closed` family. The initial `missing-selected-key`
  case models `LEDGER-MAP-LOOKUP.lookup_balance` with selected key
  `account_key`, map `balances`, expected phase `input-adapter`, and
  stable code `official-proof-runner-replay-map-lookup-key-not-found`.
  The `missing-selected-key-row` case uses the same ABI contract but
  omits the `entryArguments/account_key` row and expects
  `official-proof-runner-replay-map-lookup-selected-key-not-found`
  plus the backend-selected-key-not-materialized companion failure. The
  follow-up `missing-snapshot` case omits the `ledgerSnapshots/balances`
  row and expects
  `official-proof-runner-replay-map-lookup-snapshot-not-found`. Later
  fail-closed cases cover duplicate normalized map keys plus missing and
  mismatched selected-value boundary metadata.
- `generated-model-invalid-replays` now writes a
  `map-lookup-fail-closed` replay payload. It stores fixture metadata,
  redaction flags, and SHA-256 digests only; replay execution locally
  rebuilds a full replay input with distinct selected and ledger map
  keys, invokes `official_replay_input_validation_json`, and asserts the
  failure fragment
  `official-proof-runner-replay-map-lookup-key-not-found:input-adapter:mapLookupEvidence:balances`.
- The replay assertion pins the fail-closed evidence row: membership is
  unmatched, snapshot commitment metadata is computed, selected-entry
  material is absent, membership proof and selected-value membership
  binding remain blocked, only the snapshot derived proof input is
  materialized, raw key material is absent, and no proof-runner
  invocation is allowed. The omitted selected-key row assertion pins
  `selectedKeyValuePresent: false`,
  `blockedBySelectedKeyValidation: true`, and the companion
  `official-proof-runner-replay-map-lookup-selected-key-not-materialized`
  failure without exposing the key. The missing-snapshot assertion pins
  the same
  redaction and blocked-membership contract while requiring the snapshot,
  selected-entry, and selected-value derived proof-input rows to be
  absent. The selected-value boundary assertions pin
  `membershipMatched: true`, `selectedValuePresent: true`, and
  `selectedValueBoundaryStatus` values
  `blocked-selected-value-boundary-missing` or
  `blocked-selected-value-boundary-mismatch` while requiring selected-entry
  and selected-value derived proof-input rows to stay absent.
  The selected-value wrong-domain assertion keeps the selected key and
  map snapshot present but emits the selected map entry value with a
  bytes payload where the ABI expects `Uint<64>`, then requires the
  adapter to fail at `ledgerSnapshots:balances.value1` before snapshot,
  selected-entry, selected-value, membership, or selected-value-membership
  derived rows are materialized.
- Generated map ABI, proof-spoof, and map-lookup fail-closed replay
  files now also digest-bind the `ledger-map-lookup` Midnight ABI and
  official-direct `mapLookupEvidenceLowering` evidence text. This is
  MZK-P/MZK-K fail-closed replay hardening only; it does not promote map
  lookup to official ZKIR.

One hundred-sixty-seventh implementation slice (2026-07-07):

- Production `cabol replay` now exact-checks generated
  `payloadKind: "map-lookup-fail-closed"` artifacts. It rebuilds the
  canonical `LEDGER-MAP-LOOKUP` CABOL fixture, regenerates the Midnight
  ABI and official-direct map-lookup evidence text digests, reconstructs
  the redacted replay input for the fail-closed case, reruns
  `official_replay_input_validation_json`, and byte-compares the stable
  generated invalid-profile machine diagnostic row.
- The map fail-closed fixture matrix now distinguishes selected-key
  membership miss from omitted selected-key row. The new
  `missing-selected-key-row` fixture omits `entryArguments/account_key`,
  expects
  `official-proof-runner-replay-map-lookup-selected-key-not-found`, also
  asserts the companion selected-key-not-materialized backend failure,
  and pins `selectedKeyValuePresent: false` /
  `blockedBySelectedKeyValidation: true` while preserving redaction.
- At that slice boundary, the same matrix had nine canonical fixture
  classes. The
  `selected-value-wrong-domain` fixture keeps the selected key and map
  snapshot rows present but serializes the selected map entry value with
  a bytes payload where the ABI `mapBoundary.value` expects `Uint<64>`.
  It fails locally in the adapter with
  `official-proof-runner-replay-missing-integer` at
  `input-adapter:ledgerSnapshots:balances.value1`, records
  `blockedByMapValidation: true`, and proves that snapshot commitment,
  selected-entry commitment, selected-value, membership, and
  selected-value-membership derived rows are not materialized. The new
  `missing-map-boundary` fixture removes the
  `inputAdapterContract.ledgerSnapshots.balances` boundary row, expects
  `official-proof-runner-replay-map-lookup-boundary-not-found`, and
  proves that snapshot commitment, selected-entry commitment, and
  selected-value derived proof inputs are not materialized when the
  map boundary contract disappears. The existing
  `missing-selected-key-boundary` fixture mutates
  `mapLookupEvidence.balances.selectedKey`, expects
  `official-proof-runner-replay-map-lookup-selected-key-boundary-missing`,
  and proves that selected-entry commitment and selected-value derived
  proof inputs are not materialized when the ABI-selected public key
  boundary disappears. The existing `missing-selected-value-boundary` and
  `selected-value-boundary-mismatch` fixtures mutate
  `mapLookupEvidence.balances.selectedValueBoundary`, fail locally at
  `input-adapter:mapLookupEvidence:balances.selectedValue`, record
  `selectedValueBoundaryStatus`, and prove that selected-entry commitment
  and selected-value derived proof inputs are not materialized.
- This remains fail-closed replay hardening only. It does not promote map
  lookup to official ZKIR or claim in-circuit membership/non-membership
  semantics.

One hundred-fifty-first implementation slice (2026-07-06):

- The generated-property positive model/renderer layer now carries the
  source-level scalar Field checked-copy shape:
  `FIELD-IDENTITY-OFFICIAL.run` takes public `SOURCE-FIELD PIC 9(78)
  USAGE IS COMPUTATIONAL-X`, executes `MOVE FUNCTION IDENTITY(SOURCE-FIELD)
  TO OUTPUT-FIELD`, and returns local `OUTPUT-FIELD`.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the typed model, render
  complete CABOL source, parse it through the real parser, and assert the
  lowered Midnight IR has a non-disclosed assignment whose compact source is
  `identity<Field>(source_field)` followed by a `Field` return of
  `output_field`.
- This is MZK-P/PBT-C/E/G coverage for an already-promoted MZK-G/H/J
  source-level Field identity path. It does not change the replay-schema
  scenario count, broaden Field/Data scalarization, or promote additional
  direct-ZKIR function-call semantics.

One hundred-fifty-second implementation slice (2026-07-06):

- The generated Midnight replay-schema property now compiles the Field
  identity success, over-modulus, and wrong-domain replay scenarios from
  `Model.midnight_field_identity_program ()` instead of the former
  handwritten `PURE-IDENTITY-FIELD-OFFICIAL` source fixture.
- The Field identity replay input JSON and `scenario_contract` assertion
  derive their contract from the generated model contract name, so the
  rendered source, replay manifest, and property assertion stay aligned on
  `FIELD-IDENTITY-OFFICIAL`.
- Follow-up, 2026-07-07: the same Field identity replay inputs are now
  generated-model-owned payloads too. Success and over-modulus use
  `Scenario_field_integer_text`; wrong-domain uses a byte-vector scenario
  value and expects
  `official-proof-runner-replay-missing-integer:input-adapter:entryArguments:source_field`.
- This closes the PBT-B/MZK-P replay-source alignment gap for the
  source-level Field identity checked-copy path. It does not change the
  then-current twenty-nine-scenario replay-schema cycle, broaden Field/Data
  scalarization, or promote additional direct-ZKIR function-call semantics.

One hundred-fifty-third implementation slice (2026-07-06):

- The generated-property model and positive renderer now carry the
  source-level scalar Boolean checked-copy shape:
  `BOOLEAN-IDENTITY-OFFICIAL.run` takes public `FLAG PIC BOOLEAN`,
  executes `MOVE FUNCTION IDENTITY(FLAG) TO OUT-FLAG`, and returns local
  `OUT-FLAG PIC BOOLEAN`.
- The shared generated identity renderer and parser/lowerer intent oracle
  now validate supported identity assignment-return shapes by semantic
  domain, preserving the existing `identity<Field>` checks while adding
  `identity<Boolean>` with canonical `PIC BOOLEAN` declarations.
- The deterministic generated replay-schema cycle reached thirty-two
  scenarios at this slice; subsequent slices expanded it, and the active
  matrix is now 119 scenarios.
  It compiles Boolean identity true-success, false-success,
  and wrong-domain cases from `Model.midnight_boolean_identity_program ()`;
  replay JSON and `scenario_contract` derive the contract from the
  generated model; the two success cases validate Boolean public-input
  rows and trusted proof-runner promotion; the wrong-domain case fails in
  input-adapter validation with
  `official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flag`
  before proof-runner invocation.
- Follow-up, 2026-07-07: the same Boolean identity replay inputs are now
  generated-model-owned payloads too. True/false use `Scenario_boolean`;
  wrong-domain uses an integer scenario value for the
  `official-proof-runner-replay-missing-boolean` adapter failure.
- This is MZK-P/PBT-B/C/E/G coverage for an already-promoted MZK-G/H/J
  source-level Boolean identity path. It does not broaden Boolean
  mutation/merge semantics, private Boolean witness semantics, or
  generic non-identity function-call lowering.

One hundred-fifty-fourth implementation slice (2026-07-06):

- The generated Midnight proof-runner replay-schema property now asserts
  `machineDiagnostics` rows directly instead of only checking
  top-level status/code. At this slice it pinned row count for all
  thirty-two scenarios; the current cycle pins the same fields for
  forty-four scenarios. It checks phase, stable diagnostic code,
  redaction status, artifact location,
  contract/status/outcome, and section/name location metadata where the
  replay failure identifies a boundary row.
- The row table distinguishes zero-diagnostic verified successes, the
  two verification diagnostics on untrusted no-pin runner success,
  input-adapter failures, proof-output failures, verifier-output
  failures, verifier rejection, observed contract rejection, and
  incomplete proof-circuit replay coverage. The replay-coverage case
  intentionally keeps `machineStatus.code` equal to the replay status
  while pinning its diagnostic row to
  `official-proof-runner-replay-incomplete-proof-circuit-coverage`.
- The property now also requires manifest and proof-index
  `officialDirectProofRunnerMachine.machineDiagnostics` projections to
  match the standalone replay artifact rows exactly. This tightens the
  MZK-N/PBT-G machine-row contract used by future replay and CI tooling.
- This is not MZK-K map lookup promotion. Map lookup remains blocked on
  real official membership-proof and selected-value membership-binding
  semantics; adapter-computed snapshot and selected-entry commitments
  remain fail-closed evidence only.

One hundred-fifty-fifth implementation slice (2026-07-06):

- Direct comparison evidence now carries explicit managed-reference
  provenance: `controlled-test-reference`,
  `compact-managed-toolchain-output`, `official-direct-promoted-output`,
  or unverified/untrusted reference classes. Rows expose
  `managedReferenceTrustStatus`, `managedReferenceReleaseEligible`,
  `releaseComparisonEligible`, and `releaseComparisonBlockers`.
- `officialDirectComparisonGate` now separates factual
  `byteComparisonStatus` from release-grade `status`. Controlled copied
  references, fake/local Compact-managed references, and official-direct
  self references may still produce `byte-match`, but they are counted as
  release-ineligible and keep `releaseGateSatisfied: false` with
  `official-direct-comparison-release-provenance-ineligible` until
  independent audited Compact/direct evidence exists.
- The generated property harness adds
  `midnight-direct-comparison-machine-schema`. It cycles a generated
  disclosed-ledger-write proof circuit through missing managed proof
  reference, byte mismatch, and copied byte match, then asserts stable
  comparison phase/layer/code/redaction/location rows, comparison
  state/result, manifest `directZkirComparisonStatus.machineDiagnostics`
  projection equality, and release-ineligible provenance.
- This tightens MZK-M/MZK-N/MZK-P release evidence without promoting map
  lookup or claiming public runner/tool compatibility.

One hundred-fifty-sixth implementation slice (2026-07-06):

- The normal Midnight compile API and CLI now expose
  `managedReferenceRoot` through `--midnight-managed-reference-root DIR`
  for `compile`, `batch`, and watch-triggered batch commands. This lets
  real comparison runs point at a separate managed `zkir/` / `keys/`
  tree instead of copying references into the current CABOL output
  directory.
- Managed-reference provenance now checks an external root before local
  toolchain status. A separate root therefore remains
  `external-reference-root-unverified` even when the current compile's
  toolchain manifest says `success` for fake Compact or
  `official-direct-zkir`; it cannot be mistaken for current-output
  Compact-managed evidence or official-direct self-reference evidence.
- Focused regression tests cover both the direct comparison renderer
  precedence case and a normal `compile_to_directory` run that compares a
  proof-boundary disclosed ledger-write circuit against an external
  managed root while keeping `releaseGateSatisfied: false`.

One hundred-fifty-seventh implementation slice (2026-07-06):

- The generated property model now includes a full two-entry
  `PRIVACY-BULLETIN-BOARD` positive program with `POST-MESSAGE` and
  `CLEAR-MESSAGE`, `PIC X(64)` message bytes, `OCTET-VECTOR LENGTH 32`
  keys, `WITNESS-STORAGE` secret input, local derived key scratch,
  guard/reject model records for `BB-POST-001`, `BB-CLEAR-001`, and
  `BB-AUTH-001`, intrinsic `FUNCTION PERSISTENT-HASH`, and six
  disclosure writes.
- The positive renderer emits the corresponding complete `.cabol`
  source with `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.`, condition-name
  guards, explicit `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY`,
  canonical `MOVE source TO target WITH DISCLOSURE`, and no legacy
  `CALL "PERSISTENT-HASH"` / witness `USING` / reversed disclosure
  syntax.
- `generated-model-positive-renderers` now parses and structurally checks
  that two-entry bulletin source. The existing
  `Verified_incomplete_replay_coverage` generated replay-schema scenario
  now compiles the rendered generated bulletin source instead of the
  hand-written golden fixture while intentionally keeping a single
  `post_message` replay input, preserving the incomplete-coverage
  assertion.
- `Verified_bulletin_bundle_success` now compiles the same rendered
  generated bulletin source with a versioned two-member replay bundle.
  It asserts bundle expansion, complete `post_message` / `clear_message`
  proof-circuit coverage, two successful proof-runner invocations,
  proof/verifier output array digest binding, trusted official-direct
  promotion, and the manifest comparison gate's release-ineligible
  official-direct self-reference facts.
- This advances MZK-M/MZK-P and PBT-C/PBT-E/PBT-G source ownership for
  the bulletin flow. It does not claim audited Compact/direct comparison,
  comparison-gate release satisfaction, or public runner/tool
  compatibility.

One hundred-fifty-eighth implementation slice (2026-07-06):

- The generated-property model and positive renderer now include
  `READ-ONLY-LEDGER-GROUP-LEAF`, a grouped `LEDGER-STORAGE` contract
  with `ACCOUNT-NONCE` and `ACCOUNT-KEY` leaves under `ACCOUNT-STATE`
  and `GOBACK RETURNING ACCOUNT-NONCE OF ACCOUNT-STATE`.
- The generated positive renderer/parser/lowerer intent guard now
  preserves the qualified return source instead of flattening it to the
  leaf name. The generated replay-schema scenario uses the compact leaf
  replay row `account_nonce`, then asserts that the proof-runner input
  contract records `sourceName: ACCOUNT-NONCE` and
  `groupPath: [ACCOUNT-STATE]`.
- The deterministic generated replay-schema cycle is now forty-four scenarios
  and includes `verified-ledger-group-leaf-success`,
  `verified-byte-identity-success`, `byte-identity-short-input`,
  `verified-uint64-identity-success`, `uint64-identity-negative`, and
  `uint64-identity-overflow`, plus the generated
  `witness-hash-short-return` proof-setup failure and
  `verified-field-constant-success`, alongside the existing
  flat scalar/byte ledger, witness, Field and Boolean identity,
  source-level folded `Uint<64>` constant arithmetic, and bulletin-board
  bundle cases.
- This advances MZK-P/PBT-B/PBT-C/PBT-E/PBT-G generated source and replay
  ownership for an already-promoted MZK-K read-only group-leaf ledger
  path. It does not promote duplicate group leaves, map lookup proof
  semantics, standalone replay, audited public runner/tool contracts, or
  broader ABI-driven generated scenario families.

One hundred-fifty-ninth implementation slice (2026-07-06):

- The generated Midnight proof-runner replay-schema harness now selects
  the parsed program before replay-input writing, lowers it to the
  current `contract.midnight-abi.json`, and emits normal replay input rows
  from the corresponding `inputAdapterContract` entry argument, ledger
  snapshot, and witness callback rows.
- This removes the hand-written normal replay JSON templates for the
  current forty-four-scenario matrix. The intentionally malformed replay
  fixtures (`invalid JSON`, non-object top level, and missing
  `entryArguments`) remain hand-authored because they test top-level
  schema failures rather than ABI row projection.
- Focused replay checks cover the three disclosed entry-argument cases,
  witness-hash disclosure, incomplete bulletin replay, the complete
  bulletin bundle, qualified group-leaf ledger replay, and generated
  exact byte-vector / `Uint<64>` identity replay and their byte-width /
  unsigned-range replay failures, plus generated witness-return
  proof-setup exact-width failure. The full
  `midnight-proof-runner-replay-schema --count 42` cycle also passes with
  ABI-derived replay rows.
- This advances MZK-P/PBT-H row-construction coverage only. It does not
  generate richer scenario values from ABI ranges, expected proof outputs
  from proof contracts, map lookup success scenarios, standalone replay,
  audited public runner/tool contracts, or full PBT-H shrink/replay
  integration.

One hundred-sixtieth implementation slice (2026-07-06):

- The generated Midnight proof-runner replay-schema harness now builds
  normal positive fake proof-runner outputs from the lowered
  `proofPlan.circuits[*].localProofOutputs` contract instead of selecting
  source-name-specific shell fixtures. The proof-plan row supplies the
  required circuit, ledger-write rows, return-value presence, boundary
  kind, Compact type, byte widths, and output counts; deterministic
  model fixtures still supply the scalar/byte/Boolean payload profiles.
- The old positive fake-runner scripts for disclosed writes, witness
  hash disclosure, ledger reads, Field/Boolean identities, constants, and
  bulletin-board post/clear flows were removed. Deliberately malformed
  proof/verifier scripts remain hand-authored because they test output
  schema and verifier failure classification.
- Replay assertions now compare `proofRunnerOutputValidation` against
  `officialDirectProofRunner.proofRunnerOutputContract` for single-circuit
  positive proof runs and for both members of the bulletin-board replay
  bundle. This covers expected return outputs as well as expected
  ledger-write outputs, including redacted semantic digests and scalar
  Field metadata.
- Map proof-output rows fail closed in the generated positive harness and
  remain assigned to MZK-K/MZK-L map semantics work. This advances
  MZK-P/PBT-H expected-output construction for the current positive
  replay matrix only; richer ABI range/value generation, map-output
  generation, standalone replay, shrink integration, audited public
  runner/tool contracts, and full semantic/backend property layers remain
  open.

MZK-P/PBT-H map proof-output ownership note, 2026-07-08:

- The structured assignment/add/subtract `mapLedgerWrites` preflight is
  no longer owned by a local test-harness record. It is represented as
  eight `Generated_model.map_write_proof_output_case` fixtures covering
  the assignment insert, bytes-key `ADD`/`SUBTRACT`, integer-key `ADD`,
  Field-key `SUBTRACT`, integer-key/bytes-value,
  Field-key/integer-value, and bytes-key/Field-value cases.
- The generated skeleton and invariant properties validate the case model
  IDs, `MIDNIGHT-ZKIR-V1` target, `official-direct-zkir` backend,
  `MAP-OF` declaration text, entry/rendering intent, operation/source
  operation, read-modify flag, optional operator, promoted-vs-blocked
  output policy, key/value semantic domains, boundary kinds, payload
  shapes, and redaction requirement before source rendering.
- The replay-schema preflight still uses the real compiler/backend path
  to derive `mapLookupEvidence` and `mapLedgerWrites` rows from
  `proofPlan.localProofInputs` / `proofPlan.localProofOutputs`, validate
  redacted proof-output rows against `proofRunnerOutputContract`, and
  assert the synthesized read-modify lookup-evidence binding fields.
  This does not promote read-modify map output semantics; `ADD` and
  `SUBTRACT` remain blocked until MZK-L/MZK-K pin honest old-value and
  membership proof semantics.

One hundred-sixty-first implementation slice (2026-07-06):

- The generated property model now permits `INTEGER`, bytes,
  byte-vector, Field, and Data map component domains for generated
  Midnight `mapEntries` values, while still rejecting nested maps,
  Booleans, and invalid-profile payloads. Duplicate-key preservation
  remains phase-qualified as `MIDNIGHT-INPUT-004`.
- The generated replay-schema property now runs an ABI-derived map
  boundary replay preflight for four ledger-map lookup fixtures:
  `BYTESTRING -> INTEGER`, `INTEGER -> BYTESTRING`, `DATA -> INTEGER`,
  and `BYTESTRING -> DATA`. Each fixture compiles through the real
  Midnight lowerer, reads `inputAdapterContract.ledgerSnapshots[*].
  mapBoundary`, emits a two-entry `value.mapEntries` payload from that
  boundary, validates it through the generated replay ABI checks, and
  verifies both valid adapter acceptance and duplicate-key rejection.
- The map proof ABI/proof-spoof/fail-closed replay template is now built
  from `inputAdapterContract` rows instead of hard-coded
  `account_key`/`balances` string JSON. The valid map snapshot template
  now contains two entries, and the fail-closed missing-selected-key
  replay omits the selected key while still exercising multi-entry map
  snapshot evidence.
- Replay validation assertions now prove the redacted
  `ledgerSnapshots/<map>` row has `boundaryKind = "map"`,
  `payloadShape = "mapEntries"`, exactly one `mapEntries` payload field,
  a preserved `mapBoundary` key/value contract, and a redacted
  `mapLookupEvidence` row with `mapSnapshotEntryCount = 2` while
  membership proof materialization remains blocked. This is still
  MZK-P/PBT-H replay construction coverage only; it does not promote
  map lookup success, map read-modify/lookup output semantics, standalone replay, or
  shrinker ownership.
- A follow-up generated preflight now mutates those ABI-derived valid
  map entries into wrong-domain, short-byte, and bad-range key/value
  component cases. The same `inputAdapterContract.mapBoundary` row drives
  the expected boundary kind, and the adapter must report
  `MIDNIGHT-INPUT-002`, `MIDNIGHT-SIZE-001`, or `MIDNIGHT-INPUT-003`
  before proof generation.

One hundred-sixty-second implementation slice (2026-07-06):

- The generated-property executable now has a replay-only property,
  `generated-model-invalid-replay-file`, plus `--replay-input PATH`.
  `PATH` may name a single invalid replay JSON file or a directory of
  JSON replay files. The mode loads those artifacts, runs
  `assert_invalid_replay_json` and its parser/lowerer/adapter/
  proof-setup/map/direct-emitter checks, and does not rerun the random
  generator.
- This is the first PBT-J-style replay consumer for generated invalid
  artifacts. It is deliberately narrower than the final standalone
  replay runner: proof-runner replay artifacts, comparison artifacts,
  shrink replay commands, and a user-facing CLI command remain open.

One hundred-sixty-third implementation slice (2026-07-06):

- The generated-property executable now has a proof-runner artifact
  replay-only property, `midnight-proof-runner-replay-file`, plus
  success-side wrapper export from
  `midnight-proof-runner-replay-schema --replay-output DIR`.
  The wrapper records the generated scenario name and embeds
  `contract.midnight-proof-runner-replay.json`,
  `contract.midnight-artifacts.json`, and
  `contract.proof-artifacts.json`, so replay reloads can rerun exact
  scenario, machine-row, manifest, proof-index, and bulletin bundle
  assertions without invoking the generator, compiler, serializer,
  proof tool, or proof runner.
- The same replay-only mode also accepts a raw
  `contract.midnight-proof-runner-replay.json` file. Raw files get
  stable self-consistency checks over format/version, machine status,
  `propertyReplay`, digest binding, command-summary redaction, and
  machine diagnostics. When the raw artifact uniquely identifies a
  generated scenario, the mode also reruns the exact scenario assertion;
  redacted ambiguous artifacts, such as Boolean identity true/false
  success, intentionally remained generic at this slice unless supplied
  through the wrapper. Generated raw proof-runner artifacts now persist
  `propertyReplay.scenario`, so the current replay-file mode can
  disambiguate those duplicate raw shapes without the wrapper.
  Direct-comparison replay files and shrink replay commands remain open
  PBT-J work.

One hundred-sixty-fourth implementation slice (2026-07-06):

- The generated-property executable now has a direct-comparison artifact
  replay-only property, `midnight-direct-comparison-replay-file`, plus
  success-side wrapper export from
  `midnight-direct-comparison-machine-schema --replay-output DIR`.
  The wrapper records the generated comparison scenario name and embeds
  `contract.direct-zkir-comparison.json` plus
  `contract.midnight-artifacts.json`, so replay reloads can rerun exact
  comparison scenario and manifest projection assertions without invoking
  the generator, compiler, or fake Compact toolchain.
- The same replay-only mode accepts a raw
  `contract.direct-zkir-comparison.json` file. Raw files get stable
  self-consistency checks over format/target, circuit count, comparison
  kind, release blockers, summary counts, machine diagnostics, and
  public-artifact redaction status; the current missing-reference,
  byte-mismatch, and byte-match scenarios are unambiguous and rerun exact
  scenario assertions directly from the raw artifact. Shrink replay
  commands and a user-facing replay command remain open PBT-J work.

One hundred-sixty-fifth implementation slice (2026-07-06):

- The public `cabol` executable now has a `replay` subcommand:
  `cabol replay [--replay-input PATH] [--json|--replay-json]`, with
  positional `PATH` also accepted. `PATH` may name one JSON file or a
  directory of top-level JSON files.
- The first production replay module recognizes generated invalid-profile
  replay files, generated proof-runner wrapper files, raw
  `contract.midnight-proof-runner-replay.json` artifacts, generated
  direct-comparison wrapper files, and raw
  `contract.direct-zkir-comparison.json` artifacts. It validates stable
  format/version/target/backend fields, redaction flags, machine-status
  self-consistency, class-specific machine diagnostic counts/row
  skeletons, and embedded raw artifacts for wrapper files, then emits
  either a human summary or a machine-readable
  `cabol-midnight-replay-summary` JSON object.
- This is the first user-facing PBT-J command surface, but it is a
  generic artifact validator. It deliberately does not rerun generated
  source/model/ABI assertions, shrink traces, the compiler, serializer,
  proof tool, proof runner, or Compact fake toolchain; those exact replay
  paths remain in the property harness until the relevant helpers are
  extracted.

One hundred-sixty-sixth implementation slice (2026-07-06):

- `cabol replay` now performs exact replay for generated invalid-profile
  source payloads. For `payloadKind: "source"` files, it parses the
  persisted CABOL source under the persisted generated filename; parser
  failures must reproduce the expected parser diagnostic code, frontend
  validation failures must parse successfully and reproduce the expected
  validator diagnostic code, and lowerer failures must parse
  successfully, lower to Midnight IR, and reproduce every expected
  lowerer diagnostic code.
- The regenerated source machine diagnostics are compared byte-for-byte
  with the persisted `machineDiagnostics` rows. A changed phase, layer,
  code, source span, source construct, or source-construct-presence flag
  makes the replay file invalid and gives `cabol replay` a nonzero exit.
  Successful source replays report `exactReplay: true`; scenario,
  proof-setup, direct-emitter, map-ABI, proof-runner, and direct-comparison
  payloads remain generic unless their exact production replay helpers are
  later extracted.
- This advances PBT-J for parser and Midnight lowerer failure replay
  without invoking the generator, serializer, proof tool, proof runner, or
  Compact fake toolchain. Exact ABI scenario replay, artifact lifecycle
  replay, proof-runner/direct-comparison scenario assertions, and shrink
  replay remain open.

One hundred-sixty-seventh implementation slice (2026-07-06):

- The generated model layer now owns the already-promoted source-level
  constant-only `Uint<64>` arithmetic shape. The new positive model renders
  `PURE-CONSTANT-ARITHMETIC-OFFICIAL` with `RESULT-VALUE PIC 9`,
  handler-free `COMPUTE RESULT-VALUE = 1 + 2`, and
  `GOBACK RETURNING RESULT-VALUE`.
- `generated-model-positive-renderers` now checks the rendered source,
  parser roundtrip, parsed `COMPUTE` shape, no `ON SIZE ERROR` handler,
  no hash/identity intrinsic drift, and Midnight lowering to a
  non-disclosed assignment whose folded compact expression is `3` followed
  by a `Uint<64>` return.
- The deterministic replay-schema cycle is now forty-four scenarios and
  includes `verified-uint64-constant-arithmetic-success`,
  `verified-byte-identity-success`, `byte-identity-short-input`,
  `verified-uint64-identity-success`, `uint64-identity-negative`, and
  `uint64-identity-overflow`, plus `witness-hash-short-return`. The
  arithmetic scenario uses
  ABI-derived empty replay input for `constant_arithmetic`, builds the
  fake proof-runner return from `proofPlan.localProofOutputs`, validates
  the structured integer return proof-output row, and preserves the
  existing fail-closed policy for runtime/nonconstant `Uint<64>`
  arithmetic. The identity scenarios use ABI-derived public-input rows
  and proof-output contract rows for exact `Bytes<32>` and `Uint<64>`
  return values.

One hundred-sixty-eighth implementation slice (2026-07-06):

- The generated-property harness now owns exact byte-vector and
  `Uint<64>` identity replay as first-class generated scenarios:
  `verified-byte-identity-success` renders
  `PURE-IDENTITY-OFFICIAL.run` with `OCTET-VECTOR LENGTH 32`
  public input and local output declarations, and
  `verified-uint64-identity-success` renders
  `PURE-IDENTITY-UINT-OFFICIAL.run` with `PIC 9` public input and local
  output declarations.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` now validate the models, parse the
  rendered source, and assert lowered non-disclosed `FUNCTION IDENTITY`
  assignments followed by typed `GOBACK RETURNING` outputs.
- At this slice the replay-schema cycle reached forty-two scenarios. The two success scenarios
  derive replay input from the lowered ABI, validate redacted
  `entryArguments/source_value` rows for `Bytes<32>` and `Uint<64>`,
  build return proof-output rows from `proofPlan.localProofOutputs`, and
  promote only through the verified fake proof-tool/proof-runner gate. The
  generated byte-short and `Uint<64>` negative/overflow identity scenarios
  reuse the same ABI row construction and fail in the local input adapter.
  The generated witness short-return scenario reuses the ABI-derived
  `witnessReturns/get_local_witness` row and fails in local `proof-setup`.
  Runtime/nonconstant `Uint<64>` arithmetic remains fail-closed under the
  existing range-policy blocker outside the narrow guard-pinned small positive literal-delta add/subtract shapes.

One hundred-sixty-ninth implementation slice (2026-07-06):

- Production `cabol replay` now binds generated invalid-profile replay
  payloads to `artifactDigests.replayPayload`: the validator recomputes
  SHA-256 over the persisted payload JSON and rejects replay files whose
  stored digest no longer matches. The generated invalid replay property
  exercises both the valid directory path and a deliberately tampered
  digest.
- Production `cabol replay` now exact-checks generated proof-runner
  wrapper files. A wrapper reports `exactReplay: true` only when the
  embedded raw `contract.midnight-proof-runner-replay.json` is
  self-consistent and both embedded manifest and proof-index
  `officialDirectProofRunnerMachine` summaries exactly project the raw
  artifact's machine status, phase, code, outcome, diagnostic count, and
  diagnostic rows. A tampered manifest projection is rejected.
- This advances PBT-J/MZK-P production replay without invoking the
  generator, compiler, serializer, proof tool, proof runner, or Compact
  fake toolchain. Exact direct-comparison production replay remained the
  next production replay step, and broader scenario/model/ABI/shrink
  replay remained open.

One hundred-seventieth implementation slice (2026-07-06):

- Production `cabol replay` now exact-checks generated
  direct-comparison wrapper files. A wrapper reports `exactReplay: true`
  only when the wrapper scenario name matches the raw comparison
  artifact's state/result/provenance/count contract, the embedded raw
  `contract.direct-zkir-comparison.json` passes the stable
  self-consistency validator, and
  `manifest.directZkirComparisonStatus` exactly matches the backend
  manifest-summary projection recomputed from that raw comparison
  artifact, including status, raw-ZKIR emission flag, managed-reference
  provenance/trust metadata, eligible/proof circuit lists, comparison
  summary, machine diagnostic rows/counts, official comparison gate, and
  per-circuit projected results. It also exact-checks the top-level
  `manifest.officialDirectComparisonGate` against the recomputed gate
  object.
- The direct-comparison replay-file property now also invokes the
  production replay validator on generated wrapper directories and
  rejects a deliberately tampered
  `manifest.directZkirComparisonStatus.machineDiagnosticCount`, a
  tampered top-level gate status, and a tampered wrapper scenario name.
- This advances PBT-J/MZK-P production replay without invoking the
  generator, compiler, serializer, proof tool, proof runner, Compact, or
  the fake Compact comparison harness. Broader exact
  scenario/model/ABI/artifact replay and shrink replay remain open.

One hundred-seventy-first implementation slice (2026-07-06):

- Production `cabol replay` now also marks raw
  `contract.direct-zkir-comparison.json` artifacts as
  `exactReplay: true` when the raw artifact passes stable
  self-consistency validation and matches exactly one known generated
  direct-comparison scenario contract: missing managed proof reference,
  managed proof byte mismatch, or managed proof byte match. Raw
  comparison artifacts that are valid but ambiguous or outside that
  generated scenario matrix remain generic.
- The direct-comparison schema property now writes the raw comparison
  artifact next to each generated wrapper replay file, and the
  replay-file property asserts production replay exactness for the mixed
  wrapper/raw directory. This keeps raw direct-comparison replay useful
  without invoking the generator, compiler, serializer, proof tool, proof
  runner, Compact, or the fake Compact comparison harness during replay.

One hundred-seventy-second implementation slice (2026-07-06):

- Production `cabol replay` now marks raw
  `contract.midnight-proof-runner-replay.json` artifacts as
  `exactReplay: true` when the raw artifact passes stable
  self-consistency validation and matches exactly one known generated
  proof-runner scenario contract. The self-consistency pass now rejects
  contradictory top-level versus `machineStatus` success, gate, and
  promotion fields and checks `digestBinding.complete` against
  `digestBinding.missingDigestFields`; the replay-file property also
  tampers a raw machine-status flag to guard this path. Duplicate
  generated raw shapes remained valid but generic at this slice: the
  Boolean identity true/false success artifacts and the `Uint<64>`
  negative/overflow range-failure artifacts were intentionally ambiguous
  without a scenario marker. The current generated raw artifacts persist
  `propertyReplay.scenario`, so those duplicate shapes now exact-replay
  without the wrapper, and wrapper/raw scenario-marker tampering is
  rejected by production replay.
- At that slice, the proof-runner replay-schema property wrote the raw
  artifact next to each generated wrapper replay file, and replay-file
  validation reported 88 supported proof-runner files: 44 wrappers, 44 raw
  artifacts, 84 exact replays, and 4 valid generic raw artifacts. The
  active matrix is now 238 supported proof-runner files: 119 wrappers, 119
  raw artifacts, 238 exact replays, and 0 generic raw artifacts.
  Replay still does not invoke the generator, compiler, serializer, proof
  tool, proof runner, or Compact.
- The production replay summary JSON now also exposes additive
  file-count aliases (`supportedFileCount`, `validFileCount`,
  `invalidFileCount`, `skippedFileCount`, `unsupportedFileCount`, and
  `totalFileCount`) plus `exactReplayCount` and `genericReplayCount`.
  Generated invalid replay, proof-runner replay-file, and
  direct-comparison replay-file properties assert those summary fields
  against the same production replay result, so exact/generic coverage
  can be consumed without re-scanning every row in `files`.

One hundred-seventy-third implementation slice (2026-07-06):

- The generated-property harness now owns the zero-input scalar Field
  declaration-initializer constant-return path as a first-class positive
  model and proof-runner replay-schema scenario.
  `generated_model.ml` models
  `PURE-FIELD-CONSTANT-OFFICIAL.run` with
  `01 RESULT-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT VALUE 42.` in
  `WORKING-STORAGE` and `GOBACK RETURNING RESULT-FIELD.` as a
  no-argument return.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the model, render the
  source, parse it through the real parser, and assert the lowered
  Midnight IR preserves `OpInteger 42`, return type `Field`, and the
  `result_field` local-scratch binding rather than treating the case as a
  byte-vector or Boolean constant.
- The deterministic replay-schema cycle is now forty-four scenarios wide
  and includes `verified-field-constant-success`. The ABI-derived replay
  input is empty, the fake proof runner derives a structured scalar Field
  `returnValue` from `proofPlan.localProofOutputs`, artifact assertions
  pin zero replay input rows plus proof-output contract validation, and
  the verified fake proof-tool/proof-runner gate promotes the artifact.
- Production `cabol replay` raw proof-runner exactness now recognizes
  `PURE-FIELD-CONSTANT-OFFICIAL`. The mixed replay directory contains 42
  generated wrappers and 42 raw replay artifacts at this slice; the
  then-current generated replay directory contained 44 wrappers and 44
  raw replay artifacts, and production replay reported 88
  supported/valid files, 84 exact replays, and the same four
  intentional generic duplicate raw shapes.
- This advances MZK-P/PBT-B/C/E/G/J coverage for the already promoted
  MZK-G/H/J source-level native Field constant-wire subset. It does not
  broaden Field mutation, branch-state joins, map/vector Field payloads,
  witness Field semantics, or nonconstant Field arithmetic.

One hundred-seventy-fourth implementation slice (2026-07-06):

- The generated Midnight proof-runner replay-schema preflight now owns
  ABI-derived map-boundary component failures as typed generated
  scenarios instead of direct adapter-only mutations. For the current
  `BYTESTRING`, `INTEGER`, and `DATA` key/value map-boundary families,
  wrong-domain, short-byte, and bad-range key/value mutations carry
  `Expect_failure` rows with `phase = input-adapter`, stable
  `MIDNIGHT-INPUT-002`, `MIDNIGHT-SIZE-001`, or `MIDNIGHT-INPUT-003`
  codes, model IDs, and source-construct descriptions before they are
  converted to replay values.
- Those typed scenarios serialize through the generated
  `scenario_value_replay_json` path as `value.mapEntries`, then feed the
  same ABI adapter validation path used by generated replay tooling. A
  malformed typed scenario now fails model validation before adapter
  execution, while a well-typed negative scenario must reproduce the
  expected input-adapter diagnostic.
- This advances MZK-P/PBT-H map-boundary replay ownership only. It does
  not promote map lookup success, implement map membership proof
  semantics, add standalone scenario replay, or add shrink integration
  for the new map component failure families.

One hundred-seventy-fifth implementation slice (2026-07-06):

- The generated-property harness now owns the source-level fixed-byte
  `STRING ... DELIMITED BY SIZE` concat path as a first-class positive
  model and proof-runner replay-schema scenario.
  `generated_model.ml` models
  `STRING-FIXED-BYTE-CONCAT-OFFICIAL.join_bytes` with public
  `PART-A OCTET-VECTOR LENGTH 2`, public
  `PART-B OCTET-VECTOR LENGTH 3`, local
  `JOINED OCTET-VECTOR LENGTH 5`, `STRING PART-A DELIMITED BY SIZE
  PART-B DELIMITED BY SIZE INTO JOINED`, and `GOBACK RETURNING JOINED`.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the new
  `Stmt_string_delimited_by_size` model node, render the source, parse it
  through the real parser, and assert the lowered Midnight IR preserves
  the two source identifiers, `DELIMITED BY SIZE`, no pointer, an
  official `wire.expr.bytes-concat` candidate, `bytes-concat-output`, and
  a `Bytes<5>` return.
- The deterministic replay-schema cycle is now forty-four scenarios
  wide and includes `verified-string-fixed-byte-concat-success`. The
  ABI-derived replay input contains two redacted entry-argument rows:
  `part_a` as `Bytes<2>` and `part_b` as `Bytes<3>`. The fake proof
  runner derives the `4142434445` return value from
  `proofPlan.localProofOutputs`, and artifact assertions pin the
  ABI/proof-output row contracts under verified proof-tool/proof-runner
  gates.
- The opt-in `midnight-proof-runner-replay-determinism` guard now runs
  the forty-four-scenario matrix twice and compares 88 normalized
  wrapper/raw replay artifacts. This remains a generated replay-intent
  determinism guard; byte-exact path and digest stabilization stays
  separate.
- This advances MZK-P/PBT-B/C/E/G/H/J coverage for an already-promoted
  MZK-G/H/J fixed-byte `bytes-concat` subset. The generated source is
  the public `2 + 3 -> 5` byte-split packed concat case and now keeps
  its ABI/proof-output ownership in the property harness; it does not
  promote private/local/literal packed concat that requires true byte
  packing, runtime delimiter or pointer `STRING`, broader dynamic string
  forms, or standalone scenario/shrink replay.

One hundred-seventy-sixth implementation slice (2026-07-06):

- The generated-property harness now owns source-level fixed-byte
  `LENGTH OF` over exact public byte vectors as a positive model,
  renderer, parser/lowerer intent guard, proof-runner replay-schema
  scenario, and production replay exact row.
  `PURE-OCTET-LENGTH-OFFICIAL.run` takes public
  `SOURCE-VALUE OCTET-VECTOR LENGTH 32`, computes
  `COMPUTE OUT-LENGTH = LENGTH OF SOURCE-VALUE`, and returns local
  `OUT-LENGTH PIC 9`.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the new
  `Expr_length_of` model node, render the source with source-level
  `LENGTH OF` syntax rather than `FUNCTION LENGTH-OF(...)`, parse it
  through the real parser, and assert the lowered Midnight IR preserves
  a `Uint<64>` return, `wire.expr.length-property`,
  `length-property-output`, bytes32 scalarization
  (`fieldByteWidths: [ 1, 31 ]`), and the immediate value
  `0000000000000020`.
- At this slice the deterministic replay-schema cycle was forty-four
  scenarios wide and includes `verified-fixed-byte-length-success`. The
  ABI-derived replay input contains one redacted exact entry-argument row
  `source_value` as `Bytes<32>`. The fake proof runner derives the
  `32` return value from `proofPlan.localProofOutputs`, and artifact
  assertions pin the ABI/proof-output row contracts under verified
  proof-tool/proof-runner gates.
- Production `cabol replay` raw proof-runner exactness at this slice recognizes
  `PURE-OCTET-LENGTH-OFFICIAL`. The generated proof-runner replay
  directory contains 44 wrappers and 44 raw replay artifacts, and
  production replay reports 88 supported/valid files, 84 exact replays,
  and the same four intentional generic duplicate raw shapes. The
  opt-in `midnight-proof-runner-replay-determinism` guard compares 88
  normalized wrapper/raw replay artifacts across two generated runs.
- This advances MZK-P/PBT-B/C/E/G/H/J coverage for an already-promoted
  MZK-G/H/J fixed-byte `length-property` subset. It does not promote
  dynamic string length, vector length beyond existing focused fixtures,
  private/dynamic byte packing, nonconstant arithmetic, or standalone
  scenario/shrink replay.

One hundred-seventy-seventh implementation slice (2026-07-06):

- The generated-property harness now owns source-level fixed-byte
  `SLICE-BYTES` over exact public byte vectors as a positive model,
  renderer, parser/lowerer intent guard, proof-runner replay-schema
  scenario, and production replay exact row. `PURE-SLICE-OFFICIAL.take_tail`
  takes public `SOURCE-VALUE OCTET-VECTOR LENGTH 32`, moves
  `FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE)` into local
  `TAIL-VALUE OCTET-VECTOR LENGTH 31`, and returns the local tail.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the new source model,
  render COBOL-85-style intrinsic syntax, parse it through the real
  parser, and assert the lowered Midnight IR preserves a `Bytes<31>`
  return, `wire.expr.slice`, `slice-output`, `sliceOffset: 1`,
  `sliceWidth: 31`, `fieldByteWidths: [ 31 ]`, and the expected
  `0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f`
  return payload.
- At this slice the deterministic replay-schema cycle was forty-five scenarios wide
  and includes `verified-fixed-byte-slice-success`. The ABI-derived replay
  input contains one redacted exact entry-argument row `source_value` as
  `Bytes<32>`. The fake proof runner derives the `Bytes<31>` return from
  `proofPlan.localProofOutputs`, and artifact assertions pin the
  ABI/proof-output row contracts under verified proof-tool/proof-runner
  gates.
- Production `cabol replay` raw proof-runner exactness at this slice recognizes
  `PURE-SLICE-OFFICIAL`. The generated proof-runner replay directory
  contains 45 wrappers and 45 raw replay artifacts, production replay
  reports 90 supported/valid files, 86 exact replays, and the same four
  intentional generic duplicate raw shapes, and the opt-in
  `midnight-proof-runner-replay-determinism` guard compares 90 normalized
  wrapper/raw replay artifacts across two generated runs.
- This advances MZK-P/PBT-B/C/E/G/H/J coverage for an already-promoted
  MZK-G/H/J field-aligned `slice-output` subset. It does not promote
  dynamic or private packed byte slicing, intra-field byte packing,
  runtime slice indices, private/local/literal packed concat that
  requires true byte packing, or standalone scenario/shrink replay.

One hundred-seventy-eighth implementation slice (2026-07-06):

- The generated-property harness now owns source-level fixed-byte
  indexed reads over public byte vectors as a positive model, renderer,
  parser/lowerer intent guard, proof-runner replay-schema scenario, and
  production replay exact row. `PURE-FIXED-BYTE-INDEX-OFFICIAL.run` takes
  public `SOURCE-BYTES OCTET-VECTOR LENGTH 5` plus `INPUT-IDX PIC 9`,
  moves `SOURCE-BYTES(INPUT-IDX)` into local
  `SELECTED-BYTE OCTET-VECTOR LENGTH 1`, and returns the selected byte.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the new source model,
  render COBOL-index syntax, parse it through the real parser, and assert
  the lowered Midnight IR preserves a `Bytes<1>` return,
  `wire.expr.index-access`, `receiverType: "Bytes<5>"`, one-byte
  public-input splitting, `index-access-output`, `fieldByteWidths: [ 1 ]`,
  and the expected `02` return payload for one-based index `3`.
- At that point the deterministic replay-schema cycle was forty-six
  scenarios wide and included `verified-fixed-byte-index-success`. The ABI-derived
  replay input contains redacted public entry-argument rows `source_bytes`
  as `Bytes<5>` and `input_idx` as `Uint<64>`. The fake proof runner
  derives the `Bytes<1>` return from `proofPlan.localProofOutputs`, and
  artifact assertions pin the ABI/proof-output row contracts under
  verified proof-tool/proof-runner gates.
- Production `cabol replay` raw proof-runner exactness now recognizes
  `PURE-FIXED-BYTE-INDEX-OFFICIAL`. The generated proof-runner replay
  directory contained 46 wrappers and 46 raw replay artifacts, production
  replay reported 92 supported/valid files, 88 exact replays, and the same
  four intentional generic duplicate raw shapes, and the opt-in
  `midnight-proof-runner-replay-determinism` guard compared 92 normalized
  wrapper/raw replay artifacts across two generated runs.
- This advances MZK-P/PBT-B/C/E/G/H/J coverage for an already-promoted
  MZK-G/H/J byte-split `index-access-output` subset. It does not promote
  private packed byte indexing, dynamically sized packed bytes, true byte
  packing, vector indexing beyond the existing focused fixtures, or
  standalone scenario/shrink replay.

One hundred-seventy-ninth/eightieth implementation slices (2026-07-06):

- The generated-property harness now owns source-level fixed-byte
  `INSPECT ... REPLACING ALL/FIRST/LEADING` over public byte vectors as
  positive models, renderers, parser/lowerer intent guards,
  proof-runner replay-schema scenarios, and production replay exact
  rows. `INSPECT-REPLACING-DIRECT-HANDOFF.run`,
  `INSPECT-REPLACING-FIRST-DIRECT-HANDOFF.run`, and
  `INSPECT-REPLACING-LEADING-DIRECT-HANDOFF.run` take public
  `PASSING-TEXT OCTET-VECTOR LENGTH 5`, `SEARCH-BYTE OCTET-VECTOR
  LENGTH 1`, and `REPLACEMENT-BYTE OCTET-VECTOR LENGTH 1`, move the
  text into local `TEXT-DATA`, replace matching bytes by mode, and return
  the updated local byte vector.
- `generated-model-skeleton`, `generated-model-invariants`, and
  `generated-model-positive-renderers` validate the new source models,
  render `MOVE PASSING-TEXT TO TEXT-DATA` plus
  `INSPECT TEXT-DATA REPLACING ALL/FIRST/LEADING SEARCH-BYTE BY
  REPLACEMENT-BYTE`,
  parse it through the real parser, and assert the lowered Midnight IR
  preserves a `Bytes<5>` return, byte-splits the five-byte public input
  into five one-byte proof fields, emits `test_eq`, `cond_select`,
  `copy`, and `output`, and avoids the dynamic
  `INSPECT REPLACING` blocker.
- At that point the deterministic replay-schema cycle was sixty-seven
  scenarios wide and included `verified-inspect-replacing-success`,
  `verified-inspect-replacing-first-success`, and
  `verified-inspect-replacing-leading-success`, plus
  `verified-inspect-tallying-success`. The replacing ABI-derived replay
  input contains redacted public entry-argument rows `passing_text` as
  `Bytes<5>` plus `search_byte` and `replacement_byte` as `Bytes<1>`.
  The tallying replay input contains `passing_text` as `Bytes<5>` plus
  `needle` as `Bytes<1>`. The fake proof runner derives the replacing
  `Bytes<5>` returns `5a425a425a`, `5a41414241`, and `5a5a5a4241` and
  the tallying `Uint<64>` return `3` from `proofPlan.localProofOutputs`,
  and artifact assertions pin the
  ABI/proof-output row contracts under verified proof-tool/proof-runner
  gates. It also includes `verified-unit-exit-success` and
  `verified-unit-goback-success` for `PURE-UNIT-EXIT-OFFICIAL.run` and
  `PURE-UNIT-GOBACK-OFFICIAL.run`, with empty ABI replay inputs,
  `wire.return-unit` IrSource candidates, zero scalarized proof inputs,
  and zero required proof output rows. The newest generated cases are
  `verified-runtime-string-delimiter-success`, with public `delim :
  Bytes<1>` replay input, delimiter assertion, `slice-output`, and
  `Bytes<2>` return, and `verified-runtime-unstring-delimiter-success`,
  with public `source_value : Bytes<5>` plus `delim : Bytes<1>` replay
  inputs, delimiter assertion, `slice-output` / `bytes-concat-output`,
  and `Bytes<4>` return, plus `verified-runtime-string-pointer-success`,
  with public `delim : Bytes<1>` and `input_ptr : Uint<64>` replay
  inputs, conditional/assignment outputs, pointer assertions, and
  `Bytes<5>` return, and `verified-runtime-unstring-pointer-success`,
  with public `input_ptr : Uint<64>` replay input, conditional
  split/reconstruction outputs, pointer range assertions, and `Bytes<3>`
  return. It also includes `verified-uint64-guarded-increment-success`,
  with public `idx : Uint<64>` replay input `2`, the `IDX-RANGE` guard,
  bounded-increment output binding, and `Uint<64>` return `3`, plus
  `verified-uint64-guarded-decrement-success`, with the same public replay
  input and guard, bounded-decrement output binding, and `Uint<64>` return
  `1`, plus `verified-map-insert-success`, with public `account_key :
  Bytes<32>` replay input, one redacted `mapLedgerWrites` proof-output
  row, and `MAP-LEDGER-WRITE` wrapper/raw replay exactness. It now also
  includes `verified-uint64-guarded-add-delta-success`,
  `verified-uint64-guarded-reversed-add-delta-success`, and
  `verified-uint64-guarded-subtract-delta-success`, with public `idx :
  Uint<64>` replay inputs, the widened `IDX-RANGE` guard over `2..4`,
  bounded add/subtract-delta output bindings, and `Uint<64>` returns `6`,
  `6`, and `0`. The broader
  assignment/add/subtract map proof-output preflight is now driven by
  `Generated_model.map_write_proof_output_case`, so the eight current rows
  carry typed model IDs, target/backend mode, operation/read-modify
  metadata, proof-output policy, key/value domains, boundary kinds,
  payload shapes, redaction policy, and synthesized read-modify
  lookup-evidence binding metadata before the harness renders source or
  validates proof output.
- Production `cabol replay` raw proof-runner exactness now recognizes
  `INSPECT-REPLACING-DIRECT-HANDOFF`,
  `INSPECT-REPLACING-FIRST-DIRECT-HANDOFF`, and
  `INSPECT-REPLACING-LEADING-DIRECT-HANDOFF`, plus the follow-up
  unambiguous raw shapes for `INSPECT-TALLYING-DIRECT-HANDOFF`,
  `RUNTIME-STRING-DIRECT-HANDOFF`, `UNSTRING-DIRECT-HANDOFF`,
  `STRING-POINTER-DIRECT-HANDOFF`, and
  `UNSTRING-POINTER-DIRECT-HANDOFF`, plus
  `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`,
  `PURE-GUARDED-UINT-DECREMENT-OFFICIAL`, and
  `PURE-CONSTANT-CONCAT-OFFICIAL`, plus
  `BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`,
  `BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`,
  `BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`, and `MAP-LEDGER-WRITE`.
  The generated proof-runner replay
  directory contained 67 wrappers and 67 raw replay artifacts, production
  replay reported 134 supported/valid files, 134 exact replays, and zero
  generic replay entries because generated raw artifacts persist
  `propertyReplay.scenario`,
  and the opt-in `midnight-proof-runner-replay-determinism` guard
  compares normalized wrapper/raw replay artifacts across two generated
  runs. The runtime delimiter and pointer wrappers now build their public
  delimiter, source, and pointer replay payloads from typed generated
  scenario inputs, with `inputAdapterContract` still selecting compact
  names, sections, types, and boundary kinds.
- This advances MZK-P/PBT-B/C/E/G/H/J coverage for the already-promoted
  MZK-G/H/J fixed-byte `INSPECT ... REPLACING` ALL/FIRST/LEADING subset
  and the follow-up raw replay exactness rows for generated tallying and
  runtime string/unstring artifacts. It does not promote dynamic-loop
  replacement, private byte replacement, general mutable SSA versioning,
  or standalone scenario/shrink replay.

One hundred-eighty-first implementation slice (2026-07-07):

- Production `cabol replay` now exact-checks generated invalid
  `map-abi-contract` and `map-proof-spoof` replay artifacts in addition
  to the shipped `map-lookup-fail-closed` exact replay. The validator
  rebuilds the canonical `LEDGER-MAP-LOOKUP` source, regenerates the
  Midnight ABI and official-direct map-lookup evidence text, reconstructs
  the replay input, reruns `official_replay_input_validation_json`, and
  byte-compares the generated invalid-profile machine diagnostic rows.
- `map-abi-contract` exact replay applies the persisted proof-contract
  mutation to `inputAdapterContract.circuits[].mapLookupEvidence[]`,
  verifies the expected redacted blocked status, checks ABI/evidence and
  valid replay-template digests, and rejects leaked malformed contract
  payloads from the adapter JSON. `map-proof-spoof` exact replay injects
  the persisted forbidden proof-semantic replay section or field and
  requires the adapter to reject supplied proof material while preserving
  redaction and `spoofRejected: true`.
- The generated invalid replay-file property now requires production
  replay exactness for all three map-evidence invalid families. A focused
  production replay over that slice's `--count 56` generated invalid
  corpus reported 107 supported/valid files, 64 exact replays, and 43
  generic replays; every generated map ABI contract, map proof-spoof, and
  map lookup fail-closed file was exact. The later map proof-output replay
  slice raised that `--count 56` invalid corpus to 108 supported/valid
  files, 66 exact replays, and 42 generic replays; the later
  map-proof-output breadth slice raises that count-56 corpus to
  115 supported/valid files, 78 exact replays, and 37 generic replays;
  the selected-value wrong-domain map fail-closed slice raises the
  current corpus to 116 supported/valid files, 79 exact replays, and 37
  generic replays; the selected-entry material mismatch fail-closed
  slice raises it to 117 supported/valid files, 80 exact replays, and 37
  generic replays; the missing-map-value plus malformed
  membership-proof-contract slice raises it to 119 supported/valid
  files, 82 exact replays, and 37 generic replays.
- This advances MZK-P/PBT-J replay hardening only. It does not promote
  map lookup to official ZKIR, implement in-circuit membership or
  non-membership proofs, or close the broader PBT-H ABI-driven scenario
  generator/shrinker work.

One hundred-eighty-second implementation slice (2026-07-07):

- The generated-property harness now makes source-level fixed-byte
  public-entry replay payloads model-owned for the already-promoted
  official-direct fixtures. `verified-string-fixed-byte-concat-success`
  carries `part_a=4142` and `part_b=434445`,
  `verified-fixed-byte-length-success` and
  `verified-fixed-byte-slice-success` carry the exact `Bytes<32>`
  `source_value`, `verified-fixed-byte-index-success` carries
  `source_bytes=0001020304` and `input_idx=3`, the
  `INSPECT ... REPLACING` ALL/FIRST/LEADING scenarios carry
  `passing_text`, `search_byte=41`, and `replacement_byte=5a`, and
  `verified-inspect-tallying-success` carries `passing_text` plus
  `needle=41`.
- Replay JSON generation for those scenarios now routes through
  `Generated_model.scenario.inputs`; the lowered
  `inputAdapterContract` remains authoritative for compact names,
  sections, boundary kinds, compact types, and payload shapes. The old
  scenario-name replay payload branches are fail-fast guards, so future
  drift must update the typed model first.
- The skeleton, invariant, renderer, replay-schema, replay-file, and
  replay-determinism properties assert this ownership. At that slice, the
  focused replay-schema cycle was sixty-seven scenarios wide and the replay
  directory reported 67 wrappers, 67 raw artifacts, 134 supported
  replay entries, 134 exact entries, and zero generic entries, with
  `BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL`,
  `BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL`,
  `BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`, and
  `MAP-LEDGER-WRITE` included in raw exact
  recognition and duplicate proof-runner shapes disambiguated by
  `propertyReplay.scenario`.
- This advances MZK-P/PBT-H replay ownership only. It does not broaden
  fixed-byte ZKIR semantics, promote private/local byte packing, add
  dynamic slice/index/replacement shapes, or implement standalone
  scenario shrink/replay.

One hundred-eighty-third implementation slice (2026-07-07):

- The generated-property harness now makes the pure-hash public-entry
  replay payloads model-owned. `successful-replay` and
  `verified-success` carry the exact 32-byte `passing_secret`; the
  `overwide-public-input` scenario carries the one-byte-long variant and
  preserves the local `input-adapter` / `MIDNIGHT-SIZE-001` expectation.
- Replay JSON generation for those semantic payloads now routes through
  `Generated_model.scenario.inputs`; the lowered `inputAdapterContract`
  remains authoritative for compact names, sections, boundary kinds,
  compact types, and payload shapes.
- Malformed proof-output, verifier-output, verifier-reject, and
  contract-reject runner mutation scenarios reuse the generated
  pure-hash `verified-success` payload. Their mutated proof/verifier/
  contract behavior remains harness-owned, which keeps payload ownership
  separate from runner fault injection.
- At this slice boundary, the still-hand-authored positive replay
  payload classes were zero-input constant/unit payloads plus the
  bulletin bundle row helpers; the next slice promotes the zero-input
  cases. Malformed top-level replay files remain hand-authored shape
  fixtures.
- This advances MZK-P/PBT-H replay ownership only. It does not broaden
  pure ZKIR semantics, add new pure operations, or implement standalone
  scenario shrink/replay.

One hundred-eighty-fourth implementation slice (2026-07-07):

- The generated-property harness now makes the zero-input constant/unit
  replay scenarios model-owned. `verified-byte-constant-success`,
  `verified-boolean-value-constant-success`,
  `verified-field-constant-success`,
  `verified-uint64-constant-arithmetic-success`,
  `verified-unit-exit-success`, and `verified-unit-goback-success` each
  carry an explicit typed `Generated_model.scenario` with
  `inputs = []`.
- Replay JSON generation for those scenarios now routes through the
  model replay adapter instead of the scenario-name `empty` fallback. The
  compiled ABI and proof plan still own contract/circuit metadata,
  no-input validation shape, and return/unit proof-output rows.
- The fallback branches for those scenarios are now fail-fast guards, and
  replay artifact assertions verify that the empty replay row list is
  paired with a model-owned zero-input entry-argument scenario.
- This advances MZK-P/PBT-H replay ownership only. It does not add new
  zero-input ZKIR semantics or implement standalone scenario
  shrink/replay. This left the bulletin bundle row helpers as the next
  positive replay payload ownership slice; malformed top-level replay
  files remained hand-authored shape fixtures.

One hundred-eighty-fifth implementation slice (2026-07-07):

- The generated-property harness now makes the privacy bulletin-board
  incomplete replay and complete bundle replay row payloads model-owned.
  The `PRIVACY-BULLETIN-BOARD` model carries section-level replay
  scenarios for `post_message` entry arguments, `post_message` ledger
  snapshots, `post_message` witness returns, `clear_message` zero entry
  arguments, `clear_message` ledger snapshots, and `clear_message`
  witness returns.
- Replay JSON generation for `verified-incomplete-replay-coverage` and
  `verified-bulletin-bundle-success` now assembles those section-level
  scenarios through the ABI/model row adapter. The lowered
  `inputAdapterContract` remains authoritative for row names, sections,
  compact types, boundary kinds, and witness callback compact names.
- Model skeleton assertions now pin every bulletin replay section by
  name and check exact payload value, privacy role, semantic domain, and
  redaction flag. The bundle wrapper, coverage status assertions, and
  malformed replay shape fixtures remain harness-owned.
- This advances MZK-P/PBT-H replay ownership only. It does not add new
  bulletin-board ZKIR semantics, audited Compact/direct comparison, or
  standalone scenario shrink/replay. The remaining harness-owned replay
  payloads are malformed top-level/section replay files.

One hundred-eighty-sixth implementation slice (2026-07-07):

- The generated invalid replay suite now persists the ABI-derived
  map-boundary component failures as standalone replay files instead of
  only exercising them as in-memory preflights. For the current
  `BYTESTRING`, `INTEGER`, and `DATA` key/value map-boundary families,
  wrong-domain key/value rows, short fixed-byte key/value rows, bad
  integer/Field range rows, and duplicate-key rows are serialized as
  typed `value.mapEntries` ledger snapshots.
- The invalid replay serializer now preserves the intentionally invalid
  component shape: wrong-domain bytes are not coerced to Field, short
  exact bytes are not widened, and empty Field byte payloads are not
  repaired. The malformed-map shrink invariant now distinguishes
  duplicate-key cases from component-shape failures while preserving the
  original phase/code/source-construct contract.
- `generated-model-invalid-replays --count 56` writes 122 invalid replay
  files; `generated-model-invalid-replay-file` exact-checks those files,
  including the 20 map-boundary component failures, the fourteen canonical
  map lookup fail-closed fixture classes, and the eight generated
  map-proof-output schema/event/key/value artifacts; and
  `generated-model-invalid-replay-determinism --count 56` confirms the
  replay directory is byte-stable under the existing normalization.
- This advances MZK-P/PBT-H/PBT-J replay hardening only. It does not
  promote map lookup success, implement map membership/non-membership
  proof semantics, or promote broader map output semantics beyond the assignment insert.

One hundred-eighty-sixth implementation slice follow-up (2026-07-08):

- Production `cabol replay` now has an exact `payloadKind: "scenario"`
  branch for the generated map-boundary replay fixtures
  `generated-map-boundary-replay:*`. It reconstructs the four generated
  lookup ABIs from their model-owned `MAP-OF` source declarations, parses
  persisted replay `value.mapEntries` payloads back into
  `Input_adapter.boundary_value`, reruns
  `validate_ledger_snapshots_from_abi_with_phase`, and byte-compares the
  regenerated ABI-boundary machine diagnostic with the persisted replay
  row.
- The generated invalid replay-file property now requires those generated
  map-boundary scenario files to report `exactReplay: true`. A retained
  144-file invalid replay corpus reports 144 supported/valid files, 124
  exact replays, and 20 generic replays; the remaining generic entries are
  non-generated scenario payloads that still wait for broader standalone
  scenario replay.
- This advances MZK-P/PBT-J replay hardening only. It does not promote map
  lookup success, implement map membership/non-membership proof semantics,
  or close generic privacy-bulletin/base-scenario exact replay.

One hundred-eighty-sixth implementation slice second follow-up (2026-07-08):

- Production `cabol replay` now exact-reruns the remaining current
  generated invalid scenario payloads as well. The production replay
  fixture registry includes `privacy-bulletin-board` and
  `ledger-map-lookup` ABIs in addition to
  `generated-map-boundary-replay:*`, and the scenario branch dispatches
  to entry-argument, ledger-snapshot, or witness-return adapter
  validation from the persisted replay values.
- Redacted witness-return replay remains privacy-preserving: when a
  private `bytesHex` is absent, replay synthesizes zero bytes from the
  persisted byte length, preserving the width failure without recovering
  or logging the original private payload.
- The retained 144-file invalid replay corpus now reports 144
  supported/valid files, 144 exact replays, and zero generic replays.
  This closes production exact replay for the current invalid scenario
  corpus; broader future scenario fixture families still need ABI fixture
  registration before they can be exact-replayed.
- This advances MZK-P/PBT-J replay hardening only. It does not promote map
  lookup success or implement map membership/non-membership proof
  semantics.

One hundred-eighty-seventh implementation slice (2026-07-07):

- The generated direct-comparison property now runs the existing three
  comparison outcomes over all three promoted disclosed-write fixture
  families: scalar `set_value/current_value`, exact `Bytes<32>`
  `set_key/ledger_key`, and scalar Field `set_field/current_field`.
  The scalar scenario names remain backward-compatible, while byte and
  Field wrappers use fixture-prefixed scenario names.
- The fake Compact-managed comparison script, machine-schema assertions,
  wrapped replay assertions, and raw replay matching now derive the
  expected circuit compact name and ledger target from the fixture. Raw
  `contract.direct-zkir-comparison.json` exact replay is disambiguated by
  circuit compact name, so scalar, exact byte, and Field artifacts do not
  alias each other.
- Production `cabol replay` recognizes the same nine generated
  direct-comparison contracts. A generated run with `--count 9` writes
  nine wrappers and nine raw comparison artifacts, and the
  direct-comparison replay-file property reports 18 supported files, all
  exact and none generic.
- Focused Midnight coverage now also checks a scalar Field
  `MOVE ... WITH DISCLOSURE` fixture through the Compact-managed
  byte-reference comparison path.
- This advances MZK-L/MZK-P/PBT-G/PBT-J comparison coverage for already
  promoted disclosed-write shapes only. It remains fake
  Compact-managed comparison-plumbing evidence and does not close the
  audited real-Compact semantic comparison gate.

One hundred-eighty-eighth implementation slice (2026-07-07):

- The four ABI-derived map-boundary replay preflight cases now live in
  `Generated_model` as first-class `map_boundary_replay_case` data
  instead of as local harness fixtures. The model layer owns each case's
  source `MAP-OF` declaration, linkage declaration, entry point, lookup
  expression, source/compact map names, expected key/value boundary
  kinds, and canonical two-entry public map snapshot.
- `Generated_model.map_boundary_replay_input`,
  `map_boundary_replay_scenario`, and
  `validate_map_boundary_replay_case` construct and validate the
  corresponding public ledger-snapshot scenario. The
  `generated-model-skeleton` and `generated-model-invariants` properties
  assert the four-case family, model IDs, `Domain_map` declaration,
  `Public_ledger_snapshot` role, expected boundary-kind metadata, and
  two-entry `value.mapEntries` shape.
- The property harness now aliases that model-owned case matrix and keeps
  only ABI-derived runtime checks local: generating the temporary CABOL
  lookup source, reading `inputAdapterContract.mapBoundary`, verifying
  key/value boundary kinds, running adapter validation, and deriving the
  existing wrong-domain, short-byte, bad-range, and duplicate-key failure
  scenarios.
- This advances MZK-P/PBT-C/PBT-D/PBT-H ownership for map-boundary
  replay data only. It does not promote map lookup success, map
  membership/non-membership proof semantics, selected-value proof
  semantics, broader map output semantics beyond the promoted assignment insert, or standalone map scenario shrinking.

One hundred-eighty-ninth implementation slice (2026-07-07):

- The direct-plan expression classifier no longer emits the legacy
  `compact-expression-fallback` unsupported reason for opaque expression
  rows. When an expression is not recognized as a reference, literal,
  known function-call shape, map lookup, data-constr helper, byte
  operation, vector operation, conditional, or binary/unary operator, it
  now fails closed as `unsupported-compact-expression-shape` with stable
  diagnostic code
  `MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE`.
- `Generated_model` now has a focused unsupported compact-expression
  fixture for `source_value::opaque`. The generated invalid-renderer
  property checks the direct plan and encoder-input projection for the
  `compact-expression` kind, the new blocker, the stable diagnostic,
  `emitter-unsupported`, `rawZkirEmitted: false`, and absence of the old
  fallback marker. The existing unsupported function-call fixture keeps
  proving future raw-emitter candidates such as
  `poseidon_hash(source_value)` stay structured as `function-call` rows
  instead of collapsing into the opaque expression-shape blocker.
- This advances MZK-O/MZK-N/PBT-F for blocker vocabulary and diagnostic
  stability only. It does not add official lowering for opaque Compact
  expressions, arbitrary helper calls, crypto helpers, map lookups, Data
  unpacking, or any new expression semantics.
- Remaining adjacent classifier work should preserve more structure
  before it reaches the opaque compact-expression blocker: malformed or
  dynamic `slice<N>(source, offset)` arguments should stay slice shaped,
  wire-program validation should distinguish unsupported draft opcodes
  from unresolved wire references, and path-sensitive ledger write
  blockers should gain stable diagnostic codes alongside their current
  status strings.

One hundred-ninetieth implementation slice (2026-07-07):

- `parse_bytes_concat` now recognizes the `Bytes[...]` envelope even
  when one or more component items omit the required `...` spread
  marker. The parse result carries the component list plus a
  `bytes_concat_component_shapes_supported` flag, so downstream type
  inference, child-expression collection, and node rendering keep the
  row structured as `bytes-concat`.
- The direct-plan classifier now emits
  `unsupported-bytes-concat-component-shape` for non-spread component
  items before the existing `unsupported-bytes-concat-component-type`
  check. The diagnostic normalizer exposes the stable machine code
  `MIDNIGHT-DIRECT-UNSUPPORTED-BYTES-CONCAT-COMPONENT-SHAPE`.
- The malformed direct-plan bytes-concat fixture now covers both
  supported spread syntax with a bad component type and invalid
  component shape with otherwise fixed-byte components. It asserts the
  direct-plan and encoder-input projections keep `kind:
  "bytes-concat"`, record the new blocker/diagnostic, and do not fall
  into `unsupported-compact-expression-shape` or the legacy
  `compact-expression-fallback` marker.
- This advances MZK-O/MZK-N direct-emitter failure vocabulary only. It
  does not make non-spread `Bytes[...]` syntax direct-ready or change
  the official fixed-byte concat subset.
- Remaining adjacent classifier work should preserve more structure
  before it reaches the opaque compact-expression blocker: wire-program
  validation should distinguish unsupported draft opcodes from unresolved
  wire references, and path-sensitive ledger write blockers should gain
  stable diagnostic codes alongside their current status strings.

One hundred-ninety-first implementation slice (2026-07-07):

- `parse_slice` now recognizes `slice<...>(...)`-looking expressions as
  structured slice rows even when the width, call shape, or offset is not
  directly lowerable. The parse record keeps optional literal width and
  offset values, optional `widthText` / `offsetText`, optional source
  expression text, and a call-shape flag.
- The direct-plan classifier now emits named slice blockers before the
  opaque compact-expression fallback: `unsupported-slice-call-shape`,
  `unsupported-slice-width-shape`,
  `unsupported-slice-dynamic-offset`, and
  `unsupported-slice-offset-shape`, while preserving the existing
  semantic blockers for negative width/offset, non-byte sources, and
  bounds. The existing diagnostic normalizer maps those reasons to stable
  `MIDNIGHT-DIRECT-*` codes.
- Malformed slice test coverage now includes dynamic offset
  `slice<2>(source_value, count)` and non-literal width
  `slice<count>(source_value, 0)`. The focused test asserts direct-plan
  and encoder-input projections keep `kind: "slice"`, preserve the
  compact text and source/type context, record the named blockers and
  diagnostics, and do not fall into `unsupported-compact-expression-shape`
  or `compact-expression-fallback`.
- This advances MZK-O/MZK-N direct-emitter failure vocabulary only. It
  does not make dynamic slice offsets or non-literal slice widths
  direct-ready, and it does not expand the official fixed-byte slice
  lowering subset.

One hundred-ninety-second implementation slice (2026-07-07):

- Wire-program top-level validation now aggregates per-circuit
  `unsupportedWireOpcodes` and `unknownWireReferences` rows into stable
  status buckets. Unsupported draft opcodes report
  `blocked-by-wire-unsupported-opcodes`, unresolved wire references
  report `blocked-by-wire-unresolved-references`, and mixed failures
  report
  `blocked-by-wire-unsupported-opcodes-and-unresolved-references`.
  `blocked-by-wire-validation` remains only the fallback for an
  unclassified blocked validation state.
- The same `wireValidation` object now carries
  `validationFailureCodes`,
  `unsupportedWireOpcodeCount`, and `unknownWireReferenceCount`.
  Failure-code classes are intentionally singular:
  `direct-wire-unsupported-draft-opcode` and
  `direct-wire-unresolved-reference`.
- A focused Midnight backend regression test constructs synthetic
  validation rows for unsupported opcode only, unresolved reference only,
  mixed, and ready cases. It asserts the validation status, failure
  codes, aggregate counts, and the exact top-level status selected by
  `wire_program_status`.
- This advances MZK-N/MZK-O failure vocabulary only. It does not add new
  wire opcodes or make unresolved wire references encoder-ready.

One hundred-ninety-third implementation slice (2026-07-07):

- The direct-boundary ledger-write event stream now classifies
  path-sensitive writes before proof-output validation. Events selected
  by the existing exhaustive same-target-set `IF` policy are marked
  `ledgerWritePathClassification: "selected"` and carry no
  direct-boundary failure code.
- Selectable path events that cannot promote, such as different-target,
  missing-target, repeated-target, or extra-arm-statement branches, are
  classified as `ambiguous` with
  `ledgerWritePathDiagnosticStatus: "ambiguous-ledger-write-path"` and
  `MIDNIGHT-DIRECT-AMBIGUOUS-LEDGER-WRITE-PATH`. Non-selectable path
  events, such as `Field` targets, map/group/unknown targets,
  non-disclosed writes, or malformed/nested path shapes, are classified
  as `unsupported` with
  `ledgerWritePathDiagnosticStatus: "unsupported-ledger-write-path"` and
  `MIDNIGHT-DIRECT-UNSUPPORTED-LEDGER-WRITE-PATH`.
- Circuit boundary rows now summarize
  `ledgerWritePathBoundaryStatus`,
  `pathSensitiveLedgerWriteEventCount`,
  `selectedBranchLedgerWrite*`, `ambiguousLedgerWritePath*`, and
  `unsupportedLedgerWritePath*` target/event counts plus the aggregate
  direct-boundary diagnostic-code list. The proof-output contract still
  owns the downstream
  `official-proof-runner-output-path-sensitive-expected-ledger-write`
  code, so direct-boundary diagnostics do not overload proof-runner
  namespaces.
- Focused regression coverage asserts straight-line writes have no path
  diagnostics, selected branch writes have no ambiguous/unsupported
  direct-boundary codes, different-target and extra-arm-statement
  branches are ambiguous, and same-target `Field` branches are
  unsupported.
- This advances MZK-N failure vocabulary and MZK-L boundary metadata
  only. It does not promote new branch/path write semantics beyond the
  existing selected same-target-set policy.

One hundred-ninety-fourth implementation slice (2026-07-07):

- The official IrSource lowerer now promotes the narrow branch-local
  working assignment-select shape. For an exhaustive `IF` whose then and
  else arms contain only non-disclosed assignments to the same non-empty
  `WORKING-STORAGE` target set, and whose assignment sources either
  avoid that target set or read only their own target's pre-branch value,
  the branch emits field-wise `cond_select` rows and binds each merged
  target as
  `branch-selected-working-assignment-output`.
- The recognizer accepts both `working` wires and initialized
  working-storage wires serialized as `constant`, while still excluding
  ledger, public-input/linkage, witness, and disclosed assignments. This
  matches the current direct-plan role model for `WORKING-STORAGE VALUE`
  declarations without widening public or proof-output boundaries.
- The source-shape blocker keeps broader mutable joins fail-closed.
  Cross-target branch assignment dataflow still reports
  `official-irsource-source-mutable-branch-state-merge-not-lowered`.
- Focused coverage asserts the positive branch-working assignment merge
  reaches `officialIrSourceJsonCandidateReady: true`, emits
  `cond_select`, and returns the selected working value, while
  cross-target working assignment merges remain blocked. Existing
  branch-return/reject and selected-ledger-write path regressions remain
  green.
- Verified official-direct lifecycle replay now covers the same parsed
  source shape end-to-end. The replay validates three public
  `entryArguments`, observes one structured return output, records
  `officialZkir: true` / `rawZkirEmitted: true`, emits generated
  `.bzkir` / prover / verifier / proof / verification artifacts, and
  keeps the mutable-branch source blocker absent from the promoted
  official text.
- This advances MZK-O lowerer gap closure plus MZK-G/H/I/J promotion
  evidence for one narrow mutable-local selection shape. It is not a
  general SSA conversion, does not promote `EVALUATE MATCHING` mutable
  joins or cross-target working-assignment dataflow, and does not change
  branch/path ledger-write policy.

2026-07-08 follow-up:

- The simple branch-local working assignment-select lowerer now permits
  local-only `DISPLAY` statements in otherwise promotable arms. It pairs
  the same-target non-disclosed assignments, emits the existing
  field-wise `cond_select` / `branch-selected-working-assignment-output`
  binding, marks `Wire_display` rows skipped, and leaves the later
  return/output path unchanged.
- Focused coverage asserts a parsed CABOL branch with `DISPLAY` plus one
  same-target working assignment per arm reaches
  `officialIrSourceJsonCandidateReady: true`, emits no proof
  `"op": "display"`, and avoids both the mutable-branch and branch-arm
  shape blockers. Cross-target working joins and real extra branch
  effects remain blocked by the existing source-shape policy.
- The recursive working-branch selection lowerer now also promotes
  ordinary public `EVALUATE` branch trees whose arms only select
  compatible non-disclosed working assignments. This removes the old
  SEARCH-index gate from the recursive branch evaluator while splitting
  the emitter state so only actual SEARCH-index selections can discharge
  `official-irsource-source-search-unrolled-control-not-lowered`.
  Ordinary EVALUATE joins can discharge
  `official-irsource-source-mutable-branch-state-merge-not-lowered` only
  when no other mutable working branch selection was declined in the same
  circuit.
- Focused coverage now proves an ordinary `EVALUATE MODE-IN` with
  literal, range, comparison, and `WHEN OTHER` arms reaches
  `officialIrSourceJsonCandidateReady: true`, emits `wire.branch` /
  `cond_select`, binds
  `branch-selected-working-assignment-output`, and returns the selected
  working value. A non-exhaustive EVALUATE fixture proves missing arms
  preserve the target's pre-branch value. Verified official-direct replay
  covers the same contract with `MODE-IN = 3` and a fake runner return of
  `20`, promoting `officialZkir: true` after replay and proof-output
  validation.
- Mixed regressions keep the boundary honest: a promoted EVALUATE cannot
  hide a separate unsupported cross-target working merge, and it cannot
  hide unrelated dynamic SEARCH materialization blockers. Cross-target
  working-assignment dataflow, `EVALUATE MATCHING` mutable joins, dynamic
  SEARCH table materialization, and path-sensitive ledger writes remain
  outside the promoted subset.

One hundred-ninety-fifth implementation slice (2026-07-07):

- The generated invalid model now includes a `map-proof-output` family
  for duplicate normalized `mapLedgerWrites` keys in proof-runner output.
  The fixture owns the canonical `LEDGER-MAP-PROOF-OUTPUT` source, the
  `SET-BALANCE` circuit, the `BALANCES` map name, the proof-output
  failure phase, and the stable
  `official-proof-runner-output-duplicate-map-key` code.
- The property harness renders an invalid replay wrapper with redacted
  duplicate-key metadata, artifact digests for the regenerated Midnight
  ABI, proof-runner output contract, and proof-output JSON, and stable
  machine diagnostics for the `proof-output` layer. The replay assertion
  reruns `proof_output_validation_json`, checks the duplicate map count
  and policy fields, and proves the raw lower-case and upper-case key
  encodings are not leaked.
- Production `cabol replay` exact-checks the same wrapper by rebuilding
  the source, ABI, output contract, proof-output artifact, persisted
  digests, and machine diagnostic row before validating the regenerated
  duplicate-key proof-output JSON.
- Focused coverage passes for
  `generated-model-invalid-families --count 12`,
  `generated-model-invalid-shrinkers --count 12`,
  `generated-model-invalid-renderers`,
  `generated-model-invalid-replays --count 56`,
  `generated-model-invalid-replay-file`, production `cabol replay`, and
  `generated-model-invalid-replay-determinism --count 56`. The current
  `--count 56` invalid replay corpus had 108 supported/valid files, 71
  exact replays, and 37 generic replays after the direct-emitter exact
  replay slice; the map-proof-output breadth follow-up raised that
  corpus to 115 supported/valid files, 78 exact replays, and 37 generic
  replays; the selected-value wrong-domain map fail-closed slice raises
  the current corpus to 116 supported/valid files, 79 exact replays, and
  37 generic replays; the selected-entry material mismatch fail-closed
  slice raises it to 117 supported/valid files, 80 exact replays, and 37
  generic replays; the missing-map-value plus malformed
  membership-proof-contract slice raises it to 119 supported/valid
  files, 82 exact replays, and 37 generic replays.
- This advances MZK-L/MZK-P/PBT-F/PBT-J proof-output replay hardening
  only. It does not promote map lookup success, in-circuit map
  membership/non-membership proofs, honest map read-modify/lookup output semantics, or
  standalone map scenario shrinking.

One hundred-ninety-sixth implementation slice (2026-07-07):

- The generated invalid `map-proof-output` family now covers eight
  canonical proof-output failures for the
  `LEDGER-MAP-PROOF-OUTPUT.set_balance` output contract:
  missing `mapLedgerWrites`, missing map write row, missing
  `writeEventId`, duplicate `writeEventId`, missing key, missing value,
  numeric value payload, and duplicate normalized key.
- The property harness regenerates each case-specific proof-output JSON,
  redacts both duplicated and distinct raw keys from replay wrappers and
  validation output, preserves stable proof-output machine diagnostics,
  and asserts the case-specific observed row count and duplicate-key map
  count.
- Production `cabol replay` exact-checks all eight generated wrappers by
  rebuilding the canonical source, ABI, output contract, proof-output
  artifact, persisted artifact digests, and machine diagnostic row before
  rerunning `proof_output_validation_json`.
- Focused coverage passes for
  `generated-model-invalid-renderers`,
  `generated-model-invalid-families --count 26`,
  `generated-model-invalid-shrinkers --count 26`,
  `generated-model-invalid-replays --count 56`,
  `generated-model-invalid-replay-file`, production `cabol replay`, and
  `generated-model-invalid-replay-determinism --count 56`. The current
  count-56 invalid replay corpus has 122 supported/valid files, 86 exact
  replays, and 36 generic replays.
- This advances MZK-L/MZK-P/PBT-F/PBT-J replay hardening only. It does
  not promote map lookup success, in-circuit map membership or
  non-membership proofs, honest map read-modify/lookup output semantics, or standalone map
  scenario shrinking.

One hundred-ninety-seventh implementation slice (2026-07-07):

- Map lookup replay now materializes the staged `membershipProof`
  contract as a redacted adapter-derived `derivedProofInputs` row with
  derivation kind `map-lookup-membership-proof`, proof-witness
  visibility, binding kind `map-lookup-membership-proof`, root binding
  kind `map-lookup-snapshot-commitment-proof-input`, and selected-entry
  binding kind `map-lookup-selected-entry-commitment-proof-input`.
  The row is emitted only when replay validation has both a valid
  snapshot-root commitment and selected-entry commitment material.
- The official IrSource candidate now allocates the membership proof as
  a private constrained proof input (`Bytes<32>` split as `[1, 31]`),
  reports `membershipProofInputBound: true`,
  `membershipProofWitnessInputMaterialized: true`,
  `membershipProofBound: false`,
  `membershipProofStatus:
  adapter-membership-proof-witness-input-materialized`, and removes
  `official-irsource-map-lookup-membership-proof-missing` from
  well-typed map lookup candidate blockers. The honest semantic blocker
  is now
  `official-irsource-map-lookup-membership-proof-constraints-not-lowered`.
- Replay validation remains fail-closed and redacted for malformed or
  missing proof-contract metadata, missing selected keys, missing map
  snapshots, duplicate normalized keys, and replay-supplied
  proof-semantic spoofing fields. Production `cabol replay` exact checks
  now expect precise fail-closed membership states:
  root-unavailable for missing map roots/snapshots and
  selected-entry-unavailable when the selected entry cannot be
  materialized.
- This still does not promote map lookup. The membership proof witness is
  input materialization only; at that point official membership proof
  constraints and selected-value membership binding remained unlowered and
  kept
  `official-irsource-map-lookup-membership-proof-constraints-not-lowered`
  plus
  `official-irsource-map-lookup-selected-value-membership-binding-missing`
  as the remaining well-typed map lookup proof-semantic blockers. The
  next slice below materializes the selected-value membership binding
  boundary and replaces the latter with a constraints-not-lowered blocker.

One hundred-ninety-eighth implementation slice (2026-07-07):

- Map lookup replay now materializes the staged
  `selectedValueMembershipBinding` contract as a fifth redacted
  adapter-derived `derivedProofInputs` row with derivation kind
  `map-lookup-selected-value-membership-binding`, proof-witness
  visibility, binding kind
  `map-lookup-selected-value-membership-binding`, selected-value binding
  kind `map-lookup-selected-value-proof-input`, selected-entry binding
  kind `map-lookup-selected-entry-commitment-proof-input`, and
  membership-proof binding kind `map-lookup-membership-proof`.
- The row is emitted only after the replay adapter has already
  materialized the selected-value proof input, selected-entry commitment,
  and membership-proof witness rows. Replay-supplied
  `selectedValueMembershipBinding` payloads remain rejected as
  proof-semantic spoofing.
- The official IrSource candidate now allocates the selected-value
  membership binding as a private constrained proof input (`Bytes<32>`
  split as `[1, 31]`), reports
  `selectedValueMembershipBindingInputBound: true`,
  `selectedValueMembershipBindingWitnessInputMaterialized: true`, and
  `selectedValueMembershipBindingBound: false`, and removes
  `official-irsource-map-lookup-selected-value-membership-binding-missing`
  from well-typed map lookup candidate blockers. The honest semantic
  blocker is now
  `official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered`.
- This still does not promote map lookup. The selected-value membership
  binding witness is boundary materialization only; official membership
  proof constraints and selected-value membership binding constraints
  remain unlowered.

One hundred-ninety-ninth implementation slice (2026-07-07):

- The selected external contract decision now carries structured
  `selectedContractEvidence` rows instead of relying only on top-level
  scalar fields and prose `publicEvidence`. The rows cover the selected
  stable ledger package, ZKIR IrSource serializer, proof-artifact
  compiler, and proof-runner replay contract.
- Each selected row repeats the stable authority, channel, ledger,
  source repository, source URI, repository ref, and content digest, and
  adds the row-specific contract name/version, binary/tool surface,
  required subcommand, accepted input suffixes, generated output
  suffixes, and command template where applicable. The decision also
  records `selectedContractEvidenceStatus:
  selected-public-contracts-structured-audited-execution-pending`.
- The ledger package, serializer, and proof-tool rows are marked
  `public-source-backed`. The proof-runner row is intentionally marked
  `public-runner-contract-evidence-unavailable`, with
  `releaseEligibility:
  not-release-eligible-without-audited-runner-evidence` and
  `currentHarnessStatus: test-harness-only`, so a verified test pin
  cannot be mistaken for public runner compatibility evidence.
- Pre-release evidence is now separated into
  `observedNotSelectedEvidence`, preserving the ledger-v9 / ZKIR 2.2.0
  line as observed but not selected under the explicit retarget policy.
- This is MZK-F/I/J evidence-shape hardening only. It deliberately does
  not claim real official tool or runner execution compatibility:
  selected evidence rows still carry
  `publicExecutionEvidenceStatus:
  pending-audited-real-tool-contract`, and official success still
  requires the existing validated text, binary/key, replay, verifier,
  and verified-runner gates.

Two hundredth implementation slice (2026-07-07):

- The proof-runner replay artifact's generated `propertyReplay` schema
  now lists the structured selected external-contract evidence fields as
  stable replay fields: evidence status, row kind, evidence source
  status, contract identity, binary tool, and observed-not-selected
  pre-release selection status.
- The generated replay-property helper now asserts the
  `selectedContractEvidence` array for every generated replay artifact,
  including the selected ledger package, serializer, proof-tool, and
  proof-runner rows. The proof-runner row must remain
  `public-runner-contract-evidence-unavailable`,
  `not-release-eligible-without-audited-runner-evidence`, and
  `test-harness-only`.
- This is MZK-J/MZK-P replay-schema hardening for the MZK-F/I/J
  evidence shape. It does not broaden official support or make
  unavailable public runner evidence pass.

2026-07-08 follow-up:

- The proof-runner replay artifact now treats the complete selected
  evidence row contract as stable generated-property surface. In
  addition to evidence status, row kind, evidence source status, contract
  identity, binary tool, and observed-not-selected pre-release selection
  status, `propertyReplay.stableFields` now names the shared
  selection/channel/ledger/authority/source URI/ref/digest fields,
  `publicExecutionEvidenceStatus`, row `trustBoundary`,
  `releaseEligibility`, and `currentHarnessStatus`.
- The generated replay-property assertions now pin those stable-field
  declarations. This keeps release-critical proof-runner facts visible to
  replay-property tooling: the proof-runner row must remain
  `public-runner-contract-evidence-unavailable`,
  `not-release-eligible-without-audited-runner-evidence`, and
  `test-harness-only` until audited public runner/tool evidence replaces
  the current harness.
- This is still MZK-F/I/J evidence-shape hardening only. It does not
  lower new IrSource, run new official tools, or turn verified test
  runner success into release-grade public runner evidence.

Two hundred-first implementation slice (2026-07-07):

- The shared CLI/LSP `artifactNavigation` object now names the selected
  external-contract evidence locations:
  `officialDirectBackendReadiness.externalContractDecision`,
  `officialDirectBackendReadiness.externalContractDecision.selectedContractEvidence`,
  and the proof-runner evidence row selector
  `selectedContractEvidence[contractKind=proof-runner-replay]`.
- The CLI summary and LSP preview tests assert both the new navigation
  paths and the structured selected-evidence status in backend
  readiness. This advances MZK-Q only: it helps tools locate the
  selected evidence rows, but does not run official tooling or claim
  audited runner evidence.

Two hundred-second implementation slice (2026-07-07):

- The selected same-target branch ledger-write policy now includes
  native scalar Field targets. The direct-boundary and proof-output
  contract classifiers accept `boundaryKind: "field"` only when the
  boundary is the native scalar Field ABI (`compactType` = `"Field"`,
  `fieldPayloadKind` = `"scalar-field"`, and `fieldRangePolicy` =
  `"compact-v1-scalar-field"`) under the existing
  `select-exhaustive-same-target-set-if-else-ledger-write-v1` rule.
  Raw `USAGE DATA` Field-shaped boundaries and the existing
  missing/repeated/extra-statement cases remain fail-closed as
  non-selected path-sensitive writes.
- The promoted parsed CABOL lifecycle fixture
  `BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL` discloses either
  `THEN-FIELD` or `ELSE-FIELD` into `CURRENT-FIELD` under an exhaustive
  public `IF`, emits a Field `cond_select`, records
  `branch-selected-ledger-write-output`, validates one structured
  scalar Field `ledgerWrites/current_field` proof-output row, and
  promotes both selected arms through verified official-direct replay.
- The IrSource lowerer now treats the selected native Field branch-arm
  values as native 32-byte public proof inputs only inside that selected
  branch ledger-write shape, so the external serializer/proof-tool
  lifecycle can emit current binary/key artifacts before runner replay.
- This reuses the already-pinned native one-slot Field ABI from
  straight-line Field ledger writes: one 32-byte scalar Field proof
  input per arm value and one 32-byte ledger-write output. It does not
  broaden map writes, non-exhaustive branches, branch bodies with extra
  non-ledger statements, or general branch/path write semantics.

2026-07-08 follow-up:

- The selected same-target branch ledger-write policy now permits
  local-only `DISPLAY` statements in otherwise promotable branch arms.
  Direct-boundary path metadata records the proof-relevant branch
  statement count, excluding `DISPLAY`; the direct IrSource emitter pairs
  the disclosed ledger assignments, lowers them with `cond_select`, emits
  the structured `ledger-write` output, and marks the corresponding
  `Wire_display` rows as skipped local diagnostics rather than proof
  operations.
- The positive fixture asserts `DISPLAY` plus one disclosed same-target
  ledger write per arm is selected, has no path-sensitive proof-output
  target, emits no `"op": "display"` in IrSource, and still preserves the
  display diagnostic sidecar. A separate working-storage assignment
  fixture keeps real extra branch statements ambiguous and fail-closed.
- This is a narrow MZK-L.2 branch/path promotion refinement. It does not
  permit arbitrary extra statements, nested branch effects, map writes,
  group outputs beyond already-expanded leaf writes, or unresolved
  read-modify/map-output semantics.

2026-07-08 property follow-up:

- `BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL` is now owned by the typed
  generated-property model. `Generated_model` carries `Stmt_if` with a
  `SELECTOR EQUAL 1` Boolean condition, disclosed `THEN-FIELD` and
  `ELSE-FIELD` arms targeting `CURRENT-FIELD`, and typed replay inputs
  `selector=1`, `then_field=42`, and `else_field=77`.
- The positive renderer emits the selected `IF ... ELSE ... END-IF`
  source, parser/lowerer intent checks assert the same-target disclosed
  branch shape, and replay JSON is emitted through the ABI/model row
  adapter instead of the former hand-authored branch replay payload.
- The generated ownership path now also covers
  `BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL` and
  `BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL`: both reuse the same
  `Stmt_if` / ABI/model row adapter path, preserve typed Boolean or exact
  `Bytes<32>` selector/then/else replay values, and validate structured
  `ledgerWrites` proof-output rows.
- This advances MZK-P/PBT-B/C/E/G/H ownership for the already-promoted
  selected Field, Boolean, and exact `Bytes<32>` branch fixtures. It does not broaden branch promotion
  semantics, broader map output semantics beyond the promoted assignment insert, or generated shrink replay.

2026-07-08 property follow-up:

- The promoted `MAP-LEDGER-WRITE` assignment insert replay now owns its
  entry-argument payload in `Generated_model`. The
  `generated_map_insert_replay_scenario` row records the `ACCOUNT-KEY`
  declaration, exact 32-byte `account_key` value, entry boundary, ABI
  fixture `generated-map-write-proof-output:assign`, expected ledger
  write, and stable model IDs.
- The proof-runner replay writer now derives `verified-map-insert-success`
  through the shared ABI/model row adapter instead of the former
  map-insert-specific harness builder. The lowered ABI remains
  authoritative for row names and boundary contracts; the typed model now
  owns the scenario value.
- This advances MZK-P/PBT-H replay ownership only. It does not promote
  map lookup, read-modify `ADD`/`SUBTRACT` map writes, or broader map
  output semantics.

2026-07-08 property follow-up:

- `PURE-BOOLEAN-BINARY-OFFICIAL.choose_logic` is now owned by the typed
  generated-property model as an official-direct replay scenario for the
  already-lowered Boolean-binary branch-return source shape. The model
  carries six public `PIC 9` inputs, the nested `AND` / `OR` comparison
  condition, concrete scenario values `7, 7, 1, 4, 9, 9`, and an
  expected `Uint<64>` return value of `7`.
- The positive renderer emits the full CABOL source with required
  `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.`, parser/lowerer intent checks
  assert the branch `GOBACK RETURNING` arms and Boolean condition, replay
  JSON derives all six redacted public entry-argument rows from the
  lowered ABI/model adapter, and proof-output JSON derives the return row
  from `proofPlan.localProofOutputs`.
- This advances MZK-P/PBT-G/H/J replay ownership only. It does not
  introduce generic Boolean expression generation, broader branch
  generation, or new backend lowering semantics.

Two hundred-third implementation slice (2026-07-08):

- Valid read-only map lookup replay now exposes an adapter-complete
  status only for clean matched evidence. The redacted
  `mapLookupEvidence` row reports
  `readOnlyLookupEvidenceComplete: true`,
  `readOnlyLookupEvidenceStatus:
  adapter-read-only-map-lookup-evidence-complete`, and
  `readOnlyLookupEvidencePromotionStatus:
  blocked-official-map-membership-proof-not-lowered` when the snapshot
  commitment contract, selected-entry commitment contract, membership
  proof witness, selected-value proof input, and selected-value
  membership binding witness all materialize. Missing ABI proof
  contracts, missing or mismatched selected-value boundaries, missing
  selected keys, malformed map evidence, and replay-supplied
  proof-semantic spoof fields keep the row incomplete and redacted.
- The official IrSource map lookup candidate now stores the allocated
  membership-proof and selected-value membership binding witness indices
  and emits a lowerer-side assertion binding the selected-value
  membership witness to `persistent_hash(selected value,
  selected-entry commitment, membership proof)`. The evidence row records
  `selectedValueMembershipBindingHashAssertionBound: true`,
  `selectedValueMembershipBindingHashAssertionOpcode: "assert"`,
  algorithm
  `persistent-hash-selected-value-entry-membership-v1`, and failure code
  `official-irsource-map-lookup-selected-value-membership-binding-assertion-failed`.
- This is still not official map lookup promotion. The assertion ties
  the staged witness to the adapter material already available to the
  lowerer, but it is not the official map root/path membership proof.
  `membershipProofBound` and `selectedValueMembershipBindingBound`
  remain false, and the candidate continues to carry the official
  membership and selected-value membership semantic blockers.
- Generated-property coverage now pins the same clean blocked contract
  for `LEDGER-MAP-LOOKUP.lookup_balance`: direct plan and encoder rows
  remain structured `wire.expr.map-lookup`, replay evidence is complete
  for the matched read-only case, official IrSource promotion remains
  blocked, `rawZkirEmitted` and `officialZkir` remain false, and no
  promoted/release-ready status is accepted.

Two hundred-fourth implementation slice (2026-07-08):

- CLI summaries and LSP Midnight previews now have focused parity
  coverage for the
  `officialDirectText.mapLookupEvidenceLoweringSummary` row fields added
  by the selected-value membership hash assertion slice. The tests pin
  `selectedValueMembershipBindingHashAssertionBound`,
  `selectedValueMembershipBindingHashAssertionOpcode`,
  `selectedValueMembershipBindingHashAlgorithm`,
  `selectedValueMembershipBindingHashBindingStatus`,
  `selectedValueMembershipBindingHashAlignmentStatus`,
  `selectedValueMembershipBindingHashDependsOn`, and
  `selectedValueMembershipBindingAssertionFailureCode` through
  `midnightPreviewSummary`, matching the CLI/manifest projection while
  keeping selected map data and witness values redacted.
- This is MZK-Q workflow hardening only. It does not add official map
  membership semantics or alter the fail-closed promotion status.

2026-07-08 follow-up:

- The map lookup fail-closed matrix now includes
  `selected-entry-material-mismatch`, `selected-key-unfingerprintable`,
  `missing-map-value`, `malformed-membership-proof-contract`, and
  `malformed-selected-value-membership-binding-contract` as
  canonical pre-membership cases. The selected-entry mismatch replay
  keeps the selected public key, ledger snapshot, membership match, and
  selected-value boundary valid, but supplies a top-level
  `derivedProofInputs` selected-entry material digest that disagrees with
  the adapter-derived selected-entry material. The
  selected-key-unfingerprintable replay mutates
  `mapLookupEvidence.selectedKey.boundaryKind` while keeping the selected
  key row present; the missing-value replay omits the first selected map
  entry value from `value.mapEntries`; the malformed membership-proof
  replay mutates `mapLookupEvidence.membershipProof.bindingKind`; the
  malformed selected-value-membership replay mutates
  `mapLookupEvidence.selectedValueMembershipBinding.status`.
- Backend replay validation now compares replay-supplied selected-entry
  material digests against the adapter-derived material and emits
  `official-proof-runner-replay-map-lookup-selected-entry-material-mismatch`
  at `input-adapter:derivedProofInputs:balances.selectedEntryCommitment`
  while preserving the generic proof-semantic spoof rejection for
  top-level `derivedProofInputs`. The validation row remains redacted:
  it records `proofSemanticSpoofed: true`,
  `readOnlyLookupEvidenceComplete: false`, and does not echo the
  mismatched digest or raw selected key/value payloads.
  Membership proof witness materialization now also requires the
  selected-entry commitment proof-input contract to be valid, so malformed
  selected-entry commitment ABI contracts cannot over-report downstream
  membership materialization. Selected keys that cannot be fingerprinted,
  missing selected map values, malformed membership proof contracts, and
  malformed selected-value-membership-binding contracts
  likewise keep
  `readOnlyLookupEvidenceComplete: false` and stop before proof-runner
  submission.
- Focused verification passed for
  `generated-model-invalid-families --count 26`,
  `generated-model-invalid-replays --count 56`,
  `generated-model-invalid-replay-file`, and production
  `cabol replay` over the generated invalid directory, with
  `generated-model-invalid-replay-determinism --count 56` confirming
  stable replay output. The current `--count 56` invalid replay corpus
  has 122 supported/valid files, 86 exact replays, and 36 generic
  replays.
- This is MZK-04/MZK-P replay hardening only. It does not promote map
  lookup, claim official map membership semantics, or accept
  replay-supplied proof semantics.

2026-07-08 property follow-up:

- `Scenario_map_entries` now flows through the shared ABI/model
  replay-row builder instead of only through custom map-boundary helpers.
  `model_replay_input_row_from_abi` serializes generated map snapshots as
  official replay `value.mapEntries` rows after consulting the ABI
  boundary row, so `BYTESTRING`, `INTEGER`, and `DATA` key/value map
  families use the same row-name, section, and boundary metadata as
  scalar generated scenarios.
- The map-boundary preflight now asserts that each of the four canonical
  generated map replay scenarios builds exactly one ABI-derived
  `ledgerSnapshots` row, exposes exactly one `mapEntries` payload field,
  preserves the two generated entries, reconstructs
  `Input_adapter.MapEntries` from the official replay row, and validates
  cleanly against the ABI `mapBoundary`. Valid bytes-backed Field model
  components become official replay `integer` payloads; deliberately
  wrong-domain Field failures preserve their invalid `bytesHex` payload
  so `MIDNIGHT-INPUT-002` still belongs to the input adapter.
- This advances MZK-P/PBT-H replay-row ownership only. It does not
  promote map lookup success, define membership/non-membership proof
  semantics, or change the blocked read-modify map output status.

Required work:

- keep hardening the typed internal direct-emitter AST and v2
  `IrSource` JSON writer separately from JSON handoff rows and
  pretty-printed Compact text;
- broaden existing ready expression rows beyond the current pure hash,
  scalar branch-return, boolean-unary branch-return, unsigned-literal
  branch-return, Boolean-binary branch-return, remaining scalar
  comparison-spelling branch-return, fixed byte equality branch-return,
  field-aligned fixed byte concat return, field-aligned fixed byte slice
  return, packed byte-split fixed byte slice returns for the one-byte and
  first multi-byte fixtures, public byte-split fixed byte concat return,
  fixed-byte constant-only return, constant-folded fixed byte concat
  return, literal-only unsigned arithmetic constant-fold return,
  source-level folded unsigned arithmetic constant-return,
  source-level padded fixed-byte literal return,
  byte-split-preserving fixed-byte copy-chain concat return, unsigned
  constant-only return, Boolean literal constant-only return,
  source-level Boolean declaration-initializer constant-only return,
  Boolean identity checked-copy return, source-level native Field
  direct-return, source-level native Field identity checked-copy return,
  source-level native Field equality/inequality, source-level native
  Field constant-return, source-level Field-targeted decimal literal
  assignment, source-level native Field branch-return, and source-level
  native Field return/reject authorization candidates:
  references, booleans, unsigned integers, fixed bytes,
  broader dynamic/non-public packed byte concat beyond copy chains, broader
  dynamic/private packed/intra-field byte slices and true byte packing,
  unsigned arithmetic with pinned overflow/range semantics,
  `persistentHash`, known crypto helpers, verifier helpers,
  data-constr helper calls, broader fixed-byte indexed-read shapes beyond
  the promoted public one-byte read, broader vector returns/general vector
  scalarization, and map lookup where permitted by phase scope;
- broaden supported operation rows beyond assignment, return, unit
  return, branch-return `cond_select`, and the narrow same-target
  working assignment-select lowering: broader mutable branch assignment
  merge, rejection/assertion, display metadata, host-call metadata where
  still boundary-only, and map insert where permitted by phase scope;
- preserve source instruction IDs, expression IDs, value-flow IDs,
  wire IDs, and source-map spans through the official emitter;
- define exact unsupported reason semantics for every node that cannot
  emit official ZKIR yet;
- make emitter traversal deterministic and independent of hash-table
  iteration order;
- add structural validation after emission:
  all input wires bound, all output wires produced once, no unknown
  values, no private value emitted at a public boundary without
  disclosure, no unsupported opcode in official mode;
- keep the existing experimental artifacts as introspection and
  debugging aids.

Deliverables:

- `src/midnight/direct_zkir_emit*` or equivalent modules for the typed
  official emitter path;
- official emitter validation JSON in the manifest;
- source-map sidecar for official direct `.zkir`;
- tests that intentionally feed blocked plan rows and prove official
  mode refuses to emit instead of producing partial ZKIR.

Exit criteria:

- the official emitter can emit and externally validate a complete ZKIR
  unit for at least one trivial pure circuit without Compact;
- emitted output is deterministic across repeated runs;
- official mode fails closed when any unsupported operation or expression
  remains.

### Phase 4: Pure Public Circuit Milestone

Goal: make the first official direct milestone small, closed, and
checkable.

Step-by-step execution order:

1. Select and freeze the first pure fixture set listed below.
2. Define the normalized comparison contract against Compact-managed
   references: byte-identical where possible, semantic-equivalent where
   official encoding order or metadata differs.
3. Enable official direct `.zkir` text emission for only the pure public
   subset.
4. Keep `.bzkir` and key generation delegated or disabled until phase
   5; manifests must say exactly which proof artifacts are present.
5. Prove all non-pure fixtures still fail before official emission.
6. Record the first successful official-direct manifest shape in
   `STATE.md` and bump ABI/schema versions if any boundary contract
   changed.

Supported scope:

- no ledger storage;
- no witness callbacks;
- no disclosure boundary;
- no map writes;
- no private-tainted control flow;
- public entry arguments only;
- deterministic expressions only;
- public return values;
- rejection/assertion support may be staged after total-return circuits
  if the official ZKIR assertion encoding is not settled.

Required work:

- emit official `.zkir` for pure public input/output circuits;
- cover fixed bytes, integers, booleans, field values, pure hashes,
  known cryptographic functions, byte slicing/concat, remaining vector
  length/indexing/membership, conditionals, and static/bounded loop
  unrolling already represented in the direct plan;
- compare emitted direct artifacts against Compact-managed references
  where semantic comparison is possible;
- decide whether byte-for-byte equality is expected. If not, define a
  semantic comparison contract with normalized operations and public
  I/O behavior;
- keep `.bzkir` and keys Compact-managed or tool-delegated until phase
  5 defines their lifecycle.

Required fixtures:

- pure hash commitment;
- arithmetic return;
- byte concat/slice return (first field-aligned concat fixture, first
  public byte-split packed concat fixture, first field-aligned slice
  candidate, and first public byte-split slice fixture are promoted;
  broader private/dynamic/non-copy packed concat/slice variants still
  need explicit evidence);
- fixed-byte `LENGTH OF` return (first `PIC X(5)` max-width source
  fixture and first exact `OCTET-VECTOR LENGTH 32` source fixture
  promoted; broader fixed-byte shapes still need explicit evidence);
- vector length/includes/index return;
- `EVALUATE` / branch return (first multi-field fixed byte equality
  branch fixture promoted; broader branch/evaluate shapes still need
  explicit evidence);
- data-constr helper extraction with target-typed bytes;
- `identity<T>(x)` no-op return (source spelling
  `FUNCTION IDENTITY(x)`; first `OCTET-VECTOR LENGTH 32`, `Uint<64>`,
  Boolean, and scalar `ZK-FIELD-ELEMENT` fixtures promoted; raw
  `USAGE DATA` and broader private/disclosed identity flows still need
  explicit semantics or evidence).

Exit criteria:

- `officialZkir: true` and `rawZkirEmitted: true` are valid for the pure
  milestone only;
- no ledger/witness/disclosure circuit can enter official direct mode
  by accident;
- pure milestone fixtures compile without Compact when key/binary
  generation is not requested;
- comparison artifacts prove either byte match or documented semantic
  equivalence against Compact references.

### Phase 5: Binary ZKIR and Key Lifecycle

Goal: own or explicitly delegate `.bzkir`, prover-key, and verifier-key
generation with reproducible manifest semantics.

Step-by-step execution order:

1. Use the MZK-D hybrid decision as fixed input: CABOL writes official
   textual `.zkir`; binary `.bzkir`, prover-key, and verifier-key
   generation are delegated to an official Midnight command or compatible
   library binding.
2. Add fake-tool lifecycle tests first, before real invocation:
   version probe success/failure, missing output, empty `.bzkir`, empty
   prover key, empty verifier key, stale output, incompatible version,
   and nonzero exit.
3. Implement version probing and deterministic output checks for the
   delegated path.
4. Add proof artifact index rows for text ZKIR, binary ZKIR, prover key,
   verifier key, source map, digest, size, and generation status.
5. Fail the compile when any required official artifact is missing,
   empty, stale, or produced by an incompatible tool version.
6. Enable real official tool/library integration only after the fake-tool
   lifecycle tests prove fail-closed behavior.

Required work:

- keep CABOL-owned official textual `.zkir` serialization separate from
  delegated `.bzkir` and key generation;
- define and enforce the command or library contract for delegation:
  inputs, outputs, version probes, deterministic behavior expectations,
  error classification, and minimum supported versions;
- define artifact status for official direct mode:
  text ZKIR, binary ZKIR, prover key, verifier key, source map,
  digest algorithm, byte length, non-empty status, and match status where
  references exist;
- ensure empty or missing key files are failures in official proof mode,
  not warnings;
- ensure key generation failures are classified separately from CABOL
  source/lowering failures and Compact-managed failures;
- update the proof artifact index so direct-mode proof artifacts do not
  masquerade as Compact-managed proof artifacts.

Deliverables:

- official direct proof artifact index rows;
- CLI tests with fake direct key tool/library outputs;
- tests for missing `.bzkir`, empty prover key, empty verifier key,
  stale artifact digest, and version-probe failure;
- manifest summary that build systems can consume without opening every
  proof file.

First implementation slice (2026-07-02):

- `contract.midnight-artifacts.json` and `contract.proof-artifacts.json`
  now include `officialDirectProofArtifacts`, a dedicated official-direct
  lifecycle object separate from Compact-managed `proofArtifactStatus`.
- The object reserves the official-direct artifact root
  `direct-zkir/official/` and records per-circuit planned artifact
  statuses for `textZkir`, `binaryZkir`, `proverKey`, `verifierKey`, and
  `sourceMap`. Planned paths use
  `direct-zkir/official/<circuit>.zkir`,
  `direct-zkir/official/<circuit>.bzkir`,
  `direct-zkir/official/<circuit>.prover`,
  `direct-zkir/official/<circuit>.verifier`, and
  `direct-zkir/official/<circuit>.zkir.map.json`.
- Non-official backend modes report `status: "not-requested"`.
  Fail-closed `official-direct-zkir` reports
  `status: "blocked-before-artifact-generation"` and
  `failurePhase: "official-proof-artifact-lifecycle"` because official
  serializer, binary `.bzkir`, and key generation are still not
  implemented.
- This slice prevents future direct-mode proof artifacts from
  masquerading as Compact-managed `zkir/` or `keys/` outputs. It does
  not generate `.zkir`, `.bzkir`, prover keys, or verifier keys yet.

Second implementation slice (2026-07-02):

- The official-direct lifecycle object now detects stale or user-created
  files under the reserved `direct-zkir/official/` root before CABOL has
  a trusted official generation path.
- When such files are present, the lifecycle reports
  `status: "stale-official-artifacts-present"`, lists them in
  `staleArtifacts`, records `staleArtifactCount`, and marks matching
  per-file rows with `trustedForCurrentCompile: false` and
  `stale: true`.
- The stale state is surfaced in both the manifest and proof artifact
  index. A regression fixture pre-creates
  `direct-zkir/official/commit.zkir` before an
  `official-direct-zkir` compile and verifies that the artifact is
  reported as present but untrusted, not as official output.
- This is still a fail-closed lifecycle hardening slice: stale files are
  detected and classified, but CABOL still does not generate or accept
  official `.zkir`, `.bzkir`, prover-key, or verifier-key artifacts.

Third implementation slice (2026-07-02):

- `officialDirectProofArtifacts` now carries an
  `officialProofToolContract` object for the future official proof
  tool/library integration. The contract records the current external
  command configuration surface, discovery status, version-probe policy,
  required inputs, required outputs, artifact suffixes, invocation
  status, and blockers without invoking any external proof tool.
- The default command discovery reads
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL`; the version-probe argument
  defaults to `--version` and can be configured through
  `CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL_VERSION_ARG`. Embedding callers
  can pass an explicit `official_proof_tool_config`, which lets tests
  cover configured and missing tools without mutating process
  environment.
- The top-level lifecycle mirrors the key machine fields:
  `toolDelegationConfigured`, `toolCommand`, `toolAvailable`,
  `toolDiscoveryStatus`, `toolContractStatus`,
  `toolVersionProbeStatus`, and `toolInvocationStatus`. When a usable
  fake command is configured, the lifecycle reports
  `configured-not-invoked-serializer-blocked`; when the configured
  command is missing, it reports `configured-tool-missing`.
- This slice is metadata-only. CABOL still does not run the configured
  tool, does not probe its version, does not write official proof
  outputs, and keeps `officialZkir: false` and `rawZkirEmitted: false`.
  It sets up MZK-D/MZK-E by making the tool contract and fake-tool
  failure states machine-checkable before any real invocation is
  enabled.

Fourth implementation slice (2026-07-02):

- MZK-D now has an explicit decision object:
  `cabol-official-direct-generation-decision`. It is embedded in
  backend mode policy, `officialDirectBackendReadiness`,
  `officialDirectProofArtifacts`, and `officialProofToolContract` so
  build tools and future fake-tool tests can consume the decision
  without opening this design document.
- The selected path is hybrid, not ambiguous:
  `primaryTextZkirPath: "cabol-owned-official-zkir-text-serializer"`
  and
  `primaryBinaryAndKeyPath: "delegated-official-midnight-zkir-tool"`.
  CABOL owns official textual `.zkir` emission only after MZK-F pins the
  official grammar or serializer contract. Binary `.bzkir`, prover-key,
  and verifier-key generation are delegated to an official Midnight tool
  or library implementing the same versioned command contract.
- The fallback policy is
  `compact-managed-zkir-reference-only-no-official-success`. The current
  Compact-managed backend remains the production-like reference and
  comparison path, but it is not allowed to make `official-direct-zkir`
  report success or set `officialZkir: true`.
- Current public Midnight documentation supports this split. The
  official docs for `compact compile` describe generation of `zkir/`,
  `keys/`, `contract/`, and `compiler/` artifacts, and the Compact
  reference says the compiler produces ZKIR circuits and uses a ZKIR
  compiler to produce proving keys. The install docs also treat the
  proof server as the supported local proof-generation service. CABOL
  therefore records Compact/toolchain output as the reference while
  keeping direct official success blocked until the serializer and
  delegated proof artifact lifecycle are actually implemented.
- The decision object records required inputs
  (`official-zkir-text`, `official-zkir-source-map`, `midnight-abi`,
  `proof-plan`), required outputs (`binary-zkir`, `prover-key`,
  `verifier-key`), artifact suffixes, version-probe policy, determinism
  expectations, library-binding policy, and error classification for
  compile, input-adapter, proof-setup, official serializer, tool
  discovery, version probing, artifact lifecycle, proof generation, and
  verifier rejection.
- This closed MZK-D and made MZK-E the next step at that point:
  fake-tool tests must exercise version probe success/failure, missing
  output, empty `.bzkir`, empty prover/verifier keys, stale outputs,
  incompatible version, and nonzero exit before any real invocation path
  is enabled.

Fifth implementation slice (2026-07-02):

- MZK-E is now implemented as a controlled fake lifecycle harness in
  `official_proof_tool_config`. The harness simulates official
  proof-tool version probing, invocation, and delegated artifact
  validation without invoking the configured command and without writing
  `direct-zkir/official/*` files.
- `officialDirectProofArtifacts` now carries
  `fakeProofToolLifecycleConfigured`,
  `fakeProofToolArtifactValidationStatus`, and a nested
  `fakeProofToolLifecycle` report. The report records
  `versionProbeStatus`, `versionProbeExitCode`, `versionProbeOutput`,
  compatible-version prefix checks, `invocationStatus`,
  `invocationExitCode`, delegated artifact checks, and machine-readable
  failures.
- The fake lifecycle validates the delegated output family selected by
  MZK-D: `direct-zkir/official/<circuit>.bzkir`,
  `direct-zkir/official/<circuit>.prover`, and
  `direct-zkir/official/<circuit>.verifier`. Missing outputs, empty
  outputs, stale outputs, incompatible versions, version-probe failures,
  and nonzero invocation exits are all classified under
  `official-proof-artifact-lifecycle`.
- A focused regression matrix covers version probe success, version
  probe nonzero exit, incompatible version, invocation nonzero exit,
  missing `.bzkir`, empty `.bzkir`, empty prover key, empty verifier key,
  stale `.bzkir`, and a complete fake lifecycle that remains untrusted.
  The tests assert `officialZkir: false`, `rawZkirEmitted: false`, and
  no actual official artifact files are written for every fake case.
- This closes MZK-E. MZK-F is now the next open implementation slice:
  pin the actual official textual `.zkir` grammar or official
  tool/library serializer contract before replacing the staging
  candidate renderer.

Exit criteria:

- official direct mode can produce or delegate a complete proof artifact
  family for the pure public milestone;
- every required proof file is present, non-empty, and digest-recorded;
- failure to produce any proof file prevents a success manifest.

### Phase 6: Read-Only Ledger Circuits

Goal: promote ledger reads where ledger state is modeled as explicit
public proof-boundary input.

Step-by-step execution order:

1. Reuse the ABI ledger snapshot rows from phase 1 as the only accepted
   public input contract.
2. Lower every `LEDGER-STORAGE` read in the supported subset to an
   explicit public boundary wire.
3. Validate missing, extra, duplicate, wrong-width, and wrong-domain
   ledger snapshot inputs before procedure execution.
4. Add simple scalar/bytes fixtures first, then map lookup fixtures.
5. Compare direct-mode public behavior against Compact-managed
   references.

Required work:

- finalize ledger snapshot ABI from phase 1;
- map `LEDGER-STORAGE` reads to official direct public input wires;
- validate entry-specific ledger snapshot requirements before proof
  construction;
- support scalar, fixed bytes, field/data, group leaves, and
  conservative `MAP-OF` lookup inputs where the key/value types are
  already specified;
- preserve source spans for ledger snapshot diagnostics;
- keep non-required extra ledger fields as input-adapter errors;
- keep duplicate ledger names and duplicate map keys as
  `MIDNIGHT-INPUT-004` or its direct-mode successor.

Required fixtures:

- read-only scalar ledger return;
- read-only bytes ledger return;
- read-only map lookup return;
- missing required ledger field;
- extra supplied ledger field;
- duplicate normalized ledger field;
- bad map key and bad map value.

Exit criteria:

- direct ZKIR for read-only ledger circuits uses only public boundary
  wires for ledger reads;
- proof setup fails before circuit execution for bad ledger snapshots;
- Compact comparison confirms matching public behavior on equivalent
  fixtures.

### Phase 7: Disclosed Ledger Writes and Map Inserts

Goal: promote explicit public-state outputs.

Step-by-step execution order:

1. Reuse the ABI ledger output rows from phase 1 as the only accepted
   public output contract.
2. Emit disclosed scalar and fixed-byte writes first.
3. Add deterministic expansion for group `MOVE CORRESPONDING ... WITH
   DISCLOSURE`.
4. Extend the promoted map assignment-insert output row contract to
   read-modify update semantics and broader map output domains, with
   explicit key/value domains.
5. Keep repeated scalar same-field writes rejected under
   `reject-repeated-targets-v1`; define and test map-key duplicate
   handling plus branch/path runtime write semantics before enabling
   those shapes.
6. Reject every non-disclosed ledger write and non-ledger disclosure
   target before official emission.

Required work:

- finalize ledger output ABI from phase 1;
- map `MOVE source TO ledger-target WITH DISCLOSURE` and
  `DISCLOSE source TO ledger-target` to official public output wires;
- map `MOVE CORRESPONDING ... WITH DISCLOSURE` to deterministic leaf
  writes;
- keep `MOVE value TO MAP-NAME(KEY) WITH DISCLOSURE` promoted through the
  structured `mapLedgerWrites` event contract with disclosed key and value,
  then extend that contract to broader map output domains;
- map integer map `ADD` / `SUBTRACT ... WITH DISCLOSURE` as a
  read-modify-write output using the public snapshot input plus public
  update output;
- define output ordering when multiple writes target the same field or
  map key;
- reject non-disclosed ledger writes and non-ledger disclosure targets
  before official emission;
- preserve disclosure source spans in source maps and diagnostics.

Required fixtures:

- scalar disclosed write;
- fixed bytes disclosed write;
- group `MOVE CORRESPONDING` disclosed write;
- map insert;
- map integer add/subtract;
- missing disclosure diagnostic;
- duplicate write ordering fixture;
- non-ledger disclosure diagnostic.

Exit criteria:

- official direct circuits produce public output metadata matching the
  manifest proof outputs;
- local proof runners can distinguish returned values from ledger
  writes;
- comparison against Compact-managed references succeeds for simple
  ledger-write fixtures.

### Phase 8: Witness and Private Input Circuits

Goal: promote private witness data without leaking it into public
artifacts or diagnostics.

Step-by-step execution order:

1. Reuse the witness callback ABI rows from phase 1 as the only accepted
   private input contract.
2. Validate witness callback return shape during proof setup, not during
   contract execution.
3. Emit private witness wires for `CALL "GET-LOCAL-WITNESS" RETURNING
   target` and future declared callbacks.
4. Allow witness-derived deterministic computations only where privacy
   analysis proves the flow remains local or is explicitly disclosed.
5. Treat bulletin-board `post_message` and `clear_message` as staged at
   IrSource candidate readiness; add verified official-direct success for
   the whole bulletin board only after replay/proof-runner validation and
   Compact/direct comparison evidence are stable.
6. Audit replay, manifests, source maps, and diagnostics for private
   payload leakage before marking the phase complete.

Shipped foundation:

- witness callback ABI rows for `GET-LOCAL-WITNESS`;
- private proof-input binding for `CALL "GET-LOCAL-WITNESS" RETURNING
  target`;
- witness callback return-shape validation in `proof-setup`;
- preservation of witness callback argument wires and return wires;
- deterministic witness-derived hash computation for the closed
  disclosure fixture:
  `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)`;
- bulletin-board `post_message` IrSource candidate readiness with private
  witness chunks, a guard `assert`, `persistent_hash`, and typed ledger
  outputs for the post transition;
- bulletin-board `clear_message` IrSource candidate readiness with
  private witness chunks, `persistent_hash`, vacancy and author
  authorization guard assertions, and typed ledger reset outputs;
- separate verified bulletin-board replay runs for `post_message` and
  `clear_message` that validate selected-circuit replay input, redacted
  witness returns, proof-output rows, and verifier success while failing
  closed on incomplete two-circuit replay coverage;
- a versioned bulletin-board replay bundle that expands to per-circuit
  v1 replay files, validates both proof-required circuits, records
  complete replay coverage, digest-binds proof/verifier output arrays,
  and promotes under verified serializer/proof-tool/proof-runner pins;
- a manifest-level `officialDirectComparisonGate` plus a
  `managedReferenceRoot` comparison hook, with focused bulletin fixtures
  proving two controlled proof-circuit byte matches and no mismatches;
- stricter official serializer/proof-tool/proof-runner command/library
  pin validation for the declared `mock-compile`, `compile`, and
  `prove-and-verify` command placeholders, supported subcommands,
  trusted input suffixes, and generated output suffixes;
- redacted witness replay artifacts for the shipped fixture;
- explicit blocking for proof-boundary circuits whose witness value does
  not reach a supported ledger-output, return-output, or guard-assertion
  boundary.

Remaining required work:

- finalize future declared witness callback ABI rows beyond
  `GET-LOCAL-WITNESS`;
- allow privacy-validated witness-storage reads as local proof inputs
  only where the privacy analysis proves the flow is either local,
  explicitly disclosed, or an allowed authorization/rejection guard;
- extend witness-derived deterministic computation support beyond the
  shipped persistent-hash disclosure fixture;
- ensure witness-tainted `DISPLAY`, public return, or public control
  flow remains rejected unless the existing privacy rules explicitly
  permit the pattern;
- finish redaction audits for diagnostics and property replay output
  across bulletin-board `post_message` / `clear_message`, then replace
  the controlled comparison-reference fixture with audited real
  Compact/direct comparison evidence, enforce the comparison gate once the
  semantics are stable, and add public runner/tool compatibility for the
  bundled privacy flow.

Required fixtures:

- witness-only private hash commitment disclosed to ledger (shipped for
  the minimal `GET-LOCAL-WITNESS` -> `FUNCTION PERSISTENT-HASH` ->
  disclosed `AUTHOR-PUBLIC-KEY` official-direct fixture);
- bulletin-board `post_message` IrSource candidate-ready fixture
  (shipped; selected-circuit verified replay and bundled full-contract
  verified replay also shipped, with audited Compact/direct comparison
  still open);
- bulletin-board `clear_message` authorization fixture (shipped at
  IrSource candidate readiness; selected-circuit verified replay and the
  bundled full-contract replay gate also shipped);
- bad witness width;
- witness return into `LEDGER-STORAGE` diagnostic;
- witness-tainted display diagnostic;
- witness-tainted public return diagnostic;
- witness-tainted condition guarding public write diagnostic;
- permitted witness-tainted reject/assertion pattern.

Exit criteria:

- official direct mode can build a proof circuit with private inputs;
- witness shape failures are `proof-setup`, not contract rejects;
- no private value appears in public manifest fields, source maps, or
  diagnostics unless intentionally disclosed;
- bulletin-board proof circuits have complete replay coverage and
  direct-mode comparison evidence.

### Phase 9: Rejection, Assertions, and Local Diagnostics

Goal: complete the control-flow and failure semantics in official direct
mode.

Step-by-step execution order:

1. Define the machine classification for each failure surface:
   `input-adapter`, `proof-setup`, `contract-reject`,
   `verifier-reject`, `emitter-unsupported`, and external tool errors.
2. Encode public `REJECT-TRANSACTION` paths as official assertion or
   circuit-failure nodes.
3. Keep `DISPLAY` as local diagnostic metadata only.
4. Preserve rejection codes, `BECAUSE` text, and source spans while
   rejecting private-tainted messages.
5. Add property expectations that distinguish each failure surface
   without string-matching human text.

Required work:

- encode `REJECT-TRANSACTION CODE ...` as the official ZK assertion or
  circuit failure representation;
- preserve stable rejection codes and local `BECAUSE` text without
  leaking private data;
- encode local proof/input failures separately from contract rejection;
- encode `DISPLAY` as local-only diagnostic metadata, not public proof
  transcript data;
- ensure `EXPECT REJECTS`, `EXPECT INPUT-ERROR`, and future verifier
  expectations distinguish `contract-reject`, `input-adapter`,
  `proof-setup`, and `verifier-reject`;
- make source maps point to the rejection/assertion source span.

Required fixtures:

- public condition reject;
- witness authorization reject;
- rejection with private-tainted reason rejected;
- input-adapter size error;
- proof-setup witness width error;
- verifier/reference mismatch fixture where available.

Exit criteria:

- property replay and local proof tooling can classify every failure
  without string matching human messages;
- contract rejection never hides adapter/proof-setup failures;
- adapter/proof-setup failures never produce proof or transaction
  artifacts.

### Phase 10: Finish Remaining Midnight Lowerer Gaps

Goal: make source coverage broad enough that full support is not limited
to toy circuits.

Step-by-step execution order:

1. Classify each remaining lowerer gap as implement-now, explicitly
   reject for v1, or defer behind a named diagnostic.
2. Finish deterministic map materialization decisions before enabling
   map iteration under Midnight.
3. Finish bounded dynamic loop semantics only after active-guard,
   source-span, and direct-emitter state merging are specified.
4. Keep string/table/search dynamic forms disabled until their bounds and
   materialization rules are explicit.
5. Replace generic unsupported messages with stable diagnostic codes
   before official direct mode reaches broad source coverage.

Required work:

- decide and implement or explicitly reject local/default map values for
  `WORKING-STORAGE MAP-OF`;
- decide and implement or explicitly reject private map values for
  `WITNESS-STORAGE MAP-OF`;
- define deterministic bounded map-entry materialization before enabling
  `PERFORM VARYING K, V IN MAP` under Midnight;
- complete or keep precise diagnostics for private/non-integer dynamic
  `PERFORM VARYING FROM` / `BY`;
- complete or keep precise diagnostics for private runtime `UNTIL`;
- expand supported bounded dynamic loop body effects only when they can
  preserve active guards, source spans, and direct-emitter structure;
- finish unknown-width `STRING` delimiter scans only with explicit
  bounded semantics;
- finish unknown-width `UNSTRING` sources/delimiters only with explicit
  bounded semantics;
- finish dynamic table-value array modeling for `SEARCH` and dynamic
  `OCCURS` reads only when materialization is deterministic;
- finish nested `EXIT PERFORM` with private or unsupported runtime exit
  control only when privacy-flow and active-state merging are specified.

Exit criteria:

- every unsupported lowerer case has either implemented semantics and
  tests or a stable diagnostic with a named code;
- there are no generic "unsupported dynamic body" fallbacks for source
  shapes that can be classified more precisely;
- official direct mode refuses unsupported lowerer shapes before
  emission.

### Phase 11: Property-Based Testing Framework

Goal: make the property-test design executable.

Step-by-step execution order:

1. Preserve the current corpus property executable as the always-on
   smoke layer.
2. Implement typed generator models for source, scenarios, ABI
   boundaries, expected outputs, and expected failure phases.
3. Render positive and invalid-profile source from the typed model, then
   immediately parse and compare the AST/lowered intent back to the
   model.
4. Add shrinkers that minimize model nodes while preserving target,
   domain, source spelling class, disclosure direction, and expected
   diagnostic phase.
5. Persist replay files before adding long-running execution or
   toolchain comparisons.
6. Add pure semantic oracles, then Cardano/UPLC execution properties,
   then Midnight privacy/artifact/comparison properties.
7. Wire command surfaces and CI profiles only after replay is stable.

Required work:

- implement a typed generator model rather than raw string generation;
- generate positive `CARDANO-UPLC-V3` and `MIDNIGHT-ZKIR-V1` profiles;
- generate invalid-profile fixtures for old hash `CALL`, reversed
  disclosure, byte/scalar mixed declarations, bad target names,
  overwide inputs, duplicate boundaries, and malformed direct-emitter
  nodes;
- implement shrinkers that preserve source intent:
  `FUNCTION PERSISTENT-HASH(...)` remains a function expression,
  `OCTET-VECTOR` remains byte-domain, `ZK-FIELD-ELEMENT` remains
  scalar-domain, disclosure order is not swapped, and overwide adapter
  inputs remain overwide;
- implement replay files containing source, seed, target, backend mode,
  ABI metadata, normalized PIC/USAGE/domain, failure phase, and artifact
  digests;
- implement semantic oracles for the pure deterministic subset;
- compare Cardano/UPLC with `pluc` where available;
- compare Midnight Compact-managed and official direct artifacts where
  references exist;
- keep the shipped Makefile command surface (`make test-property`,
  `make test-property-pluc`, `make test-property-midnight`, and
  `make test-property-long`) and wire CI-friendly fast/strict/nightly
  profiles as a follow-up.

Required properties:

- compile determinism;
- optimized-compilation determinism and true optimizer fixpoint checks
  only where the tested pipeline actually reoptimizes an already
  optimized term;
- source generator totality;
- direct plan/draft/wire/encoder/raw artifact determinism;
- source-map/source-ref integrity;
- no silent truncation at Midnight boundaries;
- byte/scalar domain preservation;
- disclosure direction preservation;
- local failure phase preservation;
- Compact/direct equivalence for supported Midnight fixtures.

Exit criteria:

- a minimized failing property can be replayed from disk;
- shrinkers do not "fix" invalid-profile cases;
- property failures identify source span, phase, artifact, and seed;
- the property suite is part of the normal verification story for
  full Midnight/ZKIR support.

### Phase 12: CLI, LSP, and Developer Workflow

Goal: make full support usable without hand-inspecting internal JSON.

Current shipped slice:

- `--midnight-backend MODE` is wired through `compile`, `batch`, and
  `watch`.
- LSP Midnight preview exposes `backendMode` and `backendModePolicy`
  while staying preview-only and non-official.
- LSP Midnight preview also exposes `midnightPreviewSummary`, a compact
  editor-facing JSON summary with canonical artifact slots, backend
  readiness, preview sidecar counts, diagnostics and comparison machine
  rows, proof/replay non-run status, and explicit no-filesystem /
  no-official-toolchain semantics.

Step-by-step execution order:

1. Keep target-gating strict: Cardano-only commands must reject
   `MIDNIGHT-ZKIR-V1`, and Midnight multi-artifact output must reject
   `--stdout`.
2. Add user-facing artifact summaries for the current Compact-managed
   and experimental direct handoff paths.
3. Once official text ZKIR exists, extend the summary to name official
   `.zkir`, source map, manifest, and comparison status.
4. Once phase 5 exists, add `.bzkir`, prover-key, and verifier-key
   status, digest, and stale-artifact detection.
5. Keep LSP preview schema stable; add fields rather than changing
   meanings when official direct artifacts become available.
6. Add command-level tests for invalid backend mode names, unavailable
   `official-direct-zkir`, output directory behavior, and target-gated
   command rejection.

Required work:

- keep `official-direct-zkir` fail-closed until phases above allow real
  official direct artifacts;
- keep `cabol.compileToMidnight` preview stable and honest about
  experimental versus official output;
- add diagnostics that point users to `FUNCTION PERSISTENT-HASH`,
  `MOVE ... WITH DISCLOSURE`, exact byte-vector declarations, and
  phase-qualified input/proof failures;
- add artifact summary output that names the generated `.zkir`,
  `.bzkir`, prover key, verifier key, source map, and manifest;
- add stale-artifact detection for official direct outputs;
- document minimum external tool versions if any external Midnight tool
  remains in the official path;
- ensure `--stdout` remains rejected for multi-artifact Midnight output;
- keep `CARDANO-UPLC-V3` commands such as `run`, `blueprint`,
  `cip171`, and `--blaster` target-gated.

Exit criteria:

- a user can compile a supported `MIDNIGHT-ZKIR-V1` contract and locate
  every required proof artifact from the manifest alone;
- LSP clients can preview the same boundary and diagnostic data without
  writing official proof artifacts;
- error messages distinguish source errors, ABI input errors,
  proof-setup errors, emitter unsupported errors, external tool errors,
  and comparison failures.

### Phase 13: Final Acceptance Gate

Goal: define when "full Midnight/ZKIR support" can honestly be called
complete.

The goal is complete only when all of the following are true:

- `MIDNIGHT-ZKIR-V1` source with supported language constructs compiles
  through an official path to `.zkir`, `.bzkir`, prover key, verifier
  key, source map, proof artifact index, and manifest;
- the manifest records `officialZkir: true`, `rawZkirEmitted: true`,
  the backend mode, ABI version, proof surface, artifact digests, and
  comparison status without contradiction;
- local input adapters validate public entry arguments, ledger
  snapshots, public maps, and witness returns against the ABI before
  proof construction;
- unsupported language shapes fail with stable diagnostics before
  official emission;
- private witness values are never leaked through diagnostics,
  manifests, source maps, or property replay;
- Compact-managed references remain available as a comparison oracle
  until the project explicitly retires that requirement;
- pure, read-only ledger, disclosed ledger write, map insert, witness,
  bulletin-board, and negative privacy fixtures all pass;
- property replay covers positive and invalid-profile Midnight cases;
- `dune build @all`, focused Midnight tests, property tests, and
  artifact comparison tests pass in the required environment;
- `STATE.md` records the implemented status and this checklist is either
  fully checked off or replaced by an equally precise release checklist.

Until those gates are met, CABOL has a Compact-managed Midnight backend
plus experimental direct-ZKIR handoff artifacts, not full official
`.cabol -> ZKIR` support.

## Midnight IR

The IR should be CABOL-owned and independent of both parser internals
and Compact syntax.

Required IR concepts:

- contract name and target;
- ledger declarations;
- witness declarations;
- working variables and constants;
- exported circuits;
- public arguments;
- private witness inputs;
- deterministic intrinsics;
- host witness calls;
- assignments;
- local arithmetic assignments;
- `SET` assignments;
- group-path metadata for elementary fields so duplicate leaf names can
  be resolved through qualified operands such as `ALPHA OF WS-DST`;
- `MOVE CORRESPONDING` expansion into ordinary checked assignments for
  matching leaf names, including `WITH DISCLOSURE` expansion into
  disclosed ledger writes when the destination group is
  `LEDGER-STORAGE`;
- `MAP-OF` ledger declarations and read-only linkage entry arguments as
  Compact `Map<K,V>` types for the initial BYTESTRING / INTEGER / DATA
  subset, with BYTESTRING fixed at `Bytes<32>` until CABOL has
  length-parameterized map declarations;
- `MAP-NAME(KEY)` source operands as Compact `map.lookup(key)` operations
  over ledger maps and read-only public linkage maps, with diagnostics
  for key arity/type mismatches and materialized local `OCCURS` key
  operands lowered through guarded finite selection;
- explicit `MOVE source TO MAP-NAME(KEY) WITH DISCLOSURE` map writes as
  Compact `map.insert(disclose(KEY), disclose(source))`, with
  diagnostics for missing disclosure and key/value type mismatches, and
  materialized local `OCCURS` key/value-source operands lowered through
  guarded finite selection;
- `EVALUATE` / `WHEN` value, range, and condition branches;
- simple paragraph `PERFORM` and `PERFORM A THRU B` inlining, with
  missing-target and cycle diagnostics;
- statically bounded integer `PERFORM VARYING` unrolling when `FROM`,
  `BY`, and `UNTIL` are compile-time evaluable from declaration values,
  prior local static integer assignments, or integer condition-name
  predicates whose owning fields have static bindings; loop bodies may
  include valid local `SET condition-name TO TRUE` assignments; in pure
  `GOBACK RETURNING` circuits the unrolled local assignments and integer
  arithmetic are eligible for the experimental direct raw-artifact
  handoff as ordinary `assign`, typed `binary-op`, and `return` rows;
- bounded dynamic integer `PERFORM VARYING` lowering when `FROM`, `BY`,
  or `UNTIL` use public runtime integer data, snapshotting runtime
  `FROM` / `BY` operands before the loop, rejecting runtime `BY = 0`
  locally with `PERFORM-ZERO-STEP`, using active guards for the varying
  field and supported local integer body effects, including valid local
  `SET condition-name TO TRUE` assignments, supporting active-guarded
  ledger `MOVE ... WITH DISCLOSURE` writes, including
  `MAP-OF` entry writes lowered as active-guarded `map.insert(...)`
  statements with active-guarded finite selection for materialized local
  `OCCURS` map keys, expanding `MOVE CORRESPONDING` into active-guarded
  local group leaf assignments or active-guarded disclosed ledger group
  leaf writes, supporting active-guarded disclosed ledger `ADD` /
  `SUBTRACT` updates, including `MAP-OF ... TO INTEGER`
  read-modify-write inserts and materialized local `OCCURS` key/source
  reads, deterministic Data-destructuring
  `CALL "data-constr-*"` assignments with `RETURNING` targets and
  literal field indexes, including materialized local `OCCURS` data
  operands, exact-width `STRING ... DELIMITED BY SIZE`
  local byte assignments with current local fallback values, fixed-byte
  `INSPECT TALLYING` local counter assignments with current local
  fallback values, materialized local `OCCURS` table
  `INSPECT TALLYING` counter assignments with current local fallback
  values, fixed-byte `INSPECT REPLACING` local byte assignments with
  current local fallback values and matching search/replacement widths,
  local `MOVE`, `SET identifier TO value`,
  `ADD`, `SUBTRACT`, and `COMPUTE` reads from materialized local
  `OCCURS` tables through active-guarded finite index selection,
  guarded ledger disclosure key/source reads from materialized local
  `OCCURS` tables, and
  active-guarded `REJECT-TRANSACTION` statements,
  plus active-guarded public `DISPLAY`, including materialized local
  `OCCURS` reads with active-guarded finite index selection, with
  runtime `UNTIL` conditions and final unroll-limit checks also allowed
  to read materialized local `OCCURS` tables through active-aware finite
  selection, and supporting public runtime `IF`, ordinary `EVALUATE`, and
  `EVALUATE MATCHING` branches over those same effects with snapshotted
  branch conditions, where public `IF` and ordinary `EVALUATE`
  conditions may themselves read materialized local `OCCURS` tables
  through active-aware finite selection, plus a final
  `PERFORM-UNROLL-LIMIT` rejection if the configured unroll limit is
  exhausted;
- statically bounded integer `PERFORM UNTIL` unrolling when the
  condition and body have compile-time-simulatable integer state,
  including integer condition-name predicates and valid local
  `SET condition-name TO TRUE` assignments, seeded by declaration values
  or prior local static integer assignments; in pure `GOBACK RETURNING`
  circuits the unrolled local assignments and integer arithmetic are
  eligible for the experimental direct raw-artifact handoff as ordinary
  `assign`, typed `binary-op`, and `return` rows;
- bounded dynamic integer `PERFORM UNTIL` lowering when the condition
  is public runtime data, may read materialized local `OCCURS` tables
  through active-aware finite selection, and the body has local integer
  effects, valid local `SET condition-name TO TRUE` assignments, or
  ledger `MOVE ... WITH DISCLOSURE` writes, including `MAP-OF` entry writes
  lowered as active-guarded `map.insert(...)` statements with
  active-guarded finite selection for materialized local `OCCURS` map
  keys, local or disclosed-ledger `MOVE CORRESPONDING` group leaf expansion,
  disclosed ledger `ADD` / `SUBTRACT` updates, including
  `MAP-OF ... TO INTEGER` read-modify-write inserts and materialized
  local `OCCURS` key/source reads, deterministic
  Data-destructuring `CALL "data-constr-*"` assignments with
  `RETURNING` targets and literal field indexes, including materialized
  local `OCCURS` data operands, exact-width
  `STRING ... DELIMITED BY SIZE` local byte assignments with current
  local fallback values, fixed-byte `INSPECT TALLYING` local counter
  assignments with current local fallback values, fixed-byte
  `INSPECT REPLACING` local byte assignments with current local fallback
  values and matching search/replacement widths,
  local `MOVE`, `SET identifier TO value`, `ADD`, `SUBTRACT`, and
  `COMPUTE` reads from materialized local `OCCURS` tables through
  active-guarded finite index selection, guarded ledger disclosure source
  reads from materialized local `OCCURS` tables, or
  `REJECT-TRANSACTION` statements, plus
  active-guarded public
  `DISPLAY`, including materialized local `OCCURS` reads with
  active-guarded finite index selection, and public runtime `IF`,
  ordinary `EVALUATE`, and `EVALUATE MATCHING` branches over those same
  effects, where public `IF` and ordinary `EVALUATE` conditions may
  themselves read materialized local `OCCURS` tables through
  active-aware finite selection, using active guards plus a final
  `PERFORM-UNTIL-UNROLL-LIMIT` rejection if the configured unroll limit
  is exhausted;
- top-level `EXIT PERFORM` in statically unrolled and bounded dynamic
  loop bodies;
- simple integer `MOVE ... WITH DISCLOSURE` statements in statically
  unrolled loop bodies when the source/target can be simulated by the
  same static assignment rules as ordinary `MOVE`;
- statically decidable `IF` and ordinary `EVALUATE` branches inside
  those loop bodies, including branch-local integer state updates;
- nested `EXIT PERFORM` inside statically selected `IF` or ordinary
  `EVALUATE` branches during static or bounded dynamic loop unrolling;
- nested `EXIT PERFORM` inside public runtime `IF`, ordinary
  `EVALUATE`, or `EVALUATE MATCHING` branches in bounded dynamic loop
  bodies, lowered by snapshotting branch conditions and merging an
  explicit active flag for following statements and later iterations;
- exact-width `STRING ... DELIMITED BY SIZE` byte-vector concatenation
  into local fixed-width byte fields;
- exact-width `STRING` static byte source / static byte delimiter forms
  where the resulting prefix width is known at compile time, with exact
  static results fed back into static byte analysis for later `INSPECT`
  and `UNSTRING` statements;
- exact-width `UNSTRING` static byte source / one static byte delimiter
  forms where all split pieces and target widths are known at compile
  time, with static `UNSTRING POINTER` and `TALLYING` updates when the
  pointer/counter fields are local numeric `WORKING-STORAGE` items and
  pointer values are known from declarations or prior static local
  integer assignments from `MOVE`, `COMPUTE`, `ADD`, or `SUBTRACT`;
- fixed-byte `INSPECT TALLYING` forms where target and needle widths
  are known at compile time, including runtime linkage and ledger byte
  values via bounded `slice<N>(target, index)` checks;
- local `WORKING-STORAGE` `OCCURS` `INSPECT TALLYING` forms where the
  table count is known and every element has a materialized default,
  static, or stable public runtime value, lowering to either a folded
  literal count or a finite Compact conditional count expression;
- fixed-byte `INSPECT REPLACING` forms where target, search, and
  replacement widths are known at compile time and replacement
  preserves width, including runtime linkage and ledger byte values via
  bounded `slice<N>(target, index)` checks and typed `Bytes[...]`
  reconstruction;
- statically counted `SEARCH` / `SEARCH ALL` control-flow unrolling
  for `OCCURS` tables, including repeated static `VALUE` initializers
  referenced as `TABLE(IDX)` in matching branches, scalar defaults for
  no-`VALUE` local `OCCURS` declarations (`0`, empty bytes, or
  `false`), and per-element static values from literal-index `MOVE`,
  `ADD`, and `SUBTRACT` updates, including qualified duplicate table
  names such as `NUMS OF GROUP-A(1)`; literal-index `MOVE` assignments
  from stable public runtime operands such as linkage or ledger fields
  are materialized as per-element expressions for later `SEARCH`
  predicates and reads, may feed another literal-index `OCCURS`
  assignment, and direct `WORKING-STORAGE` local sources are captured as
  synthetic Compact snapshot bindings at the assignment point; those
  materialized values may appear as arguments to deterministic functions
  such as `PERSISTENT-HASH` when every function argument is
  static/default, stable public runtime materializable, or a captured
  local snapshot; witness-tainted values and non-capturable local values
  remain diagnostics; dynamic-index `MOVE` into local `OCCURS` tables
  updates every materialized slot with a finite conditional snapshot
  expression, and dynamic-index integer `ADD` / `SUBTRACT` updates do
  the same with per-slot arithmetic expressions; those materialized
  literal-index values are also available to ordinary `MOVE` sources,
  arithmetic `COMPUTE` expressions, arithmetic source operands, and
  `IF` / `EVALUATE` conditions;
- `EVALUATE MATCHING` constructor-tag dispatch plus arm field binding
  through the `data_constr_*` helper expression family;
- disclosure assignments;
- empty circuit completion from `EXIT-CIRCUIT`, `GOBACK`, or `GO-BACK`;
- typed circuit completion from `GOBACK RETURNING value`, with
  diagnostics for mixed empty/value exits and mismatched value-return
  types;
- assertions and rejection codes;
- source spans for diagnostics.

The IR validation pass must reject:

- ledger write from private-tainted source without disclosure;
- witness callback `RETURNING` directly into `LEDGER-STORAGE`; the
  callback must return into `WITNESS-STORAGE` or `WORKING-STORAGE`, then
  an explicit `MOVE source TO ledger-target WITH DISCLOSURE` performs
  the public write;
- bare `MOVE CORRESPONDING` into `LEDGER-STORAGE`; use
  `MOVE CORRESPONDING source TO ledger-target WITH DISCLOSURE` for
  explicit public ledger writes;
- direct witness-tainted `GOBACK RETURNING` values;
- witness-tainted control flow that guards public ledger writes or
  public circuit returns;
- `DISPLAY` or reject reason built from private-tainted data;
- unbounded loops;
- loop-style `PERFORM` forms outside the supported bounded subsets:
  private or non-integer runtime `PERFORM VARYING FROM` / `BY`, private
  runtime `UNTIL`, unsupported dynamic-loop body effects beyond public
  runtime `IF`, ordinary `EVALUATE`, or `EVALUATE MATCHING` branches
  containing guarded ledger disclosure, disclosed ledger arithmetic
  updates, local integer updates, valid local `SET condition-name TO
  TRUE` assignments, local or disclosed-ledger `MOVE CORRESPONDING`,
  active-guarded public `DISPLAY` including materialized local `OCCURS`
  reads, local `MOVE` / `SET` / `ADD` / `SUBTRACT` / `COMPUTE` reads
  from materialized local `OCCURS` tables, deterministic
  Data-destructuring `CALL "data-constr-*"` assignments with
  `RETURNING` targets and literal field indexes, including materialized
  local `OCCURS` data operands, exact-width
  `STRING ... DELIMITED BY SIZE` local byte assignments with current
  local fallback values, fixed-byte `INSPECT TALLYING` local counter
  assignments with current local fallback values, fixed-byte
  `INSPECT REPLACING` local byte assignments with current local fallback
  values and matching search/replacement widths, active-guarded
  `REJECT-TRANSACTION` or `EXIT PERFORM`,
  private/unsupported runtime-controlled exit branches, and static
  non-termination;
- `MAP-OF` entry iteration (`PERFORM VARYING key, value IN MAP`) with
  `MIDNIGHT-MAP-004` for ledger/linkage maps until CABOL specifies a
  bounded, deterministic map-entry materialization model for Midnight;
- dynamic ledger field selection;
- Cardano-only builtins;
- unknown or untyped cryptographic operations outside the named
  supported intrinsic/function-call set;
- overwide compile-time literals;
- `STRING` forms whose source widths do not add exactly to the target
  width, whose sources are not fixed-width bytes, or whose dynamic
  delimiter / pointer semantics are outside the implemented bounded
  fixed-width subset. Supported cases lower with explicit local
  assertions; unsupported cases remain diagnostics rather than
  truncating, padding, or guessing.
- `COMPUTE`, `ADD`, or `SUBTRACT` `ON SIZE ERROR` /
  `NOT ON SIZE ERROR` handler clauses under `MIDNIGHT-ZKIR-V1`; use
  handler-free arithmetic plus explicit conditions and
  `REJECT-TRANSACTION CODE`. The diagnostic code is
  `MIDNIGHT-ARITH-001`, including when the handler-bearing arithmetic
  appears inside a static or bounded dynamic `PERFORM` loop body.

## Artifacts

`cabol compile` for `MIDNIGHT-ZKIR-V1` should write an output directory:

```text
out/
  contract.midnight-ir.json
  contract.midnight-abi.json
  contract.compact
  contract.direct-zkir-plan.json
  contract.direct-zkir-boundary.json
  contract.direct-zkir-draft.json
  contract.direct-zkir-wire-program.json
  contract.direct-zkir-encoder-input.json
  contract.direct-zkir-official-emitter.json
  contract.direct-zkir-official-emitter.map.json
  contract.direct-zkir-official-text.json
  contract.direct-zkir-raw-preview.json
  contract.direct-zkir-raw-encoder.json
  contract.direct-zkir-raw-text.json
  contract.direct-zkir-comparison.json
  contract.proof-artifacts.json
  diagnostics.json
  contract.midnight-artifacts.json
  compiler/
  contract/
  direct-zkir/
    official-text/
    raw-preview/
      <circuit>.zkir.preview
      <circuit>.zkir.preview.map.json
      <circuit>.zkir.preview.program.json
    raw-encoder/
      <circuit>.zkir.encoder.json
    raw-text/
      <circuit>.zkir.candidate
      <circuit>.zkir.candidate.map.json
  keys/
  zkir/
```

The target does not support `--stdout` or `-o -` for `cabol compile`.
Midnight output is a coordinated artifact set, not a single textual
program. The CLI should fail before lowering with a structured
`MIDNIGHT-OUTPUT-001` diagnostic that tells the user to pass `-o DIR` or
omit the output flag and accept the default `<input>.midnight`
directory.

The `compiler/`, `contract/`, `keys/`, and `zkir/` directories are
created by the Compact toolchain when available. The `direct-zkir/`
directory is CABOL-owned and currently contains experimental raw-preview
text sidecars, JSON line-map sidecars, and structured program sidecars
for encoder-ready direct circuits. If the Compact
toolchain is unavailable, CABOL should still be able to emit the
Midnight IR, generated Compact source, the direct-ZKIR lowering plan,
the direct-ZKIR proof-boundary artifact, the direct-ZKIR draft
instruction artifact, the direct-ZKIR wire-program artifact, the
direct-ZKIR encoder-input handoff, the direct-ZKIR raw-preview artifact,
the direct-ZKIR raw-encoder artifact, the direct-ZKIR raw-text candidate
artifact, the direct-ZKIR comparison index, the proof artifact index,
diagnostics, and artifact manifest, then report that ZKIR/key generation
was skipped.

`contract.midnight-artifacts.json` is the machine-readable handoff for
build systems and property-test runners. It records the target, contract
name, backend generation mode, output directory, fixed artifact
filenames, whether proof artifacts are required, the exact
proof-requiring circuit names, per-circuit proof-plan metadata, ABI
metadata, direct-ZKIR eligibility metadata, expected
Compact-managed `compiler/`, `contract/`, `keys/`, and `zkir/`
directories plus the CABOL-owned `direct-zkir/` directory, generated
artifact file lists, per-proof-circuit artifact status entries,
diagnostic counts, and the Compact toolchain state. The
current backend mode is
`compact-managed-zkir`: CABOL emits Midnight IR and Compact source, and
the Compact toolchain owns `.bzkir` plus key generation for
ledger-touching circuits when invoked.
Future direct raw-ZKIR emission must become a separate manifest mode
rather than silently changing the meaning of the Compact-backed mode.
The manifest and proof artifact index also expose
`officialDirectBackendReadiness`, which reports whether official direct
mode was requested and which validator gate blocks it. In the current
implementation, `official-direct-zkir` is no longer globally
fail-closed: a narrow verified subset can promote only after official
text/source-map validation, delegated `.bzkir` and key artifact
validation, replay input validation, verifier success, and verified
proof-runner contract metadata all succeed. Every other shape remains
fail-closed with a machine-readable readiness reason, including
candidate text that lacks the full artifact/replay gate.
The toolchain state must distinguish
`not-requested`, `skipped-env`, `skipped-ir-errors`, `missing`,
`success`, and `failed` so downstream tools can tell the difference
between a source/lowering problem, an optional-tooling skip, and a real
Compact compiler failure. Before invoking the selected main tool command,
CABOL records best-effort `versionProbes` for the Compact compiler,
language, ledger, and runtime versions. CABOL queries `compact` style
commands with `compact compile --version`,
`compact compile --language-version`, `compact compile --ledger-version`,
and `compact compile --runtime-version`; it queries `compactc` style
commands with `compactc --version`, `compactc --language-version`,
`compactc --ledger-version`, and `compactc --runtime-version`. These
probes are reproducibility metadata for the Compact-managed handoff. A
probe result of `unavailable` does not by itself fail compilation.
However, a successful `languageVersion` probe below CABOL's generated
Compact requirement, currently `pragma language_version >= 0.23`, fails
the managed handoff before `compact compile` or direct `compactc`
invocation. Nonzero main tool invocations still attach the same
best-effort `versionProbes` to the failed toolchain manifest when the
selected tool can answer the probe commands; the main failure status
remains `failed`.
The main artifact manifest and proof artifact index expose the same
contract in a `compactSource` object with the `contract.compact` path,
rendered pragma, source pragma requirement, and normalized
language-version requirement so local proof runners do not need to
scrape Compact source or failure messages.
They also expose the direct proof-boundary projection through
`directZkirBoundaryArtifact: "contract.direct-zkir-boundary.json"` and
`directZkirBoundary`. That embedded boundary carries the same
non-official `cabol-direct-zkir-proof-boundary` JSON shape written as a
side artifact, including public input boundaries, ledger read/write
boundaries, witness callbacks, and return boundary metadata for local
proof runners.
The direct comparison summary and manifest handoff summaries also expose
per-circuit and aggregate counts for raw-artifact public input, ledger
read, ledger write, witness callback, witness callback wire, witness
storage wire, and return-boundary metadata. That gives proof runners a
small index of the boundary footprint without requiring them to traverse
each embedded `directRawArtifact` row first.

`success` is stronger than "the process returned exit code 0". CABOL
must verify that the toolchain produced the managed compiler metadata
file `compiler/contract-info.json` and the managed contract/API files
`contract/index.js`, `contract/index.d.ts`, and
`contract/index.js.map` for every successful Compact-backed compile.
Every required managed file must be non-empty; a zero-byte placeholder
is treated the same as a missing artifact.
CABOL then parses `compiler/contract-info.json` and checks that the
metadata corresponds to the lowered CABOL ABI. The check is deliberately
schema-tolerant: it collects object keys and string values from the JSON
metadata, normalizes identifier spelling, and requires every exported
circuit name, observed witness callback name, and public ledger field
name from the Midnight IR to appear. This prevents a wrapper or stale
build directory from satisfying CABOL with `{}` or metadata for a
different contract while still allowing the official Compact
`contract-info.json` schema to evolve.
CABOL must also decide whether each exported circuit touches public
ledger state. The manifest records those Compact circuit names in
`proofCircuits`. If this list is non-empty,
`proofArtifactsRequired` is `true` and CABOL additionally verifies that
each proof circuit has both generated circuit IR files under `zkir/`
(`<circuit>.zkir` and `<circuit>.bzkir`) and generated prover/verifier
key files under `keys/` (`<circuit>.prover` and
`<circuit>.verifier`). These per-circuit proof artifacts must also be
non-empty. The manifest records the generated paths, for
example `compiler/contract-info.json`, `contract/index.js`,
`contract/index.d.ts`, `contract/index.js.map`,
`zkir/post_message.zkir`, `zkir/post_message.bzkir`,
`keys/post_message.prover`, and `keys/post_message.verifier`, in
`generatedArtifacts`. It also records `proofArtifactStatus` entries for
each proof circuit. Each entry contains the expected text ZKIR, binary
ZKIR, prover-key, and verifier-key paths with `present`, `byteLength`,
`nonEmpty`, `contentDigest`, and `digestAlgorithm` fields, so local
proof runners can distinguish missing artifacts from zero-byte
placeholders and detect stale Compact-managed outputs without
re-scanning the output tree. The current digest algorithm is `md5`
because it uses OCaml's standard `Digest` module; the field is a stable
content fingerprint for reproducibility and comparison handoffs, not a
cryptographic attestation boundary. Missing or non-regular artifacts use
`null` for both digest fields.
If a configured or discovered tool exits 0 but those required outputs
are absent, CABOL reports `MIDNIGHT-TOOLCHAIN-FAILED` and records
toolchain status `failed` with the observed generated file lists. This
prevents downstream proof runners from treating a wrapper-script no-op
as a valid artifact generation step. Exported circuits that do not touch
ledger state set `proofArtifactsRequired` to `false`; they may compile
successfully without `zkir/` or `keys/` outputs, but still require the
managed `compiler/` and `contract/` files above and record
`proofCircuits: []`. The manifest's `proofPlan` classifies these
non-proof rows as either `pure-runtime` or
`impure-witness-runtime`, so tools do not infer proof requirements from
witness callbacks alone.

`contract.proof-artifacts.json` is a smaller proof-runner index derived
from the same data. It repeats the target, contract name,
Compact-managed backend mode, `proofCircuits`, CABOL-owned `proofPlan`,
`directZkirBoundaryArtifact`, embedded `directZkirBoundary`,
`proofArtifactStatus`, generated artifact lists, and toolchain status
without the full ABI and direct-ZKIR analysis. Tools that only need to
locate `.zkir`, `.bzkir`, `.prover`, and `.verifier` files or inspect
the public/private proof boundary should prefer this index over scraping
the larger manifest.

The manifest's `proofPlan` object is CABOL-owned and derived from
Midnight IR rather than Compact output. It records every exported
circuit's public argument names, whether a proof is required, observed
witness callbacks, ledger reads, ledger writes, return type,
typed `publicArgBoundaries`, `witnessCallbackBoundaries`,
`ledgerReadBoundaries`, `ledgerWriteBoundaries`, typed
`returnBoundary`, local proof input/output templates, `proofSurface`,
and `proofArtifactPolicy`, plus a `proofSurfaceSummary` split into
provable ZKIR circuits, witness-only impure runtime circuits, and pure
runtime circuits. This is the stable pre-proof handoff for local proof
runners and a later raw-ZKIR emitter: it answers "what public state and
private callbacks does this circuit need?" without re-parsing Compact or
inferring dependencies from generated JavaScript.

Each circuit row's `localProofInputs` object is the runner-facing bridge
from boundary metadata to validation phases. `entryArguments` and
`ledgerSnapshots` are marked with `failurePhase: "input-adapter"`;
`witnessReturns` are marked with `failurePhase: "proof-setup"`. Each row
carries the original typed boundary row and repeats the common
name/storage/type/vector/map/byte-policy fields needed for direct
validation. The companion `localProofOutputs` object classifies disclosed
`ledgerWrites` and the `returnValue` as proof-circuit outputs. This
prevents consumers from mistaking ledger writes for required local inputs
while still exposing the shape of the public transaction boundary.

The manifest's `directZkirEligibility` object is also CABOL-owned and
derived from Midnight IR. Version 1 is an analysis-only gate for the
current deterministic direct-emitter subset: it covers pure public-input
circuits, read-only ledger-state circuits whose ledger references can be
modeled as explicit public proof-boundary inputs, simple disclosed
ledger assignments, and disclosed ledger `MAP-OF` inserts modeled as
explicit public ledger-write boundary outputs. It records
`directEmitterAvailable: false`,
`directHandoffStage: experimental-raw-artifact`,
`directHandoffArtifact`, `directHandoffStageAvailable`,
`stageAvailability`, per-stage availability booleans from
`planAvailable` through `rawArtifactAvailable` and
`comparisonAvailable`, `planArtifact`,
`boundaryArtifact`, `draftArtifact`, `wireProgramArtifact`,
`encoderInputArtifact`, `rawPreviewArtifact`, `rawEncoderArtifact`,
`rawTextCandidateArtifact`, `rawArtifactArtifact`,
`comparisonArtifact`, `eligibleCircuits`, and `ineligibleCircuits`, and
gives per-circuit
ineligibility reasons such as
`ledger-state` for unsupported ledger writes, `witness-callback`,
`disclosure-boundary`, and `witness-storage`. A circuit with no reasons
is a candidate for the later raw-ZKIR comparison spike; it is not yet
emitted as raw ZKIR by CABOL. A witness callback whose return is a
typed `WITNESS-STORAGE` sink is not by itself a direct blocker; it is
modeled as a witness-return proof-setup input. Later privacy-validated
reads of that witness value are modeled as local proof inputs instead of
direct-emitter blockers. The full privacy bulletin board now reaches the
experimental direct raw-artifact handoff for both `post_message` and
`clear_message`; when Compact-managed proof artifacts are absent, its
comparison status waits for managed proof ZKIR references instead of
claiming byte equivalence. Its rejection points, witness callback
boundary, and simple disclosure assignments remain proof-boundary
metadata.
contract rejection branches. The pure hash commitment circuit is
eligible because it is a deterministic public-input to public-output
circuit with no ledger, witness, disclosure, map, display, or rejection
behavior.
The manifest also records `directZkirArtifactStatus` entries for the
CABOL-owned direct plan, boundary, draft, wire-program, encoder-input,
raw-preview, raw-encoder, raw-text candidate, raw-artifact, and comparison
JSON files.
Each entry includes `present`,
`byteLength`, `nonEmpty`,
`contentDigest`, `digestAlgorithm`, `expectedContentDigest`,
`expectedDigestAlgorithm`, and `matchesExpectedContentDigest`, so
property replay and direct-emitter experiments can verify the exact
intermediate artifacts they consumed instead of relying on filenames
alone or trusting stale files. These fingerprints are reproducibility
metadata; they do not make the current
`rawZkirEmitted: false` path an official raw-ZKIR emitter.
The same manifest includes `directZkirComparisonStatus`, a compact
summary of `contract.direct-zkir-comparison.json` with the comparison
status, `rawZkirEmitted` flag, eligible/proof circuit lists, top-level
`comparisonSummary`, and condensed per-circuit `comparisonResult` rows.
The full comparison artifact remains authoritative for detailed
sidecar/reference digests, but the primary manifest now exposes enough
state for tools to decide whether direct-vs-managed comparison is
waiting, runtime-ready, byte-matching, byte-mismatching, or skipped.

For circuits that emit raw-preview text, the manifest also records
`generatedArtifacts.directZkir` entries under
`direct-zkir/raw-preview/` and a `directZkirRawPreviewFileStatus` row per
sidecar. Those rows include the preview text sidecar, its line-map
sidecar, and its structured program sidecar, using the same presence,
size, non-empty, disk digest, generated-content digest, digest-algorithm,
and disk-vs-generated match fields as other direct artifact-status
entries. The same expected-content checks are recorded for
`directZkirRawEncoderFileStatus`,
`directZkirRawTextCandidateFileStatus`, and
`directZkirRawArtifactFileStatus`; the final raw-artifact rows also
carry the ABI-boundary gate fields used by
`directZkirHandoffStatus`.

`contract.direct-zkir-plan.json` is the first direct-ZKIR-owned
artifact. It is deliberately named a plan, not `.zkir`: it is a
versioned JSON operation graph derived from Midnight IR for circuits
that are eligible under the current deterministic direct-emitter
analysis. It records top-level candidate and emitter-readiness
aggregates:
`eligibleCircuits` / `eligibleCircuitCount` preserve the
direct-eligibility result, while
`emitterReadyCircuits`, `emitterReadyCircuitCount`,
`emitterBlockedCircuits`, and `emitterBlockedCircuitCount` distinguish
which candidates are ready for the current raw-emitter subset. It
also records public inputs, ledger reads, working constants, a
per-circuit `values` table that classifies public inputs, ledger reads,
constants, and working values by role, storage, Compact type, and
constant payload, assignment operations,
conditions, returns, stable operation IDs, a flattened `operationOrder`
for deterministic emitter traversal, a flat `operationTable` keyed by
those IDs, a typed `valueFlow` table keyed by operation ID with
role/storage/type/constant metadata for each value read and write,
per-operation and per-expression `emitterSupport` objects, a per-circuit
`emitterReadiness` summary for the planned raw-emitter subset, explicit
branch child ID lists on `if` operations, explicit operation read/write
edges, expression Compact text, inferred Compact types, value
dependencies, a per-circuit `expressionOrder`, a complete
`expressions` table with stable expression IDs and explicit
`childExpressionIds`, and a structured expression `node` beside each
expression string.
Operations retain inline expression JSON and also reuse the same stable
IDs, so a later emitter can either walk operations directly or traverse
the expression table first. To avoid forcing future raw-ZKIR code to
infer data flow from Compact syntax, operations also carry explicit
`expressionReads`, `valueReads`, and `valueWrites`: expression reads
name expression IDs, while value reads/writes name Compact value
bindings. The `valueFlow` table joins those value names to the
per-circuit `values` table, so downstream emitters and proof runners can
consume typed read/write edges without re-inferring roles from
identifiers. Compiler-introduced local `OCCURS` indices from `SEARCH`
and `SEARCH ALL`, including explicit `SEARCH ... VARYING name` indexes,
declared `INDEXED BY` names, and the default `<table>-IDX` name, are
represented in that same value table as synthetic `occurs-index` working
`Uint<64>` values, so unrolled search branches can carry typed
assignment and dependency wires without pretending that the index was a
source data declaration. The
`emitterSupport` fields
classify each normalized
operation or expression as supported by the planned direct-emitter subset
or as an unsupported fallback, and `emitterReadiness` aggregates those
decisions into supported / unsupported operation and expression ID lists
with stable reason codes. This readiness metadata is a gate for future
raw ZKIR emission; it does not change `rawZkirEmitted: false`. The flat
`operationTable` removes recursive child arrays from each table entry;
branch relationships are represented by operation ID lists, while the
nested `operations` tree remains available for human-readable
inspection. The first structured expression node set covers
references, boolean / unsigned integer / byte literals, fixed-width
`pad(N, "...")` byte literals, typed `Bytes[...]` concatenations
including empty `Bytes[]`, bounded `slice<N>(expr, offset)` byte
slices, finite conditional `condition ? then : else` expressions,
unary boolean negation `!(expr)`, deterministic `data_constr_*` helper
calls, `map.lookup(key)` expressions, and `persistent-hash` nodes with
explicit result type, type arguments, argument expression IDs, argument
expressions, unary operand types, conditional child types, and
dependencies. The
direct plan also structures top-level Compact infix expressions emitted
by CABOL as `binary-op` nodes for arithmetic, comparison, and boolean
operators, with raw operator text, normalized operator kind, result
type, left/right expression IDs, left/right operand types, and nested
left/right expression nodes. Top-level binary splitting must follow
Compact operator precedence rather than the first operator in source
order. Parenthesized range conditions emitted by ordinary `EVALUATE`,
such as `(mode_in >= 2 && mode_in <= 4)`, should structure as an `&&`
node with two comparison children, not as a `>=` node whose right operand
is the remaining boolean expression.
Pure indexed Compact reads such as `receiver[index]` are also
structured as `index-access` nodes with result type, receiver/index
expression IDs, receiver/index operand types, and nested receiver/index
expression nodes. The result type is derived from the receiver expression
type, not only from declared receiver names, so nested supported byte
expressions such as `slice<3>(source_value, 1)[input_idx]` type as
`Bytes<1>` and can remain direct-handoff ready. Expression precedence is
part of this contract: a complete
`slice<N>(...)` call must yield to an enclosing `[...]` suffix or
top-level binary operator, so delimiter guards such as
`slice<1>(source_value, 0) == delim` remain `binary-op` rows with typed
slice children instead of malformed slice rows. Collection and byte
expression nodes preserve the
operand type metadata needed by later raw lowering: map/key types for
`map.lookup`, receiver/needle types for `.length`, `.includes`, and
indexed reads, source type for bounded `slice<N>(expr, offset)` calls,
and component types for `Bytes[...]` concatenation.
Core intrinsic and literal nodes are type-gated before direct handoff.
Unsigned integer literals are direct-ready only when they are inside
the `Uint<64>` range, `0..18446744073709551615`. A negative or
overflowing literal may remain a structured `uint-literal` row for
diagnostics and replay, but it blocks raw handoff with
`unsupported-uint-literal-value` because `Uint<64>` has no negative or
above-range inhabitants. The maximum value itself must stay structured
as a JSON number literal rather than falling back to opaque Compact
text.
When a decimal literal is target-typed as native scalar `Field`, the
same `wire.expr.uint-literal` row is interpreted as a scalar Field
literal rather than a `Uint<64>` literal. It is direct-ready only when
the normalized decimal is in the pinned Compact v1 scalar range
`0..Field_policy.maximum_value`; negative, malformed, or over-modulus
payloads block with the dedicated
`official-irsource-field-literal-*` diagnostics at IrSource emission.
`persistentHash<T>(value)` is direct-ready only when it has at least one
argument, the type-argument count matches the argument count, every type
argument is a fixed `Bytes<N>`, and each argument expression has exactly
the matching fixed byte type. Malformed persistent hashes stay structured
but block with `unsupported-persistent-hash-arity`,
`unsupported-persistent-hash-type-argument`, or
`unsupported-persistent-hash-argument-type`. Quoted Compact byte
literals used as hash arguments are typed by decoded payload width:
`"domain"` is `Bytes<6>`, not an assumed `Bytes<32>`, so the direct
plan can validate `persistentHash<[Bytes<6>, Bytes<32>]>(["domain",
source_value])` without falling back to the Compact expression string.
The same type-argument metadata can target-type a
`data_constr_field_bytes(...)` argument: if the hash declares
`Bytes<N>` for that argument, as in `persistentHash<Bytes<N>>(...)`, the
direct plan records the extraction as `Bytes<N>` instead of the helper's
default `Bytes<32>`.
The decoded literal payload and exact expression type must survive the
draft, wire-program, encoder-input, raw-preview, raw-encoder, and
raw-text candidate handoff stages as `bytes-literal` rows, then remain
present in the final direct raw-artifact row and map sidecar with
payload digest checks; later raw emitters should not rediscover that
width from Compact text.
`pad(N, "...")` byte literals are direct-ready only when `N >= 0` and
the payload length is at most `N`; malformed padded literals block with
`unsupported-pad-bytes-width` or
`unsupported-pad-bytes-payload-width`.
The official IrSource subset now promotes source-level padded
fixed-byte literals such as `pad(2, "AB")`, provided the payload
`literalWidth` exactly matches the output `Bytes<N>` type; divergent
handoff rows fail closed with
`official-irsource-pad-bytes-literal-width-mismatch`.
`Bytes[...]` concatenations are direct-handoff ready only when every
spread component has a fixed `Bytes<N>` type; empty `Bytes[]` remains
ready as `Bytes<0>`. Malformed concatenations stay structured
`bytes-concat` nodes but block direct emission with
`unsupported-bytes-concat-component-shape` for non-spread component
items or `unsupported-bytes-concat-component-type` for spread components
whose type is not fixed bytes.
When a concat is assigned to, returned as, or inserted into a target with
a fixed byte width, the direct plan may infer the width of exactly one
target-typed component from the target width minus the other known
component widths. The target-typed component may be a direct
`data_constr_field_bytes(...)` extraction or an expression that becomes
fixed-width after recursive target typing, such as a conditional branch
that extracts a Data byte field. This keeps source shapes such as
`Bytes[...data_constr_field_bytes(raw, 0), ...pad(1, "!")]` and
`Bytes[...(use_raw ? data_constr_field_bytes(raw, 0) : pad(2, "!!")),
...pad(1, "!")]` direct-ready for a `Bytes<3>` target by recording the
unknown component as `Bytes<2>` instead of defaulting the helper to
`Bytes<32>`. The rule is deliberately not a general solver: if more than
one component needs target typing, if the remaining width is negative, or
if the candidate expression cannot prove the requested fixed width after
recursive hints, the concat remains blocked rather than guessed.
Fixed-width conditional result contexts use the same conservative target
typing. If a `condition ? then : else` expression is assigned to,
returned as, or inserted into a `Bytes<N>` target, the direct plan may
propagate `Bytes<N>` into branch-local `data_constr_field_bytes(...)`
expressions. The conditional itself becomes direct-ready only when both
branches type as the same fixed byte width after that propagation.
Bounded `slice<N>(expr, offset)` expressions are direct-handoff ready
only when `expr` is a fixed `Bytes<M>` value, `N` and `offset` are
non-negative literals, and `offset + N <= M`. Malformed slices remain
structured `slice` nodes but block direct emission with
`unsupported-slice-call-shape`, `unsupported-slice-width-shape`,
`unsupported-slice-dynamic-offset`, `unsupported-slice-offset-shape`,
`unsupported-slice-source-type`, `unsupported-slice-width`,
`unsupported-slice-offset`, or `unsupported-slice-bounds`.
The official IrSource subset is narrower: it lowers field-aligned
whole-field fixed-byte slices, static public packed slices, static
public fixed-byte concat when the value can be represented entirely as
byte-split proof fields, copy-only local fixed-byte chains that preserve
byte-split layouts into concat, and local/literal fixed-byte concat when
every component is compile-time bytes and the result folds to a constant. The
promoted byte-split cases include the one-byte slice, the first
multi-byte `SLICE-BYTES(2, 2, SOURCE-VALUE)` fixture whose `Bytes<2>`
result is carried as `[1, 1]`, and the first public concat fixture whose
`Bytes<5>` result is carried as `[1, 1, 1, 1, 1]`. The promoted constant
concat fixture emits one folded `Bytes<5>` immediate for `"ABCDE"`, and
the promoted mixed constant/public concat fixture emits one-byte
constants for `"AB"` plus byte-split public input fields for the public
suffix. Dynamic/private slices, mutable byte merges, canonical local
suffix. The promoted copy-chain concat fixture carries
`identity<Bytes<2>>(PART-A)` and the following `MOVE` as `[1, 1]` fields
before concat. Dynamic/private slices, mutable byte merges, non-copy local
packed concat, and output shapes requiring a true byte-pack operation still
fail closed until byte-packing semantics are explicit.
`map.lookup(key)` expressions are direct-handoff ready only when the
receiver is a declared `MAP-OF` value and the key expression type matches
the map's declared key type. Malformed lookups remain structured
`map-lookup` nodes but block direct emission with
`unsupported-map-lookup-receiver` or `unsupported-map-lookup-key-type`.
The declared key type is a target-typing context for the key expression.
For example, a `MAP-OF BYTESTRING TO INTEGER` lookup can type
`Bytes[...data_constr_field_bytes(raw, 0), ...pad(1, "!")]` as
`Bytes<32>` by inferring the Data byte-field component as `Bytes<31>`.
If the receiver is not a declared map, or the key expression cannot prove
the declared key type after recursive hints, the lookup remains blocked.
Collection helper expressions are also type-gated before direct handoff.
`.length` is direct-ready only for fixed `Bytes<N>` values or
`Vector<T>` values. `.includes(value)` is direct-ready only for
`Vector<T>` receivers when `value` has exactly type `T`. Indexed reads
are direct-ready only for `Vector<T>[index]` or fixed
`Bytes<N>[index]` receivers with a `Uint<64>` index; `Vector<T>` reads
return `T`, while fixed byte reads are represented as `Bytes<1>`.
The official IrSource subset now covers static
`Vector<Bytes<N>>[Uint<64>]`, `Vector<Uint<64>>[Uint<64>]`, and
`Vector<Field>[Uint<64>]` reads plus public fixed
`Bytes<N>[Uint<64>]` one-byte reads. Fixed-byte receivers are
byte-split, range-asserted with the one-based source index, and selected
with finite equality/mux rows; `Uint<64>` vector receivers use one
8-byte field per occurrence; `Field` vector receivers use one native
32-byte Field slot per occurrence; broader private, mutable, or
multi-byte dynamic indexing shapes remain outside the promoted subset.
For `.includes(value)`, the receiver's `Vector<T>` element type is a
target-typing context for the needle. This keeps narrowed Data byte-field
needles, such as
`allowed_fragments.includes(data_constr_field_bytes(raw, 0))`, direct
ready when the receiver is `Vector<Bytes<N>>`.
Source-level `LINKAGE SECTION` elementary `OCCURS N TIMES` fields lower
as public `Vector<T>` values for Midnight entry points; this is distinct
from `WORKING-STORAGE OCCURS`, which remains a materialized local table
and lowers through finite selection when the compiler can prove the
occurrence values. A condition such as
`ALLOWED-KEYS CONTAINS ACCOUNT-KEY` therefore renders as
`allowed_keys.includes(account_key)` and can reach the direct
`includes-call` handoff when the receiver's element type matches the
needle. The proof boundary records the vector element type and declared
`OCCURS` count so adapters can reject malformed public inputs before
proof construction. For static `Vector<Bytes<N>>`,
`Vector<Uint<64>>`, and `Vector<Field>` receivers, the same metadata now
reaches the official IrSource success subset. Fixed-byte vectors are
scalarized into repeated fixed-byte proof-input chunks; `Uint<64>`
vectors are scalarized as one 8-byte proof input per occurrence; `Field`
vectors are scalarized as one native 32-byte Field slot per occurrence.
The needle is scalarized with the matching element layout, and the
membership result is a Boolean `includes-call-output`. The Field path is
limited to native vector membership and does not promote arbitrary scalar
Field returns.
`LENGTH OF ALLOWED-KEYS` renders as `allowed_keys.length` and can reach
the same direct `length-property` handoff; its result is a public
`Uint<64>` count of the declared vector argument length.
An indexed source read such as `ALLOWED-KEYS(INPUT-IDX)` uses the same
public-vector declaration metadata but keeps CABOL's 1-based table
indexing at the source boundary. The lowerer emits an
`OCCURS-INDEX-RANGE` guard for indexes outside `1..OCCURS-COUNT`, then
renders the Compact read as `allowed_keys[(input_idx - 1)]`. That guard
is a circuit/contract range rejection for a well-typed integer index; it
is separate from adapter errors for malformed vector arguments, wrong
element widths, or wrong occurrence counts.
For static `Vector<Bytes<N>>`, `Vector<Uint<64>>`, and `Vector<Field>`
receivers with a `Uint<64>` index, this indexed read now reaches the
official IrSource success subset. The vector argument is scalarized into
repeated fixed-byte chunks, one 8-byte field per numeric occurrence, or
one native 32-byte Field slot per occurrence. The index remains a scalar
proof input, the writer emits range assertions, and each output field is
selected by finite `test_eq` / `cond_select` muxes. The
compiler-generated `(index - 1)` form is the only accepted subtract shape
in this path.
Malformed collection expressions stay structured but block with
`unsupported-length-receiver-type`,
`unsupported-includes-receiver-type`,
`unsupported-includes-needle-type`,
`unsupported-index-access-receiver-type`, or
`unsupported-index-access-index-type`.
Operator expressions are direct-handoff ready only for conservative
operand domains. Unary `!` requires a `Boolean` operand. Finite
conditionals require a `Boolean` condition and exactly matching then/else
branch types. Binary `&&` / `||` require two `Boolean` operands.
Arithmetic and ordering operators (`+`, `-`, `*`, `/`, `<`, `<=`, `>`,
`>=`) require two `Uint<64>` operands. Equality operators require equal
operand types in the directly supported scalar/byte set: `Boolean`,
`Uint<64>`, `Field`, or fixed `Bytes<N>`. Malformed operator expressions
stay structured but block with `unsupported-unary-operand-type`,
`unsupported-conditional-condition-type`,
`unsupported-conditional-branch-type`,
`unsupported-binary-boolean-operand-type`,
`unsupported-binary-numeric-operand-type`,
`unsupported-binary-equality-operand-type`, or
`unsupported-binary-operator`.
The official IrSource scalar binary writer rechecks the handoff row
before emission. Payload operand/result types must agree with wire types
when both are present; promoted scalar equality and inequality require
matching Boolean or unsigned integer operands and a Boolean single-field
result; unsigned comparisons require matching unsigned operands and a
Boolean single-field result. Literal-only `Uint<64>` arithmetic folds to
exact immediate rows when both operands are compile-time uint literals
and the result stays in range; underflow, overflow, and divide-by-zero
fail with dedicated constant-arithmetic blockers. Narrow source-level
nonconstant shapes are now admitted for public `Uint<64> + 1` and
`Uint<64> - 1` when a preceding branch/reject guard proves the same
input/reference family lies in a small finite range. The decrement shape
also requires the inferred source range to have minimum at least one. The
accepted guard forms are intentionally conjunction-safe: a direct
upper-bound comparison, asserted `AND`, or rejected `OR` such as
`IF IDX < 1 OR IDX > 3 REJECT-TRANSACTION ...` before
`COMPUTE NEXT-IDX = IDX + 1` or `COMPUTE PREV-IDX = IDX - 1`. The
IrSource writer switches those shapes to operation-scoped lowering so
the guard assertion is emitted before the assignment arithmetic,
propagates the inferred range through reference wires, and then emits a
finite `test_eq` / `cond_select` mux for the bounded successor or
predecessor. Wide guarded ranges and all broader runtime/nonconstant
arithmetic remain blocked until CABOL's unsigned overflow/range policy is
pinned for official IrSource. Generated property coverage exercises the
admitted increment shape through `PURE-GUARDED-UINT-INCREMENT-OFFICIAL`
with `idx=2`, the `IDX-RANGE` guard, return `3`, and the admitted
decrement shape through `PURE-GUARDED-UINT-DECREMENT-OFFICIAL` with
`idx=2`, the same guard, return `1`, replay-schema/replay-file
validation, production raw exact replay, and the opt-in replay-determinism
matrix.
Equality and inequality conditions may also target-type one
`data_constr_field_bytes(...)` operand from the opposite fixed
`Bytes<N>` operand, so common predicates such as
`data_constr_field_bytes(raw, 0) == expected_bytes` remain typed
`Bytes<N> == Bytes<N>` instead of blocking as `Bytes<32> == Bytes<N>`.
If both sides need inference, or the opposite side is not fixed-width
bytes, the expression remains blocked rather than guessed.
That hint propagation recurses through already-supported boolean,
unary-not, and conditional guard expressions. For example,
`!(data_constr_field_bytes(raw, 0) != expected) && allowed` keeps the
inner byte-field helper typed as `Bytes<N>` before the outer `!` and
`&&` checks run. This is not a general fallback for arbitrary Compact
calls: unsupported operators and malformed operand types still block
with their existing `unsupported-*` reasons.
Binary splitting is not allowed to depend on pretty-printer whitespace:
`a+b`, `a == b`, and `a&&b` are the same expression family after
normalization. The splitter must still treat generic type arguments such
as `identity<Bytes<32>>(x)` as part of the call name, not as `<` or `>`
comparison operators. The specific no-op generic helper
`identity<T>(x)` is direct-ready only when it has one argument and `x`
has exactly type `T` for a supported direct scalar/byte domain
(`Boolean`, `Uint<64>`, `Field`, or `Bytes<N>`). Other generic calls
remain structured `function-call` rows but block with the ordinary
function-call readiness reasons. Source CABOL spells the supported
identity helper as `FUNCTION IDENTITY(x)`; the Midnight lowering infers
`T` and renders the internal direct expression as `identity<T>(x)`.
Deterministic `data_constr_*` helper calls are direct-handoff ready only
for the validated CABOL lowering shapes: `data_constr_tag(value)` has
one argument, and `data_constr_field_{int,bytes,data}(value, index)` has
two arguments with a `Field` subject and a literal non-negative field
index. Malformed helper calls remain structured `data-constr-call` nodes
for diagnostics and replay, but block direct emission with
`unsupported-data-constr-call-arity`,
`unsupported-data-constr-argument-type`, or
`unsupported-data-constr-field-index`. Byte-field extraction is
target-typed and requires a fixed-width context for direct emission:
when source lowering assigns
`data_constr_field_bytes(...)` into `PIC X(N)` / `Bytes<N>` storage, the
direct plan preserves `Bytes<N>` rather than falling back to a fixed
default width. The same target-typing metadata is propagated through
the single-unknown-component `Bytes[...]` rule, fixed-width conditional
branches, and `persistentHash<Bytes<N>>(...)` /
`persistentHash<[Bytes<N>, ...]>(...)` argument positions, plus
fixed-width byte equality/inequality operands, including those nested
under supported boolean and unary guard operators, vector
`.includes(...)` needles, and declared map lookup keys above.
If no such context exists, for example
`data_constr_field_bytes(raw, 0).length`, the helper remains structured
for diagnostics but blocks direct emission with
`unsupported-data-constr-byte-width-context`; the direct emitter must not
silently treat the byte field as `Bytes<32>`.
Generic Compact-style calls that are not one of CABOL's explicitly
supported intrinsic families are now preserved as `function-call` nodes
with `functionName`, argument expression IDs, argument types, and nested
argument expressions. Known cryptographic calls also preserve result
shape, for example `sha_256(source_value : Bytes<32>)` is typed as
`Bytes<32>` instead of an opaque `Field`. Known typed cryptographic
function calls now use the supported direct handoff path only when their
arity matches the known signature. A malformed known call such as
`sha_256(a, b)` remains a structured `function-call` node for diagnostics
and replay, but it blocks direct emission with
`unsupported-function-call-arity`; a known call with non-byte arguments,
such as `sha_256(count : Uint<64>)`, blocks with
`unsupported-function-call-argument-type`; arbitrary Compact-style calls
still remain raw-emitter blockers with `unsupported-function-call`. This
is targeted promotion of named, typed functions, not permission to treat
arbitrary Compact calls as supported direct ZKIR. At the official
IrSource layer, well-typed crypto helper calls, including BLS12-381
helper rows, are still deferred until their builtin/proof semantics are
pinned; those rows report
`official-irsource-crypto-helper-semantics-not-pinned:<name>`, while
truly unknown non-identity calls keep
`official-irsource-function-call-unsupported:<name>`.

At the CABOL source level, these known cryptographic operations are
ordinary COBOL-85-style `FUNCTION` expressions, for example:

```cobol
MOVE FUNCTION SHA-256(SOURCE-VALUE) TO DIGEST.
```

The Midnight lowering validates these signatures before direct handoff:
wrong arity or non-byte arguments report `MIDNIGHT-INTRINSIC-002`, and a
known result assigned to the wrong Compact type, such as
`FUNCTION BLAKE2B-224(...)` into `OCTET-VECTOR LENGTH 32`, reports
`MIDNIGHT-TYPE-001`.

Ineligible circuits are not raw-emitted, but they are no longer opaque.
Each `skippedCircuits` entry carries a `blockedPlan` with the same value,
expression, operation, and value-flow tables as eligible plans, plus
`eligible: false` and `blockingReasons`. The operation rows preserve the
effect shape that may block or cross a boundary: witness callbacks are
`host-call` operations, map writes are `map-insert` operations, local
diagnostics are `display` operations, explicit contract failures are
`reject` operations, and disclosure assignments remain `assign`
operations whose emitter support records `disclosure-boundary` only for
invalid/non-ledger disclosure shapes. The map operation shape itself is no longer a
blanket blocker: non-disclosure map inserts and disclosed ledger map
inserts can pass through the experimental direct handoff to the
raw-artifact stage, while non-disclosed ledger map writes remain blocked
by `ledger-state` and non-ledger disclosure shapes remain blocked by
`disclosure-boundary`. The host-call operation shape is also no longer
an emitter blocker: witness callbacks keep typed `host-call` rows with
empty operation-level unsupported reasons. A callback that returns into
witness storage can remain eligible, and later privacy-validated reads
of that witness value remain local proof inputs rather than
`witness-storage` blockers. Unsupported callback shapes still block with
`witness-callback`. These rows are implementation work items for a
future raw-ZKIR emitter, not permission to treat invalid disclosure,
witness-tainted callback arguments, or unsupported private boundary
shapes as eligible under the current direct-emitter gate. Read-only
ledger references, simple disclosed ledger assignments, and disclosed
ledger map inserts can remain eligible
when represented as public ledger-read inputs or ledger-write outputs.
Operation rows are also type-gated before direct handoff. Local
assignments require a known target declaration and exact source/target
Compact type equality. `IF` operations require a `Boolean` condition.
Value returns require the returned expression type, statement return
type, and circuit return type to match; unit returns require circuit
return type `[]`. Non-disclosure map inserts require a declared
`MAP-OF` receiver plus exact key/value type matches. Malformed
operations stay structured but block with
`unsupported-assignment-target`, `unsupported-assignment-type`,
`unsupported-if-condition-type`, `unsupported-return-value-type`,
`unsupported-return-circuit-type`,
`unsupported-return-unit-circuit-type`,
`unsupported-map-insert-receiver`, `unsupported-map-insert-key-type`,
or `unsupported-map-insert-value-type`.
The plan sets
`rawZkirEmitted: false`; downstream tools must not treat it as an
official Midnight ZKIR binary or as a replacement for Compact-generated
`.zkir` / `.bzkir` artifacts. Its purpose is to make the later raw
emitter's input contract explicit and testable before CABOL claims
production raw-ZKIR emission.

`contract.direct-zkir-boundary.json` is the second direct-ZKIR-owned
artifact. It records the public/private proof boundary for every
exported Midnight circuit, including circuits that are ineligible for
the current raw-text candidate path. Its top level records
`format: cabol-direct-zkir-boundary`, `artifactKind:
cabol-direct-zkir-proof-boundary`, `officialZkir: false`,
`rawZkirEmitted: false`, `directEmitterAvailable: false`, the source
plan artifact, all ledger-state and witness-storage declarations, proof
circuit names, direct-eligible circuit names, and per-circuit boundary
rows. Each circuit row records public argument boundaries, return
boundary metadata, `proofRequired`, `proofSurface`,
`proofArtifactPolicy`, `directEligibleForRawTextCandidate`,
`directIneligibilityReasons`, ledger reads/writes plus typed boundary
entries, witness callbacks with argument/return boundary metadata,
local proof input/output templates, path-sensitive ledger-write
classification and counts, disclosure moves, rejection points, display
diagnostics, and source locations. Path-sensitive write events use
`ledgerWritePathClassification` values `selected`, `ambiguous`, and
`unsupported`: selected events carry no direct-boundary failure code,
ambiguous events carry
`MIDNIGHT-DIRECT-AMBIGUOUS-LEDGER-WRITE-PATH`, and unsupported events
carry `MIDNIGHT-DIRECT-UNSUPPORTED-LEDGER-WRITE-PATH`. This is
boundary-layer metadata; the downstream proof-output contract continues
to use its own `official-proof-runner-output-*` codes. This artifact is
the handoff
a future raw ZKIR emitter needs before it can handle ledger-touching and
witness-touching circuits; it does not make the current pipeline a raw
ZKIR emitter.

`contract.direct-zkir-draft.json` is the third direct-ZKIR-owned
artifact. It is also deliberately not named `.zkir`: it is a draft-only
instruction stream derived from `contract.direct-zkir-plan.json` for the
same eligible direct circuits and from skipped circuits' `blockedPlan`
objects. It records
`format: cabol-direct-zkir-draft`, `draftOnly: true`,
`rawZkirEmitted: false`, the source plan artifact name,
eligible/skipped circuit lists, and for each draft-ready circuit a
topological `expressionEvaluationOrder`, `expressionInstructionOrder`,
and normalized expression instructions for references, literals,
fixed-width padded byte literals, typed byte concatenations, bounded
byte slices, finite conditionals, unary boolean negation,
deterministic `data_constr_*` helper calls, map lookups, `.length`
property reads, `.includes(...)` method calls, indexed
`receiver[index]` reads, binary operators, and `persistent-hash`
expressions. Expression
instructions record child expression input wires, transitive value
dependency wires, operand type metadata for collection/byte handoffs,
and output expression wires so a later raw emitter does not need to
infer expression data flow or operand domains from Compact text. The same
circuit also records a stable operation `instructionOrder` plus
normalized operation instructions such as
`draft.assign-expression`, `draft.return-expression`,
`draft.return-unit`, and `draft.branch`. Each instruction keeps the
source operation ID, expression-read IDs, typed value reads/writes, and
operation-specific fields such as assignment target values plus source
expression input wires plus target value output wires, return type plus
return expression input wire, or branch child operation IDs. The draft
also allocates a deterministic
per-circuit `wireTable`: value wires are assigned first in value-table
order, expression wires follow in expression-table order, and each
instruction records `expressionInputWireIds`, `valueInputWireIds`,
`valueOutputWireIds`, aggregate `inputWireIds`, and aggregate
`outputWireIds`. Those wire IDs are still CABOL draft IDs, not official
Midnight wire encodings. This is the first direct-emitter-shaped
artifact CABOL writes, but it remains a JSON draft for comparison,
property replay, and raw-emitter development; downstream tools must not
treat it as official Midnight ZKIR or submit it in place of
Compact-generated `.zkir` / `.bzkir` files.
Skipped circuits remain skipped in this artifact, but their rows now
include `blockedDraftAvailable` and a `blockedDraft` generated from the
plan's `blockedPlan`. A blocked draft has `draftReady: false` and keeps
the same expression instructions, operation instructions, and wire table
shape as a ready draft. Supported pure rejection assertions use
`draft.reject` with code/reason payloads, and public diagnostics use
`draft.display` with message-expression payloads. Host callbacks and map
writes use typed draft opcodes, `draft.host-call` and
`draft.map-insert`. Read-only ledger-state references can now remain
draft-ready because they are public proof-boundary inputs.
Non-disclosure map inserts and disclosed ledger map inserts can also be
draft-ready and continue through wire-program, encoder-input,
raw-preview, raw-encoder, raw-text candidate, and raw-artifact handoff.
Map inserts that write ledger state without disclosure or disclose to
non-ledger maps still keep the enclosing circuit blocked through
`emitterReadiness` reasons such as `ledger-state` or
`disclosure-boundary`. Host callbacks are emitted as structurally
supported `draft.host-call` operation rows, preserving callback target,
argument, and returning-wire metadata for the downstream wire/encoder
chain. A callback returning into witness storage can proceed as a local
proof-setup input, and later privacy-validated reads of that witness
value remain local proof input wires. Callbacks with witness-tainted
arguments and callbacks without a typed return sink remain
direct-ineligible privacy/boundary cases. Disclosure assignments keep
the assignment opcode and remain blocked through their
`emitterReadiness` reasons. This
lets the future raw emitter see the exact operation families while
keeping eligibility policy explicit.

`contract.direct-zkir-wire-program.json` is the fourth
direct-ZKIR-owned artifact. It is an internal wire-program view derived
from `contract.direct-zkir-draft.json` for circuits whose draft is ready.
It records `format: cabol-direct-zkir-wire-program`,
`artifactKind: cabol-internal-wire-program`, `officialZkir: false`,
`rawZkirEmitted: false`, the source plan/draft filenames, emitted
`wireProgramCircuits`, skipped circuits, skipped-circuit
`blockedWireProgram` rows when a blocked draft is available, each ready
circuit's typed `wireTable`, public-input / ledger-read / constant /
working wire groups, witness-callback argument wire IDs,
witness-callback return wire IDs, witness-storage wire rows, return wire
IDs, expression and operation instruction orders, and normalized
`wireOpcode` rows such as
`wire.expr.persistent-hash`, `wire.assign`, `wire.return`,
`wire.host-call`, and `wire.map-insert` while retaining the source draft
instruction beside each row. It also records `readyForEncoder` and a
`wireValidation` object at both the top level and per circuit. The
validation object
checks `supportedWireOpcodes`, `resolvedWireReferences`, instruction
counts, `unsupportedWireOpcodes`, and `unknownWireReferences`; a ready
draft that still contains a `wire.unsupported:*` opcode or a
`wire-unknown:*` reference now changes the artifact status to
`blocked-by-wire-unsupported-opcodes`,
`blocked-by-wire-unresolved-references`, or
`blocked-by-wire-unsupported-opcodes-and-unresolved-references`, and the
top-level validation object carries `direct-wire-unsupported-draft-opcode`
/ `direct-wire-unresolved-reference` failure codes plus aggregate row
counts. `blocked-by-wire-validation` remains the fallback for blocked
validation without one of those known row families.
This is the first emitter-owned lowering artifact after the draft. It is
useful for property replay, direct-emitter experiments, and future
encoding work, but it is still not official Midnight ZKIR and must not
be submitted or used in place of Compact-generated
`.zkir` / `.bzkir` files.

`contract.direct-zkir-encoder-input.json` is the encoder-facing
direct-ZKIR-owned artifact. It is derived from the validated internal
wire program and strips the debug-heavy source draft instruction bodies
down to an encoder-facing handoff while preserving compact
`sourceInstructionRef` pointers back to the wire-program artifact. Each
ref records the source artifact path, source instruction ID, wire/draft
opcodes, and an md5 digest of the original full `sourceInstruction`
object, giving a stable fingerprint without copying debug-heavy source
instruction bodies into every downstream handoff. The artifact also
records ordered wires, public-input / ledger-read / constant / working
wire IDs, witness-callback argument wire IDs, witness-callback return
wire IDs, witness-storage wire rows, return wire IDs, normalized wire
opcodes, input/output wire IDs, and expression/operation identity
metadata. Its
skipped-circuit rows also carry `blockedEncoderInput` when a
`blockedWireProgram` is available. Those blocked encoder inputs are
marked `blockedForRawEncoder: true`, normalize the same instruction
payloads for comparison/replay, and remain outside `encoderInputCircuits`
so the raw-preview/raw-text path does not emit sidecars for proof-boundary
circuits. Its normalized instructions carry compact `encoderPayload`
objects and compact, fingerprinted `sourceInstructionRef` objects
instead of full `sourceInstruction` bodies; those payloads
preserve opcode-specific fields such as `typeArguments`, hash argument
expression and input wires, reference source wires, assignment targets
and target types, return expression/type metadata, literal values,
operators, binary operand types, unary operand types, conditional child
types, slice bounds plus source type, branch condition expression input
wires plus operation IDs, map-lookup inputs plus map/key types, property
receiver types, method-call
receiver/needle types and inputs, indexed receiver/index types and
inputs, bytes-concat component types, data-constr call argument types
and input wires,
map-insert key/value expression IDs plus resolved key/value expression
input wires and disclosure flags,
display message expression input wires, assignment source expression
input wires, assignment target value output wires, return expression
input wires, host-call targets, argument expression IDs, argument
expression input wires, argument types, returning metadata and returning
value output wires, and common dependency/input/output wire IDs.
It also records top-level and per-circuit `encoderInputValidation`
objects with `readyForRawEncoder`, `knownWireReferences`,
`supportedWireOpcodes`, `payloadsComplete`, instruction/wire counts,
`unknownWireReferences`, `unsupportedWireOpcodes`, and
`missingPayloadFields`.
Only circuits whose wire validation reports `readyForEncoder: true`
and whose encoder-input validation reports `readyForRawEncoder: true`
appear in `encoderInputCircuits`; ineligible or validation-blocked
circuits remain listed under `skippedCircuits` or `circuits` with their
readiness state and optional blocked handoff. This artifact is the intended input contract for a
future raw-ZKIR encoder, but it still records `officialZkir: false` and
`rawZkirEmitted: false`.

`contract.direct-zkir-official-emitter.json` is the typed
official-direct emitter model artifact. It is derived from
`contract.direct-zkir-encoder-input.json` and records typed wires, typed
instructions, opcode variants, roles, structural blockers, and
official-emission blockers for the future official serializer. The
companion `contract.direct-zkir-official-emitter.map.json` records typed
circuit, wire, instruction, expression, and `sourceInstructionRef` rows
plus future `.zkir` line placeholders. These files are validation and
source-reference artifacts only: they still record `officialZkir:
false`, `rawZkirEmitted: false`, `officialEmitterAvailable: false`, and
`officialEmissionReady: false`.

The official-emitter validator is fail-closed on instruction input
bindings before any serializer invocation. A known input wire is accepted
only if it is initially bound by the circuit boundary/value model or was
produced by an earlier instruction in deterministic instruction order.
Initially bound wires are public inputs, public arguments, constants,
ledger/ledger-read inputs, linkage values, witness values, and CABOL
working-storage value wires. Expression wires and ledger-write output
wires are not initially bound; consuming one before its producer emits
`official-input-wire-unbound` and blocks the typed model. Unknown wire IDs
remain reported separately as `official-wire-reference-unresolved`.

`contract.direct-zkir-official-text.json` is the first
validator-gated official-text candidate artifact. It consumes the typed
official-emitter model, builds an explicit deterministic
`cabol-official-direct-zkir-text-ast`, and emits deterministic
`direct-zkir/official-text/<circuit>.zkir.candidate` sidecars only for
pure-public circuits whose typed model, payloads, and first text-opcode
subset are ready. Each candidate has a `.map.json` companion that
preserves line-to-wire/instruction/source-reference metadata and records
the source AST digest. This is a staging artifact, not final Midnight
ZKIR: it keeps `officialZkir: false`, `rawZkirEmitted: false`, and
`officialFormatFinalized: false`.

`contract.direct-zkir-raw-preview.json` is the experimental raw-preview
artifact. It is derived from
`contract.direct-zkir-encoder-input.json` and emits deterministic
preview text for circuits whose encoder input reports
`readyForRawEncoder: true`. Skipped proof-boundary circuits may also
carry `blockedRawPreview` rows when a `blockedEncoderInput` exists; those
rows are marked `blockedForRawPreview: true`, preserve deterministic text
and structured program rows for comparison/replay, but keep sidecar paths
null and never enter `rawPreviewCircuits`. It records
`format: cabol-direct-zkir-raw-preview`, `artifactKind:
cabol-experimental-raw-zkir-preview`, `rawPreviewEmitted`,
`rawPreviewCircuits`, the encoder-input filename, per-circuit
wire/instruction counts, `rawPreviewNonEmpty`, `rawPreviewByteLength`,
`rawPreviewDigest`, `digestAlgorithm`, `rawPreviewPath`, and
`rawPreviewProgramValidation`, top-level `rawPreviewProgramComplete`,
`rawPreviewProgram`, and `rawPreviewText` for ready circuits. The
structured `rawPreviewProgram` is the machine-readable companion to the
text preview: each row records the preview line number, source
instruction ID, wire opcode, normalized `previewOpcode`, input/output
wire IDs, `sourceInstructionRef`, payload summary, compact
`encoderPayload`, and an
`encoderPayloadDigest` / `encoderPayloadDigestAlgorithm` pair computed
from that payload. The digest is a local drift detector for the
experimental handoff; it is not an official Midnight ZKIR hash.
`rawPreviewProgramValidation` records whether a program was expected,
the expected instruction count, the emitted row count, required row-field
coverage, line-number alignment, encoder-payload presence, payload
summary presence, and `missingProgramFields` rows that identify
incomplete records by row index and instruction ID. The top-level
`rawPreviewProgramComplete` validation bit is true only when every ready
circuit has complete, line-aligned structured program rows with encoder
payloads and payload summaries.
Instruction lines in the preview text include summaries derived from
that same encoder-input payload, for example persistent-hash argument
wires and output wire, assignment target/type, and return type/expression
metadata. Its top-level `rawPreviewFiles` array lists the preview text
sidecar paths written for ready circuits. Ready circuits also carry
`rawPreviewMapPath`, `rawPreviewProgramPath`, and top-level
`rawPreviewMapFiles` / `rawPreviewProgramFiles` arrays. Each line-map
sidecar records the preview path, source direct-artifact names, line
count, and line mappings for headers, wire rows, instruction rows, and
any payload summary rendered for that instruction. Each program sidecar
contains the standalone structured `rawPreviewProgram` stream for that
circuit.
`rawPreviewValidation` records whether the preview output is ready for
comparison, how many circuits were validated, how many emitted preview
text, how many were blocked, and whether emitted preview text is
non-empty.
Circuits blocked before encoder input, or blocked by encoder-input
validation, keep `rawPreviewPath: null`, do not appear in
`rawPreviewCircuits`, and do not create
`direct-zkir/raw-preview/<circuit>.zkir.preview` or
`direct-zkir/raw-preview/<circuit>.zkir.preview.map.json` sidecars. A
skipped row with `blockedRawPreview` may still include local preview text
and `rawPreviewProgram` rows, but that text is diagnostic metadata rather
than an emitted raw-preview artifact.
This artifact is intentionally a preview boundary, not an official
Midnight ZKIR artifact. It keeps `officialZkir: false` and
`rawZkirEmitted: false`; downstream tools must not submit it or compare
it byte-for-byte against Compact-managed `.zkir` output as if the schema
were official.

`contract.direct-zkir-raw-encoder.json` is the structured raw-encoder
payload artifact. It is derived from the validated structured preview
program, not from the human preview text. Its purpose is to give the
future raw encoder a machine-facing handoff that is stricter than the
preview stream but still explicitly non-official. It records `format:
cabol-direct-zkir-raw-encoder`, `artifactKind:
cabol-experimental-raw-zkir-encoder`, `officialZkir: false`,
`rawZkirEmitted: false`, `rawEncoderEmitted`,
`rawEncoderValidation`, `rawEncoderFiles`, `rawEncoderCircuits`, and
per-circuit `rawEncoderProgram` rows. Skipped rows may additionally
carry `blockedRawEncoder` when a `blockedRawPreview` is available. A
blocked raw encoder is marked `blockedForRawEncoder: true`, keeps
`rawEncoderPath: null`, preserves the canonical program rows for
comparison/replay, and remains outside `rawEncoderCircuits` and
`rawEncoderFiles`.

Each raw-encoder row preserves the source preview line, instruction ID,
wire opcode, preview opcode, canonical `encoderOpcode`, input/output
wire IDs, `sourceInstructionRef`, payload summary, compact
`encoderPayload`, and the payload digest pair from the preview row. The
first
canonical opcode family uses names such as `encode.expr.reference`,
`encode.expr.persistent-hash`, `encode.expr.index-access`,
`encode.expr.function-call`, `encode.assign`, and `encode.return`.
The validation object records whether the source preview was ready,
whether the structured preview program was complete, expected and
emitted instruction counts, row completeness, supported encoder opcodes,
opcode-specific encoder payload completeness,
`missingEncoderFields`, `missingEncoderPayloadFields`, and
`unsupportedEncoderOpcodes`. Payload completeness is checked after
preview normalization, so a supported row such as
`encode.expr.persistent-hash` must still carry the hash type arguments
and argument wire IDs needed by a real emitter, and a blocked
`encode.expr.function-call` row must still carry its function name,
argument types, and argument wire IDs for replay and future promotion
analysis. Ready
circuits also
write `direct-zkir/raw-encoder/<circuit>.zkir.encoder.json` sidecars
containing the standalone `rawEncoderProgram`. Blocked rows never write
those sidecars, even when their local `rawEncoderProgram` is complete.

This is still not an official `.zkir` artifact. It is the first
machine-oriented encoder boundary after the preview program, so it can
be compared, replayed, and extended without implying that CABOL has
matched Midnight's private binary/text ZKIR schema.

`contract.direct-zkir-raw-text.json` is the raw text candidate artifact.
It is derived from `rawEncoderProgram` rows and emits a
deterministic text candidate for ready direct circuits. Ready circuits get
`direct-zkir/raw-text/<circuit>.zkir.candidate` sidecars and
`direct-zkir/raw-text/<circuit>.zkir.candidate.map.json` line-map
sidecars. The candidate sidecar header records `experimental=true`,
`official-zkir=false`, `raw-zkir-emitted=false`, and the source
raw-encoder artifact name. The body records one normalized instruction
line per encoder row, preserving the sequence number, canonical encoder
opcode, instruction ID, preview opcode, wire opcode, source preview
line, input/output wire IDs, and the payload summary. The map sidecar
uses `format: cabol-direct-zkir-raw-text-candidate-map` and maps each
	candidate line back to the raw-encoder row, source preview line, opcodes,
	wire IDs, payload summary, payload digest metadata, and the structured
	`encoderPayload` body.

The top-level raw-text artifact records `format:
cabol-direct-zkir-raw-text-candidate`, `artifactKind:
cabol-experimental-raw-zkir-text-candidate`, `officialZkir: false`,
`rawZkirEmitted: false`, `rawTextCandidateEmitted`,
`rawTextCandidateValidation`, `rawTextCandidateFiles`,
`rawTextCandidateMapFiles`, `rawTextCandidateCircuits`, and per-circuit
candidate text, line/byte counts, md5 digest metadata, source
raw-encoder validation, and source raw-encoder program rows. Its
validation checks that the raw encoder was ready, encoder rows were
complete, raw-encoder payloads were complete, text rows are present and
complete, text opcodes are supported, and the candidate text is
non-empty. It also carries `missingEncoderPayloadFields` through from
the source raw-encoder validation so downstream comparison tools can
distinguish a malformed encoder payload from a text rendering failure.
Skipped circuits with `blockedRawEncoder` rows also get
`blockedRawTextCandidate` diagnostics marked
`blockedForRawTextCandidate: true`. Those diagnostics preserve the
deterministic candidate text and source raw-encoder rows for inspection,
but `rawTextCandidatePath` and `rawTextCandidateMapPath` stay null, the
rows do not enter `rawTextCandidateCircuits`, and no raw-text candidate
or map sidecar is written for skipped proof-boundary circuits.
This is the closest current CABOL-owned text handoff before a real raw
emitter, but it is still not official Midnight ZKIR and still does not
set `rawZkirEmitted`.

`contract.direct-zkir-raw-artifact.json` is the experimental direct raw
artifact. It packages validated raw text candidates for ready direct
circuits into a final experimental direct raw-artifact path under
`direct-zkir/raw-artifact/<circuit>.zkir.experimental`, with companion
`direct-zkir/raw-artifact/<circuit>.zkir.experimental.map.json`
sidecars. The artifact records `format:
cabol-direct-zkir-raw-artifact`, `artifactKind:
cabol-experimental-direct-zkir-raw-artifact`, `officialZkir: false`,
`rawZkirEmitted: false`, `directRawArtifactEmitted`,
`directRawArtifactValidation`, `directRawArtifactFiles`,
`directRawArtifactMapFiles`, `directRawArtifactCircuits`, and
per-circuit source-candidate paths, byte/line counts, digest metadata,
the source raw-text-candidate map digest, source line mappings, public
input wire IDs, public input wire rows, ledger-read wire IDs,
ledger-read wire rows, ledger-write wire IDs, ledger-write wire rows,
host/witness callback argument wire IDs and rows, host/witness callback
return wire IDs and rows, witness-storage wire rows, return wire IDs,
return wire rows, source boundary artifact path, public
input boundary declaration rows, ledger-read boundary declaration rows,
ledger-write boundary declaration rows, boundary witness callback rows,
local proof input/output templates, return boundary metadata, and copied
artifact text. The
raw-preview, raw-encoder, and
raw-text-candidate stages propagate `publicInputWireIds`,
`publicInputWires`, `ledgerReadWireIds`, `ledgerReadWires`,
`ledgerWriteWireIds`, `ledgerWriteWires`,
`witnessCallbackArgumentWireIds`, `witnessCallbackArgumentWires`,
`witnessCallbackReturnWireIds`, `witnessCallbackReturnWires`,
`witnessStorageWires`, `returnWireIds`, and `returnWires` from the
normalized wire table; the final raw-artifact row plus map sidecar
preserve them. The final rows also copy
`publicInputBoundaries`, `ledgerReadBoundaries`, and
`ledgerWriteBoundaries` plus `witnessCallbacks`, `proofRequired`,
`proofSurface`, `proofArtifactPolicy`, `localProofInputs`, and
`localProofOutputs` from `contract.direct-zkir-boundary.json` and
synthesize `returnBoundary` from the same circuit boundary row, so
consumers can recover the wire-level handoff, the ABI declaration shape,
proof/runtime classification, and the phase-qualified proof-runner
templates from the final experimental artifact. They also copy boundary
`rejectionPoints`,
`rejectionPointCount`, `displayDiagnostics`, and
`displayDiagnosticCount`, so local proof failure reporting remains tied
to the final experimental handoff artifact. The comparison artifact and
manifest projections summarize the same final rows with
`rawArtifactPublicInputBoundaryCount`,
`rawArtifactLedgerReadBoundaryCount`,
`rawArtifactLedgerWriteBoundaryCount`,
`rawArtifactWitnessCallbackCount`,
`rawArtifactWitnessCallbackArgumentWireCount`,
`rawArtifactWitnessCallbackReturnWireCount`,
`rawArtifactWitnessStorageWireCount`, and
`rawArtifactLocalProofEntryArgumentCount`,
`rawArtifactLocalProofLedgerSnapshotCount`,
`rawArtifactLocalProofWitnessReturnCount`,
`rawArtifactLocalProofLedgerWriteCount`, plus
`rawArtifactLocalProofReturnValuePresentCount` for aggregate summaries
or `rawArtifactLocalProofReturnValuePresent` for per-circuit rows, and
`rawArtifactReturnBoundaryPresentCount`. The wire rows retain
source/Compact names, storage role, type, and expression metadata when
available. Per-row
validation reports `directRawArtifactBoundaryMetadataPresent` and
requires wire IDs, wire rows, public input, ledger-read, and ledger-write
boundary declarations, witness callback boundary rows, witness callback
wire-group fields, witness storage wire rows, and return boundary
metadata before setting
`readyForDirectRawArtifact`, so
a future direct proof runner can consume the final handoff without
reopening earlier intermediate artifacts only to discover boundary
wires or ABI declarations. The per-circuit rows and the final
raw-artifact map
sidecars also carry `directRawArtifactPayloadDigestExpectedCount`,
`directRawArtifactPayloadDigestCount`,
`directRawArtifactPayloadDigestsComplete`, and
`directRawArtifactPayloadDigestSequence`, derived from instruction line
mappings' `encoderPayloadDigest` fields. The top-level
`directRawArtifactValidation` aggregates those same counts across
circuits with `directRawArtifactPayloadDigestExpectedCount`,
`directRawArtifactPayloadDigestCount`,
`directRawArtifactPayloadDigestCompleteCircuitCount`, and
`directRawArtifactPayloadDigestsComplete`. It also aggregates
`directRawArtifactPayloadDigestPayloadMatchCircuitCount` and
`directRawArtifactPayloadDigestsMatchPayloads`, proving whether each
carried `encoderPayloadDigest` still matches the carried
`encoderPayload` body. The top-level validation also records aggregate
boundary/source-reference readiness with
`directRawArtifactBoundaryMetadataCompleteCircuitCount`,
`directRawArtifactBoundaryMetadataPresent`,
`directRawArtifactSourceInstructionRefCount`,
`directRawArtifactWireProgramSourceInstructionRefCount`,
`directRawArtifactSourceInstructionRefCompleteCircuitCount`,
`directRawArtifactWireProgramSourceInstructionRefCompleteCircuitCount`,
`directRawArtifactSourceInstructionRefsComplete`,
`directRawArtifactSourceInstructionRefWireMatchCircuitCount`, and
`directRawArtifactSourceInstructionRefsMatchWireProgram`. Per-row
validation requires the source raw text candidate to be ready, the
copied artifact text to be
non-empty, the copied artifact digest to match the source candidate
digest, the source candidate map sidecar to be present, and the source
candidate map to carry complete line mappings for every nonblank line in
the final artifact text. The validation records the computed artifact
line count, the source line-mapping count, and
`sourceRawTextCandidateLineMappingsCoverArtifact`; incomplete maps block
`readyForDirectRawArtifact`. It also checks that every mapping row has
`line` and `kind`, that the row kinds match the candidate text layout
(`header`, `source-raw-encoder`, `contract`, `circuit`, `instruction`,
`circuit-close`), and that instruction rows carry the required
	sequence, source-preview line, instruction ID, opcodes, input/output
	wire IDs, complete `sourceInstructionRef` metadata, payload summary,
	payload digest, payload digest algorithm, and the structured
	`encoderPayload` object. A complete
`sourceInstructionRef` includes `sourceArtifact`,
`sourceInstructionId`, `sourceInstructionDigest`, and
`sourceInstructionDigestAlgorithm`.
Those checks are reported as
`sourceRawTextCandidateLineMappingFieldsComplete`,
`sourceRawTextCandidateLineMappingKindsComplete`,
`sourceRawTextCandidateInstructionMappingsComplete`,
`sourceRawTextCandidateSourceInstructionRefsComplete`, and detailed
	missing/mismatched row arrays. Missing source-instruction refs, payload
	digest rows, payload objects, or payload objects whose recomputed md5
	digest does not match `encoderPayloadDigest`, now also block
	`readyForDirectRawArtifact` through the corresponding validation
	booleans. Generated raw-artifact rows must also compare the
	candidate-map `sourceInstructionRef` fingerprint
sequence with the current wire-program `sourceInstruction` fingerprint
sequence; stale or mismatched refs keep `readyForDirectRawArtifact:
false` and are reported through
`wireProgramSourceInstructionRefsRequired`,
`wireProgramSourceInstructionRefsComplete`,
`sourceRawTextCandidateSourceInstructionRefCount`,
`wireProgramSourceInstructionRefCount`,
`sourceRawTextCandidateSourceInstructionRefsMatchWireProgram`, and the
two fingerprint-sequence fields in `directRawArtifactValidation`.
Generated raw-artifact rows must also compare the candidate-map payload
digest sequence with the source raw-encoder program's payload digest
sequence; stale or mismatched payload rows keep
`readyForDirectRawArtifact: false` and are reported through
`rawEncoderPayloadDigestsRequired`, `rawEncoderPayloadDigestsComplete`,
`rawEncoderPayloadDigestCount`,
`sourceRawTextCandidatePayloadDigestsMatchRawEncoder`, and
`rawEncoderPayloadDigestSequence`.
The final raw-artifact map
sidecar carries those line mappings forward under `lineMappings` with
`lineMappingCount` plus the compact payload-digest sequence, so the final
experimental handoff remains traceable to raw-encoder rows and source
preview lines instead of becoming a digest-only package. This gives
downstream direct-emitter experiments one stable final handoff path
without pretending the bytes are official Midnight ZKIR.
Skipped circuits with `blockedRawTextCandidate` rows also get
`blockedDirectRawArtifact` diagnostics marked
`blockedForDirectRawArtifact: true`. The diagnostic copies the candidate
text into the final raw-artifact shape and derives the source candidate
line map in memory (`sourceRawTextCandidateMapSource:
derived-blocked-row`) so comparison/replay can inspect the same final
handoff structure. It still keeps `directRawArtifactPath` and
`directRawArtifactMapPath` null, does not enter
`directRawArtifactCircuits`, and writes no raw-artifact or raw-artifact
map sidecar for skipped proof-boundary circuits.

`contract.direct-zkir-comparison.json` is the direct-ZKIR comparison
artifact and reference-comparison handoff. It ties the direct
plan/boundary/draft/wire-program/encoder-input/raw-preview/raw-encoder/
raw-text-candidate/raw-artifact family for each circuit to the managed Compact
reference artifacts produced by the current Compact-backed pipeline. The
artifact records
`format: cabol-direct-zkir-comparison`, `rawZkirEmitted: false`, the
plan/boundary/draft/wire-program/encoder-input/raw-preview/raw-encoder/
raw-text-candidate/raw-artifact filenames, the Compact-managed backend
mode, the Compact toolchain state, eligible and skipped circuits,
per-circuit draft
readiness, per-circuit wire-program readiness, per-circuit raw-preview,
raw-encoder, raw-encoder payload, raw-text-candidate, and raw-artifact
readiness, direct plan operation/expression counts, direct boundary
metadata, direct wire-program validation, direct
encoder-input payloads, direct raw-preview, raw-encoder,
raw-text-candidate, and raw-artifact payloads,
top-level
`rawPreviewFiles`, `rawPreviewMapFiles`, `rawPreviewProgramFiles`,
`rawEncoderFiles`, `rawTextCandidateFiles`, and
`rawTextCandidateMapFiles`, `rawArtifactFiles`, and
`rawArtifactMapFiles`, per-circuit
`directRawPreviewSidecar`, `directRawPreviewMapSidecar`,
`directRawPreviewProgramSidecar`, `directRawEncoderSidecar`, and
`directRawTextCandidateSidecar` plus
`directRawTextCandidateMapSidecar`, `directRawArtifactSidecar`, and
`directRawArtifactMapSidecar` status for ready direct sidecars, and
sidecar integrity fields (`rawPreviewExpectedDigest`,
`rawPreviewSidecarDigest`, `rawPreviewSidecarMatchesDigest`,
`rawPreviewMapExpectedDigest`, `rawPreviewMapSidecarDigest`,
`rawPreviewMapSidecarMatchesDigest`,
`rawPreviewProgramExpectedDigest`, `rawPreviewProgramSidecarDigest`,
`rawPreviewProgramSidecarMatchesDigest`, `rawEncoderExpectedDigest`,
`rawEncoderSidecarDigest`, `rawEncoderSidecarMatchesDigest`,
`rawTextCandidateExpectedDigest`, `rawTextCandidateSidecarDigest`,
`rawTextCandidateSidecarMatchesDigest`,
`rawTextCandidateMapExpectedDigest`, `rawTextCandidateMapSidecarDigest`,
`rawTextCandidateMapSidecarMatchesDigest`, `rawArtifactExpectedDigest`,
`rawArtifactSidecarDigest`, `rawArtifactSidecarMatchesDigest`,
`rawArtifactMapExpectedDigest`, `rawArtifactMapSidecarDigest`,
`rawArtifactMapSidecarMatchesDigest`,
`rawArtifactRejectionPointCount`,
`rawArtifactDisplayDiagnosticCount`, and
`directSidecarsMatchDigests`). It also validates the per-instruction
payload digest chain carried by the raw-preview program rows, raw-encoder
rows, raw-text candidate source rows, and final raw-artifact instruction
mappings. Per circuit this appears as
`rawPreviewPayloadDigestExpectedCount`, `rawPreviewPayloadDigestCount`,
`rawPreviewPayloadDigestsComplete`, `rawPreviewPayloadDigestSequence`,
`rawEncoderPayloadDigestExpectedCount`, `rawEncoderPayloadDigestCount`,
`rawEncoderPayloadDigestsComplete`, `rawEncoderPayloadDigestSequence`,
`rawTextCandidatePayloadDigestExpectedCount`,
`rawTextCandidatePayloadDigestCount`,
`rawTextCandidatePayloadDigestsComplete`,
`rawTextCandidatePayloadDigestSequence`,
`rawArtifactPayloadDigestExpectedCount`, `rawArtifactPayloadDigestCount`,
`rawArtifactPayloadDigestsComplete`, `rawArtifactPayloadDigestSequence`,
`rawPreviewPayloadDigestsMatchPayloads`,
`rawEncoderPayloadDigestsMatchPayloads`,
`rawTextCandidatePayloadDigestsMatchPayloads`,
`rawArtifactPayloadDigestsMatchPayloads`,
`directPayloadDigestsComplete`, `directPayloadDigestsMatch`,
`directPayloadDigestsMatchPayloads`, and `directPayloadDigestIntegrity`.
The raw-preview and raw-encoder rows carry structured `encoderPayload`
objects, and the raw-text and raw-artifact line mappings now preserve
those bodies as well, so comparison recomputes md5 digests from payload
objects across the full direct handoff chain and requires them to match
`encoderPayloadDigest`. The compact manifest comparison summary also
projects the stage-level payload-body booleans and the comparison summary
counts them as `rawPreviewPayloadDigestPayloadMatchCount`,
`rawEncoderPayloadDigestPayloadMatchCount`,
`rawTextCandidatePayloadDigestPayloadMatchCount`, and
`rawArtifactPayloadDigestPayloadMatchCount`. The
same comparison row also checks the
source-instruction reference fingerprints carried by those rows and
recomputes the authoritative expected fingerprints from the wire-program
artifact's full `sourceInstruction` objects:
`wireProgramSourceInstructionRefExpectedCount`,
`wireProgramSourceInstructionRefCount`,
`wireProgramSourceInstructionRefsComplete`,
`wireProgramSourceInstructionRefSequence`,
`rawPreviewSourceInstructionRefExpectedCount`,
`rawPreviewSourceInstructionRefCount`,
`rawPreviewSourceInstructionRefsComplete`,
`rawPreviewSourceInstructionRefSequence`,
`rawEncoderSourceInstructionRefExpectedCount`,
`rawEncoderSourceInstructionRefCount`,
`rawEncoderSourceInstructionRefsComplete`,
`rawEncoderSourceInstructionRefSequence`,
`rawTextCandidateSourceInstructionRefExpectedCount`,
`rawTextCandidateSourceInstructionRefCount`,
`rawTextCandidateSourceInstructionRefsComplete`,
`rawTextCandidateSourceInstructionRefSequence`,
`rawArtifactSourceInstructionRefExpectedCount`,
`rawArtifactSourceInstructionRefCount`,
`rawArtifactSourceInstructionRefsComplete`,
`rawArtifactSourceInstructionRefSequence`,
`directSourceInstructionRefsComplete`,
`directSourceInstructionRefsMatch`,
`directSourceInstructionRefsMatchWireProgram`, and
`directSourceInstructionRefIntegrity`. Per-circuit rows also identify the
comparison surface (`comparisonKind`, `directArtifactKind`,
`managedReferenceKind`, `requiredForProof`,
`byteComparisonAvailable`, and `runtimeComparisonAvailable`). When a
proof-reference row has both a direct raw artifact sidecar and a
Compact-managed text `.zkir` reference, it records
`directRawArtifactDigestForComparison`,
`managedTextZkirDigestForComparison`, and
`directRawArtifactMatchesManagedTextZkir`. The row-level
`comparisonResult` then distinguishes `byte-match`, `byte-mismatch`,
`byte-comparison-unavailable`, `runtime-reference-ready`,
`runtime-reference-unavailable`, and `skipped-ineligible`.
The top-level `comparisonSummary` counts eligible/skipped circuits,
available byte comparisons, byte matches, byte mismatches, and runtime
reference readiness. Backend output should report true direct-sidecar
matches after the preview, preview map, preview program, raw-encoder,
candidate, candidate map, raw-artifact, and raw-artifact map sidecars
are written. The primary manifest's `directZkirRawArtifactFileStatus`
rows are the manifest-only check for the final experimental handoff:
they record artifact/map disk status, generated-content digest,
disk-vs-generated digest match, `sourceBoundary`,
`rawArtifactBoundaryMetadataPresent`,
`rawArtifactProofRequired`, `rawArtifactProofSurface`,
`rawArtifactProofArtifactPolicy`,
`rawArtifactPublicInputBoundaryCount`, and
`rawArtifactLocalProofEntryArgumentCount`,
`rawArtifactLocalProofLedgerSnapshotCount`,
`rawArtifactLocalProofWitnessReturnCount`,
`rawArtifactLocalProofLedgerWriteCount`,
`rawArtifactLocalProofReturnValuePresent`, and
`rawArtifactReturnBoundaryPresent`, plus
`rawArtifactRejectionPointCount` and
`rawArtifactDisplayDiagnosticCount`. They also echo the final
raw-artifact payload/source-reference gates as
`rawArtifactPayloadDigestCount`,
`rawArtifactPayloadDigestsComplete`,
`rawArtifactPayloadDigestsMatchPayloads`,
`rawArtifactPayloadDigestsMatchRawEncoder`,
`rawArtifactSourceInstructionRefCount`,
`rawArtifactWireProgramSourceInstructionRefCount`,
`rawArtifactSourceInstructionRefsComplete`,
`rawArtifactWireProgramSourceInstructionRefsComplete`, and
`rawArtifactSourceInstructionRefsMatchWireProgram`, before a consumer
needs to reopen the full raw-artifact or comparison JSON.
LSP-style in-memory previews may report `present: false` and false
matches because they do not write sidecars to disk; those rows stop at
`blocked-by-direct-sidecar-integrity` rather than advancing to managed
reference comparison. The same comparison rows record expected managed
reference paths with
`present`, `byteLength`, `nonEmpty`, `contentDigest`, and
`digestAlgorithm` fields.
The primary manifest also carries a compact
`directZkirHandoffStatus` object with `format:
cabol-direct-zkir-handoff-manifest-summary`. It points at the current
final direct handoff artifact, `contract.direct-zkir-raw-artifact.json`,
and records `stage: experimental-raw-artifact`, `officialZkir: false`,
`rawZkirEmitted: false`, and `managedReferenceRequiredForHandoff:
false`. Its `status` answers only whether CABOL's experimental direct
artifact chain is ready: `no-direct-eligible-circuits`,
`blocked-before-experimental-handoff`, `partial-experimental-handoff`,
or `ready-for-experimental-handoff`. It also records per-stage ready
counts, including `rawArtifactBoundaryMetadataReadyCircuitCount`,
`handoffReadyCircuits`, `handoffBlockedCircuits`, and condensed
per-circuit rows with `directReadyForHandoff`, `handoffBlockState`,
stage readiness booleans, `rawArtifactBoundaryMetadataPresent`,
`rawArtifactPublicInputBoundaryCount`,
`rawArtifactLocalProofEntryArgumentCount`,
`rawArtifactLocalProofLedgerSnapshotCount`,
`rawArtifactLocalProofWitnessReturnCount`,
`rawArtifactLocalProofLedgerWriteCount`,
`rawArtifactLocalProofReturnValuePresent`,
`rawArtifactReturnBoundaryPresent`, `rawArtifactRejectionPointCount`,
`rawArtifactDisplayDiagnosticCount`, sidecar digest integrity, and
payload digest plus source-instruction reference integrity. It also
counts the stage-specific payload-body digest checks as
`rawPreviewPayloadDigestPayloadMatchReadyCircuitCount`,
`rawEncoderPayloadDigestPayloadMatchReadyCircuitCount`,
`rawTextCandidatePayloadDigestPayloadMatchReadyCircuitCount`, and
`rawArtifactPayloadDigestPayloadMatchReadyCircuitCount`. It also mirrors
the final raw-artifact top-level validation aggregates as
`rawArtifactStatus`, `directRawArtifactEmitted`,
`directRawArtifactReadyForHandoff`,
`directRawArtifactPayloadDigestCount`,
`directRawArtifactPayloadDigestsComplete`,
`directRawArtifactPayloadDigestsMatchRawEncoder`,
`directRawArtifactSourceInstructionRefCount`,
`directRawArtifactWireProgramSourceInstructionRefCount`,
`directRawArtifactSourceInstructionRefsComplete`, and
`directRawArtifactSourceInstructionRefsMatchWireProgram`, so
manifest-only consumers can verify the final handoff gates without
loading `contract.direct-zkir-raw-artifact.json`. This summary is
intentionally separate from
`directZkirComparisonStatus`: a pure circuit may be ready for the
experimental raw-artifact handoff while comparison remains
`waiting-for-managed-runtime-reference`, because runtime/reference
availability is not required to package CABOL's direct handoff artifact.
Skipped comparison rows also report
`blockedRawTextCandidateAvailable` and carry the skipped row's
`directRawTextCandidate` payload when the raw-text layer could render a
blocked raw encoder without emitting sidecars.
They also report `blockedDirectRawArtifactAvailable` and carry
`directRawArtifact` when the final raw-artifact layer could package that
blocked raw-text candidate without emitting sidecars.
Proof-requiring circuits use `referenceKind: proof-zkir` and
track `zkir/<circuit>.zkir`, `zkir/<circuit>.bzkir`, and the associated
prover/verifier keys. A proof reference is `available: true` only when
all four proof artifacts are present and non-empty; missing keys keep
byte comparison in a waiting state even if the text and binary ZKIR
files exist. Non-proof runtime references use
`referenceKind: pure-runtime` for pure circuits and
`referenceKind: impure-witness-runtime` for witness-only ordinary
circuits. Both track the generated runtime artifacts
`compiler/contract-info.json`, `contract/index.js`,
`contract/index.d.ts`, and `contract/index.js.map` instead of waiting
for per-circuit proof artifacts that Compact does not need for
non-ledger runtime exposure. The digest fields let property replay,
direct-emitter experiments, and CI compare the exact managed reference
bytes that were available when the CABOL plan/draft was produced; they
do not make the current `rawZkirEmitted: false` artifact an official
ZKIR emitter. Normal compilation, batch, and watch-triggered batch runs
can point this lookup at an external root with
`--midnight-managed-reference-root DIR`; such roots are explicit
comparison inputs but remain release-ineligible until a later audited
attestation contract proves their independence and selected toolchain
provenance.
For runtime rows, `runtimeComparisonAvailable` means the direct
experimental artifact family and the Compact-managed runtime references
are both present and internally digest-checked; it is not a byte equality
claim because the managed artifact is JavaScript runtime output rather
than text ZKIR. For proof-reference rows, `byteComparisonAvailable`
means CABOL can compare the experimental direct raw artifact bytes
against the managed text `.zkir` bytes and report
`directRawArtifactMatchesManagedTextZkir` plus `comparisonResult`.
`ready-for-byte-comparison` means the comparison can be performed; it is
not by itself an equality claim. Consumers should read
`comparisonResult` or the `comparisonSummary` match/mismatch counts for
the actual outcome.
Its top-level status is `no-direct-eligible-circuits`,
`waiting-for-managed-runtime-reference`,
`waiting-for-managed-zkir-reference`, `blocked-by-draft-readiness`,
`blocked-by-wire-unsupported-opcodes`,
`blocked-by-wire-unresolved-references`,
`blocked-by-wire-unsupported-opcodes-and-unresolved-references`,
`blocked-by-wire-validation`, `blocked-by-raw-preview-readiness`,
`blocked-by-raw-encoder-readiness`,
`blocked-by-raw-text-candidate-readiness`,
`blocked-by-direct-raw-artifact-readiness`,
`blocked-by-direct-sidecar-integrity`,
`blocked-by-direct-payload-digest-integrity`,
`blocked-by-direct-source-instruction-ref-integrity`,
`ready-for-runtime-comparison`, or
`ready-for-byte-comparison`.
Missing managed references for direct-eligible circuits are not
compile failures: before the Compact toolchain is invoked, CABOL has the
direct plan/draft/wire program/raw preview/raw encoder/raw text candidate
but no generated runtime reference to compare against. After a
successful Compact compile, and only if the wire program reports
`readyForEncoder: true`, the raw-preview row reports
`readyForRawPreview: true`, the raw-encoder row reports
`readyForRawEncoder: true`, and the raw-text row reports
`readyForRawTextCandidate: true`, the raw-artifact row reports
`readyForDirectRawArtifact: true`, and `directSidecarsMatchDigests` is
true, `directPayloadDigestIntegrity` is true,
`directSourceInstructionRefsMatchWireProgram` is true, and
`directSourceInstructionRefIntegrity` is true, the comparison moves to
`ready-for-runtime-comparison`; proof-byte comparison remains reserved for
circuits that actually produce managed `.zkir` / `.bzkir` proof
artifacts.

The manifest also includes a versioned `abi` object derived from the
lowered Midnight IR. It lists exported entry circuits with public
arguments and return types, observed witness callbacks with argument and
return types, and declared storage items. Every ABI item records the
source name, Compact name, storage class where applicable, Compact type,
PIC/USAGE spelling when present, and `exactByteLength` for fixed
`Bytes<N>` values. ABI version 3 also records `boundaryKind`,
`byteLengthPolicy`, `minimumInteger`, and `fieldPayloadRequired` so
adapters can enforce the same checked boundary contract as the compiler:
ordinary `PIC X(N)` bytes are max-width, `OCTET-VECTOR` bytes are
exact-width, and `Uint<N>` values are unsigned with minimum `0`. Scalar
`Field` boundaries additionally carry `fieldPayloadKind:
"scalar-field"`, `fieldPayloadShape: "decimal-integer-string"`,
`fieldRangePolicy: "compact-v1-scalar-field"`, `fieldMinimumInteger:
"0"`, `fieldMaximumInteger`, and `fieldModulus`; raw data-shaped Field
slots use `fieldPayloadKind: "raw-data"` and do not carry scalar range
semantics. Non-byte values use `null` for `exactByteLength` and
`byteLengthPolicy`. `MAP-OF`
declarations also include `mapBoundary` metadata for their key and value
domains, so a `MAP-OF BYTESTRING TO INTEGER` exposes an exact
`Bytes<32>` key domain and unsigned `Uint<64>` value domain without
requiring downstream tools to reinterpret CABOL map declarations.
This metadata is intentionally redundant with the IR: downstream local
input adapters, proof runners, property replay, and a later raw-ZKIR
emitter can enforce boundary checks such as `MIDNIGHT-SIZE-001` without
re-parsing Compact or guessing whether a value is a fixed byte vector,
ordinary bytes, field scalar, map, witness return, or public argument.

Editor tooling uses a lighter in-memory path. The LSP command
`cabol.compileToMidnight` parses and lowers a `MIDNIGHT-ZKIR-V1`
document, then returns rendered Compact, Midnight IR JSON, the
standalone Midnight ABI JSON, `midnightPreviewSummary`, proof plan JSON,
direct plan,
proof-boundary JSON, draft instruction JSON, wire-program JSON,
encoder-input JSON, typed official-direct emitter model JSON, typed
official-direct emitter map JSON,
raw-preview JSON, in-memory raw-preview map sidecars as path/content
pairs plus in-memory raw-preview program sidecars as path/content pairs,
raw-encoder JSON and sidecars, raw-text-candidate JSON and text/map
sidecars, direct raw-artifact JSON and artifact/map sidecars,
direct-ZKIR comparison JSON, and diagnostics without invoking Compact
and without writing
`zkir/` or `keys/` artifacts. The success and error response objects
both include the same ABI and direct-ZKIR keys, including `midnightAbi`,
`midnightPreviewSummary`, `proofPlan`, `directZkirBoundary`,
`directZkirOfficialEmitter`, and `directZkirOfficialEmitterMap`, so
editor clients can preserve a stable schema while reporting parse or
target errors. The preview summary is a compact
`cabol-lsp-midnight-preview-summary` JSON string. It records backend
readiness, ABI/proof-plan excerpts, direct-ZKIR eligibility, diagnostics
and direct-comparison machine diagnostic counts/rows, preview sidecar
paths/counts, redaction policy, and explicit
`filesystemArtifactsWritten: false`, `officialToolchainInvoked: false`,
`officialZkir: false`, and `rawZkirEmitted: false` status. Its
`officialArtifacts` object names the canonical artifact slots and paths
an editor should display, including ABI, manifest, diagnostics, proof
index, proof-runner replay, raw sidecar directories, and the future
official proof artifact directory; it is not evidence that those
artifacts were written in LSP preview mode. The ABI returned by the LSP
carries the same `contractInterface`, `inputAdapterContract`,
`declarationAbi`, and `proofPlan` payload as
`contract.midnight-abi.json`; the proof plan returned by the LSP carries
the same `localProofInputs` / `localProofOutputs` templates as the
filesystem manifest. The direct plan, boundary, draft,
wire program, encoder input, official emitter model/map, raw preview,
raw-preview maps/programs, raw encoder, raw-text candidate text/maps,
raw-artifact files/maps, and comparison returned by the LSP are the same
JSON shapes as
`contract.direct-zkir-plan.json`, `contract.direct-zkir-boundary.json`,
`contract.direct-zkir-draft.json`,
`contract.direct-zkir-wire-program.json`,
`contract.direct-zkir-encoder-input.json`,
`contract.direct-zkir-official-emitter.json`,
`contract.direct-zkir-official-emitter.map.json`, and
`contract.direct-zkir-raw-preview.json`, the
`direct-zkir/raw-preview/*.zkir.preview.map.json` and
`direct-zkir/raw-preview/*.zkir.preview.program.json` sidecars,
`contract.direct-zkir-raw-encoder.json`,
`contract.direct-zkir-raw-text.json`,
`direct-zkir/raw-text/*.zkir.candidate` text sidecars,
`direct-zkir/raw-text/*.zkir.candidate.map.json` sidecars,
`contract.direct-zkir-raw-artifact.json`,
`direct-zkir/raw-artifact/*.zkir.experimental` sidecars,
`direct-zkir/raw-artifact/*.zkir.experimental.map.json` sidecars, and
`contract.direct-zkir-comparison.json`; they still record
`rawZkirEmitted: false` and must not be treated as official `.zkir`
artifacts. The raw-preview payload emits deterministic preview text only
for encoder-ready direct circuits. In the LSP path, direct sidecar
statuses are marked as `source: "in-memory"` and their digests are
checked against the generated sidecar contents instead of probing the
filesystem. The comparison payload therefore advances past direct
sidecar integrity. The in-memory comparison payload now carries
top-level `machineDiagnostics` / `machineDiagnosticCount` parity with
filesystem-written `contract.direct-zkir-comparison.json`, and
`midnightPreviewSummary.comparisonDiagnostics` projects those rows for
editor clients. It then uses `waiting-for-managed-runtime-reference` for
pure direct-eligible circuits, or `waiting-for-managed-zkir-reference`
for proof-required circuits, until a filesystem/toolchain compile
produces the Compact-managed references. The existing
`cabol.compileToUplc` command remains Cardano-only and returns a target
error for Midnight documents, so editor previews cannot accidentally run
the CABOL source through the Cardano UPLC pipeline.

CABOL locates the Compact toolchain in this order:

1. explicit backend parameters, used by tests and embedding callers;
2. `CABOL_MIDNIGHT_COMPACT`, interpreted as a `compact`-style command
   that accepts `compile <compact-file> <output-dir>`;
3. `CABOL_MIDNIGHT_COMPACTC`, interpreted as a `compactc`-style command
   that accepts `<compact-file> <output-dir>`;
4. `compact` on `PATH`;
5. `compactc` on `PATH`.

`CABOL_MIDNIGHT_SKIP_COMPACT=1` skips toolchain invocation before any
configured command is considered. Default tests may use explicit fake
tool paths to exercise the success manifest without requiring the real
Midnight toolchain on the developer machine.
After a successful run passes CABOL's artifact verification, the same
configured command is probed for ledger/runtime version metadata and the
results are written under `toolchain.versionProbes`.

## First Golden Contract

The first Midnight golden is a privacy-preserving bulletin board under
`test/golden/midnight/privacy_bulletin_board/`. It pins the CABOL
source, rendered Midnight IR JSON, and rendered Compact source without
requiring the external Compact toolchain. It includes:

- public board status;
- public current message;
- public author key commitment;
- private local secret key witness;
- `POST-MESSAGE` entry point;
- `CLEAR-MESSAGE` entry point;
- `PERSISTENT-HASH` intrinsic;
- `MOVE ... WITH DISCLOSURE` ledger writes;
- structured rejection codes.

Sketch:

The sketch uses `OCTET-VECTOR LENGTH N` where that improves readability.
That source form desugars to the canonical PIC/USAGE record
`PIC X(N) USAGE IS OCTET-VECTOR`; it is not a field-element declaration.
The equivalent explicit PIC form may be used in type-focused examples.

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

       END CONTRACT PRIVACY-BULLETIN-BOARD.
```

The golden is a Compact-backed reference artifact for later direct-ZKIR
work; it is not itself a raw-ZKIR golden.

Open follow-up for a production bulletin board: add a nonce or
domain-separated user salt if unlinkability between boards or epochs is
required. The minimal golden above proves target mechanics, not a full
privacy product.

## Pure-Circuit Golden

`test/golden/midnight/pure_hash_commitment/` pins a smaller
Compact-backed reference for direct-ZKIR research. Unlike the bulletin
board, it has no ledger storage, witness callback, disclosure write, or
constructor state. It covers:

- `MIDNIGHT-ZKIR-V1` target dispatch;
- public `OCTET-VECTOR LENGTH 32` entry-point argument lowering;
- `FUNCTION PERSISTENT-HASH(...)` over fixed byte-vector inputs;
- local byte-vector assignment;
- typed `GOBACK RETURNING` with a `Bytes<32>` circuit return.

This fixture is the first direct comparison target for a later raw-ZKIR
emitter because its circuit behavior is deterministic and does not
depend on ledger state encoding or Compact-managed witness plumbing. The
generated Compact source marks this circuit as `export pure circuit`,
while ledger/witness/disclosure circuits remain plain `export circuit`.
The direct-ZKIR handoff is intentionally broader than Compact purity:
read-only ledger circuits can be represented when ledger reads are
recorded as public boundary inputs, and simple disclosed ledger-write
circuits can be represented when writes are recorded as public boundary
outputs, but this fixture avoids ledger state so it remains the smallest
raw-ZKIR comparison case. Its artifact
manifest now marks the `commit` circuit as eligible under
`directZkirEligibility`, while still reporting
`directEmitterAvailable: false`. The companion direct-ZKIR artifacts
record the `commit` circuit's public `passing_secret` input,
`domain_separator` constant,
`persistentHash<[Bytes<10>, Bytes<32>]>` assignment to `derived_key`,
the corresponding structured `persistent-hash` expression node,
deterministic wire IDs, a ready internal wire program, and the
`Bytes<32>` return operation.

## Implementation Stages

1. **Target directive**

   Add `COMPILER-TARGET` parsing, AST storage, pretty-printing, and
   required-target validation. Migrate the full corpus to
   `CARDANO-UPLC-V3`.

2. **Midnight syntax**

   Add parser and AST support for ledger/witness sections, entry points,
   disclosure movement, `DISCLOSE` alias, `EXIT-CIRCUIT`, bare
   `GOBACK` / `GO-BACK`, simple paragraph `PERFORM`, structured reject
   codes, `OCTET-VECTOR`, `ZK-FIELD-ELEMENT`, and `COMPUTATIONAL-X`.

3. **Midnight IR**

   Lower valid Midnight programs into the CABOL-owned IR and emit JSON.

4. **Privacy-flow validation**

   Implement private-taint tracking, disclosure checking, local-only
   diagnostic restrictions, private-control-flow checks for public
   ledger writes, and fixed-width size errors.

5. **Compact generation**

   Generate readable Compact-compatible source from the IR and compare
   small examples against hand-written Compact shapes. The bulletin-board
   golden now pins the rendered IR and Compact output byte-for-byte.

6. **Toolchain integration**

   Invoke a configured `compact` / `compactc` command or discover
   `compact` / `compactc` on `PATH` when available. Emit ZKIR and keys.
   Skip gracefully in default tests when tooling is missing, and use
   fake explicit tools in tests to verify the success manifest shape.

7. **Direct ZKIR research**

   Build on the existing `directZkirEligibility` manifest analysis.
   The first emitter spike should accept circuits marked eligible for
   the current deterministic direct-emitter scope: pure public-input
   circuits, read-only ledger circuits whose ledger reads are explicit
   public proof-boundary inputs, simple disclosed ledger assignments,
   and disclosed ledger map inserts whose writes are explicit public
   proof-boundary outputs. Compare the raw-ZKIR behavior against the
   Compact-backed pure hash commitment golden first, then against
   read-only, disclosed-write, and disclosed-map ledger fixtures.
   Non-disclosed ledger map writes, non-ledger/invalid disclosure
   transitions, witness callbacks, and witness storage remain on the
   Compact-managed path until their ABI and proof-runner conventions are
   specified. Blocked witness circuits should still preserve callback
   argument wires, callback return wires, witness-storage wires, and
   boundary `witnessCallbacks` so the eventual proof runner has explicit
   private-input shape metadata.

## Test Plan

Parser and validation tests:

- missing `COMPILER-TARGET` fails;
- unknown target fails with canonical spelling suggestions;
- all existing corpus files declare `CARDANO-UPLC-V3`;
- Midnight-only constructs fail under `CARDANO-UPLC-V3`;
- Cardano-only constructs fail under `MIDNIGHT-ZKIR-V1` with stable
  target diagnostics, including `MIDNIGHT-TARGET-001` for `VALIDATE`,
  Cardano `ASSERT`, legacy Cardano `REJECT`, and
  `INSPECT ... FOR ANY ASSET`;
- `OCTET-VECTOR` and `ZK-FIELD-ELEMENT` desugar correctly;
- overwide literals fail with size diagnostics.

Backend tests:

- minimal Midnight contract lowers to Midnight IR;
- bulletin board lowers to Midnight IR and generated Compact;
- `FUNCTION PERSISTENT-HASH(...)` is accepted everywhere an expression
  is accepted, including procedure `MOVE` sources and property
  expectations;
- source-level cryptographic intrinsics cover both exact byte-vector
  result widths, such as `FUNCTION BLAKE2B-224(...)` assigned to
  `OCTET-VECTOR LENGTH 28`, and Boolean verifier conditions such as
  `IF NOT FUNCTION VERIFY-ED25519(PK, MSG, SIG) ...`, with both forms
  reaching the experimental direct raw-artifact handoff when the circuit
  is otherwise pure and deterministic;
- source-level `EVALUATE MATCHING` over public `USAGE DATA` reaches the
  experimental direct raw-artifact handoff for pure circuits, including
  target-typed `data_constr_field_bytes(...)` extraction into fixed
  `Bytes<N>` storage;
- source-level ordinary `EVALUATE` over public scalar values reaches the
  experimental direct raw-artifact handoff for pure circuits, including
  literal `WHEN`, `WHEN ... THRU ...` range, comparison `WHEN`, and
  `WHEN OTHER` branches represented as branch operations and
  precedence-aware `binary-op` expression rows;
- ordinary public `EVALUATE` branch trees whose arms only select
  compatible non-disclosed `WORKING-STORAGE` assignment results now also
  reach official IrSource through field-wise `cond_select`; missing arms
  preserve the target's pre-branch working value, while cross-target
  assignment dataflow and `EVALUATE MATCHING` mutable joins remain
  blocked;
- source-level statically bounded `PERFORM VARYING` over public/local
  integer state reaches the experimental direct raw-artifact handoff for
  pure circuits after Compact unrolling, preserving local assignment,
  typed `binary-op`, and return opcodes without falling back to opaque
  Compact text;
- source-level statically bounded `PERFORM UNTIL` over public/local
  integer state reaches the experimental direct raw-artifact handoff for
  pure circuits after Compact unrolling, preserving local assignment,
  typed `binary-op`, and return opcodes without falling back to opaque
  Compact text;
- source-level `GOBACK RETURNING OCCURS(runtime-index)` over
  materialized local `OCCURS` tables reaches the experimental direct
  raw-artifact handoff for pure circuits, preserving the public range
  guard as a branch plus `OCCURS-INDEX-RANGE` rejection and the selected
  value as a finite `conditional` expression feeding the direct return;
- source-level `IF OCCURS(runtime-index) = value` over materialized
  local `OCCURS` tables reaches the experimental direct raw-artifact
  handoff for pure circuits, preserving the range guard rejection, the
  branch condition's finite table-selection `conditional` plus
  comparison `binary-op`, and branch assignments feeding the direct
  return;
- source-level arithmetic statements over materialized local `OCCURS`
  tables, including COMPUTE-from-table and ADD-from-table forms, reach
  the experimental direct raw-artifact handoff for pure circuits,
  preserving the range guard rejection, finite table-selection
  `conditional`, arithmetic `binary-op`, assignment, and direct return
  opcodes without falling back to opaque Compact text;
- source-level fixed-byte `INSPECT ... TALLYING` over public linkage
  bytes reaches the experimental direct raw-artifact handoff for pure
  circuits, preserving bounded `slice`, `conditional`, and `binary-op`
  expression rows instead of falling back to opaque Compact text;
- source-level fixed-byte `INSPECT ... REPLACING` over public linkage
  bytes reaches the experimental direct raw-artifact handoff for pure
  circuits, preserving bounded `slice`, `conditional`, `binary-op`, and
  `bytes-concat` expression rows;
- source-level `LENGTH OF` over fixed public bytes reaches the
  experimental direct raw-artifact handoff for pure circuits, preserving
  a typed `length-property` expression row with the receiver's exact
  `Bytes<N>` type;
- source-level packed `FUNCTION SLICE-BYTES(...)` over fixed public
  bytes reaches the official IrSource success subset for byte-split
  static slices, including `SLICE-BYTES(1, 1, SOURCE-VALUE)` with `[1]`
  output and `SLICE-BYTES(2, 2, SOURCE-VALUE)` with split `[1, 1]`
  `Bytes<2>` output, preserving exact replay-width validation,
  `public-input-byte-split`, `slice-output`, and verified
  official-direct promotion evidence;
- source-level fixed-byte `NAME(index)` reads over `PIC X(N)` /
  `Bytes<N>` values reach the experimental direct raw-artifact handoff
  for pure circuits, preserving CABOL's 1-based range guard plus
  zero-based Compact `index-access` expression rows with result type
  `Bytes<1>`. Public exact `OCTET-VECTOR LENGTH N` indexed reads now
  also reach the official IrSource success subset by byte-splitting the
  fixed receiver, preserving range assertions, finite `test_eq` /
  `cond_select` byte selection, `[1]` `index-access-output`, exact replay
  width validation, and negative-index fail-closed adapter coverage;
- source-level `LINKAGE SECTION` elementary `OCCURS N TIMES` fields
  lower as public `Vector<T>` arguments under `MIDNIGHT-ZKIR-V1`;
- source-level `LENGTH OF` over `LINKAGE OCCURS` vectors reaches the
  experimental direct raw-artifact handoff and the official IrSource
  success subset as a typed `length-property` row over `Vector<T>` with
  static `receiverVectorLength` metadata;
- source-level `CONTAINS` / `IN` membership over `LINKAGE OCCURS`
  vectors reaches the experimental direct raw-artifact handoff as a
  typed `includes-call` expression with branch, rejection, and return
  rows. The official IrSource success subset now additionally supports
  static `Vector<Bytes<N>>.includes(Bytes<N>)`,
  `Vector<Uint<64>>.includes(Uint<64>)`, and
  `Vector<Field>.includes(Field)` in return/return branches, scalarizing
  vector and needle chunks, and emitting a Boolean
  `includes-call-output`. The Field path uses one native 32-byte scalar
  slot for the needle and each occurrence and does not promote arbitrary
  scalar Field returns;
- source-level `LINKAGE OCCURS` indexed reads such as
  `ALLOWED-KEYS(INPUT-IDX)` reach the same direct handoff as typed
  `Vector<T>[Uint<64>]` `index-access` rows, preserving CABOL's 1-based
  range guard and zero-based Compact read. For static
  `Vector<Bytes<N>>`, `Vector<Uint<64>>`, and `Vector<Field>` receivers
  with a `Uint<64>` index, those rows also reach the official IrSource
  success subset with scalarized vector chunks, range assertions, finite
  `test_eq` / `cond_select` selection, and an `index-access-output` map
  binding;
- source-level exact-width `STRING ... DELIMITED BY SIZE` reaches the
  experimental direct raw-artifact handoff for pure circuits, preserving
  direct `bytes-concat` rows and padded byte literal rows;
- source-level fixed-width runtime `UNSTRING ... DELIMITED BY ...`
  followed by byte reconstruction reaches the experimental direct
  raw-artifact handoff for pure circuits, preserving guarded `slice`,
  `binary-op`, `reject`, and `bytes-concat` rows;
- missing disclosure is rejected;
- `DISPLAY SECRET-KEY` is rejected;
- witness-tainted `IF` guarding a ledger write is rejected;
- local `SET` followed by explicit disclosure lowers to Compact;
- `MOVE source TO target WITH DISCLOSURE` and
  `DISCLOSE source TO target` normalize to the same disclosure move, and
  `DISCLOSE target FROM source` is rejected rather than guessed;
- `MOVE CORRESPONDING` lowers matching grouped leaf fields, disambiguates
  duplicate field names, reports missing groups, rejects bare ledger
  targets, and lowers `WITH DISCLOSURE` ledger targets to disclosed leaf
  writes;
- `CALL "PERSISTENT-HASH"` and `CALL PERSISTENT-HASH` are rejected with
  a diagnostic that points users to `FUNCTION PERSISTENT-HASH(...)`;
- `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` reports
  `MIDNIGHT-WITNESS-002`; the accepted witness-fetch spelling is
  `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY`;
- witness callbacks may not `RETURNING` directly into `LEDGER-STORAGE`;
  return into private/local storage and disclose with `MOVE ... WITH
  DISCLOSURE`, otherwise report `MIDNIGHT-DISCLOSURE-001`;
- `OCTET-VECTOR LENGTH N` desugars to
  `PIC X(N) USAGE IS OCTET-VECTOR`, `ZK-FIELD-ELEMENT` desugars to
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`, and mixed byte/scalar
  declarations such as `OCTET-VECTOR LENGTH N USAGE IS
  ZK-FIELD-ELEMENT` parse far enough to report the same byte/scalar
  type diagnostics and are rejected until explicit conversion semantics
  exist; explicit `PIC ... USAGE IS OCTET-VECTOR` declarations must use
  byte-shaped `PIC X(N)`, otherwise report `MIDNIGHT-TYPE-005`;
  explicit `PIC ... USAGE IS COMPUTATIONAL-X` /
  `PIC ... USAGE IS ZK-FIELD-ELEMENT` declarations must use
  `PIC 9(78)`, otherwise report `MIDNIGHT-TYPE-004`;
- when a shorthand declaration carries an explicit trailing usage, the
  parser accepts only ZK storage usage words (`OCTET-VECTOR`,
  `COMPUTATIONAL-X`, or `ZK-FIELD-ELEMENT`) so invalid byte/scalar mixes
  can receive Midnight type diagnostics. General COBOL usages such as
  `DISPLAY`, `BINARY`, or `COMP-5` are not valid trailing usages for
  `OCTET-VECTOR LENGTH N` or `ZK-FIELD-ELEMENT` shorthand;
- overwide entry-point arguments and witness values produce local
  input/proof-setup diagnostics such as `MIDNIGHT-SIZE-001`; tests must
  assert that no proof or transaction artifact is produced and that the
  error is not surfaced as contract-level `REJECT-TRANSACTION`;
- `LINKAGE OCCURS` vector entry arguments validate in the local input
  adapter as vectors, not as untyped payloads: the supplied element count
  must match `OCCURS N TIMES`, and each element must satisfy the element
  Compact type and `PIC` / `USAGE` width policy;
- `ENTRY-POINT ... USING` accepts only `LINKAGE SECTION` fields:
  undeclared names report `MIDNIGHT-ENTRY-ARG-001`, and names declared
  in another storage section report `MIDNIGHT-ENTRY-ARG-002`;
- direct `CALL "data-constr-tag"` and `CALL "data-constr-field-*"`
  lower to deterministic Compact expressions rather than witness
  callbacks, and malformed calls report arity / index / `RETURNING`
  diagnostics;
- `MAP-OF BYTESTRING TO INTEGER` ledger declarations and read-only
  linkage entry arguments render as `Map<Bytes<32>, Uint<64>>`,
  `MAP-NAME(KEY)` source operands render as `.lookup(KEY)`, bad key
  types report `MIDNIGHT-MAP-001`, materialized local `OCCURS` key and
  map-write source operands render through guarded finite selection
  without raw Compact array access, and `MOVE VALUE TO MAP-NAME(KEY)
  WITH DISCLOSURE` renders as `.insert(disclose(KEY),
  disclose(VALUE))` for ledger maps;
- map writes without disclosure report `MIDNIGHT-DISCLOSURE-001`,
  value type mismatches report `MIDNIGHT-TYPE-002`, explicit
  `ADD/SUBTRACT ... WITH DISCLOSURE` over `MAP-OF ... TO INTEGER`
  renders as read-modify-write `.insert(disclose(KEY),
  disclose((MAP.lookup(KEY) +/- SOURCE)))`, including materialized local
  `OCCURS` key/source operands without raw Compact array access, and
  bare or non-INTEGER map arithmetic reports `MIDNIGHT-MAP-002`;
- `MAP-OF` in `WORKING-STORAGE` or `WITNESS-STORAGE` reports
  `MIDNIGHT-MAP-003` until CABOL specifies local/default map values and
  private map ABI semantics for Midnight;
- `PERFORM VARYING key, value IN MAP` under `MIDNIGHT-ZKIR-V1` first
  verifies that `MAP` names an allowed `MAP-OF` declaration:
  working/witness maps report `MIDNIGHT-MAP-003`, non-map names report a
  precise `MIDNIGHT-MAP-004`, and valid ledger/linkage maps report
  `MIDNIGHT-MAP-004` because the current Compact-backed path supports
  explicit-key `Map` lookup plus ledger insert and bounded iteration over
  sequence values, but CABOL does not yet define deterministic map-entry
  materialization;
- `GOBACK RETURNING value` sets the Compact circuit return type, while
  mixed value-return / empty-exit paths and mismatched value-return
  types report `MIDNIGHT-GOBACK-001`; direct witness-tainted return
  values report `MIDNIGHT-PRIVACY-003`, and witness-tainted branch
  conditions selecting public returns report `MIDNIGHT-PRIVACY-002`;
- witness-tainted conditions selecting `EXIT-CIRCUIT`, bare `GOBACK`, or
  `ACCEPT` before a later public ledger write, public `DISPLAY`, or
  public return report `MIDNIGHT-PRIVACY-002`, including through nested
  source `IF`, `EVALUATE`, `EVALUATE MATCHING`, `SEARCH`, performed
  paragraph bodies, and `PERFORM ... THRU ...` paragraph ranges, while
  paths that all terminate with identical empty-success exits remain
  allowed;
- witness-tainted source `IF`, `EVALUATE`, and `EVALUATE MATCHING`
  control flow that selects local assignment targets now propagates
  witness taint to those non-ledger targets, so a later public
  `DISPLAY` / `GOBACK RETURNING` is rejected as a witness-tainted
  public boundary even when the assigned source literals are public;
- witness-tainted branch conditions may select literal
  `REJECT-TRANSACTION` statements, preserving Midnight authorization
  assertions without reporting `MIDNIGHT-PRIVACY-002`;
- `EVALUATE` value, range, and condition `WHEN` clauses lower to nested
  Compact `if` statements;
- statically bounded integer `PERFORM VARYING` loops unroll to checked
  assignments and body statements, use prior local static integer
  assignments for `FROM` / `BY` / `UNTIL`, reject static zero steps, and
  stop at an explicit unroll limit;
- bounded dynamic integer `PERFORM VARYING` loops accept public runtime
  integer `FROM`, `BY`, and `UNTIL` operands, snapshot runtime
  `FROM` / `BY` once before the loop, emit a local `PERFORM-ZERO-STEP`
  rejection for runtime `BY = 0`, lower supported local integer body
  effects, ledger `MOVE ... WITH DISCLOSURE` writes, and disclosed
  ledger `ADD` / `SUBTRACT` updates through active guards, including
  materialized local `OCCURS` key/source reads, lower
  deterministic Data-destructuring `CALL "data-constr-*"` assignments
  with `RETURNING` targets and literal field indexes through active
  guards, including materialized local `OCCURS` data operands, lower
  exact-width `STRING ... DELIMITED BY SIZE` local byte
  assignments through active guards, lower fixed-width `UNSTRING` local
  byte assignments with optional `WITH POINTER` through active guards,
  lower local `MOVE` / `SET` / `ADD` / `SUBTRACT` / `COMPUTE`,
  disclosed ledger source operands, and public `DISPLAY` reads from
  materialized local `OCCURS` tables through active-guarded finite index
  selection,
  lower materialized local `OCCURS` reads in runtime `UNTIL` conditions
  and final unroll-limit checks through the same active-aware finite
  selection, lower fixed-byte `INSPECT TALLYING` local counter
  assignments through active guards, lower fixed-byte `INSPECT
  REPLACING` local byte assignments
  through active guards,
  lower
  active-guarded `REJECT-TRANSACTION` statements, lower public runtime
  `IF`, ordinary `EVALUATE`, and `EVALUATE MATCHING` branches by
  snapshotting conditions and guarding each branch's supported body
  effects, including `IF` / ordinary `EVALUATE` conditions that read
  materialized local `OCCURS` tables through active-aware finite
  selection, reject private or non-integer runtime bounds, and emit a final
  `PERFORM-UNROLL-LIMIT` rejection when the public runtime condition is
  still false after the configured unroll limit;
- statically bounded integer `PERFORM UNTIL` loops unroll to repeated
  body statements, seed loop state from prior local static integer
  assignments, reject unsupported body effects, and stop at an explicit
  unroll limit;
- bounded dynamic integer `PERFORM UNTIL` loops accept public runtime
  conditions, including materialized local `OCCURS` reads in the
  condition itself, lower local integer body effects and ledger
  `MOVE ... WITH DISCLOSURE` writes plus disclosed ledger `ADD` /
  `SUBTRACT` updates through active guards, including materialized local
  `OCCURS` key/source reads, lower deterministic
  Data-destructuring `CALL "data-constr-*"` assignments with
  `RETURNING` targets and literal field indexes through active guards,
  including materialized local `OCCURS` data operands, lower exact-width
  `STRING ... DELIMITED BY SIZE` local byte
  assignments through active guards, lower fixed-width `UNSTRING` local
  byte assignments with optional `WITH POINTER` through active guards,
  lower local `MOVE` / `SET` / `ADD` / `SUBTRACT` / `COMPUTE`,
  disclosed ledger source operands, and public `DISPLAY` reads from
  materialized local `OCCURS` tables through active-guarded finite index
  selection,
  lower
  fixed-byte `INSPECT TALLYING` local counter assignments through active
  guards, lower materialized local `OCCURS` table `INSPECT TALLYING`
  counter assignments through active guards, lower fixed-byte
  `INSPECT REPLACING` local byte assignments through active guards,
  lower active-guarded `REJECT-TRANSACTION` statements, lower public
  runtime `IF`, ordinary
  `EVALUATE`, and `EVALUATE MATCHING` branches over those same effects,
  and emit a final `PERFORM-UNTIL-UNROLL-LIMIT` rejection when the public
  runtime condition is still false after the configured unroll limit;
- top-level `EXIT PERFORM` inside static or bounded dynamic loop bodies
  stops unrolling after the current iteration and drops following
  statements in the same loop body;
- standalone `EXIT PERFORM` outside a loop body is rejected with
  `MIDNIGHT-PERFORM-009` rather than falling through to a generic
  lowerer unsupported diagnostic;
- circuit-level terminal statements inside a loop body are rejected with
  `MIDNIGHT-PERFORM-010`: `ACCEPT`, `EXIT-CIRCUIT`, bare `GOBACK`, and
  `GOBACK RETURNING` terminate the whole entry circuit, not just the
  loop. Use `EXIT PERFORM` for loop control, or move the circuit exit
  after the loop until CABOL has explicit path-level circuit termination
  semantics inside unrolled loops;
- simple integer `MOVE ... WITH DISCLOSURE` statements may appear inside
  static loop bodies when they are statically interpretable; ledger
  disclosure moves may also appear inside bounded dynamic loop bodies,
  where they lower behind the public active guard. `REJECT-TRANSACTION`
  may also appear inside bounded dynamic loop bodies, where it lowers
  behind the public active guard. Disclosure to non-ledger targets and
  other unsupported body effects remain diagnostics;
- nested `EXIT PERFORM` inside a statically selected `IF` or ordinary
  `EVALUATE` branch stops the current static or bounded dynamic loop
  and drops subsequent statements / iterations. Nested `EXIT PERFORM`
  inside public runtime `IF`, ordinary `EVALUATE`, or
  `EVALUATE MATCHING` branches in bounded dynamic loops lowers by
  carrying an explicit active flag; private exit conditions and
  unsupported runtime branch forms remain diagnostics;
- exact-width `STRING ... DELIMITED BY SIZE` lowers to Compact
  byte-vector construction, exact static byte source / delimiter forms
  lower after compile-time prefix extraction, `STRING POINTER` clauses
  lower when the pointer is a positive numeric `WORKING-STORAGE` item,
  static pointer values from declaration or prior local integer
  assignment from `MOVE`, `COMPUTE`, `ADD`, or `SUBTRACT` may perform
  full or static-prefix/suffix partial writes, runtime/non-static
  pointer values lower with a bounded local range assertion and finite
  conditional target reconstruction for every legal one-based pointer
  position, partial runtime writes require the target to have a current
  local byte value, successful exact static assignments are recorded
  for later static byte consumers, single-source fixed-width runtime
  delimiter scans lower by asserting the required first delimiter
  position or delimiter absence before writing a fixed-width prefix
  slice, multi-source fixed-width runtime delimiter scans lower by
  enumerating finite prefix-length combinations that exactly fill the
  target and asserting the selected delimiter positions, runtime
  delimiter scans combined with `STRING POINTER` lower when every
  candidate transfer width is fixed and pointer-safe, static pointers
  use the known one-based start, runtime pointers emit a local range
  assertion, and partial pointer writes preserve bytes from the current
  local target value or deterministic no-`VALUE` local default.
  Unknown-width delimiter scans, no-exact-width or pointer-overflow
  combinations, partial runtime pointer writes whose target has neither
  a current local byte value nor a deterministic no-`VALUE` local
  default, width mismatches, non-byte sources, and direct ledger targets
  are rejected without disclosure semantics;
- inside bounded dynamic `PERFORM VARYING` and `PERFORM UNTIL` bodies,
  exact-width `STRING ... DELIMITED BY SIZE` assignments and fixed-width
  runtime delimiter scans lower as active-guarded local assignments when
  the target has a current local fallback value or deterministic
  no-`VALUE` local default. `STRING WITH POINTER`
  lowers in those same bodies when the pointer is a local numeric field
  with a current local fallback value or deterministic numeric default
  and every selected write width can fit the target. Runtime delimiter
  scans emit an active-guarded
  `STRING-DELIMITER-RANGE` assertion, runtime pointer starts emit an
  active-guarded `STRING-POINTER-RANGE` assertion, and inactive unroll
  slots preserve both target and pointer values. Fixed-width `UNSTRING`
  with one non-empty fixed-width delimiter also lowers in those bodies
  as active-guarded local byte assignments, may leave trailing source
  bytes after the last declared target, emits active-guarded
  `UNSTRING-DELIMITER-RANGE` assertions, supports local numeric
  `WITH POINTER` start/update with active-guarded
  `UNSTRING-POINTER-RANGE` assertions, optionally updates a local
  numeric `TALLYING` counter, and requires every target/pointer/counter
  to have a current local fallback value or deterministic no-`VALUE`
  local default;
- exact-width `UNSTRING` lowers exact static byte source / one static
  byte delimiter forms into local byte assignments and lowers runtime
  fixed-byte source or delimiter scans by asserting the delimiter
  positions implied by fixed target widths before assigning bounded
  slices, allows runtime scans to leave trailing source bytes after the
  last declared target, supports `WITH POINTER` start/update for local
  numeric pointers with either static values or runtime values guarded to
  the bounded start range that leaves enough source bytes, emits
  conditional slices for runtime pointer starts, supports `TALLYING`
  field-count updates for local numeric counters, and rejects target
  count mismatches, width mismatches, non-byte targets, unknown-width
  runtime scans, nonlocal pointer/counter fields, and direct ledger
  targets without disclosure semantics;
- straight-line fixed-width runtime `STRING` and `UNSTRING` forms,
  including bounded `WITH POINTER` variants, now promote through
  official IrSource for the narrow fixed-width prefix/split shapes with
  explicit delimiter and pointer assertions, constant `slice-output`
  bindings, byte-exact concat partitions, and canonicalized constant
  conditional arms; dynamic-loop delimiter/pointer forms keep the
  dynamic source-shape blockers, even though the experimental direct/raw
  handoff can preserve their bounded `slice`, `binary-op`,
  `conditional`, assignment, reject, return, and reconstruction rows;
- fixed-byte `INSPECT TALLYING` lowers to a checked counter assignment,
  folding to a literal when target and needle are statically known and
  otherwise rendering bounded `slice<N>(target, index)` tests for
  runtime fixed-width bytes; local materialized `OCCURS` table
  `INSPECT TALLYING` folds static counts or emits a finite conditional
  count expression over materialized element values; fixed-byte
  `INSPECT REPLACING` lowers to a checked byte assignment, folding to a
  literal when target/search/replacement are statically known and
  otherwise rendering bounded `slice<N>(target, index)` tests plus typed
  `Bytes[...]` reconstruction; ledger initializers and external inputs
  are not treated as constants; Cardano `INSPECT ... FOR ANY ASSET`
  reports `MIDNIGHT-TARGET-001` under `MIDNIGHT-ZKIR-V1`;
- the official IrSource subset now includes the first source-level
  fixed-byte `INSPECT ... REPLACING ALL` replay promotion: a public
  `PIC X(5)` argument is moved into local `WORKING-STORAGE`, replaced by
  one-byte public search/replacement arguments, and returned. The
  direct emitter permits only same-target nondisclosure internal
  assignment chains at typed-model validation, lowers replacement
  expression dependencies at the assignment/return use site, preserves
  byte-split fixed-byte layouts through local assignment and return,
  emits `test_eq`, `cond_select`, and `copy`, and verifies official
  binary/proof artifacts through the external proof-runner lifecycle.
  This is a narrow MZK-G fixed-byte mutation slice; general mutable
  value-wire versioning and private/dynamic byte merges remain open.
  Source-level fixed-byte `INSPECT TALLYING` now also promotes for the
  narrow straight-line public-byte shape: official IrSource byte-splits
  the public text input, tracks the local counter range, and emits
  bounded `test_eq` / `cond_select` `Uint<64>` increments. Guard-pinned
  public `Uint<64> + 1` and `Uint<64> - 1` now also reach bounded
  successor/predecessor muxes when a preceding branch/reject guard proves
  a small finite range for the same input/reference family; decrement
  additionally requires minimum at least one. Generated property coverage
  now owns `PURE-GUARDED-UINT-INCREMENT-OFFICIAL` replay coverage for
  `idx=2` returning `3`, `PURE-GUARDED-UINT-DECREMENT-OFFICIAL` replay
  coverage for `idx=2` returning `1`, and the already-lowered guarded
  delta trio `IDX + 2`, `2 + IDX`, and `IDX - 2` through
  `PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL`,
  `PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL`, and
  `PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL`. That remains a narrow
  finite-range replay ownership slice, not generic runtime arithmetic;
  wide guarded ranges, generic runtime arithmetic, and dynamic-loop
  tallying remain blocked;
- statically counted `SEARCH` and `SEARCH ALL` lower to nested `if`
  chains, bind the explicit `VARYING` index, the table's `INDEXED BY`
  name, or the compiler-default `<table>-IDX` name at each one-based
  position, run `AT END` only after all positions fail, substitute exact
  repeated static `OCCURS VALUE` table accesses
  in matching branches, substitute per-element local static `OCCURS`
  values from literal-index `MOVE`, `ADD`, and `SUBTRACT` updates such
  as `MOVE 13 TO TABLE(3)` or `ADD 2 TO TABLE(3)`, preserve group-path
  disambiguation for qualified duplicate names such as
  `NUMS OF GROUP-A(1)`, reuse those static values in ordinary source
  reads, `COMPUTE`, arithmetic sources, and `IF` / `EVALUATE`
  conditions, reuse stable public runtime values transitively through
  literal-index table-to-table moves and deterministic function-call
  assignments, capture direct `WORKING-STORAGE` local source moves into
  literal-index table slots with synthetic Compact snapshot bindings,
  lower dynamic-index `MOVE` writes into local materialized
  `WORKING-STORAGE` tables as range-checked per-slot conditional
  snapshots, lower dynamic-index integer `ADD` / `SUBTRACT` writes with
  range-checked per-slot arithmetic snapshots, lower dynamic-index
  table-value reads inside `SEARCH` branches through the same bounded
  finite-expression model when every
  occurrence is materialized, reject tables without a known `OCCURS`
  count, and reject dynamic table-value array access when the table
  values are not static/default materializable, stable public runtime
  materializable, or captured as local snapshots. Fixed pure SEARCH
  branch trees that only select non-disclosed working assignment results
  now feed official IrSource through recursive field-wise `cond_select`
  selection; dynamic table-value materialization inside SEARCH remains a
  named source-shape blocker;
- `EVALUATE MATCHING` lowers to tag checks, typed field extracts,
  underscore binders skip extraction while preserving field positions,
  missing `WHEN OTHER` emits a deterministic no-match rejection, and
  witness-tainted scrutinees cannot guard ledger writes;
- unauthorized clear rejects with `BB-AUTH-001`;
- Compact/ZKIR artifact generation runs when tooling is installed and
  skips explicitly when it is not.

Property tests:

- target-aware generators produce valid Cardano and Midnight profiles;
- invalid privacy-flow generators produce expected diagnostics;
- pure shared subset agrees across Cardano and Midnight backends where
  execution tooling exists.

## References

- Compact compiler usage and artifact model:
  <https://docs.midnight.network/compact/compilation-and-tooling/compiler-usage>
- Compact generated artifacts overview:
  <https://docs.midnight.network/compact/reference/compact-reference>
- Explicit disclosure:
  <https://docs.midnight.network/compact/reference/explicit-disclosure>
- Writing Compact contracts and witnesses:
  <https://docs.midnight.network/compact/reference/writing>
- Midnight privacy-first Compact overview:
  <https://docs.midnight.network/concepts/how-midnight-works/compact-privacy-first-language>
